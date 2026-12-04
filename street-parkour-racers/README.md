# Street Parkour Racers

A complete car & bike parkour racing game for **mobile and desktop** browsers. Built as a single-page HTML5 game (canvas + WebAudio), converted from the original Godot 4.7 prototype. No external assets — every sprite, sound and track is procedural.

## Play it now

**Option A — GitHub Pages (free website, recommended):**
1. Repo Settings → Pages → Branch: `street-parkour-racers`, folder: `/root` *(or move the `street-parkour-racers/` folder contents to the repo root and use `/`)*.
2. Open: `https://arunk595032-star.github.io/GTV-6/street-parkour-racers/`

**Option B — local:**
```bash
git clone https://github.com/arunk595032-star/GTV-6.git
cd GTV-6
# open street-parkour-racers/index.html in any browser (double-click works too)
```

**Option C — any static host:** upload the three files (`index.html`, `game1.js`, `game2.js`, `game3.js`) to Netlify, Vercel, itch.io, or any web server.

## Features

| Feature | Detail |
|---|---|
| Vehicles | Car and Bike — switchable **mid-race** (V key / CAR-BIKE button). Bike: faster, quicker acceleration. |
| Tracks | HARBOR LOOP (harbor skyline) and SKY RAMP (high-altitude night city) |
| Parkour | Jump ramps launch you airborne — hold DRIFT for spin, hold NOS for flips. Trick points on landing. |
| Nitro | Boost with fuel bar, drains while used, refills slowly |
| Drift | Hold drift at speed for score; longer drift = more points |
| Coins | Collect along the track |
| Rivals | 1–3 AI rivals: BLAZE (fast), NOVA (medium), REX (slow) |
| Laps | 1 / 3 / 5 laps selectable |
| HUD | Lap, timer, live position, speed, coins, trick points, nitro bar |
| Best times | Saved per track + lap count (localStorage) |
| Audio | Procedural engine, nitro, drift, coins, countdown — no audio files |

## Controls

| Action | Desktop | Mobile |
|---|---|---|
| Gas | W / ↑ | GAS button |
| Brake | S / ↓ | BRK button |
| Steer | A / D / ← / → | ◀ ▶ buttons |
| Nitro | SHIFT | NOS |
| Drift (and air spin) | SPACE | DRIFT |
| Air flips | SHIFT (in air) | NOS (in air) |
| Switch car/bike | V (mid-race) | CAR/BIKE button |
| Respawn | R | — |
| Pause | ESC | II button |

## Files

| File | Purpose |
|---|---|
| `index.html` | Shell: menu, HUD, pause, results, touch controls |
| `game1.js` | Utilities, procedural audio, config, track builder (2 tracks) |
| `game2.js` | Game state, input (keyboard + touch), physics, parkour air system, rival AI |
| `game3.js` | Pseudo-3D renderer, HUD updates, game flow, main loop |

## Tech notes

- Pseudo-3D road rendering (segment projection with curves, hills, fog) following the technique documented in the MIT-licensed [jakesgordon/javascript-racer](https://github.com/jakesgordon/javascript-racer).
- Fixed-timestep-friendly update loop driven by `requestAnimationFrame`.
- Touch detection: on-screen controls auto-appear on touch devices; keyboard always works.
- Best times persist via `localStorage` (graceful fallback if unavailable).

## From the original prototype

This started as a Godot 4.7 project (see the original zip: menu, 2 tracks, 3 rivals, laps, nitro). This version is the complete cross-platform build: adds mobile touch controls, parkour jumps/flips/spins, coins, drift scoring, procedural audio, pause/results screens, and best-time saving.
