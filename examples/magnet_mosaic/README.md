# Magnetic Mosaic

Standalone portrait Lua puzzle game for the Blocky Arcade rhythm button-state SDK. No firmware or audio changes.

Pull every magnet of the selected color one square in the selected direction. Obstacles, other colors and blocked magnets prevent movement. Match each color to its outlined target squares. Top tap cycles direction; top hold changes color; bottom tap pulls. Hold both for one second to restart the current unsolved puzzle. Bottom advances after victory. Grid grows from 3x3 to 4x4; up to three colors and fixed blockers. Scrambling uses verified reverse transitions from a solved target, with bounded search and a known solution path.

Unlimited levels, three-star efficiency ratings relative to the generated solution length (not a certified optimum), and persistent high scores. Reset returns to the device menu; puzzle progress is session-only.

## Build and install

From the repository root:

```sh
python3 tools/pack_game.py examples/magnet_mosaic/manifest.json magnet_mosaic-v1.arcade
```

Select INSTALL GAMES, connect to the arcade Wi-Fi and upload the raw package at http://192.168.4.1/. Requires firmware with the Rhythm profile (already in master). The game remains standalone, not a built-in catalog entry.

## Tests

```sh
bash examples/magnet_mosaic/run_tests.sh
```

Requires lua5.4, GCC/G++, Python 3. Local host validation: 1,600 generated boards, 5,294,480 checks, 120,000 stress ticks. The test runner also replays two 40-level solution traces and a long idle trace through the vendored interpreter and actual C++ runtime under its 80 KiB cap. CI must confirm that replay; physical LCD, device timing and free heap remain unverified.

Package SHA-256: `75e769dc6ad92d309321c4033eb4e4c55c54c7f56848b171d68a63a4ac7116ab`.
