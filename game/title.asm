// HamCom for the Commodore 64 - game/title.asm - the title screen. Part of hamcom.asm.

// =================================================================================================
// The title screen
//
// The title is the playground with the camera panning for ever: the hero strolls on the spot, four
// bullies jeer, six big letters bob on a sine wave, and a sampled voice says the game's name before
// the tune starts. Left and right choose the scene to start at; fire starts. Left alone for about
// twelve seconds it shows the honours board and a recorded demo in turn.
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// title - set the title screen up
// -------------------------------------------------------------------------------------------------
title:          lda #0                          // scene 0, clocks at nought, no demo, no ripple
                sta scene
                sta timer
                sta demo
                sta idle
                sta ripon
                sta rip
                ldx quietf                      // back from the honours board with the tune still playing
                beq !skip+
                ldx cursong
                bne !skip+
                lda #61                         // ...then leave it playing
                sta timer
                bne !skip++
!skip:          sta m_on                        // otherwise silence until the voice has spoken
                lda #255
                sta cursong
!skip:
                lda #$ff                        // make scroll redraw all three strips
                sta kc
                sta sch
                sta gc
                jsr yard                        // the playground's scenery and characters
                jsr actors
                ldx #4                          // five figures at fixed places: the hero and four jeering bullies
!loop:          lda ttx,x                       // x and y from the table
                sta oxl,x
                lda tty,x
                sta oy,x
                lda #0
                sta oxh,x
                lda #S_LAUGH                    // all laughing...
                sta ost,x
                lda #1                          // ...and facing left
                sta ofc,x
                dex
                bpl !loop-
                lda #0                          // actor 0 is the hero: standing, facing right
                sta ost
                sta ofc
                sta otm+5                       // the fifth bully stays away
                lda #S_FLEE
                sta ost+5
                lda #<txt_t0                    // top line: "BRAINS BEAT BULLIES. JOYSTICK PORT 2"
                ldy #>txt_t0
                jsr print0
                lda #0                          // the menu starts at the classroom
                sta pickn
                lda #4
                sta pick
                lda #<txt_t4
                ldy #>txt_t4
                jsr print1
                lda #8                          // a full crowd along the bottom
                sta crowdn
                jsr crowdset
                lda quietf                      // say the name - unless we are only back from the honours board
                bne !skip+
                jmp say
!skip:          lda #0
                sta quietf
                rts
ttx:            .byte 60,150,184,218,252        // where the five stand on the title: x on screen...
tty:            .byte 238,222,236,216,240       // ...and y (their feet)

// -------------------------------------------------------------------------------------------------
// ttitle - the title screen, once a trip
// -------------------------------------------------------------------------------------------------
ttitle:         lda timer                       // the tune comes in after sixty trips, when the voice has finished
                cmp #100                        // (the clock stops at 100)
                beq !skip+
                inc timer
                cmp #60
                bne !skip+
                lda #0                          // tune 0: the title
                sta cursong
                jsr song
!skip:          ldx #0                          // actors keep pace with the panning camera
!loop:          clc                             // world x = camera + his place on the screen
                lda camg
                adc ttx,x
                sta oxl,x
                lda camg+1                      // (high byte: only the carry to add)
                adc #0
                sta oxh,x
                inx
                cpx #5
                bne !loop-
                lda #1                          // the hero walks on the spot
                sta omv
                lda joye                        // left or right: another starting scene
                and #$0c
                beq ttitle_np
                ldx pickn
                and #$08
                beq ttitle_dn
                inx                             // right: next
                cpx #5
                bcc ttitle_pk
                ldx #0
                beq ttitle_pk
ttitle_dn:      dex                             // left: previous
                bpl ttitle_pk
                ldx #4
ttitle_pk:      stx pickn
                lda pickv,x                     // its stage number
                sta pick
                lda pickl,x                     // and its name on the second line
                ldy pickh,x
                jsr print1
ttitle_np:      lda joye                        // fire: start the game
                and #$10
                beq !skip+
                jmp newgame
!skip:          lda joy                         // left alone, the honours board and a demo take turns
                beq !skip+
                lda #0
                sta idle
!skip:          lda ticks                       // count the idle time, in fours
                and #3
                bne ttitle_r
                inc idle
                lda idle
                cmp #150                        // about twelve seconds
                bcc ttitle_r
                lda #1                          // (come back without the voice)
                sta quietf
                inc attn                        // honours board and demo take turns
                lda attn
                lsr
                bcs ttitle_board
                jmp demostart
ttitle_board:   lda #0                          // (0 = just looking)
                jmp hboard
ttitle_r:       rts

// -------------------------------------------------------------------------------------------------
// tlogo - the title's logo: six double-size letter sprites riding a sine wave
// -------------------------------------------------------------------------------------------------
tlogo:          lda #4                          // flag: double size
                sta t3
                ldx #0
tlogo_l:        stx mp
                clc                             // fixed places on the screen: add the camera, since put takes it away again
                lda lgx,x
                adc camg
                sta t0
                lda lgh,x
                adc camg+1
                sta t1
                txa                             // height: each letter an eighth of a wave behind the last
                asl                             // (letter number * 8 + ticks) / 2, round a 32-step sine wave
                asl
                asl
                adc ticks
                lsr
                and #31
                tay
                lda sinb,y                      // up to four lines either side of line 84
                clc
                adc #84
                pha
                lda lgp,x                       // the letter's picture and colour
                ldy lgc,x
                tax
                pla
                jsr put
                ldx mp                          // next letter
                inx
                cpx #6
                bne tlogo_l
                lda #0                          // flags back to "ordinary sprite"
                sta t3
                rts
pickn:          .byte 0                         // which menu entry is showing
pickv:          .byte 4,0,5,3,1                 // the menu: classroom, playground, dinner hall, bus stop, bus (stage numbers)
pickl:          .byte <txt_t4,<txt_t1,<txt_t5,<txt_t3,<txt_t2  // and the text of each
pickh:          .byte >txt_t4,>txt_t1,>txt_t5,>txt_t3,>txt_t2
lgx:            .byte 28,76,124,172,220,268-256 // the six letters: x (low byte)...
lgh:            .byte 0,0,0,0,0,1               // ...ninth bit...
lgp:            .byte spr_bigH,spr_bigA,spr_bigM,spr_bigC,spr_bigO,spr_bigM  // ...picture...
lgc:            .byte 7,7,7,1,1,1               // ...and colour: HAM in yellow, COM in white
