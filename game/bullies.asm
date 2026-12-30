// HamCom for the Commodore 64 - game/bullies.asm - the bullies and the football. Part of hamcom.asm.

// =================================================================================================
// The bullies
//
// Odd-numbered bullies charge; even-numbered ones brawl. A bully waits out his "cooldown" (ocd),
// then winds up (S_WIND) for half a second - the player's warning - and then does his thing:
//   a brawler punches: one knock if the hero is in reach, unless he blocks, which hurts the bully
//   a charger runs the length of the scene at three pixels a trip: two knocks if he connects; if
//     the hero sidesteps, he cannot stop - and bins, poles, walls and his own friends are in the way
//   in class and in the dinner hall the wind-up ends in a flicked pellet or a dollop of custard
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// runoff - actor X runs three pixels the way he faces, off the edge of the world if need be
// -------------------------------------------------------------------------------------------------
runoff:         lda #3                          // leave the picture, walls or no walls
                sta t0                          // three pixels a trip
                lda ofc,x
                bne !skip+
                clc                             // to the right...
                lda oxl,x
                adc t0
                sta oxl,x
                bcc runoff_r
                inc oxh,x
runoff_r:       rts
!skip:          sec                             // ...or to the left
                lda oxl,x
                sbc t0
                sta oxl,x
                bcs runoff_r
                dec oxh,x
                rts

// -------------------------------------------------------------------------------------------------
// gone - a bully who has fled: keep running until his time is up
// -------------------------------------------------------------------------------------------------
gone:           lda otm,x
                beq !skip+
                dec otm,x
                lda #1                          // still running: legs going
                sta omv,x
                jmp runoff
!skip:          rts

// -------------------------------------------------------------------------------------------------
// bully - one bully's move (X = 1 to 5)
// -------------------------------------------------------------------------------------------------
bully:          lda ost,x
                cmp #S_FLEE
                beq gone
                jsr dist                        // where is the hero? (adx, sdx, ady, sdy)
                lda #0
                sta omv,x
                lda ocd,x                       // his breathing space runs down
                beq !skip+
                dec ocd,x
!skip:          lda otm,x                       // not in the middle of anything: decide what to do
                bne !skip+
                jmp bully_think
!skip:          dec otm,x                       // in the middle of something: has it finished? (answer kept on the stack)
                php
                lda ost,x                       // a charge is kept moving every trip
                cmp #S_CHARGE
                bne !skip+
                plp
                jmp bully_charge
!skip:          plp                             // anything else just waits for its time
                beq !skip+
                rts
!skip:          lda ost,x                       // time up. Anything but a wind-up simply ends
                cmp #S_WIND
                beq !skip+
                lda #0
                sta ost,x
                rts
!skip:          lda #0                          // a wind-up ends in the attack itself
                sta atk
                lda stage                       // classroom: everyone flicks
                cmp #4
                beq bully_flk
                cmp #5                          // dinner hall: the odd-numbered two throw
                bne !skip+
                txa
                lsr
                bcc !skip+
bully_flk:      jmp flick
!skip:
                txa                             // elsewhere: odd numbers charge...
                lsr
                bcc bully_punch
                lda #45
                sta atk
                lda #S_CHARGE                   // ...for up to three seconds
                ldy #150
                jsr setst
                lda #0                          // (not past the hero yet)
                sta ohit,x
                rts
bully_punch:    lda #S_SHOVE                    // ...even numbers punch
                ldy #14
                jsr setst
                lda ady                         // is the hero in reach?
                cmp #13
                bcs bully_r
                lda adx
                cmp #38
                bcs bully_r
                lda ost                         // blocked! The bully comes off worse:
                cmp #S_BLOCK
                bne !skip+
                lda #S_HURT                     // hurt,
                ldy #44
                jsr setst
                lda #10                         // driven back,
                jsr back
                lda #1                          // a point of Bravado gone - and a point of Wit to the hero
                jsr dent
                jmp gainwit
!skip:          lda #1                          // not blocked: one knock
                jmp hurt
bully_r:        rts
bully_charge:   lda #1                          // --- charging
                sta omv,x
                lda #3                          // three pixels a trip
                jsr fwd
                bcc !far+                       // (straight into the end wall: a crash)
far_bully_crash:
                jmp bully_crash
!far:
                jsr dist
                lda ohit,x                      // already past the hero?
                bne bully_past
                lda adx                         // no: has he run into him?
                cmp #14                         // within 14 pixels across...
                bcs !skip+
                lda ady                         // ...and 9 up or down...
                cmp #9
                bcs !skip+
                lda ost                         // ...and the hero on his feet
                cmp #S_FLOOR
                beq !skip+
                lda #2                          // two knocks...
                jsr hurt
                bcc !skip+
                lda #S_LAUGH                    // ...and a good laugh about it
                ldy #60
                jmp setst
!skip:          lda sdx                         // has he run past?
                cmp ofc,x
                beq bully_obst
                lda adx
                cmp #14
                bcc bully_obst
                lda #1                          // yes: note it,
                sta ohit,x
                lda ady                         // and if that was a near thing the hero earns a point of Wit for the sidestep
                cmp #34
                bcs bully_obst
                jsr gainwit
                jmp bully_obst
bully_past:     lda adx                         // once 72 pixels past with nothing hit, he trips over his own feet anyway
                cmp #72
                bcs far_bully_crash             // to bully_crash, by way of the jump at far_bully_crash (it is out of reach from here too)
bully_obst:     lda oy,x                        // --- a charger past the hero: what is in his way? Bins and poles only count at the back
                cmp #221
                bcs bully_mates
                lda stage                       // aboard, the poles do the job of the bins
                beq bully_bins
                cmp #3
                bcs bully_mates
                ldy #2                          // on the bus: within five pixels of a pole
!loop:          lda oxl,x
                sec
                sbc polex,y
                clc                             // (-5..+5 becomes 0..10)
                adc #5
                cmp #11
                bcs !skip+
                lda oxh,x                       // (the poles are all in the first 256 pixels)
                beq bully_bigc
!skip:          dey
                bpl !loop-
                bmi bully_mates
bully_bins:     ldy #nbin-1                     // in the playground: up to fourteen pixels past a dustbin
!loop:          sec                             // bully's x - dustbin's x
                lda oxl,x
                sbc binxl,y
                sta t0
                lda oxh,x
                sbc binxh,y
                bne !skip+                      // (not within a byte's distance)
                lda t0
                cmp #14
                bcc bully_bigc
!skip:          dey
                bpl !loop-
bully_mates:    ldy #1                          // anywhere: another bully, standing in his path (within 12 pixels, and level)
!loop:          sty t2
                cpx t2
                beq !skip+
                lda ost,y                       // (one who is up and about)
                cmp #S_FLOOR
                beq !skip+
                cmp #S_FLEE
                beq !skip+
                sec                             // within 12 pixels across...
                lda oxl,x
                sbc oxl,y
                clc
                adc #12
                sta t0
                cmp #24
                bcs !skip+
                lda oxh,x                       // (...and on the same side of x = 256)
                cmp oxh,y
                bne !skip+
                lda oy,x                        // ...and 8 lines up or down
                sbc oy,y
                clc
                adc #8
                cmp #16
                bcs !skip+
                lda #S_SHOCK                    // the one run into is shocked for 70 trips...
                sta ost,y
                lda #70
                sta otm,y
                jmp bully_bigc
!skip:          iny                             // try the next mate
                cpy #nobj
                bne !loop-
                rts
bully_bigc:     lda #1                          // ...and hitting a thing or a mate costs one Bravado more than a plain fall
                jsr dent
bully_crash:    lda #S_FLOOR                    // the charger ends up on the floor for two seconds,
                ldy #100
                jsr setst
                lda #3                          // the gang loses three Bravado,
                jsr dent
                lda #$04                        // and it is worth 40 marks
                jsr addsc
                stx t1
                ldx #sfx_crash
                jsr sfx
                ldx t1
                rts

// -------------------------------------------------------------------------------------------------
// bully_think - a bully with nothing in hand decides what to do
// If the hero is down, laugh. In class (and for the throwers in the dinner hall) keep to the back
// row. Otherwise attack if all of these hold - nobody else is attacking, his own breathing space
// is over, he is level with the hero and at his kind of range (a brawler close up, a charger with
// room for a run) - and if not, walk into position. The wind-up before an attack is the player's
// warning; it gets two trips shorter every day of the week.
// -------------------------------------------------------------------------------------------------
bully_think:    lda ost                         // the hero is on the floor: stand and laugh
                cmp #S_FLOOR
                bne !skip+
                lda #S_LAUGH
                sta ost,x
                rts
!skip:          lda #0                          // otherwise face him
                sta ost,x
                lda sdx
                sta ofc,x
                lda stage                       // the back-row scenes have rules of their own
                cmp #4                          // classroom: both bullies
                beq bully_brw
                cmp #5                          // dinner hall: the odd-numbered ones (the two who throw)
                bne !skip+
                txa
                lsr
                bcc !skip+
bully_brw:      jmp backrow
!skip:          lda atk                         // only one attacker at a time
                beq !skip+
                jmp bully_walk
!skip:          lda ocd,x                       // not ready yet
                bne bully_walk
                lda ady                         // not level with him
                cmp #6
                bcs bully_walk
                txa                             // a charger wants between 60 and 170 pixels for his run
                lsr
                bcc bully_brawl
                lda adx
                cmp #60
                bcc bully_walk
                cmp #170
                bcs bully_walk
                lda #38                         // his wind-up: 38 trips
                bne bully_wind
bully_brawl:    lda adx                         // a brawler wants to be within 36
                cmp #36
                bcs bully_walk
                lda #26                         // his wind-up: 26 trips
bully_wind:     sec                             // less two for each day of the week
                sbc day
                sbc day
                tay
                clc                             // nobody else may start until this attack is well under way
                adc #6
                sta atk
                lda #S_WIND
                jmp setst
bully_walk:     txa                             // not everyone moves every frame
                clc
                adc ticks
                and #3
                bne !far+                       // beq bully_r2: too far for a branch, so the opposite branch hops over a jump
                jmp bully_r2
!far:
                lda sdy                         // up or down towards the hero's level, a pixel every other trip
                sta t3
                lda ady                         // (within four lines will do)
                cmp #4
                bcc bully_wx
                lda ticks
                lsr
                bcs bully_wx
                lda #1                          // walking
                sta omv,x
                lda t3
                bne !skip+
                lda oy,x                        // down, but not below y = 241...
                cmp #241
                bcs bully_wx
                inc oy,x
                bne bully_wx
!skip:          dec oy,x                        // ...or up
bully_wx:       lda #0
                sta t3
                txa                             // the distance he likes to keep: 30 for a brawler, 112 for a charger...
                lsr
                lda #30
                bcc !skip+
                lda #112
!skip:          ldy ocd,x                       // (not ready to attack for 40 trips or more?)
                cpy #40
                bcc !skip+
                adc #36                         // hang back until ready
!skip:          sta t2
                lda adx                         // too close: back off a pixel
                cmp t2
                bcc bully_away
                sbc #6                          // too far: step forward (with six pixels' leeway, so he does not dither)
                cmp t2
                bcc bully_r2
                lda #1                          // walking: one pixel forward
                sta omv,x
                lda #1
                jsr fwd
                jmp bully_sep
bully_away:     adc #12                         // too near (with twelve pixels' leeway): step back
                cmp t2
                bcs bully_r2
                lda #1
                sta omv,x
                lda #1
                jsr back
bully_sep:      ldy #1                          // do not stand inside a mate
!loop:          sty t2
                cpx t2
                beq !skip+
                sec                             // overlapping another bully? (within ten pixels, same screen)
                lda oxl,x
                sbc oxl,y
                clc
                adc #10                         // (-10..+10 becomes 0..20)
                cmp #20
                bcs !skip+
                lda oxh,x
                cmp oxh,y
                bne !skip+
                lda oy,x                        // then step apart: the lower of the two moves down, the upper up
                cmp oy,y
                beq bully_dn
                bcc bully_dn2
bully_dn:       cmp #240                        // (not off the bottom of the floor...)
                bcs !skip+
                inc oy,x
                rts
bully_dn2:      cmp #207                        // (...or the top)
                bcc !skip+
                dec oy,x
                rts
!skip:          iny                             // next mate
                cpy #nobj
                bne !loop-
bully_r2:       rts

// -------------------------------------------------------------------------------------------------
// football - the playground's football
// Once kicked it rolls on, slowing, and bounces off the ends of the playground. While its kick is
// fresh (balld) it floors the first bully it meets: four Bravado and 100 marks.
// -------------------------------------------------------------------------------------------------
football:       lda ballv                       // at rest
                bne !far+                       // beq football_r: too far for a branch, so the opposite branch hops over a jump
                jmp football_r
!far:
                lda ballf                       // rolling right...
                bne football_l
                clc
                lda ballx                       // x = x + speed
                adc ballv
                sta ballx
                bcc !skip+
                inc ballx+1
!skip:          lda ballx+1                     // ...as far as the right-hand end
                cmp #>(WORLD-20)
                bcc football_ok
                lda ballx
                cmp #<(WORLD-20)
                bcc football_ok
football_bnc:   lda ballf                       // bounce: back the other way
                eor #1
                sta ballf
                jmp football_ok
football_l:     sec                             // ...or left
                lda ballx
                sbc ballv
                sta ballx
                bcs !skip+
                dec ballx+1
!skip:          lda ballx+1                     // off the left-hand end (x below 16)?
                bmi football_z
                bne football_ok
                lda ballx
                cmp #16
                bcs football_ok
football_z:     lda #0                          // put it back at x = 18...
                sta ballx+1
                lda #18
                sta ballx
                bne football_bnc                // ...and it bounces
football_ok:    lda ticks                       // it slows a step every eight trips
                and #7
                bne !skip+
                dec ballv
!skip:          lda balld                       // still dangerous?
                beq football_r
                dec balld
                ldx #1
!loop:          lda ost,x                       // (not someone already down)
                cmp #S_FLOOR
                beq !skip+
                sec                             // within twelve pixels across...
                lda ballx                       // t1:t0 = ball's x - bully's x + 12...
                sbc oxl,x
                sta t0
                lda ballx+1
                sbc oxh,x
                sta t1
                clc
                lda t0                          // (add 12 so that one comparison covers both sides)
                adc #12
                sta t0
                lda t1
                adc #0
                bne !skip+                      // ...which must be 0 to 23
                lda t0
                cmp #24
                bcs !skip+
                lda bally                       // ...and twenty up or down
                sbc oy,x
                clc
                adc #20
                cmp #40
                bcs !skip+
                lda #S_FLOOR                    // down for 90 trips,
                ldy #90
                jsr setst
                lda #4                          // Bravado down four,
                jsr dent
                lda #$10                        // 100 marks,
                jsr addsc
                lda #0                          // and the ball, spent, rebounds
                sta balld
                lda ballf                       // (the other way)
                eor #1
                sta ballf
                ldx #sfx_crash
                jmp sfx
!skip:          inx                             // try the next bully
                cpx #nobj
                bne !loop-
football_r:     rts
