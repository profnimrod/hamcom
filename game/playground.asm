// HamCom for the Commodore 64 - game/playground.asm - the scrolling playground, the camera, the ripple. Part of hamcom.asm.

// =================================================================================================
// The playground: three-speed parallax
//
// The playground is one text screen cut into three strips that scroll at different speeds: clouds
// (their own slow drift), school (half the camera's speed) and ground (the camera's speed). Each
// strip has a fine scroll of 0-7 pixels, set in $d016 by the raster interrupts, and is redrawn from
// its map one character further along whenever the fine scroll wraps round.
//
// The maps are stored one 256-column page per screen row. An eight-bit index register therefore
// wraps round the map by itself, and "column c of row r" is simply maps + r*256 + c. Every row keeps
// one colour for its whole width (see colours), so colour memory never has to be scrolled at all.
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// scroll - work out the three fine scrolls; redraw any strip that has moved on a whole character
// out: copied = number of strips redrawn (the main loop skips other work on such a frame)
// -------------------------------------------------------------------------------------------------
scroll:         lda camg                        // ground: fine scroll = 7 - (camera and 7)...
                and #7
                eor #7
                ora #$10                        // ...plus the multicolour bit, ready to go straight into $d016
                sta gfin
                clc                             // the school sits 4 pixels out of step, so its
                lda camg                        // redraw never lands on the same frame as the
                adc #4                          // ground's when walking
                sta ptr
                lda camg+1
                adc #0
                sta ptr+1
                lsr                             // half the camera's speed
                lda ptr
                ror                             // half speed
                pha                             // (school position, low byte, kept for the column below)
                and #7                          // school: fine scroll
                eor #7
                ora #$10
                sta sfin
                lda ptr+1                       // school column = cam/16
                sta t1
                lda ptr
        .for (var rep=0; rep<4; rep++) {
                lsr t1
                ror
        }
                tay                             // Y = the school's column
                pla
                sty t2
                lda clouds                      // clouds: fine scroll
                and #7                          // the pixels within a character, turned round: scrolling right means a smaller $d016 value
                eor #7
                ora #$10                        // (multicolour stays on, 38 columns)
                sta kfin
                lda clouds+1                    // and the whole characters: clouds / 8
                sta t1
                lda clouds
        .for (var rep=0; rep<3; rep++) {
                lsr t1
                ror
        }
                cmp kc                          // has the sky moved on a column?
                beq !skip+
                sta kc
                inc copied
                tay
                region(maps, 2, 4)              // sky: screen rows 2-5 from map rows 0-3
!skip:          ldy t2                          // the school?
                cpy sch
                beq !skip+
                sty sch
                inc copied
                region(maps+$400, 6, 9)         // school: screen rows 6-14 from map rows 4-12
!skip:          lda camg+1                      // ground column = camera/8
                sta t1
                lda camg
        .for (var rep=0; rep<3; rep++) {
                lsr t1
                ror
        }
                cmp gc                          // the ground?
                beq !skip+
                sta gc
                inc copied
                tay
                region(maps+$e00, 16, 9)        // ground: screen rows 16-24 from map rows 14-22
!skip:          rts

// -------------------------------------------------------------------------------------------------
// camera - move the playground's camera (and let the clouds drift)
// The camera wants the hero in the middle of the screen. It closes an eighth of the gap each frame,
// at most four pixels, so it starts and stops smoothly; it stops at the ends of the world. On the
// title screen it simply pans to the right for ever.
// -------------------------------------------------------------------------------------------------
camera:         lda ticks                       // the clouds drift a pixel every fourth trip
                and #3
                bne !skip+
                inc clouds
                bne !skip+
                inc clouds+1
!skip:          lda scene                       // title screen: just pan
                beq camera_pan
                lda rip                         // hold still while the school ripples
                beq !skip+
                rts
!skip:
                sec                             // follow the hero, eased: move 1/8 of the gap
                lda oxl                         // where the camera wants to be: hero's x - 160...
                sbc #160
                sta t0
                lda oxh
                sbc #0
                bcs !skip+                      // ...but not left of the world's start
                lda #0
                sta t0
!skip:          sta t1
                lda t1                          // clamp to WORLD-320
                cmp #>(WORLD-320)
                bcc !skip+
                bne camera_cl
                lda t0
                cmp #<(WORLD-320)
                bcc !skip+
camera_cl:      lda #<(WORLD-320)               // ...nor right of its end
                sta t0
                lda #>(WORLD-320)
                sta t1
!skip:          sec                             // gap = target - camera
                lda t0
                sbc camg
                sta t2
                lda t1
                sbc camg+1
                bmi camera_left                 // the camera has to go left
                bne camera_fast                 // more than 255 pixels away: full speed
                lda t2
                beq camera_x                    // there already
                lsr                             // step = gap/8 + 1...
                lsr
                lsr
                clc
                adc #1
                cmp #4                          // ...but four at most
                bcc camera_add
camera_fast:    lda #4
camera_add:     clc                             // move the camera right by that much
                adc camg
                sta camg
                bcc camera_x
                inc camg+1
camera_x:       rts
camera_left:    eor #$ff                        // the same, leftwards
                bne camera_lf                   // (more than 255 pixels away: flat out)
                lda t2                          // the distance, made positive...
                eor #$ff
                lsr                             // ...an eighth of it, plus one...
                lsr
                lsr
                clc
                adc #1
                cmp #4                          // ...but four at most
                bcc !skip+
camera_lf:      lda #4
!skip:          sta t2
                sec                             // move the camera left by that much
                lda camg
                sbc t2
                sta camg
                bcs camera_x
                dec camg+1
                rts
camera_pan:     inc camg                        // title: one pixel a frame, round a 2048-pixel map
                bne camera_x
                inc camg+1
                lda camg+1
                and #7
                sta camg+1
                rts

// -------------------------------------------------------------------------------------------------
// ripple - the comeback's shock wave: make this frame's table of per-line shifts for the school
//
// When a witty comeback lands the school building wobbles like a reflection in water. irqsk3 does
// the wobbling, giving every raster line of the school its own $d016 from riptab; this routine fills
// riptab from one of sixteen ready-made sine waves (two sizes, for each of the eight fine-scroll
// positions the school may be at), starting five lines further into the wave every frame so that
// it rolls up the building. The wave is large at first and small for its last frames.
// -------------------------------------------------------------------------------------------------
ripple:         dec rip                         // count the ripple down; at the end switch it off
                bne !skip+
                lda #0
                sta ripon
                rts
!skip:          lda sfin                        // one of sixteen ready-made waves: its size, and the
                and #7                          // school's own fine scroll under it
                ldy rip                         // still young: the larger wave
                cpy #14
                bcc !skip+
                ora #8
!skip:          tax
                lda riplo,x                     // address of that wave
                sta ripple_w+1
                lda riphi,x
                sta ripple_w+2
                lda rip                         // it rolls five lines a frame
                asl                             // start five entries further into the wave each frame, round its 32 steps
                asl
                clc
                adc rip
                and #31
                tay
                ldx #0
ripple_w:       lda $ffff,y                     // (address patched)
                sta riptab,x
                sta riptab+32,x                 // the wave repeats every 32 lines
                iny
                inx
                cpx #34
                bne ripple_w
                lda #1                          // the table is ready for the interrupt
                sta ripon
                rts
