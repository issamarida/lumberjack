# Homeward Bough

*A lumberjack's long way home.*

A cozy, chunky-pixel 2D platformer made in **Godot 4.7**, for one player or a crew of four.
Every autumn Barnaby and his old crew raft south to trade their carvings. This year the
**Old Squall**, the great autumn storm off the northern mountains, came early and furious
and broke the raft on the rapids. They wake on a riverbank, carvings scattered in the mud,
and the only way back to the cabin by the lake (and to Moss the cat, minding the kettle) is
the old path north: nine levels of plains, storm, village, waterfall, dream, giants and
caves, a fight with the storm itself on the last ridge, and the sunlit woods of home.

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

**Developer tools.** Running from the editor (F5) or any build started with `-- --dev`
(for example `HomewardBough.exe -- --dev`), press **V** to fly: A/D or the arrows move,
W rises, S sinks, hold **Space** to go three times faster. Flying passes through walls and
nothing can hurt you. In the Storm Village, fly through the barred north gate to skip the
four favours. Press V again to land. Release builds started normally ignore V.

## Solo or a crew of four

The title menu offers **Play Solo**, **Create Room**, **Join Room**, **Settings** and **Quit**.

- **Play Solo** plays the campaign as one lumberjack: Barnaby, three hearts, and a lantern
  to wake at if you tumble. If you've got a save, you can continue from the last level you
  completed. **Chapters** replays any level you've reached so far (the Old Squall
  included) and plays on from there without touching your campaign save.
- **Create Room** asks for your name and opens a lobby. You're Barnaby; up to three friends
  join from their own computers as his old crewmates, **Hilde** (pom-pom cap, blonde braid),
  **Pip** (the apprentice, with an axe a size too big) and **Otto** (the lanky carver with a
  beard down to his belt). The lobby reads out the address for friends on your Wi-Fi
  (e.g. `192.168.1.20:7777`) and, once your router has answered, the one for friends
  online: the game asks the router to open the port by itself (UPnP) and gives it back when
  the room closes. **C** copies an address. The room knocks on its own door as it opens
  and says ROOM CHECKED (or what's wrong). Everyone says they're ready, then the host
  starts (alone, if they like).
- **Join Room** lists rooms found on your network, or takes a typed address: an IP,
  `IP:PORT`, a computer's name (`myhouse.example.net:7777`) or `[IPv6]:PORT`. Ctrl+V
  pastes, Up/Down brings back a room you joined before. If it doesn't work you're told
  why: no such name, no answer, another version, room full. Over the internet the host's
  router must let UDP 7777 through (7778 is used to find rooms on a LAN). Friends who
  arrive mid-level wait in the lobby and appear at the start of the next level.
- **Network check** (on the Join Room screen) opens a real room on your computer, fills it
  with test players, starts a second copy of the game to join it, and ticks off twenty-two
  checks, with a hint for anything your network gets in the way of. Browsers can't open
  rooms, so the web version plays solo.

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

A press always counts: it waits for the swing before it to finish, it is never lost in the
little freeze after a boost, and a crewmate taking the same coconut never takes your boost
back. The blade sweeps along its whole path every frame, so nothing slips past it.

**Spears.** The giants (and later the Old Squall, in ice) throw spears on real arcs.
Red-banded **war spears** hurt, but strike one in the air and it glances away and launches
you like any chop-boost. The blade is only live for the decisive moment of the swing, so it
takes timing; meet the spear's head on the exact frame and it's a **PERFECT**: a golden
spark, its own chime, and a little more height. A strike from the ground just parries. War
spears that bite into wood or rock at a shallow angle hold for a moment as footholds, then
wobble loose. Long golden **riding spears** on a rope fly, bite into a trunk and get
hauled back; stand on one the whole way and jump off it with a full jump.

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
   water pouring from the cliff. At the top, the first sight of home, and a black cloud
   squatting over the lake where no cloud should be.
5. **Mushroom Trip**, endless purple night. They were too hungry to be fussy. Platforms
   come and go on the beat in a shimmering dreamworld, and a giant Moss naps across the sky.
6. **Giants' Village**, misty morning. Barnaby insults the giants' axework and the spears
   start flying: war spears to dodge or strike, riding spears to hop on. A safe first
   lesson, a chasm only a strike can cross, then both kinds at once. Chief Halldor takes a
   carving in trade, sharpens every axe on his great whetstone (a wider swing from then on),
   and warns that the Squall has sat down over the crew's lake.
7. **Crystal Cave**, underground. A memory level in seven chapters: your lantern shows your
   boots and not much else; the great crystals flash on the music's beat and you see the
   way, then jump from memory. Amber glow-worms mark good rock. Ring a bell crystal and
   glass bridges grow from its own colour, for a few seconds. Glow-moths lead the way
   through the dead deep, an underground lake mirrors every flash, and near the far end the
   rock shivers with thunder. The mouth opens onto a black sky.
8. **The Old Squall**, Stormcrag. The boss: a mountain of grumpy cloud over the last ridge,
   the cabin's chimney in sight far below. Three rounds of ice spears, icicle curtains, gusts
   to lean into, lightning on marked rock and a tempest in the dark. Strike its lances in
   the air, stand on the ones that stick, and chop its eye of lightning whenever it stoops.
   Fall, and you start the round again from the arena's lantern, not the whole fight. Then
   it sighs, rains itself out, and the sun comes through over a rainbow.
9. **Sunny Forest**, afternoon to sunset to dusk. "Sunshine!" The finale remixes
   everything, Gunnar the giant ferries the crew over the widest chasm on riding spears, and
   the day runs out as you reach the lake, the homestead, and the fire.

![Level 1: the plains](docs/l1_plains.png)
![Level 1: the storm front](docs/l1_storm_front.png)
![Level 2: lightning in the destroyed forest](docs/l2_storm.png)
![Level 3: the village, mended](docs/l3_village.png)
![Level 4: the summit, and the cloud over home](docs/l4_summit.png)
![Level 5: the mushroom trip](docs/l5_dream.png)
![Level 6: a PERFECT strike on a war spear](docs/l6_spears.png)
![Level 6: the giants' chief](docs/l6_giants.png)
![Level 7: the underground lake](docs/l7_cave.png)
![Level 7: the bell hall](docs/l7_cave_bells.png)
![Level 8: the Old Squall](docs/l8_squall.png)
![Level 8: the sunbreak](docs/l8_sunbreak.png)
![Level 9: Gunnar's spear ferry](docs/l9_ride.png)
![Level 9: dusk at the homestead](docs/l9_home.png)
![Ending: by the fire](docs/ending_fireside.png)

Three carvings hide in every level, each with a name and a memory of its own that shows as
you find it ("OTTO'S FIRST OWL"). The ones you find carry on from level to level, one goes
to the giants, and the rest stand in a row on the mantel at the end, named one by one. Walk through the
cabin door and the ending plays: Barnaby in his leather wingback with Moss in his lap, the
crew on stools around the fire, hot chocolate all round. The card counts mangoes, chops,
carvings and best chains for everyone, and hands each crewmate a title.

## Settings

Every setting is one row in the menu and one value in `user://settings.cfg`:

| Setting | What it does |
| --- | --- |
| Music | 0–10 |
| Sounds | 0–10 |
| Voices | 0–10, everyone's chiptune voice as their words type out (part of Sounds) |
| Sun rays | God rays and the glinting dust motes inside them |
| Ambience | Drifting leaves, fireflies, rain and sparkles (landing bursts always play) |
| Cinematic | The film look: a warm colour grade per place, a soft vignette and a little grain |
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
- **Rooms.** Godot's high-level multiplayer over ENet, peer to peer: the host's computer is
  the room. A newcomer shakes hands before it can say anything (game, version, name), every
  message from another machine is checked (shape, size, who may send it, how fast), and a
  host that vanishes is noticed within six seconds. The host runs the flow and anything
  that must happen once (who took the mango, when the lightning falls); everything that
  moves or ticks reads one shared level clock, so a log swings the same on every screen;
  each machine drives its own lumberjack and judges only its own hits. Solo play is a room
  of one that never opens a socket. Messages travel through the `Net` autoload, positions
  through a `MultiplayerSynchronizer` on each lumberjack.
- **Audio.** Nine lo-fi chiptune loops, one theme re-arranged per place (canopy, storm,
  village, falls, dream, giants, cave, the Squall's battle, finale), composed by
  `tools/compose_music.py` and rendered offline. The dream platforms and the cave's
  crystals keep time with their loops. Sound effects are synthesised at boot.
- **Spears.** A thrown spear's whole flight is a pure function of the shared level clock
  (`scripts/world/giants/thrown_spear.gd`), so it is in the same place on every screen.
  Strikes and hits are swept segment tests in sub-steps; riding spears push their new
  position to the physics engine at once, so riders never fall through.
- **Voices.** Everyone talks in chiptune (`scripts/core/chip_voice.gd`): one syllable per
  vowel group as the letters appear, pitched from the word's own letters so a word always
  sounds the same, rising on questions and punchier on exclamations, with pauses at commas
  and full stops. Barnaby gurgles low, Pip beeps and boops, the giants rumble, cats mew and
  the narrator purrs like a typewriter. Faces bob and their jaws drop a pixel in time.
- **Film look.** One grade pass over each frame (`shaders/post/grade.gdshader`): lifted warm
  shadows, highlights that ease into cream instead of clipping, a soft vignette, ordered
  grain on the pixel grid and a whisper of halation around the brightest lights. Each place
  has its own preset (`FilmGrade`), sliding from one to the next as the light changes.
- **Light on hardware.** It uses the Compatibility renderer, so it runs on almost anything.

```
scenes/main.tscn          entry scene
scripts/main.gd           wiring: layers, cameras, the campaign's flow
scripts/autoload/         Settings (+ input map), Audio, Net (rooms), Run (the campaign)
scripts/core/             sprites, crew, pixel font, particle bursts, daylight
scripts/player/           the lumberjack (local or puppet), chop-boost, seeds
scripts/levels/           Campaign and the nine LevelDefs
scripts/world/            Level and everything in it; one folder per level's own pieces
scripts/story/            Story (lines fitted to the crew), level line tables, cutscene scenes
scripts/ui/               HUD, menus and lobby, cutscenes, dialogue box, end card
scripts/net/              the network check (NetCheck) and its second-process probe
shaders/                  backdrop, god rays, backdrops/ per level, post/ (the film grade)
docs/                     screenshots (ignored by Godot)
tools/                    release script, pre-release check, line checker, music composer,
                          sprite previewer
```

### Tinkering

- Check the whole game headless: `godot --headless --path . res://tools/verify.tscn` loads
  every script and plays every level for a moment (exit code 0 = all good), and
  `godot --headless --path . res://tools/check_lines.tscn` checks every line of text for
  every crew (only the font's letters, nothing wider than its box).
- Edit a route in its `scripts/levels/l*_*.gd` (the `LAYOUT` table; kinds are listed in
  `scripts/levels/level_def.gd`).
- Check the network framework from the command line (the release script runs this before
  packaging): `godot --headless --path . -- --net-check`, or an exported build with
  `--headless -- --net-check`. It prints a report and exits 0 if every required check passed,
  1 if not (warnings, like a firewall dropping LAN broadcasts, don't fail it).
- Try a room on one computer: run the game twice, Create Room in one and Join Room in the
  other (it finds rooms on the same machine). `HB_PORT=7800` moves both ports for testing.
- Re-render the soundtrack: `python3 tools/compose_music.py` (needs numpy and ffmpeg).
- Preview sprite art: `python3 tools/preview_sprites.py sheet.png` (needs Pillow).

## Publishing on itch.io

Everything needed is in the repo: `export_presets.cfg` has Windows, Linux, macOS and Web
presets, and one script checks the game and builds all four.

1. Install the Godot 4.7 export templates (Editor → Manage Export Templates → Download).
2. Run `tools/release.sh`. It stops before packaging anything unless every script compiles,
   every level loads and plays with no script errors, and the network self-test passes.
   Then it exports and zips each build into `build/itch/`:
   `homeward-bough-windows.zip`, `-linux.zip`, `-macos.zip` and `-web.zip`.
3. On itch.io, create a project (Kind: Downloadable, or HTML for the web zip), upload each
   zip and tick its platform (Windows, Linux, macOS; "This file will be played in the
   browser" for the web zip, viewport 1280x720, with a fullscreen button). Or, with
   [butler](https://itch.io/docs/butler/) installed and logged in:
   `ITCH_TARGET=your-name/homeward-bough tools/release.sh --push`.

Rooms need the download builds; the web build plays solo (browsers can't open ENet
sockets) and says so on the title screen. The macOS build is signed ad hoc, not notarised,
so players open it with right-click → Open the first time.
