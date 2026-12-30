// HamCom for the Commodore 64 - game/bus.asm - the bus: the view outside, the lean, the corners. Part of hamcom.asm.

// -------------------------------------------------------------------------------------------------
// busview - the view from the bus windows, and the bus's lean
//
// The windows are made of 32 characters whose shapes are rewritten every frame: eight columns of
// the passing scenery, 32 bytes to a column, copied from a strip that is stored at four positions
// a double pixel apart. Stepping through the four copies and then moving on a whole column slides
// the view smoothly without scrolling anything else. The top deck sees a different strip.
//
// The copy loop is unrolled eight wide and its sixteen operand bytes are written first.
// -------------------------------------------------------------------------------------------------
busview:        inc spos                        // one double pixel further along
                lda spos
                and #3
                ldx stage                       // the top deck's strips are the second four pages
                cpx #2
                bne !skip+
                ora #4
!skip:          clc
                adc #>scen
                sta busview_hi+1
                lda spos                        // which column is leftmost
                asl
                asl
                asl                             // whole columns move 32 bytes at a time
                and #$e0
                sta t0
                ldx #0
busview_hi:     lda #0                          // (patched) the page for this frame...
        .for (var c=0; c<8; c++) {
                sta busview_s+c*6+2             // ...into the high byte of all eight loads
        }
                clc
                lda t0
        .for (var c=0; c<8; c++) {
                sta busview_s+c*6+1             // each column's place into the low bytes
                adc #32
                and #$e0
                clc
        }
                ldx #31
busview_s:
        .for (var c=0; c<8; c++) {
                lda scen,x                      // (addresses patched)
                sta $7e00+c*32,x
        }
                dex
                cpx #4                          // the top five lines are always open sky
                bne busview_s
                lda lurn                        // --- the lean. Cornering?
                beq busview_calm
                lda ticks                       // every other trip
                and #1
                bne busview_x
                lda lurn                        // still going round: lean further over...
                cmp #14                         // (the last fourteen frames are for straightening up)
                bcc busview_back
                lda lurd                        // which way?
                bne busview_l
                lda lean                        // to the right: up to angle 16
                cmp #16
                bcs busview_x
                inc lean
                rts
busview_l:      lda lean                        // to the left: down to angle 0
                beq busview_x
                dec lean
busview_x:      rts
busview_back:   lda lean                        // coming out of it: back towards upright (8)
                cmp #8
                beq busview_x
                bcc !skip+
                dec lean
                rts
!skip:          inc lean
                rts
busview_calm:   lda ticks                       // idling: a gentle roll
                lsr                             // a 32-step sine wave, a step every four trips...
                lsr
                and #31
                tay
                lda sins,y                      // ...two angles either side of upright
                clc
                adc #8
                sta lean
                rts

// -------------------------------------------------------------------------------------------------
// shudder - a comeback on the bus, at the bus stop or in class: rock the picture from side to side
// The same lean mechanism as cornering, driven by a sine wave that dies away with rip.
// -------------------------------------------------------------------------------------------------
shudder:        dec rip
                beq shudder_end
                lda rip                         // phase: four steps of the wave a trip
                asl
                asl
                and #31
                tay
                lda rip                         // twice the swing while it is fresh
                cmp #14
                bcs !skip+
                lda sinb,y
                jmp !skip++
!skip:          lda sinb,y
                asl
!skip:          clc                             // about the upright position...
                adc #8
                bpl !skip+                      // ...kept within the seventeen angles there are tables for
                lda #0
!skip:          cmp #17
                bcc !skip+
                lda #16
!skip:          sta lean
                rts
shudder_end:    lda #8                          // upright again
                sta lean
                rts

// -------------------------------------------------------------------------------------------------
// corner - the bus takes a corner (both decks)
// Every few seconds the bus swings left or right for about a second. Everyone on board slides two
// pixels a trip towards the outside of the bend, except the hero if he is holding a pole (fire held
// next to one). Whoever reaches the end of the bus is thrown against it: a bully goes down, the
// hero takes a knock.
// -------------------------------------------------------------------------------------------------
corner:         lda lurn                        // in a corner already?
                bne corner_slide
                dec lurt                        // no: count down to the next
                beq corner_new
                rts
corner_new:     jsr rand                        // a new one: when the one after will come...
                and #127
                adc #170
                sta lurt
                lda rnd                         // ...which way...
                lsr
                lda #0
                rol
                sta lurd
                lda #56                         // ...and how long this one lasts
                sta lurn
                ldx #sfx_lurch
                jmp sfx
corner_slide:   dec lurn
                lda lurn
                cmp #14                         // the slide stops while the bus straightens
                bcs !skip+
                rts
!skip:          ldx #0
corner_o:       lda ost,x                       // nobody there
                cmp #S_FLEE
                beq corner_n
                jsr holds                       // holding on
                bcs corner_n
                lda #2                          // two pixels, towards the outside of the bend
                ldy lurd
                bne corner_lf
                jsr right
                jmp corner_w
corner_lf:      jsr left
corner_w:       bcc corner_n                    // still room
                cpx #0                          // thrown against the end of the bus
                bne corner_bb
                lda inv                         // the hero: unless he is safe for the moment, or down already...
                bne corner_n
                lda ost
                cmp #S_FLOOR
                beq corner_n
                lda ofc                         // thrown the way he is not facing
                eor #1
                sta wallf
                ldx #5                          // hurt() faces the hero towards object X
                sta ofc,x
                lda #1                          // ...one knock
                jsr hurt
                ldx #0
                beq corner_n
corner_bb:      lda ost,x                       // a bully: floored for a second or so
                cmp #S_FLOOR
                beq corner_n
                lda #S_FLOOR
                ldy #60
                jsr setst
                lda #1                          // and the gang's Bravado takes a dent
                jsr dent
corner_n:       inx
                cpx #nobj
                bne corner_o
                rts
wallf:          .byte 0

// -------------------------------------------------------------------------------------------------
// holds - is actor X holding a pole?     out: carry set if so (only the hero can)
// -------------------------------------------------------------------------------------------------
holds:          cpx #0
                bne holds_no
                lda joy                         // fire held...
                and #$10
                beq holds_no
                ldy #2                          // ...within 18 pixels of one of the three poles
!loop:          sec                             // hero's x - pole's x, between -18 and +18?
                lda oxl
                sbc polex,y
                clc
                adc #18                         // (adding 18 turns -18..+18 into 0..36: one comparison does for both sides)
                cmp #37
                bcc holds_yes
                dey
                bpl !loop-
holds_no:       clc                             // no
                rts
holds_yes:      lda oxh                         // (and only on the first 256 pixels)
                bne holds_no
                sec                             // yes
                rts
polex:          .byte 64,176,232                // where the poles are
