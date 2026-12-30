// HamCom for the Commodore 64 - game/paper.asm - the paper screens: school report, end of term, honours board. Part of hamcom.asm.

// =================================================================================================
// The paper screens: school report, end of term, honours board
//
// Between scenes the picture is a sheet of white paper (irqt sets a white background for stage 6)
// with blue ink, written in the game's ordinary characters. This code lives under the KERNAL ROM.
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// paper - a clean sheet: blank the screen, blue ink everywhere, nobody about
// -------------------------------------------------------------------------------------------------
paper:          jsr quiet
                lda #6                          // stage 6: paper
                sta stage
                ldx #0
!loop:          lda #0
                sta scr,x
                sta scr+$100,x
                sta scr+$200,x
                sta scr+$2e8,x
                lda #6                          // blue ink
                sta $d800,x
                sta $d900,x
                sta $da00,x
                sta $dae8,x
                inx
                bne !loop-
                lda #$02                        // the ordinary character set
                sta $d018
                ldx #nobj-1                     // no actors
!loop:          lda #S_FLEE
                sta ost,x
                lda #0
                sta otm,x
                dex
                bpl !loop-
                sta bubt                        // and nothing left over from the scene
                sta rip
                sta ripon
                sta timer
                sta hudd
                sta camg
                sta camg+1
                rts

// -------------------------------------------------------------------------------------------------
// rowadr - where is text row X?     out: mp = its address on the screen, t0 = in colour memory
// -------------------------------------------------------------------------------------------------
rowadr:         lda rwl,x
                sta mp
                sta t0
                lda rwh,x
                sta mp+1
                clc                             // colour memory is $9800 above the screen
                adc #$98
                sta t1
                rts
rwl:                                            // the 25 rows of the screen (low bytes, then high)
        .for (var n=0; n<25; n++) {
                .byte <(scr+n*40)
        }
rwh:
        .for (var n=0; n<25; n++) {
                .byte >(scr+n*40)
        }

// -------------------------------------------------------------------------------------------------
// ptext - write a page of text
// in: A/Y = a list of lines, each: row, column, colour, the characters, $ff; a second $ff ends the list
// -------------------------------------------------------------------------------------------------
ptext:          sta ptr
                sty ptr+1
ptext_rec:      ldy #0                          // row ($ff: the end)
                lda (ptr),y
                bmi ptext_x
                tax
                jsr rowadr
                ldy #1                          // column
                lda (ptr),y
                clc                             // both pointers move across by that many
                adc mp
                sta mp
                sta t0
                bcc !skip+
                inc mp+1
                inc t1
!skip:          iny                             // colour
                lda (ptr),y
                sta t2
                clc                             // the text starts three bytes on
                lda ptr
                adc #3
                sta ptr
                bcc !skip+
                inc ptr+1
!skip:          ldy #0
ptext_ch:       lda (ptr),y                     // characters up to the $ff
                bmi ptext_end
                sta (mp),y
                lda t2
                sta (t0),y
                iny
                bne ptext_ch
ptext_end:      iny                             // step over it to the next line
                tya                             // the next line starts after the $ff
                clc
                adc ptr
                sta ptr
                bcc ptext_rec
                inc ptr+1
                bne ptext_rec
ptext_x:        rts

// -------------------------------------------------------------------------------------------------
// phex - two decimal digits (A, as BCD) at (mp),Y; Y moves on two
// -------------------------------------------------------------------------------------------------
phex:           pha
                lsr                             // the left-hand digit (16 is the character for 0)...
                lsr
                lsr
                lsr
                clc
                adc #16
                sta (mp),y
                iny
                pla                             // ...and the right-hand one
                and #15
                clc
                adc #16
                sta (mp),y
                iny
                rts

// -------------------------------------------------------------------------------------------------
// bigch - the report's grade: character A drawn six blocks wide and seven high, in red
// Each dot of the letter's shape in the character set becomes a whole solid block on the screen.
// -------------------------------------------------------------------------------------------------
bigch:          sta ptr                         // the letter's shape is at $4800 + 8 * its number
                lda #0
                sta ptr+1
        .for (var rep=0; rep<3; rep++) {
                asl ptr
                rol ptr+1                       // (times 8)
        }
                clc
                lda ptr+1
                adc #$48
                sta ptr+1
                lda #0                          // seven rows of it, from screen row 9
                sta tmpa
bigch_row:      lda tmpa                        // where this row of blocks goes on the screen
                clc
                adc #9
                tax
                jsr rowadr
                ldy tmpa                        // one row of the letter's shape
                lda (ptr),y
                sta tmpb
                ldy #28                         // six dots across, from column 28
bigch_col:      asl tmpb
                bcc !skip+
                lda #3                          // the solid block
                sta (mp),y
                lda #2                          // red
                sta (t0),y
!skip:          iny                             // next dot
                cpy #34
                bne bigch_col
                inc tmpa                        // next row
                lda tmpa
                cmp #7
                bne bigch_row
                rts

// =================================================================================================
// The school report
//
// After every scene: the day, the subject, knocks taken, plasters left, marks - and a grade from A
// to E for the knocks, with a bonus to match. The three scenes of the way home (bus stop and both
// decks) share one report.
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// card - mark the scene just finished and show the report
// -------------------------------------------------------------------------------------------------
card:           lda stage                       // which scene this report is for
                sta cstage
                ldx #0                          // a grade from the knocks taken
                lda hits
                ldy cstage                      // (the way home is three scenes long, so it is marked kindly)
                cpy #2
                bne !skip+
                lsr
!skip:          cmp #1                          // none: A.  1-2: B.  3-5: C.  6-8: D.  more: E
                bcc card_g
                inx
                cmp #3
                bcc card_g
                inx
                cmp #6                          // (three to five knocks)
                bcc card_g
                inx
                cmp #9
                bcc card_g
                inx
card_g:         stx grade
                lda gbonus,x                    // the bonus for the grade
                jsr addsc
                lda #8                          // the pupil that gang was picking on joins the crowd
                ldx cstage
                cpx #2
                beq !skip+
                lda nexts,x                     // (as many as will be watching the next scene)
                tax
                lda crowdt,x
!skip:          sta crowdn
                jsr paper
                jsr crowdset
                lda #<cardt                     // the printed form
                ldy #>cardt
                jsr ptext
                ldx cstage                      // the subject
                lda subl,x
                ldy subh,x
                jsr ptext
                ldx grade                       // Sir's remark
                lda coml,x
                ldy comh,x
                jsr ptext
                ldx #6                          // the day of the week
                jsr rowadr
                lda day                         // nine letters a day
                asl                             // x = day * 9
                asl
                asl
                clc
                adc day
                tax
                ldy #14                         // nine characters, from column 14
!loop:          lda days,x
                sta (mp),y
                inx
                iny
                cpy #23
                bne !loop-
                ldx #10                         // knocks taken, as one or two digits
                jsr rowadr
                lda hits                        // (99 at most)
                cmp #100
                bcc !skip+
                lda #99
!skip:          ldx #16                         // X counts the tens, starting from the character 0
!loop:          cmp #10
                bcc !skip+
                sbc #10
                inx
                bne !loop-
!skip:          ldy #19                         // units in column 19...
                clc
                adc #16
                sta (mp),y
                dey
                cpx #16                         // ...tens in column 18, unless there are none
                beq !skip+
                txa
                sta (mp),y
!skip:          ldx #12                         // plasters left
                jsr rowadr
                ldy #19
                lda plast
                clc
                adc #16
                sta (mp),y
                ldx #14                         // marks (kept in tens, so a nought is added)
                jsr rowadr
                ldy #15                         // four digits from column 15
                lda score+1
                jsr phex
                lda score
                jsr phex
                lda #16                         // and the final 0
                sta (mp),y
                lda grade                       // the big letter: 33 is the character A
                clc
                adc #33
                jsr bigch
                lda cstage                      // the top deck ends the day:
                cmp #2
                bne !skip+
                lda #<cardd                     // the end of the day: Baz is gone, and there is a tune for it
                ldy #>cardd
                jsr ptext
                lda plast                       // and Matron has been to the cupboard
                cmp #3
                bcs card_nom
                inc plast
                lda #<cardm
                ldy #>cardm
                jsr ptext
card_nom:
                lda #7                          // the end-of-day tune
                sta cursong
                jsr song
!skip:          lda #4                          // scene 4: reading the report
                sta scene
                lda #$1b
                sta den
                rts
gbonus:         .byte $50,$30,$20,$10,$05       // bonus for grades A to E: 500, 300, 200, 100 and 50 marks
crowdt:         .byte 4,7,8,6,3,5               // how many onlookers each stage has (the crowd grows through the day)

// -------------------------------------------------------------------------------------------------
// cardrun - the report is on show: wait for fire, then on to the next scene
// -------------------------------------------------------------------------------------------------
cardrun:        inc timer                       // (the clock stops at 255)
                bne !skip+
                dec timer
!skip:          lda grade                       // an A or a B gets a cheer
                cmp #2
                bcs !skip+
                lda ticks
                and #7
                bne !skip+
                jsr crowdhop
!skip:          lda timer                       // a moment to read it before fire counts
                cmp #40
                bcc cardrun_r
                lda joye
                and #$10
                beq cardrun_r
                lda grade                       // top marks put a spring in his step
                bne !skip+
                lda grit                        // two points of Grit (eight at most)
                clc
                adc #2
                cmp #9
                bcc cardrun_s
                lda #8
cardrun_s:      sta grit
!skip:          ldx cstage                      // class, playground, dinner, bus stop, bus, next day
                lda nexts,x
                sta nstage
                cpx #2                          // after the top deck comes the next day...
                bne !skip+
                lda day                         // Friday's bus home is the end of term
                cmp #4
                bcs finale
                inc day
!skip:          jmp nextrnd
cardrun_r:      rts

// -------------------------------------------------------------------------------------------------
// finale - Friday's bus home: the end of term. A thousand marks, and a certificate to prove it.
// -------------------------------------------------------------------------------------------------
finale:         lda #$50                        // 500 marks, twice
                jsr addsc
                lda #$50
                jsr addsc
                lda #8                          // the whole school turns out
                sta crowdn
                jsr paper
                jsr crowdset
                lda #<fint
                ldy #>fint
                jsr ptext
                ldx #16                         // the final marks
                jsr rowadr
                ldy #23
                lda score+1
                jsr phex
                lda score
                jsr phex
                lda #16                         // (the final 0)
                sta (mp),y
                lda #6                          // scene 6
                sta scene
                lda #$1b
                sta den
                rts

// -------------------------------------------------------------------------------------------------
// finrun - the end-of-term page: the crowd cheers until fire is pressed, then the honours board
// -------------------------------------------------------------------------------------------------
finrun:         inc timer                       // (the clock stops at 255)
                bne !skip+
                dec timer
!skip:          lda ticks                       // a hop every eight trips
                and #7
                bne !skip+
                jsr crowdhop
!skip:          lda timer                       // after a moment, fire...
                cmp #60
                bcc finrun_r
                lda joye
                and #$10
                beq finrun_r
                lda #1                          // ...goes to the honours board: does the score get on?
                jmp hboard
finrun_r:       rts

// -------------------------------------------------------------------------------------------------
// paprun - one trip of whichever paper screen is showing (called from the main loop)
// -------------------------------------------------------------------------------------------------
paprun:         lda scene
                cmp #4                          // scene 4: the report
                bne !far+                       // beq cardrun: too far for a branch, so the opposite branch hops over a jump
                jmp cardrun
!far:
                cmp #6                          // scene 6: end of term
                beq finrun
                jmp boardrun                    // scene 5: the honours board

// =================================================================================================
// The honours board
//
// The five best scores, each with three initials. A new score pushes the lower ones down, and the
// player picks initials with the joystick: up and down for the letter, fire to set it.
// (The board is kept in memory only: it starts afresh each time the game is loaded.)
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// hboard - show the honours board
// in: A = 0 just to look at it (from the title), 1 after a game - does the score go on?
// -------------------------------------------------------------------------------------------------
hboard:         sta hmode
                lda #8
                sta crowdn
                jsr paper
                jsr crowdset
                lda #$ff                        // no line being edited yet
                sta hrow
                lda hmode
                bne !far+                       // beq hboard_show: too far for a branch, so the opposite branch hops over a jump
                jmp hboard_show
!far:
                lda cursong                     // the title tune plays from here on, unless the anthem is still going
                cmp #7
                beq !skip+
                lda #0
                sta cursong
                jsr song
!skip:
                ldx #0
hboard_cmp:     lda score+1                     // find the first entry that this score beats or equals
                cmp hsh,x                       // high two digits first...
                bcc hboard_nx
                bne hboard_in
                lda hsl,x                       // ...then, if those are equal, the low two
                cmp score
                bcc hboard_in
hboard_nx:      inx                             // no: try the next place down
                cpx #5
                bne hboard_cmp
                lda #<boardy                    // not this time: show what he did get
                ldy #>boardy
                jsr ptext
                ldx #19                         // "YOUR MARKS" and the score, under the board
                jsr rowadr
                ldy #23
                lda score+1
                jsr phex
                lda score
                jsr phex
                lda #16                         // (the final 0)
                sta (mp),y
                jmp hboard_show
hboard_in:      stx hrow                        // it goes in at place X: everyone below moves down one
                ldx #4
hboard_sh:      cpx hrow
                beq hboard_put
                lda hsh-1,x                     // their scores...
                sta hsh,x
                lda hsl-1,x
                sta hsl,x
                stx tmpa                        // (three initials to an entry: work out x * 3)
                txa
                asl
                clc
                adc tmpa
                tay                             // y = x*3
                lda hnm-3,y                     // ...and their three initials
                sta hnm,y
                lda hnm-2,y
                sta hnm+1,y
                lda hnm-1,y
                sta hnm+2,y
                dex
                bne hboard_sh
hboard_put:     lda score+1                     // the new score
                sta hsh,x
                lda score
                sta hsl,x
                stx tmpa                        // y = x * 3 again
                txa
                asl
                clc
                adc tmpa
                tay
                lda #33                         // "AAA" to start with
                sta hnm,y
                sta hnm+1,y
                sta hnm+2,y
                lda #0                          // start with the first initial
                sta hcol
hboard_show:    lda #<boardt                    // the heading,
                ldy #>boardt
                jsr ptext
                jsr hprompt                     // the line of instructions,
                jsr hdraw                       // and the five entries
                lda #5                          // scene 5
                sta scene
                lda #$1b
                sta den
                rts

// -------------------------------------------------------------------------------------------------
// hprompt - the instruction line: how to enter initials, or how to leave
// -------------------------------------------------------------------------------------------------
hprompt:        lda #<boarde
                ldy #>boarde
                ldx hrow
                bpl !skip+
                lda #<boardf
                ldy #>boardf
!skip:          jmp ptext

// -------------------------------------------------------------------------------------------------
// hdraw - draw the five entries: place, initials, marks. The initial being chosen blinks red.
// -------------------------------------------------------------------------------------------------
hdraw:          lda #4                          // from the bottom entry up
                sta tmpa
hdraw_l:        lda tmpa                        // entries are on rows 8, 10 ... 16
                asl
                clc
                adc #8
                tax
                jsr rowadr
                lda tmpa                        // place: 1 to 5
                clc
                adc #17
                ldy #12
                sta (mp),y
                lda tmpa                        // initials (three to an entry)
                asl                             // x = entry * 3
                clc
                adc tmpa
                tax
                ldy #16                         // from column 16
                lda hnm,x
                sta (mp),y
                iny                             // the second...
                lda hnm+1,x
                sta (mp),y
                iny                             // ...and the third
                lda hnm+2,x
                sta (mp),y
                ldx tmpa                        // marks
                ldy #22
                lda hsh,x
                jsr phex
                lda hsl,x
                jsr phex
                lda #16
                sta (mp),y
                ldy #16                         // plain ink, unless a letter is being chosen
                lda #6
                sta (t0),y
                iny
                sta (t0),y
                iny
                sta (t0),y
                cpx hrow                        // the entry being edited:
                bne !skip+
                lda ticks                       // (for eight trips in every sixteen)
                and #8
                beq !skip+
                lda hcol                        // the column of the initial being chosen
                clc
                adc #16
                tay
                lda #2                          // red, on and off
                sta (t0),y
!skip:          dec tmpa
                bpl hdraw_l
                rts

// -------------------------------------------------------------------------------------------------
// boardrun - the honours board, once a trip
// -------------------------------------------------------------------------------------------------
boardrun:       inc timer
                bne !skip+
                dec timer
!skip:          ldx hrow                        // initials still to enter?
                bmi boardrun_look
                txa                             // choosing three initials with the joystick
                asl
                clc
                adc hrow
                adc hcol
                tax
                lda joye                        // up: next letter (after Z comes A)
                and #1
                beq !skip+
                inc hnm,x
                lda hnm,x
                cmp #59                         // (59 is one past Z)
                bcc !skip+
                lda #33
                sta hnm,x
!skip:          lda joye                        // down: the letter before
                and #2
                beq !skip+
                dec hnm,x
                lda hnm,x
                cmp #33                         // (33 is A)
                bcs !skip+
                lda #58
                sta hnm,x
!skip:          lda joye                        // fire: set it and go on to the next
                and #$10
                beq !skip+
                ldx #sfx_wit
                jsr sfx
                inc hcol
                lda hcol                        // all three set: finished
                cmp #3
                bcc !skip+
                lda #$ff                        // no entry being edited now
                sta hrow
                lda #0                          // start the clock for "just looking"
                sta timer
                jsr hprompt
!skip:          jmp hdraw
boardrun_look:  lda timer                       // just looking: after a moment, fire returns to the title
                cmp #30
                bcc boardrun_r
                lda joye
                and #$10
                bne boardrun_go
                lda hmode                       // left alone, the title comes round again
                bne boardrun_r
                lda timer
                cmp #250
                bcc boardrun_r
boardrun_go:    lda #1                          // back to the title without the voice
                sta quietf
                jmp title
boardrun_r:     rts
