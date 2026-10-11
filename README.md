# Homeward Bough

*A lumberjack's long way home.*

A cozy, chunky-pixel 2D platformer made in **Godot 4.7**. Barnaby, a lumberjack swept
south by a storm, hops from one earth-and-stone pillar to the next along an old ridge
path through a dense, sun-shafted jungle, dodging coconuts and racing the sunset
back to his lodge by the lake, where Moss the cat is waiting by the fire.

![Title screen](docs/title.png)
![Intro: the cabin by the lake](docs/intro_lake.png)
![Morning on the ridge path](docs/morning_pillars.png)
![Sunset over the coconut grove](docs/sunset_grove.png)
![Climbing the stone steps](docs/ridge_steps.png)
![Dusk at the cabin](docs/dusk_cabin.png)
![Ending: by the fire](docs/ending_fireside.png)

## Play

1. Open the project folder in Godot 4.7 or newer (Project Manager → Import → `project.godot`).
2. Press **F5**.

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move | A D / Arrows | D-pad / left stick |
| Jump (hold for higher) | W / Up | A |
| Drop through a hanging log | S / Down + Jump | Down + A |
| Chop | Space | X / B |
| Continue / skip (hold) | Enter | A |
| Pause | Esc / P | Start |

Mouse works in all menus too.

## The story so far

Pressing **Play** starts a short intro, about 30 seconds (tap **Enter** to move
on, hold it to skip): the cabin by the lake, the yearly raft trip south, the storm,
and Barnaby waking on a jungle cliff with the flood far below. The last shot
dissolves straight into the first step of the journey.

Walk through the cabin door at the end and the ending plays: Barnaby in his leather
wingback by the fire, Moss curled up in his lap, a mug of hot chocolate in his hand.

## The day passes as you travel

The hour follows your journey. You set off in golden afternoon light. The sun sinks
and blazes orange through the trunks over the coconut grove. By the time the jungle
thins out and the lake opens up beneath the last ledges, it's violet dusk: stars,
fireflies, the sun's reflection on the water, and lamplight in the cabin windows.

## Along the ridge path

- **Stone pillars** rise out of the flooded chasm: grass, rooty dirt, then boulders
  laced with coal, iron, copper, gold and the odd amethyst geode (watch them glint).
  Fall between them and you wake up at your last lantern.
- **Coconut palms** drop coconuts when you walk beneath them. Each one wiggles first,
  and its shadow on the ground below shows where it will land. Swing the axe to split
  it mid-air.
- **Giant leaves** bounce you up to the high ledges.
- **Rubble spires** grind and collapse if you dawdle. They settle back afterwards.
- **Vine-slung logs** ferry you over the big gaps. You can drop through them.
- **Lanterns** are checkpoints. Brush past one to light it.
- **Mangoes** don't do anything. They're just nice. The end card counts them.

Nothing is ever lost for good: three coconut bonks or a tumble into the chasm just
send you back to your last lantern.

## Settings

Every setting is one row in the menu and one value in `user://settings.cfg`:

| Setting | What it does |
| --- | --- |
| Music | 0–10 |
| Sounds | 0–10 |
| Sun rays | God rays and the glinting dust motes inside them |
| Ambience | Drifting leaves and dusk fireflies (landing bursts always play) |
| Shake | Screen shake on hits and hard landings |
| Fullscreen | Windowed or fullscreen |

## Under the bark

- **Pixel-perfect by construction.** The game renders at 320×180 and is integer-scaled
  with nearest filtering (`stretch/mode = viewport`). Everything, including rotating
  particles and shader effects, lands on the same chunky grid.
- **No image assets.** Sprites are text art in `scripts/core/sprites.gd`, one character
  per pixel. Pillars (a shared Voronoi boulder tile plus ores), trees and crowns, palms,
  ferns, the cabin and the fireside room are painted procedurally at load.
- **Two shaders do the scenery.** `shaders/backdrop.gdshader` draws the whole world
  behind the playfield in one full-screen pass with ordered dithering: sky, stars, sun,
  clouds, birds, snowy mountains, two ranks of misty pines, the lake with reflections,
  backlit jungle trunks, drifting mist, the glinting canopy roof and the forest floor.
  `shaders/god_rays.gdshader` is screen-space volumetric light: each pixel marches
  toward the sun across the rendered frame, so trunks, leaves, rock pillars and the
  lumberjack himself block the light and cast shafts of shadow through it.
  `scripts/core/daylight.gd` drives both, plus the world tint, from the journey.
- **The intro reuses the game's backdrop** with different parameters (storm, lake,
  canopy), so the cutscene and gameplay share one look.
- **Bitmap UI font.** All text uses the hand-made 3×5 font in `scripts/core/pixel_font.gd`.
- **Audio.** The lo-fi chiptune loop (76 BPM, swung, vinyl crackle, tape wobble) is
  composed by `tools/compose_music.py` and rendered offline, so it costs nothing at
  runtime. Sound effects are synthesised in a few milliseconds at boot.
- **Light on hardware.** It uses the Compatibility renderer, so it runs on almost anything.

```
scenes/main.tscn          entry scene
scripts/main.gd           wiring: layers, camera, game flow
scripts/autoload/         Settings (+ input map), Audio
scripts/core/             sprites, pixel font, particle bursts, daylight
scripts/player/           the lumberjack
scripts/world/            level layout and everything in it
scripts/ui/               HUD, menus, intro cutscene
shaders/                  backdrop, god rays
docs/                     screenshots (ignored by Godot)
tools/                    music composer, sprite previewer
```

### Tinkering

- Edit the route in `scripts/world/level.gd` (the `LAYOUT` table).
- Re-render the soundtrack: `python3 tools/compose_music.py` (needs numpy and ffmpeg).
- Preview sprite art: `python3 tools/preview_sprites.py sheet.png` (needs Pillow).
