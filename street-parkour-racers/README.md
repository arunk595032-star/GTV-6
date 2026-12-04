# Street Parkour Racers

A complete GTA-V-style arcade street racing game for Godot 4.7.
100% procedural: no external models, textures or audio files needed.
Works on desktop (Windows/Linux/macOS), mobile (Android/iOS) and web.

## Quick start

1. Install Godot 4.7 (standard edition, not .NET).
2. Open Godot -> Import -> select `project.godot` from the
   `street-parkour-racers` folder -> Import & Edit.
3. Press F5 (Play).

## Features

- 2 tracks: HARBOR LOOP and SKY RAMP (with stunt ramps)
- Cars AND bikes, swappable mid-race (V key / SWAP button)
- 3 AI rivals (BLAZE, NOVA, REX) with different skill levels
- 1 / 3 / 5 lap races, 3-2-1 countdown, live position ranking
- Nitro with recharging fuel bar, handbrake drifting, speed-based camera FOV
- Procedural city environment, sky, barriers, lane markings
- Procedural engine sound (no audio files)
- Best times saved per track and lap count (user://best_times.json)
- Mobile: on-screen multi-touch controls, shown automatically on touch devices
- Desktop: keyboard controls; mouse also works on touch buttons
  (Emulate Touch From Mouse is enabled in Project Settings)

## Desktop controls

| Key | Action |
|-----|--------|
| W / UP | gas |
| S / DOWN | brake / reverse |
| A / D or LEFT / RIGHT | steer |
| SPACE | handbrake (drift) |
| SHIFT | nitro |
| V | swap car <-> bike (mid-race) |
| R | respawn on track |
| ESC or P | pause |
| T | toggle on-screen touch controls (testing) |

## Mobile controls

On touch devices the on-screen controls appear automatically during a race:
steer < / > (bottom-left), GAS / BRK (bottom-right), NITRO / DRIFT above them,
and SWAP / RESET / pause at the top. Multi-touch supported. The project is
landscape-locked for handhelds.

## Project layout

    street-parkour-racers/
      project.godot              project settings
      scenes/main.tscn           main scene (root node + main.gd)
      scripts/main.gd            game flow, menu, HUD, camera, input, race logic
      scripts/vehicle.gd         car/bike physics + visuals (class Vehicle)
      scripts/racer.gd           player/AI racer state, AI driving (class Racer)
      scripts/track_data.gd      track waypoints (class TrackData)
      scripts/world_builder.gd   environment, ground, road, city (class WorldBuilder)
      scripts/engine_sound.gd    procedural engine sound (class EngineSound)
      scripts/touch_controls.gd  mobile on-screen buttons (class TouchControls)
      README.md                  this file

## Exporting

- Desktop: Project -> Export -> add Windows/Linux/macOS preset -> install
  export templates -> Export.
- Android: install OpenJDK 17 and the Android SDK (Platform-Tools 35.0.0+,
  Build-Tools 35.0.1, Platform 35, NDK r28b), set Java SDK Path and Android
  SDK Path under Editor Settings -> Export -> Android, then add an Android
  export preset and export APK/AAB.
- iOS: export from a Mac with Xcode. Add an iOS preset, fill in App Store
  Team ID and a unique Bundle Identifier (e.g. com.yourname.spr), export
  and build in Xcode.
- Web: add a Web preset and export; works with the mobile renderer.

## Tuning tips

- Vehicle power / grip / steering: scripts/vehicle.gd (_physics_process)
- AI difficulty: AI_SKILLS in scripts/main.gd, cornering logic in racer.gd
- Track shapes: scripts/track_data.gd
- City density / colors: scripts/world_builder.gd

## References

- Godot input docs: https://docs.godotengine.org/en/stable/tutorials/inputs/input_examples.html
- Exporting for Android: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html
- Exporting for iOS: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html
- Godot demo projects: https://github.com/godotengine/godot-demo-projects
