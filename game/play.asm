// HamCom for the Commodore 64 - game/play.asm - a scene in play: the hero, the fight, winning and losing. Part of hamcom.asm.

// =================================================================================================
// Playing a scene
//
// The same fight runs in all six scenes, each with a rule of its own on top. The hero wears down
// the gang's Bravado - by shoving and tripping them, by letting them hurt themselves, by doing what
// the scene asks - while they wear down his Grit. At no Bravado the gang breaks and the scene is
// won. At no Grit he is on the floor, and gets up again (by waggling the joystick) at the cost of a
// plaster, for as long as the plasters last.
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// play - one trip of a scene in progress (scene 1)
// -------------------------------------------------------------------------------------------------
play:           lda atk                         // the clocks: an attack in progress,
                beq !skip+
                dec atk
!skip:          lda inv                         // the hero's moment of safety,
                beq !skip+
                dec inv
!skip:          lda bubt                        // a speech bubble on show
                beq !skip+
                dec bubt
                bne !skip+
                lda #0
                sta bub2
!skip:          jsr hero                        // the hero's move
                lda scene                       // (which may have ended the scene)
                cmp #1
                beq !skip+
                rts
!skip:          ldx #1                          // each bully's move
!loop:          jsr bully
                inx
                cpx #nobj
                bne !loop-
                lda stage                       // then the scene's own rule:
                bne !skip+
                jsr football                    // playground: the football
                jmp !skip++
!skip:          cmp #3
                bne play_noq
                jsr queue                       // bus stop: keep your place
                jmp !skip+
play_noq:       cmp #5
                bne play_noh
                jsr hall                        // dinner hall: serve three dinners
                jmp !skip+
play_noh:       cmp #4
                bne play_onbus
                jsr lesson                      // classroom: answer Sir's questions
                jmp !skip+
play_onbus:     jsr corner                      // bus: hold on round the corners
                lda stage
                cmp #1
                bne !skip+
                jsr road
!skip:          lda brav                        // any Bravado left?
                bne !skip+
                lda #2                          // the gang breaks
                sta scene
                lda #0
                sta timer
                sta bubt
                lda #S_CHEER                    // the hero cheers
                sta ost
                lda stage                       // at the bus stop the gang stay for their soaking;
                cmp #3
                beq play_soak
                ldx #1                          // anywhere else they turn and run
play_fl:        lda ost,x                       // (those already running carry on)
                cmp #S_FLEE
                beq play_fn
                lda #S_FLEE
                sta ost,x
                lda #150                        // for three seconds
                sta otm,x
                lda ofc,x                       // about turn...
                eor #1
                sta ofc,x
                lda #1                          // ...and legs going
                sta omv,x
play_fn:        inx
                cpx #nobj
                bne play_fl
play_soak:
                lda #1                          // (a flag nothing reads now: see crowdhop for the cheering)
                sta crowd
                ldx #sfx_up
                jsr sfx
                ldx stage                       // the scene's winning line
                lda winl,x
                ldy winh,x
                jsr print1
                lda stage                       // and the victory tune (the lower deck keeps its own: the fight goes on upstairs)
                cmp #1
                beq !skip+
                lda #2
                sta cursong
                jsr song
!skip:          rts

winl:           .byte <txt_w,<txt_u,<txt_v,<txt_b,<txt_c,<txt_d  // winning lines, by stage
winh:           .byte >txt_w,>txt_u,>txt_v,>txt_b,>txt_c,>txt_d

// -------------------------------------------------------------------------------------------------
// ending - a scene is over: won (scene 2) or lost (scene 3)
// Won: the gang runs off, the crowd jumps about, fire brings the day's report. (From the lower
// deck the hero goes straight up the stairs, and at the bus stop the bus comes first.)
// Lost: fire leads to the honours board.
// -------------------------------------------------------------------------------------------------
ending:         inc timer
                lda #0                          // no more blinking, no more pellets
                sta inv
                sta pact
                sta pact+1
                sta tray
                lda stage                       // the bus stop's ending is a scene in itself
                cmp #3
                bne !skip+
                lda scene
                cmp #2
                bne !skip+
                jmp arrive
!skip:          lda stage                       // the lower deck keeps its wheels and road going
                cmp #1
                bne !skip+
                jsr road
!skip:
                lda scene                       // --- won (scene 2) or lost (3)?
                cmp #2
                bne ending_lose
                lda stage                       // won: the crowd cheers, a hop every eight trips (there is none on the lower deck)
                cmp #1
                beq !skip+
                lda ticks
                and #7
                bne !skip+
                jsr crowdhop
!skip:          ldx #1                          // bullies still in sight keep running
!loop:          lda otm,x
                beq !skip+
                dec otm,x
                jsr runoff
!skip:          inx                             // next bully
                cpx #nobj
                bne !loop-
                lda stage                       // the lower deck ends at the stairs:
                cmp #1
                bne !skip+
                lda timer                       // straight up the stairs
                cmp #120
                bcc ending_wait
                lda #2
                sta nstage
                jmp nextrnd
ending_wait:    rts
!skip:          lda timer                       // (the clock stops at 250)
                cmp #250
                bcc !skip+
                dec timer
!skip:          cmp #90                         // after a moment, fire goes on to the report
                bcc !skip+
                lda joye
                and #$10
                beq !skip+
                jmp card
nexts:          .byte 5,2,4,1,0,3               // the order of the day: after stage N comes stage nexts[N]
!skip:          rts
ending_lose:    lda timer                       // --- lost: the clock stops at 250
                cmp #250
                bcc !skip+
                dec timer
!skip:          cmp #70                         // after a moment, fire...
                bcc !skip+
                lda joye
                and #$10
                beq !skip+
                lda #0                          // silence, and the honours board
                sta m_on
                lda #1
                jmp hboard
!skip:          rts

// -------------------------------------------------------------------------------------------------
// hero - the hero's move, from the joystick
//
// One button has to do six things, so the fire button is read with a little care:
//   a quick tap ....................... shove whoever is in front
//   held, with down ................... duck          held, with "back" ..... block
//   held, with up ..................... the witty comeback (costs a point of Wit)
//   held, with "forward" .............. kick the football / trip
//   held on its own ................... stand still (and hold a pole on the bus)
// fh counts how long fire has been down; "used" notes that this press has already been spent on
// a duck or a block, so letting go does not also shove.
// -------------------------------------------------------------------------------------------------
hero:           ldx #0
                stx omv
                lda ost                         // on the floor: a routine of its own
                cmp #S_FLOOR
                bne !skip+
                jmp hfloor
!skip:          lda otm                         // in the middle of something (a shove, being hurt): wait it out
                beq hero_free
                dec otm
                beq !skip+
                rts
!skip:          lda #0
                sta ost
hero_free:      lda joy                         // fire down?
                and #$10
                beq hero_nofire
                inc fh                          // count how long (stopping at 255)
                bne !skip+
                dec fh
!skip:          lda joy                         // fire + down: duck
                and #2
                beq !skip+
                lda #1                          // (intent takes no notice of A: a left-over)
                jsr intent
                bcc !skip+
                lda #S_DUCK
                bne hero_hold
!skip:          ldy ofc                         // fire + back: block
                lda joy                         // is the stick pushed the way he is not facing?
                and bmask,y
                beq !skip+
                lda #2                          // (not used)
                jsr intent
                bcc !skip+
                lda #S_BLOCK
hero_hold:      sta ost
                lda #1                          // this press is spent
                sta used
                rts
!skip:          lda used
                bne hero_stand
                lda joy                         // fire + up: a comeback
                and #1
                beq !skip+
                lda #3
                jsr intent
                bcc !skip+
                jmp comebak
!skip:          ldy ofc                         // fire + forward: a kick
                lda joy
                and fmask,y
                beq !skip+
                lda #4                          // (not used)
                jsr intent
                bcc !skip+
                jmp kick
!skip:          lda fh                          // fire alone for a while: stand still
                cmp #9
                bcc hero_move
hero_stand:     lda #0
                sta ost
                rts
hero_nofire:    lda fh                          // fire just let go: a tap of under sixteen trips, not spent on anything else, is a shove
                beq hero_rel
                cmp #16
                bcs hero_rel
                lda used                        // (and the press was not spent)
                bne hero_rel
                lda #0
                sta fh
                jmp shove
hero_rel:       lda #0                          // nothing held, nothing spent
                sta fh
                sta used
hero_move:      lda #0                          // --- walking
                sta ost
                lda joy
                and #15
                beq hero_z
                sta omv
                lda joy                         // up, as far as the back of the pavement
                lsr
                bcc !skip+
                lda oy
                cmp #206
                bcc !skip+
                dec oy
!skip:          lda joy                         // down, to the front of it
                and #2
                beq !skip+
                lda oy
                cmp #241
                bcs !skip+
                inc oy
!skip:          lda joy                         // left or right: face that way and walk
                and #4
                beq !skip+
                lda #1                          // left
                sta ofc
                bne hero_go
!skip:          lda joy
                and #8
                beq hero_z
                lda #0                          // right
                sta ofc
hero_go:        lda ticks                       // every other trip a second pixel...
                lsr
                lda tray                        // slower with a tray
                beq !skip+
                clc
!skip:          lda #1
                adc #0                          // one and a half pixels a frame
                jsr fwd
hero_z:         rts
bmask:          .byte 4,8                       // "back" for each way of facing: left when facing right, right when facing left
fmask:          .byte 8,4                       // "forward" likewise

// -------------------------------------------------------------------------------------------------
// intent - is a fire-and-direction move really meant?     out: carry set if so
// Yes if he is already ducking or blocking, if fire has been held for eight trips, or if the
// direction has only just been pushed. (Otherwise walking with a brief tap of fire would duck.)
// -------------------------------------------------------------------------------------------------
intent:         lda ost                         // already ducking or blocking: yes
                cmp #S_DUCK
                beq intent_y
                cmp #S_BLOCK
                beq intent_y
                lda fh                          // fire held for eight trips or more: yes
                cmp #8
                bcs intent_y
                lda joye                        // a direction pushed this very trip: yes
                and #15
                bne intent_y
                clc                             // otherwise no - he was only walking and happened to press fire
                rts
intent_y:       sec
                rts

// -------------------------------------------------------------------------------------------------
// shove - the hero shoves
// Any bully within 36 pixels in front (or right on top of him) and near enough his level is pushed
// back, hurt for half a second, and costs the gang a point of Bravado. Worth 10 marks.
// Shoving in class while Sir is watching earns a detention: two knocks.
// -------------------------------------------------------------------------------------------------
shove:          lda tray                        // not with his hands full
                beq !skip+
                rts
!skip:          lda #S_SHOVE
                sta ost
                lda #12
                sta otm
                lda stage                       // in class, with Sir looking?
                cmp #4
                bne !skip+
                lda teach
                cmp #2
                bne !skip+
                ldx #5                          // detention
                lda ofc                         // (bully 5 stands in for Sir: the blow comes from in front)
                eor #1
                sta ofc,x
                lda #2                          // two knocks
                jmp hurt
!skip:
                ldx #sfx_shove
                jsr sfx
                ldx #1
shove_l:        lda ost,x                       // not one who is charging, down or gone
                cmp #S_CHARGE
                beq shove_n
                cmp #S_FLOOR
                beq shove_n
                cmp #S_FLEE
                beq shove_n
                jsr dist                        // where is the hero from him?
                lda ady                         // level with him, near enough?
                cmp #13
                bcs shove_n
                lda adx                         // within reach?
                cmp #36
                bcs shove_n
                lda sdx                         // must be in front
                cmp ofc
                bne shove_hit
                lda adx                         // behind him only counts if they are touching
                cmp #8
                bcs shove_n
shove_hit:      jsr turn                        // he faces the hero,
                lda #12                         // staggers back,
                jsr back
                lda #S_HURT                     // hurt for 26 trips,
                ldy #26
                jsr setst
                lda #1                          // Bravado down one,
                jsr dent
                lda #1                          // 10 marks
                jmp addsc
shove_n:        inx
                cpx #nobj
                bne shove_l
                rts

// -------------------------------------------------------------------------------------------------
// turn - make actor X face the hero (the opposite of the way the hero faces)
// -------------------------------------------------------------------------------------------------
turn:           lda ofc
                eor #1
                sta ofc,x
                rts

// -------------------------------------------------------------------------------------------------
// setst - put actor X into state A for Y trips, and make him wait before his next attack
// -------------------------------------------------------------------------------------------------
setst:          sta ost,x
                tya
                sta otm,x
                jsr rand                        // today's shortest wait plus up to a second and a quarter
                and #63
                adc cdb
                sta ocd,x
                rts
cdb:            .byte 50                        // today's shortest wait between one bully's goes
cdbs:           .byte 58,44,32,22,14            // Monday to Friday
recs:           .byte 3,2,2,1,0                 // Grit won back between scenes
flks:           .byte 110,80,60,44,32           // shortest time between one flick and the next
fgap:           .byte 0

// -------------------------------------------------------------------------------------------------
// dent - the gang loses A points of Bravado, on account of bully X
// On the top deck the gang is three individuals: Baz and his two minders each have knocks of their
// own (ohp), a bully with none left runs off, and Bravado is what the three have left between them.
// Baz cannot be touched while a minder is still standing - he just says so.
// -------------------------------------------------------------------------------------------------
dent:           sta t0
                lda stage
                cmp #2
                bne dent_all
                cpx #3                          // Baz hides behind his minders
                bne dent_hp
                lda ohp+2
                ora ohp+4
                beq dent_hp
                lda #3                          // Baz's bubble
                sta bubx
                lda #0
                sta bub2
                lda #spr_bub3                   // "HA!"
                sta bubp
                lda #50                         // for a second
                sta bubt
                rts
dent_hp:        lda ohp,x                       // take it off this one's own
                beq dent_dead
                sec                             // (anything from nought down counts as none)
                sbc t0
                beq dent_dead
                bcc dent_dead
                sta ohp,x
                jmp dent_sum
dent_dead:      lda #0                          // none left: he turns tail
                sta ohp,x
                lda #S_FLEE                     // for 120 trips
                sta ost,x
                lda #120
                sta otm,x
                lda ofc,x                       // about turn
                eor #1
                sta ofc,x
dent_sum:       clc                             // Bravado = the three added up
                lda ohp+2
                adc ohp+3
                adc ohp+4
                sta brav
                lda #1                          // redraw the panel
                sta hudd
                rts
dent_all:                                       // everywhere else Bravado is one number for the whole gang
                sec                             // less t0, but not below nought
                lda brav
                sbc t0
                bcs !skip+
                lda #0
!skip:          sta brav
                lda #1                          // show it
                sta hudd
                rts

// -------------------------------------------------------------------------------------------------
// addsc - add to the marks
// in: A = tens of marks, in decimal (BCD): $15 is 150 marks. The score is kept as four decimal
// digits in two bytes and shown with a nought on the end.
// -------------------------------------------------------------------------------------------------
addsc:          sed                             // decimal mode: the processor adds in tens and units
                clc
                adc score                       // low two digits, then any carry into the high two
                sta score
                lda score+1
                adc #0
                sta score+1
                cld                             // binary again
                lda #1                          // redraw the panel
                sta hudd
                rts
score:          .word 0                         // marks / 10, four BCD digits

// -------------------------------------------------------------------------------------------------
// gainwit - a point of Wit for something clever (a duck, a block, a sidestep); three at most. 20 marks.
// -------------------------------------------------------------------------------------------------
gainwit:        lda wit
                cmp #3
                bcs !skip+
                inc wit
!skip:          stx t1                          // (sfx uses X)
                ldx #sfx_wit
                jsr sfx
                ldx t1
                lda #$02                        // twenty marks
                jmp addsc

// -------------------------------------------------------------------------------------------------
// comebak - the witty comeback (fire + up)
// Costs a point of Wit. The nearest bully within 170 pixels is struck dumb for over two seconds,
// the gang loses three Bravado, a speech bubble appears over both - and the scenery itself reels
// (rip: the school ripples, the bus rocks, the dinner hall wobbles).
// Scene extras: at the bus stop a second bully turns on the first ("he says HE was first");
// in class, answering back while Sir is watching gets the bully caught - four more Bravado.
// -------------------------------------------------------------------------------------------------
comebak:        lda #1                          // this press of fire is spent
                sta used
                lda #S_TALK                     // he says his piece either way...
                sta ost
                lda #34
                sta otm
                lda wit                         // ...but with no Wit it falls flat
                bne !skip+
                rts
!skip:          ldx #1                          // find the nearest bully who is up and about: Y = who, t3 = how far
                ldy #0                          // (0 = nobody yet)
                lda #170                        // (earshot: 170 pixels)
                sta t3
comebak_l:      sty t2
                jsr dist
                ldy t2
                lda ost,x                       // not one who is down or gone
                cmp #S_FLOOR
                beq comebak_n
                cmp #S_FLEE
                beq comebak_n
                lda adx                         // nearer than the best so far?
                cmp t3
                bcs comebak_n
                sta t3
                txa                             // then he is the one
                tay
comebak_n:      inx
                cpx #nobj
                bne comebak_l
                cpy #0                          // nobody in earshot
                bne !skip+
                rts
!skip:          dec wit
                tya
                tax
                sta bub2                        // he gets a bubble too
                jsr dist
                lda sdx                         // the two face each other
                eor #1
                sta ofc
                lda sdx
                sta ofc,x
                lda #S_SHOCK                    // speechless for 120 trips
                ldy #120
                jsr setst
                lda stage
                cmp #3
                bne comebak_nosq
                stx t3                          // "He says HE was first": a mate joins the argument
                ldy #nobj-1                     // the first other bully still about...
comebak_sq:     cpy t3
                beq comebak_sn
                lda ost,y
                cmp #S_FLEE
                beq comebak_sn
                lda #S_SHOCK                    // ...stands arguing too, facing his mate
                sta ost,y
                lda #130
                sta otm,y
                lda ofc,x
                eor #1
                sta ofc,y
                ldy #1                          // (only the one)
comebak_sn:     dey
                bne comebak_sq
comebak_nosq:   lda stage                       // in class, answer back while Sir is looking
                cmp #4                          // and it is the bully who gets caught
                bne comebak_noc
                lda teach
                beq comebak_noc
                lda #4
                jsr dent
                lda #$10                        // 100 marks
                jsr addsc
comebak_noc:
                lda #3                          // the comeback itself: three Bravado
                jsr dent
                lda #$05                        // and 50 marks
                jsr addsc
                lda #0                          // the hero's bubble: one of two, turn about
                sta bubx
                lda ticks                       // "OI!" or "HA!"
                lsr
                lda #spr_bub0
                bcc !skip+
                lda #spr_bub3
!skip:          sta bubp
                lda #75                         // for a second and a half
                sta bubt
                lda #26                         // and the whole school shudders
                sta rip
                lda #0
                sta t3
                ldx #sfx_say
                jmp sfx

// -------------------------------------------------------------------------------------------------
// kick - fire + forward: kick the football (playground only)
// If the ball is within 30 pixels and about level with him it flies off the way he is facing,
// and anyone it meets on the way is in for a surprise (see football).
// -------------------------------------------------------------------------------------------------
kick:           lda #1
                sta used
                lda stage
                beq !skip+
                rts
!skip:
                lda #S_SHOVE                    // the same picture as a shove
                sta ost
                lda #12
                sta otm
                sec                             // how far is the ball? t0 = distance across
                lda ballx
                sbc oxl
                sta t0
                lda ballx+1
                sbc oxh
                beq !skip+                      // (to the right of him, and within 255)
                cmp #$ff                        // to the left: make it positive
                bne kick_no
                lda t0
                eor #$ff
                sta t0
!skip:          lda t0                          // within 30 pixels?
                cmp #30
                bcs kick_no
                lda oy                          // and up or down
                sec
                sbc bally
                bcs !skip+
                eor #$ff
!skip:          cmp #18
                bcs kick_no
                lda #7                          // speed
                sta ballv
                lda #40                         // how long it flies
                sta balld
                lda ofc                         // which way
                sta ballf
                ldx #sfx_shove
                jmp sfx
kick_no:        rts
ballf:          .byte 0

// -------------------------------------------------------------------------------------------------
// hfloor - the hero is down: count him out unless he gets up
// A count goes up every 46 trips, to ten. Waggling the joystick - nine new pushes in any direction
// - gets him up, if there is a plaster left to pay for it: Grit goes back to six, he is safe for
// two seconds and the gang's Bravado drops by two. No plaster, or a count of ten, and the scene
// is lost.
// -------------------------------------------------------------------------------------------------
hfloor:         inc ctm                         // the count: one more every 46 trips
                lda ctm
                cmp #46
                bcc !skip+
                lda #0                          // 46 trips are up: start again...
                sta ctm
                inc count                       // ...and count one more
                ldx #sfx_tick
                jsr sfx
                lda #1                          // show the new count
                sta hudd
!skip:          lda joye                        // waggle!
                and #15
                beq !skip+
                inc wag
!skip:          lda wag                         // nine waggles?
                cmp #9
                bcc hfloor_cnt
                lda plast                       // a plaster?
                beq hfloor_out
                dec plast
                lda #6                          // patched up
                sta grit
                lda #0
                sta ost
                lda #110                        // and left alone for a moment
                sta inv
                ldx #nobj-1                     // the Bravado comes off whichever bully is still about
!loop:          lda ost,x
                cmp #S_FLEE
                bne !skip+
                dex
                bne !loop-
                inx                             // (nobody left: bully 1 will do)
!skip:          lda #2
                jsr dent
                jsr status                      // the scene's status line back in place of "WAGGLE..."
                ldx #sfx_up
                jmp sfx
hfloor_cnt:     lda count
                cmp #10
                bcc !skip+
hfloor_out:     lda #3                          // out: scene 3, lost
                sta scene
                lda #0
                sta timer
                lda #<txt_l                     // "HOME TIME. BACK TOMORROW. PRESS FIRE"
                ldy #>txt_l
                jsr print1
                ldx #sfx_down
                jmp sfx
!skip:          rts

// -------------------------------------------------------------------------------------------------
// hurt - the hero takes A knocks from bully X
// out: carry set if it landed (clear while he is safe after the last one, or already down)
// He staggers back from the bully, is hurt for 18 trips and safe for 60. From Thursday every
// blow counts one more. At no Grit he goes down.
// -------------------------------------------------------------------------------------------------
hurt:           sta t0
                lda inv                         // safe just now, or already on the floor: nothing happens
                bne hurt_no
                lda ost
                cmp #S_FLOOR
                beq hurt_no
                lda t0                          // (a jog that only spills his dinner stays free)
                beq !skip+
                lda day                         // by Thursday nobody is pulling their punches
                cmp #3
                bcc !skip+
                inc t0
!skip:          sec                             // off his Grit (not below nought)
                lda grit
                sbc t0
                bcs !skip+
                lda #0
!skip:          sta grit
                clc                             // and onto the knocks counted for the day's report
                lda hits
                adc t0
                sta hits
                lda #1
                sta hudd
                stx t1
                lda ofc,x                       // he ends up facing the bully...
                eor #1
                sta ofc
                ldx #0
                lda #12                         // ...and twelve pixels further from him
                jsr back
                lda #S_HURT                     // reeling for 18 trips...
                sta ost
                lda #18
                sta otm
                lda #60                         // ...and safe for 60
                sta inv
                ldx #sfx_hit
                jsr sfx
                lda grit                        // any Grit left?
                bne !skip+
                lda #S_FLOOR                    // no: down he goes
                sta ost
                lda #0
                sta wag
                sta count
                sta ctm
                sta inv
                lda #<txt_f                     // "WAGGLE THE JOYSTICK TO GET UP!    COUNT"
                ldy #>txt_f
                jsr print1
                ldx #sfx_down
                jsr sfx
!skip:          ldx t1                          // carry set: it landed
                sec
                rts
hurt_no:        clc                             // carry clear: it did not
                rts
