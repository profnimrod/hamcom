// =================================================================================================
// "Detention Riot": the loading screen's tune, as tables for the player in ldblock.asm
//
// An original heavy rock piece in E minor at 150 beats a minute: a sixteenth note is five
// frames. The tables come from ../generators/mktune.py, where the tune is set down in note names.
// (STEP, TAIL and the drum instruments' numbers are at the top of ldblock.asm.)
// =================================================================================================

        .const TICKS   = 1560                   // frames in the whole tune (PAL)
        .const NPAT    = 30                     // number of patterns

// SID frequencies for 73 notes, C1 upwards (PAL; an NTSC machine corrects them as it starts)
frql:                                           // low bytes...
                .byte $2d,$4e,$71,$96,$be,$e7,$14,$42,$74,$a9,$e0,$1b,$5a,$9c,$e2,$2d
                .byte $7b,$cf,$27,$85,$e8,$51,$c1,$37,$b4,$38,$c4,$59,$f7,$9d,$4e,$0a
                .byte $d0,$a2,$81,$6d,$67,$70,$89,$b2,$ed,$3b,$9c,$13,$a0,$45,$02,$da
                .byte $ce,$e0,$11,$64,$da,$76,$39,$26,$40,$89,$04,$b4,$9c,$c0,$23,$c8
                .byte $b4,$eb,$72,$4c,$80,$12,$08,$68,$39
frqh:                                           // ...and high bytes
                .byte $02,$02,$02,$02,$02,$02,$03,$03,$03,$03,$03,$04,$04,$04,$04,$05
                .byte $05,$05,$06,$06,$06,$07,$07,$08,$08,$09,$09,$0a,$0a,$0b,$0c,$0d
                .byte $0d,$0e,$0f,$10,$11,$12,$13,$14,$15,$17,$18,$1a,$1b,$1d,$1f,$20
                .byte $22,$24,$27,$29,$2b,$2e,$31,$34,$37,$3a,$3e,$41,$45,$49,$4e,$52
                .byte $57,$5c,$62,$68,$6e,$75,$7c,$83,$8b

// The nine instruments: 0 bass, 1 bass drum (falling into a bass note), 2 snare (likewise),
// 3 muted "chug", 4 power chord, 5 power chord an octave up, 6 lead, 7 snare alone, 8 high chug
iad:                                            // attack/decay
                .byte $06,$06,$06,$03,$08,$08,$19,$07,$03
isr:                                            // sustain/release
                .byte $e8,$e8,$e8,$04,$c6,$96,$b9,$05,$04
ipw:                                            // pulse width (the top eight of its twelve bits)
                .byte $80,$80,$80,$40,$30,$58,$60,$80,$68
ipws:                                           // pulse width sweep per frame (0 = none)
                .byte $00,$00,$00,$00,$20,$2c,$1c,$00,$00
ivib:                                           // frames before vibrato starts (0 = no vibrato)
                .byte $00,$00,$00,$00,$00,$00,$0a,$00,$00
igl:                                            // gate length in frames (0 = held until the next note)
                .byte $00,$00,$00,$02,$00,$00,$00,$03,$02
iwt:                                            // where the instrument's wave table starts
                .byte $00,$02,$08,$16,$19,$19,$1d,$10,$16

// Wave tables: one entry a frame. wtw is the waveform ($21 sawtooth, $41 pulse, $81 noise; $ff =
// jump to entry wtn). wtn is the pitch: semitones above the note, or with the top bit set a fixed
// frequency (the high byte), which is what makes the drums.
wtw:                                            // waveforms
                .byte $21,$ff,$81,$41,$41,$41,$21,$ff,$81,$41,$81,$81,$81,$81,$21,$ff
                .byte $81,$41,$81,$81,$81,$ff,$81,$41,$ff,$41,$41,$41,$ff,$41,$ff
wtn:                                            // pitches
                .byte $00,$00,$98,$8e,$8a,$87,$00,$06,$d8,$9c,$d0,$c8,$c0,$b8,$00,$0e
                .byte $d8,$9c,$d0,$c8,$c0,$14,$ff,$00,$17,$00,$07,$0c,$19,$00,$1d

// Order lists: the patterns each voice plays, in order, ending in $ff
ord0:                                           // voice 0: lead guitar
                .byte $1d,$1d,$0b,$0c,$0b,$0d,$12,$13,$14,$15,$16,$17,$18,$19,$12,$13
                .byte $14,$15,$07,$ff
ord1:                                           // voice 1: rhythm guitar
                .byte $1a,$1b,$1a,$1b,$1a,$1c,$1a,$1b,$1a,$1c,$00,$01,$02,$03,$1a,$1b
                .byte $1a,$1c,$08,$ff
ord2:                                           // voice 2: bass and drums
                .byte $1d,$0a,$04,$05,$04,$06,$04,$05,$04,$06,$0e,$0f,$10,$11,$04,$05
                .byte $04,$06,$09,$ff
patl:           .byte <pat_C1,<pat_C2,<pat_C3,<pat_C4,<pat_D1,<pat_D2,<pat_D2b,<pat_E1,<pat_E2,<pat_E3,<pat_FILL,<pat_H1,<pat_H2,<pat_H2b,<pat_K1,<pat_K2,<pat_K3,<pat_K4,<pat_L1,<pat_L2,<pat_L3,<pat_L4,<pat_M1,<pat_M2,<pat_M3,<pat_M4,<pat_R1,<pat_R2,<pat_R2b,<pat_REST  // every pattern's address (low bytes...
path:           .byte >pat_C1,>pat_C2,>pat_C3,>pat_C4,>pat_D1,>pat_D2,>pat_D2b,>pat_E1,>pat_E2,>pat_E3,>pat_FILL,>pat_H1,>pat_H2,>pat_H2b,>pat_K1,>pat_K2,>pat_K3,>pat_K4,>pat_L1,>pat_L2,>pat_L3,>pat_L4,>pat_M1,>pat_M2,>pat_M3,>pat_M4,>pat_R1,>pat_R2,>pat_R2b,>pat_REST  // ...and high bytes)

// The patterns (the bytes are explained at the top of the player)
pat_C1:
                .byte $c4,$81,$18,$18,$18,$18,$18,$18,$18,$18,$ff
pat_C2:
                .byte $c4,$81,$1a,$1a,$1a,$1a,$1a,$1a,$1a,$1a,$ff
pat_C3:
                .byte $c4,$81,$10,$c3,$80,$10,$10,$c4,$81,$10,$c3,$80,$10,$10,$c4,$81
                .byte $10,$c3,$80,$10,$10,$c4,$81,$10,$c3,$80,$10,$10,$ff
pat_C4:
                .byte $c4,$81,$10,$c3,$80,$10,$10,$c4,$81,$10,$c3,$80,$10,$10,$c4,$83
                .byte $17,$1a,$ff
pat_D1:
                .byte $c1,$81,$04,$c0,$80,$04,$04,$c2,$81,$04,$c0,$80,$04,$04,$c1,$81
                .byte $07,$c0,$80,$07,$07,$c2,$81,$06,$c0,$80,$06,$06,$ff
pat_D2:
                .byte $c1,$81,$04,$c0,$80,$04,$04,$c2,$81,$04,$c0,$80,$04,$04,$c1,$81
                .byte $0a,$c2,$0a,$c2,$09,$c1,$07,$ff
pat_D2b:
                .byte $c1,$81,$04,$c0,$80,$04,$04,$c2,$81,$04,$c0,$80,$04,$04,$c1,$81
                .byte $0c,$c2,$0e,$c1,$10,$c7,$80,$10,$10,$ff
pat_E1:
                .byte $c6,$97,$34,$ff
pat_E2:
                .byte $c4,$97,$fe,$10,$ff
pat_E3:
                .byte $c1,$97,$04,$ff
pat_FILL:
                .byte $87,$60,$c7,$81,$10,$10,$80,$10,$10,$10,$10,$ff
pat_H1:
                .byte $c5,$81,$1c,$c8,$80,$1c,$1c,$c5,$81,$1c,$c8,$80,$1c,$1c,$c5,$81
                .byte $1f,$c8,$80,$1c,$1c,$c5,$81,$1e,$c8,$80,$1c,$1c,$ff
pat_H2:
                .byte $c5,$81,$1c,$c8,$80,$1c,$1c,$c5,$81,$1c,$c8,$80,$1c,$1c,$c5,$83
                .byte $22,$81,$21,$1f,$ff
pat_H2b:
                .byte $c5,$81,$1c,$c8,$80,$1c,$1c,$c5,$81,$1c,$c8,$80,$1c,$1c,$c5,$81
                .byte $24,$26,$83,$28,$ff
pat_K1:
                .byte $c1,$81,$0c,$c0,$0c,$c2,$0c,$c0,$0c,$c1,$81,$0c,$c0,$0c,$c2,$0c
                .byte $c0,$0c,$ff
pat_K2:
                .byte $c1,$81,$0e,$c0,$0e,$c2,$0e,$c0,$0e,$c1,$81,$0e,$c0,$0e,$c2,$0e
                .byte $c0,$0e,$ff
pat_K3:
                .byte $c1,$81,$04,$c0,$80,$04,$04,$c2,$81,$04,$c0,$80,$04,$04,$c1,$81
                .byte $04,$c0,$80,$04,$04,$c2,$81,$04,$c0,$80,$04,$04,$ff
pat_K4:
                .byte $c1,$81,$04,$c0,$80,$04,$04,$c2,$81,$04,$c0,$80,$04,$04,$c1,$81
                .byte $0b,$c7,$80,$0b,$0b,$c1,$81,$0e,$c7,$80,$0e,$0e,$ff
pat_L1:
                .byte $c6,$85,$2f,$34,$83,$37,$ff
pat_L2:
                .byte $c6,$83,$36,$34,$34,$81,$32,$2f,$ff
pat_L3:
                .byte $c6,$83,$2f,$34,$37,$39,$ff
pat_L4:
                .byte $c6,$87,$3b,$81,$3c,$3e,$83,$40,$ff
pat_M1:
                .byte $c6,$83,$34,$37,$87,$3c,$ff
pat_M2:
                .byte $c6,$83,$36,$39,$87,$3e,$ff
pat_M3:
                .byte $c6,$87,$40,$81,$3e,$3b,$37,$34,$ff
pat_M4:
                .byte $c6,$83,$3b,$37,$80,$34,$36,$37,$39,$3b,$3c,$3e,$40,$ff
pat_R1:
                .byte $c4,$81,$10,$c3,$80,$10,$10,$c4,$81,$10,$c3,$80,$10,$10,$c4,$81
                .byte $13,$c3,$80,$10,$10,$c4,$81,$12,$c3,$80,$10,$10,$ff
pat_R2:
                .byte $c4,$81,$10,$c3,$80,$10,$10,$c4,$81,$10,$c3,$80,$10,$10,$c4,$83
                .byte $fe,$16,$81,$15,$13,$ff
pat_R2b:
                .byte $c4,$81,$10,$c3,$80,$10,$10,$c4,$81,$10,$c3,$80,$10,$10,$c4,$81
                .byte $18,$1a,$83,$1c,$ff
pat_REST:
                .byte $8f,$60,$ff
