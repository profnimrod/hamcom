// HamCom for the Commodore 64 - game/panel.asm - the crowd, the score panel, the text. Part of hamcom.asm.

// =================================================================================================
// The crowd, the score panel and the text
//
// The eight sprites that irqc shows in the opened bottom border are set up here: crowdx, crowdy,
// crowdp (picture), crowdc (colour) and crowdm (their ninth x bits). Usually they are the school
// looking on - more of them as the day goes by - but on the lower deck of the bus the same eight
// sprites are the bus's wheels and the white line on the road.
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// crowdset - stand the first crowdn onlookers in a row along the bottom; hide the rest
// -------------------------------------------------------------------------------------------------
crowdset:       ldx #7
!loop:          lda #253                        // below the picture
                sta crowdy,x
                lda #spr_kid0
                sta crowdp,x
                lda kidx,x
                cpx crowdn
                bcc !skip+
                lda #0                          // not here yet: tucked behind the side border
!skip:          sta crowdx,x
                lda kidc,x
                sta crowdc,x
                dex
                bpl !loop-
                ldx crowdn                      // ninth bits for those right of x = 255
                lda kidm,x
                sta crowdm
                rts
kidm:           .byte 0,0,0,0,0,0,0,%01000000,%11000000  // ninth bits for 0 to 8 onlookers: only the seventh and eighth stand that far right

// -------------------------------------------------------------------------------------------------
// road - the lower deck's bottom border: two turning wheels, and the white line going by
// -------------------------------------------------------------------------------------------------
road:           lda ticks                       // the wheels: two pictures, changing every fourth trip
                lsr
                lsr
                and #1
                tax
                lda wheels,x                    // both wheels the same
                sta crowdp
                sta crowdp+1
                lda #60                         // one at x = 60, one at 270 (ninth bit set)
                sta crowdx
                lda #<270
                sta crowdx+1
                lda #15                         // light grey
                sta crowdc
                sta crowdc+1
                lda #2                          // (sprite 1's ninth bit)
                sta crowdm
                dec dash                        // the line moves left two pixels a trip, and starts again every 29
                dec dash
                lda dash
                cmp #60                         // (gone below nought: back to 29)
                bcc !skip+
                lda #29
                sta dash
!skip:          ldx #2
road_l:         lda #spr_dash                   // six dashes, in white, on the border's bottom edge
                sta crowdp,x
                lda #1
                sta crowdc,x
                lda #255                        // y = 255
                sta crowdy,x
                lda rdx,x                       // this dash's place, plus how far the line has moved
                clc
                adc dash
                asl                             // positions are kept halved, to pass 255
                sta crowdx,x
                bcc !skip+
                lda crowdm                      // (the doubling carried: set this sprite's ninth bit)
                ora nmsk2,x
                sta crowdm
!skip:          inx
                cpx #8
                bne road_l
                rts
wheels:         .byte spr_wheel0,spr_wheel1     // the wheel's two pictures
rdx:            .byte 0,0,2,31,60,89,118,147    // the dashes' places along the road (half pixels; entries 0 and 1 are the wheels' and unused)
nmsk2:          .byte 1,2,4,8,16,32,64,128      // ninth-bit mask for each sprite

// -------------------------------------------------------------------------------------------------
// crowdhop - the crowd cheers: each onlooker jumps in turn, a wave along the row
// -------------------------------------------------------------------------------------------------
crowdhop:       ldx #7
!loop:          txa                             // up or down? A different moment for each one
                asl                             // (sprite number * 8 + ticks) bit 4: sixteen trips up, sixteen down
                asl
                asl
                adc ticks
                and #16
                beq !skip+
                lda #1
!skip:          tay
                lda kids,y                      // standing picture / jumping picture
                sta crowdp,x
                lda kidy,y                      // on the ground / two lines off it
                sta crowdy,x
                dex
                bpl !loop-
                rts
kids:           .byte spr_kid0,spr_kid1
kidy:           .byte 253,251
crowdy:         .fill 8, 253                    // the eight bottom-border sprites: y...
crowdx:         .fill 8, 0                      // ...x...
crowdc:         .fill 8, 0                      // ...colour...
crowdm:         .byte 0                         // ...their ninth x bits...
kidx:           .byte <48,<84,<120,<156,<192,<228,<264,<300  // where each onlooker stands
kidc:           .byte 5,4,3,8,6,13,2,14         // and what colour he wears
crowdp:         .fill 8, spr_kid0               // ...and picture

// -------------------------------------------------------------------------------------------------
// print0, print1 - put a line of forty characters (address in A and Y) on the first or second row of the panel
// -------------------------------------------------------------------------------------------------
print0:         sta ptr                         // print0: 40 characters at A/Y to the panel's top line
                sty ptr+1
                ldy #39
!loop:          lda (ptr),y
                sta scr,y
                dey
                bpl !loop-
                rts
print1:         sta ptr                         // print1: the same to its second line
                sty ptr+1
                ldy #39
!loop:          lda (ptr),y
                sta scr+40,y
                dey
                bpl !loop-
                rts

// -------------------------------------------------------------------------------------------------
// hud - redraw the score panel, when something in it has changed (hudd)
// Row 0: Grit as eight blocks, Wit as three, the gang's Bravado as ten.
// Row 1: marks, plasters, the scene's own item, and the day of the week as a number - or, while
// the hero is on the floor, the count.
// -------------------------------------------------------------------------------------------------
hud:            lda hudd                        // nothing has changed
                beq hud_r
                lda scene                       // only while a scene is on or just over
                beq hud_r
                cmp #4
                bcs hud_r
                lda #0
                sta hudd
                ldx #0                          // grit: solid blocks then hollow
!loop:          lda #3                          // (character 3 is the solid block, 4 the hollow one)
                cpx grit
                bcc !skip+
                lda #4
!skip:          sta scr+5,x                     // eight places from column 5
                inx
                cpx #8
                bne !loop-
                ldx #0
!loop:          lda #5                          // Wit: a lightbulb for each point, a dash for each one missing
                cpx wit
                bcc !skip+
                lda #13                         // a dash
!skip:          sta scr+18,x
                inx
                cpx #3
                bne !loop-
                lda brav                        // Bravado: a block for every four points, rounded up
                lsr
                lsr
                sta t0
                lda brav                        // (any remainder counts as a whole block: none only at nought)
                beq !skip+
                inc t0
!skip:          ldx #0
!loop:          lda #3
                cpx t0                          // solid up to the Bravado, hollow after
                bcc !skip+
                lda #4
!skip:          sta scr+30,x                    // ten places from column 30
                inx
                cpx #10
                bne !loop-
                lda ost                         // on the floor: show the count where the day number goes
                cmp #S_FLOOR
                bne hud_sc
                lda scene
                cmp #1                          // (and only while the scene is still being played)
                bne hud_r
                lda count
                clc
                adc #17
                cmp #26                         // (nine is the highest digit there is)
                bcc !skip+
                lda #25
!skip:          sta scr+40+38
hud_r:          rts
hud_sc:         lda scene                       // --- the marks, plasters and day (only while a scene is being played)
                cmp #1
                bne hud_r
                lda score+1                     // the four digits of the marks
                ldx #6
                jsr hex
                lda score
                ldx #8
                jsr hex
                ldx #0                          // a plaster for each one left
!loop:          lda #6                          // (character 6 is the plaster, 0 a space)
                cpx plast
                bcc !skip+
                lda #0
!skip:          sta scr+40+22,x
                inx
                cpx #3
                bne !loop-
                lda day                         // the day: 1 for Monday to 5 for Friday
                clc
                adc #17
                sta scr+40+38
                rts

// -------------------------------------------------------------------------------------------------
// hex - show the two digits of A at column X of the panel's second row
// -------------------------------------------------------------------------------------------------
hex:            pha                             // tens (16 is the character for the digit 0)
                lsr
                lsr
                lsr
                lsr
                clc
                adc #16
                sta scr+40,x
                pla                             // units
                and #15
                adc #16
                sta scr+41,x
                rts

// =================================================================================================
// Text. The game's character set starts at the space, so each character's code is its ASCII code
// less 32; the ham macro (macros.asm) does the sum. Every line is forty characters.
// =================================================================================================

txt_t0:         ham("   BRAINS BEAT BULLIES. JOYSTICK PORT 2 ")  // (each of these is one line of the panel: 40 characters)
txt_t1:         ham("     FIRE TO START AT  < PLAYGROUND >   ")
txt_t2:         ham("     FIRE TO START AT  < THE BUS >      ")
txt_h0:         ham("GRIT          WIT     BRAVADO           ")
txt_h1:         ham("MARKS 00000  PLASTERS     PLAYTIME      ")
txt_h2:         ham("MARKS 00000  PLASTERS     LOWER DECK    ")  // the txt_h lines are the panel's second line for each stage
txt_h3:         ham("MARKS 00000  PLASTERS     TOP DECK      ")
txt_h5:         ham("MARKS 00000  PLASTERS     CLASSROOM     ")
txt_c:          ham("   TOP OF THE CLASS! FIRE FOR REPORT    ")
txt_t4:         ham("     FIRE TO START AT  < CLASSROOM >    ")
txt_h6:         ham("MARKS 00000  PLASTERS     DINNERS 0/3   ")
txt_d:          ham("   DINNER IS SERVED! FIRE FOR REPORT    ")
txt_t5:         ham("     FIRE TO START AT  < DINNER HALL >  ")
txt_h4:         ham("MARKS 00000  PLASTERS     BUS IN 45     ")
txt_b:          ham("       HERE COMES THE 64! STAND BACK    ")
txt_b2:         ham("     SOAKED! ALL ABOARD, MIND THE STEP  ")  // the rest are messages, shown on that line when something happens
txt_t3:         ham("     FIRE TO START AT  < THE BUS STOP > ")
txt_u:          ham("       UP THE STAIRS! MIND YOUR HEAD    ")
txt_v:          ham(" THE BACK SEAT IS HIS! FIRE FOR REPORT  ")
txt_f:          ham("WAGGLE THE JOYSTICK TO GET UP!    COUNT ")
txt_w:          ham(" HE NEVER BACKED DOWN! FIRE FOR REPORT  ")
txt_l:          ham("  HOME TIME. BACK TOMORROW. PRESS FIRE  ")
