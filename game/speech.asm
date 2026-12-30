// HamCom for the Commodore 64 - game/speech.asm - sampled speech. Part of hamcom.asm.

// -------------------------------------------------------------------------------------------------
// nmi - the title's speech: four-bit samples through the volume register, 5,000 a second
//
// A timer on the second CIA chip fires this non-maskable interrupt every 196 cycles. Writing the
// SID chip's volume register moves its output up or down a step, which makes a crude four-bit
// sound converter. The samples are packed two to a byte: low half first, then high half.
// The handler is as short as it can be made, because it runs 5,000 times a second on top of
// everything else - the title screen has about a third less time for its other work.
// -------------------------------------------------------------------------------------------------
nmi:            pha
                lda $dd0d                       // acknowledge the timer
                lda speak                       // nothing to say: a stray RESTORE key
                bne !skip+
                pla
                rti
!skip:
                lda snib                        // which half of the byte?
                bne nmi_hi
                tya                             // low half: fetch a new byte
                pha
                ldy #0
                lda (sptr),y
                sta sbyt
                and #15
                sta $d418
                inc snib                        // high half next time
                inc sptr                        // next byte
                bne !skip+
                inc sptr+1
                lda sptr+1                      // the end of the recording?
                cmp #>(speeche+255)
                bcc !skip+
                lda #$7f                        // yes: timer interrupt off
                sta $dd0d
                lda #0                          // and no longer speaking
                sta speak
!skip:          pla                             // restore Y and A (the NMI saved them on the stack)
                tay
                pla
                rti
nmi_hi:         lda sbyt                        // high half of the same byte
                lsr
                lsr
                lsr
                lsr
                sta $d418
                dec snib                        // low half next time
                pla
                rti

// -------------------------------------------------------------------------------------------------
// say - start the speech: point at the recording, start the timer
// -------------------------------------------------------------------------------------------------
say:            lda #<speech                    // from the first sample...
                sta sptr
                lda #>speech
                sta sptr+1
                lda #0                          // ...and the first half of its byte
                sta snib
                lda #1                          // speaking
                sta speak
                ldx #0                          // hold all voices high so the samples are loud
                lda #$f0                        // full sustain...
                sta $d406
                sta $d40d
                sta $d414
                lda #$49                        // ...pulse wave held still by the "test" bit, gate on
                sta $d404
                sta $d40b
                sta $d412
                lda stmr                        // the timer: cycles between samples
                sta $dd04
                lda #0
                sta $dd05
                lda #$81                        // timer A may interrupt
                sta $dd0d
                lda #$11                        // load it and start it, free-running
                sta $dd0e
                rts
