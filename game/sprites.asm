// HamCom for the Commodore 64 - game/sprites.asm - building and sorting the sprite list. Part of hamcom.asm.

// =================================================================================================
// Sprites: from actors to a sorted list
//
// Every frame "build" turns the actors (hero, bullies, ball, pellets, speech bubbles, the title's
// logo...) into a list of up to 24 sprites - several to a figure, since a figure is taller than one
// 21-line sprite. "m_copy" then sorts the list from the top of the screen down and prepares, for
// every entry, the values the multiplexer will need, in the spare one of two buffers.
//
// The raw list:    rx ry rptr rcol rflg, nraw entries
// rflg bits:       0 = ninth bit of X, 1 = hi-res (not multicolour), 2 = double size
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// put - add one sprite, given a position in the world
// in:  t0/t1 = world x of the figure's centre, A = screen y, X = picture, Y = colour, t3 = flags
// -------------------------------------------------------------------------------------------------
put:            sta t2
                stx put_p+1
                sty qc
                jsr scrx                        // to screen x; nothing to do if it is out of sight
                bcs put_no
                lda qf                          // add the caller's flags to the ninth bit
                ora t3
                sta qf
                lda t3                          // and note that this frame has special sprites
                ora anyf
                sta anyf
put_p:          ldy #0                          // (patched) the picture
                lda t2
                jmp qput
put_no:         rts

// -------------------------------------------------------------------------------------------------
// scrx - world x to screen x
// in:  t0/t1 = world x     out: qx = sprite x, qf = its ninth bit; carry set if out of sight
// -------------------------------------------------------------------------------------------------
scrx:           sec                             // relative to the camera
                lda t0                          // t1:t0 = world x - camera
                sbc camg
                sta t0
                lda t1
                sbc camg+1
                sta t1
                clc
                lda t0
                adc #19                         // +24 border +7 scroll -12 half width
                sta qx
                lda t1
                adc #0
                bmi scrx_no                     // off the left
                cmp #1
                bcc scrx_ok
                bne scrx_no                     // off the right...
                lda qx
                cmp #88                         // ...(x above 343)
                bcs scrx_no
                lda #1                          // in sight, with the ninth bit set
scrx_ok:        sta qf
                clc                             // carry clear: draw it
                rts
scrx_no:        sec                             // carry set: off screen
                rts

// -------------------------------------------------------------------------------------------------
// qput - add one sprite at screen x qx (ninth bit and flags in qf)
// in:  A = y, Y = picture, qc = colour
// -------------------------------------------------------------------------------------------------
qput:           ldx nraw                        // room in the list?
                cpx #maxs
                bcs qput_no
                sta ry,x                        // y
                tya                             // picture
                sta rptr,x
                lda qc                          // colour
                sta rcol,x
                lda qx                          // x and flags, as scrx worked them out
                sta rx,x
                lda qf
                sta rflg,x
                inc nraw                        // one more
qput_no:        rts

// -------------------------------------------------------------------------------------------------
// build - this frame's sprites: every actor, then the extras of the stage, then sort
//
// A standing figure is two sprites, one above the other (y-42 and y-21, the figure's y being at his
// feet); the hero has a third, his blond hair, laid over the top one in yellow. A figure on the
// floor is two sprites side by side. The pictures for each pose come from the img_ tables, which
// have sixteen entries facing right and sixteen facing left.
// -------------------------------------------------------------------------------------------------
build:          lda #0                          // empty list, no special flags
                sta nraw
                sta t3
                sta anyf
                ldx #0
build_obj:      stx mp                          // mp = which actor (0 is the hero)
                lda ost,x                       // a bully who has run right away is not drawn
                cmp #S_FLEE
                bne !skip+
                lda otm,x
                bne !skip+
                jmp build_skip                  // gone
!skip:          cpx #0                          // the hero flickers while he cannot be hurt (but not when he is down)
                bne !skip+
                lda inv                         // (bit 2 of the countdown: four trips shown, four hidden)
                and #4
                beq !skip+
                lda ost
                cmp #S_FLOOR
                beq !skip+
                jmp build_skip
!skip:          ldx mp                          // which pose is he in?
                jsr pose
                sta mp+1                        // pose + facing*16
                and #15                         // pose 10 is flat on the floor
                cmp #10
                bne build_up
                jmp build_lie
build_up:       ldx mp
                jsr getx                        // where is he on the screen? Nowhere: skip him
                jsr scrx
                bcc !skip+
                jmp build_skip
!skip:          ldx mp
                bne build_bul
                lda #7                          // hero: blond head overlay, body, legs
                sta qc
                ldx mp+1
                ldy img_hh,x                    // the head's picture for this pose
                lda oy                          // 42 lines above his feet...
                sec
                sbc #42
                cpx #8                          // ...or 28 when he is ducking (pose 8, either way round)
                beq !skip+
                cpx #24
                bne !skip++
!skip:          clc
                adc #14
!skip:          jsr qput
                lda #6                          // blue blazer: top half...
                sta qc
                ldx mp+1
                ldy img_ht,x
                lda oy                          // 42 lines above his feet
                sec
                sbc #42
                jsr qput
                ldx mp+1                        // ...and legs
                ldy img_hb,x
                lda oy
                sec
                sbc #21
                jsr qput
                jmp build_skip
build_bul:      lda ocol,x                      // a bully, in his own colour
                sta qc
                ldy mp+1
                jsr isbaz                       // Baz, the leader, has pictures of his own
                beq build_baz
                lda img_bb,y                    // an ordinary bully: bottom half (kept on the stack) and top half
                pha
                lda img_bt,y
                bne !skip+
build_baz:      lda img_zb,y                    // Baz: the same from his own tables
                pha
                lda img_zt,y
!skip:          tay                             // Y = the top half's picture
                ldx mp                          // top half
                lda oy,x
                sec
                sbc #42
                jsr qput
                pla
                tay
                ldx mp                          // legs
                lda oy,x
                sec
                sbc #21
                jsr qput
                jmp build_skip
build_lie:      ldx mp
                jsr getx                        // two sprites side by side
                jsr m12
                ldx mp
                lda ocol,x                      // (his colour, kept for the two calls to put)
                sta build_k3+1
                sta build_k4+1
                ldy mp+1
                lda img_bt,y                    // left-hand sprite: a bully's top half, or the hero's
                cpx #0
                bne !skip+
                lda img_ht,y
!skip:          pha
                lda oy,x                        // lying at foot level
                sec                             // one sprite's height above his feet
                sbc #21
                sta t2
                pla                             // X = picture, A = y...
                tax
                lda t2
build_k3:       ldy #0                          // ...Y = colour (written in above)
                jsr put
                ldx mp                          // right-hand sprite: the legs
                jsr getx                        // twelve pixels to the right of his middle
                jsr p12
                ldx mp
                ldy mp+1
                lda img_bb,y                    // a bully's bottom half, or the hero's
                cpx #0
                bne !skip+
                lda img_hb,y
!skip:          pha
                lda oy,x                        // the same height
                sec
                sbc #21
                sta t2
                pla
                tax
                lda t2
build_k4:       ldy #0                          // (colour written in above)
                jsr put
                ldx mp                          // the hero also needs his hair: at whichever end his head is
                bne build_skip
                jsr getx                        // blond head
                lda ofc                         // facing left: his head is at the right-hand end
                beq !skip+
                jsr p12
                jmp !skip++
!skip:          jsr m12                         // facing right: at the left-hand end
!skip:          ldy mp+1
                ldx img_hh,y
                lda oy
                sec
                sbc #21
                ldy #7                          // yellow
                jsr put
build_skip:     ldx mp                          // next actor
                inx
                cpx #nobj
                beq !skip+
                jmp build_obj
!skip:          lda scene                       // the title screen has the big logo instead of extras
                bne !skip+
                jsr tlogo
                jmp sort
!skip:          lda stage                       // playground:
                bne nobll
                lda ballx                       // the football
                sta t0
                lda ballx+1
                sta t1
                ldx #spr_ball1                  // (it spins while it is moving)
                lda ballv
                beq !skip+
                lda ticks                       // every four trips the other picture
                and #4
                beq !skip+
                ldx #spr_ball2
!skip:          lda bally                       // its y (the sprite's top edge)
                sec
                sbc #21
                ldy #1                          // white
                jsr put
nobll:          lda stage                       // bus stop: the splash from the bus's wheel
                cmp #3
                bne nobll_nsp
                jsr splash
nobll_nsp:      lda stage                       // classroom: Sir
                cmp #4
                bne nobll_nsq
                jsr drawsir
nobll_nsq:      lda stage                       // dinner hall: the tray and the flying food
                cmp #5
                bne nobll_nsr
                jsr drawtray
                jsr drawpel
nobll_nsr:      lda bubt                        // speech bubbles are hi-res sprites
                beq sort
                lda #2                          // flag: hi-res
                sta t3
                ldx bubx                        // who is speaking, and which bubble
                ldy bubp
                jsr bubble
                ldx bub2                        // a second speaker at the same time?
                beq !skip+
                lda oy,x                        // his bubble floats above the hero's
                pha                             // (borrow his y for a moment, and put it back afterwards)
                sec
                sbc #14
                sta oy,x
                ldy #spr_bub1                   // "DUH"
                jsr bubble
                ldx bub2
                pla
                sta oy,x
!skip:          lda #0                          // flags back to "ordinary sprite"
                sta t3
                jmp sort                        // the list is complete: sort it

// -------------------------------------------------------------------------------------------------
// bubble - a speech bubble over actor X's head (picture in Y)
// -------------------------------------------------------------------------------------------------
bubble:         sty bubble_b+1
                jsr getx
                lda t0                          // a little to the right of him
                clc
                adc #10
                sta t0
                bcc !skip+
                inc t1
!skip:          lda oy,x                        // and well above
                sec
                sbc #62
bubble_b:       ldx #0                          // (patched) the bubble's picture
                ldy #1                          // white
                jmp put

// -------------------------------------------------------------------------------------------------
// isbaz - is the actor in mp Baz? (actor 3 on the top deck)     out: Z set if so
// -------------------------------------------------------------------------------------------------
isbaz:          lda stage
                eor #2
                bne !skip+
                lda mp
                eor #3
!skip:          rts

// -------------------------------------------------------------------------------------------------
// getx - actor X's world x to t0/t1;  m12, p12 - twelve pixels left or right of that
// -------------------------------------------------------------------------------------------------
getx:           lda oxl,x
                sta t0
                lda oxh,x
                sta t1
                rts
m12:            sec                             // t1:t0 - 12
                lda t0
                sbc #12
                sta t0
                bcs !skip+
                dec t1
!skip:          rts
p12:            clc                             // t1:t0 + 12
                lda t0
                adc #12
                sta t0
                bcc !skip+
                inc t1
!skip:          rts

// -------------------------------------------------------------------------------------------------
// sort - put the list in order, top of the screen first
//
// An insertion sort. It sorts not the sprites but "ord", a list of their numbers, and ord is kept
// from one frame to the next: figures change places slowly, so the list is nearly in order already
// and the sort usually has almost nothing to do.
// -------------------------------------------------------------------------------------------------
sort:           lda nraw                        // a different number of sprites from last frame: start from 0, 1, 2...
                cmp nlast
                beq !skip+
                sta nlast
                ldx #maxs-1                     // ord = 0, 1, 2 ... 23
!loop:          txa
                sta ord,x
                dex
                bpl !loop-
!skip:          ldx #1                          // --- entries 1 upwards, one at a time
sort_i:         cpx nraw
                bcs m_copy                      // all done: on to the second half
                stx t0                          // take entry X out...
                lda ord,x
                sta t1
                tay
                lda ry,y                        // ...(t2 = its y)...
                sta t2
sort_j:         lda ord-1,x                     // ...and move those above it down one place while they are lower on the screen
                tay
                lda ry,y                        // is the one above lower on the screen?
                cmp t2
                bcc sort_put                    // no (or level): this is the place
                beq sort_put
                tya                             // yes: it moves down one...
                sta ord,x
                dex                             // ...and we look at the next one up
                bne sort_j
sort_put:       lda t1                          // drop it into the gap
                sta ord,x
                ldx t0
                inx
                bne sort_i
sort_copy:

// -------------------------------------------------------------------------------------------------
// m_copy - write the sorted list into the spare buffer, with everything the multiplexer needs
//
// For each entry, besides position, picture and colour:
//   send   the line on which the multiplexer is to be called for whichever sprite reuses this
//          hardware sprite. Normally 18 lines down: three before the picture's last, about the time
//          it takes the interrupt routine to reach its first store - so that the change lands on
//          the seam between two pictures stacked one on the other. If the next user starts well
//          below, there is no seam to hit and the call is put off until the picture is quite finished.
//   smsb   $d010 (the eight ninth bits of X) as it must stand once this entry is on screen
//   smc    $d01c (which sprites are multicolour) likewise
//   sxe    $d01d and $d017 (which are double size) likewise
// Entry n goes to hardware sprite 7 - (n and 7), so entries eight apart share one.
// -------------------------------------------------------------------------------------------------
m_copy:         lda ready                       // never touch a buffer waiting to be shown
                bne m_copy
m_copy2:        ldx bak                         // X = start of the spare buffer
                lda nraw                        // how many
                sta scnt,x
                ldy #0                          // hi-res and double-size masks are only worked out
                cpx #0                          // when a bubble or the logo is about, or to wipe
                beq !skip+                      // them out of this buffer afterwards
                iny
!skip:          lda dirt,y                      // special sprites now, or last time this buffer was used?
                ora anyf
                beq !skip+
                lda #$80                        // then the mode masks are done the long way
!skip:          sta slowf
                lda anyf
                sta dirt,y
                ldy #0                          // t1 = ninth bits so far, t2 = multicolour bits, t3 = double-size bits
                sty t1                          // running X high bits, hi-res and size masks
                sty t3
                dey
                sty t2
                iny
m_copy2_l:      cpy nraw                        // all done?
                bcc !far+                       // bcs m_copy2_pad: too far for a branch, so the opposite branch hops over a jump
                jmp m_copy2_pad
!far:
                sty t0                          // t0 = place in the sorted order
                lda ord,y                       // Y = the sprite that belongs there
                tay
                lda rx,y                        // x, picture and colour go across as they are
                sta sx,x
                lda rptr,y
                sta sptrs,x
                lda rcol,y
                sta scol,x
                lda rflg,y                      // (its flags, to be shifted out below)
                sta mp
                lda ry,y
                sta sy,x
                clc                             // its hardware sprite is wanted again 18 lines down
                adc #18
                sta send,x
                ldy t0
                cpy #8
                bcc !skip+
                lda sy,x                        // if the next image starts well after the old one
                sec                             // ends there is no seam to hit, so wait until the
                sbc send-8,x                    // old one is completely finished
                cmp #6
                bcc !skip+
                lda send-8,x
                adc #3
                sta send-8,x
!skip:          tya                             // Y = which of the eight hardware sprites: place and 7
                and #7
                tay
                lsr mp                          // flag bit 0: the ninth bit of X
                lda t1
                and nmask,y                     // clear this sprite's bit...
                bcc !skip+
                ora smask,y                     // ...and set it again if needed
!skip:          sta t1
                sta smsb,x
                bit slowf                       // no special sprites about: the other two masks never change
                bpl m_copy2_nx
                lsr mp                          // flag bit 1: hi-res, so not multicolour
                lda t2
                ora smask,y
                bcc !skip+
                and nmask,y
!skip:          sta t2
                sta smc,x
                lsr mp                          // flag bit 2: double size
                lda t3
                and nmask,y
                bcc !skip+
                ora smask,y
                sta t3
                lda send,x                      // a double-size picture lasts 21 lines longer
                adc #20
                sta send,x
                lda t3
!skip:          sta t3
                sta sxe,x
m_copy2_nx:     inx                             // next place
                ldy t0
                iny
                beq !far+                       // bne m_copy2_l: too far for a branch, so the opposite branch hops over a jump
                jmp m_copy2_l
!far:
m_copy2_pad:    cpy #8                          // fewer than eight: park the rest off screen
                bcs m_copy2_pd
                lda #0                          // x and y of nought: out of sight
                sta sx,x
                sta sy,x
                lda t1                          // and the three register values carried on unchanged
                sta smsb,x
                lda t2
                sta smc,x
                lda t3                          // (double-size bits)
                sta sxe,x
                inx
                iny
                bne m_copy2_pad
m_copy2_pd:     bit slowf                       // leave the rest of the buffer plain
                bpl m_copy2_s                   // (only needed when this buffer has held special sprites)
!loop:          cpy #maxs
                bcs m_copy2_s
                lda #$ff                        // all multicolour
                sta smc,x
                lda #0                          // none double size
                sta sxe,x
                inx
                iny
                bne !loop-
m_copy2_s:      lda bak                         // end markers stop the unrolled code
                clc
                adc nraw
                tax
                lda #255                        // "never": no line number reaches 255 inside the picture
                cpx #8
                bcc m_copy2_done
                sta send-8,x
m_copy2_done:   lda #0
                sta t3
                lda #1                          // the list is complete: irqt may show it
                sta ready
                rts

// -------------------------------------------------------------------------------------------------
// pose - which picture should actor X be showing?
// out: A = pose 0-10, plus 16 if he faces left
//
// Poses: 0 standing, 1-2 stride, 3 shove, 4 winding up, 5 block, 6 talking/laughing, 7 hurt,
// 8 ducking, 9 shock/cheer, 10 flat on the floor.
// -------------------------------------------------------------------------------------------------
pose:           ldy ost,x                       // by state, from posetab...
                lda posetab,y
                cpy #S_IDLE                     // ...except that the three walking states step out,
                beq pose_walk
                cpy #S_FLEE
                beq pose_walk
                cpy #S_CHARGE
                beq pose_walk
                cpy #S_LAUGH                    // and laughing opens and shuts the mouth
                bne pose_f
                lda ticks
                and #8
                beq pose_f0
                lda #6
                bne pose_f
pose_walk:      lda omv,x                       // standing still?
                beq pose_f0
                txa                             // walking: stand, stride, stand, other stride - each actor out of step with the next
                asl                             // (actor number * 4 puts each one a stride out of step)
                asl
                adc ticks
                and #12                         // a four-part cycle, sixteen trips long
                beq pose_f0                     // parts 0 and 2: standing
                cmp #8
                beq pose_f0
                lsr                             // parts 1 and 3: stride 1 and stride 2
                lsr
                lsr
                clc
                adc #1
                bne pose_f
pose_f0:        lda #0
pose_f:         ldy ofc,x                       // facing left: the second half of the picture tables
                beq !skip+
                ora #16
!skip:          rts
posetab:        .byte 0,3,4,1,7,10,9,0,1,8,5,6,9  // pose for each state (S_IDLE ... S_CHEER)
