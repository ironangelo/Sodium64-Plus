# Sodium64+

**Super Nintendo emulation on real Nintendo 64 hardware. Built for accuracy, optimized for speed.**

**[Download the latest build](https://github.com/ironangelo/Sodium64-Plus/releases/latest/download/sodium64.zip)** · [Flashcart setup](#getting-started) · [Tested games](#tested-games-and-performance) · [Report a game test](https://github.com/ironangelo/Sodium64-Plus/issues/new?template=game_report.yml) · [Roadmap](docs/ROADMAP.md)

[![Build and Validate](https://github.com/ironangelo/Sodium64-Plus/actions/workflows/autobuild.yml/badge.svg?branch=master)](https://github.com/ironangelo/Sodium64-Plus/actions/workflows/autobuild.yml)

## A more faithful SNES experience

Sodium64+ uses one set of emulation rules for every game. There are no quality presets to tune. Frame skipping is disabled, the SPC700 sound processor runs at full speed and the audio DSP stays active. Demanding scenes can still take more than one TV refresh to draw.

- **Graphics.** Improved sprite, layer and color handling restores the dark bedroom and rain in *A Link to the Past*, Cranky's platform in *Donkey Kong Country* and the shaft lighting in *Super Metroid*.
- **Mode 7.** The renderer calculates perspective line by line for the roads in *F-Zero* and *Super Mario Kart* and the terrain in *Pilotwings*. Kart also shows the lower course map and rear view.
- **Speed and sound.** More efficient CPU instruction handling, graphics transfers and audio mixing leave more time for each frame. Improved NTSC synchronization keeps audio and video in step. The opening circle in *Super Mario World* runs more smoothly.

## Tested games and performance

These are **gameplay measurements on an original NTSC Nintendo 64** with an Expansion Pak and SummerCart64. Each route uses a reproducible sequence of controller inputs. The table reports rendered frames per second during the indicated part of play, with **frame skip off and full-rate audio**.

| Game | Gameplay route | Visual / Audio accuracy | FPS | Build |
| --- | --- | --- | ---: | --- |
| Super Mario World | Yoshi's Island 2, running and jumping | Not measured / Not measured | **60.06** | [#107][107] |
| Donkey Kong Country | Jungle Hijinxs | Not measured / Not measured | **60.10** | [#107][107] |
| The Legend of Zelda: A Link to the Past | Leaving Link's house into the storm | Not measured / Not measured | **60.10** | [#107][107] |
| Super Metroid | Vertical shaft beyond the blue floor hatch | 100% (4 frames) / Not measured | **60.00** | [#103][103] |
| Super Mario Kart | Mario Circuit 1, single-player race | 100% (4 frames) / Not measured | **59.78** | [Sprite transfers][rows] |
| F-Zero | Mute City I race | 96.87% (1 frame) / Not measured | **59.44** | [Sprite transfers][rows] |
| Pilotwings | Early flight | Not measured / Not measured | **60.02** | [Sprite transfers][rows] |

[103]: https://github.com/ironangelo/Sodium64-Plus/pull/103
[107]: https://github.com/ironangelo/Sodium64-Plus/pull/107
[rows]: docs/HARDWARE_RESULTS.md#reducing-sprite-transfers-and-mode-7-frame-time

**Visual scores cover only the frames counted in the table.** They measure exact color matches across the full SNES picture. Kart needed a different menu input to start the same single-player race. The F-Zero sample comes before the first turn, where the racing lines diverge. Other unscored routes lack a matching game state or camera position.

Audio accuracy requires a synchronized SNES recording. We checked digital samples and DSP state across Sodium64+ builds. An independent audio comparison is still pending.

These averages cover specific scenes. They can hide brief slowdowns or repeated frames. *Super Metroid* rounds from 59.995 FPS, with 299 new images presented over 300 refreshes. Both new *Pilotwings* runs presented all 400 frames without a repeated refresh. *F-Zero* repeated five times per run, down from 15 in the paired #119 controls. The original #119 measurement recorded 14 repeats. *Super Mario Kart* repeated twice per run. The longer *Pilotwings* route last measured on #106 averaged 47.61 FPS.

See [frame ranges, input sequences, comparisons and limitations](docs/HARDWARE_RESULTS.md#tested-games-and-performance).

## Getting started

You'll need a Nintendo 64, a compatible flashcart or another way to launch N64 ROMs, and your own legally obtained `.sfc` or `.smc` game images. Games are not included. Testing uses 8 MiB of RAM with an Expansion Pak. Other configurations have less coverage.

### Convert a game for your flashcart

1. Install [Python 3](https://www.python.org/downloads/). Download and extract [`sodium64.zip`](https://github.com/ironangelo/Sodium64-Plus/releases/latest/download/sodium64.zip) into an empty folder. It contains `sodium64.z64` and `rom-converter.py`.
2. Back up your games and saves. Put copies of the SNES images in that folder and open a terminal there.
3. Run `py -3 rom-converter.py` on Windows or `python3 rom-converter.py` on Linux or macOS.
4. Copy the resulting `.z64` files from `out/` to your flashcart and launch them like other N64 games.

> [!IMPORTANT]
> Answer **N** if the converter offers to rewrite your inputs as headerless `.smc` files, unless you specifically need that format. Answering **y** replaces the input files. The converter can also overwrite existing outputs with the same name.

### Load games directly from a supported menu

On an EverDrive with external emulator support, copy `sodium64.z64` into `ED64/emu/`, rename it to `smc.v64` and use headerless `.smc` images. The converter can produce these from copies of your games.

Support on other flashcarts, including SummerCart64, depends on the menu and firmware. Use the converted `.z64` files if your menu lacks direct support. The public build works independently of the private test menu.

## Controls

| N64 controller | SNES input |
| --- | --- |
| C-up / C-right / C-down / C-left | X / A / B / Y |
| D-pad | D-pad |
| L / R | L / R |
| A / B | Start / Select |
| Start | Open or close the emulator menu |

Use the D-pad in the menu to toggle the optional FPS counter. The counter alone cannot tell you whether frames are evenly spaced or sound and controls are accurate.

## Compatibility and limitations

- This emulator is experimental. Complex Mode 7 scenes, color math, windows and timing-sensitive effects can still show errors, including intermittent track corruption. The measured *F-Zero* race follows a different trajectory from the SNES reference. The two measured Mode 7 racing routes above and some scenes in *A Link to the Past* still run below native speed. Other demanding scenes can also slow down.
- DSP-1 support is partial. Super FX, Super FX 2 and SA-1 support is planned.
- The public build has no save states. Cartridge SRAM saving depends on your game and flashcart setup. Keep backups.
- PAL and NTSC have different target refresh rates. Most tests use NTSC. Analog audio quality and controller-to-screen latency have limited test coverage.

### Help test Sodium64

[Browse reports](https://github.com/ironangelo/Sodium64-Plus/issues) or [share a game test](https://github.com/ironangelo/Sodium64-Plus/issues/new?template=game_report.yml). Tell us what worked or what went wrong with graphics, sound, input or speed. Include the scene, game revision, hardware, settings and emulator version or download date if known. No FPS measurement is required. Reports are public. Please keep ROMs, cartridge data and private saves out of reports.

## Building from source

Sodium64+ is written in MIPS and RSP assembly and uses the N64's Reality Signal Processor for rendering. Install a compatible [libdragon](https://github.com/DragonMinded/libdragon) toolchain and run `make` in the repository root to build `sodium64.z64`. See the [SDK setup script](scripts/setup_n64_ci.sh), [build workflow](.github/workflows/autobuild.yml) and [production and laboratory builds](docs/RELEASE_BUILDS.md). Profiling and USB test tools stay out of the public download.

## Development direction

The goal is native SNES speed, faithful graphics, synchronized sound and responsive controls across a wider range of games and cartridge hardware. Focused pull requests are welcome. Include a reproducible test or measurements for performance and accuracy claims.

[Road to 1.0](docs/ROAD_TO_1_0.md) · [Roadmap](docs/ROADMAP.md) · [Validation](docs/VALIDATION.md) · [Continuity](https://github.com/ironangelo/Sodium64-Plus/blob/continuity/docs/CONTINUITY.md)

## Credits and license

Sodium64+ is an independent fork of [Sodium64](https://github.com/Hydr8gon/sodium64), originally created by [Hydr8gon](https://github.com/Hydr8gon). The project retains the original copyright notices and is distributed under the [GNU GPL version 3 or later](LICENSE).

Technical references used by the project include [Fullsnes](https://problemkaputt.de/fullsnes.htm), [Anomie's SNES documentation](https://www.romhacking.net/community/548), [6502 tutorials](http://6502.org/tutorials/), and [bsnes](https://github.com/bsnes-emu/bsnes) for DSP-1 reference behavior.
