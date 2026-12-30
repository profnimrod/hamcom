// HamCom for the Commodore 64 - game/scenes.asm - starting a game and a scene. Part of hamcom.asm.

// =================================================================================================
// Starting a game, starting a scene
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// newgame - a new game from the scene chosen on the title: Monday, no marks, three plasters, full Grit
// -------------------------------------------------------------------------------------------------
newgame:        lda #$7f                        // a game started while the title is still saying its name
                sta $dd0d                       // cuts it short: the samples must not run during set-up
                lda #0
                sta speak
                sta day                         // Monday
                sta score
                sta score+1
                lda #3                          // three plasters (lives)
                sta plast
                lda #8                          // Grit: eight knocks
                sta grit
                lda pick                        // the scene chosen on the title
                sta nstage

// -------------------------------------------------------------------------------------------------
// nextrnd - set up and start the scene in nstage
//
// The numbers that make the week harder are looked up here: the gang's Bravado for the scene, the
// pause between its attacks (shorter every day) and how much Grit the hero gets back between scenes
// (less every day, and none on Friday).
// -------------------------------------------------------------------------------------------------
nextrnd:        lda nstage                      // draw the scenery: the playground...
                bne nextrnd_bus
                jsr yard
                jmp nextrnd_go
nextrnd_bus:    jsr boards                      // ...or one of the other five
nextrnd_go:     lda #1                          // scene 1: playing
                sta scene
                lda #0                          // camera at the left, nothing left over from the last scene
                sta camg
                sta camg+1
                sta rip                         // no ripple
                sta ripon
                sta bubt                        // no speech bubble
                sta fh                          // fire not held
                sta used
                sta ballv                       // the ball at rest
                ldx stage                       // the gang's Bravado: what the hero has to wear down
                lda bravs,x
                sta brav
                ldy day                         // every day the gangs come back bolder
                lda cdbs,y                      // pause between their attacks
                sta cdb
                lda grit                        // knocks carry over, with a breather between scenes
                clc
                adc recs,y
                cmp #9                          // never more than eight
                bcc !skip+
                lda #8
!skip:          sta grit
                lda #0
                sta atk
                cpx #1                          // the two decks count with the bus stop: one journey home
                beq !skip+
                cpx #2
                beq !skip+
                sta hits
!skip:          lda crowdt,x                    // onlookers so far
                sta crowdn
                lda #150                        // a moment to find his feet before the first flick
                sta fgap
                lda #2                          // a little Wit to begin with
                sta wit
                lda #60                         // and a second or so in which he cannot be hurt
                sta inv
                jsr actors                      // everyone to their starting places
                ldx stage
                beq nextrnd_yb
                jsr aboard                      // indoors and on the bus the places are different
                jmp nextrnd_hud
nextrnd_yb:     lda #<260                       // playground: put the football down
                sta ballx
                lda #>260
                sta ballx+1
                lda #232
                sta bally
nextrnd_hud:    lda #1                          // redraw the score panel
                sta hudd
                lda stage                       // lower deck: the bottom border shows the bus's wheels and the road instead of a crowd
                cmp #1
                bne !skip+
                jsr road
                jmp !skip++
!skip:          jsr crowdset
!skip:          lda #<txt_h0                    // panel headings
                ldy #>txt_h0
                jsr print0
                jsr status                      // and the scene's own line
                lda demo                        // a demo says so on screen
                beq !skip+
                jsr demotxt
!skip:          ldx stage                       // start the scene's tune
                lda ssong,x
                cmp cursong                     // the tune carries on up the stairs
                beq !skip+
                sta cursong
                jsr song
!skip:
                ldx #sfx_bell                   // the school bell
                jmp sfx

bravs:          .byte 40,24,38,44,40,40         // Bravado at the start of each scene (by stage)
ssong:          .byte 1,3,3,4,5,6               // tune for each stage
cursong:        .byte 255                       // tune playing now (255: none)
nstage:         .byte 0                         // the stage to set up next

// -------------------------------------------------------------------------------------------------
// status - print the scene's status line (second row of the panel)
// -------------------------------------------------------------------------------------------------
status:         ldx stage
                lda sttl,x
                ldy stth,x
                jmp print1
sttl:           .byte <txt_h1,<txt_h2,<txt_h3,<txt_h4,<txt_h5,<txt_h6
stth:           .byte >txt_h1,>txt_h2,>txt_h3,>txt_h4,>txt_h5,>txt_h6
