// HamCom for the Commodore 64 - game/busstop.asm - the bus stop. Part of hamcom.asm.

// =================================================================================================
// The bus stop (stage 3)
//
// A fixed screen: shelter, pavement, rain, lightning - and, when the hero has kept his place in the
// queue for 45 seconds, a double-decker that pulls in and soaks the gang from the puddle.
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// stopview - the bus stop's moving picture: the bus's position, the rain, the lightning
//
// The bus is drawn in characters, eleven rows high. Moving it a whole character (four double
// pixels) means redrawing its columns (buscols). The half step in between is done with a second
// character set, a copy of the first in which the bus's own characters are drawn two double pixels
// further on: switching $d018 between the two sets moves the bus without touching the screen.
//
// The rain is sixteen characters, four across and four down, tiled over sky, shelter and pavement.
// Their shapes are copied every frame from a tall strip of rain starting five lines higher than
// the frame before, so one copy of 128 bytes - about 1,300 cycles - makes it rain everywhere.
// -------------------------------------------------------------------------------------------------
stopview:       lda busx                        // the set on show follows the bus: at rest in one,
                lsr                             // two double pixels on in the other
                and #1
                cmp cset                        // changed?
                beq !skip+
                sta cset
                asl                             // $d018: screen at $4000, characters at $7000 or $7800
                ora #$0c
                sta $d018
!skip:          jsr buscols
stopview_np:    lda cset                        // the rain is written into whichever set is showing:
                asl
                asl
                asl
                ora #$77                        // high byte of the four stores, $77 or $7f
        .for (var c=0; c<4; c++) {
                sta stopview_s+c*6+5
        }
                lda spos                        // five lines further up the strip (so the rain falls)
                sec
                sbc #5
                and #31
                sta spos
        .for (var c=0; c<4; c++) {
                clc
                adc #<(rain+c*64)               // low bytes of the four loads
                sta stopview_s+c*6+1
          .if (c<3) {
                lda spos
          }
        }
                ldx #31
stopview_s:
        .for (var c=0; c<4; c++) {
                lda rain+c*64,x                 // (addresses patched above)
                sta $7000+(236+c*4)*8,x
        }
                dex
                bpl stopview_s
                lda flash                       // a flash in progress?
                beq stopview_dk
                dec flash
                rts
stopview_dk:    dec storm                       // no: count down to the next one
                bne stopview_x
                jsr rand                        // then: the one after in 128-255 trips...
                ora #$80
                sta storm
                lda #14                         // ...and fourteen trips of lightning now
                sta flash
                lda sfxt                        // thunder, unless something is already sounding
                bne stopview_x
                ldx #sfx_thund
                jmp sfx
stopview_x:     rts

// -------------------------------------------------------------------------------------------------
// queue - the bus stop's rule: hold your place in the queue until the bus comes
// The clock in the panel counts 45 seconds down. Leave the queue's part of the pavement and a
// warning ticks after two seconds; stay out for nearly four and it costs a knock.
// -------------------------------------------------------------------------------------------------
queue:          dec qfrm                        // fifty trips to a second
                bne !skip+
                lda #50
                sta qfrm
                dec qsec
                lda ost                         // (the clock stops showing while he is on the floor)
                cmp #S_FLOOR
                beq !skip+
                jsr clock
!skip:          lda qsec                        // time up: the gang's Bravado goes to nought, which wins the scene
                bne !skip+
                sta brav
                rts
!skip:          lda oxh                         // in the queue? (x from 112 to 201)
                bne queue_out
                lda oxl
                cmp #112
                bcc queue_out
                cmp #202
                bcs queue_out
                lda #0                          // yes: all is well
                sta qout
                rts
queue_out:      inc qout                        // out of it: count...
                lda qout
                cmp #190
                beq queue_lost
                cmp #100                        // a warning first
                bne queue_r
                ldx #sfx_tick
                jmp sfx
queue_lost:     lda #0                          // ...and take a knock from behind
                sta qout
                lda ofc                         // (from bully 5, facing the other way from the hero)
                eor #1
                ldx #5
                sta ofc,x
                lda #1                          // one knock
                jsr hurt
queue_r:        rts

// -------------------------------------------------------------------------------------------------
// clock - show the seconds left as two digits in the panel
// -------------------------------------------------------------------------------------------------
clock:          lda qsec
                ldx #16                         // X counts the tens (16 is the digit 0 in the game's character set)
!loop:          cmp #10                         // take tens away until less than ten is left
                bcc !skip+
                sbc #10
                inx
                bne !loop-
!skip:          clc                             // units...
                adc #16
                sta scr+40+34
                stx scr+40+33                   // ...and tens
                rts

// -------------------------------------------------------------------------------------------------
// arrive - the scene is won: the number 64 pulls in
// The gang turn to gawp; the bus brakes from four double pixels a frame to a crawl, and each bully
// it passes is drenched (shocked, and light blue from then on). When it has stopped the hero walks
// to the door, steps up and the next stage begins on the lower deck.
// -------------------------------------------------------------------------------------------------
arrive:         lda timer                       // first trip: the sound of it, and the gang's attention
                cmp #1
                bne !skip+
                ldx #sfx_lurch
                jsr sfx
                ldx #4                          // the gang stand and gawp
!loop:          lda ost,x
                cmp #S_FLEE
                beq arrive_g
                lda #S_LAUGH                    // (those who have not already run off)
                sta ost,x
arrive_g:       dex
                bne !loop-
!skip:          lda busx                        // still moving? (it stops with its left edge at 48)
                cmp #49
                bcc arrive_stopd
                sec                             // four double pixels a frame, then two, then a crawl
                sbc #48
                ldy #4                          // more than 64 double pixels to go: four at a time
                cmp #64
                bcs arrive_mv
                ldy #2                          // more than 17: two
                cmp #17
                bcs arrive_mv
                lda ticks                       // the last few steps: one every other trip
                lsr
                bcs arrive_soak
arrive_mv:      sty t0                          // busx = busx - step
                sec
                lda busx
                sbc t0
                sta busx
arrive_soak:
                ldx #4                          // everyone it passes gets the puddle
!loop:          lda ost,x                       // is this one gawping...
                cmp #S_LAUGH
                bne arrive_n
                lda oxh,x                       // ...with the front of the bus past him? (his x, halved, against the bus's)
                lsr
                lda oxl,x
                ror
                cmp busx
                bcc arrive_n
                lda #S_SHOCK                    // soaked
                sta ost,x
                lda #14                         // light blue
                sta ocol,x
                stx t3                          // (sfx uses X)
                ldx #sfx_splsh
                jsr sfx
                ldx t3
arrive_n:       dex
                bne !loop-
                lda ticks                       // the street trembles as she goes by
                and #3                          // angles 7 and 8 in turn
                lsr
                clc
                adc #7
                sta lean
                lda #0
                sta timer2
                rts
arrive_stopd:   lda #8                          // stopped: the street is still again
                sta lean
                inc timer2
                lda timer2
                cmp #20                         // a moment later:
                bne !skip+
                ldx #4                          // those further down the queue catch it too
!loop:          lda ost,x                       // every bully still laughing...
                cmp #S_LAUGH
                bne arrive_m
                lda #S_SHOCK                    // ...stops laughing...
                sta ost,x
                lda #14                         // ...and turns light blue: drenched
                sta ocol,x
arrive_m:       dex
                bne !loop-
                lda #<txt_b2                    // "SOAKED! ALL ABOARD, MIND THE STEP"
                ldy #>txt_b2
                jsr print1
                ldx #sfx_bell
                jsr sfx
                lda #1                          // (a flag nothing reads now: the cheering is done below, by crowdhop)
                sta crowd
!skip:          lda ticks
                and #7
                bne !skip+
                jsr crowdhop
!skip:          lda timer2                      // a second to enjoy it
                cmp #50
                bcc arrive_z
                ldx #0                          // he strolls to the door
                lda #S_IDLE
                sta ost
                sta omv
                lda oxl                         // to the door (x 112-114) from either side...
                cmp #112
                bcc arrive_rt
                cmp #115
                bcc arrive_in
                lda #1                          // right of the door: walk left, a pixel a trip
                sta ofc
                sta omv
                jsr fwd
                rts
arrive_rt:      lda #0                          // left of the door: walk right
                sta ofc
                lda #1
                sta omv
                jsr fwd
                rts
arrive_in:      lda oy                          // ...then up the step
                cmp #200
                bcc arrive_gone
                dec oy
                lda #1
                sta omv
                rts
arrive_gone:    lda #1                          // and he is aboard
                sta nstage
                jmp nextrnd
arrive_z:       rts
timer2:         .byte 0                         // trips since the bus stopped

        .const ddcols  = 30

// -------------------------------------------------------------------------------------------------
// buscols - draw the bus where it now stands (only when it has moved on a whole character)
// Thirty columns by eleven rows from ddmap; whatever is off the right of the screen is left out.
// -------------------------------------------------------------------------------------------------
buscols:        lda busx                        // its column: a quarter of its position in double pixels
                lsr
                lsr
                cmp busc
                bne !far+                       // beq buscols_x: too far for a branch, so the opposite branch hops over a jump
far_buscols_x:  jmp buscols_x
!far:
                sta busc
                tax                             // X = screen column, Y = column of the bus
                ldy #0
buscols_c:      cpx #40
                bcs far_buscols_x               // to buscols_x, by way of the jump at far_buscols_x (it is out of reach from here too)
        .for (var q=0; q<11; q++) {
                lda ddmap+q*ddcols,y            // rows 4 to 14
                sta scr+(4+q)*40,x
                lda #15
                sta $d800+(4+q)*40,x
        }
                inx
                iny
                cpy #ddcols
                beq !far+                       // bne buscols_c: too far for a branch, so the opposite branch hops over a jump
                jmp buscols_c
!far:
buscols_x:      rts

// -------------------------------------------------------------------------------------------------
// splash - the wave from the bus's front wheel: three animated sprites that travel with it
// -------------------------------------------------------------------------------------------------
splash:         lda scene                       // only while the bus is pulling in
                cmp #2
                bne splash_x
                lda busx                        // and only while the front wheel is over the puddle
                cmp #49
                bcc splash_x
                cmp #150
                bcs splash_x
                ldx #0                          // three sprites of spray
splash_l:       stx mp
                lda busx                        // the bus's x in single pixels...
                asl
                sta t0
                lda #0
                rol
                sta t1
                clc                             // ...plus this sprite's offset
                lda t0
                adc spx,x
                sta t0
                bcc !skip+
                inc t1
!skip:          lda ticks                       // two pictures, alternating; the middle sprite out of step
                lsr
                and #1
                eor spf,x
                tay
                lda spl,y                       // picture (kept on the stack)...
                pha
                lda spy,x                       // ...and height, written into the instruction below
                sta splash_y+1
                pla
                tax
splash_y:       lda #0                          // (patched) its height
                ldy #3                          // cyan
                jsr put
                ldx mp
                inx
                cpx #3
                bne splash_l
splash_x:       rts
spx:            .byte 0,20,44                   // the three sprites: offset from the bus...
spy:            .byte 176,184,174               // ...height...
spf:            .byte 0,1,0                     // ...and which picture first
spl:            .byte spr_splash0,spr_splash1
