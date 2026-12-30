// =================================================================================================
// HamCom's loading screen, part 1: start-up, the unpacker, and the hand-over to the game
//
// The game is one file. RUN it, and this code puts a picture on the screen, starts a tune and
// stripes in the border, and unpacks the game behind them - slowly, in time with the tune, so that
// the bar under the picture is full as the last chord lands. Fire or a key cuts the wait short.
//
// What the file holds, and where each part goes:
//
//   stage0          $0801  the BASIC line and the start-up code
//   resimg       -> $0400  "the code that stays": unpacker, pacing, the last second. It sits in the
//                          old text screen, out of the way of everything the game overwrites
//   lz1 (packed) -> $c000  ldblock.asm: interrupts, lights, the tune and its player; screen colours at $cc00
//   lz2 (packed) -> $e000  the picture, a multicolour bitmap
//   lzc (packed) -> $d800  the picture's colour memory (by way of $bc00)
//   game.lz                the game, packed in two parts
//
// Why two parts? Unpacked, the game fills memory from $0801 to $fa15, and the picture, the tune
// and the packed game itself are all in its way. So the packed game is first moved up to end at
// $c000, and part A ($0801-$90ff) is unpacked below it while the picture shows: the unpacker
// writes upwards and never catches up with the data it is reading. Part B ($9100 upwards) has to
// land on top of the picture and the tune, so it comes last, in about a second, with the screen
// black and the school bell ringing: its packed data is moved to the very top of memory and
// unpacked below itself in the same way, with every ROM and chip switched out.
//
// Zero page: $02-$15 is shared with ldblock.asm, which sets "skip", "fin", "tgt" and "hintw" from
// its interrupt; the unpacker's own pointers are at $f8-$fd.
// =================================================================================================

#import "ldconst.asm"
                .encoding "screencode_mixed"    // text is stored as screen codes: lower case in the source shows as capitals
.label skip    = $02                            // non-zero once fire or a key has asked to cut the wait short
.label fin     = $03                            // non-zero once the tune (or its fade-out) is over
.label tgt     = $05                            // how far the unpacker may go (16 bits; kept by the interrupt)
.label outl    = $07                            // how far it has got
.label outh    = $08
.label barn    = $09                            // where the bar grows next
.label barp    = $0b                            // how much of the bar is drawn
.label hintw   = $14                            // which words the line under the picture should show (set by the interrupt)
.label hints   = $15                            // and which it does show
.label src     = $f8                            // the unpacker: where it is reading...
.label dst     = $fa                            // ...and writing
.label from    = $fc                            // ...and where a repeated run is copied from
.label mlen    = $fc                            // moveup: bytes to move (shares its place with "from")
.label LDINIT  = $c000                          // ldblock.asm's three entry points: switch everything on...
.label LDSTOP  = $c003                          // ...switch it off...
.label LDHINT  = $c006                          // ...and change the words under the picture
.label BAR     = $fe48                          // the bar's first cell in the picture (row 24, cell 9)
.label TEMPCOL = $bc00                          // the picture's colour-memory half is unpacked here first

// The school bell of the last second (see phase2 and bell)
.const STRIKE  = 30800                  // cycles between the hammer's moves: a thirty-second of a second
.label BELLOFF = $e4                    // the page of memory at which the ringing stops
.const BELLF   = 17035                  // 1000 Hz, ring-modulated by
.const BELLM   = 46950                  // 2756 Hz: the strong partials are their sum and difference

// -------------------------------------------------------------------------------------------------
// stage0 - the program as loaded: one BASIC line, "1984 SYS 2061", and the start-up code
// -------------------------------------------------------------------------------------------------
        * = $0801 "BASIC line: 1984 SYS 2061"
                .word basicend, 1984            // link to the next BASIC line (there is none), then the line number
                .byte $9e                       // the token for SYS
                .text "2061"                    // its argument, in digits
                .byte 0                         // end of the line
basicend:       .word 0                         // end of the program
                .errorif * != 2061, "the SYS number in the BASIC line must be the address of stage0"
stage0:         sei                             // no interrupts, binary arithmetic
                cld
                lda #$0b                        // screen off: the code that stays goes where the screen was
                sta $d011
                lda #0                          // black border and background
                sta $d020
                sta $d021
                lda #$7f                        // both timer chips: no interrupts, and clear any that are waiting
                sta $dc0d
                sta $dd0d
                lda $dc0d
                lda $dd0d
                ldx #0                          // copy the code that stays (1K) to $0400
!loop:          lda resimg,x
                sta $0400,x
                lda resimg+$100,x               // (four pages)
                sta $0500,x
                lda resimg+$200,x
                sta $0600,x
                lda resimg+$300,x
                sta $0700,x
                inx
                bne !loop-
                lda #$35                        // ROMs out, the chips stay
                sta $01
                lda #<anrti                     // NMI and IRQ to a plain "rti" for now (RESTORE is an NMI)
                sta $fffa
                sta $fffe
                lda #>anrti
                sta $fffb
                sta $ffff
                ldx #$ff                        // a fresh stack
                txs
                ldx #$1f                        // clear our zero page
                lda #0
!loop:          sta $02,x
                dex
                bpl !loop-
                lda #<lz1                       // the loader's own code, tune and screen colours
                ldx #>lz1
                ldy #>LDINIT
                jsr unp0
                lda #<lz2                       // the picture
                ldx #>lz2
                ldy #$e0
                jsr unp0
                lda #<lzc                       // and its colour memory
                ldx #>lzc
                ldy #>TEMPCOL
                jsr unp0
                ldx #0                          // colour memory can only be reached at $d800 with the chips switched in: copy it there
!loop:          lda TEMPCOL,x
                sta $d800,x
                lda TEMPCOL+$100,x              // (four pages: all 1,000 cells and a few over)
                sta $d900,x
                lda TEMPCOL+$200,x
                sta $da00,x
                lda TEMPCOL+$300,x
                sta $db00,x
                inx
                bne !loop-
                jmp phase1                      // carry on in the code that stays

// -------------------------------------------------------------------------------------------------
// unp0 - unpack from A/X (low/high) to page Y
// -------------------------------------------------------------------------------------------------
unp0:           sta src
                stx src+1
                sty dst+1
                lda #0
                sta dst
                jmp unpack

resimg:
.pseudopc $0400 {

// =================================================================================================
// The code that stays
//
// Assembled to run at $0400, though it is stored here in the file (stage0 copies it down).
//
// stage0, outside the brackets, needs three of the labels in here. They are written @unpack, @anrti
// and @phase1: the @ makes Kick Assembler put a label in the outermost scope whatever block it is in.
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// unpack - the unpacker
// in: src = packed data, dst = where to write
// The packed data is a string of pieces, each starting with a byte N:
//   N = 1-127     N plain bytes follow: copy them
//   N = 128-255   a run that has been written before: its length is N - 125 (3 to 130 bytes), and
//                 the next two bytes say how far back from dst it starts (low byte first)
//   N = 0         the end
// Before every piece it calls "hook", a jump that the loader points at whatever should happen
// between pieces: pacing against the tune (pace), or flickering the border (flick).
// -------------------------------------------------------------------------------------------------
@unpack:
unpack_tok:     jsr hook
                ldy #0                          // the piece's first byte
                lda (src),y
                beq unpack_end
                bmi unpack_cpy
                tax                             // --- X plain bytes
                inc src                         // (step over the count)
                bne !skip+
                inc src+1
!skip:
!loop:          lda (src),y
                sta (dst),y
                iny
                dex
                bne !loop-
                tya                             // both pointers move on by the number copied
                clc
                adc src
                sta src
                bcc !skip+
                inc src+1
!skip:          tya                             // (the count again, for dst)
unpack_adv:     clc
                adc dst
                sta dst
                bcc unpack_tok
                inc dst+1
                bne unpack_tok                  // (always taken)
unpack_cpy:     and #$7f                        // --- a run: X = its length...
                clc
                adc #3
                tax
                iny
                sec                             // ...from = dst - the distance back
                lda dst
                sbc (src),y
                sta from
                iny
                lda dst+1
                sbc (src),y
                sta from+1
                clc                             // src steps over the three bytes
                lda src
                adc #3
                sta src
                bcc !skip+
                inc src+1
!skip:          ldy #0                          // copy it forwards, a byte at a time (so a run may overlap itself)
!loop:          lda (from),y
                sta (dst),y
                iny
                dex
                bne !loop-
                tya                             // dst moves on by its length (never nought: the branch is always taken)
                bne unpack_adv
unpack_end:     rts
hook:           jmp nohook                      // (the address is written in by phase1 and phase2)

// -------------------------------------------------------------------------------------------------
// moveup - move a block of memory to a higher address
// in: src and dst = the ENDS of the block and of its new place, mlen = its length
// Working from the last byte down means the block may overlap its own destination.
// -------------------------------------------------------------------------------------------------
moveup:         ldx mlen+1                      // whole pages first...
                beq moveup_part
moveup_pg:      dec src+1
                dec dst+1
moveup_hk:      bit mflick                      // (in the last second this becomes a jsr: the border counts the pages)
                ldy #0
!loop:          dey                             // (Y runs 255 down to 0)
                lda (src),y
                sta (dst),y
                tya
                bne !loop-
                dex
                bne moveup_pg
moveup_part:    ldy mlen                        // ...then the odd bytes
                beq nohook
                sec                             // step both pointers down by that many
                lda src
                sbc mlen
                sta src
                bcs !skip+
                dec src+1
!skip:          sec                             // (and dst the same)
                lda dst
                sbc mlen
                sta dst
                bcs !skip+
                dec dst+1
!skip:
!loop:          dey                             // then copy that part, from its top byte down
                lda (src),y
                sta (dst),y
                tya
                bne !loop-
nohook:         rts                             // (also the hook that does nothing)
@anrti:         rti                             // where the interrupt vectors point when nothing should happen

// -------------------------------------------------------------------------------------------------
// phase1 - while the picture shows
// Start the show, tuck the packed game away, and unpack part A in step with the tune.
// -------------------------------------------------------------------------------------------------
@phase1:        jsr LDINIT                      // picture, tune and stripes
                cli
                lda #<pkend                     // the packed game moves up to end at $c000 (part B is parked there)
                sta src
                lda #>pkend
                sta src+1
                lda #0
                sta dst
                lda #$c0
                sta dst+1
                lda #<PKLEN                     // its length
                sta mlen
                lda #>PKLEN
                sta mlen+1
                jsr moveup
                lda #<PKA                       // part A, kept in step with the tune
                sta src
                lda #>PKA
                sta src+1
                lda #<ORG                       // unpacked to $0801 upwards
                sta dst
                lda #>ORG
                sta dst+1
                lda #<BARSTEP                   // the bar grows a notch for every BARSTEP bytes unpacked
                sta barn
                lda #>BARSTEP
                sta barn+1
                lda #<pace                      // between pieces: pace
                sta hook+1
                lda #>pace
                sta hook+2
                jsr unpack
!loop:          lda fin                         // the last chord dies away (or the fade-out ends)
                beq !loop-
                jmp phase2

// -------------------------------------------------------------------------------------------------
// pace - the unpacker's hook while the picture shows
// Draws the progress bar, then waits until the interrupt (ldblock.asm) has allowed the unpacker
// to go further: "tgt" rises by RATE/256 bytes every tick of the tune, and reaches the size of
// part A just as the tune ends. If the wait is cut short there is no waiting at all.
// -------------------------------------------------------------------------------------------------
pace:           sec                             // out = bytes unpacked so far
                lda dst
                sbc #<ORG
                sta outl
                lda dst+1
                sbc #>ORG
                sta outh
                lda outl                        // reached the next notch of the bar?
                cmp barn
                lda outh
                sbc barn+1
                bcc pace_w
                ldx barp                        // one more notch of the bar: two bright lines over two darker
                cpx #BARLEN
                bcs pace_w
                inx
                stx barp
                txa                             // Y = which of the four dots in a byte, X = which cell (8 bytes each)
                and #3
                tay
                txa
                and #$fc
                asl
                tax
                lda BAR+2,x                     // lines 2 and 3 of the cell...
                ora bar3,y
                sta BAR+2,x
                sta BAR+3,x
                lda BAR+4,x                     // ...and 4 and 5, in the darker one
                ora bar2,y
                sta BAR+4,x
                sta BAR+5,x
                clc                             // the next notch is BARSTEP bytes further on
                lda barn
                adc #<BARSTEP
                sta barn
                lda barn+1
                adc #>BARSTEP
                sta barn+1
pace_w:         lda skip                        // cut short?
                bne pace_fast
                lda hintw                       // time to change the words under the picture?
                cmp hints
                beq !skip+
                sta hints
                jsr LDHINT
!skip:          lda outl                        // wait here until out < tgt
                cmp tgt
                lda outh
                sbc tgt+1
                bcs pace_w
                rts
pace_fast:      lda #$7f                        // in a hurry: no more stripe interrupts, the border just counts
                sta $dd0d
                inc $d020
                rts
bar3:           .byte $c0,$30,$0c,$03           // a dot's two bits for each of the four places in a byte: 11, the brighter colour...
bar2:           .byte $80,$20,$08,$02           // ...and 10, the darker
                .errorif * > MSG, "first half of the staying code is too long"
pad1:           .fill MSG - pad1, $20           // (spaces up to the message)

// One line of the screen is not black on black in the last second: these forty characters, which
// therefore have to sit exactly where row 12 of the old text screen is (MSG = $05e0).
                .text "             get to class!              "  // (screen codes: lower case in the source gives capitals on the screen)
                .errorif * != MSG+40, "message must be forty characters"

// -------------------------------------------------------------------------------------------------
// phase2 - the last second
// The picture and tune are switched off, the screen becomes the text screen again (this code is
// what it shows, so everything is coloured black except the message), the bell rings, and part B
// is moved to the top of memory and unpacked with nothing but RAM switched in.
// -------------------------------------------------------------------------------------------------
phase2:         sei
                jsr LDSTOP                      // interrupts, sound and picture off
                lda #<anrti                     // interrupts point at "rti" again
                sta $fffa
                sta $fffe
                lda #>anrti
                sta $fffb
                sta $ffff
                ldx #0                          // black writing on black: this code is where the screen is
                txa
!loop:          sta $d800,x
                sta $d900,x
                sta $da00,x
                sta $db00,x
                inx
                bne !loop-
                ldx #39                         // ...the message, in yellow
                lda #7
!loop:          sta $d800+(MSG-$0400),x
                dex
                bpl !loop-
                lda #$1b                        // screen on
                sta $d011
                ldx #bellend-bellreg-1          // the school bell: a ring-modulated triangle that the timer makes tremble
!loop:          lda bellreg,x                   // set the bell's SID registers from the table
                ldy bellnum,x
                sta $d400,y
                dex
                bpl !loop-
                lda #<bell                      // the timer's NMI is now the bell's hammer
                sta $fffa
                lda #>bell
                sta $fffb
                lda #<STRIKE                    // every STRIKE cycles
                sta $dd04
                lda #>STRIKE
                sta $dd05
                lda #$81                        // timer interrupt on, timer running
                sta $dd0d
                lda #$11
                sta $dd0e
                lda #$34                        // nothing but memory now
                sta $01
                lda #$20                        // the "bit mflick" in moveup becomes "jsr mflick"
                sta moveup_hk
                lda #0                          // part B goes to the very top
                sta src
                lda #$c0                        // (the packed game ends at $c000)
                sta src+1
                lda #$fa                        // ...to end at $fffa
                sta dst
                lda #$ff
                sta dst+1
                lda #<PKBLEN                    // its length
                sta mlen
                lda #>PKBLEN
                sta mlen+1
                jsr moveup
                lda #<PKB                       // and unpack it from there...
                sta src
                lda #>PKB
                sta src+1
                lda #<SPLIT                     // ...to $9100 upwards
                sta dst
                lda #>SPLIT
                sta dst+1
                lda #<flick                     // between pieces: flick
                sta hook+1
                lda #>flick
                sta hook+2
                jsr unpack
                lda #$35                        // chips back in
                sta $01
                lda #$7f                        // stop the bell's timer
                sta $dd0d
                lda #0
                sta $dd0e
                lda $dd0d
                ldx #$18                        // silence
                lda #0
!loop:          sta $d400,x
                dex
                bpl !loop-
                sta $d020                       // black border, screen off
                lda #$0b
                sta $d011
                lda #$7f                        // (joystick lines as the game expects)
                sta $dc00
                jmp START                       // the game

// -------------------------------------------------------------------------------------------------
// flick - the unpacker's hook in the last second: one more stripe in the border
// The border and the SID can only be reached with the chips switched in ($01 = $35), and the
// unpacker runs with them out ($34): inc and dec of $01 switch between the two.
// -------------------------------------------------------------------------------------------------
flick:          inc $01                         // the chips, for a moment
                inc $d020
                lda dst+1                       // near the end the bell is left to die away
                cmp #BELLOFF
                bcc !skip+
                lda #$7f                        // the hammer stops...
                sta $dd0d
                lda #$14                        // ...the gate goes off (ring-modulated triangle, released)...
                sta $d404
                lda #$0f                        // ...and the volume stays up for the release
                sta $d418
!skip:          dec $01                         // memory only again
                rts

// -------------------------------------------------------------------------------------------------
// mflick - the same for moveup: a stripe for every page moved
// -------------------------------------------------------------------------------------------------
mflick:         inc $01
                inc $d020
                dec $01
                rts

// -------------------------------------------------------------------------------------------------
// bell - the bell's hammer (the timer's NMI in the last second)
// A steady ring-modulated tone is made to tremble by turning the volume down and up again sixteen
// times a second. (Striking the note afresh each time would be the obvious way, but the SID's
// envelope cannot be restarted that fast.) It may interrupt the unpacker with the chips switched
// out, so it switches them in for itself and puts $01 back as it found it.
// -------------------------------------------------------------------------------------------------
bell:           pha
                lda $01
                pha
                lda #$35
                sta $01
                lda $dd0d                       // acknowledge the timer
                lda bvol                        // volume 15 <-> 5
                eor #$0a
                sta bvol
                sta $d418
                pla
                sta $01
                pla
                rti
bvol:           .byte $0f                       // the volume just written
bellreg:        .byte $15,$0f,$f7,$00,>BELLM,<BELLM,>BELLF,<BELLF  // the bell's register values...
bellend:
bellnum:        .byte $04,$18,$06,$05,$0f,$0e,$01,$00  // ...and which SID register each goes to: $d404 control, $d418 volume, $d406/5 envelope, $d40f/e voice 3, $d401/0 voice 1
                .errorif * > $0800, "the staying code is too long"
resend:
pad2:           .fill $0800 - pad2, 0           // (fill the staying code up to exactly 1K)
}
lz1:            .import binary "lz1.bin"        // packed: ldblock.asm's code and data
lz2:            .import binary "lz2.bin"        // packed: the picture
lzc:            .import binary "lzc.bin"        // packed: its colour memory
                .import binary "game.lz"        // packed: the game, part A then part B
pkend:
