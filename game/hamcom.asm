// =================================================================================================
// HamCom - a school week at Hamble Comprehensive
//
// A game for the Commodore 64: PAL or NTSC, joystick in port 2. Source for Kick Assembler 5.
//
// The hero - tall, blond and too clever by half - meets a different gang in every scene of the
// school day: classroom, playground, dinner hall, bus stop, and both decks of the bus home. He
// gets hurt. He never backs down. Shove, block, duck and answer back until the gang's Bravado is
// gone; do it for five days and it is the end of term.
//
// TO BUILD
//   java -jar KickAss.jar hamcom.asm        (in this folder)
// makes hamcom.prg: the game exactly as it sits in memory, $0801 to $fa15. That is too much of the
// machine to load in one piece - it covers the I/O chips and both ROMs - so the build packs it
// behind a small unpacker (../quick) or behind the loading screen (../loader). build.py, one
// folder up, does all of that.
//
// THE FILES, in the order they are assembled
//   constants.asm    numbers with names: sizes, states, sound effects, sprite pictures
//   macros.asm       ham (text), setirq (name the next raster interrupt), region (redraw a strip)
//   variables.asm    zero page, and the work area in the old text screen
//   main.asm         the BASIC line, start-up, the main loop, joystick, random numbers
//   interrupts.asm   the chain of raster interrupts; raster splits; the sprite multiplexer
//   speech.asm       the title's sampled voice
//   playground.asm   three-speed parallax scrolling, the camera, the ripple
//   sprites.asm      from actors to a sorted list of up to 24 sprites
//   title.asm        the title screen and its menu
//   scenes.asm       starting a game, starting a scene
//   scenery.asm      drawing each stage, the plan of raster splits, starting places
//   bus.asm          the bus: the view from its windows, the lean, the corners
//   busstop.asm      the bus stop: rain, lightning, the queue, the number 64 arriving
//   classroom.asm    the classroom: Sir, the blackboard, the quiz, the pellets
//   dinnerhall.asm   the dinner hall: trays, custard, the slippery floor
//   actors.asm       the actors' common ground: places, distances, walking
//   play.asm         a scene in play: the hero's moves, the fight, winning and losing
//   bullies.asm      what a bully does, and the football
//   panel.asm        the crowd, the score panel, the text
//   music.asm        the music driver and the sound effects
//   (this file)      the actors' arrays, then everything from $4000 up: what goes where
//   data.asm         calculated tables: figures, tunes, colours
//   paper.asm, ntsc.asm, demo.asm, paperdata.asm     the code and data under the KERNAL ROM
//   data/*.bin       characters, sprites, maps, speech: made by ../generators/gen.py
//
// THE MACHINE, AS THE GAME ARRANGES IT
//   BASIC and KERNAL ROMs are switched out for good ($01 = $35), so all 64K is RAM apart from
//   the I/O chips at $d000 - and there is RAM under those as well, used as a store (see bankcp).
//   The video chip looks at $4000-$7fff. A full memory map is at the end of this file.
//
// HOW A FRAME GOES
//   The main loop (main.asm) makes one trip per frame: scroll or redraw, move everybody, build
//   the sprite list, redraw the panel. Meanwhile the raster interrupts (interrupts.asm) follow
//   the beam down the screen: buffers swapped at the top, a scroll and a colour for each line
//   that needs one, sprites dealt out again and again by the multiplexer, the bottom border
//   opened for the crowd, and the music played at the very end.
//
// THINGS WORTH A LOOK
//   A scroll and a colour for every raster line: the leaning bus, the dusk sky, the wall
//     under Sir's glare, the wobbling dinner hall ........ scenery.asm (mksegs), interrupts.asm (irqseg)
//   A sprite multiplexer: 24 sprites from 8, kept in order from frame to frame, every register
//     value worked out in advance, the hot loop unrolled ...... sprites.asm, interrupts.asm (muxirq)
//   Three scroll speeds on one text screen, with colour memory left alone ......... playground.asm
//   Sprites in the bottom border ........................ interrupts.asm (irqc), end of this file (border)
//   Speech: four-bit samples through the volume register, on a timer interrupt ........ speech.asm
//   A stage's characters kept in the RAM underneath the I/O chips ........... classroom.asm (bankcp)
//   Shapes redrawn rather than moved: rain, steam, chalk strokes, the bus half a step on
//     ................................................................ busstop.asm, classroom.asm, dinnerhall.asm
//   Music from a melody and a list of chords: the driver adds the arpeggios, bass and drums .. music.asm
//   One game for PAL and NTSC ................................................ main.asm, ntsc.asm
//   A demo that is a real game played by a recording of the joystick .................. demo.asm
//
// HOW IT IS WRITTEN DOWN
//   - A routine's own labels begin with its name: hero_move belongs to hero.
//   - !loop and !skip are Kick Assembler's "multi labels": the same name can be used over and
//     over. "bne !loop-" goes to the nearest !loop above, "beq !skip+" to the nearest !skip below.
//   - A "trip" is one pass of the main loop - normally one frame, so 50 a second.
//   - Code that changes itself is marked "(patched)" or "(written in above)".
//   - Colours are the C64's sixteen: 0 black, 1 white, 2 red, 3 cyan, 4 purple, 5 green, 6 blue,
//     7 yellow, 8 orange, 9 brown, 10 pink, 11 dark grey, 12 grey, 13 light green, 14 light blue,
//     15 light grey.
// =================================================================================================

                .encoding "ascii"               // text in the source is ASCII (the ham macro turns it into the game's own codes)

// Names first: constants, macros, and the variables (addresses only - nothing goes into the file)
#import "constants.asm"
#import "macros.asm"
#import "variables.asm"

// The program, $0801 to $3fff
// -------------------------------------------------------------------------------------------------
#import "main.asm"
#import "interrupts.asm"
#import "speech.asm"
#import "playground.asm"
#import "sprites.asm"
#import "title.asm"
#import "scenes.asm"
#import "scenery.asm"
#import "bus.asm"
#import "busstop.asm"
#import "classroom.asm"
#import "dinnerhall.asm"
#import "actors.asm"
#import "play.asm"
#import "bullies.asm"
#import "panel.asm"
#import "music.asm"

// -------------------------------------------------------------------------------------------------
// The actors' arrays (see actors.asm): one byte each for the hero and five bullies
// -------------------------------------------------------------------------------------------------
oxl:            .fill nobj, 0
oxh:            .fill nobj, 0
oy:             .fill nobj, 0
ofc:            .fill nobj, 0
ost:            .fill nobj, 0
otm:            .fill nobj, 0
ocd:            .fill nobj, 0
ocol:           .fill nobj, 0
omv:            .fill nobj, 0
ohit:           .fill nobj, 0
                .errorif * > $4000, "code too long"

// =================================================================================================
// What goes where
//
//    $0801-$3fff  program
//    $4000-$7fff  everything the video chip looks at (its "bank 1"):
//                 $4000 screen, $43f8 sprite pointers, $4400 and $5000 sprite pictures,
//                 $4700 wall colours, $4800 the main character set, $7000 and $7800 the scenes'
//                 character sets (rewritten when the scene changes)
//    $8000-$cfff  maps, speech, scenery, tables - data the video chip never needs to see
//    $d000-$dfff  character sets for three scenes, in the RAM underneath the I/O chips
//    $e000-$fdff  more data, and the code for the paper screens and demos, under the KERNAL ROM
//
// The binary files in data/ come from ../generators/gen.py, which draws every picture in code.
// =================================================================================================

        * = $4400 "Sprites, second set"
                .import binary "data/sprites2.bin"  // sprite pictures 16-27: tray, custard, speech bubbles, the big letters
                .errorif * > $4700, "out of room here"
        * = $4700 "Wall colours"
wallc:          .fill 104, 7                    // a value for each raster line of a room: wall colours in class, sideways shift in the hall
        * = $4800 "Character set"
                .import binary "data/chars.bin" // characters 0-255 of the playground and title: letters first
        * = $5000 "Sprites"
                .import binary "data/sprites.bin"  // sprite pictures 64 upwards: the hero, the bullies, and everything else
                .errorif * > $7000, "out of room here"
        * = $7000 "Bus stop characters"
                .import binary "data/stopchars.bin"  // the bus stop's characters (a second copy at $7800 shows the bus half a step on)
        * = $8000 "Maps and data"
maps:           .import binary "data/maps.bin"  // the playground: 23 rows of 256 columns
                .align $100
speech:         .import binary "data/speech.bin"  // the title's voice: four-bit samples, two to a byte
speeche:
pad1:           .fill ($100 - (pad1 & $ff)) & $ff, $88  // (fill up to the next page)
scen:           .import binary "data/scenery.bin"  // the view from the bus: eight pages of ready-shifted character shapes
busmap:         .import binary "data/busmap.bin"  // the bus's two decks: two screens of 40 x 23
                .align $80
leantab:        .import binary "data/lean.bin"  // the leaning bus: 17 tables of 128 $d016 values, one for each angle
                .byte 4,4,4,4,4,10,4,4,10,4,10,10,4,10,10,10,8,10,10,8,10,8,8,7,8,7,8,7,7,7,7,7
                .fill 40, 6
                .align $100
rain:           .import binary "data/rain.bin"  // the rain: four strips of 64 bytes
stopmap:        .import binary "data/stopmap.bin"  // the bus stop's screen
ddmap:          .import binary "data/ddmap.bin" // the double-decker that pulls in: 30 columns by 11 rows...
ddchars:        .import binary "data/ddchars.bin"  // ...and its characters drawn half a step further on
#import "data.asm"
sinb:           .byte 0,1,2,3,3,4,4,4,4,4,4,3,3,2,1,0,0,-1,-2,-3,-3,-4,-4,-4,-4,-4,-4,-3,-3,-2,-1,0  // a sine wave of 32 steps, four high...
sins:           .byte 0,0,1,1,1,1,2,2,2,2,1,1,1,1,0,0,0,0,-1,-1,-1,-1,-2,-2,-2,-2,-1,-1,-1,-1,0,0  // ...and one two high

// -------------------------------------------------------------------------------------------------
// border - open the bottom border (called from irqc)
// If the beam is on lines 248-250 and it has not been done yet this frame, switch to 24 rows.
// The chip has already passed the line where a 24-row screen would close its border, and by the
// time it reaches the line where a 25-row screen would, it believes it has 24: the border stays
// open and sprites can be shown below the picture. irqd puts 25 rows back.
// -------------------------------------------------------------------------------------------------
border:         bit bdone                       // done already this frame?
                bmi border_x
                lda $d012                       // too early or too late?
                cmp #248
                bcc border_x
                cmp #251
                bcs border_x
                lda den                         // clear the "25 rows" bit
                and #$f7
                sta $d011
                sec                             // note that it has been done
                ror bdone
border_x:       rts
bdone:          .byte 0                         // top bit set once the border has been opened this frame
                .errorif * > $d000, "out of room here"
                // The RAM underneath the I/O chips: the game can only reach it through bankcp
        * = $d000 "Character sets kept under the I/O area"
bankbus:        .import binary "data/buschars.bin"
bankcls:        .import binary "data/classchars.bin"
bankhal:        .import binary "data/hallchars.bin"
                .errorif * > $df80, "out of room here"
                // Underneath the KERNAL ROM: ordinary memory, now that the ROM is switched out
        * = $e000 "Data and code under the KERNAL ROM"
classcols:      .import binary "data/classcols.bin"  // the classroom: colour for each of its characters...
classmap:       .import binary "data/classmap.bin"  // ...and its screen
quiz:           .import binary "data/quiz.bin"  // sixteen questions, 40 bytes each
hallcols:       .import binary "data/hallcols.bin"  // the dinner hall: colours...
hallmap:        .import binary "data/hallmap.bin"  // ...and screen
steam:          .import binary "data/steam.bin" // the steam over the pans: two strips of 32 bytes that the characters' shapes slide along
#import "paper.asm"
#import "ntsc.asm"
#import "demo.asm"
#import "paperdata.asm"
                .errorif * > $fe00, "out of room here"
