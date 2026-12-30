// HamCom for the Commodore 64 - game/variables.asm - zero page and the work area. Part of hamcom.asm.

// =================================================================================================
// Variables in zero page
//
// Zero page is the first 256 bytes of memory. Instructions that use it are a byte shorter and a
// cycle quicker, and only zero page can hold the pointers for (pointer),y addressing. BASIC and the
// KERNAL keep their own variables here, but both are switched off, so all of it from $02 up is ours.
//
// The block is "virtual": it gives the names their addresses but puts nothing in the program file.
// start sets every one of them to zero.
// =================================================================================================

        * = $02 "Zero page" virtual

// The interrupt chain and the sprite multiplexer
irqv:           .word 0                         // the raster interrupt handler that is next to run
frame:          .byte 0                         // frames counted since the main loop last looked (irqc counts, main waits and clears)
ready:          .byte 0                         // set when the spare sprite buffer holds a complete new list
cur:            .byte 0                         // sprite buffer on show: 0 or maxs
bak:            .byte 0                         // the spare one, being filled: maxs or 0
muxk:           .byte 0                         // multiplexer: sprites put on screen so far this frame
gdone:          .byte 0                         // (not used)
t0:             .byte 0                         // four scratch bytes for the main program
t1:             .byte 0
t2:             .byte 0
t3:             .byte 0
irqa:           .byte 0                         // the interrupt keeps A here
ptr:            .word 0                         // scratch pointers for the main program
mp:             .word 0

// The playground's scrolling
camg:           .word 0                         // ground camera, pixels
gc:             .byte 0                         // the map column now at the left of the ground...
sch:            .byte 0                         // ...of the school...
kc:             .byte 0                         // ...and of the clouds
gfin:           .byte 0                         // fine scroll for the ground, as a $d016 value...
sfin:           .byte 0                         // ...for the school...
kfin:           .byte 0                         // ...and for the clouds
gfl:            .byte 0                         // (not used)
sfl:            .byte 0                         // (not used)
clouds:         .word 0                         // how far the clouds have drifted, in pixels
rip:            .byte 0                         // ripple frames left
ripon:          .byte 0                         // the ripple's table is in use (see ripple)

// Joystick, chance and the state of play
joy:            .byte 0                         // joystick now: bit 0 up, 1 down, 2 left, 3 right, 4 fire (1 = pressed)
joyp:           .byte 0                         // as it was a trip ago
joye:           .byte 0                         // what has just been pressed: set in joy and not in joyp
rnd:            .byte 0                         // random number generator (a shift register)
ticks:          .byte 0                         // trips of the main loop: the game's clock
scene:          .byte 0                         // 0 title, 1 playing, 2 scene won, 3 knocked out, 4 report, 5 honours board, 6 end of term
timer:          .byte 0                         // counts trips within a scene (what it measures depends on the scene)
nraw:           .byte 0                         // sprites in this frame's list...
nlast:          .byte 0                         // ...and in the last one

// The hero and the fight
grit:           .byte 0                         // Grit: what he can take, 0-8. At nought he goes down
wit:            .byte 0                         // Wit: clever remarks in hand, 0-3
plast:          .byte 0                         // plasters left: each buys one more go when he is knocked down
inv:            .byte 0                         // trips for which nothing can hurt him (he flickers)
fh:             .byte 0                         // how long fire has been held
used:           .byte 0                         // this press of fire has been spent (on a block or a remark): no shove when it is let go
wag:            .byte 0                         // waggles of the joystick since he went down
count:          .byte 0                         // the count over him, 0-10
ctm:            .byte 0                         // trips since the count last went up
brav:           .byte 0                         // Bravado: the gang's nerve. At nought they run
day:            .byte 0                         // 0 Monday ... 4 Friday
adx:            .byte 0                         // how far the hero is from the bully being moved: across...
sdx:            .byte 0                         // ...1 if he is to the left...
ady:            .byte 0                         // ...up or down...
sdy:            .byte 0                         // ...1 if he is above
atk:            .byte 0                         // trips left of the attack in progress (the other bullies wait their turn)
bubx:           .byte 0                         // object that is speaking
bubt:           .byte 0                         // trips left for the speech bubble on show (0 = none)
bubp:           .byte 0                         // its picture
bub2:           .byte 0                         // a second speaker, for an answer
hudd:           .byte 0                         // the score panel needs redrawing
ballx:          .word 0                         // the football: x (16 bits)...
bally:          .byte 0                         // ...y on the screen...
ballv:          .byte 0                         // ...speed (0 = at rest)...
balld:          .byte 0                         // ...and how long it stays dangerous
crowd:          .byte 0                         // (set when a scene is won, but nothing reads it)

// Music and sound (see "Music and sound effects")
m_on:           .byte 0                         // 0 = music off
m_sec:          .byte 0                         // the section being played
m_tempo:        .byte 0                         // frames to a step
m_tick:         .byte 0                         // frames left of this step
m_style:        .byte 0                         // 0 rock, 1 ballad, 2 mock opera, 3 waltz
m_lp:           .word 0                         // where we are in the melody...
m_cp:           .word 0                         // ...and in the chords
m_len:          .byte 0                         // steps left of the lead note
m_bar:          .byte 0                         // the step of the bar
m_root:         .byte 0                         // the chord's root note...
m_minor:        .byte 0                         // ...and 1 if it is minor
m_note:         .byte 0                         // (the lead's note number: written, never read)
m_age:          .byte 0                         // frames the lead note has sounded
m_pw:           .byte 0                         // lead pulse width...
m_pd:           .byte 0                         // ...and which way it is sweeping
m_arp:          .byte 0                         // which note of the arpeggio is next
m_acnt:         .byte 0                         // (not used)
m_drum:         .byte 0                         // 0 none 1 kick 2 snare
m_dt:           .byte 0                         // frames since the beat
m_bn:           .byte 0                         // the bass note
m_fl:           .byte 0                         // the lead's frequency, low...
m_fh:           .byte 0                         // ...and high
m_flt:          .byte 0                         // filter sweep counter
sfxw:           .byte 0                         // sound effect: waveform...
sfxf:           .byte 0                         // ...pitch now...
sfxd:           .byte 0                         // ...slide per frame...
sfxt:           .byte 0                         // ...and frames left (0 = none sounding)
speak:          .byte 0                         // the title's voice is speaking
sptr:           .word 0                         // the next byte of speech
snib:           .byte 0                         // which half of the byte is next
sbyt:           .byte 0                         // the byte being spoken

// The stage, and things particular to one stage or another
stage:          .byte 0                         // 0 playground, 1 lower deck, 2 top deck, 3 bus stop, 4 classroom, 5 dinner hall, 6 paper
pick:           .byte 0                         // the stage chosen on the title's menu: where the game starts
wmax:           .word 0                         // how far right an actor can go (pixels)
wfl:            .byte 0                         // (not used)
lean:           .byte 0                         // 0-16, 8 = upright
leans:          .byte 0                         // (not used)
lurt:           .byte 0                         // frames to the next corner
lurn:           .byte 0                         // frames of cornering left
lurd:           .byte 0                         // which way the bus is cornering
spos:           .byte 0                         // bus: how far the view outside has scrolled. Bus stop: how far the rain has fallen
grb:            .byte 0                         // the floor's two colours: $d021...
grm:            .byte 0                         // ...and $d022
dash:           .byte 0                         // lower deck: where the road's white line has got to
qsec:           .byte 0                         // seconds until the bus
qfrm:           .byte 0                         // frames of the present second
qout:           .byte 0                         // frames spent out of the queue
flash:          .byte 0                         // lightning
storm:          .byte 0                         // frames until the next flash
busx:           .byte 0                         // left edge of the double-decker, double pixels
cset:           .byte 0                         // which of two character sets is on show
pend:           .byte 0                         // a finished bus step is waiting to be shown
den:            .byte 0                         // $1b picture on, $0b blanked for a scene change
wob:            .byte 0                         // sideways shift of a fixed room
teach:          .byte 0                         // Sir: 0 at the board, 1 turning, 2 watching
teacht:         .byte 0                         // trips before Sir does something else
teachx:         .byte 0                         // where Sir is standing
glare:          .byte 0                         // how far down the room his glare has spread
lphase:         .byte 0                         // 0 writing, 1 answering, 2 result
ltime:          .byte 0                         // answering: time left
wpos:           .byte 0                         // character being chalked
wsub:           .byte 0                         // which stroke of that character
right_:         .byte 0                         // which mat is correct
matsel:         .byte 0                         // the mat the hero is standing on
qnum:           .byte 0                         // the question to ask next
pact:           .byte 0,0                       // pellets: 0 none, 1 flying, 2 ducked under
pelx:           .byte 0,0                       // half pixels
pely:           .byte 0,0                       // y
pdir:           .byte 0,0                       // direction
powner:         .byte 0,0                       // who threw it
tray:           .byte 0                         // dinner hall: 1 while he is carrying a dinner
served:         .byte 0                         // dinners delivered
slip:           .byte 0                         // trips of skidding left
plife:          .byte 0,0                       // how much further each missile will fly before it drops
busc:           .byte 0                         // and the last column it was drawn at
segi:           .byte 0                         // which split range the beam has reached
segrdy:         .byte 0                         // a complete new plan is waiting
anyf:           .byte 0                         // this frame has hi-res or double-size sprites
slowf:          .byte 0                         // the sprite masks must be worked out the long way this frame
qx:             .byte 0                         // an actor's screen x, worked out once for all its sprites
qf:             .byte 0                         // ...its ninth bit and flags...
qc:             .byte 0                         // ...and its colour
mdone:          .byte 0                         // the music has finished for this frame
in78:           .byte 0                         // which scene's characters are in the second set
                .errorif * > $ff, "zero page full"

// =================================================================================================
// The work area
//
// With the KERNAL gone, the 1,000 bytes of the old text screen at $0400 are spare. The game keeps
// its sprite lists and other bulky workspace here. (The block is "virtual": it defines addresses
// and takes up no room in the program file. start clears it.)
// =================================================================================================

        * = $0480 "Work area (in the old text screen)" virtual  // from here on these are only addresses: nothing is stored in the file
riptab:         .fill 66, 0                     // the ripple: a $d016 value for each raster line of the school, and a few to spare
rx:             .fill maxs, 0                   // the raw sprite list made by build: x (low eight bits)...
ry:             .fill maxs, 0                   // ...y...
rptr:           .fill maxs, 0                   // ...picture...
rcol:           .fill maxs, 0                   // ...colour...
rflg:           .fill maxs, 0                   // ...and flags (bit 0: ninth bit of x, bit 1: hi-res, bit 2: double size)
ord:            .fill maxs, 0                   // the order to draw them in, kept sorted from frame to frame
sx:             .fill maxs*2, 0                 // the two sorted buffers, maxs entries each: x...
sy:             .fill maxs*2, 0                 // ...y...
sptrs:          .fill maxs*2, 0                 // ...picture...
scol:           .fill maxs*2, 0                 // ...colour...
sflg:           .fill maxs*2, 0                 // (not used)
send:           .fill maxs*2, 0                 // ...the raster line on which the sprite's hardware slot is wanted again...
smsb:           .fill maxs*2, 0                 // ...and whole register values for $d010...
smc:            .fill maxs*2, 0                 // ...$d01c...
sxe:            .fill maxs*2, 0                 // ...and $d01d/$d017 as they must stand once this entry is on screen
scnt:           .fill maxs*2, 0                 // number of entries (first byte of each buffer's 24)
segn:           .byte 0                         // the split plan in use...
segs:           .fill 4, 0                      // first line of each range
sege:           .fill 4, 0                      // line after its last
classm:         .byte 0                         // $80 in a room that does not bend
sh_n:           .byte 0                         // ...and the next one, built by the main loop
sh_s:           .fill 4, 0
sh_e:           .fill 4, 0
sh_cm:          .byte 0
sh_a:           .word 0                         // address of the per-line "shift" table
sh_c:           .word 0                         // address of the per-line colour table
sh_op:          .byte 0                         // the register the shift goes to ($16 or $22)
dirt:           .fill 2, 0                      // a sprite buffer still holds hi-res/double-size masks
hits:           .byte 0                         // knocks taken in this scene, for the report
crowdn:         .byte 0                         // how many pupils are behind him now
grade:          .byte 0                         // the day's grade on the report, 0 = A
cstage:         .byte 0                         // the stage the report on show is for
hmode:          .byte 0                         // honours board: 0 shown from the title, 1 after a game
hrow:           .byte 0                         // which entry of the board is being edited ($ff: none)
hcol:           .byte 0                         // which initial is being chosen
demo:           .byte 0                         // 1 while a demo plays
dcnt:           .byte 0                         // demo: trips left on the present joystick position
dval:           .byte 0                         // demo: the present joystick position
dptr:           .word 0                         // demo: where we are in the recording
idle:           .byte 0                         // title: how long the joystick has been left alone
attn:           .byte 0                         // title: counts the attractions shown, to alternate board and demo
quietf:         .byte 0                         // set when coming back to the title from the board or a demo
tmpa:           .byte 0
tmpb:           .byte 0
                .errorif * > $0800, "out of room here"
