// HamCom for the Commodore 64 - game/dinnerhall.asm - the dinner hall. Part of hamcom.asm.

// =================================================================================================
// The dinner hall (stage 5)
//
// Carry three dinners from the hatch on the left to the table on the right. Two bullies throw
// custard (duck, or block with the tray and lose the dinner instead of the Grit) and a third gets
// in the way. Custard that misses lands on the floor and stays there: tread in it and you skid -
// and so does the bully in the middle, which is worth having.
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// hallin - set the dinner hall up
// -------------------------------------------------------------------------------------------------
hallin:         lda #15                         // floor colours
                sta grb
                lda #12
                sta grm
                ldx #103
                lda #$13                        // the wobble table starts out straight
!loop:          sta wallc,x
                dex
                bpl !loop-
                lda #0                          // no tray, nothing served, not skidding, nothing in the air
                sta teach
                sta tray
                sta served
                sta slip
                sta pact
                sta pact+1
                ldx #5                          // and a clean floor
!loop:          sta splx,x
                dex
                bpl !loop-
                rts

// -------------------------------------------------------------------------------------------------
// diners - starting places in the dinner hall
// -------------------------------------------------------------------------------------------------
diners:         lda #60                         // the hero, by the hatch
                sta oxl
                ldx #1                          // two who throw, one who gets in the way
                lda #104                        // (seat: X = which bully, A = x, Y = y)
                ldy #214
                jsr seat
                ldx #5
                lda #228                        // bully 5, by the table...
                ldy #236
                jsr seat
                ldx #2
                lda #170                        // ...and bully 2, in the middle of the floor
                ldy #224
                jsr seat
                lda #4                          // all three in purple
                sta ocol+1
                sta ocol+2
                sta ocol+5
                rts

// -------------------------------------------------------------------------------------------------
// hallview - the dinner hall's moving picture: steam over the pans
// Four characters whose shapes are copied every other trip from a sixteen-step animation.
// -------------------------------------------------------------------------------------------------
hallview:       lda ticks                       // which step
                lsr                             // a step every other trip, sixteen steps
                and #15
                tax
                ldy #0                          // sixteen bytes from each strip, starting at that step:
!loop:          lda steam,x
                sta $7800+248*8,y               // characters 248 and 249...
                lda steam+32,x
                sta $7800+250*8,y               // ...and 250 and 251
                inx
                iny
                cpy #16
                bne !loop-
                rts

// -------------------------------------------------------------------------------------------------
// jelly - a comeback in the dinner hall: the whole room wobbles like a jelly
// The hall's "wall table" (wallc, one entry per raster line, fed to $d016 by irqseg) is filled from
// a ready-made wave - a big one at first, a small one as it settles - starting four lines further
// along every trip. On the last trip the table is made straight again.
// -------------------------------------------------------------------------------------------------
jelly:          lda rip                         // where in the wave to start
                asl
                asl
                and #31
                tay
                ldx #0
                lda rip                         // big or small?
                cmp #13
                bcc jelly_small
!loop:          lda jelb,y                      // the big wobble: 100 lines of the table
                sta wallc,x
                iny
                inx
                cpx #100
                bne !loop-
                beq jelly_e
jelly_small:
!loop:          lda jels,y                      // the small one
                sta wallc,x
                iny
                inx
                cpx #100
                bne !loop-
jelly_e:        lda rip                         // finished: straighten the room
                cmp #1
                bne !skip+
                lda #$13                        // every line back to "no shift"
!loop:          dex
                sta wallc,x
                bne !loop-
!skip:          rts

// -------------------------------------------------------------------------------------------------
// hall - the dinner hall, once a trip
// -------------------------------------------------------------------------------------------------
hall:           jsr pellets                     // the custard in flight
                lda ost                         // knocked? Then a dinner he was carrying goes on the floor
                cmp #S_HURT
                beq hall_drop
                cmp #S_FLOOR
                bne hall_carry
hall_drop:      lda tray                        // jogged: dinner goes on the floor
                beq hall_slide
                lda #0
                sta tray
                lda oxh                         // (a splat where he stands)
                lsr
                lda oxl
                ror
                ldy oy
                jsr splot
                jmp hall_slide
hall_carry:     lda tray                        // empty-handed: pick a dinner up at the hatch (the far left)
                bne hall_to
                lda oxh                         // collect one from the hatch
                bne hall_slide
                lda oxl                         // (the hatch is the first 38 pixels)
                cmp #38
                bcs hall_slide
                inc tray
                ldx #sfx_wit
                jsr sfx
                jmp hall_slide
hall_to:        lda oxh                         // carrying: has he reached the table (beyond x = 255)?
                beq hall_slide
                lda #0                          // served!
                sta tray
                inc served
                lda #$15                        // 150 marks
                jsr addsc
                ldx #sfx_up
                jsr sfx
                ldx #2                          // the gang's Bravado drops by eight
                lda #8
                jsr dent
                lda served                      // three dinners served wins the scene
                cmp #3
                bcc hall_slide
                lda #0
                sta brav
hall_slide:     lda ost                         // show how many in the panel
                cmp #S_FLOOR
                beq !skip+
                lda served
                clc
                adc #16
                sta scr+40+34
!skip:          lda slip                        // still skidding?
                beq hall_new
                dec slip                        // skidding: carried forward two pixels a trip, like it or not
                ldx #0
                lda #2
                jsr fwd
                jmp hall_mate
hall_new:       lda omv                         // walking: has he trodden in custard?
                beq hall_mate
                ldx #0
                jsr onsplat
                bcc hall_mate
                lda #20                         // a skid of twenty trips
                sta slip
                ldx #sfx_lurch
                jsr sfx
hall_mate:      ldx #2                          // the bully in the middle falls for it too
                lda ost+2                       // only while he is just walking about
                bne hall_r
                lda omv+2
                beq hall_r
                jsr onsplat
                bcc hall_r
                lda #S_FLOOR                    // down he goes, for nearly two seconds
                ldy #90
                jsr setst
                lda #3                          // three Bravado
                jsr dent
                ldx #sfx_crash
                jmp sfx
hall_r:         rts

// -------------------------------------------------------------------------------------------------
// onsplat - has actor X trodden in custard?     out: carry set if so (and that patch is wiped up)
// -------------------------------------------------------------------------------------------------
onsplat:        lda oxh,x                       // his x in half pixels
                lsr
                lda oxl,x
                ror
                sta t2
                ldy #5
onsplat_l:      lda splx,y                      // no patch in this slot
                beq onsplat_n
                sec
                sbc t2
                clc
                adc #6                          // within six half-pixels either side...
                cmp #13
                bcs onsplat_n
                lda oy,x
                sec
                sbc sply,y
                clc
                adc #5                          // ...and five lines up or down
                cmp #11
                bcs onsplat_n
                jsr wipe                        // yes: it is wiped up...
                sec                             // ...and he skids
                rts
onsplat_n:      dey                             // the next patch
                bpl onsplat_l
                clc                             // no
                rts

// -------------------------------------------------------------------------------------------------
// where - where patch Y is on the screen
// out: mp = its address on the screen, ptr = the same place in the hall's map (for wiping it up)
// -------------------------------------------------------------------------------------------------
where:          lda sply,y                      // character row = (line - 52) / 8
                sec
                sbc #52
                lsr
                lsr
                lsr
                sta t0                          // character row
                lda #0
                sta mp+1
                lda t0                          // times 40
                asl                             // (row * 5) * 8
                asl
                adc t0
                asl
                asl                             // ...times 8 makes times 40, the top bits going into mp+1
                rol mp+1
                asl
                rol mp+1
                sta mp
                lda splx,y                      // plus the column: half pixels / 4
                lsr
                lsr
                clc
                adc mp
                sta mp
                bcc !skip+
                inc mp+1
!skip:          clc                             // the map starts two rows above the screen's first drawn row, hence -80
                lda mp
                adc #<(hallmap-80)
                sta ptr
                lda mp+1
                adc #>(hallmap-80)
                sta ptr+1
                lda mp+1                        // and the screen itself is at $4000
                ora #>scr
                sta mp+1
                rts

// -------------------------------------------------------------------------------------------------
// wipe - mop up patch Y: put back the three characters of the map, free the slot
// -------------------------------------------------------------------------------------------------
wipe:           sty t3
                jsr where
                ldy #2                          // put the three floor characters back
!loop:          lda (ptr),y
                sta (mp),y
                dey
                bpl !loop-
                ldy t3
                lda #0                          // and free the slot
                sta splx,y
                rts

// -------------------------------------------------------------------------------------------------
// splot - custard lands: A = x in half pixels, Y = line
// It sticks, as three real characters on the floor. There are slots for six patches, used in
// rotation; when all are in use the oldest is mopped up to make room.
// -------------------------------------------------------------------------------------------------
splot:          cmp #22                         // not on the hatch or the table
                bcc splot_x
                cmp #126
                bcs splot_x
                sta t2
                sty t1
                ldy splnext                     // next slot round
                dey
                bpl !skip+
                ldy #5
!skip:          sty splnext
                lda splx,y                      // still in use: mop it up first
                beq !skip+
                jsr wipe                        // six patches at most: the oldest goes
!skip:          lda t2                          // remember where the new one is
                sta splx,y
                lda t1
                sta sply,y
                jsr where                       // and draw it
                ldy #2                          // three characters, side by side
!loop:          tya
                clc
                adc #splat
                sta (mp),y
                dey
                bpl !loop-
                stx t3                          // (sfx uses X)
                ldx #sfx_splsh
                jsr sfx
                ldx t3
splot_x:        rts
splx:           .fill 6, 0                      // the six patches: x in half pixels (0 = slot free)...
sply:           .fill 6, 0                      // ...and line
splnext:        .byte 0

// -------------------------------------------------------------------------------------------------
// drawtray - the hero's tray, a sprite held out in front of him
// -------------------------------------------------------------------------------------------------
drawtray:       lda tray
                beq drawtray_x
                lda ost                         // (not when he is on the floor)
                cmp #S_FLOOR
                beq drawtray_x
                ldx #0
                jsr getx
                lda ofc                         // in front: twelve pixels the way he faces
                bne !skip+
                jsr p12
                jmp !skip++
!skip:          jsr m12
!skip:          lda oy                          // at chest height
                sec
                sbc #36
                ldx #spr_tray
                ldy #7                          // yellow
                jmp put
drawtray_x:     rts
