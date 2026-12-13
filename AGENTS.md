# AGENTS.md

Guidance for anyone changing this repository, human or AI agent. It
records the decisions taken so far and the reasons for them. User-facing
documentation is in the [README](README.md); ideas for later are in the
[roadmap](ROADMAP.md).

## Project

Towerx ATC Game: an air traffic control game. The original was written
in 2010–2011 by Julian Wienand in Python 2 with pygame
([SourceForge](https://sourceforge.net/projects/towerx/)), and is no
longer maintained. Otavio Gomes ported it to Python 3, then to Lua on
LÖVE 11.x, and keeps adding features. License: GPL v3.

## Git history

The history is meant to be read as the changelog. Keep it clean.

- **Layers, in order:**
  1. The original SVN history, imported with `git svn`. Never rewrite
     it. The `git-svn` remote ref stays.
  2. The Python 3 port.
  3. `refactor!: rewrite the game in Lua with LÖVE`, a faithful port.
  4. One `fix` commit per bug or quirk of the original game.
  5. The new features, one commit each.
- **[Conventional Commits](https://www.conventionalcommits.org/):**
  `type(scope): summary`.
  - The title is **at most 50 characters**, in lower case, and alone says
    what changed. A `feat` says what was added, in the imperative ("add
    volume control"); a `fix` names the bug it removes ("conflict alarm
    silent after a pause"). Details go in the body, wrapped at 72.
  - Types: `feat`, `fix`, `docs`, `refactor`, `perf`, `test`, `build`,
    `chore`. `!` marks a breaking change (`feat(cli)!: ...`).
  - Scopes name **areas of the game, not devices**: `radar`, `themes`,
    `sound`, `input`, `gamepad`, `cli`, `levels`, `menu`. DualSense work
    is `gamepad`. No scope when the change spans the whole game.
- **One commit per feature or fix.** A fix to work that is not merged
  yet goes into the commit that introduced the bug (fixup and rebase),
  not into a new commit. New features are tried on a branch first and
  merged when the maintainer has tested them.
- **No `Co-Authored-By` trailers** or other AI attribution in commits.
- **History rewrites and force pushes** of `master` have been accepted
  while the project is experimental, but only when the maintainer asks
  for them each time. Use `git push --force-with-lease`.
- Commit or push only when asked.

## Design decisions

- **Faithful port first.** The Lua version keeps the original game's
  behaviour; deviations are deliberate commits (fixes or features).
- **Levels stay in INI** (`levels/*.cfg`, the original format, read by
  `src/ini.lua` like Python's ConfigParser: no inline comments). Level
  files written for the original game must keep working, people
  without programming knowledge can write them, and loading a
  downloaded level never runs code. Mission scripts are Lua, because
  the original ones were Python code anyway. Moving levels to Lua
  tables was considered and postponed (see the roadmap).
- **Command line instead of the level manager screen:**
  `love . [level] [--list] [--theme t] [--help]`.
- **Look:** an old ATC radar console, not a "game" look. Widescreen.
  Normal traffic is a square, NORDO (`dummy` tag) a cross. Thin,
  pixel-exact lines.
- **Display themes** in `src/themes/*.lua` (`arts`, `ppi`, `modern`),
  chosen with `--theme` or T and saved as `theme` in `towerx.conf`.
- **Sounds made in code** (`src/sfx.lua`) instead of new sound files. The
  radio uses clean microphone clicks; a noisy squelch and a voice-like
  murmur were tried and rejected as annoying. Event sounds are panned
  to the side of the sector where they happen (mono sources, distance
  model "none").
- **Gamepads:** generic support through LÖVE's gamepad API. The help on
  screen uses the controller's own button names, picked by USB vendor
  id (Sony `054c` PlayStation, Nintendo `057e`, everything else Xbox
  names). SDL 2 maps Nintendo buttons by label, so "a" is the A button
  on every make.
- **DualSense extras** (adaptive triggers, light bar) go straight to SDL
  through LuaJIT's FFI (`src/dualsense.lua`), because LÖVE 11 does not
  expose them. Everything there must fail silently: no FFI, an old SDL
  or another controller means the calls do nothing.
- **Settings** live in `towerx.conf` in LÖVE's save folder (identity
  `towerx`); the file in the project only holds defaults.

## Code notes

- The game runs in a virtual 1000×780 sector at a fixed rate of `tact`
  ticks per second; drawing is interpolated between ticks.
- `src/radar.lua`: `view.s` is the sector scale, `view.ts` the text
  scale, `view.px` the whole-pixel line step for 4K and high DPI. Line
  widths go through `lw(px)`.
- The phosphor persistence uses an `rgba16f` canvas with a proportional
  fade in a shader (8-bit vertex colours turned the amber red as it
  faded), with an 8-bit fallback. Shaders are compiled on first use,
  because `--list` and `--help` run without a window.
- The PPI theme masks the tube with a stencil: canvases used for
  screenshots need `{ canvas, stencil = true }`.
- LÖVE counts joystick instance ids from 1 and SDL from 0: subtract 1
  before calling SDL.
- DualSense effects report (SDL's `DS5EffectsState_t`, 47 bytes): byte 0
  holds the enable bits (`0x04` right trigger, `0x08` left), the right
  trigger effect is at offset 10, the left at 21, 11 bytes each. Modes:
  `0x05` off, `{0x01, start, force}` resistance, `{0x06, frequency,
  strength, start}` vibration.
- On Linux the adaptive triggers and the light bar need access to the
  controller's `hidraw` device (a udev rule); rumble works without it.
  Over Bluetooth the controller's speaker and HD haptics are not
  available.

## Testing

There is no test suite in the repository yet (it is on the roadmap).
Until then:

- Run the game headless with `SDL_VIDEODRIVER=offscreen love .` from a
  small harness that loads `main.lua`, plays every level for a while and
  checks that nothing raises an error.
- Give the harness its own LÖVE identity (for example `towerx-test`), so
  the player's `towerx.conf` is never touched.
- Check `love . --list` and `love . --help`, which run without a window.
- Screenshots for visual changes: draw into a canvas and save it with
  `ImageData:encode("png", ...)`.
- Features that need hardware (rumble, adaptive triggers, light bar)
  can be checked with a mocked backend (`dualsense.setBackend`), but
  the feel must be confirmed by the maintainer on the real controller.

## Documentation

- Repository documents are in English: `README.md`, `ROADMAP.md`, this
  file, the `changelog`, code comments and commit messages.
- The README holds what players and contributors need, including the
  contribution rules. This file holds the reasons behind decisions.
- Update the README, the `changelog` and the `keys` file when a change
  affects what players see or press.
