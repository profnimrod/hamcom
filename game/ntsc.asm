// HamCom for the Commodore 64 - game/ntsc.asm - set-up for NTSC machines. Part of hamcom.asm.

// -------------------------------------------------------------------------------------------------
// usa - set up for an NTSC machine: sixty frames a second and a slightly faster clock
// The game rests one frame in six (see main), the tune one frame in six (irqd), and every note is
// put back in pitch: the SID's frequencies scale with the clock, so each table entry is reduced
// by a 32nd and a 256th - very nearly the ratio of the two clocks, 985248 to 1022727.
// -------------------------------------------------------------------------------------------------
usa:            inc ntsc
                lda #204                        // 5000 speech samples a second on this clock
                sta stmr
                ldx #107                        // every note in the table
!loop:          lda frql,x                      // t2:t1 = frequency * 8 / 256, that is, a 32nd of it
                sta t0
                lda frqh,x
                sta t1
                sta t3                          // t3 = a 256th
                lda #0
                sta t2
                ldy #3
!loop:          asl t0
                rol t1                          // (times 8)
                rol t2
                dey
                bne !loop-
                sec                             // less a 32nd ...
                lda frql,x
                sbc t1
                sta frql,x
                lda frqh,x
                sbc t2
                sta frqh,x
                sec                             // ... and a 256th: near enough 985248/1022727
                lda frql,x
                sbc t3
                sta frql,x                      // (with a borrow from the high byte if need be)
                bcs !skip+
                dec frqh,x
!skip:          dex
                bpl !loop--
                rts
