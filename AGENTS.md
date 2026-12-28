# SpyHunter

A NEX program for the ZX Spectrum Next, written in C for z88dk with zsdcc. It uses
the framework at `lib/gitinit2gameshit` (the `sp_` functions).

## Where to read

- The framework's `README.md`, then `docs/tools.md` and `docs/getting-started.md`.
- One doc per library folder in the framework's `docs/`. Read a folder's doc
  before you call its functions: it gives each function's arguments, the MMU
  slots and registers it changes, the library functions it calls, and where it
  may be linked.

## How this project is built

- `Makefile` is the hand-written build. It includes `banks.mk`.
- `banks.mk` belongs to `sp.py`. Do not edit it; run `sp.py` to change it.
- `src/main.lst` lists the files compiled into main memory. Each bank has
  `src/<bank>/<bank>.lst`. Paths in a `.lst` are relative to the `.lst`.
  A line `@path.lst` takes in another list; `sp.py lib add` writes one for a
  library function with a list of its own (the framework's docs/tools.md).
- `make` builds `build/debug/SpyHunter.nex`. `make release` builds `build/release/SpyHunter.nex`,
  with zsdcc's slower, deeper register allocator search. Each type builds only
  what changed in its own folder: change type without `make clean`.

## Use sp.py, not hand edits

`sp.py` is `lib/gitinit2gameshit/tools/sp.py`. Run it from this directory.

- `sp.py bank add NAME NUMBER` makes a 16K bank and adds it to `banks.mk`.
  `sp.py bank add NAME PAGE --page` makes an 8K page instead.
- `sp.py bank list` shows main memory and the banks, with their files.
- `sp.py lib add FUNCTION BANK` adds a library function, and every library
  function it calls, to a list. `BANK` is a bank name, a bank number, a page
  name, or `main`. Read its warnings: they quote the doc rules about where the
  function may be linked.
- `sp.py core set VERSION` states the core version the project requires, for
  example 3.03.03. A framework folder that needs a newer core stops the build.
- `sp.py check` compiles every framework file.
- `sp.py size` lists the bytes that each bank and page uses and has free, after
  a build. With a bank or page name, or `main`, it lists what is in it.
- `sp.py trk compile SONG.spm --out FILE` compiles a song for the music player,
  the framework's `tracker` folder (`docs/tracker.md`).

Your own `.c` files go in the `.lst` of the bank, or of main memory, where they
belong. Code in a bank runs at 0xC000; call it from main memory with `sp_far16`
or `sp_far16_ptr`. Code in a page runs at 0xC000 too; call it with `sp_far8` or
`sp_far8_ptr` (see the framework's `docs/mem.md`).

## How this game works

The program runs the original's own code from the player's tape, and patches it in
RAM. Our code replaces a routine only where a feature of the Next needs it. This
goes before the general rule in `disk.h` that nothing runs the original's code.

- `src/main.c` reads the tape's two code blocks to RAM and calls the three steps.
- `host_unpack` runs each block's own unpacker, and shows the loading screen.
- `pictures_make` (`src/host/pictures.c`) makes 4-bit sprite tiles from the
  original's pictures, and sets the colours. A clear pixel inside an outline gets a
  dark colour, one outside is transparent. The palette is the colour that the tape
  gives the picture.
- `host_play` waits for a key, writes the patches and starts the game at 60000.
- `src/host/host.asm` is the host, at 0x0000 in place of the ROM. The game does not
  use the ROM.

### Patches

The game moves itself from 0x6000 to 0x5B00 at its start. The table `patches` is
written before that, at the running address plus 0x500. An entry is an address and
the new word.

- **Plotters** (0xBC59, 0xBCCD, 0xBD60, 0xBE26): `plot` adds the picture to a list
  and goes on at 0xBF0C, the original's test of the ground.
- **Screen copy** (0xD30F): in play, Layer 2 and the sprites show the game. For
  menus, `copy_text` turns them off and the original copies to the ULA screen.
- **Sound**: the AY plays the shot, the crash and the sweep from the interrupt. The
  tune at the start is the original's beeper code.
- **Main loop**: the end of a pass draws the changed cells of the road, sends new
  tiles to pattern RAM, waits, and gives the lists to the interrupt.

### Time

The original has no frame timer. There are 20 passes in a second: 2 and 3 frames in
turn at 50 Hz, 3 at 60 Hz. The interrupt moves the sprites and the road between the
last pass and the new one on every frame, so the picture is one pass behind the
rules. The road moves 8 lines at a time in the rules; the interrupt spreads that at
2 lines a pass for each step of speed, as the objects at the roadside move.

The game points SP at its pictures while it draws, so the interrupt has a stack of
its own.

### Road

The original keeps the road in a ring of 24 rows of characters, pixels at 0xE800 and
colours at 0xE500. Layer 2 has the same ring, and NextReg 0x17 scrolls it. The game
clears the two rows that leave at the bottom while they still show, so `road_draw`
leaves them out.

### Pages

| Page | What |
|---|---|
| 10 | 0x4000: the ULA screen, and the game's variables at 0x5B00 |
| 18 to 23 | Layer 2 |
| 32 to 36 | the original program, 0x6000 to 0xFFFF |
| 37 | the host |
| 38, 39, 44 | the start-up only |
| 43 | the road as Layer 2 shows it |
| 48 to 51 | the sprite tiles |

`sp_mmu_slot_map` refuses slot 6. `pictures.c` writes that slot itself.

`tools/map/unpack.py TAPE FOLDER` writes the unpacked blocks for a disassembler.
`test/README.md` has the test.

## The original game

The program reads its graphics and data from the original files on the SD card.

**Nothing of the original goes into git, the NEX or a release zip**: no code, no
data, no picture made from it. `.gitignore` covers the original files and the
finished PNGs. Masks and palettes are tracked.

- `game.cfg` has the original files, their size and CRC32, the server, the
  start-up screen's text and colours, and the place of the loading screen.
  `tools/config.py` checks it and writes `src/config.h`.
- A `.z80` file is unpacked to RAM at start-up, from its `page` in `game.cfg` on.
  A place in it is a place in the unpacked memory, in every table, tool and call.
  `tools/originals.py` gives the tools those bytes.
- `src/spooge.h` has the memory plan, the results and the start-up.
- `src/disk/disk.h` is the interface for the game: load a group of pictures and
  its data, load a palette, find a picture, read any bytes of an original file.
- `gfx/pictures.json` has the tables of the pictures and the data.
  `tools/pack.py` writes `src/disk/pics.h` and `src/disk/regions.h` from it.
  `gfx/README.md` describes the tables, the masks and `tools/masks.py`.
- `spooge.mk` has the build rules for all of these. The `Makefile` includes it.

Do not edit `src/config.h`, `src/disk/pics.h` or `src/disk/regions.h`: `make`
writes them. A change to the tables can change the numbers in them.

The pages `boot` (40) and `disk` (41) run at 0xC000. Main memory calls them with
`sp_far8` and `sp_far8_ptr`, and a request or a file name for them is in main
memory. The start-up runs with interrupts off. `src/boot/net.lst` has the
network functions, and `make` leaves it out when no file has an `nbn_path`.

RAM from page 48 up is the game's. `gfx/pictures.json` gives out the pages that
the original's data and pictures use, and `game.cfg` those of a `.z80`.
`src/spooge.h` has the ones below.
