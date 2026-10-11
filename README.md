# Homeward Bough

*A lumberjack's long way home.*

A cozy, chunky-pixel 2D platformer made in **Godot 4.7**. A tired lumberjack hops
branch to branch across a warm, sun-shafted jungle canopy, dodging coconuts, on his
way back to a little log cabin with the kettle on.

![Title screen](docs/title.png)
![The coconut grove](docs/grove.png)
![Home at last](docs/home.png)

## Play

1. Open the project folder in Godot 4.7 or newer (Project Manager → Import → `project.godot`).
2. Press **F5**.

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move | Arrows / A D | D-pad / left stick |
| Jump (hold for higher) | Z / Space / Up / W | A |
| Drop through a branch | Down + Jump | Down + A |
| Chop | X / J / C | X / B |
| Pause | Esc / P | Start |

Mouse works in all menus too.

## What's in the canopy

- **Branches** are one-way. You can always jump up through them.
- **Coconut palms** drop coconuts when you walk beneath them. Each one wiggles first,
  and its shadow on the branch below shows where it will land. Swing the axe to split
  it mid-air.
- **Giant leaves** bounce you up to the high branches.
- **Pale, cracked wood** creaks and gives way if you dawdle. It grows back.
- **Vine-slung logs** ferry you over the big gaps.
- **Lanterns** are checkpoints. Brush past one to light it.
- **Mangoes** don't do anything. They're just nice. The end screen counts them.

Nothing is ever lost for good: three coconut bonks or a tumble out of the trees just
send you back to your last lantern.

## Settings

Every setting is one row in the menu and one value in `user://settings.cfg`:

| Setting | What it does |
| --- | --- |
| Music | 0–10 |
| Sounds | 0–10 |
| Sun rays | God rays and the glinting dust motes inside them |
| Leaves | Ambient drifting leaves (landing bursts always play) |
| Shake | Screen shake on hits and hard landings |
| Fullscreen | Windowed or fullscreen |

## Under the bark

- **Pixel-perfect by construction.** The game renders at 320×180 and is integer-scaled
  with nearest filtering (`stretch/mode = viewport`). Everything, including rotating
  particles and shader effects, lands on the same chunky grid.
- **No image assets.** Sprites are text art in `scripts/core/sprites.gd`, one character
  per pixel. Branches, palms, trunks, ferns and the cabin are painted procedurally at
  load, each into a single texture.
- **Two shaders do the scenery.** `shaders/backdrop.gdshader` draws the whole parallax
  jungle (sky, sun, three foliage layers) in one full-screen pass with ordered dithering.
  `shaders/god_rays.gdshader` adds the light shafts and motes.
- **Bitmap UI font.** All text uses the hand-made 3×5 font in `scripts/core/pixel_font.gd`.
- **Audio.** The lo-fi chiptune loop (76 BPM, swung, vinyl crackle, tape wobble) is
  composed by `tools/compose_music.py` and rendered offline, so it costs nothing at
  runtime. Sound effects are synthesised in a few milliseconds at boot.
- **Light on hardware.** It uses the Compatibility renderer, so it runs on almost anything.

```
scenes/main.tscn          entry scene
scripts/main.gd           wiring: layers, camera, game flow
scripts/autoload/         Settings (+ input map), Audio
scripts/core/             sprites, pixel font, particle bursts
scripts/player/           the lumberjack
scripts/world/            level layout and everything in it
scripts/ui/               HUD and menus
shaders/                  backdrop, god rays
tools/                    music composer, sprite previewer
```

### Tinkering

- Edit the route in `scripts/world/level.gd` (the `LAYOUT` table).
- Re-render the soundtrack: `python3 tools/compose_music.py` (needs numpy and ffmpeg).
- Preview sprite art: `python3 tools/preview_sprites.py sheet.png` (needs Pillow).
