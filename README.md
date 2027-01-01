# Sodium64+

**Super Nintendo emulation on real Nintendo 64 hardware. Built for accuracy, optimized for speed.**

**[Download the latest build](https://github.com/ironangelo/Sodium64-Plus/releases/latest/download/sodium64.zip)** · [Flashcart setup](#getting-started) · [Tested games](#tested-games-and-performance) · [Report a game test](https://github.com/ironangelo/Sodium64-Plus/issues/new?template=game_report.yml) · [Roadmap](docs/ROADMAP.md)

[![Build and Validate](https://github.com/ironangelo/Sodium64-Plus/actions/workflows/autobuild.yml/badge.svg?branch=master)](https://github.com/ironangelo/Sodium64-Plus/actions/workflows/autobuild.yml)

## A more faithful SNES experience

Sodium64+ uses one set of emulation rules for every game. There are no quality presets to tune. Frame skipping is disabled, the SPC700 sound processor runs at full speed and the audio DSP stays active. Demanding scenes can still take more than one TV refresh to draw.

- **Graphics.** Improved sprite, layer and color handling restores the dark bedroom and rain in *A Link to the Past*, Cranky's platform in *Donkey Kong Country* and the shaft lighting in *Super Metroid*.
- **Mode 7.** The renderer calculates perspective line by line for the roads in *F-Zero* and *Super Mario Kart* and the terrain in *Pilotwings*. Kart also shows the lower course map and rear view.
- **CPU and timing.** More accurate interrupt handling and instruction cycle accounting restore a previously corrupted scene in *Super Ghouls 'n Ghosts* and help timing-sensitive effects. More efficient CPU instruction handling and graphics transfers leave more time for each frame. The opening circle in *Super Mario World* runs more smoothly.
- **Color math and sound.** Improved layer blending and window behavior restore sampled effects in *The Magical Quest Starring Mickey Mouse* and the player-selection brightness in *Donkey Kong Country*. The *Mega Man X* intro also benefits from the timing and graphics corrections. DSP voice feedback fixes the disappearing music in the tested *The Lion King* sequence. Improved NTSC synchronization keeps audio and video in step.

## Tested games and performance

These are **measurements on an original NTSC Nintendo 64** with an Expansion Pak and SummerCart64. Each route uses reproducible controller inputs. Frame skipping is off and the audio processors remain active at full rate.

| Game | Gameplay route | FPS | Repeated frames | Timing build |
| --- | --- | ---: | ---: | --- |
| Super Mario World | Yoshi's Island 2 | **60.10** | 0 | [#122][cadence] |
| Donkey Kong Country | Jungle Hijinxs | **60.06** | 0 | [#122][cadence] |
| The Legend of Zelda: A Link to the Past | Leaving Link's house into the storm | **60.11** | 0 | [#122][cadence] |
| Super Metroid | Vertical shaft beyond the blue floor hatch | **60.02** | 0 | [#122][cadence] |
| Super Mario Kart | Mario Circuit 1, single-player race | **60.08** | 0 | [#123][latest-validation] |
| F-Zero | Mute City I race | **60.06** | 0 | [#123][latest-validation] |
| Pilotwings | Early flight | **60.00** | 0 | [#123][latest-validation] |

The #123 performance measurements use native diagnostic builds derived from the released candidate, not direct retail-binary measurements. The four #123 intervals (including the *Pilotwings* title at 60.09 FPS) delivered 1,830 presentations without repeats. Earlier #122 control results remain historical. These are sampled intervals, not guarantees for all scenes or complete games.

### Sampled visual and audio evidence

| Game | Visual accuracy or verified result | Audio accuracy | Evidence |
| --- | --- | --- | --- |
| Mega Man X | 100% exact RGB555 (16 sampled intro frames) | Not measured | [#123][latest-validation] |
| Donkey Kong Country | 6 intro/menu anchors verified; player-selector brightness corrected | Not measured | [#123][latest-validation] |
| Super Ghouls 'n Ghosts | Corrupt stage flash corrected at native anchor; 6 anchors checked | Not measured | [#123][latest-validation] |
| The Magical Quest Starring Mickey Mouse | Corrected layer addition matches same-state expected image (1 frame) | Not measured | [#123][latest-validation] |
| The Lion King | Not measured | Music voices persist (7 numeric DSP checkpoints); waveform not scored | [#123][latest-validation] |
| Super Metroid | 100% exact RGB555 (4 frames, earlier revision) | Not measured | [#103][103] |
| Super Mario Kart | 100% exact RGB555 (4 race frames, established alignment) | Not measured | [#115][visual-method] |
| F-Zero | 96.87% exact RGB555 (1 earlier race frame) | Not measured | [#115][visual-method] |

[103]: https://github.com/ironangelo/Sodium64-Plus/pull/103
[cadence]: docs/HARDWARE_RESULTS.md#control-games-after-the-mode-7-update
[latest-validation]: docs/HARDWARE_RESULTS.md#fidelity-and-frame-pacing-on-123
[visual-method]: docs/HARDWARE_RESULTS.md#gameplay-routes-and-independent-accuracy-checks

**Visual percentages apply only to the explicitly counted frames.** Exact same-state rendering checks, historical regression anchors and independent reference comparisons are distinct forms of evidence. No overall visual or audio accuracy score is inferred. Audio percentages require a synchronized independent SNES sample reference.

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

- This emulator is experimental. Complex Mode 7 scenes, color math, windows and timing-sensitive effects can still show errors. Earlier *F-Zero* reference captures diverged in trajectory; the #123 tested interval had no repeated presentations. Other scenes remain unverified and can still slow down. Known follow-ups include DKC cave exits and Cranky's text, All-Stars map/lava and audio symptoms, and an alternate Mega Man X flash. The intermittent All-Stars black screen was not reproduced and is not claimed fixed.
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
