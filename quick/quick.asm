// =================================================================================================
// HamCom's plain start-up: the game without the loading screen
//
// The game fills memory from $0801 to $fa15, which is more than can be loaded in one piece: a
// program loaded from disk or tape cannot be put over the I/O chips at $d000. So what is loaded
// is this short program with the game packed to half its size behind it. RUN it, and in about
// two seconds it has unpacked the game and started it.
//
//   1  "go" switches every ROM and chip out, leaving 64K of plain memory
//   2  it copies the unpacker to $0340, the old cassette buffer, where nothing will overwrite it
//   3  it moves the packed game to the very top of memory
//   4  the unpacker writes the game out from $0801 upwards. It finishes just before it would
//      reach the packed data it is still reading - build.py checks that it never catches up
//   5  the chips are switched back in and the game is started
//
// The packed data is a string of pieces, each starting with a byte N:
//   N = 1-127     N plain bytes follow: copy them
//   N = 128-255   a run that has been written before: its length is N - 125 (3 to 130 bytes), and
//                 the next two bytes say how far back it starts (low byte first)
//   N = 0         the end
//
// quickconst.asm and packed.bin are made by build.py.
// =================================================================================================
#import "quickconst.asm"

        * = $0801 "BASIC line: 10 SYS 2061"
                .word basicend, 10              // link to the next BASIC line (there is none), then the line number
                .byte $9e                       // the token for SYS
                .text "2061"                    // its argument, in digits
                .byte 0                         // end of the line
basicend:       .word 0                         // end of the program
                .errorif * != 2061, "the SYS number in the BASIC line must be the address of go"

go:             sei                             // no interrupts from here on
                lda #$7f                        // both timer chips: no interrupts, and clear any that are waiting
                sta $dc0d
                sta $dd0d
                lda $dc0d
                lda $dd0d
                lda #$0b                        // screen off
                sta $d011
                lda #$34                        // memory everywhere: no ROMs, no chips
                sta $01
                ldx #0                          // the unpacker goes to $0340 (a whole page is copied; it is shorter)
!loop:          lda unp,x
                sta $0340,x
                inx
                bne !loop-
                ldx #>(PACKLEN+255)             // pages of packed data, counting a part page as one
go_c:           ldy #0                          // move them to end at $ffff: the last page first, so that
go_f:           lda packend-256,y               // nothing is overwritten before it has been moved
                sta $ff00,y
                iny
                bne go_f
                dec go_f+2                      // both addresses down a page (their high bytes are in the code above)
                dec go_f+5
                dex
                bne go_c
                jmp $0340

unp:
.pseudopc $0340 {
// The unpacker, as it runs at $0340.  $f8/$f9 = reading, $fa/$fb = writing, $fc/$fd = copying a run from
                lda #<PACKTOP                   // where the packed data now starts
                sta $f8
                lda #>PACKTOP
                sta $f9
                lda #<ORG                       // where the game goes
                sta $fa
                lda #>ORG
                sta $fb
                ldy #0                          // Y stays 0 throughout
next:           lda ($f8),y                     // the next piece
                beq done                        // 0: the end
                bmi match                       // 128 or more: a run
                tax                             // --- X plain bytes
                jsr incs
!loop:          lda ($f8),y
                sta ($fa),y
                jsr incs
                jsr incd
                dex
                bne !loop-
                beq next                        // (always taken)
match:          and #$7f                        // --- a run: X = its length...
                clc
                adc #3
                tax
                jsr incs
                sec                             // ...copied from "writing" less the distance back
                lda $fa
                sbc ($f8),y                     // (low byte of the distance...
                sta $fc
                jsr incs
                lda $fb
                sbc ($f8),y                     // ...and high byte)
                sta $fd
                jsr incs
!loop:          lda ($fc),y                     // a byte at a time, forwards (so a run may overlap itself)
                sta ($fa),y
                jsr incd
                inc $fc
                bne !skip+
                inc $fd
!skip:          dex
                bne !loop-
                beq next                        // (always taken)
incs:           inc $f8                         // one further on in the packed data
                bne !skip+
                inc $f9
!skip:          rts
incd:           inc $fa                         // one further on in the game
                bne !skip+
                inc $fb
!skip:          rts
done:           lda #$35                        // the chips back in (the ROMs stay out: the game wants it so)
                sta $01
                jmp START                       // the game
}
// The packed game. A little padding first, so that it ends exactly on a page boundary: "go" moves it a page at a time.
pad0:           .fill (256 - ((pad0 + PACKLEN) & 255)) & 255, 0
                .import binary "packed.bin"
packend:
