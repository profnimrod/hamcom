// HamCom for the Commodore 64 - game/demo.asm - the rolling demo. Part of hamcom.asm.

// =================================================================================================
// The rolling demo
//
// A demo is a real game played by a recording of the joystick, so it needs no code of its own
// beyond feeding the recording in (demoin, called by readjoy). The random numbers are seeded
// with the same value each time and nothing else in the game depends on chance, so the same
// moves always produce the same game. A recording is a list of pairs: joystick position, then
// the number of trips it was held; a count of nought ends it.
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// demostart - start a demo: the classroom and the playground take turns
// -------------------------------------------------------------------------------------------------
demostart:      lda #1
                sta demo
                lda #0                          // the same state every time: joystick, counters...
                sta joy
                sta joyp
                sta joye
                sta dcnt
                sta atk
                sta ticks
                lda #$5d                        // ...and random numbers
                sta rnd
                lda attn                        // the classroom and the playground take turns
                lsr
                and #1
                tax
                lda dscn,x                      // the scene, and its recording
                sta pick
                lda dscl,x
                sta dptr
                lda dsch,x
                sta dptr+1
                jmp newgame
dscn:           .byte 4,0                       // the two demos: scene...
dscl:           .byte <demo0,<demo1             // ...and recording
dsch:           .byte >demo0,>demo1

// -------------------------------------------------------------------------------------------------
// demoin - the demo's joystick
// in: A = the real joystick     out: A = the recorded one
// Fire on the real joystick, the end of the recording, or a won scene left to run for a couple of
// seconds all go back to the title - straight from here, discarding readjoy's return address.
// -------------------------------------------------------------------------------------------------
demoin:         ldx demorec                     // (the recording tool is driving: pass the real joystick through)
                bne demoin_r
                and #$10                        // fire: stop the demo
                bne demoin_quit
                lda scene                       // still playing?
                cmp #1
                beq !skip+
                lda timer                       // the gang has broken: watch them run, then back to the title
                cmp #130
                bcs demoin_quit
                lda #0
                rts
!skip:          lda dcnt                        // this position held for long enough?
                bne !skip+
                lda dptr
                sta ptr
                lda dptr+1
                sta ptr+1
                ldy #1                          // next pair: how many trips...
                lda (ptr),y
                beq demoin_quit
                sta dcnt
                dey                             // ...and which way
                lda (ptr),y
                sta dval
                clc                             // on to the next pair
                lda dptr
                adc #2
                sta dptr
                bcc !skip+
                inc dptr+1
!skip:          dec dcnt                        // one trip of this position used up
                lda dval
demoin_r:       rts
demoin_quit:    pla                             // drop the return to readjoy
                pla
                lda #$1f                        // a held button must be let go before it counts on the title
                sta joy
                lda #0
                sta joye
                lda #1                          // the title comes back without the voice
                sta quietf
                jmp title

// -------------------------------------------------------------------------------------------------
// demotxt - write " DEMO: FIRE " in the panel
// -------------------------------------------------------------------------------------------------
demotxt:        ldx #11
!loop:          lda dtxt,x
                sta scr+40+26,x
                dex
                bpl !loop-
                rts
demorec:        .byte 0                         // set by the recording tool, never by the game
