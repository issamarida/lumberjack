# Homeward Bough

*A lumberjack's long way home.*

A cozy, chunky-pixel 2D platformer made in **Godot 4.7**, for one player or a crew of four.
A storm wrecks the raft Barnaby and his old crew take south every autumn. They wake on a
riverbank, carvings scattered in the mud, and the only way back to the cabin by the lake
(and to Moss the cat, minding the kettle) is the old path north: eight levels of plains,
storm, village, waterfall, dream, giants, caves and sunlit forest.

![Title screen](docs/title.png)
![The lobby: four stumps, four lumberjacks](docs/lobby.png)
![Intro: waking on the riverbank](docs/intro_riverbank.png)

## Play

1. Open the project folder in Godot 4.7 or newer (Project Manager → Import → `project.godot`).
2. Press **F5**.

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move | A D / Arrows | D-pad / left stick |
| Jump (hold for higher) | W / Up | A |
| Drop through a hanging log | S / Down + Jump | Down + A |
| Chop / talk | Space | X / B |
| Continue / skip (hold) | Enter | A |
| Pause | Esc / P | Start |

Mouse works in all menus too. Signs in the world show each player their own buttons.

## Solo or a crew of four

The title menu offers **Play Solo**, **Create Room**, **Join Room**, **Settings** and **Quit**.

- **Play Solo** plays the campaign as one lumberjack: Barnaby, three hearts, and a lantern
  to wake at if you tumble. If you've got a save, you can continue from the last level you
  completed.
- **Create Room** asks for your name and opens a lobby. You're Barnaby; up to three friends
  join from their own computers as his old crewmates, **Hilde** (pom-pom cap, blonde braid),
  **Pip** (the apprentice, with an axe a size too big) and **Otto** (the lanky carver with a
  beard down to his belt). The lobby shows one line for friends to type in, e.g.
  `192.168.1.20:7777`, and announces the room on your local network once a second.
  Everyone says they're ready, then the host starts (alone, if they like).
- **Join Room** lists rooms found on your network, or takes a typed address. Over the
  internet the host forwards UDP port 7777 (7778 is used to find rooms on a LAN). Friends
  who arrive mid-level wait in the lobby and appear at the start of the next level.

In a room every player has their own screen and camera at the same crisp zoom. Off-screen
teammates show as small arrows in their flannel colour. You can stand on each other's heads
to reach high spots. Checkpoints, mangoes and carvings are shared (the end card still knows
who found what). Fall behind, fall out or run out of hearts, and you float to your crew as
a glowing dandelion seed that pops when a teammate touches it; if everyone's a seed at
once, the crew regroups at the last lantern. A room never pauses: the pause menu just tucks
your lumberjack safely aside. Cutscenes play on every screen, anyone can move the text on,
and only the host can skip.

## Chop-boost

Chop something that's falling while you're in the air (a coconut, storm debris, a twig, a
stalactite, a shooting star) and the axe launches you upward, the same height every time
(about two thirds of a jump). Chain them to cross gaps no jump could: a little freeze, a
burst of wood chips, a note that climbs the scale with each link, and a pixel "X3" over
your head. Whatever you need to make a chain never runs out, one per lumberjack in the run.

## The long way home

1. **Grassy Plains**, golden afternoon. The original ridge path, re-themed: rolling hills,
   wildflowers, red bounce mushrooms (jump as you land for a higher bounce), coconut palms.
   It ends with a lesson in chopping in the air, and a black storm rolling in.
2. **Destroyed Forest**, night storm. Snapped trunks, cracked logs that snap under you,
   lightning on marked scorch spots, a canopy coming down in pieces, and a forest toppling
   behind you in a final chase into the dawn.
3. **Storm Village**, a grey morning that clears. Four villagers, four favours in any order:
   a cat on the highest roof, timber across the mill pond, raft planks for the bridge, food
   for the winter. The village mends as you help, and the elder opens the north gate.
4. **Waterfall Cliffside**, bright midday. A vertical climb beside the falls, timed to the
   water pouring from the cliff. At the top, the first sight of home.
5. **Mushroom Trip**, endless purple night. They were too hungry to be fussy. Platforms
   come and go on the beat in a shimmering dreamworld, and a giant Moss naps across the sky.
6. **Giants' Village**, misty morning. Barnaby insults the giants' axework and the axes
   start flying: spinning ones to dodge, flat ones to ride. The chief takes a carving in
   trade and sharpens every axe on his great whetstone (a wider swing from then on).
7. **Crystal Cave**, underground. A memory level: your lantern shows your boots and not
   much else; every few seconds the great crystals flash and you see the way, then jump
   from memory. Deeper down, you wake the crystals with your axe.
8. **Sunny Forest**, afternoon to sunset to dusk. The finale remixes everything, a friendly
   giant ferries the crew over the widest chasm, and the day runs out as you reach the lake,
   the homestead, and the fire.

![Level 1: the plains](docs/l1_plains.png)
![Level 1: the storm front](docs/l1_storm_front.png)
![Level 2: lightning in the destroyed forest](docs/l2_storm.png)
![Level 3: the village, mended](docs/l3_village.png)
![Level 4: the summit](docs/l4_summit.png)
![Level 5: the mushroom trip](docs/l5_dream.png)
![Level 6: the giants' chief](docs/l6_giants.png)
![Level 7: the crystal cave](docs/l7_cave.png)
![Level 8: a ride across the chasm](docs/l8_ride.png)
![Level 8: dusk at the homestead](docs/l8_home.png)
![Ending: by the fire](docs/ending_fireside.png)

Three carvings hide in every level. The ones you find carry on from level to level, one
goes to the giants, and the rest stand in a row on the mantel at the end. Walk through the
cabin door and the ending plays: Barnaby in his leather wingback with Moss in his lap, the
crew on stools around the fire, hot chocolate all round. The card counts mangoes, chops,
carvings and best chains for everyone, and hands each crewmate a title.

## Settings

Every setting is one row in the menu and one value in `user://settings.cfg`:

| Setting | What it does |
| --- | --- |
| Music | 0–10 |
| Sounds | 0–10 |
| Sun rays | God rays and the glinting dust motes inside them |
| Ambience | Drifting leaves, fireflies, rain and sparkles (landing bursts always play) |
| Shake | Screen shake on hits and hard landings |
| Fullscreen | Windowed or fullscreen |

The campaign saves on the host's computer after each level (`user://campaign.cfg`).

## Under the bark

- **Pixel-perfect by construction.** The game renders at 320×180 and is integer-scaled
  with nearest filtering (`stretch/mode = viewport`). Everything, including rotating
  particles, shader effects and other players' lumberjacks (interpolated, then rounded to
  whole pixels), lands on the same chunky grid.
- **No image assets.** Sprites are text art (`scripts/core/sprites.gd`, one character per
  pixel); pillars, trees, cabins, giants, crystals and the fireside room are painted
  procedurally at load.
- **One backdrop shader per place.** `shaders/backdrop.gdshader` (the original sunlit
  jungle, with plains and a storm front added) plus one per level in `shaders/backdrops/`,
  each a single full-screen pass with ordered dithering. `shaders/god_rays.gdshader` is
  screen-space volumetric light: every silhouette casts shafts through it.
- **Levels are tables.** Each level is a `LevelDef` (`scripts/levels/`) with a `LAYOUT`
  table that `Level` builds, plus hooks for its sky, opening, and set pieces.
- **Rooms.** Godot's high-level multiplayer over ENet. The host runs the flow and anything
  that must happen once (who took the mango, when the lightning falls); everything that
  moves or ticks reads one shared level clock, so a log swings the same on every screen;
  each machine drives its own lumberjack and judges only its own hits. Solo play is a room
  of one that never opens a socket. Messages travel through the `Net` autoload, positions
  through a `MultiplayerSynchronizer` on each lumberjack.
- **Audio.** Eight lo-fi chiptune loops, one theme re-arranged per place (canopy, storm,
  village, falls, dream, giants, cave, finale), composed by `tools/compose_music.py` and
  rendered offline. The dream level's platforms keep time with its loop. Sound effects are
  synthesised in a few milliseconds at boot.
- **Light on hardware.** It uses the Compatibility renderer, so it runs on almost anything.

```
scenes/main.tscn          entry scene
scripts/main.gd           wiring: layers, cameras, the campaign's flow
scripts/autoload/         Settings (+ input map), Audio, Net (rooms), Run (the campaign)
scripts/core/             sprites, crew, pixel font, particle bursts, daylight
scripts/player/           the lumberjack (local or puppet), chop-boost, seeds
scripts/levels/           Campaign and the eight LevelDefs
scripts/world/            Level and everything in it; one folder per level's own pieces
scripts/story/            Story (lines fitted to the crew), level line tables, cutscene scenes
scripts/ui/               HUD, menus and lobby, cutscenes, dialogue box, end card
shaders/                  backdrop, god rays, backdrops/ per level
docs/                     screenshots (ignored by Godot)
tools/                    music composer, sprite previewer
```

### Tinkering

- Edit a route in its `scripts/levels/l*_*.gd` (the `LAYOUT` table; kinds are listed in
  `scripts/levels/level_def.gd`).
- Try a room on one computer: run the game twice, Create Room in one and Join Room in the
  other (it finds rooms on the same machine). `HB_PORT=7800` moves both ports for testing.
- Re-render the soundtrack: `python3 tools/compose_music.py` (needs numpy and ffmpeg).
- Preview sprite art: `python3 tools/preview_sprites.py sheet.png` (needs Pillow).
