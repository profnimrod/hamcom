// HamCom for the Commodore 64 - game/classroom.asm - the classroom. Part of hamcom.asm.

// =================================================================================================
// The classroom (stage 4)
//
// Sir chalks a question on the board and three answers, A, B and C. Three mats on the floor carry
// the same letters: be standing on the right one when the chalk line runs out. Meanwhile the back
// row flick pellets, which must be ducked - and Sir turns round now and then, when anyone caught
// moving is in trouble. A right answer shocks the gang and dents their Bravado; a wrong one costs
// Grit and cheers them up.
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// classcs - character set for the classroom or the dinner hall
// The first 64 characters (letters and digits) are shared with the playground's set; the room's
// own shapes are kept in the RAM under the I/O area and fetched by bankcp.
// -------------------------------------------------------------------------------------------------
classcs:        lda #4                          // (note what is in the second set now)
                sta in78
                ldx #0
!loop:          lda $4800,x                     // the shared letters
                sta $7800,x
                lda $4900,x
                sta $7900,x
                inx
                bne !loop-
                lda #<$7a00                     // the room's characters go in after them
                sta mp
                lda #>$7a00
                sta mp+1
                ldy stage
                cpy #5
                beq classcs_hall
                lda #<bankcls                   // classroom: its shapes are at bankcls
                sta ptr
                lda #>bankcls
                sta ptr+1
                ldx #6                          // classroom: six slices of 128 bytes
                bne !skip+
classcs_hall:   lda #<bankhal
                sta ptr
                lda #>bankhal
                sta ptr+1
                ldx #8                          // dinner hall: eight
!skip:          jsr bankcp
                lda #0                          // (the set's last byte doubles as the open border's pattern: keep it blank)
                sta $7fff
                rts

// -------------------------------------------------------------------------------------------------
// bankcp - copy X slices of 128 bytes out of the RAM underneath the I/O chips
// in:  ptr = source in $d000-$dfff, mp = destination, X = number of slices
//
// The 4K at $d000 is two things at once: the video, sound and timer chips, and ordinary RAM beneath
// them, which the processor can only see by switching the chips out ($01 = $34). While they are out
// no interrupt routine can work, so interrupts are held off - and to keep that harmless each slice
// is copied in the quiet stretch just after the music has played, far from the next raster split.
// -------------------------------------------------------------------------------------------------
bankcp:         stx t3
bankcp_f:       lda #0                          // wait for the music's turn to be over
                sta mdone
!loop:          lda mdone
                beq !loop-
                ldy #0
                sei
                lda #$34                        // chips out: RAM everywhere
                sta $01
!loop:          lda (ptr),y                     // 128 bytes
                sta (mp),y
                iny
                bpl !loop-
                lda #$35                        // chips back
                sta $01
                cli
                clc                             // on to the next slice
                lda ptr                         // source on 128...
                adc #128
                sta ptr
                bcc !skip+
                inc ptr+1
                clc
!skip:          lda mp                          // ...and destination
                adc #128
                sta mp
                bcc !skip+
                inc mp+1
!skip:          dec t3
                bne bankcp_f
                rts

// -------------------------------------------------------------------------------------------------
// classin - set the classroom up: wall colours, Sir at the board, the first question
// -------------------------------------------------------------------------------------------------
classin:        lda #8                          // floor colours
                sta grb
                lda #9
                sta grm
                ldx #99                         // the walls as they are before Sir's glare falls on them
!loop:          lda walln,x
                sta wallc,x
                dex
                bpl !loop-
                lda #0                          // Sir with his back turned, no pellets flying
                sta teach
                sta glare
                sta pact
                sta pact+1
                sta matsel
                lda #180                        // he will turn round in three and a half seconds or so
                sta teacht
                lda #100
                sta teachx
                jsr rand                        // start somewhere in the sixteen questions
                and #15
                sta qnum
                jmp askq

// -------------------------------------------------------------------------------------------------
// pupils - starting places in the classroom: the hero mid-floor, two bullies in the back row
// -------------------------------------------------------------------------------------------------
pupils:         lda #150                        // the hero
                sta oxl
                ldx #2                          // (seat: X = which bully, A = x, Y = y)
                lda #24
                ldy #214
                jsr seat
                ldx #4                          // (bullies 2 and 4 are the back row)
                lda #40
                ldy #232
                jsr seat
                lda #1                          // (the second sits beyond x = 255)
                sta oxh+4
                lda #5                          // both in green
                sta ocol+2
                sta ocol+4
                rts

// -------------------------------------------------------------------------------------------------
// askq - the next question
// Each question is 40 bytes: 22 letters of question, then three six-letter answers, the right one
// first. The text is laid out in bline - two rows of 24 characters, as they will appear on the
// board - with the right answer under a mat chosen at random, ready for Sir to chalk up.
// -------------------------------------------------------------------------------------------------
askq:           lda qnum                        // questions come round in order, sixteen of them
                clc
                adc #1
                and #15
                sta qnum
                tax
                lda #<quiz                      // find its 40 bytes
                sta ptr
                lda #>quiz
                sta ptr+1
!loop:          dex                             // 40 bytes a question
                bmi !skip+
                clc
                lda ptr
                adc #40                         // ptr = quiz + 40 * question number
                sta ptr
                bcc !loop-
                inc ptr+1
                bne !loop-
!skip:          ldx #47                         // clear the layout
                lda #0
!loop:          sta bline,x
                dex
                bpl !loop-
                ldy #21                         // first row: the question
!loop:          lda (ptr),y
                sta bline+1,y
                dey
                bpl !loop-
askq_rn:        jsr rand                        // where does the right answer go?
                and #3
                cmp #3
                beq askq_rn
                sta right_
                ldy #22                         // the right answer goes under that mat...
                jsr answer
                lda right_                      // ...and the two wrong ones under the others
                jsr nextmat                     // the mat after the right one gets the first wrong answer (at byte 28 of the question)...
                ldy #28
                jsr answer
                lda right_                      // ...and the mat after that the second (at byte 34)
                jsr nextmat
                jsr nextmat
                ldy #34
                jsr answer
                ldx #23                         // wipe the board
                lda #0
!loop:          sta scr+4*40+8,x
                sta scr+6*40+8,x
                sta scr+8*40+8,x
                dex
                bpl !loop-
                sta lphase                      // phase 0: Sir is writing
                sta wpos
                sta wsub
                rts

// -------------------------------------------------------------------------------------------------
// nextmat - the mat after A (0, 1, 2, 0...)
// -------------------------------------------------------------------------------------------------
nextmat:        clc
                adc #1
                cmp #3
                bcc !skip+
                lda #0
!skip:          rts

// -------------------------------------------------------------------------------------------------
// answer - lay out one answer: its mat's letter and six letters from (ptr),Y, in mat A's slot
// -------------------------------------------------------------------------------------------------
answer:         pha                             // each slot is eight characters wide
                asl
                asl
                asl
                tax
                pla
                clc
                adc #33                         // "A", "B" or "C"
                sta bline+24,x
                lda #6                          // then six letters of the answer
                sta t2
!loop:          lda (ptr),y
                sta bline+26,x                  // into the line being built for the board
                iny
                inx
                dec t2
                bne !loop-
                rts

// -------------------------------------------------------------------------------------------------
// chalk - Sir writes one more stroke
// The letter being written has a character of its own (number 254), whose shape is the real
// letter's seen through a mask that uncovers two more columns of pixels every trip. After four
// trips the real letter is put on the board and character 254 moves on to the next.
// -------------------------------------------------------------------------------------------------
chalk:          ldx wpos                        // next place on the board
!loop:          cpx #48
                bcs chalk_done
                lda bline,x                     // nothing to write here?
                bne chalk_wr
                inx                             // skip the gaps
                stx wpos
                lda #0
                sta wsub
                beq !loop-
chalk_wr:       sta t0                          // the letter's shape: $4800 + 8 * its number
                lda #0
                sta t1
        .for (var rep=0; rep<3; rep++) {
                asl t0
                rol t1
        }
                lda t0                          // ptr = its eight bytes
                sta ptr
                lda t1
                clc
                adc #$48
                sta ptr+1
                ldx wsub                        // how much of it shows so far
                lda cmask,x
                sta t2
                ldy #7
!loop:          lda (ptr),y
                and t2
                sta $7ff0,y                     // character 254
                dey
                bpl !loop-
                lda wsub                        // first stroke: put character 254 on the board, and scratch
                bne !skip+
                ldy wpos
                lda #254                        // (character 254 is the one being redrawn stroke by stroke)
                jsr bput
                lda sfxt                        // a scratch of chalk, unless a sound is already playing
                bne !skip+
                ldx #sfx_chalk
                jsr sfx
!skip:          inc wsub                        // one more stroke
                lda wsub
                cmp #4                          // the letter is complete: write it properly
                bne chalk_r
                ldy wpos
                lda bline,y
                jsr bput
                lda #0                          // and on to the next place
                sta wsub
                inc wpos
chalk_r:        rts
chalk_done:     lda #1                          // all written: start the clock
                sta lphase
                lda #240                        // the time allowed...
                sta ltime
                ldx #23                         // ...drawn as a line of chalk under the board
                lda #3
!loop:          sta scr+8*40+8,x
                dex
                bpl !loop-
                rts
cmask:          .byte $c0,$f0,$fc,$ff           // two, four, six, then all eight columns

// -------------------------------------------------------------------------------------------------
// bput - put character A at place Y of the board (0-23 first row, 24-47 second)
// -------------------------------------------------------------------------------------------------
bput:           cpy #24
                bcs !skip+
                sta scr+4*40+8,y
                rts
!skip:          sta scr+6*40+8-24,y
                rts
bline:          .fill 48, 0                     // the board's two rows as they will read when written

// -------------------------------------------------------------------------------------------------
// lesson - the classroom, once a trip
// lphase 0: Sir writes (only while his back is turned)   1: the hero has until the chalk line
// runs out   2: a pause to show the result, then the next question
// -------------------------------------------------------------------------------------------------
lesson:         jsr pellets                     // the back row's pellets
                lda lphase
                bne lesson_ans
                lda teach                       // he can only write with his back turned
                beq !far+                       // bne lesson_sir: too far for a branch, so the opposite branch hops over a jump
far_lesson_sir: jmp lesson_sir
!far:
                jsr chalk
                jmp lesson_sir
lesson_ans:     cmp #1
                beq !far+                       // bne lesson_res: too far for a branch, so the opposite branch hops over a jump
                jmp lesson_res
!far:
                lda ticks                       // phase 1: the clock runs at half speed
                and #1
                bne far_lesson_sir              // to lesson_sir, by way of the jump at far_lesson_sir (it is out of reach from here too)
                dec ltime
                beq lesson_mark
                lda ltime                       // the chalk line shortens
                ldx #0
!loop:          cmp #10                         // one character of chalk line for every ten counts
                bcc !skip+
                sbc #10
                inx
                bne !loop-
!skip:          lda #0
                cpx #24
                bcs far_lesson_sir              // to lesson_sir, by way of the jump at far_lesson_sir (it is out of reach from here too)
                sta scr+8*40+8,x
                lda ltime                       // the last few seconds tick
                cmp #60
                bcs lesson_sir
                and #7                          // (every eighth trip of the last sixty)
                bne lesson_sir
                ldx #sfx_tick
                jsr sfx
                jmp lesson_sir
lesson_mark:    lda #2                          // time up: mark it
                sta lphase
                lda #70
                sta ltime
                jsr whichm                      // is he on the right mat (and on his feet)?
                cmp right_
                bne lesson_bad
                lda ost
                cmp #S_FLOOR
                beq lesson_bad
                lda #$10                        // yes: 100 marks...
                jsr addsc
                ldx #2                          // ...one of the back row is shocked...
                lda ost+2                       // (bully 2, or bully 4 if 2 is already down)
                cmp #S_FLOOR
                bne !skip+
                ldx #4
!skip:          lda #S_SHOCK                    // for 70 trips
                ldy #70
                jsr setst
                lda #7                          // ...and the gang lose seven Bravado
                jsr dent
                ldx #sfx_up
                jsr sfx
                jmp lesson_sir
lesson_bad:     lda brav                        // no:
                clc
                adc #3
                cmp #41
                bcc !skip+
                lda #40
!skip:          sta brav
                lda #S_LAUGH                    // they laugh
                sta ost+2
                sta ost+4
                lda #60
                sta otm+2
                sta otm+4
                lda grit                        // and it costs a point of Grit (but never the last)
                cmp #2
                bcc !skip+
                dec grit
!skip:          lda #1                          // show it in the panel
                sta hudd
                ldx #sfx_down
                jsr sfx
                jmp lesson_sir
lesson_res:     dec ltime                       // phase 2: wait, then ask again
                bne lesson_sir
                jsr askq
lesson_sir:     dec teacht                      // --- Sir: at the board (0), turning (1), watching (2)
                bne lesson_mat
                lda teach
                beq lesson_turn
                cmp #1
                beq lesson_look
                lda #0                          // back to the board for three or four seconds
                sta teach
                jsr rand
                and #63
                adc #180
                sta teacht
                jmp lesson_mat
lesson_turn:    lda #1                          // he starts to turn: a warning tick
                sta teach
                lda #40
                sta teacht
                ldx #sfx_tick
                jsr sfx
                jmp lesson_mat
lesson_look:    lda #2                          // he watches for a couple of seconds
                sta teach
                lda #110
                sta teacht
lesson_mat:     jsr whichm                      // light up the mat he is standing on
                clc
                adc #1
                cmp matsel
                beq lesson_r
                pha
                ldx matsel                      // the old one back to white
                lda #9
                jsr paint
                pla
                sta matsel
                tax
                lda #15                         // the new one yellow
                jsr paint
lesson_r:       rts

// -------------------------------------------------------------------------------------------------
// whichm - which mat is the hero standing on?     out: A = 0, 1 or 2 (thirds of the floor)
// -------------------------------------------------------------------------------------------------
whichm:         lda oxh                         // beyond x = 255: the right-hand mat
                bne whichm_c
                lda oxl
                cmp #104                        // below 104: the left-hand one
                bcc whichm_a
                cmp #208                        // below 208: the middle one
                bcc whichm_b
whichm_c:       lda #2
                rts
whichm_b:       lda #1
                rts
whichm_a:       lda #0
                rts

// -------------------------------------------------------------------------------------------------
// paint - colour mat X (1-3; 0 = none) with A: a patch of colour memory 12 characters by 8
// -------------------------------------------------------------------------------------------------
paint:          cpx #0
                beq paint_x
                ldy matc-1,x                    // its left-hand column
                ldx #12
paint_l:
        .for (var q=0; q<8; q++) {
                sta $d800+(17+q)*40,y
        }
                iny
                dex
                bne paint_l
paint_x:        rts
matc:           .byte 1,14,27                   // left-hand columns of the three mats

// -------------------------------------------------------------------------------------------------
// classview - Sir's glare
// The classroom's walls get their colour from a table with an entry for each raster line (wallc,
// fed to $d022 by irqseg). When Sir turns round, six more lines a trip are switched to the red set
// (wallr), so a red shadow runs down the room; when he goes back to the board it drains away
// upwards (walln). "glare" is how many lines are red.
// -------------------------------------------------------------------------------------------------
classview:      lda teach                       // at the board: let it fade
                beq classview_fade
                lda glare                       // all 96 lines red already?
                cmp #96
                bcs classview_x
                ldy #6                          // six more lines of the red wall each trip
                ldx glare
!loop:          lda wallr,x
                sta wallc,x
                inx                             // wallc is what the raster interrupt shows
                dey
                bne !loop-
                stx glare
classview_x:    rts
classview_fade: lda glare                       // none left?
                beq classview_x
                ldy #6                          // six lines back to the ordinary wall, from the bottom up
                ldx glare
!loop:          dex
                lda walln,x
                sta wallc,x                     // the ordinary colour back
                dey
                bne !loop-
                stx glare
                rts

// -------------------------------------------------------------------------------------------------
// backrow - what a back-row bully does (actor X): keep level with the hero, flick when Sir is not looking
// in: ady/sdy = how far the hero is above or below him, and which
// -------------------------------------------------------------------------------------------------
backrow:        lda #0
                sta omv,x
                lda sdy
                sta t3
                lda ady                         // not level with him yet: sidle up or down, a pixel every other trip
                cmp #3                          // (within three lines will do)
                bcc backrow_al
                lda ticks
                and #1
                bne backrow_r
                lda #1                          // walking
                sta omv,x
                lda t3                          // which way?
                bne backrow_up
                lda oy,x                        // down, as far as y = 240
                cmp #240
                bcs backrow_r
                inc oy,x
                rts
backrow_up:     lda oy,x                        // up, as far as y = 207
                cmp #207
                bcc backrow_r
                dec oy,x
                rts
backrow_al:     lda teach                       // level. Flick only if: Sir has his back turned,
                bne backrow_r
                lda ocd,x                       // this bully has got his breath back,
                bne backrow_r
                lda atk                         // nobody else is in mid-attack,
                bne backrow_r
                lda adx                         // the hero is not right on top of him,
                cmp #30
                bcc backrow_r
                lda fgap                        // and the last pellet was long enough ago
                bne backrow_r
                lda #34
                sta atk
                lda #S_WIND                     // then wind up: the flick itself follows when the wind-up ends
                ldy #28
                jmp setst
backrow_r:      rts

// -------------------------------------------------------------------------------------------------
// flick - bully X lets fly: a pellet in class, custard in the dinner hall
// -------------------------------------------------------------------------------------------------
flick:          ldy day                         // the flicking comes thicker and faster as the week goes on
                lda flks,y
                ldy stage                       // custard is heavier than ink: half as often
                cpy #5
                bne !skip+
                asl
!skip:          sta fgap
                lda #S_SHOVE                    // his arm goes out
                ldy #14
                jsr setst
                ldy #0                          // two pellets can be in the air: one for each side of the room
                cpx #3
                bcc !skip+
                iny
!skip:          lda #1                          // flying
                sta pact,y
                lda oxh,x                       // from where he stands (pellets are kept in half pixels, so that x fits a byte)
                lsr
                lda oxl,x
                ror
                sta pelx,y
                lda oy,x
                sta pely,y
                lda ofc,x                       // the way he faces
                sta pdir,y
                txa                             // whose it is
                sta powner,y
                lda #58                         // how far custard flies
                sta plife,y
                ldx #sfx_shove
                jsr sfx
                ldx powner,y
                rts

// -------------------------------------------------------------------------------------------------
// pellets - move the pellets and see what they hit
//
// A pellet that reaches the hero: ducked, it flies on (and may hit the bully opposite, which is
// worth marks); blocked, it is stopped; otherwise it hurts. Ducking and blocking both earn Wit.
// In the dinner hall a missile only flies so far, then drops and leaves a slippery splat.
// -------------------------------------------------------------------------------------------------
pellets:        lda fgap                        // the pause between flicks runs down
                beq !skip+
                dec fgap
!skip:          ldy #1
pellets_l:      sty t2
                lda pact,y                      // not in use
                bne !far+                       // beq pellets_n: too far for a branch, so the opposite branch hops over a jump
                jmp pellets_n
!far:
                lda pdir,y                      // rightwards...
                bne pellets_lf
                lda pelx,y
                clc
                adc #1
                adc fast
                cmp #160                        // ...off the edge of the room?
                bcc !far+                       // bcs pellets_off: too far for a branch, so the opposite branch hops over a jump
far_pellets_off:
                jmp pellets_off
!far:
                bcc pellets_mv
pellets_lf:     lda pelx,y                      // ...or leftwards
                sec
                sbc #1
                sec
                sbc fast
                bcc far_pellets_off             // to pellets_off, by way of the jump at far_pellets_off (it is out of reach from here too)
pellets_mv:     sta pelx,y
                lda stage                       // custard has a range
                cmp #5
                bne pellets_air
                lda plife,y                     // one trip less to fly
                sec
                sbc #1
                sta plife,y
                bne pellets_air
                lda pely,y                      // it drops, and it sticks
                pha                             // splot wants A = x in half pixels, Y = line
                lda pelx,y
                tax
                lda #0                          // the missile is finished
                sta pact,y
                pla
                tay
                lda t2                          // splot borrows this
                pha
                txa
                jsr splot
                pla
                sta t2
                jmp pellets_n
pellets_air:    lda pact,y                      // already ducked under: only the far bully to worry about
                cmp #2
                beq pellets_mate
                ldx #0                          // has it reached the hero?
                jsr phit
                bcc pellets_n
                lda ost                         // it has: is he ducking?
                cmp #S_DUCK
                bne pellets_nd
                lda #2                          // then it carries on
                sta pact,y
                jsr gainwit
                jmp pellets_n
pellets_nd:     cmp #S_BLOCK                    // blocking?
                bne pellets_hit
                lda #0
                sta pact,y
                jsr gainwit
                jmp pellets_n
pellets_hit:    lda #0                          // neither: it hits him
                sta pact,y
                ldx powner,y
                lda #1                          // one knock
                ldy tray                        // a tray takes the custard: he loses the dinner, not the Grit
                beq !skip+
                lda #0
!skip:          jsr hurt
                jmp pellets_n
pellets_mate:   lda stage                       // which bully is opposite the one who threw it?
                lsr
                lda powner,y                    // ducked: it flies on into the other bully
                eor #6                          // classroom: 2 and 4...
                bcc !skip+
                eor #2                          // ...dinner hall: 1 and 5
!skip:
                tax
                jsr phit
                bcc pellets_n
                lda #0
                sta pact,y
                lda #S_SHOCK                    // got him: shocked,
                ldy #80
                jsr setst
                lda #4                          // Bravado down four,
                jsr dent
                lda #$10                        // and 100 marks
                jsr addsc
                ldx #sfx_crash
                jsr sfx
                jmp pellets_n
pellets_off:    lda #0                          // gone
                sta pact,y
pellets_n:      ldy t2
                dey
                bmi !far+                       // bpl pellets_l: too far for a branch, so the opposite branch hops over a jump
                jmp pellets_l
!far:
                lda day                         // a pellet moves one and a half steps a frame: 1, 2, 1, 2
                cmp #2
                lda #0                          // from Wednesday they are quicker: carry = 1 makes the faster pattern
                rol
                eor ticks
                and #1
                sta fast
                rts
fast:           .byte 0

// -------------------------------------------------------------------------------------------------
// phit - is pellet Y touching actor X?     out: carry set if so
// -------------------------------------------------------------------------------------------------
phit:           lda oxh,x                       // his x in half pixels, like the pellet's
                lsr
                lda oxl,x
                ror
                sec
                sbc pelx,y
                clc
                adc #5                          // within five either side...
                cmp #11
                bcs phit_no
                lda oy,x
                sec
                sbc pely,y
                clc
                adc #10                         // ...and ten up or down
                cmp #21
                bcs phit_no
                sec
                rts
phit_no:        clc
                rts

// -------------------------------------------------------------------------------------------------
// drawsir - Sir's sprites (and the chalk on its holder while he writes)
// -------------------------------------------------------------------------------------------------
drawsir:        lda teach                       // he follows his own handwriting along
                bne drawsir_st
                lda lphase
                bne drawsir_st
                lda wpos                        // where the chalk is: 8 pixels for each character along the row
                cmp #24                         // (the board has two rows of 24)
                bcc !skip+
                sbc #24
!skip:          cmp #24
                bcc !skip+
                lda #23                         // (never past the end of the row)
!skip:          asl
                asl
                asl
                clc                             // the board starts 52 pixels in
                adc #52
                sta t0
                lda teachx                      // walk towards it: three pixels a trip to the right, six to the left
                cmp t0                          // there already?
                beq drawsir_st
                bcs drawsir_west
                adc #3                          // right, without overshooting
                cmp t0
                bcc drawsir_sx
                lda t0
                bne drawsir_sx
drawsir_west:   sbc #6                          // left, without overshooting
                cmp t0
                bcs drawsir_sx
                lda t0
drawsir_sx:     sta teachx
drawsir_st:     ldy teach                       // top half and bottom half, in the pose for what he is doing
                ldx sirt,y
                lda #118                        // top half at y = 118...
                jsr drawsir_half
                ldy teach
                ldx sirb,y
                lda #139                        // ...bottom half 21 lines below
                jsr drawsir_half
                lda teach                       // writing?
                ora lphase
                bne drawsir_p
                lda teachx                      // the chalk, on the end of a long holder
                clc                             // eight pixels to the right of him
                adc #8
                sta t0
                lda #0
                sta t1
                ldx #spr_chalk
                ldy #1
                lda wpos                        // first row of the board or second
                cmp #24
                lda #92                         // y of the first row...
                bcc !skip+
                lda #106                        // ...or of the second
!skip:          jsr put
drawsir_p:      jsr drawpel                     // and whatever is in the air
                rts
drawsir_half:   pha                             // drawsir_half: picture X at Sir's x and y = A...
                lda teachx
                sta t0
                lda #0
                sta t1
                pla
                ldy #14                         // ...in light blue
                jmp put

// -------------------------------------------------------------------------------------------------
// drawpel - sprites for the pellets in flight
// -------------------------------------------------------------------------------------------------
drawpel:        ldy #1
drawpel_l:      sty mp
                lda pact,y
                beq drawpel_n
                lda pelx,y                      // back to whole pixels
                asl
                sta t0
                lda #0
                rol
                sta t1
                lda pely,y                      // its sprite's top edge
                sec
                sbc #38
                ldx #spr_pellet                 // an ink pellet, white...
                ldy stage
                cpy #5
                bne !skip+
                ldx #spr_cust                   // ...or a dollop of custard, yellow
!skip:          ldy #1
                cpx #spr_cust
                bne !skip+
                ldy #7
!skip:          jsr put
drawpel_n:      ldy mp                          // and the other one
                dey
                bpl drawpel_l
                rts
sirt:           .byte spr_sir_backt,spr_sir_turnt,spr_sir_glaret  // Sir's pictures: back turned, turning, glaring (top halves)
sirb:           .byte spr_sir_backb,spr_sir_turnb,spr_sir_glareb  // ...and bottom halves
