// HamCom for the Commodore 64 - game/main.asm - the BASIC line, start-up and the main loop. Part of hamcom.asm.

// =================================================================================================
// The program as it is loaded: one BASIC line, "10 SYS 2061", and then machine code from $080d
// =================================================================================================

        * = $0801 "BASIC line: 10 SYS 2061"
                .word basicend, 10              // link to the next BASIC line (there is none), then the line number: 10
                .byte $9e                       // the token for SYS
                .text "2061"                    // its argument, in digits
                .byte 0                         // end of the BASIC line
basicend:       .word 0                         // end of the BASIC program
                .errorif * != 2061, "the SYS number in the BASIC line must be the address of start"

// -------------------------------------------------------------------------------------------------
// start - take over the machine, set up the video chip and the interrupts, show the title
//
// Entered by the SYS above (in practice from the unpacker or the loading screen, which jump here
// once the game is in place). Nothing is assumed about the state of the machine except that the
// whole game image is in memory.
// -------------------------------------------------------------------------------------------------
start:          sei                             // no interrupts until our own are ready
                cld                             // binary arithmetic
                ldx #$ff                        // a fresh stack
                txs
                lda #$35                        // BASIC and KERNAL ROMs out, I/O chips in: the processor sees RAM everywhere else
                sta $01
                ldx #2                          // clear zero page ($00 and $01 are the processor's own port)
                lda #0
!loop:          sta 0,x
                inx
                bne !loop-
!loop:          lda $d012                       // British or American television? The number of the last line tells
!loop:          cmp $d012
                beq !loop-
                bmi !loop--
                cmp #$20                        // 311 on a PAL machine, 262 on an NTSC one
                bcs !skip+
                jsr usa                         // an NTSC machine: retune the music and the speech (see usa)
!skip:          lda #$7f                        // silence both CIA chips' interrupts...
                sta $dc0d
                sta $dd0d
                lda $dc0d                       // ...and acknowledge any that were pending
                lda $dd0d
                lda #$ff                        // CIA 1 port A all outputs, port B all inputs: the usual keyboard and joystick wiring
                sta $dc02
                lda #0
                sta $dc03
                sta $dc0e                       // stop the timer that drove the KERNAL's clock
                lda $dd00                       // point the video chip at bank 1, $4000-$7fff
                and #$fc
                ora #$02
                sta $dd00
                lda #$02                        // screen $4000, charset $4800
                sta $d018
                lda #<irq                       // with the KERNAL switched out the 6502 takes its interrupt vectors from RAM
                sta $fffe
                lda #>irq
                sta $ffff
                lda #<nmi                       // the NMI plays the sampled speech
                sta $fffa
                lda #>nmi
                sta $fffb
                ldx #0                          // clear the screen...
                txa
!loop:          sta $4000,x                     // four overlapping stores cover all 1,000 characters
                sta $4100,x
                sta $4200,x
                sta $42e8,x
                inx
                bne !loop-
                jsr colours                     // ...and give each text row its colour
                ldx #39                         // row 15, the strip between school and playground, never scrolls: draw it once
!loop:          lda maps+$d00,x
                sta scr+15*40,x
                dex
                bpl !loop-
                ldx #0                          // the old text screen at $0400 is now the game's work area: clear it
                txa
!loop:          sta $0400,x
                sta $0500,x
                sta $0600,x
                sta $0700,x
                inx
                bne !loop-
                lda #$1b                        // den = the value for $d011: picture on
                sta den
                lda #0                          // black border and background
                sta $d020
                sta $d021
                sta $d01b                       // sprites in front of the picture
                sta $d01d                       // no double-width...
                sta $d017                       // ...or double-height sprites yet
                sta $d025                       // sprite multicolour 0: black (outlines)
                sta $7fff                       // the byte the video chip shows where the border has been opened: blank
                lda #10                         // sprite multicolour 1: light red (skin)
                sta $d026
                lda #$ff                        // all eight sprites on, all multicolour
                sta $d015
                sta $d01c
                lda #maxs                       // two sprite buffers: 0 on show, the second being built
                sta bak
                lda #$a7                        // seed the random numbers
                sta rnd
                lda #8                          // the bus starts upright
                sta lean
                lda #$1b                        // picture on, 25 rows
                sta $d011
                lda #10                         // first raster interrupt at line 10...
                sta $d012
                lda #<irqt                      // ...handled by irqt, the top of the chain
                sta irqv
                lda #>irqt
                sta irqv+1
                lda #1                          // raster interrupts on
                sta $d01a
                asl $d019                       // acknowledge anything left over
                cli
                jsr title                       // set up the title screen; the main loop then runs it like any other scene

// =================================================================================================
// The main loop
//
// One trip round the loop is one step of the game. It starts when the interrupt at the bottom of
// the picture (irqc) has counted a frame, and its first job is anything that changes the picture
// itself (scrolling), so that the copying stays ahead of the beam as it comes back down the screen:
// sky, school and ground are redrawn in that order, each before it is shown.
//
//   1  wait for the frame            (and on NTSC rest one frame in six, to keep British speed)
//   2  m_wake   scroll or redraw     scroll / busview / stopview / classview / hallview
//   3  m_logic  move everything      ttitle / play / ending / paprun, or a "comeback" freeze
//   4  mdraw    camera or split plan camera / mksegs
//   5  m_build  actors to sprites    build (sorted list for the multiplexer)
//   6  m_hud    score panel          hud
//
// scene: 0 title, 1 playing, 2 scene won, 3 knocked out, 4 report, 5 honours board, 6 end of term
// stage: 0 playground, 1 lower deck, 2 top deck, 3 bus stop, 4 classroom, 5 dinner hall, 6 paper
// =================================================================================================

main:           lda frame                       // how many frames the last trip took
                ldx #0                          // start counting again
                stx frame
                ldx ntsc                        // an American machine shows six frames where a British one shows
                beq main_go                     // five, so there the game rests one frame in six - unless the
                cmp #2                          // last loop overran, which was rest enough
                bcs main_new
                dec ntc
                bne main_go
!loop:          lda frame                       // (the rest: one whole frame doing nothing)
                beq !loop-
                lda #0
                sta frame
main_new:       lda #5                          // five trips until the next rest
                sta ntc
main_go:
!loop:          lda frame                       // wait for the bottom of the picture
                beq !loop-
m_wake:         lda stage                       // --- the picture first: whichever view this stage uses
                bne !skip+
                jsr scroll                      // playground: three-speed parallax
                jmp !skip++
!skip:          cmp #6                          // paper screens do not move
                beq m_logic
                cmp #3
                bne m_wake_bv
                jsr stopview                    // bus stop: rain, puddles, the bus pulling in
                jmp !skip+
m_wake_bv:      cmp #5
                bne m_wake_bx
                jsr hallview                    // dinner hall
                jmp !skip+
m_wake_bx:      cmp #4
                bne m_wake_bw
                jsr classview                   // classroom
                jmp !skip+
m_wake_bw:      jsr busview                     // either deck of the bus
!skip:
m_logic:        inc ticks                       // --- then the game itself
                jsr rand                        // stir the random number once a trip
                jsr readjoy
                lda rip                         // a comeback freezes everyone while it ripples
                beq !skip+
                ldx stage                       // ...and each stage shows it in its own way:
                bne mshud
                jsr ripple                      // the playground's picture ripples
                jmp mdraw
mshud:          lda stage
                cmp #5
                bne mshud_sh
                jsr jelly                       // the dinner hall wobbles like the jelly
                dec rip
                jmp mdraw
mshud_sh:       jsr shudder                     // the bus, bus stop and classroom shake
                lda stage
                cmp #4
                bne mdraw
                lda lean                        // the classroom jolts from side to side
                lsr
                lsr
                clc
                adc #$11
                sta wob
                jmp mdraw
!skip:          lda scene                       // no freeze: run the scene
                bne !skip+
                jsr ttitle                      // 0: title screen
                jmp mdraw
!skip:          cmp #1
                bne !skip+
                jsr play                        // 1: the game proper
                jmp mdraw
!skip:          cmp #4                          // 2, 3: a scene won or lost
                bcs !skip+
                jsr ending
                jmp mdraw
!skip:          jsr paprun                      // 4-6: report, honours board, end of term
mdraw:          lda stage                       // --- where the picture will be next frame
                bne !skip+
                jsr camera                      // playground: follow the hero
                jmp !skip++
!skip:          jsr mksegs                      // elsewhere: plan the raster splits
!skip:
                ldx copied                      // did the scroll have to copy fresh columns this trip?
                lda #0
                sta copied
                lda scene                       // on the title nothing moves across the screen,
                bne !skip+                      // so a redraw frame can keep the old sprites
                cpx #0                          // ...so skip the sprite build on a frame that redrew scenery,
                bne !skip++
                lda speak                       // and on every other trip while the title says its name
                and ticks
                lsr
                bcs !skip++
!skip:
m_build:        jsr build                       // actors -> sorted sprite list for the multiplexer
!skip:
m_hud:          jsr hud                         // score panel
                inc dbgf                        // one more trip done
                jmp main
copied:         .byte 0                         // set by scroll when it copied columns
dbgf:           .byte 0                         // counts finished frames (read by the tests)
ntsc:           .byte 0                         // 1 on a sixty-frames-a-second (NTSC) machine
ntc:            .byte 5                         // trips until the next rest frame
ntm:            .byte 6                         // the same idea for the music: it rests one frame in six
stmr:           .byte 196                       // timer value between speech samples (196 PAL, 204 NTSC)

// -------------------------------------------------------------------------------------------------
// rand - next pseudo-random byte in rnd
// An eight-bit shift register with feedback (taps $b8): every value from 1 to 255 comes round once
// before the sequence repeats.
// -------------------------------------------------------------------------------------------------
rand:           lda rnd
                lsr                             // shift right; if a 1 fell out...
                bcc !skip+
                eor #$b8                        // ...feed it back in
!skip:          sta rnd
                rts

// -------------------------------------------------------------------------------------------------
// readjoy - read the joystick in port 2 (or the recorded moves of a demo)
// out: joy  = switches held now: bit 0 up, 1 down, 2 left, 3 right, 4 fire (1 = pressed)
//      joye = those newly pressed this trip
// -------------------------------------------------------------------------------------------------
readjoy:        lda joy                         // remember last trip's
                sta joyp
                lda $dc00                       // the port reads 0 for a closed switch...
                eor #$ff                        // ...so turn it over
                and #$1f                        // five switches
                ldx demo                        // a demo is playing: take its recorded moves instead
                beq !skip+
                jsr demoin
!skip:          sta joy
                eor joyp                        // changed since last time...
                and joy                         // ...and now down: just pressed
                sta joye
                rts

// -------------------------------------------------------------------------------------------------
// colours - fill colour memory, a colour to each text row
// Row 0 yellow, row 1 white, row 2 brown and the same again for every row below (the accumulator
// is simply left alone). The loop is unrolled: one store per row, forty times.
// -------------------------------------------------------------------------------------------------
colours:        ldx #39
!loop:
        .for (var r=0; r<25; r++) {
          .if (r==0) {
                lda #7                          // row 0: yellow
          } else .if (r==1) {
                lda #1                          // row 1: white
          } else .if (r==2) {
                lda #9                          // row 2 and all the rest: brown
          }
                sta $d800+r*40,x
        }
                dex
                bmi !skip+
                jmp !loop-                      // (too far for a branch)
!skip:          rts
