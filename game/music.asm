// HamCom for the Commodore 64 - game/music.asm - music and sound effects. Part of hamcom.asm.

// =================================================================================================
// Music and sound effects
//
// The tunes are in the spirit of a certain theatrical rock band: a singing lead guitar, block
// harmonies, a galloping bass. Each is written as two lists per section - a melody (pairs of note
// and length) and a chord for every bar - and the driver works the rest out for itself:
//
//   voice 1  lead guitar    pulse wave with a sweeping pulse width and, on held notes, vibrato
//   voice 2  harmony        the bar's chord as a fast arpeggio (root, third, fifth, octave), through
//                           the low-pass filter, whose cut-off drifts slowly up and down;
//                           sound effects borrow this voice while they last
//   voice 3  bass and drums a kick or snare for the first few frames of a beat, then the bass note
//
// Four accompaniment styles: 0 rock (drums, galloping octave bass), 1 ballad (broken chords),
// 2 mock opera (choir stabs on the beat), 3 waltz (bass on the first beat only).
//
// "music" is called once a frame from the interrupt at the bottom of the screen. A "step" is half
// a beat and lasts m_tempo frames; m_bar counts the steps of the bar (eight, or six in a waltz).
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// song - start a tune
// in: A = 0 title, 1 playground, 2 victory, 3 bus, 4 bus stop, 5 classroom, 6 dinner hall, 7 end of day
// -------------------------------------------------------------------------------------------------
song:           tax                             // 0 title, 1 playground, 2 victory
                lda sfirst,x                    // its first section
                sta m_sec
                lda #0                          // all three voices quiet, no effect sounding
                sta $d404
                sta $d40b
                sta $d412
                sta sfxt
                jsr section
                lda #1                          // music on
                sta m_on
                rts
sfirst:         .byte 0,3,2,4,5,7,8,9           // first section of each tune
snext:          .byte 1,2,2,3,4,6,6,7,8,9       // section to play after each one

// -------------------------------------------------------------------------------------------------
// section - set up section m_sec: its style, tempo, melody and chords
// -------------------------------------------------------------------------------------------------
section:        ldx m_sec
                lda ssty,x
                sta m_style
                lda stmp,x
                sta m_tempo
                lda #1                          // begin on the very next frame
                sta m_tick
                lda #0                          // no note held, first step of the bar, no drum
                sta m_len
                sta m_bar
                sta m_drum
                lda sll,x                       // start of its melody...
                sta m_lp
                lda slh,x
                sta m_lp+1
                lda scl,x                       // ...and of its chords
                sta m_cp
                lda sch_,x
                sta m_cp+1
                rts
ssty:           .byte 1,2,0,0,0,2,0,2,3,3       // each section's style...
stmp:           .byte 20,11,10,9,8,13,12,12,8,10  // ...tempo (frames to a step)...
sll:            .byte <led0,<led1,<led2,<led3,<led4,<led5,<led6,<led7,<led8,<led9  // ...melody...
slh:            .byte >led0,>led1,>led2,>led3,>led4,>led5,>led6,>led7,>led8,>led9
scl:            .byte <chd0,<chd1,<chd2,<chd3,<chd4,<chd5,<chd6,<chd7,<chd8,<chd9  // ...and chords
sch_:           .byte >chd0,>chd1,>chd2,>chd3,>chd4,>chd5,>chd6,>chd7,>chd8,>chd9

// -------------------------------------------------------------------------------------------------
// sfx - start sound effect X
// An effect is a waveform, a starting pitch, a slide (added to the pitch every frame) and a length.
// -------------------------------------------------------------------------------------------------
sfx:            lda fxw,x                       // copy its four values; frame_ does the rest
                sta sfxw
                lda fxf,x
                sta sfxf
                lda fxd,x                       // (its slide per frame)
                sta sfxd
                lda fxt,x
                sta sfxt
                rts
                // (the effects have names, sfx_shove to sfx_chalk, in constants.asm: 0 to 12, in the order of these tables)
fxw:            .byte $81,$81,$11,$21,$81,$41,$41,$11,$15,$21,$81,$81,$81  // waveform: noise, triangle, sawtooth, pulse, or $15, a ring-modulated triangle (the bell)
fxf:            .byte $18,$30,$30,$18,$60,$40,$06,$40,$70,$70,$14,$28,$a0  // starting pitch (the high byte of the frequency)
fxd:            .byte -3,-4,4,5,-4,-1,2,0,0,-2,0,3,0  // slide per frame
fxt:            .byte 6,10,8,14,20,40,24,3,40,34,45,16,2  // length in frames

// -------------------------------------------------------------------------------------------------
// music - one frame of the tune
// -------------------------------------------------------------------------------------------------
music:          lda speak                       // the voice is using the volume register: not a note
                beq !skip+
                rts
!skip:          lda m_on                        // music off: volume down
                bne !skip+
                sta $d418
                rts
!skip:          lda #$1f                        // low-pass on, full volume
                sta $d418
                lda #$f2                        // filter the guitar voice... gently
                sta $d417
                inc m_flt                       // the cut-off swings up and down over 64 frames
                lda m_flt                       // 0 to 31 and back down again...
                and #63
                cmp #32
                bcc !skip+
                eor #63
!skip:          clc                             // ...added to a cut-off of 70
                adc #70
                sta $d416
                dec m_tick                      // time for the next step?
                beq music_step
                lda m_len                       // no. If the lead note ends with this step, let go of it a frame early
                bne !skip+
                lda m_tick
                cmp #2
                bcs !skip+
                lda #$40                        // gate off (the pulse waveform stays selected)
                sta $d404
!skip:          jmp frame_
music_step:     lda m_tempo
                sta m_tick
                // --- lead: when the last note has run its length, fetch the next (note, steps) pair
                lda m_len
                bne music_held
                ldy #0
                lda (m_lp),y
                cmp #255                        // end of the section: on to the one that follows it
                bne !skip+
                ldx m_sec
                lda snext,x
                sta m_sec
                jsr section
                lda m_tempo                     // (section set the clock to one frame; this is a full step)
                sta m_tick
                ldy #0                          // the new section's first note
                lda (m_lp),y
!skip:          pha
                iny
                lda (m_lp),y                    // its length in steps
                sta m_len
                clc                             // move on two bytes
                lda m_lp
                adc #2
                sta m_lp
                bcc !skip+
                inc m_lp+1
!skip:          pla                             // the note again
                beq music_rest                  // note 0 is a rest
                sta m_note
                tax
                lda frql,x                      // its frequency
                sta m_fl
                lda frqh,x
                sta m_fh
                lda #0                          // a new note: vibrato starts again from nothing
                sta m_age
                ldx m_style                     // the envelope that suits the style
                lda ladt,x
                sta $d405
                lda lsrt,x
                sta $d406
                lda #$40                        // gate off and on again: strike the note
                sta $d404
                lda #$41
                sta $d404
                jmp music_held
music_rest:     lda #$40                        // a rest: just let go
                sta $d404
music_held:     dec m_len
                // --- harmony: a new chord at the top of each bar (low four bits = root, top bit = minor)
                lda m_bar
                bne !skip+
                ldy #0
                lda (m_cp),y
                cmp #255                        // the end of the list: stay on the last chord
                beq !skip+
                inc m_cp                        // step past it
                bne music_nc
                inc m_cp+1
music_nc:       tay
                and #15                         // the root...
                sta m_root
                tya                             // ...and the top bit, moved down to make 0 or 1
                asl
                lda #0
                rol
                sta m_minor
!skip:          lda #0                          // the arpeggio starts from the root
                sta m_arp
                ldx m_style                     // when is the harmony voice struck afresh?
                beq music_rockv
                dex
                beq music_balv
                lda m_bar                       // mock opera: choir stabs on the beat
                lsr
                bcs music_bass
                lda #$08
                ldy #$26
                bne music_trg
music_balv:     lda #$09                        // ballad: broken chords
                ldy #$04
                bne music_trg
music_rockv:    lda m_bar                       // rock: once a bar, with a long ring
                bne music_bass
                lda #$48
                ldy #$58
music_trg:      ldx sfxt                        // (not while an effect has the voice)
                bne music_bass
                sta $d40c                       // its envelope (A = attack/decay, Y = sustain/release, chosen above)
                sty $d40d
                lda #$40                        // and strike it
                sta $d40b
                lda #$41
                sta $d40b
music_bass:     lda m_root                      // --- bass: the chord's root, brought into a comfortable octave
                clc
                adc #24
                cmp #32
                bcc !skip+
                sbc #12                         // (an octave down if it would be too high)
!skip:          clc
                adc #12
                sta m_bn
                lda #0                          // this beat is nought frames old
                sta m_dt
                ldx m_style
                beq music_drums
                cpx #3                          // a waltz: bass on the first beat only
                bne !skip+
                lda m_bar
                bne music_adv
!skip:
                lda m_bar                       // other styles: bass on the first and third beats
                and #3
                bne music_adv
                lda m_bar
                beq !skip+
                lda m_bn                        // fifth on beat three
                clc
                adc #7
                sta m_bn
!skip:          lda #3                          // (3 = bass note only, no drum)
                bne music_dset
music_drums:    lda m_bar                       // rock: kick on beats one and three, snare on two and four, bass alone on the steps between
                and #3
                beq music_kick
                cmp #2
                beq music_snare
                lda #3                          // (bass note only)
                bne music_dset
music_kick:     lda #1
                bne music_dset
music_snare:    lda #2
music_dset:     sta m_drum
                lda #$09                        // voice 3's envelope, and its gate off ready to be struck
                sta $d413
                lda #$a8
                sta $d414
                lda #$40
                sta $d412
music_adv:      inc m_bar                       // next step of the bar (eight to a bar; six in a waltz)
                ldx m_style
                lda m_bar
                cmp barl,x
                bcc !skip+
                lda #0
!skip:          sta m_bar

// -------------------------------------------------------------------------------------------------
// frame_ - the part of the music that runs every frame: pulse sweep, vibrato, arpeggio, drums
// -------------------------------------------------------------------------------------------------
frame_:         inc m_age                       // frames this lead note has sounded
                lda m_pd                        // pulse width sweep = the guitar's edge
                bne frame__dn
                lda m_pw                        // up...
                clc
                adc #3                          // three a frame, turning round at $c0
                sta m_pw
                cmp #$c0
                bcc !skip+
                inc m_pd
                bne !skip+
frame__dn:      lda m_pw                        // ...and down again
                sec
                sbc #3
                sta m_pw
                cmp #$30
                bcs !skip+
                dec m_pd
!skip:          lda m_pw                        // the eight-bit width spread over the SID's twelve
                asl                             // low four bits to the top of $d402...
                asl
                asl
                asl
                sta $d402
                lda m_pw                        // ...high four to the bottom of $d403
                lsr
                lsr
                lsr
                lsr
                sta $d403
                lda m_age                       // a note held for nine frames starts to waver
                cmp #9
                bcc frame__plain
                lsr                             // vibrato: +/- 1/64 of the pitch
                and #3                          // four phases, two frames each: level, up, level, down
                tax
                lda m_fh                        // (these eight instructions are left over from an earlier version: the result is thrown away)
                lsr
                lsr
                sta t0m
                lda m_fh
                asl
                asl
                and #0
                cpx #1                          // phase 1: up
                beq frame__vu
                cpx #3                          // phase 3: down
                bne frame__plain
                sec                             // pitch - vibd
                lda m_fl
                sbc vibd
                sta $d400
                lda m_fh
                sbc #0
                sta $d401
                jmp frame__arp
frame__vu:      clc                             // pitch + vibd
                lda m_fl
                adc vibd
                sta $d400
                lda m_fh
                adc #0
                sta $d401
                jmp frame__arp
frame__plain:   lda m_fl                        // no vibrato this frame: the plain pitch...
                sta $d400
                lda m_fh
                sta $d401
                asl                             // ...and work out the size of the waver: 1/64 of the pitch, plus a little
                asl
                clc
                adc #20
                sta vibd
frame__arp:     lda sfxt                        // sound effects borrow the harmony voice
                beq frame__noise
                dec sfxt                        // an effect is sounding: when it ends, let go
                bne !skip+
                lda #$40
                sta $d40b
                jmp frame__drum
!skip:          lda #$00                        // instant attack, full sustain
                sta $d40c
                lda #$f0
                sta $d40d
                lda sfxw
                sta $d40b
                lda #8                          // (pulse width, for the effects that use a pulse)
                sta $d40a
                lda sfxf                        // this frame's pitch, then slide it for the next
                sta $d408
                clc
                adc sfxd
                sta sfxf
                jmp frame__drum
frame__noise:   lda #$04                        // harmony: a thin pulse
                sta $d40a
                lda #$00
                sta $d409
                ldx m_style
                cpx #1
                bne frame__fast
                lda m_bar                       // one chord note per step
                and #3
                tax
                bpl frame__pick
frame__fast:    inc m_arp                       // the other styles: a new chord note every frame
                lda m_arp
                and #3
                tax
frame__pick:    lda m_root                      // root, five octaves up, plus 0, 4, 7 or 12 semitones...
                clc
                adc #60
                adc arpo,x
                cpx #1                          // ...the third one lower in a minor chord
                bne !skip+
                sec
                sbc m_minor
!skip:          tax
                lda frql,x                      // the note's frequency
                sta $d407
                lda frqh,x
                sta $d408
                cpx #0
frame__drum:    lda m_drum                      // --- voice 3. Nothing to do?
                beq frame__done
                inc m_dt                        // frames since the beat
                ldx m_dt
                cmp #3
                beq frame__bs
                cmp #2
                beq frame__sn
                cpx #5                          // kick: click, then a falling triangle
                bcs frame__bs
                lda kfr-1,x                     // its pitch and waveform, frame by frame
                sta $d40f
                lda kwv-1,x
                sta $d412
                rts
frame__sn:      cpx #6                          // snare: five frames of falling noise
                bcs frame__bs
                lda sfr-1,x
                sta $d40f
                lda #$81
                sta $d412
                rts
frame__bs:      lda #$02                        // the bass: a narrow pulse
                sta $d411
                ldy m_bn
                lda m_style
                bne !skip+
                lda m_tempo                     // gallop: octave hop on the half-step
                lsr
                cmp m_dt
                bcs !skip+
                tya                             // (twelve semitones up)
                adc #12
                tay
!skip:          lda frql,y
                sta $d40e
                lda frqh,y
                sta $d40f
                lda #$41                        // pulse, gate on
                sta $d412
frame__done:    rts
t0m:            .byte 0                         // (written by frame_, but nothing reads it)
vibd:           .byte 0                         // size of the vibrato for the note being played
arpo:           .byte 0,4,7,12                  // the arpeggio: root, third, fifth, octave
kfr:            .byte $30,$0c,$07,$04           // kick drum: pitch for its four frames...
kwv:            .byte $81,$11,$11,$11           // ...and waveform: a click of noise, then triangle
sfr:            .byte $38,$30,$2a,$24,$20       // snare drum: pitch of the noise for its five frames
ladt:           .byte $08,$2a,$08,$19           // lead envelope by style: attack/decay...
lsrt:           .byte $c8,$a9,$86,$a8           // ...and sustain/release
barl:           .byte 8,8,8,6                   // steps in a bar, by style
