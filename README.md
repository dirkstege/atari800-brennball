# BRENNBALL — Survival Arcade

**An original arcade game for the Atari 800 XL by STEGEMANN SOFTWARE.**

Stay alive. Dodge the balls. Every 20 seconds, another ball enters the arena. How long can you survive?

BRENNBALL is the second Atari game from STEGEMANN SOFTWARE, following *Tractor Challenge*. Its game engine and standalone launcher are written in 6502 assembly for a classic 8-bit arcade experience.


<p align="center">
  <img src="screenshot/Brennball%20in%20der%20Retro-Arena.png" width="360" alt="BRENNBALL Cover">
</p>

## Screenshots

<p align="center">
  <img src="screenshot/scrennshot1.png" width="32%" alt="Screenshot 1">
  <img src="screenshot/scrennshot2.png" width="32%" alt="Screenshot 2">
  <img src="screenshot/scrennshot3.png" width="32%" alt="Screenshot 3">
</p>

## Play

Open the included `BRENNBALL.XEX` in an Atari 8-bit emulator or compatible XEX loader. No Atari BASIC or separate BIN file is required.

On Linux with Atari800:

```bash
atari800 -pal -nobasic -H1 "$PWD" -hreadwrite -kbdjoy0 -kbdjoy1 -run BRENNBALL.XEX
```

If you do not need persistent high scores:

```bash
atari800 -pal -nobasic -run BRENNBALL.XEX
```

## Game rules

- Press **1** for single-player mode or **2** for two-player mode.
- Move your character in any of eight directions to avoid the white balls.
- You earn one point for every full second you survive.
- The first ball is already moving when the game begins. Another ball appears every 20 seconds, up to 16 balls in total.
- Balls bounce off the arena walls and have randomized starting positions and directions.
- A player hit by a ball is eliminated. In two-player mode, the other player continues until hit; the longer survivor wins.
- Press FIRE or any key on the GAME OVER screen to return to the menu.

## Controls

| Mode | Movement |
| --- | --- |
| Original Atari 800 XL | Joystick ports 1 and 2 |
| Atari800 emulator | Configured keyboard joysticks or connected controllers |

For keyboard play, enable both keyboard joysticks in the emulator's controller settings and assign the keys you prefer. One possible numeric-keypad layout is shown below.

| Direction | Player 1 (green) | Player 2 (red) |
| --- | --- | --- |
| Up | Numpad 8 | Numpad / |
| Down | Numpad 2 | Numpad 5 |
| Left | Numpad 4 | Numpad 7 |
| Right | Numpad 6 | Numpad 9 |

The `-kbdjoy0` and `-kbdjoy1` options enable keyboard joystick emulation. The key assignments are controlled by Atari800, not by the game.

## Features

- Single-player and simultaneous two-player survival modes
- Custom pixel-art title screen, including a ball in place of the letter A
- Color-coded players and live scoring
- 320 × 192 playfield with Player/Missile Graphics and bitmap balls
- Up to 16 independently moving balls
- Randomized spawns with a safety distance from active players
- POKEY sound effects for bounces, new balls, hits and game over
- Winner, draw and high-score display
- Replay without restarting the emulator

## High scores

BRENNBALL stores one shared high score in the two-byte file `BRENNBAL.HI` when a writable device is available. Atari800 uses `H1:`; if no H: handler exists, the launcher attempts `D1:`. If writing fails, the current high score is retained in memory for the session.

Use the first launch command above if you want to keep the record between emulator sessions. Existing V0.9.3 high-score files are compatible with this release.

## Technical details

| Item | Implementation |
| --- | --- |
| Target | Atari 800 XL / XL-XE compatible hardware, 64 KB RAM |
| Timing | PAL, 50 Hz |
| Language | 6502 assembly |
| Video | ANTIC/GTIA, custom display lists and Player/Missile Graphics |
| Audio | POKEY |
| Executable | Standalone Atari XEX, 7,370 bytes |
| Release | v1.0.0-rc1 |

The timing is tuned for PAL. Original hardware and DOS compatibility are intended but have not yet been comprehensively tested. Under an 8.3 Atari DOS filesystem, the executable may be renamed to `BRENNBAL.XEX`.

## Build from source

A standard Python 3 installation is sufficient. No third-party Python packages are needed.

```bash
python3 build_xex.py
```

The new executable is written to `dist/BRENNBALL.XEX`. The project includes a compact 6502 assembler supporting the instructions and directives used in the source files. Its output for the original game engine matches the previously tested V0.9.3 binary byte for byte.

Run the CPU-level smoke tests:

```bash
python3 tools/test_xex.py
```

These tests cover executable loading, the title and arena memory layout, engine calls, both game modes, ball spawning, result formatting, record handling and restarting. The OS clock and I/O are simulated; the tests do not replace actual Atari video, audio or timing tests.

## Source layout

```text
BRENNBALL.XEX          Ready-to-run game
BRENNBALL.LST          Original BASIC game and title data (V0.9.3)
BRENNBALL.BIN          Original game-engine reference binary (V0.9.3)
build_xex.py           Reproducible XEX builder
src/                   6502 game engine, software balls, sound and RNG
native/                Standalone launcher and generated graphics data
tools/                 Portable assembler and CPU-level tests
```

## Release status

The standalone release runs quickly and smoothly in Atari800 4.2.0 on Linux Mint. Final verification of persistent high scores, replay, and behavior on physical hardware is still pending. For that reason, this first standalone build is labeled **v1.0.0-rc1**.

See [CHANGELOG.md](CHANGELOG.md) for the development history and [README.de.md](README.de.md) for the German technical notes.

---

**STEGEMANN SOFTWARE — Dirk Stegemann, 2026**
