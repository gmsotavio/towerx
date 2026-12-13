# Roadmap

Ideas for where Towerx can go next. Nothing here is promised or
scheduled; the order inside each section is a rough priority.

Suggested first steps: **tests and CI**, then **free headings** and
**departures**, then the **endless mode**.

## Gameplay: closer to real air traffic control

- **Free headings.** Planes fly only the 8 compass directions today. Real
  controllers give headings in 5° steps ("turn left heading 275"): set
  them with the analogue stick, or with the arrow keys held down. The
  change that does the most for the feel of controlling.
- **Departures as a game feature.** Only the Departure level has planes
  leaving, scripted by hand. Departures built into the game, taking off
  from the runways towards exit fixes at the sector edge, would let any
  level mix them with arrivals, making crossing traffic to manage.
- **Sector handoffs.** A plane must leave the sector at a given altitude
  and place, or the score suffers. The main job of a real area
  controller.
- **Holding.** A command to make a plane circle over a fix, to hold the
  queue for the final approach.
- **Weather.** Rain cells drifting across the scope that planes must be
  vectored around. They suit the PPI theme.
- **Emergencies.** Low fuel or an engine failure (squawk 7700) that calls
  for landing priority.

## Game modes

- **Endless mode.** Random traffic that keeps growing until a mistake.
  Fits the best score kept per level.
- **Local co-op.** Two gamepads, each controller working half of the
  sector and handing planes over to the other.
- **Replay.** Record a game and play it back fast, with the trails, to
  see where it went wrong.

## Sound and controllers

- **DualSense speaker and HD haptics over USB.** Over a cable the
  controller is a sound card: its speaker could play the radio clicks
  and alerts, and its two haptic actuators could play waveforms (a tick
  per sweep, a thump on touchdown). Needs a way to pick the output
  device, which LÖVE 11 lacks (a separate player process, or LÖVE 12).
  Not possible over Bluetooth on Linux.
- **Pilot voices.** Readbacks spoken with `espeak-ng` when installed. A
  robotic, old radio sound; needs an external program.
- **Ambience.** An optional low control room hum, and a sweep tick in
  the PPI theme.

## Tools and project

- **Tests and CI.** A headless test suite (all levels, plus scenarios for
  the radio, STCA, gamepad and sound) run by GitHub Actions on every
  push.
- **In-game level editor.** Click to place runways, obstacles and entry
  points, and save the `.cfg`.
- **Tutorial update.** It does not cover STCA, the radio, the themes or
  the gamepad yet.
- **Lua level files.** Levels as Lua tables instead of INI: comments,
  real lists and better checks, at the cost of compatibility with the
  original format and the need for a sandbox. Kept as INI for now.
