# Hardware results and development history

[Back to Sodium64+](../README.md) · [Validation methods](VALIDATION.md) · [Roadmap](ROADMAP.md)

This archive preserves measurements and development history through [#123](#fidelity-and-frame-pacing-on-123), including the historical [Mode 7 update](#mode-7-rows-and-textures). The [gameplay table](../README.md#tested-games-and-performance) identifies the build for each result.

## Tested games and performance

### Fidelity and frame pacing on #123

[PR #123](https://github.com/ironangelo/Sodium64-Plus/pull/123) corrects general CPU interrupt handling and cycle accounting (including block transfers), PPU color math/window/backdrop behavior and covered full-add composition, DSP voice feedback, and Mode 7 capture placement. DSP-1 paired status reads preserve their order while avoiding redundant host instructions.

Route-specific diagnostic builds derived from the candidate were run on the original NTSC N64. These figures are not direct retail-binary hardware measurements or whole-game guarantees. The frame ranges described below identify the timing routes; the title window is 100–600.

| USA route | Presentations | Rendered FPS | Repeated VI publications |
| --- | ---: | ---: | ---: |
| Super Mario Kart race | 420 | 60.080 | 0 |
| F-Zero race | 510 | 60.056 | 0 |
| Pilotwings title | 500 | 60.089 | 0 |
| Pilotwings flight | 400 | 60.002 | 0 |

These 1,830 presentations cover the sampled windows with no repeats. The prior flight comparator recorded three repeats; the relative comparison remains unqualified. The longer 47.61 FPS flight measurement on #106 remains historical evidence for a different, longer interval, not the current early-flight result.

| Game | Native diagnostic scope | Limitation |
| --- | --- | --- |
| Super Ghouls 'n Ghosts | Six historical anchors, including the corrupted scenario flash | Not full nominal SNES phase equivalence |
| The Lion King | Seven numeric DSP voice states; music remains active in the tested sequence | Not independent waveform accuracy |
| Mega Man X | Sixteen sampled nominal RGB anchors, including the intro | Alternate flash remains open |
| Donkey Kong Country | Six intro/menu anchors; player selector brightness corrected | Caves and Cranky's text remain open |
| The Magical Quest Starring Mickey Mouse | Corrected same-state expected image at frame 1080; 5,886 affected pixels | Not full nominal SNES phase equivalence |

The local regression matrix passed 124/124 checks, including 47/47 diagnostic checks. Four stock build configurations reproduced byte-for-byte locally. The hosted PR validation workflows passed, including normal/profile headless emulator smoke, linked package isolation, CGRAM replay and [Gate C Window Color Port](https://github.com/ironangelo/Sodium64-Plus/actions/runs/53133903388). The Windows and hosted Linux SDK binaries are not completely byte-identical; the comparison of executable and initialized-data sections is documented in the PR. No literal hosted stock ROM physical boot certification is claimed.

The scope deliberately excludes unresolved DKC cave/Cranky, All-Stars map/lava/high-note symptoms and the alternate Mega Man X flash. The unreproduced All-Stars black screen is not claimed fixed.

### Gameplay routes and independent accuracy checks

Each timing run uses a fixed sequence of controller buttons and durations. Frame numbers below identify the boundaries of the timing interval. Image and audio captures run separately with the same gameplay inputs. A score requires an independent SNES reference at the same game state and presentation phase. Matching frame numbers alone cannot establish that.

| Game | N64 frame range | Controller route and comparison limits |
| --- | ---: | --- |
| Super Mario World | 3280–3735 | Run right and jump in Yoshi's Island 2. The original reference still showed the map at 3280. This run closes the welcome message with B at 2530 before moving right. The title circle test covers a different scene. |
| Donkey Kong Country | 2180–2576 | Run right and jump in Jungle Hijinxs. Camera and movement alignment remain unverified. Intro checks cover a different scene. |
| A Link to the Past | 4080–4590 | Walk right and down, leaving the house for the storm. At 4550 the reference is still inside. The timed interval includes the exit. |
| Super Metroid | 5930–6230 | Climb the shaft beyond the blue hatch. Four aligned frames matched, as detailed below. |
| Super Mario Kart | 2580–3000 | Accelerate, steer and straighten on Mario Circuit 1. The single-player reference needs a different menu input before the race. |
| F-Zero | 1830–2340 | Race on Mute City I. The opening sample is aligned by the race clock. The racing lines diverge at the turn. |
| Pilotwings | 3500–3900 | Accelerate and bank during the first flight. Flight phase is unverified. The later capture at 4500 lies outside this interval. |

<details>
<summary>N64 controller sequences for the timed routes</summary>

Each entry gives the completed render count, the SNES button mask in hexadecimal and the hold duration in guest frames, separated by slashes. Gaps use neutral input. The lists stop at the last command issued before the end of the timing window. A hold can extend beyond that window. Super Metroid and A Link to the Past start from prepared test files. The earlier [#107](https://github.com/ironangelo/Sodium64-Plus/pull/107) Mario World route omitted the button at 2530. The sequences describe the N64 runs and require the corresponding game revision and starting state.

~~~text
Super Mario World
480/1000/8  660/1000/8  840/1000/8  2530/8000/8  2820/0100/50  2990/8000/10
3280/0100/15  3295/8100/33  3328/0100/22  3350/8100/33  3383/0100/22
3405/8100/33  3438/0100/22  3460/8100/33  3493/0100/22  3515/8100/33
3548/0100/22  3570/8100/33  3603/0100/22  3625/8100/33  3658/0100/22
3680/8100/33  3713/0100/22

Donkey Kong Country
720/1000/10  960/1000/10  1200/1000/10  1440/1000/10  1680/1000/10
1920/1000/10  2180/0100/25  2205/8100/32  2237/0100/21  2258/8100/32
2290/0100/21  2311/8100/32  2343/0100/21  2364/8100/32  2396/0100/21
2417/8100/32  2449/0100/21  2470/8100/32  2502/0100/21  2523/8100/32
2555/0100/21

A Link to the Past
960/1000/10  1180/1000/10  1440/8000/10  1570/1000/10  1660/1000/10
2120/0080/12  2240/0080/12  2360/0080/12  2480/0080/12  2600/0080/12
2720/0080/12  2840/0080/12  2960/0080/12  3080/0080/12  3200/0080/12
3320/0080/12  3440/0080/12  3560/0080/12  3680/0080/12  3800/0080/12
3920/0080/12  4100/0100/20  4180/0400/245

Super Metroid
1/0000/1  2400/1000/4  2520/1000/4  2640/1000/4  2850/1000/4
3200/0080/4  3500/8240/400  3900/8240/400  4300/8240/120  4420/82C0/100
4520/8240/200  4720/0100/45  4790/0100/28  4880/0100/28  4980/0100/24
5080/0200/33  5180/0200/30  5290/0100/28  5400/0100/24  5510/0100/15
5610/0200/37  5660/0080/16  5676/0440/100

Super Mario Kart
720/1000/6  792/0800/5  840/1000/6  960/1000/6  1080/1000/6
1200/1000/6  1320/1000/6  1440/1000/6  1560/1000/6  1920/1000/6
2040/1000/6  2575/8000/153  2728/8200/38  2766/8000/594

F-Zero
600/1000/4  780/1000/4  960/1000/4  1140/1000/4  1320/1000/4
1490/8000/730  2220/8100/22  2242/8000/608

Pilotwings
1000/1000/1  1500/1000/1  2100/1000/1  2200/0080/1  2400/1000/1
2500/0080/1  2700/1000/1  2800/0080/1  3000/1000/1  3100/0080/1
3300/1000/1  3700/0080/100  3800/0180/60  3860/0080/140
~~~

</details>

**Visual method.** Compare the 256 × 224 active pixels in RGB555, including the HUD, with no masks. The percentage counts exact pixel matches over the sampled frames. On #103, Super Metroid used the same starting save and effective inputs. N64 frames 5930–5933 correspond to Snes9x frames 5932–5935 at the established two-frame offset. All 229,376 pixels matched. The remaining part of the climb has no accuracy score.

On #114, we originally excluded the Kart samples because a menu input differed. On #115, we checked the four captures again against Snes9x. The reference omits the five-frame button press at frame 792 that would select two players. Both runs then use the same controls in the single-player 50cc race. The camera, race clock, positions and lower map agree at the established one-frame offset. N64 frames 2580 and 2998–3000 match reference frames 2579 and 2997–2999 at all 229,376 pixels. This measures the race images only.

For F-Zero, an earlier test established a five-frame offset by the Grand Prix clock. Frame 1830 on #115 corresponds to Snes9x frame 1835 before the first turn. The race clock, speed and road ahead agree. Across all 57,344 pixels, 55,549 match and 1,795 differ (96.87% agreement). At frames 2338–2340, matching the race clock no longer aligns the vehicles. We exclude those frames from the score and leave the trajectory difference open.

The other routes have partial comparisons. Mario's timer and score disagree within the level. Donkey Kong's camera and lives display differ. At frame 4080 Link is standing in one capture and still in bed in the other. In Pilotwings, the altimeters read 299 and 300 feet at frame 3500, then 240 and 245 at 3900. These samples cannot isolate rendering differences.

**Audio method.** The current N64 test exports a circular buffer of 2,048 stereo PCM sample pairs, the write position, active voices and 128 DSP registers. An independent percentage requires matching the SNES sample clock, starting state, channel order and sample phase before comparing digital samples. The available reference captures lack that synchronized stream. No percentage is inferred from agreement between Sodium64+ builds.

### Mode 7 rows and textures

While the RSP finishes the previous frame, the CPU can draw up to eight leading rows of a projection. It checks for completion after each row and handles eight pixels together. The RSP can pick up at an odd or even row without drawing the same line twice.

For rotating backgrounds, the RSP reads several interior map rows in a single strided transfer. It keeps the most recently fetched character in vector registers. Within a layer, it also tracks which character it has already drawn at each position in the texture. A new pass clears those keys. The renderer still submits the full texture and the same RDP commands. Edges retain the original wrap and fill rules.

The logo also exposed a separate cost during loading. For eligible fixed-source transfers to a single VRAM byte port, the CPU now checks for completion of the VRAM copy once per channel. It still performs every source read, guest cycle debit and VRAM update. The address counter leaves the high byte of a pending 16-bit CPU store intact.

We compared two runs of the new build with two [#121](https://github.com/ironangelo/Sodium64-Plus/pull/121) runs recorded earlier in the same session on the same NTSC N64. Each route used the same controller script and measurement interval across builds. We calculated FPS by dividing the total rendered frames by the total elapsed time for each pair of runs. Each window measures the refresh intervals between 61 consecutive presentations. A clean window takes 60 refreshes.

| Route | #121 FPS | New FPS | Repeats per run | Slowest window in refreshes | Clean windows in each new run |
| --- | ---: | ---: | ---: | ---: | ---: |
| Mario Circuit 1, 420 frames | 60.06 | 60.06 | 0/0 → 0/0 | 60/60 → 60/60 | 360/360 |
| Mute City I, 510 frames | 59.98 | 60.05 | 0/0 → 0/0 | 60/60 → 60/60 | 450/450 |
| Pilotwings early flight, 400 frames | 60.06 | 60.05 | 0/0 → 0/0 | 60/60 → 60/60 | 340/340 |

A1 and A4 label the two earlier controls. B2 and B3 label the two new runs. In A1/B2/B3/A4 order, the first image arrived after 1/2/1/2 refreshes on Kart, 2/1/2/2 on F-Zero and 2/2/2/1 on Pilotwings. These small differences affect the averages even at full cadence. The results show how often the games delivered a new image. They do not measure spare processing time.

In this comparison both F-Zero control runs began on the second refresh and ran cleanly. The new build delivered 510 images without a repeat in each starting phase. The original #121 run that began on the first refresh had a repeat at frame 1861.

#### Pilotwings title sequence

We ran the Japanese game without input from a fresh start. The title uses the texture renderer, while the flight above exercises a different path. We compared two earlier #121 recordings with two new runs on the same console.

| Title measurement | #121 | New build |
| --- | ---: | ---: |
| Frames 100–600, average FPS | 46.65 | 60.14 |
| Repeated refreshes per run | 144 / 144 | 0 / 0 |
| Frames 221–281, refresh intervals | 111 / 111 | 60 / 60 |
| Slowest 60-frame window, refresh intervals | 111 / 111 | 60 / 60 |

Both new runs completed all 440 rolling windows without a repeat, including the middle of the turn at frames 236–296. Elapsed time fell by 4.81 ms per frame over the full sequence. The test ends at frame 600.

#### Control games after the Mode 7 update

We timed each route once with the new build and checked it against its recorded #121 run. Both used the same game revision, starting state and controller sequence. Every 60-frame window took 60 refresh intervals in both versions. The first presentation can take one or two refreshes, which affects the short-run averages.

| Game | Frames | #121 FPS | New FPS | First refresh | Repeats | Clean windows in new run |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Super Mario World | 3280–3735 | 60.16 | 60.10 | 1 → 1 | 0 → 0 | 395/395 |
| Donkey Kong Country | 2180–2576 | 60.13 | 60.06 | 1 → 2 | 0 → 0 | 336/336 |
| The Legend of Zelda: A Link to the Past | 4080–4590 | 60.05 | 60.11 | 2 → 1 | 0 → 0 | 450/450 |
| Super Metroid | 5930–6230 | 60.02 | 60.02 | 2 → 2 | 0 → 0 | 240/240 |

These four runs cover 1,661 frames of gameplay. Longer sessions and other stages remain unmeasured here.

#### Separate fidelity checks

All 51 full images matched #121 without masks. The captures include the title at frames 113, 114, 240, 267, 268, 330, 420 and 600, the Kart retry and four control games. At frame 268, PC captures varied even between runs of the same build. We checked a full frame from the console against the same frame in the #121 control.

Eight audio comparisons matched in PCM data, buffer position, active voices and all 128 DSP registers. These cover the endpoints of the three gameplay intervals and frames 240 and 420 of the title. Sampled game state and scripted inputs matched. Image and audio capture runs were separate from all timing runs.

An earlier candidate changed Kart audio on two runs. The transfer code reused the register holding the high byte of a CPU write. Keeping that byte intact restored the reference PCM and buffer positions at frames 2580 and 3000. The tests now check that register across the transfer.

These comparisons check for changes between builds. Against Snes9x, the stationary logo at frame 600 matched all 57,344 active pixels. The closest frames within 36 frames on either side of samples 240, 330 and 420 differed by 140, 400 and 4,996 pixels. We could not confirm phase alignment for the rotating logo, so those samples remain unscored.

### CPU dispatch, sound and sprite lists

The CPU prepares the register address while it waits for the next 65816 instruction handler. The SPC700 compiler shares routines for indexed reads and arithmetic while keeping the same clock, memory access rules and code buffer reservations. The RSP can scan sprite lists while the RDP finishes short Mode 7 packets. It still waits before reusing their memory. All three changes apply across games.

On a real NTSC N64 we ran the controller routes above in the order [#120](https://github.com/ironangelo/Sodium64-Plus/pull/120), new build, new build, #120. FPS is the combined frame count divided by elapsed time across both runs of each build. The pairs below give each run in order. A clean 60-frame window uses 60 refresh intervals.

| Gameplay route | #120 FPS | New FPS | Repeats per run | Slowest window in refreshes |
| --- | ---: | ---: | ---: | ---: |
| Mario Circuit 1, 420 frames | 59.82 | 60.06 | 2/2 → 0/0 | 61/61 → 60/60 |
| Mute City I, 510 frames | 59.46 | 59.95 | 4/5 → 1/0 | 62/62 → 61/60 |
| Pilotwings early flight, 400 frames | 60.10 | 60.06 | 0/0 → 0/0 | 60/60 → 60/60 |

Kart ran without repeats in both starting phases. On F-Zero the first run repeated frame 1861. The second had 450 clean windows out of 450. These results only cover the listed sections of gameplay.

<details>
<summary>Starting phase, timing and separate fidelity checks</summary>

The first presentation after the pause took 1/1/2/1 refreshes on Kart, 2/1/2/1 on F-Zero and 1/1/2/1 on Pilotwings. Both F-Zero phases improved, saving 0.137 ms per frame overall. Kart saved 0.067 ms per frame in the raw comparison.

Pilotwings initially triggered a timing alert. The two fresh #120 controls both started on the first refresh, while the second new run started on the second. The raw average took 0.01049 ms longer per frame. We checked the second phase against both earlier recordings of the identical #120 binary and controller route listed in the test plan. Within each phase the largest difference was 0.000078 ms per frame, below the original 0.007 ms limit. All six recordings presented 400 frames across 399 consecutive intervals. This checks cadence only. Extra processing headroom remains unmeasured.

We also timed each control once on #120 and once on the new build. Each pair used the same game revision, inputs and starting conditions. Differences of a fraction of a frame per second can reflect the first refresh after resuming. These runs cannot establish spare CPU time or whole-game performance.

| Control route | #120 FPS | New FPS | Repeats | Slowest window in refreshes |
| --- | ---: | ---: | ---: | ---: |
| Super Mario World, 455 frames | 60.10 | 60.16 | 0 → 0 | 60 → 60 |
| Donkey Kong Country, 396 frames | 60.06 | 60.13 | 0 → 0 | 60 → 60 |
| The Legend of Zelda: A Link to the Past, 510 frames | 60.11 | 60.05 | 0 → 0 | 60 → 60 |
| Super Metroid, 300 frames | 60.12 | 60.02 | 0 → 0 | 60 → 60 |

All 1,661 frames across these four runs were presented on each build. Every one of the 1,421 overlapping windows per build took 60 refresh intervals. The first image arrived on refresh 1/1 in Mario World, 2/1 in Donkey Kong Country, 1/2 in Zelda and 1/2 in Super Metroid (#120/new).

Donkey Kong Country used the original US release and Super Metroid used the Japan/USA release with the same prepared test file. We repeated the image checks on both builds after the game library changed. A fresh Super Mario World file brought up the welcome message. Both builds matched with the original script, which reached the map later. We added a B press at 2530 for eight frames to close the message before the timed route. We verified the stage at both timing boundaries in separate image runs. A Link to the Past initially showed name registration. Both builds now start the test from the same in-memory file generated offline from empty save RAM. These inputs and initial files are confined to the private test harness.

With the prepared file, #120 showed lightning at 4593 and a darker image at 4601. The older recording showed those phases in the opposite order. The first four samples through 4550 still matched the older recording. The last three differed, so the paired comparison uses the same prepared file on both builds. The timed route ends at 4590. Later lightning samples check the picture only.

All 43 full 280 × 240 image pairs matched, including the Kart retry, both Mario World starts, Jungle Hijinxs, the dark bedroom, rain and lightning, and the Super Metroid shaft. Six 8,192-byte PCM captures from the three Mode 7 games matched, along with their DSP registers, audio buffer positions, controller inputs and sampled states. These comparisons check for regressions against #120. The independent SNES samples above keep their original scope.

</details>

### Reducing sprite transfers and Mode 7 frame time

The RSP records empty sprite lists as it builds them. For priorities 0–2, it can replace a redundant 512-byte read with the end marker. The last priority still reloads the full list to preserve scratch contents. Mode 7 can start preparing the next row during the previous transfer. The CPU handles eligible pairs of consecutive matrix writes together and spends less time on SPC700 stack writes, BRR decoding and mixing. These rules apply to all games.

We ran identical controller inputs on an NTSC N64 in the order #119, candidate, candidate, #119. Each FPS value divides the two runs' combined frame count by their combined elapsed time. The slowest window counts TV refreshes over 60 consecutive presentation intervals. Timing runs excluded image and audio readback.

| Gameplay route | #119 FPS | New FPS | Repeats per run | Slowest window |
| --- | ---: | ---: | ---: | ---: |
| Mute City I, 510 frames | 58.38 | 59.44 | 15 → 5 | 63 → 62 |
| Mario Circuit 1, 420 frames | 59.78 | 59.78 | 2 → 2 | 61 → 61 |
| Pilotwings early flight, 400 frames | 60.02 | 60.02 | 0 → 0 | 60 → 60 |

F-Zero saved 0.305 ms per frame. The candidate repeated at frames 1845, 1891, 1990, 2249 and 2289 in one run and 1844, 1891, 1990, 2249 and 2290 in the other. The original #119 benchmark recorded 14 repeats. Both new #119 controls recorded 15. Kart repeated at 2832 and 2969 on #119 and at 2832 and 2970 on the candidate. Only the measured early flight sustained native cadence.

<details>
<summary>Timing phase and fidelity checks</summary>

The first presentation after a pause took 1/1/1/1 refreshes on F-Zero, 1/2/1/2 on Kart and 2/2/2/2 on Pilotwings, in run order. Initial phases were balanced across builds. The time differences for Kart and Pilotwings were below 0.001 ms per frame. The earlier #119 Pilotwings runs started after one refresh, accounting for the different average reported below.

In separate runs the candidate matched #119 in 41 complete 280 × 240 images across the three games, a Kart retry, Super Mario World, Donkey Kong Country, A Link to the Past and Super Metroid. Six digital audio captures matched in all 8,192 PCM bytes per capture and in DSP state. Sampled controller and emulation states matched. These regression checks use #119 as the reference. The independent SNES comparisons above retain their original sample counts.

</details>

### Rendering the first Mode 7 rows in pairs

F-Zero's distant road can cross many more tiles per row than the road near the vehicle. When the RSP is still drawing the previous frame and the output buffer is free, the CPU can now draw up to three pairs of rows at the start of a wrapping affine region. The RSP picks up at the first untouched row. It also separates tiles that compete for cache space, starts the next group of eight pixels earlier and reuses the map row it already computed. The same rules apply to every game.

We ran the same controller routes on an NTSC Nintendo 64 in the order #118, candidate, candidate, #118. Timing excludes image and audio readback. Each FPS value divides the two runs' combined frame count by their combined time. The last column gives the most refreshes used by any 60 consecutive presentation intervals.

| Route | #118 FPS | New FPS | Time change per frame | Repeats per run | Slowest window |
| --- | ---: | ---: | ---: | ---: | ---: |
| Mute City I | 57.66 | 58.38 | −0.215 ms | 21 → 14 | 65 → 63 |
| Mario Circuit 1 | 59.82 | 59.75 | +0.020 ms | 2 → 2 | 61 → 61 |
| Pilotwings early flight | 60.06 | 60.10 | −0.010 ms | 0 → 0 | 60 → 60 |

Both F-Zero passes cut the repeats between frames 2234 and 2302 from five to three. Kart still repeated at frames 2832 and 2969 in both new runs. Pilotwings presented all 400 frames without a repeated refresh in all four runs. Only the measured Pilotwings segment sustained native cadence.

<details>
<summary>Start phase, additional control and fidelity checks</summary>

The first presentation after a pause can take one or two refreshes. The recorded start phases in run order were 1/1/1/1 in F-Zero, 1/2/2/1 in Kart and 1/1/1/2 in Pilotwings. Kart's two builds had no common start phase in this block. Before testing, we pinned #118 controls for both phases. Comparing the times relative to those controls gives a difference below 0.001 ms per frame for both Kart and Pilotwings. Their repeat counts and slowest windows stayed the same. The table retains the raw averages.

An additional #118 run in F-Zero had a slowest window of 64 refreshes instead of the expected 65, with 21 repeats. We kept the run, required the new build to beat that control too, and ran the full sequence. Including all three controls gives 57.659 FPS and a saving of 0.214 ms per frame.

Separate console captures matched #118 in all 41 full 280 × 240 images across the three timed routes, a Kart retry, Super Mario World, Donkey Kong Country, A Link to the Past and Super Metroid. Six audio checkpoints matched in all 8,192 PCM bytes per checkpoint and in DSP state. The sampled controller inputs and emulation state matched. These comparisons test for changes from #118. Independent SNES accuracy scores still cover only the samples identified above.

The Ares diagnostic differed from #118 in 95 pixels of the F-Zero HUD in one of three framebuffers. All three matched two earlier Ares captures without masking. On hardware, all four F-Zero images including the HUD matched #118. We retained the PC discrepancy separately.

</details>

### Sharing Mode 7 rows between CPU and RSP

When the RSP is still working on the previous frame, the CPU can prepare Mode 7 row headers and draw up to 20 trailing rows of an eligible run. It checks that the output buffer is free and checks RSP status before each row. The RSP draws the remaining rows and fetches two headers at a time. The original handoff still controls when the frame becomes visible.

The same build shortens CPU polling and BRR decoding, avoids unnecessary HDMA setup and combines eligible palette writes during vertical blanking. It also separates the DSP-1 read helper from the instruction cache lines used by its callers. The measurements cover all changes together.

On one NTSC Nintendo 64 we ran #117, the new build twice, then #117, using the controller inputs and frame ranges above. Pilotwings also ran in reverse order. Its row includes all eight runs. FPS uses total rendered frames divided by total elapsed time for the two runs of each build. Repeats are averages per run. The slowest window is the most video refreshes needed for any 60 consecutive presentation intervals in either run.

| Gameplay route | #117 FPS | New FPS | Time change per frame | Repeats | Slowest window |
| --- | ---: | ---: | ---: | ---: | ---: |
| Mario Circuit 1 | 59.70 | 59.78 | -0.024 ms | 2.5 → 2 | 61 → 61 |
| Mute City I | 55.77 | 57.66 | -0.588 ms | 39 → 21 | 67 → 65 |
| Pilotwings early flight | 60.06 | 60.04 | +0.005 ms | 0 → 0 | 60 → 60 |

F-Zero saves 0.588 ms per rendered frame. Both passes reduced repeats from 39 to 21. Kart repeated at frames 2832 and 2969 in both passes. Pilotwings presented all 400 frames with no repeated refreshes in every pass. These results apply to the measured sections of play.

<details>
<summary>Timing controls and fidelity checks</summary>

Kart's first presentation after the initial pause can arrive one or two refreshes after the timer starts. Two opening #117 measurements fell outside the ±0.025 ms per frame calibration band against an older run with a different starting phase. We retained both readings. Before measuring the new build we identified recordings of the same #117 executable at both phases. Both controls in the four-run comparison met the original time limit against the corresponding phase and came within 0.005 ms of the same instrumented build. Each version had one run at each phase. We used the raw times throughout.

An extra check for identical historical repeat positions failed on #117 at frame 2590 versus 2591. An independent pair of earlier runs of an identical binary also shifted repeat positions. We report that variation separately. Both new Kart passes were faster than either control and had no increase in repeats or in the worst window.

Pilotwings initially measured 60.061 vs 60.023 FPS. Only one of those four runs started with a single refresh before the first presentation. The raw difference of +0.01038 ms per frame exceeded our +0.007 ms limit. We kept those results and specified one reverse-order comparison with the same limit for the reverse block, the full set and each shared starting phase. The reverse block measured 60.061 vs 60.061 FPS, a difference of +0.00011 ms. Across all eight runs it was +0.00525 ms. Within each starting phase the difference was under 0.00013 ms in magnitude. Every 60-interval window took exactly 60 refreshes.

Separate captures on the console matched #117 across 41 complete 280 × 240 images without masking. The set covered all three timed routes, a Kart retry, Super Mario World, Donkey Kong Country, A Link to the Past and Super Metroid. The F-Zero HUD differed in three PC diagnostics. The full images at frames 1830, 2338, 2339 and 2340 matched both fresh and archived #117 captures on the N64.

At the six timing endpoints, all 8,192 bytes of digital PCM per sample, the buffer position, voice mask, 128 DSP registers and controller state matched #117. Frame skipping stayed off and the SPC700 ran at full clock. These checks cover sampled regressions. Independent SNES comparisons are described above. Analog output and controller-to-screen latency remain unmeasured.

</details>

### Mode 7 gameplay on M5

The CPU avoids redundant mapped DSP-1 port dispatch when the effective address, memory map and I/O flags allow it. Guarded Mode 7 row reuse skips unaffected map rows, and eligible four-byte HDMA matrix transfers use two paired writes while preserving the old register and timing behavior. Shorter DSP volume and release sequences preserve the guest clock and signed products. The generic paths remain for other cases; no game-specific profiles or frame skipping are used.

We ran #116, M5, M5, #116 on the original NTSC Nintendo 64 with the same controller routes and frame intervals above. FPS divides the number of rendered frames by combined elapsed time across the two passes. Time changes use unrounded measurements; repeats are averages per pass. The final column shows the slowest 60 consecutive presentation intervals, in VI refreshes, across either pass.

| Gameplay route | #116 FPS | M5 FPS | Time change per frame | Repeats | Slowest window |
| --- | ---: | ---: | ---: | ---: | ---: |
| Mario Circuit 1 | 59.56 | 59.64 | -0.023 ms | 3.5 → 3 | 62 → 61 |
| Mute City I | 55.76 | 55.76 | -0.001 ms | 39 → 39 | 67 → 67 |
| Pilotwings early flight | 58.10 | 60.08 | -0.567 ms | 13 → 0 | 64 → 60 |

Pilotwings is the material improvement: both 400-frame candidate passes presented all 400 frames with no repeated intervals, and every rolling window of 60 intervals took exactly 60 refreshes. In each candidate pass, 399 presentations were counted when the render timer stopped and the last presentation appeared at the following refresh. This is a native-cadence measurement of that flight window (3500–3900), not a full-game speed guarantee. Kart and F-Zero are neutral controls, not material performance gains.

The 26 native hardware boots and menu returns included 12 timing runs, eight visual runs and six audio/input runs. All 41 full 280 × 240 image captures across eight routes matched #116 without masks. Six paired endpoints matched all 8,192 digital PCM bytes, buffer position, enabled voices, 128 DSP registers and controller state. The SPC700 ran at full clock, DSP active, with frame skipping disabled. Thirty-one linked local regression checks also passed across the normal, remote, profile and hardware builds. These sampled comparisons do not measure analog audio, controller-to-screen latency, or full-game accuracy against the SNES.

Super Metroid's frame 5930 also matched Snes9x frame 5932 at every one of the 57,344 active RGB555 pixels. The independent accuracy limitations above still apply; F-Zero's trajectories diverge beyond the first turn. The 295 pixel differences seen in the Ares preflight at the HUD locations matched the independently aligned SNES reference on the N64. No overall accuracy percentage is derived from these preflight checks.

### Mode 7 gameplay on [#116](https://github.com/ironangelo/Sodium64-Plus/pull/116)

The RSP caches 16 Mode 7 characters instead of 10. It waits for earlier graphics commands to drain and restores the borrowed memory before returning. The CPU reuses the transfer length and data pointer on continuing indirect HDMA transfers to paired ports. Both changes apply across games.

We ran #115, #116, #116, #115 on the same NTSC N64 using the input sequences and frame ranges above. FPS divides rendered frames by the total measured time across both passes. Negative time changes mean faster rendering. Repeats are averages per pass. The last column counts refreshes in the slowest 60 consecutive presentation intervals across either pass.

| Gameplay route | #115 FPS | #116 FPS | Time change per frame | Repeats | Slowest window |
| --- | ---: | ---: | ---: | ---: | ---: |
| Mario Circuit 1 | 59.51 | 59.56 | -0.015 ms | 3.5 → 3.5 | 62 → 62 |
| Mute City I | 54.96 | 55.76 | -0.261 ms | 46.5 → 39 | 68 → 67 |
| Pilotwings early flight | 58.17 | 58.13 | +0.011 ms | 13 → 13 | 64 → 64 |

F-Zero improved in both passes. Kart and Pilotwings kept the same repeat counts and slowest windows. Neither showed a material speed change. In both new Kart runs, the timer stopped after 420 renders with 419 presentations counted. The trace confirmed the last presentation on the next refresh. All four Kart runs presented all 420 frames, with three or four repeated refreshes per run. None of these routes sustained 60 FPS.

Separate N64 captures matched #115 in all 41 full 280 × 240 images across eight routes. The six paired audio checkpoints matched in 8,192 PCM bytes each, buffer position, enabled voices, all 128 DSP registers and input state. The SPC700 ran at full clock with the DSP active and frame skipping disabled. These checks do not measure analog output or controller latency. Repeating the independent Snes9x comparisons gave the same four Kart frames and one F-Zero frame scored above.

### Mode 7 gameplay on [#115](https://github.com/ironangelo/Sodium64-Plus/pull/115)

Shorter SPC700 instruction sequences share common operations while keeping the same guest clocks. The CPU handles DSP-1 port reads with fewer instructions. The RSP distributes Mode 7 map and character data across cache slots to reduce repeat transfers.

We ran #114, #115, #115, #114 on an NTSC Nintendo 64 for each route above. Each rate divides the combined frame count by the elapsed time of both runs. Savings use unrounded times. Repeats are averages per run. The last column gives the most video refreshes needed for 60 consecutive frame intervals in either run.

| Gameplay route | #114 FPS | #115 FPS | Saved per frame | Repeats | Slowest window |
| --- | ---: | ---: | ---: | ---: | ---: |
| Mario Circuit 1 | 58.46 | 59.44 | 0.281 ms | 11 → 4 | 65 → 62 |
| Mute City I | 54.42 | 54.96 | 0.180 ms | 52 → 46 | 69 → 68 |
| Pilotwings early flight | 56.63 | 58.13 | 0.457 ms | 23.5 → 13 | 65 → 64 |

All three routes still had repeated refreshes with frame skipping disabled. The SPC700 ran at full clock with the DSP active. Separate checks across eight routes matched all 41 full 280 × 240 N64 images and the sampled controller states against #114. At the six timing boundaries, 8,192 bytes of digital audio, buffer positions, active voices and all 128 DSP registers matched per sample. These regression checks do not measure analog output or input latency.

Ares showed differences between builds at 24 pixels in Kart frame 2998 and 15 in F-Zero frame 2339. The corresponding N64 captures matched #114 at every pixel. The independent reference limitations above still apply.

**Progress since #108.** Comparing the archived #108 runs directly with #115 on the same inputs and intervals gives gains of 9.81 FPS in Kart, 5.65 in F-Zero and 11.89 in Pilotwings. These measurements come from different sessions. The slowest windows went from 76 to 62, 75 to 68 and 81 to 64 refreshes, respectively. The 41 images and six PCM checkpoints also matched those earlier controls.

### Mode 7 gameplay on [#114](https://github.com/ironangelo/Sodium64-Plus/pull/114)

The RSP keeps ten Mode 7 character tiles in the same storage that previously held eight. The CPU schedules register accesses to avoid stalls. Generated SPC700 code takes a shorter path only for reads proven to target ordinary RAM. Moving a CPU routine reduces instruction cache conflicts with Mode 7 matrix writes.

On an NTSC Nintendo 64 we ran #113, #114, #114, #113 for each route. Rates use total frames divided by total time across each pair. The controls below are fresh measurements. Changes use unrounded times. Repeats are averages per run. The slowest window counts refreshes over 60 consecutive frame intervals.

| Gameplay route | #113 FPS | #114 FPS | Saved per frame | Repeats | Slowest window |
| --- | ---: | ---: | ---: | ---: | ---: |
| Mario Circuit 1 | 58.02 | 58.43 | 0.121 ms | 15 → 11.5 | 65 → 65 |
| Mute City I | 53.77 | 54.42 | 0.220 ms | 59 → 52 | 70 → 69 |
| Pilotwings early flight | 54.55 | 56.63 | 0.673 ms | 39 → 23.5 | 68 → 65 |

- All three routes still repeat some refreshes. Every guest frame was rendered with full SPC700 timing and the DSP enabled.
- Across eight routes, all 41 N64 images matched the #113 controls across the full 280 × 240 export. Controller states matched at the sampled boundaries. Six pairs of audio captures matched for all 8,192 PCM bytes per capture, write position, enabled voices and DSP registers. These checks do not measure analog output or physical input latency.
- Ares differed between builds at 16 pixels in F-Zero frame 2339 and 130 in frame 2340. All 146 locations matched the SNES reference on the N64. The full active images still differ by 13,586–13,980 pixels in frames 2338–2340 as the trajectory diverges.

### Historical snapshot through #113

The following archive pairs timing results with separate visual tests, often in other scenes. Those percentages apply only to the named visual tests.

| Game | Latest measured FPS | Sampled visual accuracy | Specific native hardware route / frame window |
| --- | ---: | --- | --- |
| Super Mario World | **60.06 FPS** | **99.95%** title aperture (51 frames, [#69](https://github.com/ironangelo/Sodium64-Plus/pull/69)) | Yoshi's Island gameplay (3280-3735); zero repeated presentation intervals in both gameplay and title aperture |
| Donkey Kong Country | **60.10 FPS** | **100%** Rare logo/intro (294 frames, [#78](https://github.com/ironangelo/Sodium64-Plus/pull/78)) | Jungle Hijinxs (2180-2576), aggregate timing |
| Zelda: A Link to the Past | **60.10 FPS** | **99.93%** dark bedroom (29 frames, [#70](https://github.com/ironangelo/Sodium64-Plus/pull/70)) | Storm (4080-4590); dark bedroom 59.22 FPS (1506-1546), elapsed-time weighted, phase-matched A/B/B/A |
| Super Mario Kart | **58.04 FPS** | **100%** rear-view transition (50 frames, [#96](https://github.com/ironangelo/Sodium64-Plus/pull/96)) | Mario Circuit 1 race (2580-3000) |
| F-Zero | **53.77 FPS** | **97.48%** night demo (41 frames, [#85](https://github.com/ironangelo/Sodium64-Plus/pull/85)) | Mute City I race (1830-2340) |
| Pilotwings | **54.56 FPS** | Not quantified against an independent reference | Early flight (3500-3900). The last longer flight measurement (3500-4500) was **47.61 FPS** on #106. |
| Super Metroid | **59.995 rendered FPS** | **100%** repaired shaft (4 frames, [#103](https://github.com/ironangelo/Sodium64-Plus/pull/103)) | Repaired shaft (5930-6230), 300 rendered guest frames in 5.0004 seconds; timing-only #103 |

### CPU and audio work on [#113](https://github.com/ironangelo/Sodium64-Plus/pull/113)

The CPU can execute a direct-page load and a negative branch together when both instructions fit before the next audio or video event. This path keeps the original reads and writes in order. The emulator also does less work to set arithmetic flags, access registers and mix audio. Pilotwings used the paired instructions in this flight. The two races used the shared changes without entering that loop.

We replayed the same controller inputs on an NTSC Nintendo 64 in the order #112, #113, #113, #112. Each rate uses the total number of rendered frames divided by the elapsed time across two passes. The #112 column uses fresh runs. Capture passes ran separately.

| Gameplay route and guest frames | #112 FPS | #113 FPS | Time saved per frame | Repeated refreshes per run | Most refreshes over 60 intervals |
| --- | ---: | ---: | ---: | ---: | ---: |
| Super Mario Kart, Mario Circuit 1 single-player 2580–3000 | 56.85 | 58.04 | 0.360 ms | 23 → 14.5 | 67 → 65 |
| F-Zero, Mute City I 1830–2340 | 53.63 | 53.77 | 0.048 ms | 61 → 59 | 70 → 70 |
| Pilotwings, early flight 3500–3900 | 52.55 | 54.56 | 0.699 ms | 57 → 39 | 71 → 68 |

Pilotwings gained 2.00 FPS and Kart gained 1.19 FPS. F-Zero gained 0.14 FPS, with no change in its slowest 60-interval window. All three routes still have repeated refreshes. Frame skipping stayed off, with the SPC700 and DSP running at full rate.

- All 41 physical images (280 × 240) and their input states matched #112. Checks covered the Kart rear view and retry, the Rare logo and Cranky's platform, Mario's title aperture, Zelda's bedroom and storm, and the Super Metroid shaft.
- Six digital audio comparisons matched all 8,192 bytes of PCM per snapshot, write cursors, enabled voices and 128 DSP registers. A PC logging error after menu restoration invalidated the first Kart control. We excluded that run and repeated it before comparing audio. Analog output and physical input latency were outside the test.
- Ares differed on 478 pixels across two Kart buffers and 181 across three F-Zero buffers. On hardware all those positions matched the SNES reference. Kart frames 2998–3000 also matched across the full active picture. F-Zero retained its existing trajectory differences, with 13,586–13,980 differing pixels at the same nominal frame numbers in frames 2338–2340.

### Mode 7 gameplay on [#112](https://github.com/ironangelo/Sodium64-Plus/pull/112)

The RSP collects eight Mode 7 pixels in order and writes them together. It looks up each pixel before the next map access can replace its character in the cache. On F-Zero's Mute City I route, both new runs finished faster than both controls. Kart and Pilotwings were unchanged within run-to-run variation.

An NTSC Nintendo 64 ran the same controller sequence in the order control, #112, #112, control. The #111 test update left the #110 emulator unchanged. The controls below are fresh measurements of that build. Each rate uses total rendered frames divided by total elapsed time across two passes. Image and audio captures ran separately.

| Gameplay route and frame window | Control FPS | #112 FPS | Repeated refreshes per run | Most refreshes over 60 intervals |
| --- | ---: | ---: | ---: | ---: |
| Super Mario Kart, Mario Circuit 1 single-player 2580–3000 | 56.84 | 56.84 | 23 → 23 | 67 → 67 |
| F-Zero, Mute City I 1830–2340 | 51.06 | 53.63 | 90 → 60.5 | 73 → 70 |
| Pilotwings, early flight 3500–3900 | 52.55 | 52.55 | 57 → 56.5 | 71 → 71 |

F-Zero saved 0.939 ms per rendered frame, a gain of 2.57 FPS. The earlier build averaged 19.585 ms per frame and #112 averaged 18.646 ms. All three routes still exceed the average time budget for 60 FPS. Frame skipping stayed off and the SPC700 and DSP ran at full rate.

- All 41 physical 280 × 240 captures and their input states matched the previous build. Checks included the Kart rear view and retry, the Rare logo and Cranky's platform, Mario's title aperture, Zelda's bedroom and storm, and the Super Metroid shaft.
- Six digital audio comparisons across the three timed games matched the 8,192-byte PCM buffers, write cursors, enabled voices and 128 DSP registers. These tests do not measure analog audio or physical controller latency.
- Ares showed differences in two adjacent buffers each for Kart (128 and 350 pixels) and F-Zero (35 and 50 pixels). Those differences did not appear in the physical captures. All affected pixels matched the SNES reference on N64. Kart frames 2998–3000 matched the full 256 × 224 active image. F-Zero's trajectory still differs from the reference, as it did before this change.

### Mode 7 gameplay on [#110](https://github.com/ironangelo/Sodium64-Plus/pull/110)

The same build shares SPC700 flag handling at block exit, reduces cache conflicts and samples eight pixels at a time on Mode 7 rows that lie entirely outside the map in the vertical direction. It keeps the original sampling coordinates and full audio clock.

We replayed each controller sequence on an NTSC N64 in the order #109, #110, #110, #109. Both new runs finished faster than both controls in each game. Each rate uses total rendered frames divided by total elapsed time. The fresh #109 controls differ slightly from the earlier run. Changes use unrounded values.

| Game | FPS | Gain in FPS | ms saved per frame | Repeated refreshes per run | Most refreshes in 60 intervals |
| --- | ---: | ---: | ---: | ---: | ---: |
| Super Mario Kart | 54.08 → 56.85 | +2.77 | 0.900 | 46 → 23 | 70 → 67 |
| F-Zero | 50.75 → 51.06 | +0.31 | 0.120 | 93 → 89 | 73 → 73 |
| Pilotwings | 49.20 → 52.55 | +3.36 | 1.298 | 88 → 56 | 76 → 70 |

In a separate instrumented F-Zero pair the CPU reached the RSP wait 0.96 ms earlier per frame but spent 0.84 ms longer waiting. The net saving in the uninstrumented race was only 0.12 ms per frame. These runs measure the combined change. They do not assign individual gains to the three optimizations.

### Earlier comparison on #109

The #109 timing comparison used one shared code and data layout on an NTSC N64. Against [#108](https://github.com/ironangelo/Sodium64-Plus/pull/108), Mario Kart rose from 49.63 to **54.09 FPS**, F-Zero from 49.31 to **50.75 FPS** and early Pilotwings flight from 46.24 to **49.19 FPS**. Each route ran four times in baseline, candidate, candidate, baseline order with identical scripted input, full-rate audio and zero frame skip. Both candidate runs beat both baseline runs in all three games. For the slowest run of 60 consecutive presentation intervals, the refresh count fell from 76 to 70 in Kart, from 75 to 73 in F-Zero and from 81 to 76 in Pilotwings.

Rates use rendered frames divided by total elapsed time. The three games still fall short of native cadence. The other rows retain their earlier timings. Short windows and interrupt phase can affect the average even at native cadence.

**Visual accuracy** is the percentage of matching RGB555 pixels in phase-aligned N64 snapshots versus a SNES reference emulator (Snes9x or bsnes), using the selected historical scene and revision linked in each row. It is not a whole-game accuracy score or a comparison against physical SNES output. These historical reference checks and subsequent paired regression checks measure different things. Pilotwings has not yet been quantified in this way.

### Visual fidelity and regressions

On #110, all **41 full-frame captures** matched the archived #109 N64 images at the same 41 positions, including the Kart retry and rear view. The Super Metroid frame at 5930 also matched all 57,344 active RGB555 pixels of the SNES reference at 5932, using the same alignment as #103. Six paired audio checkpoints across the three timed games matched the 8,192-byte PCM ring, write position, active voice mask and 128 DSP registers. Scripted input and sampled state matched. Timing, image and audio used separate boots.

F-Zero followed the same trajectory as #109 on the N64. The existing difference from the SNES reference remains. Two Ares buffers showed pixel changes between builds that did not reproduce on hardware. On the N64 the affected pixels agreed with the SNES reference. These checks cover sampled frames and digital audio. Analog output and end-to-end controller latency were not measured.

The shared cache layout matched all **46 full-frame captures at 41 positions** against archived physical #108 output, including the Kart retry and rear view, F-Zero, Pilotwings, DKC, SMW, Zelda and Super Metroid. Six fresh paired audio checkpoints across the three timed routes matched the complete PCM buffer, write position, voice mask and DSP registers. Scripted input and frame counters matched at the checkpoints. Captures and timing used separate boots. F-Zero still follows a different trajectory from the SNES reference.

The #104 test series checked **430 capture events across 36 cold hardware boots**: 248 visual and 182 digital-audio checkpoints, with exact paired input/state witnesses. The 124 candidate visual capture records matched their respective archived and fresh control image data with **zero differing raw RGB pixels at the sampled frames**. The 91 candidate digital-audio captures matched the ring-buffer PCM and DSP-register witnesses. Visual and audio evidence comes from separate matched runs where required by the private instrumented build; the figures are capture records, not 430 unique images or exhaustive coverage of any game. Exact matching the previous emulator build tests regression safety, not correctness against every SNES scene.

The #105 exterior Mode 7 optimization additionally preserved **134 selected image/audio capture events and 216 state checkpoints across 38 cold hardware boots**, with exact archived and fresh paired witnesses. No persistent cadence regression was detected in the measured control routes. The short Zelda bedroom interval had a sub-refresh Count variation (8.35 ms across 40 frames), with the same 40 VI and 39 publications in each arm. This is not a per-frame peak guarantee.

The combined #106 candidate was checked in **28 native boots**: 54 Pilotwings state checks, 68 F-Zero/Kart/rear-view/retry state checks, 24 Pilotwings image/audio and 14 cached cartridge-state records, and 60 F-Zero/Kart/retry capture events (including 14 telemetry records). All selected fresh and archived witnesses matched exactly, without pixel masks. Mario Kart's measured window was 49.04 to 48.90 FPS (+0.06 ms per frame, one additional repeat, unchanged worst rolling interval); it passed the bounded regression gate, not a speed improvement. F-Zero timing was effectively unchanged. Other game measurements in the table remain the #105 evidence, not new whole-catalog #106 coverage.

The palette producer-lease change used eight matched timing boots and a separate eight-boot fidelity series for F-Zero and Super Mario Kart. All 18 selected visual/digital-audio capture records and input/state checkpoints matched their fresh and archived controls, with no pixel masks. Measured gains were small and consistent rather than a major performance breakthrough; they did not meet the original standalone material-improvement threshold. The separate broad regression series checked 36 further cold boots, 158 state checkpoints, 110 raw-image/digital-audio/telemetry capture events (including 14 telemetry events) and 14 cadence windows across SMW, DKC, Zelda, Pilotwings and Mario Kart rear-view/retry. Every selected fresh and archived fidelity witness matched exactly and every cadence gate passed. These are targeted checks, not a whole-catalog guarantee.

For a direct image-fidelity reference rather than emulator-to-emulator regression, #103 compared four phase-matched Super Metroid active-picture frames with the SNES reference: **0 differing pixels out of 57,344 RGB555 pixels in each frame**, or 229,376 sampled pixels total. That establishes fidelity only for those reference frames, not an overall graphics-accuracy percentage.

### What's improved

- **Super Mario World:** title aperture improved from ~45.5 to ~59 FPS in a short matched window; later title and gameplay regressions preserved native cadence. The #99 physical regression preserved 14 checkpoints and eight timed windows. [#66](https://github.com/ironangelo/Sodium64-Plus/pull/66) · [#69](https://github.com/ironangelo/Sodium64-Plus/pull/69) · [#73](https://github.com/ironangelo/Sodium64-Plus/pull/73) · [#99](https://github.com/ironangelo/Sodium64-Plus/pull/99)
- **Donkey Kong Country:** restored Cranky's platform and the Rare logo. In a prior comparison, 294 aligned logo frames matched the visible RGB555 reference. Jungle Hijinxs retains native cadence; 13 physical checkpoints were preserved in #99. [#68](https://github.com/ironangelo/Sodium64-Plus/pull/68) · [#77](https://github.com/ironangelo/Sodium64-Plus/pull/77) · [#78](https://github.com/ironangelo/Sodium64-Plus/pull/78) · [#99](https://github.com/ironangelo/Sodium64-Plus/pull/99)
- **Zelda:** restored dark-room lighting, rain and lightning. The matched storm interval is 59.92 → **60.02 FPS** in #99; one fewer repeat and 20 exact regression checkpoints. [#70](https://github.com/ironangelo/Sodium64-Plus/pull/70) · [#71](https://github.com/ironangelo/Sodium64-Plus/pull/71) · [#99](https://github.com/ironangelo/Sodium64-Plus/pull/99)
- **Super Mario Kart:** reconstructed the lower map and road perspective, plus rear-view and retry-transition fixes. Mario Circuit 1's measured race window rose from 29.43 to **46.67 FPS** over successive changes; #99 preserved 67/67 physical rear-view/retry regression checkpoints. [#81](https://github.com/ironangelo/Sodium64-Plus/pull/81) · [#82](https://github.com/ironangelo/Sodium64-Plus/pull/82) · [#87](https://github.com/ironangelo/Sodium64-Plus/pull/87) · [#93](https://github.com/ironangelo/Sodium64-Plus/pull/93) · [#99](https://github.com/ironangelo/Sodium64-Plus/pull/99)
- **F-Zero:** improved road projection and distance shading. Mute City I's measured race window rose from 39.76 to **46.69 FPS**; #99 alone improved 43.68 → 46.69 (+6.89%), reducing repeated intervals from 191 to 145. [#82](https://github.com/ironangelo/Sodium64-Plus/pull/82) · [#83](https://github.com/ironangelo/Sodium64-Plus/pull/83) · [#85](https://github.com/ironangelo/Sodium64-Plus/pull/85) · [#99](https://github.com/ironangelo/Sodium64-Plus/pull/99)
- **Pilotwings:** matched flight window improved from 42.96 to **43.18 FPS** in #99, maintaining all ten checkpoint images, digital audio and input in every paired run. [#97](https://github.com/ironangelo/Sodium64-Plus/pull/97) · [#99](https://github.com/ironangelo/Sodium64-Plus/pull/99)

- **Super Metroid:** restored the full-add color effect in the tall shaft past the blue floor hatch through a guarded, general PPU compositor path. On real NTSC N64 hardware, four phase-matched active-picture frames matched the SNES reference exactly (57,344 RGB555 pixels each), with two earlier room checkpoints unchanged. Targeted Donkey Kong Country and Zelda regression runs preserved all 84 checked RGB/audio/input capture events; no persistent cadence loss in those measured routes. In a separate timing-only run of the repaired shaft (300 rendered guest frames, 5.0004 seconds), the candidate reached **59.995 rendered FPS** (299 presentations, 59.795/s). The old blank output is not a fidelity-equivalent control; this is an absolute measured result, not a speed-up, full-game, peak-cadence or audio-parity claim.

- **Fixed-port VRAM MDMA:** batched eligible incrementing-source WRAM transfers to one VRAM byte port. On the matched #101 baseline, F-Zero improved from 47.51 to **48.64 FPS** (repeated in reverse order); Super Mario Kart from 47.56 to **48.20 FPS** and the demanding Pilotwings flight segment from 43.76 to **44.23 FPS** (one matched pair each). DKC, SMW and Zelda retained their checked output and cadence; all 67 Mario Kart rear-view/retry checkpoints matched in each witness run (no cadence claim for that route). All 640 capture records across 44 validation runs matched their respective reference and fresh control checkpoints.

- **Mapped-source paired VRAM MDMA:** #104 groups eligible mode-1, incrementing mapped-source transfers to the paired VRAM byte ports, with generic fallback for other mappings and transfer shapes. Mario Circuit 1 improved from 48.20 to **49.04 FPS** (+1.74%; 102 to 94 repeated intervals in each matched order). F-Zero was essentially unchanged at 48.63 → 48.65 FPS, and targeted DKC, SMW, Zelda and Pilotwings runs showed no sustained cadence regression. The rear-view/give-up/retry test preserved all 31 selected image and all 31 selected audio/input checkpoints in each arm; no timing claim for that route. [#104](https://github.com/ironangelo/Sodium64-Plus/pull/104)

- **Mode 7 exterior rows:** #105 avoids the dead map lookup when the existing guarded static-scale producer proves that an entire row lies outside the map and must sample tile zero. Pilotwings improved from 44.25 to **46.02 FPS** across the matched 1000-frame flight route, elapsed-time weighted. In its demanding first 400 frames, the A/B/B/A average rose from 40.23 to **44.08 FPS** (+9.56%), repeated intervals fell from 196 to 145/144, and the worst rolling 60 intervals improved from 95 to 85 refreshes. Subsequent flight windows were neutral; F-Zero, Super Mario Kart including rear-view/retry, DKC, SMW and Zelda retained exact selected image/audio/input witnesses. Timing and visual/audio captures were taken in separate runs; no peak claim for aggregate-only routes. [#105](https://github.com/ironangelo/Sodium64-Plus/pull/105)

- **DSP-1 paired reads:** #106 combines two certified generic CPU byte reads into a single DSP-1 I/O TLB dispatch when the same subpage, effective address, mapping and DSP phase are safe; other cases use the scalar path. Independently on #104, the Pilotwings three contiguous flight windows improved 40.23 to 41.43, 47.08 to 48.76 and 47.53 to 49.25 FPS. Applied together with #105 exterior rows, a fresh matched A/B/B/A against #104 measured **44.24 to 47.61 FPS** over frames 3500-4500 (elapsed-time weighted, +7.60%); the critical first 400 frames improved 40.22 to **45.52 FPS** (+13.18%), repeats 196 to 127, worst rolling 60 intervals 95 to 82. These are directly measured combined gains, not a sum or a separately matched #105-to-#106 speedup. Exact selected visual/digital-audio/input and named cached cartridge-owner data were preserved in independent and combined runs. [#106](https://github.com/ironangelo/Sodium64-Plus/pull/106)

- **Palette producer lease:** reuses unchanged, fully prepared palette groups only when the current producer owns the matching queue and the legacy palette is certified. Cold, active color-write, overflow, skipped, fixed-subtraction and no-owner paths retain the scalar conversion or invalidate the witness. In matched native A/B/B/A runs, F-Zero rose from 48.66 to **49.08 FPS** and Mario Kart from 48.90 to **49.44 FPS**. Repeated intervals fell 119 to 113/114 and 95 to 90/90 respectively; worst rolling 60 remained 75 refreshes in F-Zero and improved 77 to 76 in Mario Kart. This is a modest repeatable difference, not a claim that the preregistered materiality gate passed. Separate F/K image/audio/input controls matched exactly. A newer single matched Pilotwings early-flight pair (3500-3900) measured 45.53 to **46.09 FPS**, with repeated intervals 126 to 121 and max VI interval 2 unchanged. Donkey Kong Country jungle aggregate timing remained 60.096 to 60.096 FPS. The phase-matched Zelda bedroom A/B/B/A preserved repeat counts and worst-interval witnesses; storm aggregate timing was 60.04 to 60.10 FPS with zero repeated intervals. SMW Island retained 60.06 FPS and zero repeats; the short title aperture shifted from 60.66 to 60.06 FPS (49 to 50 VI, +0.165 ms/frame within the original gate), with zero repeats, max VI interval 1 and worst rolling interval 49 preserved. Selected rear-view/retry image/audio and telemetry controls also matched exactly; no cadence claim for that route.

All results refer to specific hardware, inputs, settings and frame windows. The latest matched tests used frameskip 0 and full-rate audio; timing/audio and visual witnesses were taken in separate matched runs. Prior visual and audio fixes are regression-tested on unrelated control games.

### Recent highlights

- **Mode 7:** per-scanline perspective projection, lower course-map reconstruction, fixed-color effects, and a second horizontally flipped perspective view with guarded color-window handling. [#81](https://github.com/ironangelo/Sodium64-Plus/pull/81) · [#82](https://github.com/ironangelo/Sodium64-Plus/pull/82) · [#85](https://github.com/ironangelo/Sodium64-Plus/pull/85) · [#87](https://github.com/ironangelo/Sodium64-Plus/pull/87)
- **Lighting and color:** restored specific missing light, shadow, window, and palette effects through general PPU rules rather than game-name detection. [#68](https://github.com/ironangelo/Sodium64-Plus/pull/68) · [#70](https://github.com/ironangelo/Sodium64-Plus/pull/70) · [#71](https://github.com/ironangelo/Sodium64-Plus/pull/71) · [#80](https://github.com/ironangelo/Sodium64-Plus/pull/80)
- **Timing and audio:** improved NTSC video/audio synchronization, reduced CPU work for memory transfers, and optimized DSP mixing and SPC700 block execution while preserving measured digital output. [#67](https://github.com/ironangelo/Sodium64-Plus/pull/67) · [#74](https://github.com/ironangelo/Sodium64-Plus/pull/74) · [#86](https://github.com/ironangelo/Sodium64-Plus/pull/86)
- **Performance:** selective VRAM transfers, improved SPC700 state/cache locality, fewer Mode 7 renderer stalls and unnecessary sprite-cache transfers. [#94](https://github.com/ironangelo/Sodium64-Plus/pull/94) · [#95](https://github.com/ironangelo/Sodium64-Plus/pull/95) · [#97](https://github.com/ironangelo/Sodium64-Plus/pull/97) · [#99](https://github.com/ironangelo/Sodium64-Plus/pull/99)
- **Development:** production builds exclude remote-control and profiling infrastructure; linked regressions and ares validation run in CI. [Build details](RELEASE_BUILDS.md) · [Validation](VALIDATION.md)
