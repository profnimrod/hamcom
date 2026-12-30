# HamCom

**A school week at Hamble Comprehensive** — a game for the Commodore 64, begun in 1984 and finished rather later.

<p align="center">
  <img src="docs/screenshots/loading-screen.png" width="384" alt="The loading screen: the HamCom logo over the hero and the gang, with stripes in the border">
  <img src="docs/screenshots/title.png" width="384" alt="The title screen: the school, the hero and four jeering bullies">
</p>

The hero — tall, blond and too clever by half — meets a different gang in every scene of the school day. He gets hurt. He never backs down.

This repository holds the game ready to run, and its complete source for Kick Assembler, commented throughout, for anyone who wants to see how it is written.

| | | |
|:---:|:---:|:---:|
| ![The classroom](docs/screenshots/classroom.png) | ![The playground](docs/screenshots/playground.png) | ![The dinner hall](docs/screenshots/dinner-hall.png) |
| **Classroom** — stand on the right answer, duck the pellets, and don't let Sir see you move | **Playground** — the whole gang, a row of dustbins and a football | **Dinner hall** — three dinners to carry, and custard in the air |
| ![The bus stop](docs/screenshots/bus-stop.png) | ![The lower deck](docs/screenshots/lower-deck.png) | ![The top deck](docs/screenshots/top-deck.png) |
| **Bus stop** — keep your place in the queue until the 64 arrives | **Lower deck** — hold a pole when the bus corners | **Top deck** — Baz, and the back seat |

There is a school report after each part of the day, and after five days it is the end of term.

<p align="center">
  <img src="docs/screenshots/school-report.png" width="384" alt="The school report: day, subject, knocks taken, plasters left, marks and a grade">
</p>

## Contents

- [Running the game](#running-the-game)
- [How to play](#how-to-play)
- [Building from source with Kick Assembler](#building-from-source-with-kick-assembler)
- [How the source was checked](#how-the-source-was-checked)
- [Finding your way round the source](#finding-your-way-round-the-source)
- [Credits and licence](#credits-and-licence)

## Running the game

Everything you need is in [`release/`](release):

| File | What it is |
|---|---|
| `HamCom.prg` | The game with its loading screen, as a single program. |
| `HamCom.d64` | A disk image with two programs on it: `HAMCOM` (the same as above) and `HAMCOM QUICK` (no loading screen). |
| `HamCom-quick.prg` | The game without the loading screen. It starts in about two seconds. |

It needs a Commodore 64 — PAL or NTSC, it works out which for itself — and **a joystick in port 2**.

The loading screen lasts about half a minute, in time with its tune. Fire, or any key, skips it.

### In VICE

Use `x64sc`, the accurate C64 emulator that comes with [VICE](https://vice-emu.sourceforge.io/) 3.

1. Start the emulator with the file:

   ```
   x64sc release/HamCom.prg
   ```

   or drag the file onto the emulator's window, or choose **File → Smart attach…**, pick the file and press **Autostart**. `HamCom.d64` works the same way and starts the first program on the disk.

2. Set up the joystick: in the settings, under **Input devices → Joystick**, give port 2 your controller or a set of keys (the numeric keypad, for instance). If the hero will not move, the joystick is probably in port 1: **Alt+J** swaps the two ports.

To use the disk image the way a real disk is used, attach it to drive 8 and type:

```
LOAD"*",8,1
RUN
```

`LOAD"HAMCOM QUICK",8,1` loads the version without the loading screen.

### On the Commodore 64 Ultimate

1. Copy `HamCom.prg` or `HamCom.d64` to a USB stick (FAT32 or exFAT) and plug it into one of the computer's USB storage ports.
2. Open the Ultimate menu: push the Multi Function Switch, on the right-hand side of the computer, up briefly — or hold the **C=** key and tap **RESTORE**.
3. Choose **FILE BROWSER** and go into the USB drive (`USB0`). Move to the file with the cursor keys and press **RETURN** for the list of things that can be done with it.
4. For `HamCom.prg`, choose the action that runs it (**Run**). The program is put straight into memory and started.
5. For `HamCom.d64`, choose the action that mounts the disk and runs it (**Run Disk**, or **Mount & Run** on some firmware). Or just mount it, leave the menu with **RUN/STOP**, and type `LOAD"*",8,1` and `RUN` as above: the built-in drive behaves like a real 1541, so allow a minute or two for the load.
6. Plug the joystick into control port 2.

The same steps work on an Ultimate 64 board and, with its own button for the menu, on a 1541 Ultimate-II+ cartridge in an original C64.

### On an original C64

Put `HamCom.prg` or `HamCom.d64` on whatever you load from — an SD2IEC, a Pi1541, a real disk — load it as you would any program, and `RUN`.

### What has been tested

The game and its loading screen were developed and tested in VICE 3.7 (`x64sc`), with PAL and with NTSC settings, by starting the programs directly.

Not yet tried: loading from the disk image, an original C64, and the Commodore 64 Ultimate. If you try any of them, a report of how it went is very welcome.

## How to play

Each scene has a gang with a stock of **Bravado**. Wear it down to nothing and they run. Your own stock is **Grit**: every knock costs some, and at nothing you go down.

| Joystick | What the hero does |
|---|---|
| Left, right, up, down | Walks |
| Fire, tapped | Shoves whoever is in front of him |
| Fire held + down | Ducks |
| Fire held + back (away from the way he faces) | Blocks |
| Fire held + up | A witty comeback: costs a point of Wit, strikes the nearest bully dumb, and shakes the scenery |
| Fire held + forward | Kicks the football (playground) |
| Fire held, on its own | Stands firm — and on the bus, holds on to a pole |
| Waggle | Gets him up when he is down, if there is a plaster left |

The panel at the top shows Grit, **Wit** (earned by ducking, blocking and sidestepping; three at most), the gang's Bravado, your **marks**, and your **plasters** — three, each good for getting up once.

On the title screen, left and right choose the scene to start from, and fire starts. A full day runs classroom, playground, dinner hall, bus stop, then both decks of the bus home.

- **Classroom.** Sir chalks up a question and three answers. Be standing on the mat with the right letter when the chalk line runs out. The back row flick ink pellets whenever his back is turned; shove anyone while he is watching and it is a detention.
- **Playground.** The football floors the first bully it meets, and a bully who charges into a dustbin, or into a friend, loses heart quickly.
- **Dinner hall.** Carry three dinners from the hatch to the table. The tray will stop a dollop of custard, at the cost of the dinner. Custard that misses stays on the floor, and it is slippery for everybody.
- **Bus stop.** Hold your place in the queue for 45 seconds, in the rain, with the gang pushing in.
- **The bus.** Hold on to a pole when the bus takes a corner, or be thrown. Upstairs is Baz.

Leave the title screen alone for a while and the game shows its honours board and plays a demonstration.

## Building from source with Kick Assembler

You need:

- **Java**, to run Kick Assembler.
- **Kick Assembler 5**, from <https://www.theweb.dk/KickAssembler/>. Unzip it anywhere; the file you want is `KickAss.jar`.
- **Python 3**, for `build.py`, which packs the game after it has been assembled.

Then, in this folder:

```
python3 build.py --kickass /path/to/KickAss.jar
```

(On Windows: `py build.py --kickass C:\path\to\KickAss.jar`.)

That assembles the game, the loading screen and the plain start-up, packs them, and leaves three files in `build/`:

| File | What it is |
|---|---|
| `HamCom.prg` | The game with its loading screen. |
| `hamcom-quick.prg` | The game with the plain start-up. |
| `hamcom-raw.prg` | The game exactly as it sits in memory, `$0801`–`$fa15`. Too big to load as it stands; the other two are this, packed. |

It also says whether each one is, byte for byte, the release in `release/`.

To assemble one program by hand, run Kick Assembler inside that program's folder, so that it finds the files it imports:

```
cd game
java -jar /path/to/KickAss.jar hamcom.asm
```

This makes `game/hamcom.prg`, the unpacked game (the same thing as `hamcom-raw.prg`). Add `-showmem` for a map of what went where, or `-vicesymbols` for a label file that VICE's monitor can read. `loader/` and `quick/` import packed files that `build.py` makes, so run that once before assembling either of them by hand.

There is also a way to build without Java:

```
python3 build.py --mini
```

uses `tools/minikick.py`, a small assembler in Python that understands the part of Kick Assembler's syntax these sources use, and nothing more.

## How the source was checked

The game was developed and tested with a different assembler (64tass). The source here is that source converted to Kick Assembler syntax, cut into files by subject, and commented.

A conversion can go wrong quietly, so the result is compared with the tested release rather than trusted:

- `build.py --mini` assembles everything with `minikick.py`, which was written separately from the conversion and follows Kick Assembler's own rules where they affect the bytes: when zero-page addressing is chosen, and how labels inside loops, macros and blocks are scoped. All three programs come out identical to the release.
- **Kick Assembler itself has, so far, only been run on small test files of the constructs used here — not on the complete source.** If `build.py --kickass` stops with an error or reports a difference, that is a fault in the conversion, not in your set-up. When the bytes differ it tells you the first addresses that do, and `listing/hamcom-listing.txt` shows which lines those belong to. Please open an issue.

The sources avoid anything Kick Assembler's manual leaves open: every `.const` is defined before it is used, and the three labels inside the loader's `.pseudopc` block that are needed outside it are written with `@`.

## Finding your way round the source

| Folder | What it is |
|---|---|
| [`game/`](game) | The game. Start with [`hamcom.asm`](game/hamcom.asm): it has the overview, the list of files and the memory map. |
| [`loader/`](loader) | The loading screen: picture, heavy rock tune, stripes in the border, and the game unpacking behind them in time with the music. [`loader.asm`](loader/loader.asm) is the start-up and unpacker; [`ldblock.asm`](loader/ldblock.asm) is the interrupts, the lights and the music player. |
| [`quick/`](quick) | The plain start-up: a self-unpacking program with no loading screen. |
| [`listing/`](listing) | `hamcom-listing.txt`: every line of all three programs with its address and the bytes it makes. |
| [`tools/`](tools) | `lz.py`, the packer; `minikick.py`, the checking assembler; `listing.py`, which makes the listing. |
| [`generators/`](generators) | The Python programs that drew the graphics, wrote the tunes and made the tables. |
| [`release/`](release) | The game, ready to run. |
| `build.py` | Builds everything. |

About 9,800 lines of source in 33 files; more than a third of the lines carry a comment. Every routine has a heading that says what it does and what it expects, and no stretch of more than seven instructions goes by without a note.

Some things worth a look:

- **A scroll and a colour for every raster line** — the leaning bus, the dusk sky, the classroom wall under Sir's glare, the wobbling dinner hall: [`scenery.asm`](game/scenery.asm) (`mksegs`) and [`interrupts.asm`](game/interrupts.asm) (`irqseg`).
- **A sprite multiplexer**, 24 sprites from the machine's 8, kept sorted from frame to frame: [`sprites.asm`](game/sprites.asm) and `muxirq` in `interrupts.asm`.
- **Three scroll speeds on one text screen**: [`playground.asm`](game/playground.asm).
- **Sprites in the bottom border**: `irqc` in `interrupts.asm`, and `border` at the end of `hamcom.asm`.
- **Speech** through the volume register: [`speech.asm`](game/speech.asm).
- **Music** from a melody and a list of chords, with the driver adding arpeggios, bass and drums: [`music.asm`](game/music.asm).
- **Memory under the I/O chips and the ROMs**: `bankcp` in [`classroom.asm`](game/classroom.asm), and the memory map at the end of `hamcom.asm`.
- **PAL and NTSC** in one program: [`main.asm`](game/main.asm) and [`ntsc.asm`](game/ntsc.asm).
- **A demo that is a real game** played by a recording of the joystick: [`demo.asm`](game/demo.asm).

In the loading screen: the border stripes are driven by the bits of the packed game itself (`nmi` in `ldblock.asm`); the unpacker is held back so that the progress bar fills exactly as the tune ends (`pace` in `loader.asm`); and the last second — a school bell, and half the game unpacked on top of the picture — is `phase2`.

### The tools

- `tools/lz.py` — the packer. The format is three lines long and is described at the top of [`quick/quick.asm`](quick/quick.asm), next to its unpacker.
- `tools/minikick.py` — the checking assembler. Not a replacement for Kick Assembler: anything outside the subset used here is an error.
- `tools/listing.py` — makes the listing: `python3 tools/listing.py game/hamcom.asm`.
- `generators/` — `gen.py` draws every character, sprite and map and writes the game's tunes, from the browser prototype `browser-demo.html` and the recording `ham.wav`; `mkpic.py` draws the loading picture (it needs numpy and Pillow); `mktune.py` holds the loading tune, "Detention Riot", in note names. They are as they were during development and write their tables in 64tass syntax (`data.inc`, `glint.inc`, `tune.inc`); the numbers are the ones in `game/data.asm`, `game/constants.asm`, `loader/glint.asm` and `loader/tune.asm`. Run from its own folder, `gen.py` remakes every file in `game/data/` except `demo0.bin` and `demo1.bin`, which are the recorded joystick moves of the two demos.

## Credits and licence

Game idea and design: profnimrod, who started it at Hamble Comprehensive in 1984.

Licence: none has been chosen yet. Until one is added here, you are welcome to read the source, but the usual copyright rules apply.

[Kick Assembler](https://www.theweb.dk/KickAssembler/) is by Mads Nielsen. [VICE](https://vice-emu.sourceforge.io/) is by the VICE team.
