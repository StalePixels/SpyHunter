# Spy Hunter Enhancer

A mod for the ZX Spectrum Next of the Spectrum game Spy Hunter. It runs the game from the original tape image, by the original's rules and at its speed. The vehicles are hardware sprites with no colour clash, the road is on Layer 2 in new colours, both move on every frame, and the AY chip plays the effects. Its start-up is that of [SPO/OGE](https://github.com/StalePixels/SPOOGE).

<img src="docs/screenshots/1-weapons-van.png" width="256" height="192" alt="The car behind the van, with its ramps down"> <img src="docs/screenshots/2-crash.png" width="256" height="192" alt="A crash at the side of a divided road"> <img src="docs/screenshots/3-road.png" width="256" height="192" alt="The car and another vehicle on the road between the trees">

## Get the game

The game is on SPUN, the Next's package manager: [Spy Hunter Enhancer](https://spun.nextbestnetwork.com/catalogue/3n7f10). On a Next with SPUN:

```
.spun get 3n7f10
```

Or download the [zip](https://spun.nextbestnetwork.com/catalogue/3n7f10/download) and copy its files to a folder on the SD card. The game's page is [www.stalepixels.com/dev/spooge/spy_hunter](https://www.stalepixels.com/dev/spooge/spy_hunter/).

## Start it

Open `SpyHunter.nex` in the NextZXOS Browser. The first run downloads the original tape image through the Next's WiFi and saves it as `SPYHUNTE.TAP`, beside the NEX. Later runs need no network. You can also put the file there yourself. The program checks its size and its CRC32 at each start, and never writes over a file that is on the card.

The loading screen stays until you press a key.

## Controls

The menu is the original's. 1 to 4 choose the keyboard or a joystick, and 0 goes on.

| Key | Menu |
|---|---|
| 1 | keyboard |
| 2 | AGF and Protek joystick |
| 3 | Kempston and I2L joystick |
| 4 | Interface 2 joystick |
| 0 | go on |

With the keyboard, you then press the keys that you want for left, right, up, down and fire. 1 keeps them, and 0 lets you choose again. N starts a game for a novice, and E for an expert.

In the game, SPACE holds it, and SYMBOL SHIFT goes on.

## Build

You need Docker, with the image `z88dk/z88dk:latest`, git and Python 3.9 or later. After a clone, get the framework:

```
git submodule update --init
```

`make` builds `build/debug/SpyHunter.nex` and `make release` builds `build/release/SpyHunter.nex`. The build does not need the original tape image.

## Licence

The framework in the program, Git Init to Games Hit, is Copyright (c) 2026 Xalior/Stale Pixels, under the [MIT licence](https://github.com/StalePixels/gitinit2gameshit/blob/main/LICENSE).
