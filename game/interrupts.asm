// HamCom for the Commodore 64 - game/interrupts.asm - the raster interrupts and the sprite multiplexer. Part of hamcom.asm.

// =================================================================================================
// The interrupt chain
//
// Everything that has to happen at a particular place on the screen is done by raster interrupts,
// chained down the frame: each handler finishes by naming the line and the handler that come next.
//
//    line 10   irqt     swap sprite buffers, load the first eight sprites, take the new split plan
//    playground:  65 irqsk1 (clouds' scroll)  ->  irqsk2 (sky gradient)  ->  97 irqsk3 (school's
//                 scroll, ripple)  ->  168 irqgr (ground's scroll)  ->  muxirq
//    other stages: irqseg, once per range of the split plan (a scroll and a colour for every line)
//                 ->  168 irqgr  ->  muxirq
//    muxirq             the sprite multiplexer: comes back each time a hardware sprite falls free
//    line 241  irqc     the crowd's sprites, the bottom border opened, the frame counted
//    line 255  irqd     25 rows restored, the music played
//
// irq is the one entry point. It saves the registers, acknowledges the video chip and jumps through
// irqv to whichever handler is current; they all leave through irqx.
// =================================================================================================

irq:            sta irqa                        // A goes to zero page (quicker than the stack), X and Y to the stack
                txa
                pha
                tya
                pha
                lda #$ff                        // acknowledge the raster interrupt
                sta $d019
                jmp (irqv)                      // on to the current handler
irqx:           pla                             // irqx: the way out of every handler
                tay
                pla
                tax
                lda irqa
                rti

// -------------------------------------------------------------------------------------------------
// irqt - line 10: the top of the frame
//
// The main loop builds each frame's sprites in a spare buffer and sets "ready" when the list is
// complete; only here, above the picture, are the buffers swapped, so a frame is never shown half
// made. The first eight sprites of the list are loaded into the hardware (sorted top to bottom:
// the highest on screen takes sprite 7, the next sprite 6..., so nearer figures overlap farther
// ones). Sprites nine onwards are the multiplexer's business.
// -------------------------------------------------------------------------------------------------
irqt:           lda ready                       // a new list is waiting:
                beq !skip+
                lda bak                         // swap the buffer on show with the spare
                ldx cur
                stx bak
                sta cur
                lda #0
                sta ready
!skip:          ldx cur                         // X = start of the buffer on show (0 or maxs)
                lda scnt,x                      // how many sprites this frame
                sta t3i
                lda smsb+7,x                    // ninth bits of X as they stand after the eighth sprite
                sta $d010
                lda smc+7,x                     // which of the eight are multicolour
                sta $d01c
                lda sxe+7,x                     // which are double size
                sta $d01d
                sta $d017
        .for (var n=0; n<8; n++) {
                lda sx+n,x                      // list entry n -> hardware sprite 7-n
                sta $d000+2*(7-n)
                lda sy+n,x
                sta $d001+2*(7-n)
                lda scol+n,x
                sta $d027+7-n
                lda sptrs+n,x                   // its picture
                sta ptrs+7-n
        }
                lda #$18                        // the score panel stays still
                sta $d016
                ldy stage                       // the panel's second colour depends on the stage
                lda skm,y
                sta $d022
                lda #0                          // black behind the panel
                sta $d023
                sta $d021
                lda #8                          // the first eight sprites are in place
                sta muxk
                sta yk
                lda segrdy                      // take this frame's split plan, if a whole one is waiting
                beq irqt_keep
                ldx #9                          // ten bytes: how many ranges, their first and last lines, the room flag
!loop:          lda sh_n,x
                sta segn,x
                dex
                bpl !loop-
                lda sh_a                        // the per-line scroll table goes straight into the split routine's code...
                sta irqb1+1
                lda sh_a+1
                sta irqb1+2
                lda sh_c                        // ...as does the per-line colour table...
                sta busl+1
                lda sh_c+1
                sta busl+2
                lda sh_op                       // ...and which register the "scroll" value is written to
                sta irqb2+1
                lda #0                          // the plan has been taken
                sta segrdy
irqt_keep:      lda den                         // between scenes: black, no colour splits
                and #$10
                bne irqt_lit
                setirq(241, irqc)               // straight to the crowd at the bottom
                jmp irqx
irqt_lit:       lda stage
                bne !skip+
                setirq(65, irqsk1)              // playground: clouds first
                jmp irqx
!skip:          cmp #6                          // the paper screens (report, honours board):
                bne !skip+
                lda #1                          // a sheet of white paper, top to bottom
                sta $d021
                setirq(241, irqc)
                jmp irqx
!skip:          lda #0                          // any other stage: start on the split plan
                sta segi
                ldx segs                        // interrupt on the line before the first range
                dex
                stx $d012
                lda #<irqseg                    // (setirq by hand, because the line is in X)
                sta irqv
                lda #>irqseg
                sta irqv+1
                jmp irqx
skm:            .byte 15,2,2,2,7,13,15          // $d022 for the score panel, by stage
coltl:          .byte <(buscol-65),<(buscol-65),<(buscol-65),<(rainc-65),<(roomc-65),<(hallc-65),<(boltc-65)  // per-line colour table for each stage (low bytes)...
colth:          .byte >(buscol-65),>(buscol-65),>(buscol-65),>(rainc-65),>(roomc-65),>(hallc-65),>(boltc-65)  // ...and high bytes. The tables are indexed by raster line, hence the -65
leanl:                                          // per-line scroll tables for the leaning bus: seventeen angles, 128 lines each
        .for (var n=0; n<17; n++) {
                .byte <(leantab-65+n*128)
        }
leanh:
        .for (var n=0; n<17; n++) {
                .byte >(leantab-65+n*128)
        }

// -------------------------------------------------------------------------------------------------
// irqseg - one range of the split plan
//
// The split plan (made by mksegs, taken over by irqt) is a short list of line ranges in which
// something changes on every raster line: the leaning bus, the dusk outside its windows, the
// teacher's glare creeping down the classroom, the wobbling dinner hall. Inside a range this routine
// stays with the beam, giving each line its own sideways shift ($d016) and background colour
// ($d021) from two tables indexed by the line number. Between ranges it goes back to the game.
//
// The table addresses and the register written are patched into the instructions at busl, irqb1
// and irqb2 by irqt. (In the classroom the "shift" table holds wall colours and goes to $d022.)
// -------------------------------------------------------------------------------------------------
irqseg:         ldy segi                        // which range
                lda sege,y                      // its last line goes into the compare at sgend
                sta sgend+1
!loop:          lda $d012                       // wait for its first line
                cmp segs,y
                bcc !loop-
                tax                             // X = the line we are on
                cpy #0
                bne busl
                bit classm                      // a room that does not bend sets its scroll once,
                bpl busl                        // on the blank line under the score panel
                lda wob
                sta $d016
busl:           ldy buscol-65,x                 // the colour for the line about to start (address patched)
irqb1:          lda leantab-65,x                // and its scroll (address patched)
!loop:          cpx $d012                       // wait for it to start...
                beq !loop-
irqb2:          sta $d016                       // ...and change both at once (register patched: $d016, or $d022 in class)
                sty $d021
                inx                             // next line
sgend:          cpx #164                        // end of the range? (patched)
                bcc busl
                cpx #164                        // below the bending part of the picture the room's own scroll returns
                bcc !skip+
                lda wob
                sta $d016
!skip:          ldy segi                        // next range
                iny
                sty segi
                cpy segn                        // that was the last: on to the ground split
                bcs sgend_last
                ldx segs,y                      // interrupt on the line before it starts
                dex
                stx $d012
                cpx $d012                       // still time to leave and come back?
                beq sgend_late
                bcs sgend_out
sgend_late:     lda #$ff                        // too late for an interrupt: acknowledge and carry straight on
                sta $d019
                jmp irqseg
sgend_out:      jmp irqx
sgend_last:     setirq(168, irqgr)              // then the ground split and the multiplexer
                jmp irqx
t3i:            .byte 0                         // sprites in this frame's list (irqt's copy of scnt)

// -------------------------------------------------------------------------------------------------
// irqsk1, irqsk2, irqsk3, irqgr - the playground's three layers
//
// The playground is three strips of the same character screen, each with its own fine scroll in
// $d016: clouds (line 66), school (line 98) and ground (line 169). Changing $d016 in mid-screen is
// only clean if it is done while the beam is in the border, which is what the short delay loops
// are for. Between the cloud and school splits the sky gets a new background colour on each line
// where its gradient changes.
// -------------------------------------------------------------------------------------------------
irqsk1:
!loop:          lda $d012                       // wait for line 66
                cmp #66
                bcc !loop-
                ldx #8                          // ...and for the beam to reach the right-hand border
!loop:          dex
                bne !loop-
                lda kfin                        // the clouds' fine scroll
                sta $d016
                lda grad                        // first colour of the sky
                sta $d021
                setirq(grad0-1, irqsk2)         // back when the gradient starts to change
                jmp irqx
irqsk2:
irqsk2_l:       ldx $d012                       // X = the line being drawn
                cpx #grad1                      // past the last change?
                bcs irqsk2_e
                lda grad-66,x                   // fetch the next line's colour, then wait for it
!loop:          cpx $d012
                beq !loop-
                sta $d021
                bne irqsk2_l
irqsk2_e:       setirq(97, irqsk3)              // next stop: the school, line 98
                jmp irqx
irqsk3:
!loop:          lda $d012                       // wait for line 98
                cmp #98
                bcc !loop-
                ldx #5                          // hide the change in the right-hand border
!loop:          dex
                bne !loop-
                lda sfin                        // the school's fine scroll
                sta $d016
                lda #2                          // red brick
                sta $d022
                lda #14                         // light blue behind it
                sta $d021
                lda ripon                       // a comeback is rippling: a different shift on every line of the school
                beq muxgo
irqsk3_r:       ldx $d012
                cpx #160
                bcs irqsk3_q
                lda riptab-98,x                 // next line's shift (ripple fills riptab)
!loop:          cpx $d012                       // wait for that line
                beq !loop-
                sta $d016
                bne irqsk3_r
irqsk3_q:       lda sfin                        // back to the plain scroll
                sta $d016
muxgo:          setirq(168, irqgr)              // next stop: the ground, line 169
                jmp irqx
irqgr:
!loop:          lda $d012                       // wait for line 169
                cmp #169
                bcc !loop-
                lda gfin                        // the ground's fine scroll
                sta $d016
                lda grb                         // and the ground's two colours
                sta $d021
                lda grm
                sta $d022

// -------------------------------------------------------------------------------------------------
// muxirq - the sprite multiplexer
//
// The video chip has eight sprites; the game shows up to twenty-four. The main loop sorts them by
// height (build), and each hardware sprite is used again for the next figure down the screen as
// soon as the last line of its previous picture has been drawn.
//
// Re-using a sprite is done in two halves, because the chip looks at the registers at different
// moments:
//   early  The Y position only matters on the line where a sprite starts. So once the old picture
//          has started, the new Y can already be written - any time in the 21 lines it takes to draw.
//   runm   Picture, colour and X must change on the seam: after the old picture's last line and
//          before the new one's first. This is the half with a deadline.
//
// After each pass the routine asks for an interrupt on the next line where there is something to
// do (the end of the picture that the next sprite in the list is waiting for), and leaves. If that
// line is fewer than two away it stays and does the work now.
//
//   muxk  sprites placed so far (list index of the next one for runm)
//   yk    sprites whose Y has been written (early is always level with or ahead of runm)
// -------------------------------------------------------------------------------------------------
muxirq:         jsr early                       // write any Y positions that can go in now
muxirq_next:    lda #255                        // t2i = the line to come back on (255: no more to do)
                sta t2i
                lda muxk                        // anything left in the list?
                cmp t3i
                bcs !skip+
                clc
                adc cur
                tax
                lda send-8,x                    // the line its hardware sprite falls free
                cpy muxk                        // Y still holds the early counter
                bne muxirq_due
                lda sy-8,x                      // nothing prepared: come back once it starts
                clc
                adc #3
muxirq_due:     sta t2i
!skip:
muxirq_spr:     lda t2i
                cmp #239                        // nothing more inside the picture
                bcs muxirq_last
                lda $d012                       // is that line at least two away?
                clc
                adc #2
                cmp t2i
                bcs !skip+
                lda t2i                         // yes: interrupt there
muxirq_set:     sta $d012
                lda #<muxirq
                sta irqv
                lda #>muxirq
                sta irqv+1
                jmp irqx
!skip:          lda yk                          // no: do it now. If the Y is not in yet (early must go first), go round again
                cmp muxk
                beq muxirq
                jsr runm                        // otherwise change picture, colour and X
                jmp muxirq
muxirq_last:    setirq(241, irqc)               // the picture is done: the crowd is next
                lda $d012                       // has that line gone by while we were busy? Then nothing is
                cmp #241                        // waiting to fire, and the crowd's turn is taken here and now
                bcc !skip+
                lda $d019
                lsr
                bcs !skip+
                jmp irqc
!skip:          jmp irqx
t2i:            .byte 0                         // the multiplexer's next line

// -------------------------------------------------------------------------------------------------
// early - write the Y position of every sprite whose hardware sprite has started its old picture
// out: Y = yk = sprites whose Y is now in
// -------------------------------------------------------------------------------------------------
early:          lda t3i                         // the list's length goes into the compare below
                sta early_c+1
                ldy yk                          // Y = next sprite in the list, X = the same within the buffer on show
                tya
                clc
                adc cur
                tax
early_e:
early_c:        cpy #0                          // (patched) end of the list?
                bcs early_x
                lda sy-8,x                      // has the sprite eight places up the list - the previous user of this
                cmp $d012                       // hardware sprite - started drawing yet?
                bcs early_x
                lda hwy-8,y                     // yes: low byte of that hardware sprite's Y register
                sta early_w+1
                lda sy,x                        // the new Y
early_w:        sta $d001                       // (address patched)
                inx
                iny
                bne early_e
early_x:        sty yk
                rts
yk:             .byte 0
hwy:                                            // Y register ($d001, $d003...) for each place in the list: sprite 7 first, then 6...
        .for (var n=0; n<24; n++) {
                .byte 1+2*(7-(n&7))
        }

// -------------------------------------------------------------------------------------------------
// runm - the late half: picture, colour and X for the next sprite in the list - and for those after
// it, for as long as their hardware sprites are already free
//
// One unrolled copy of the code for each hardware sprite (33 bytes, 42 cycles), entered by a
// calculated jump and falling from one copy to the next. Speed matters: two figures side by side
// free their sprites on the same line, and both must be changed before the next pictures start.
// The ninth-bit and mode registers hold bits for all eight sprites at once, so the list carries a
// complete register value for every entry (worked out in build), ready to be stored whole.
// -------------------------------------------------------------------------------------------------
runm:           lda muxk                        // which hardware sprite is next: 7 - (muxk and 7)
                and #7
                tay
                lda slotl,y                     // entry point of its copy
                sta runm_j+1
                lda sloth,y
                sta runm_j+2
                lda muxk                        // X = the sprite's place in the buffer on show
                clc
                adc cur
                tax
runm_j:         jmp slots                       // (address patched)
slots:
        .for (var n=0; n<4; n++) {
                lda sptrs,x                     // picture
                sta ptrs+7-n
                lda scol,x                      // colour
                sta $d027+7-n
                lda sx,x                        // X, low eight bits
                sta $d000+2*(7-n)
                lda smsb,x                      // ninth bits of all eight
                sta $d010
                inx                             // next in the list
                lda $d012                       // is its hardware sprite free as well?
                cmp send-8,x
                bcc runx                        // no: finished for now
        }
                jmp slotsb
runx:           lda smc-1,x                     // bubbles and logo letters change these
                sta $d01c
                lda sxe-1,x
                sta $d01d
                sta $d017
                txa                             // remember how far down the list we are
                sec
                sbc cur
                sta muxk
                rts
slotsb:
        .for (var n=4; n<8; n++) {
                lda sptrs,x                     // the same for hardware sprites 3 to 0
                sta ptrs+7-n
                lda scol,x                      // colour
                sta $d027+7-n
                lda sx,x                        // X
                sta $d000+2*(7-n)
                lda smsb,x                      // ninth bits
                sta $d010
                inx
                lda $d012                       // is the next one's hardware sprite free too?
                cmp send-8,x
                bcc runy                        // no: finished for now
        }
                jmp slots                       // round to sprite 7 again
runy:           jmp runx                        // (a stepping stone: runx is out of a branch's reach from down here)
        .const slotsz  = 33                     // bytes in one copy
slotl:          .byte <slots, <(slots+slotsz), <(slots+2*slotsz), <(slots+3*slotsz), <slotsb, <(slotsb+slotsz), <(slotsb+2*slotsz), <(slotsb+3*slotsz)  // entry points of the eight copies (low bytes)
sloth:          .byte >slots, >(slots+slotsz), >(slots+2*slotsz), >(slots+3*slotsz), >slotsb, >(slotsb+slotsz), >(slotsb+2*slotsz), >(slotsb+3*slotsz)
                .errorif *-slotsb != 4*slotsz+6+16, "slot size"
smask:          .byte 128,64,32,16,8,4,2,1      // the bit for a list entry's hardware sprite (7 down to 0)...
nmask:          .byte $7f,$bf,$df,$ef,$f7,$fb,$fd,$fe  // ...and everything but that bit

// -------------------------------------------------------------------------------------------------
// irqc - line 241: the crowd, the open border, the end of the frame
//
// Under the picture stands a row of up to eight onlookers. They are sprites in the bottom border,
// which normally shows nothing: the border is "opened" by switching the screen from 25 rows to 24
// on lines 248-250. With 24 rows the chip would close the frame at line 247, but that moment has
// passed; with 25 it would do so at 251, but by then it has been told there are only 24. It never
// closes, and sprites stay visible all the way down. (irqd puts 25 rows back for the next frame.)
//
// This is also where a frame is counted: the main loop waits on "frame".
// -------------------------------------------------------------------------------------------------
irqc:
        .for (var n=0; n<8; n++) {
                lda crowdy+n                    // a sprite's Y only counts when it starts, so the crowd's can
                sta $d001+n*2                   // go in while the last of the players' sprites is still on show
        }
!loop:          lda $d012                       // ... which is over once line 241 has been drawn
                cmp #241
                beq !loop-
                lsr bdone                       // the border has not been opened yet this frame
        .for (var n=0; n<8; n++) {
                lda crowdx+n                    // X, picture and colour for the eight onlookers
                sta $d000+n*2
                lda crowdp+n
                sta ptrs+n
                lda crowdc+n
                sta $d027+n
                lda $d012                       // running late? (The title's speech takes a third of the processor.)
                cmp #248                        // Then the border is opened between two sprites, in good time
                bcc !skip+
                jsr border
!skip:
        }
                lda crowdm                      // their ninth bits
                sta $d010
                lda #$ff                        // all multicolour, none double size
                sta $d01c
                lda #0
                sta $d01d
                sta $d017
// The waits below only ever wait while the beam is where it is expected to be (lines 241 on).
// Waiting for a line to EQUAL a number, or for one that has already gone by, would hang for a
// whole frame with the picture in the wrong colours - which is what speech did to the title.
!loop:          lda $d012                       // wait for line 248 (if the beam is still above it)
                cmp #248
                bcs !skip+
                cmp #241
                bcs !loop-
!skip:          jsr border                      // the usual moment
!loop:          lda $d012                       // the wall's colour starts just under the picture
                cmp #250
                bcs !skip+
                cmp #241
                bcs !loop-
                bcc irqc_late
!skip:          bne irqc_late
                ldx #9                          // line 250 exactly: wait for the beam to get to the border
!loop:          dex
                bne !loop-
irqc_late:      lda #11                         // the wall the crowd leans on
                sta $d021
                inc frame                       // one frame done: wakes the main loop
                lda #$ff                        // acknowledge
                sta $d019
                setirq(255, irqd)               // last stop: line 255
                lda $d011                       // is line 255 still to come? If it has gone, no interrupt will
                bmi irqc_now                    // fire for it, so its work is done here and now
                lda $d012                       // (the ninth bit of the line number is clear: compare the other eight)
                cmp #255
                bcc irqc_x
irqc_now:       lda #$ff                        // gone: clear any interrupt that is waiting and carry straight on
                sta $d019
                jmp irqd
irqc_x:         jmp irqx

// -------------------------------------------------------------------------------------------------
// irqd - line 255: put back 25 rows, play the music
// The music is called once a frame, which on an NTSC machine would be a fifth too fast: there it
// sits out one frame in six.
// -------------------------------------------------------------------------------------------------
irqd:           lda den                         // $1b: 25 rows, picture on ($0b while a scene is being drawn)
                sta $d011
                lda ntsc                        // five beats of the tune to six frames, to keep its tempo
                beq !skip+
                dec ntm                         // NTSC: is this the frame to sit out?
                bne !skip+
                lda #6
                sta ntm
                bne !skip++
!skip:          jsr music
!skip:          inc mdone                       // tells the main loop the tune has had its turn
                setirq(10, irqt)                // and so round to the top of the next frame
                jmp irqx
