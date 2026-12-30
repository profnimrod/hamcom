// =================================================================================================
// HamCom's loading screen, part 2: what runs at $c000 while the game unpacks
//
// Two interrupts do everything, while the main program (loader.asm) is busy unpacking:
//
//   nmi   a timer on the second CIA chip. Each time it runs out the border changes colour, and
//         the next wait is short or long according to the next bit of the packed game - which is
//         how the border of a turbo tape loader got its look
//   irq   the raster interrupt at line 251, below the picture, once a frame:
//         fx    the lights: stripe colours for this bar of the tune, drum flashes, lightning,
//               and the shimmer on the logo
//         play  the tune (three voices, with the drums sharing the bass's voice)
//         then  how far the unpacker may go, and a look at the fire button and keyboard
//
// Assembled on its own, to a plain binary with no load address; build.py packs it and loader.asm
// carries it as lz1. The picture's screen colours follow at $cc00, and its bitmap is at $e000.
// =================================================================================================

#import "ldconst.asm"
        .label skip    = $02                    // set here when fire or a key asks to cut the wait short
        .label fin     = $03                    // set here when the tune (or its fade-out) is over
        .label tgtf    = $04                    // how far the unpacker may have got by now: a fraction...
        .label tgt     = $05                    // ...and the 16-bit count of bytes (read by pace in loader.asm)
        .label pp      = $0c                    // the player's place in a pattern
        .label t0      = $0e                    // scratch, for the interrupt
        .label t1      = $0f
        .label t2      = $10
        .label t3      = $11
        .label t4      = $12
        .label t5      = $13
        .label hintw   = $14                    // which words the line under the picture should show
        .const SHORT   = 256                    // a 0 bit: the border changes colour again after this many cycles (4 lines)
        .const LONG    = 440                    // a 1 bit (7 lines)
                .errorif (>SHORT) != (>LONG), "the two stripe times must share a high byte"

// Numbers that belong to the tune and the picture. They are needed before tune.asm and glint.asm are
// brought in, so they live here; generators/mktune.py and mkpic.py work them out.
        .const STEP    = 5                      // frames to a step (a sixteenth note)
        .const TAIL    = 50                     // frames for the last chord to ring after the last pattern ends
        .const KICKI   = 1                      // the instruments that flash the border: bass drum...
        .const SNARI   = 2                      // ...snare with bass...
        .const SNAREI  = 7                      // ...and snare alone
        .const GROWS   = 12                     // rows of the picture that have such cells

        * = $c000 "Loader: interrupts, lights, tune"

// Three entry points, at fixed addresses, for loader.asm
                jmp ldinit                      // $c000  LDINIT: switch everything on
                jmp ldstop                      // $c003  LDSTOP: switch it off
                jmp swaphint                    // $c006  LDHINT: change the words under the picture

// -------------------------------------------------------------------------------------------------
// ldinit - switch on: picture, interrupts, tune, stripes
// A PAL machine draws 312 raster lines a frame and an NTSC one 262 or 263, so the highest line
// number ever seen in $d012 (its low eight bits, read while the ninth is set) tells them apart:
// $37 on PAL, $05 or $06 on NTSC.
// -------------------------------------------------------------------------------------------------
ldinit:
!loop:          lda $d012                       // British or American television? The number of the last line tells
!loop:          cmp $d012                       // wait for the line to change...
                beq !loop-
                bmi !loop--                     // ...and go round again unless it went down: that happens once a frame, and A is then the last line's number
                cmp #$20                        // below $20: NTSC
                bcs !skip+
                jsr usa
!skip:          ldx #$18                        // silence the SID
                lda #0
!loop:          sta $d400,x
                dex
                bpl !loop-
                lda $dd00                       // the video chip looks at $c000-$ffff
                and #$fc
                sta $dd00
                lda #$38                        // screen colours at $cc00, picture at $e000
                sta $d018
                lda #$18                        // multicolour, 40 columns
                sta $d016
                lda #0                          // black background and border, no sprites
                sta $d021
                sta $d020
                sta $d015
                lda #<irq                       // our two interrupt handlers (the ROMs are switched out: these are the real vectors)
                sta $fffe
                lda #>irq
                sta $ffff
                lda #<nmi
                sta $fffa
                lda #>nmi
                sta $fffb
                lda #251                        // raster interrupt at line 251...
                sta $d012
                lda #$3b                        // multicolour bitmap on
                sta $d011
                lda #1                          // ...enabled, and any old request cleared
                sta $d01a
                lda #$ff
                sta $d019
                jsr minit                       // the tune, from the top
                lda #<SHORT                     // a timer on the second CIA fires the stripe interrupt
                sta $dd04
                lda #>SHORT
                sta $dd05
                lda #$81                        // timer A interrupt on (on this chip that means NMI)...
                sta $dd0d
                lda #$11                        // ...and the timer started, running round and round
                sta $dd0e
                lda #$ff                        // joystick and keyboard lines
                sta $dc02
                sta $dc00
                lda #0
                sta $dc03
                rts

// -------------------------------------------------------------------------------------------------
// usa - an NTSC machine: sixty frames a second and a faster clock
// The tune rests one frame in six (see irq) and every note is put back in pitch: the SID's
// frequencies scale with the clock, so each table entry is reduced by a 32nd and a 256th.
// -------------------------------------------------------------------------------------------------
usa:            inc ntsc
                ldx #72                         // all 73 notes
usa_n:          lda frql,x                      // t2:t1 = frequency * 8 / 256, a 32nd of it; t3 = a 256th
                sta t0
                lda frqh,x
                sta t1
                sta t3
                lda #0
                sta t2
                ldy #3                          // (three doublings)
!loop:          asl t0
                rol t1
                rol t2
                dey
                bne !loop-
                sec                             // less the 32nd...
                lda frql,x
                sbc t1
                sta frql,x
                lda frqh,x
                sbc t2
                sta frqh,x
                sec                             // ...and the 256th
                lda frql,x
                sbc t3
                sta frql,x                      // (with a borrow from the high byte if need be)
                bcs !skip+
                dec frqh,x
!skip:          dex                             // next note
                bpl usa_n
                rts

// -------------------------------------------------------------------------------------------------
// ldstop - switch off: interrupts, sound and picture, and the video chip back to its usual memory
// -------------------------------------------------------------------------------------------------
ldstop:         lda #$7f                        // timer interrupt off, timer stopped
                sta $dd0d
                lda #0
                sta $dd0e
                lda $dd0d
                lda #0                          // raster interrupt off
                sta $d01a
                lda #$ff
                sta $d019
                ldx #$18                        // silence
                lda #0
!loop:          sta $d400,x
                dex
                bpl !loop-
                lda #$0b                        // screen off
                sta $d011
                lda #0
                sta $d020
                sta $d021
                lda $dd00                       // the video chip looks at $0000-$3fff again...
                ora #3
                sta $dd00
                lda #$15                        // ...with the screen at $0400...
                sta $d018
                lda #$08                        // ...and no multicolour
                sta $d016
                rts

// =================================================================================================
// The stripes
//
// Every time the timer runs out the border changes colour, and the next wait is short (256
// cycles, about four raster lines) or long (440 cycles, seven lines) according to the next bit
// of the game's own packed data - the recipe of a turbo tape loader's border, here driven by
// the very bytes that are being unpacked. The handler is as short as it can be made: it keeps A
// in the operand of its last instruction instead of on the stack, and uses neither X nor Y.
// =================================================================================================

nmi:            sta nmia+1                      // save A
                lda $dd0d                       // acknowledge the timer
                lsr sbits                       // next bit into the carry. A 1 planted above the eight data bits marks the end:
                bne !skip+                      // when nothing but nought is left, fetch another byte
sptr:           lda SCAN0                       // eight more bits
                sec                             // (plant the marker, and shift the first bit out)
                ror
                sta sbits
                inc sptr+1                      // move the "lda" above on to the next byte
                bne !skip+
                inc sptr+2
!skip:          lda #<SHORT                     // the next wait: only the low byte of the timer differs
                bcc !skip+
                lda #<LONG
!skip:          sta $dd04
col:            lda #6                          // this stripe's colour (written in by fx and by the line below)
                sta $d020
tog:            eor #6                          // the other colour of the pair next time (the difference is written in by fx)
                sta col+1
nmia:           lda #0                          // A back
                rti
sbits:          .byte 1                         // the bits still to come from the present byte

// -------------------------------------------------------------------------------------------------
// irq - once a frame, at raster line 251: lights, music, pacing, keys
// -------------------------------------------------------------------------------------------------
irq:            pha                             // save A, X and Y
                txa
                pha
                tya
                pha
                lda #$ff                        // acknowledge the raster interrupt
                sta $d019
                jsr fx                          // the lights
                lda ntsc                        // five beats of the tune to six frames on an American machine
                beq !skip+
                dec ntc
                bne !skip+
                lda #6                          // every sixth frame: no music, no pacing
                sta ntc
                bne irq_k
!skip:          jsr play                        // the tune
                lda ended                       // once the tune is over the unpacker's allowance stops rising
                bne irq_k
                clc                             // the unpacker may go this much further
                lda tgtf                        // add RATE/256 bytes
                adc #<RATE
                sta tgtf
                lda tgt                         // (three bytes: fraction, low, high)
                adc #>RATE
                sta tgt
                bcc irq_k
                inc tgt+1
irq_k:          jsr keys                        // fire button and keyboard
                pla                             // restore Y, X and A
                tay
                pla
                tax
                pla
                rti
ntsc:           .byte 0                         // 1 on an NTSC machine
ntc:            .byte 6                         // frames to the next rest

// -------------------------------------------------------------------------------------------------
// keys - cut the wait short? Fire on the joystick in port 2, or any key
// The loader was started by typing RUN and pressing RETURN, and RETURN is still held down as
// the first frames go by. So a button only counts once it has been seen released for ten frames
// running; arm0 and arm1 count those frames for the joystick and for the keyboard.
// -------------------------------------------------------------------------------------------------
keys:           lda skip                        // already asked
                bne keys_x
                lda $dc00                       // fire (port 2, bit 4: 0 = pressed)
                and #$10
                bne keys_r0
                lda arm0                        // pressed: armed? Then that is it
                cmp #10
                bcs keys_go
                lda #0                          // pressed too soon: start counting again
                sta arm0
                beq keys_kb
keys_r0:        lda arm0                        // released: count up to ten
                cmp #10
                bcs keys_kb
                inc arm0
keys_kb:        lda #0                          // --- the keyboard: select every row at once...
                sta $dc00
                lda $dc01                       // ...and any key at all pulls a column low
                ldx #$ff                        // (deselect the rows again)
                stx $dc00
                cmp #$ff
                beq keys_r1
                lda arm1                        // a key is down: armed?
                cmp #10
                bcs keys_go
                lda #0
                sta arm1
                rts
keys_r1:        lda arm1                        // no key: count up to ten
                cmp #10
                bcs keys_x
                inc arm1
keys_x:         rts
keys_go:        lda #1
                sta skip
                rts
arm0:           .byte 0                         // frames the fire button has been seen released (up to ten)
arm1:           .byte 0                         // the same for the keyboard

// -------------------------------------------------------------------------------------------------
// fx - the lights
// The tune's position picks the border stripes' two colours and whether the hint line is due; a
// drum beat overrides the colours for three frames; lightning recolours the background; and a
// band of colour runs along the bright edges of the logo.
// -------------------------------------------------------------------------------------------------
fx:             ldy #0                          // which bar of the tune
                lda steph                       // the bar number = steps played / 16 (the count is 16 bits)
                bmi !skip+                      // (the very first frame: no note yet)
                asl
                asl
                asl
                asl                             // (high byte * 16...
                sta t0
                lda stepl
                lsr                             // ...plus low byte / 16)
                lsr
                lsr
                lsr
                ora t0
                tay
!skip:
                lda hintb,y                     // which words should be under the picture now (loader.asm does the swap)
                sta hintw
                ldx pairb,y                     // the bar's two colours
                lda paira,y
                ldy snarf                       // a snare drum whitens the stripes, a bass drum reddens them
                beq !skip+
                dec snarf
                lda #1                          // white and light grey
                ldx #15
!skip:          ldy kickf
                beq !skip+
                dec kickf
                lda #2                          // red and black
                ldx #0
!skip:          stx t0
                ldy skip                        // (cut short: the stripes have stopped)
                bne !skip+
                ldy #$01                        // hold the stripe interrupt while its two colours change
                sty $dd0d
                sta col+1
                eor t0                          // (the difference between the two is what the NMI wants)
                sta tog+1
                ldy #$81                        // and let it go again
                sty $dd0d
!skip:
                ldy ltng                        // lightning: the black of the sky and the school jumps to blue
                beq !skip+
                dec ltng
!skip:          lda ltab,y                      // the background colour for this frame of the flash (0 = black: no flash)
                sta $d021
                // the bright edges of the logo and the bolts shimmer: a band of colours runs along them.
                // gmask marks which cells of colour memory belong to the edges (rows 0 to GROWS-1, 40 bits a
                // row); every frame a quarter of the rows are recoloured from gtab, each row starting two
                // steps further into the band than the row above, and the whole band moving on every four frames.
                inc gph
                lda gph                         // which rows this frame: those whose number, and 3, equals the frame count, and 3
                and #3
                sta t4
                lda gph                         // how far the band has moved: frame count / 4
                lsr
                lsr
                sta t2
                lda #<$d800                     // t1:t0 = colour memory, row by row
                sta t0
                lda #>$d800
                sta t1
                ldx #0                          // X = row
fx_row:         txa
                and #3
                cmp t4
                bne fx_nrow
                stx t5
                txa                             // where the band is on this row
                asl
                sec
                sbc t2
                and #15
                clc                             // (gtab starts on a page boundary, so adding to its low byte is enough)
                adc #<gtab
                sta fx_gl+1
                txa                             // the row's five bytes of the map
                asl
                asl
                adc t5
                tax
                ldy #0                          // Y = column
fx_byte:        lda gmask,x                     // eight columns' worth of marks
                sta t3
                inx
!loop:          lsr t3                          // marked?
                bcc !skip+
fx_gl:          lda gtab,y                      // then colour it from the band
                sta (t0),y
!skip:          iny
                tya                             // eight columns to a byte
                and #7
                bne !loop-
                cpy #40
                bne fx_byte
                ldx t5
fx_nrow:        clc                             // next row of colour memory
                lda t0
                adc #40
                sta t0
                bcc !skip+
                inc t1
!skip:          inx                             // next row of the map
                cpx #GROWS
                bne fx_row
                rts
ltab:           .byte 0,6,6,6,14,6              // (read from the right: blue, one frame of light blue, three of blue, black)
gph:            .byte 0                         // frame counter
ltng:           .byte 0                         // frames of lightning left
snarf:          .byte 0                         // frames of snare flash left
kickf:          .byte 0                         // frames of bass-drum flash left
paira:          .byte 6, 6, 2, 2, 2, 2, 6, 6, 4, 4, 5, 5, 2, 2, 6, 6, 4, 4, 7, 7  // the stripes' two colours, bar by bar: one...
pairb:          .byte 0,14, 7, 7, 8, 8,14,14, 3, 3,13,13, 7, 7,14,14, 3, 3, 1, 1  // ...and the other
hintb:          .byte 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0  // and which words are under the picture in each bar: 0 the title, 1 how to skip the wait
        .label HLINE   = $e000+23*320

// -------------------------------------------------------------------------------------------------
// swaphint - change the words under the picture
// The line's 320 bytes of bitmap (row 23) and the other set of words kept in hintbuf change places.
// -------------------------------------------------------------------------------------------------
swaphint:
                ldx #0                          // the first 256 bytes...
!loop:          lda HLINE,x
                ldy hintbuf,x
                sta hintbuf,x
                tya
                sta HLINE,x
                inx
                bne !loop-
!loop:          lda HLINE+256,x                 // ...and the other 64
                ldy hintbuf+256,x
                sta hintbuf+256,x
                tya                             // (A and Y cross over: each byte goes where the other came from)
                sta HLINE+256,x
                inx
                cpx #64
                bne !loop-
                rts
hintbuf:        .import binary "pic_hint.bin"   // the words not on show: "PRESS FIRE OR ANY KEY TO SKIP" to begin with
#import "glint.asm"
                .align $100
gtab:           .byte 1,1,1,1,1,1,7,3,14,6,14,3,7,1,1,1  // the band: mostly white, with yellow, cyan, light blue and blue running through it (three turns and a bit, so any start will do)
                .byte 1,1,1,1,1,1,7,3,14,6,14,3,7,1,1,1
                .byte 1,1,1,1,1,1,7,3,14,6,14,3,7,1,1,1
                .byte 1,1,1,1,1,1,7

// =================================================================================================
// The tune's player
//
// Three voices: 0 lead guitar, 1 rhythm guitar, 2 bass with the drums. Each voice has an order
// list of patterns; a pattern is a row of notes with commands to change the instrument or the
// note length. A step is a sixteenth note and lasts STEP frames.
//
// Pattern bytes:   $00-$5f  a note (semitones above C1)        $60      a rest
//                  $80-$bf  length for the notes that follow: (byte & $3f) + 1 steps
//                  $c0-$df  instrument for the notes that follow: byte & $1f
//                  $fe      lightning!                         $ff      end of the pattern
//
// An instrument is an envelope, a starting pulse width and sweep, a vibrato delay, a gate length
// and a "wave table": a list of (waveform, pitch) pairs stepped through one a frame, which is
// how one voice can be a click of noise, then a falling drum, then the bass note. Every note is
// preceded by two frames with the gate off and the envelope set to nought - a "hard restart" -
// because the SID's envelope generator is only dependable when started from a known state.
// =================================================================================================

        .const NV      = 3

// -------------------------------------------------------------------------------------------------
// minit - start the tune from the top
// -------------------------------------------------------------------------------------------------
minit:          ldx #NV-1
!loop:          lda #0                          // every voice: at the start of its order list, silent
                sta vopos,x
                sta vgate,x
                sta vwav,x
                sta vgcnt,x                     // (and all its counters at nought)
                sta vvd,x
                sta vdel,x
                sta gad,x
                sta gsr,x
                sta vwti,x
                jsr vpat                        // its first pattern
                lda pp
                sta vppl,x
                lda pp+1
                sta vpph,x
                lda #1                          // its first note is due on the very first step
                sta vdur,x
                sta vcnt,x
                dex
                bpl !loop-
                lda #1
                sta mtick
                lda #$0f                        // full volume
                sta vol
                rts

// -------------------------------------------------------------------------------------------------
// vpat - the pattern that voice X's order list names next     out: pp = the pattern; carry set if the list has run out
// -------------------------------------------------------------------------------------------------
vpat:           lda ordl,x
                sta t0
                lda ordh,x
                sta t1
                ldy vopos,x
                lda (t0),y
                cmp #$ff                        // the end of the list
                beq !skip+
                tay
                lda patl,y                      // the pattern's address, from the table of all patterns
                sta pp
                lda path,y
                sta pp+1
                clc
!skip:          rts

// -------------------------------------------------------------------------------------------------
// play - one frame of the tune
// -------------------------------------------------------------------------------------------------
play:           lda fin                         // all over
                bne play_out
                lda skip                        // cut short: fade away over half a second
                beq play_on
                lda gph                         // (one step of volume every other frame)
                lsr
                bcc play_on
                dec vol
                bne play_on
                lda #1                          // faded right out: finished
                sta fin
                lda #0
                sta $d418
play_out:       rts
play_on:        lda ended                       // has the last pattern ended?
                beq !skip+
                dec endc                        // the last chord rings out, then the screen goes
                bne play_fr
                lda #1                          // finished
                sta fin
                bne play_fr
!skip:          dec mtick                       // time for the next step?
                bne play_fr
                lda #STEP
                sta mtick
                inc stepl                       // count the steps (fx works the bar out from this)
                bne !skip+
                inc steph
!skip:          ldx #NV-1                       // a step of each voice
!loop:          jsr vstep
                dex
                bpl !loop-
play_fr:        ldx #NV-1                       // --- every frame: each voice's sound, then its registers written from the copies kept here
!loop:          jsr vframe
                ldy sidoff,x                    // (the voice's registers start at $d400, $d407 or $d40e)
                lda vfl,x                       // frequency
                sta $d400,y
                lda vfh,x
                sta $d401,y
                lda vpwl,x                      // pulse width
                sta $d402,y
                lda vpwh,x
                sta $d403,y
                lda gad,x                       // envelope
                sta $d405,y
                lda gsr,x
                sta $d406,y
                lda vwav,x                      // waveform, with the gate bit as this voice wants it
                and #$fe
                ora vgate,x
                sta $d404,y
                dex                             // next voice
                bpl !loop-
                lda vol                         // master volume
                sta $d418
                rts
sidoff:         .byte 0,7,14                    // where each voice's registers start
ordl:           .byte <ord0,<ord1,<ord2         // each voice's order list
ordh:           .byte >ord0,>ord1,>ord2

// -------------------------------------------------------------------------------------------------
// vstep - one step of voice X: time for its next note?
// -------------------------------------------------------------------------------------------------
vstep:          dec vcnt,x                      // not yet
                beq !skip+
                rts
!skip:          lda vppl,x                      // pp = its place in the pattern
                sta pp
                lda vpph,x
                sta pp+1
vstep_rd:       ldy #0                          // read a byte and step past it
                lda (pp),y
                inc pp
                bne !skip+
                inc pp+1
!skip:          cmp #$ff
                bne vstep_ev
                inc vopos,x                     // end of the pattern
                jsr vpat                        // the next pattern in the list
                bcc vstep_rd
                lda #1                          // end of the tune: let everything go
                sta ended
                lda #TAIL                       // TAIL more frames for the last chord to ring
                sta endc
                lda #0                          // all gates off
                sta vgate
                sta vgate+1
                sta vgate+2
                sta vgcnt
                sta vgcnt+1
                sta vgcnt+2
                lda #$ff                        // (this voice will not come round again)
                sta vcnt,x
                rts
vstep_ev:       cmp #$fe
                bne !skip+
                lda #5                          // lightning
                sta ltng
                bne vstep_rd
!skip:          cmp #$c0
                bcc !skip+
                and #$1f                        // instrument
                sta vins,x
                bpl vstep_rd                    // (always taken)
!skip:          cmp #$80
                bcc !skip+
                and #$3f                        // length in steps
                clc
                adc #1
                sta vdur,x
                bne vstep_rd                    // (always taken)
!skip:          tay                             // --- a note or a rest: it lasts vdur steps
                lda vdur,x
                sta vcnt,x
                lda #0                          // gate off now
                sta vgate,x
                sta vgcnt,x
                cpy #$60
                beq vstep_sv                    // a rest: the note before it dies away
                tya
                sta vnote,x
                lda #0                          // a note: clear the envelope, sound it two frames from now
                sta gad,x
                sta gsr,x
                lda #3                          // (the countdown reaches nought on the second frame from now)
                sta vdel,x
vstep_sv:       lda pp                          // remember the place
                sta vppl,x
                lda pp+1
                sta vpph,x
                rts

// -------------------------------------------------------------------------------------------------
// vframe - one frame of voice X: start a waiting note, time the gate, step the wave table,
// add vibrato, sweep the pulse width
// -------------------------------------------------------------------------------------------------
vframe:         lda vdel,x                      // a note waiting for its hard restart to finish?
                beq vframe_run
                dec vdel,x
                beq vframe_start
                rts
vframe_start:   ldy vins,x                      // --- the note starts: everything from its instrument
                lda iwt,y                       // wave table from its first entry
                sta vwti,x
                lda #1                          // gate on
                sta vgate,x
                lda ivib,y                      // frames before the vibrato begins
                sta vvd,x
                lda #0
                sta vvp,x
                sta vpwd,x
                lda ipw,y                       // pulse width: one byte in the table, spread over the SID's twelve bits
                asl
                asl
                asl                             // (low four bits to the top of the low byte...
                asl
                sta vpwl,x
                lda ipw,y
                lsr                             // ...high four to the bottom of the high byte)
                lsr
                lsr
                lsr
                sta vpwh,x
                lda iad,y                       // envelope
                sta gad,x
                lda isr,y
                sta gsr,x
                lda igl,y                       // gate length in frames (0 = held until the next note)
                sta vgcnt,x
                cpy #KICKI                      // the drums light the border
                bne !skip+
                lda #3                          // red, for three frames
                sta kickf
!skip:          cpy #SNARI
                beq !skip+
                cpy #SNAREI
                bne vframe_wt
!skip:          lda #3                          // white, for three frames
                sta snarf
                bne vframe_wt
vframe_run:     lda vgcnt,x                     // --- the note is sounding: time to let go of the gate?
                beq vframe_wt
                dec vgcnt,x
                bne vframe_wt
                lda #0
                sta vgate,x
vframe_wt:      ldy vwti,x                      // --- the wave table: this frame's waveform and pitch
                lda wtw,y
                cmp #$ff                        // $ff is a jump: carry on from the entry it names
                bne !skip+
                lda wtn,y
                sta vwti,x
                jmp vframe_wt
!skip:          sta vwav,x
                inc vwti,x
                lda wtn,y                       // pitch: top bit set means a fixed frequency (for drums)...
                bmi vframe_abs
                clc                             // ...otherwise semitones above the note being played
                adc vnote,x
                tay
                lda frql,y
                sta vfl,x
                lda frqh,y
                sta vfh,x
                lda vvd,x                       // vibrato, once the note has stood for a while
                beq vframe_pw                   // (0: this instrument has none)
                cmp #1                          // (1: the delay is over)
                beq !skip+
                dec vvd,x
                bne vframe_pw
!skip:          inc vvp,x                       // the phase: eight frames to a cycle
                sec                             // a quarter of the way to the next semitone
                lda frql+1,y
                sbc frql,y
                sta t0
                lda frqh+1,y
                sbc frqh,y                      // t1:t0 = (next semitone's frequency - this one's) / 4
                lsr
                ror t0
                lsr
                ror t0
                sta t1
                lda vvp,x                       // two frames up, two level, two down, two level
                and #6
                beq vframe_up
                cmp #4
                bne vframe_pw
                sec                             // down
                lda vfl,x
                sbc t0
                sta vfl,x
                lda vfh,x
                sbc t1
                sta vfh,x
                jmp vframe_pw
vframe_up:      clc                             // up
                lda vfl,x
                adc t0
                sta vfl,x
                lda vfh,x
                adc t1
                sta vfh,x
                jmp vframe_pw
vframe_abs:     and #$7f                        // --- a fixed pitch: the value is the high byte of the frequency
                sta vfh,x
                lda #0
                sta vfl,x
vframe_pw:      ldy vins,x                      // --- pulse width sweep (if the instrument has one)
                lda ipws,y
                beq vframe_x
                sta t0
                lda vpwd,x                      // which way?
                bne vframe_dn
                clc                             // wider...
                lda vpwl,x
                adc t0
                sta vpwl,x
                bcc !skip+
                inc vpwh,x
!skip:          lda vpwh,x                      // ...as far as $e00, then turn round
                cmp #$0e
                bcc vframe_x
                inc vpwd,x
                rts
vframe_dn:      sec                             // narrower...
                lda vpwl,x
                sbc t0
                sta vpwl,x
                bcs !skip+
                dec vpwh,x
!skip:          lda vpwh,x                      // ...as far as $200, then turn round
                cmp #$02
                bcs vframe_x
                dec vpwd,x
vframe_x:       rts
mtick:          .byte 1                         // frames left of the present step
stepl:          .byte $ff                       // steps played so far, less one
steph:          .byte $ff
ended:          .byte 0                         // 1 once the last pattern has ended
endc:           .byte 0                         // frames left of the tail
vol:            .byte 15                        // master volume (falls when the wait is cut short)

// One byte per voice:
vopos:          .fill NV, 0                     // place in the order list
vppl:           .fill NV, 0                     // place in the pattern (low, high)
vpph:           .fill NV, 0
vdur:           .fill NV, 0                     // length of its notes, in steps
vcnt:           .fill NV, 0                     // steps until its next note
vnote:          .fill NV, 0                     // the note it is playing
vins:           .fill NV, 0                     // its instrument
vwti:           .fill NV, 0                     // place in the wave table
vgcnt:          .fill NV, 0                     // frames until the gate is let go
vgate:          .fill NV, 0                     // the gate bit (0 or 1)
vdel:           .fill NV, 0                     // frames until a waiting note starts
vvd:            .fill NV, 0                     // frames until the vibrato begins
vvp:            .fill NV, 0                     // vibrato phase
vpwl:           .fill NV, 0                     // pulse width (low, high)
vpwh:           .fill NV, 0
vpwd:           .fill NV, 0                     // sweep direction (0 wider, 1 narrower)
vfl:            .fill NV, 0                     // frequency (low, high)
vfh:            .fill NV, 0
vwav:           .fill NV, 0                     // waveform
gad:            .fill NV, 0                     // attack/decay
gsr:            .fill NV, 0                     // sustain/release
#import "tune.asm"
ldend:
                .errorif * > $cc00, "loader code and tune too long"
pad1:           .fill $cc00 - pad1, 0           // (fill up to $cc00)
                .import binary "pic_screen.bin" // the picture's screen memory: two of each cell's colours
