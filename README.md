# Towerx ATC Game

An air traffic control game on an old radar scope. Guide the planes to
the runways at the right altitude and heading, keep them apart, and do
not let them crash or leave your sector.

Towerx was written in 2010 by Julian Wienand in Python 2 with
[pygame](https://www.pygame.org/) and published on
[SourceForge](https://sourceforge.net/projects/towerx/).
This version was ported to Python 3 and then to
[LÖVE](https://love2d.org/) and Lua, with the original game's bugs
fixed, a radar display in the style of real ATC consoles, sound and
gamepad support. See [History](#history).

![ARTS theme: green phosphor scope over Lago Maggiore, with two planes in a short term conflict alert](docs/screenshots/arts.png)

| PPI theme | Modern theme |
|---|---|
| ![PPI theme: round amber tube](docs/screenshots/ppi.png) | ![Modern theme: blue-grey raster console](docs/screenshots/modern.png) |

## Features

- **Radar scope:** a line-drawn video map, range rings, a rotating sweep
  painting fading returns, data blocks with callsign, altitude, speed
  and heading in degrees, and lists for aircraft and messages.
- **Three display themes:**
  - `arts`: green phosphor console of the 1970s to the 1990s.
  - `ppi`: round amber tube of the 1950s to the 1970s, with plaques
    instead of data blocks.
  - `modern`: today's raster consoles, with colours and windows.
- **ATC phraseology:** every command shows as a radio call ("AF1581 TURN
  LEFT HEADING 270"). Pilots confirm with microphone clicks, and a
  plane without radio contact (NORDO) stays silent.
- **Short term conflict alert (STCA):** planes that will come into
  conflict within 10 seconds are flagged, with a double beep, before
  the conflict alarm goes off.
- **Sound:** event sounds come from the side of the sector where they
  happen. The volume is adjustable and remembered.
- **Gamepads:** Xbox, PlayStation, Nintendo and other controllers, with
  the on-screen help in the controller's own button names. The triggers
  are pressure sensitive, and the controller rumbles on crashes,
  landings and conflicts.
- **DualSense extras:** adaptive triggers that stiffen near the ground
  and vibrate in a conflict, and a light bar that follows the theme
  and the alerts.
- **Any screen:** widescreen, resizable window, high DPI and 4K, with
  ALT+ENTER for fullscreen.
- **Best score kept for each level.**

## Getting started

Install [LÖVE 11.x](https://love2d.org/), for example:

```sh
sudo apt install love       # Debian, Ubuntu
sudo pacman -S love         # Arch
sudo xbps-install love      # Void
brew install --cask love    # macOS
```

On Windows, use the installer from love2d.org.

Then, inside the project folder:

```sh
love .                    # continue with the last level played (the tutorial at first)
love . lago               # play a given level
love . --list             # list the levels in campaign order
love . --theme ppi        # choose the display theme (arts, ppi, modern)
love . --help             # show the usage
```

`./towerx.sh` does the same as `love .`. After a level is passed, R
goes to the next one.

## Controls

### Keyboard and mouse

| Action | Keys |
|---|---|
| Start / pause | SPACE or B |
| Select a plane | mouse click, TAB, SHIFT+TAB |
| Heading | arrow keys; W A S D for the diagonals (NE, SE, SW, NW) |
| Altitude (100 ft steps) | + and -, or the mouse wheel |
| Speed | 1 to 9 |
| Restart / next level | R |
| Sound on/off, volume | N or M; `,` and `.` |
| Display theme | T |
| Fullscreen | ALT+ENTER |
| Game speed | F10 reset, F11 slower, F12 faster |
| Quit | ESC or Q |

Some levels have special keys of their own, explained in their briefing.

### Gamepad

| Action | Xbox and others | PlayStation | Nintendo |
|---|---|---|---|
| Heading | left stick or D-pad | left stick or D-pad | left stick or D-pad |
| Altitude | A / B, RT / LT | ✕ / ○, R2 / L2 | A / B, ZR / ZL |
| Speed | Y / X | △ / □ | Y / X |
| Next / previous plane | RB / LB | R1 / L1 | R / L |
| Start / pause | START | OPTIONS | + |
| Restart / next level | BACK | SHARE / CREATE | - |

The triggers step the altitude faster the harder they are pulled. Two
D-pad arrows together give a diagonal.

**DualSense on Linux:** rumble works out of the box. The adaptive
triggers and the light bar need access to the controller's `hidraw`
device. If they do nothing, add a udev rule that gives your user
access to Sony controllers (vendor `054c`); Steam's udev rules already
do this.

## Configuration

The game keeps its settings in `towerx.conf` in LÖVE's save folder, for
example `~/.local/share/love/towerx/towerx.conf` on Linux. The file in
the project folder only holds the defaults.

| Setting | Meaning |
|---|---|
| `width`, `height`, `fullscreen` | window; the size is remembered when the window is resized |
| `level` | the level that `love .` continues with |
| `theme` | display theme |
| `sound`, `volume` | sound on (1) or off (0), volume from 0 to 10 |
| `[scores]` | best score of each level |

## Levels

| Stage | Levels |
|---|---|
| Tutorial | `tutorial`, `tutorial2` |
| Malta | `welcometomalta`, `summerholidays`, `notresponding` |
| Lago Maggiore | `lago`, `departure`, `oldtimes` |
| London | `heathrow`, `thequeen` |
| Iceland | `island`, `deadengine`, `volcanicash` |
| Montreal | `montreal` |

### Writing a level

A level is an INI file in `levels/`, in the same format as the original
game:

```ini
[map]
pxco = 655,668
pyco = 473,520
ptag = l,l
pdis = 5,5
pdir = 3,4
palt = 300,300
ground = 100

[level]
name = Summer Holidays
unlocks = notresponding
description = This summer Malta is a popular travel destination.

[messages]
l1 = This should be your first challenge.

[mission]
script = scripts/summerholidays

[game]
map = malta.png,maltab.png
nplanes = 10
tact = 12
warndis = 50
speed = 0.5
```

| Key | Meaning |
|---|---|
| `pxco`, `pyco` | positions of the special points (runways and obstacles) |
| `ptag` | `l` runway, `d` obstacle |
| `pdis` | radius of each point |
| `pdir` | runway heading: 1 N, 2 E, 3 S, 4 W, 5 NE, 6 SE, 7 SW, 8 NW |
| `palt` | runway altitude, or obstacle height |
| `ground` | ground altitude |
| `unlocks` | the next level |
| `l1` to `l4` | briefing lines |
| `script` | mission script, in `levels/` without `.lua` |
| `map` | background frames, shown in turn |
| `nplanes` | number of random planes |
| `tact` | game ticks per second |
| `warndis` | distance of the conflict alert |
| `speed` | game speed |

Lines starting with `;` or `#` are comments.

Planes with fixed positions go in `[splanes]` (`planex`, `planey`,
`planedir`, `planenum`, `planetag`, `planealt`, `planespeed`). The tag
`dummy` makes a plane without radio contact.

The mission script is Lua. It returns a table with two optional
functions, both receiving the game object `g`:

```lua
return {
	update = function(g) end,   -- called every tick while the game runs
	ispassed = function(g)      -- "yes" (passed), "no" (failed) or nil
		if g.landed >= 7 then return "yes" end
		if g.lost + g.dead > 3 then return "no" end
	end,
}
```

- **Fields:** `g.planes` (each with `num`, `x`, `y`, `heading`, `speed`,
  `alt`, `altTarget`, `state`, `tag`), `g.landed`, `g.lost`, `g.dead`,
  `g.stime`, `g.width`, `g.height`.
- **Methods:** `g:addPlane{...}`, `g:selected()`, `g:keyDown(key)`,
  `g:distance(a, b)`, `g:log(text)`,
  `g:killPlane(plane, "landed"|"lost"|"dead", sound, message)`.

## Project layout

| Path | Contents |
|---|---|
| `main.lua`, `conf.lua` | LÖVE entry point, command line, settings |
| `src/game.lua` | game logic and input |
| `src/radar.lua` | radar scope display |
| `src/themes/*.lua` | display themes |
| `src/vfont.lua`, `src/rfont.lua` | stroke font for the scope, raster font for the modern theme |
| `src/sfx.lua` | sound effects made in code |
| `src/dualsense.lua` | DualSense adaptive triggers and light bar, through SDL |
| `src/ini.lua`, `src/util.lua` | INI reader and writer, helpers |
| `levels/` | levels, their maps and mission scripts |
| `sound/`, `images/` | the original game's sounds and images |

The [changelog](changelog) lists the changes from version to version,
and the [roadmap](ROADMAP.md) collects ideas for what could come next.

## Contributing

Contributions are welcome: bug reports, levels, fixes and features. The
[roadmap](ROADMAP.md) has ideas to start from, and
[AGENTS.md](AGENTS.md) records the project's decisions and the reasons
behind them.

- **Commit messages follow [Conventional
  Commits](https://www.conventionalcommits.org/):** `type(scope): summary`,
  at most 50 characters, in lower case, for example
  `feat(gamepad): add rumble` or `fix(sound): alarm silent after a pause`.
  - The `git log` is the changelog: the title alone should say what
    changed. A `feat` says what was added, in the imperative; a `fix`
    names the bug it removes. The details go in the body.
  - Types: `feat`, `fix`, `docs`, `refactor`, `perf`, `test`, `build`,
    `chore`.
  - Scopes in use: `radar`, `themes`, `sound`, `input`, `gamepad`,
    `cli`, `levels`, `menu`. Scopes name areas of the game, not devices: the
    DualSense extras are `gamepad`.
  - A `!` after the type or scope marks a change that breaks something
    (`feat(cli)!: ...`).
- **One commit per feature or fix,** so each can be reviewed, reverted or
  moved on its own. A fix to a change that is not merged yet goes into
  that change's commit, not into a new one.
- **Keep the original game's behaviour** unless the change is meant to
  alter it, and keep levels in the original INI format.
- **Before sending a change,** play a few levels with it, and check that
  `love . --list` still works.

## Authors

- **Julian Wienand:** original game (2010–2011).
- **Otavio Gomes** (<otaviogomes@protonmail.com>): Python 3 port,
  Lua/LÖVE port and new features (2026).

## History

The original game lives at
[sourceforge.net/projects/towerx](https://sourceforge.net/projects/towerx/)
("Towerx ATC Game"). Its Subversion history, from version 0.0.3 (July
2010) to 0.1.9.5 (September 2011), was imported into this repository
with `git svn` and is kept intact at the start of the log. The original
project has seen no changes since 2011 and no longer appears to be
maintained.

On top of it, this repository:

1. ports the game from Python 2 to Python 3;
2. rewrites it in Lua with LÖVE, as close to the original as possible;
3. fixes the original's bugs, one commit each;
4. adds the new display, sound, gamepad and other features.

## License

GPL version 3, see [gpl.txt](gpl.txt).
Original game © 2010 Julian Wienand; ports and new features © 2026
Otavio Gomes.
