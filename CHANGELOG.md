# Changelog

## v1.0.0-rc1 — 2026-12-29

- Native, self-contained Atari XEX launcher; BASIC is no longer needed to play.
- Retains the V0.9.3 game engine byte for byte.
- Reuses the custom title screen and resets all gameplay state on replay.
- Adds native game-over display, winner/draw handling and optional high-score persistence through H1: or D1:.
- Includes a reproducible Python build and CPU-level smoke tests.
- Successfully launched in Atari800 4.2.0 on Linux Mint; final persistent-record, replay and physical-hardware checks are pending.

## v0.9.3

- Custom ANTIC title screen with large pixel art and a white ball replacing the A in BRENNBALL.
- Colored game-mode selection.

## v0.9.2

- Randomized initial ball positions and directions.
- Safe spawn distance from active players.

## v0.9.1

- Game-over result screen, winner and draw detection.
- Shared high score, record sound and return to menu.

## v0.9.0

- POKEY sound effects for game start, bounces, spawning, hits and game over.

## v0.8.1

- Bitmap software balls, raising the maximum number of active balls to 16.
- Collision detection for software balls.

## v0.8.0

- Second hardware ball after 20 seconds.

## v0.7.x

- Timekeeping, individual points and colored live display.
- Compact binary loader and custom pixel font.

## v0.1–0.6

- Menu, arena, Player/Missile Graphics, native 6502 movement, bouncing ball and collision handling.
