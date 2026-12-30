// HamCom for the Commodore 64 - game/constants.asm - numbers with names. Part of hamcom.asm.

// =================================================================================================
// Constants
// =================================================================================================

.label scr     = $4000                          // the screen: 1,000 characters
.label ptrs    = $43f8                          // the eight sprite pointers at the end of the screen's kilobyte
.const nobj    = 6                              // actors: the hero and five bullies (the football is separate)
.const maxs    = 24                             // sprites in the picture at once, at most (the multiplexer shares eight real ones out)
.const WORLD   = 1100                           // the playground's width in pixels (the camera stops 320 short of it)

// What an actor is doing (ost)
.const S_IDLE  = 0                              // standing or walking
.const S_SHOVE = 1                              // shoving
.const S_WIND  = 2                              // winding up to charge
.const S_CHARGE = 3                             // charging
.const S_HURT  = 4                              // reeling from a knock
.const S_FLOOR = 5                              // on the floor
.const S_SHOCK = 6                              // taken aback
.const S_LAUGH = 7                              // laughing
.const S_FLEE  = 8                              // running away (also: not in this scene)
.const S_DUCK  = 9                              // ducking
.const S_BLOCK = 10                             // blocking
.const S_TALK  = 11                             // saying something clever
.const S_CHEER = 12                             // cheering

// Sound effects, by name (see sfx in music.asm)
        .const sfx_shove = 0
        .const sfx_hit = 1
        .const sfx_wit = 2
        .const sfx_say = 3
        .const sfx_crash = 4
        .const sfx_down = 5
        .const sfx_up  = 6
        .const sfx_tick = 7
        .const sfx_bell = 8
        .const sfx_lurch = 9
        .const sfx_thund = 10
        .const sfx_splsh = 11
        .const sfx_chalk = 12

// Sprite pictures by number. The video chip finds picture n at $4000 + 64 * n.
// (These and the numbers after them come from ../generators/gen.py, along with the pictures themselves.)
        .const spr_ball1 = 175                  // the football, two frames
        .const spr_ball2 = 176
        .const spr_kid0 = 177                   // a pupil in the crowd: standing, and with both arms up
        .const spr_kid1 = 178
        .const spr_wheel0 = 179                 // the bus's wheel, two frames
        .const spr_wheel1 = 180
        .const spr_dash = 181                   // a dash of the road's white line
        .const spr_splash0 = 182                // a splash, two frames
        .const spr_splash1 = 183
        .const spr_sir_backt = 184              // Sir: writing on the board (top and bottom halves)...
        .const spr_sir_backb = 185
        .const spr_sir_turnt = 186              // ...turning round...
        .const spr_sir_turnb = 187
        .const spr_sir_glaret = 188             // ...and glaring at the class
        .const spr_sir_glareb = 189
        .const spr_chalk = 190                  // his chalk, on the end of its holder
        .const spr_pellet = 191                 // an ink pellet
        .const spr_tray = 16                    // a dinner tray
        .const spr_cust = 17                    // a dollop of custard
        .const spr_bub0 = 18                    // speech bubbles: OI! DUH ER? HA! OW!
        .const spr_bub1 = 19
        .const spr_bub2 = 20
        .const spr_bub3 = 21
        .const spr_bub4 = 22
        .const spr_bigH = 23                    // the big letters of the title
        .const spr_bigA = 24
        .const spr_bigM = 25
        .const spr_bigC = 26
        .const spr_bigO = 27
        .const splat   = 180                    // first of the three characters that draw a splat on the hall floor

// The playground's sky (see irqsk2 and the table "grad")
        .const grad0   = 72                     // the raster lines where that gradient starts...
        .const grad1   = 91                     // ...and where it has finished
