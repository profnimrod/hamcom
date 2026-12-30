// HamCom for the Commodore 64 - game/scenery.asm - scenery for each stage, the split plan, starting places. Part of hamcom.asm.

// =================================================================================================
// Changing scenery
//
// The playground scrolls (yard). The other five scenes are single fixed screens drawn from a map of
// 40 x 23 characters (boards), each with a character set of its own; what moves in them is done
// with raster splits (mksegs / irqseg) and by rewriting character shapes.
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// quiet - blank the picture and hide the sprites while the scenery is redrawn
// -------------------------------------------------------------------------------------------------
quiet:          lda #0                          // an empty sprite list...
                sta nraw
                jsr sort
                lda #$0b                        // ...and the display switched off from the next frame
                sta den
                lda #0                          // wait for that frame
                sta frame
!loop:          lda frame
                beq !loop-
                lda #0
                sta frame
!loop:          lda frame                       // and once more, now that it is dark
                beq !loop-
                rts

// -------------------------------------------------------------------------------------------------
// yard - scenery for the playground (stage 0)
// -------------------------------------------------------------------------------------------------
yard:           jsr quiet
                lda #0
                sta stage
                sta rip
                sta ripon
                sta flash
                lda #$02                        // screen $4000, characters $4800
                sta $d018
                lda #$ff                        // every strip needs drawing
                sta kc
                sta sch
                sta gc
                lda #<(WORLD-14)                // how far right anyone can walk
                sta wmax
                lda #>(WORLD-14)
                sta wmax+1
                lda #12                         // the ground's two greys
                sta grb
                lda #11
                sta grm
                lda #8
                sta lean
                ldx #39                         // the fixed row between school and ground
!loop:          lda maps+$d00,x
                sta scr+15*40,x
                dex
                bpl !loop-
                jsr colours
                lda #$1b                        // picture on again
                sta den
                jmp scroll

// -------------------------------------------------------------------------------------------------
// boards - scenery for a fixed-screen stage
// in: A = stage: 1 lower deck, 2 top deck, 3 bus stop, 4 classroom, 5 dinner hall
//
// Draws rows 2-24 from the stage's map and colours each character as it goes. In multicolour text
// mode the colour byte also chooses the mode: 8-15 is a multicolour character (three shared colours
// and its own, which is the byte less 8), 0-7 a hi-res one in that colour.
// -------------------------------------------------------------------------------------------------
boards:         pha
                jsr quiet                       // dark first, then change the scenery
                pla
                sta stage
                lda #0                          // no ripple, camera at the left, view at its start
                sta rip
                sta ripon
                sta camg
                sta camg+1
                sta spos
                ldx stage                       // the stage's map
                lda bml-1,x
                sta ptr
                lda bmh-1,x
                sta ptr+1
                lda #<(scr+80)                  // from the third row of the screen
                sta mp
                lda #>(scr+80)
                sta mp+1
                ldx #23                         // 23 rows; X counts them down
boards_r:       ldy #39
                clc                             // colour RAM sits $9800 above the screen
                lda mp
                sta t0
                lda mp+1
                adc #$98
                sta t1
!loop:          lda (ptr),y                     // the character
                sta (mp),y
                pha
                lda #15                         // its colour: usually multicolour with yellow
                cpx #11                         // white paint on the pavement...
                bcs boards_ce
                lda stage                       // ...at the bus stop (characters below 11 there)
                cmp #3
                beq boards_wh
                lda #15
                bne boards_ce
boards_wh:      lda #9                          // hi-res white
boards_ce:      sta t2
                pla                             // (look at the character again)
                pha
                lda stage                       // the two rooms colour by character instead
                cmp #4
                bcs boards_cl
                pla
                cmp #236                        // ...and pale blue rain, anywhere it falls
                bcc boards_cs
                lda stage
                cmp #3
                bne boards_cs
                lda #11                         // multicolour cyan
                sta t2
                jmp boards_cs
boards_cl:      pla
                stx t3                          // (X is the row counter: keep it safe)
                tax
                lda #1                          // plain letters: white chalk
                cpx #64
                bcc boards_cq
                cpx #248                        // steam is white
                lda #9
                bcs boards_cq
                lda stage                       // a table for each room: classroom (stage 4)...
                lsr
                lda classcols-64,x
                bcc boards_cq
                lda hallcols-64,x               // ...or dinner hall (5)
boards_cq:      sta t2
                ldx t3
boards_cs:      lda t2
                sta (t0),y
                dey
                bpl !loop-
                clc                             // next row of map and screen
                lda ptr                         // map pointer on 40...
                adc #40
                sta ptr
                bcc !skip+
                inc ptr+1
                clc
!skip:          lda mp                          // ...and the screen's
                adc #40
                sta mp
                bcc !skip+
                inc mp+1
!skip:          dex                             // 23 rows
                bne boards_r
                ldx #39                         // the score panel's own colours
!loop:          lda #7                          // top row yellow
                sta $d800,x
                lda #1                          // second row white
                sta $d828,x
                dex
                bpl !loop-
                ldx stage                       // each scene has a character set of its own
                lda csets-1,x
                sta $d018
                cpx #4                          // the rooms' sets are kept under the I/O area: copy the right one in
                bcc boards_notcl
                jsr classcs
                jmp boards_csok
boards_notcl:   lda #0                          // the others start with the first set on show
                sta cset
                cpx #3                          // the bus stop has its two sets ready-made
                beq boards_street
                lda in78                        // the bus interior may still be there from the lower deck
                cmp #1
                beq boards_csok
                lda #1
                sta in78
                lda #<bankbus                   // from under the I/O area...
                sta ptr
                lda #>bankbus
                sta ptr+1
                lda #<$7800                     // ...to the second character set...
                sta mp
                lda #>$7800
                sta mp+1
                ldx #16                         // ...sixteen pages
                jsr bankcp
                jmp boards_csok
boards_street:  lda #3                          // a second copy of the street, to draw the arriving bus in
                sta in78
                lda #$70                        // copy the first set ($7000) to the second ($7800)
                sta mp+1                        // from $7000...
                lda #$78                        // ...to $7800
                sta ptr+1
                ldy #0
                sty mp
                sty ptr
                ldx #8                          // eight pages: 2,048 bytes
!loop:          lda (mp),y
                sta (ptr),y
                iny
                bne !loop-
                inc mp+1                        // next page
                inc ptr+1
                dex
                bne !loop-
                ldx #0                          // the second street set shows the bus two double pixels on
!loop:          lda ddchars,x                   // 704 bytes, over characters 148 to 235
                sta $7800+148*8,x
                lda ddchars+256,x               // (three stores cover the 704 bytes; the overlap does no harm)
                sta $7800+148*8+256,x
                lda ddchars+448,x
                sta $7800+148*8+448,x
                inx
                bne !loop-
boards_csok:    lda #<306                       // the walkable width of a single screen
                sta wmax
                lda #>306
                sta wmax+1
                lda #$13                        // no scroll
                sta gfin
                lda #12
                sta grb
                lda #11
                sta grm
                lda #8                          // upright
                sta lean
                lda #200                        // four seconds to the first corner
                sta lurt
                lda #0                          // not cornering, no lightning, in the queue
                sta lurn
                sta lurd
                sta flash
                sta qout
                lda #$13                        // no sideways shift
                sta wob
                lda stage                       // the rooms have set-up of their own
                cmp #4
                bcc !skip+
                beq boards_cin
                jsr hallin
                jmp !skip+
boards_cin:     jsr classin
!skip:          lda #160                        // bus stop: the bus is still out of sight
                sta busx
                lda #255
                sta busc
                lda #120
                sta storm
                lda #45                         // 45 seconds until it comes
                sta qsec
                lda #50
                sta qfrm
                jsr mksegs                      // plan the raster splits
                lda #$1b                        // picture on
                sta den
                rts
csets:          .byte $0e,$0e,$0c,$0e,$0e       // $d018 for stages 1-5: characters at $7800 or (bus stop) $7000

// -------------------------------------------------------------------------------------------------
// mksegs - make the split plan for the next frame (stages 1-5)
//
// The plan tells irqseg which raster lines need individual treatment, and from which tables:
//   sh_n, sh_s, sh_e   how many ranges of lines, and where each starts and ends
//   sh_a               table of per-line values: a sideways shift for $d016 (one table for each of
//                      17 angles of lean), or wall colours for a room
//   sh_c               table of per-line background colours for the stage (or lightning)
//   sh_op              low byte of the register sh_a's values go to: $16 or, in class, $22
//   sh_cm              $80 for a room that does not bend
// Each stage has fixed ranges in segtab (the bus's windows, a room's walls). They grow when more
// of the screen is affected - a steep lean, lightning, a wobble, Sir's glare - and ranges that end
// up fewer than five lines apart are joined, since there would be no time to leave and come back.
// irqt copies the finished plan into place while the beam is above the picture.
// -------------------------------------------------------------------------------------------------
mksegs:         ldx stage                       // nothing to plan for the playground or the paper screens
                beq mksegs_nop
                cpx #6
                bcc !skip+
mksegs_nop:     rts
!skip:          lda #0                          // not ready while it is being made
                sta segrdy
                sta sh_cm
                lda #$16                        // the table bends the picture ($d016)...
                sta sh_op
                ldy lean                        // shift table for the present angle
                lda leanl,y
                sta sh_a
                lda leanh,y
                sta sh_a+1
                ldy stage                       // colour table for the stage...
                lda flash
                and #2
                beq !skip+
                ldy #6                          // ...or the lightning's
!skip:          lda coltl,y
                sta sh_c
                lda colth,y
                sta sh_c+1
                cpx #4
                bcc mksegs_lst
                lda #<(wallc-65)                // a room: the wall table instead of a lean
                sta sh_a
                lda #>(wallc-65)
                sta sh_a+1
                cpx #5
                beq mksegs_lst
                lda #$22                        // ...or, in class, colours the wall ($d022)
                sta sh_op
                lda #$80
                sta sh_cm
mksegs_lst:     ldy segidx,x                    // the lines that always change in this scene
                lda segtab,y                    // how many
                sta sh_n
                ldx #0
!loop:          iny                             // first and last line of each
                lda segtab,y
                sta sh_s,x
                iny
                lda segtab,y                    // ...into sh_s and sh_e
                sta sh_e,x
                inx
                cpx sh_n
                bcc !loop-
                ldx stage                       // a bus or the bus stop (stages below 4)?
                cpx #4
                bcs mksegs_room
                ldy lean                        // stretch the middle range over this angle's steps
                lda leanlo,y                    // the lines this angle really shifts
                cmp sh_s+1                      // start the range earlier if need be...
                bcs !skip+
                sta sh_s+1
!skip:          lda leanhi,y                    // ...and end it later
                cmp sh_e+1
                bcc !skip+
                sta sh_e+1
!skip:          cpx #3                          // bus stop:
                bne mksegs_norm
                lda flash                       // lightning stripes the whole sky
                and #2
                beq mksegs_norm
                bne mksegs_full
mksegs_room:    beq mksegs_cls
                lda rip                         // the hall is wobbling
                beq mksegs_done
                bne mksegs_full
mksegs_cls:     lda glare                       // Sir's glare is on the walls
                ora teach
                beq mksegs_done
mksegs_full:    lda #1                          // one range for the whole picture: lines 65 (66 in class) to 164
                sta sh_n
                lda #65
                ldx sh_cm
                beq !skip+
                lda #66                         // (a room's first line is one lower)
!skip:          sta sh_s
                lda #164
                sta sh_e
                bne mksegs_done
mksegs_norm:    ldx #0                          // ranges too close to leave and re-enter are joined
mksegs_m:       inx
                cpx sh_n
                bcs mksegs_done
                lda sh_e-1,x                    // does the range before end within five lines of this one?
                clc
                adc #5
                cmp sh_s,x
                bcc mksegs_m
                beq mksegs_m
                lda sh_e,x                      // yes: stretch that one to cover both...
                cmp sh_e-1,x
                bcc !skip+
                sta sh_e-1,x
!skip:          stx t0
!loop:          inx                             // ...and close the list up
                cpx sh_n
                bcs !skip+
                lda sh_s,x                      // each later range moves down one place
                sta sh_s-1,x
                lda sh_e,x
                sta sh_e-1,x
                bne !loop-
!skip:          dec sh_n                        // one range fewer
                ldx t0                          // and look at the joined one again
                dex
                jmp mksegs_m
mksegs_done:    inc segrdy                      // finished: irqt may take it
                rts
bml:            .byte <busmap,<(busmap+920),<stopmap,<classmap,<hallmap  // maps for stages 1-5 (low bytes)...
bmh:            .byte >busmap,>(busmap+920),>stopmap,>classmap,>hallmap  // ...and high bytes. The two decks are halves of one map

// -------------------------------------------------------------------------------------------------
// aboard - starting places for every stage but the playground
// The bullies not wanted in the scene are left "run away" (S_FLEE with no time left), which is how
// an empty slot is marked.
// -------------------------------------------------------------------------------------------------
aboard:         ldx #nobj-1                     // clear the stage of bullies
!loop:          lda #S_FLEE                     // (S_FLEE with no time left means "not here")
                sta ost,x
                lda #0
                sta otm,x
                sta oxh,x
                dex
                bpl !loop-
                stx ost                         // (tidied below)
                lda #S_IDLE                     // the hero, at the left
                sta ost
                lda #40
                sta oxl
                lda #224
                sta oy
                lda stage                       // who is waiting for him depends on the stage
                cmp #2
                beq aboard_top
                cmp #5
                bne aboard_n5
                jmp diners                      // dinner hall
aboard_n5:      cmp #4
                bne aboard_n4
                jmp pupils                      // classroom
aboard_n4:      cmp #3
                bne aboard_low
                lda #150                        // bus stop: the hero is in the middle of the queue
                sta oxl
                ldx #2                          // one shoving in from each side, one charging
                lda #30                         // (seat: X = which bully, A = x, Y = y)
                ldy #216
                jsr seat
                ldx #4
                lda #250                        // bully 4, at the far end...
                ldy #232
                jsr seat
                ldx #1
                lda #252                        // ...and bully 1, the charger, beside him
                ldy #212
                jsr seat
                lda #240                        // the charger waits before his first run
                sta ocd+1
                lda #8                          // orange for these three
                sta ocol+1
                sta ocol+2
                sta ocol+4
                rts
aboard_low:
                ldx #1                          // one who charges, one who brawls
                lda #<250
                ldy #214
                jsr seat
                ldx #2
                lda #180                        // bully 2, the brawler, nearer the hero
                ldy #232
                jmp seat
aboard_top:     ldx #2                          // the top deck: two of the gang...
                lda #150
                ldy #214
                jsr seat
                ldx #4
                lda #200
                ldy #234
                jsr seat
                ldx #3                          // ...and Baz himself, at the far end
                lda #255
                ldy #222
                jsr seat
                lda #2
                sta ocol+3                      // Big Baz wears red
                lda #11
                sta ocol+2
                sta ocol+4
                lda #12                         // they can take more knocks up here
                sta ohp+2
                sta ohp+4
                lda #14
                sta ohp+3
                lda #3                          // Baz says his piece
                sta bubx
                lda #spr_bub3
                sta bubp
                lda #80
                sta bubt
                rts

// -------------------------------------------------------------------------------------------------
// seat - put bully X at x = A, y = Y: standing, facing left, grey, not attacking yet
// -------------------------------------------------------------------------------------------------
seat:           sta oxl,x
                tya
                sta oy,x
                lda #S_IDLE                     // standing...
                sta ost,x
                lda #1                          // ...facing left...
                sta ofc,x
                lda #11                         // ...in a grey uniform...
                sta ocol,x
                lda #100                        // ...and not attacking for the first two seconds
                sta ocd,x
                rts
ohp:            .fill nobj, 0                   // knocks each actor can still take
