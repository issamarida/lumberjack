# Chop Chop Home

*A lumberjack's long way home.*

A cozy, chunky-pixel 2D platformer made in **Godot 4.7**, for one player or a crew of four.
Every autumn Barnaby and his old crew raft south to trade their carvings. This year the
**Old Squall**, the great autumn storm off the northern mountains, came early and furious
and broke the raft on the rapids. They wake on a riverbank, carvings scattered in the mud,
and the only way back to the cabin by the lake (and to Moss the cat, minding the kettle) is
the old path north: nine levels of plains, storm, village, waterfall, dream, giants and a
high mountain pass in the first snow of winter, a fight with the storm itself on the last
ridge, and the sunlit woods of home.

(The game used to be called *Homeward Bough*, then *Lumber Journey*. Saves from either
name carry over by themselves the first time Chop Chop Home runs.)

![Riding a giant's rope-spear across the gorge](docs/itch/gif_1_giants_rope.gif)

![Title screen](docs/title.png)
![The lobby: four stumps, four lumberjacks](docs/lobby.png)
![Intro: waking on the riverbank](docs/intro_riverbank.png)

## Play

### On Windows: clone and play

1. Install [Git for Windows](https://git-scm.com/download/win) (or run `winget install Git.Git`).
2. Clone the game, in a terminal (PowerShell or Git Bash):

   ```
   git clone https://github.com/issamarida/lumberjack.git
   ```

3. Open the `lumberjack` folder and double-click **`Play.bat`**.

The first time, `Play.bat` downloads the Godot 4.7.2 engine the game is made with (86 MB,
straight from Godot's own GitHub releases, checked against the SHA-512 Godot published) into
`%LOCALAPPDATA%\ChopChopHome`. Then it gets the pictures and sounds ready, which takes a
minute or two. After that the game starts in a few seconds. Each time, `Play.bat` first
pulls the newest version of the game, so you and your friends always play the same one
(a room only lets in players on the same version). Nothing is installed: delete the folder
and `%LOCALAPPDATA%\ChopChopHome` and it's gone. The steps are spelled out in
[`tools/windows/play.ps1`](tools/windows/play.ps1).

No Git? Download `chop-chop-home-windows.zip` from the
[Releases](https://github.com/issamarida/lumberjack/releases) page, unzip it and run
`ChopChopHome.exe`. It doesn't update itself, so grab the newest one before playing
together.

### From the Godot editor (any computer)

1. Open the project folder in Godot 4.7 or newer (Project Manager → Import → `project.godot`).
2. Press **F5**.

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move | A D / Arrows | D-pad / left stick |
| Jump (hold for higher) | W / Up | A |
| Drop through a hanging log | S / Down + Jump | Down + A |
| Chop / talk (hold in the wind: plant your axe) | Space | X / B |
| Next line / skip the scene (hold) | Enter | A |
| Back to the last checkpoint | R | Select |
| Pause | Esc / P | Start |

Mouse works in all menus too. Signs in the world show each player their own buttons.

In every cutscene and conversation, **Enter** shows the rest of a line still typing, then
goes on to the next one, and **holding** it skips the rest. Falling out of the level costs a heart and puts you back at
the last checkpoint (the last heart is a faint: you wake there with all three). **R** (or
the pause menu's LAST CHECKPOINT) takes you back there any time, for free.

**Developer tools.** Running from the editor (F5) or any build started with `-- --dev`
(for example `ChopChopHome.exe -- --dev`), press **V** to fly (`Play.bat` leaves them off): A/D or the arrows move,
W rises, S sinks, hold **Space** to go three times faster. Flying passes through walls and
nothing can hurt you. In the Storm Village, fly through the barred north gate to skip the
four favours. Press V again to land. Release builds started normally ignore V.

## Solo or a crew of four

The title menu offers **Play Solo**, **Create Room**, **Join Room**, **Settings** and **Quit**.

- **Play Solo** plays the campaign as one lumberjack: Barnaby, three hearts, and a lantern
  (or a campfire) to wake at if you tumble. If you've got a save, you can continue from the last level you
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
  router must let UDP 7777 through (7778 is used to find rooms on a LAN), or you meet on
  Tailscale (see [Playing with a friend far away](#playing-with-a-friend-far-away)).
  Friends who arrive mid-level wait in the lobby and appear at the start of the next level.
- **Network check** (on the Join Room screen) opens a real room on your computer, fills it
  with test players, starts a second copy of the game to join it, and ticks off twenty-two
  checks, with a hint for anything your network gets in the way of. Browsers can't open
  rooms, so the web version plays solo.

## Playing with a friend far away

Friends in another country can't just type your internet address: most home routers won't
let a stranger's knock through, and many internet providers share one address between
whole neighbourhoods. The reliable way is **[Tailscale](https://tailscale.com/download)**, a free
private network for your own computers and friends'. Once you're both on it, your two
computers talk straight to each other, as if they were on the same Wi-Fi.

1. **Both of you** install Tailscale and sign in (any Google, Microsoft or GitHub
   account will do).
   - Windows: the installer from [tailscale.com/download](https://tailscale.com/download).
   - Linux: `curl -fsSL https://tailscale.com/install.sh | sh`, then `sudo tailscale up`
     (on Arch and CachyOS: `sudo pacman -S tailscale`,
     `sudo systemctl enable --now tailscaled`, `sudo tailscale up`).
2. **Link the two computers.** The host opens the
   [admin console](https://login.tailscale.com/admin/machines), clicks **⋯** next to their
   computer, picks **Share…** and sends the friend the link (or invites them as a user
   under **Users**, so either of you can host). The friend opens the link, signed in to
   their own Tailscale.
3. **Let the game through the host's firewall** (once).
   - Windows: when you first create a room, Windows asks whether Chop Chop Home (or
     Godot) may use the network. Allow it, with both **Private** and **Public** ticked.
   - Linux with ufw: `sudo ufw allow in on tailscale0 to any port 7777 proto udp`.
4. **The host** picks **Create Room**. The lobby reads out
   `FRIENDS FAR AWAY, ON TAILSCALE: 100.x.y.z:7777`. Press **C** twice to copy it, and
   send it over.
5. **The friend** picks **Join Room**, types (or Ctrl+V pastes) that address and presses
   Enter.

Both of you need the same version of the game. `Play.bat` updates by itself. If you play
from a clone, `git pull` first. Each player's round trip to the host shows in the lobby
next to their crew name. Across a sea, 100 to 200 ms plays fine. It turns red above
200 ms.

**Without Tailscale:** forward UDP port 7777 on the host's router to the host's computer,
and give the friend the online address the lobby shows (the game asks the router itself
when the router allows it, and the lobby says PORT OPENED). If the lobby says YOUR ROUTER
SITS BEHIND ANOTHER ONE, your provider shares your address, and only Tailscale will do.

## Playing together

In a room every player has their own screen and camera at the same crisp zoom. Off-screen
teammates show as small arrows in their flannel colour. You can stand on each other's heads
to reach high spots. Checkpoints, mangoes and carvings are shared (the end card still knows
who found what). Fall behind, fall out (a heart) or run out of hearts, and you float to
your crew as a glowing dandelion seed that pops when a teammate touches it (after a faint
you land with all three hearts back); if everyone's a seed at once, the crew regroups at
the last checkpoint. A room never pauses: the pause menu just tucks your lumberjack safely
aside. Cutscenes and conversations play on every screen: anyone's Enter moves everyone on,
and anyone's hold skips them for everyone.

## Chop-boost

Chop something that's falling while you're in the air (a coconut, storm debris, a twig, an
icicle, a shooting star) and the axe launches you upward, the same height every time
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
wobble loose. Long golden **rope-spears** are thrown from across a gap into the wood at
your feet: step on and the giant hauls you over on the rope. A hop off one is always a
full jump, and you keep moving with it in the air, so you land back where you left.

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
6. **Giants' Village**, misty morning. It's Moot Day: every autumn the giants see the Old
   Squall off their mountain with spears, and this year it slipped past them in the night,
   so the whole village is out on the throwing range practising for its return. Gunnar
   explains, the moot horn blows, and the only road north runs straight down the range.
   Every spear leaves the fist of a giant you can see, aimed at a straw Squall: red war
   spears to dodge or strike, and golden rope-spears thrown into the wood at your feet,
   so you can step on and be hauled across the gap. A safe first lesson, a chasm only a
   strike can cross, two ropes, a crossfire from both ends of the range, then a rope ride
   under fire. Chief Halldor keeps the old custom (nobody sits at his fire till they've
   crossed his throws), takes a carving in trade, sharpens every axe on his great
   whetstone (a wider swing from then on), warns that the Squall has sat down over the
   crew's lake, and sends them north over the high pass before the first snow shuts it.
7. **The First Frost Pass**, night, the first snow falling. They reach the pass at nightfall
   and climb through the night under the northern lights (the same lights Barnaby watches
   from his porch with Moss). A deep blue world of slate and new snow where campfires are
   the checkpoints and the only warm colour on the mountain. Gusts sweep the pass, always
   signalled a second ahead by streaks of snow: a tailwind carries a jump over gaps no jump
   could clear, a headwind shoves you back toward the edge, and holding chop plants your
   axe in the snow so you stay put. Strike falling icicles for chop-boosts, and don't stand
   about on new snowdrifts: they give way. Then up the last mountain on foot to the cairn on
   its top, and a few steps down the far side, a lodge: past its door the snowpack thumps,
   the great peak behind lets go, and the crew piles onto the lodge's toboggan and rides
   it down the north face ahead of the avalanche (hop the snow-laden boughs, or chop them
   clear for everyone), into a snowbank at the foot of Stormcrag as the first light comes.
8. **The Old Squall**, Stormcrag, a storm-dark morning. Dug out of the avalanche's snow at
   the foot of the crag. The boss: a mountain of grumpy cloud over the last ridge,
   the cabin's chimney in sight far below. Three rounds of ice spears, icicle curtains, gusts
   to lean into, lightning on marked rock and a tempest in the dark. Every lance shows where
   it comes from before it flies: it forms right there in the air, its whole flight traced
   out in blinking frost that flashes white the instant before it goes. Lances from its
   mouth on arcs, rings of them all pointed at where you stand, rakes flung flat across the
   crag at chest and hat height: hard, never a surprise. Strike its lances in
   the air, stand on the ones that stick, and chop its eye of lightning whenever it stoops.
   Fall, and you start the round again from the arena's lantern, not the whole fight. Then
   it sighs, rains itself out, and the sun comes through over a rainbow.
9. **Sunny Forest**, afternoon to sunset to dusk. "Sunshine!" The finale remixes
   everything, Gunnar the giant ferries the crew over the widest chasm on riding spears, and
   the day runs out as you reach the lake (the northern lights come out over it), the
   homestead, and the fire.

![Every level opens in a letterbox with its name](docs/l1_opening.png)
![Level 1: the plains](docs/l1_plains.png)
![Level 1: the storm front](docs/l1_storm_front.png)
![Level 2: lightning in the destroyed forest](docs/l2_storm.png)
![Level 3: the village, mended](docs/l3_village.png)
![Level 4: the summit, and the cloud over home](docs/l4_summit.png)
![Level 5: the mushroom trip](docs/l5_dream.png)
![Level 6: a PERFECT strike on a war spear](docs/l6_spears.png)
![Level 6: the giants' chief](docs/l6_giants.png)
![Level 7: the last campfire under the northern lights](docs/l7_fire.png)
![Level 7: a gust coming, axes planted](docs/l7_wind.png)
![Level 7: new snow over the gorge](docs/l7_drifts.png)
![Level 7: riding the toboggan ahead of the avalanche](docs/l7_avalanche.png)
![Level 8: the Old Squall](docs/l8_squall.png)
![Level 8: the sunbreak](docs/l8_sunbreak.png)
![Level 9: Gunnar's spear ferry](docs/l9_ride.png)
![Level 9: nightfall at the cabin](docs/l9_home.png)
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
| Voices | 0–10, everyone in the story speaking in their own voice (0: silent) |
| Narrator | 0–10, the storyteller reading the narration aloud (0: a soft chiptune purr) |
| Sun rays | God rays and the glinting dust motes inside them |
| Ambience | Drifting leaves, fireflies, rain and sparkles (landing bursts always play) |
| Cinematic | The film look: a warm colour grade per place, a soft vignette and a little grain |
| Shake | Screen shake on hits and hard landings |
| Fullscreen | Windowed or fullscreen |

The campaign saves on the host's computer after each level (`user://campaign.cfg`).

## Under the bark

- **Pixel-perfect at any window size.** The game is designed on a 320×180 grid and always
  drawn at a whole-number scale with nearest filtering. A window of another shape doesn't
  get black bars: the grid grows to fill it (`View`), showing a few more pixels of world
  around the same centre (320×200 at 8× on a 2560×1600 laptop, 340×192 at 4× on
  1366×768), up to 384×216. Skies, fades, weather and letterboxes reach the screen's
  edges; menus, HUD and dialogue keep to the centred design frame and its corners. The
  camera eases on its own and then stands on the nearest whole pixel, so the world, the
  backdrop and every sprite move together, one game pixel at a time. Everything, including
  rotating particles, shader effects and other players' lumberjacks (interpolated, then
  rounded to whole pixels), lands on the same chunky grid.
- **Cinematic.** Every level opens in a letterbox with its name typed into it while the
  camera settles on the crew from a look at the way ahead, and closes in one before its
  card. A conversation that stops play brings the top bar in and steps the music back.
  The camera looks ahead the way you face (turning pans across), holds its height through
  ordinary hops and settles on each new footing.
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
- **Audio.** Ten lo-fi chiptune loops, one theme re-arranged per place (canopy, storm,
  village, falls, dream, giants, the frost, the avalanche, the Squall's battle, finale), composed by
  `tools/compose_music.py` and rendered offline. The dream platforms keep time with
  their loop. Sound effects are synthesised at boot.
- **Adaptive boss music.** Both boss fights play their loop as stems in lockstep
  (`AudioStreamSynchronized`), turned up and down as the fight goes (`Audio.set_layers`).
  Chief Halldor's challenge runs straight on from the giants' own tune without a seam and
  adds barrel-sized war drums in the first wave, then the moot horns, and lets them go when
  you reach him. The Old Squall's storm gains its theme as the fight starts, a fury for the
  gale of round two (and any gust), a howl of wind and thunder for the tempest, and whenever
  its eye opens the theme steps back and a sparkle of the home theme breaks through: go now.
- **Spears.** A thrown spear's whole flight is a pure function of the shared level clock
  (`scripts/world/giants/thrown_spear.gd`), so it is in the same place on every screen.
  Strikes and hits are swept segment tests in sub-steps; riding spears push their new
  position to the physics engine at once, so riders never fall through.
- **Voices.** Everyone talks in chiptune (`scripts/core/chip_voice.gd`): one syllable per
  vowel group as the letters appear, pitched from the word's own letters so a word always
  sounds the same, rising on questions and punchier on exclamations, with pauses at commas
  and full stops. Barnaby gurgles low, Pip beeps and boops, the giants rumble, cats mew and
  the narrator purrs like a typewriter. Faces bob and their jaws drop a pixel in time. Any
  line without a recording is spoken this way.
- **A voice for everyone.** An old storyteller reads the narration (the cutscenes, the
  carvings' memories) like a grandfather reading a book to a room full of children, and
  everyone in the story speaks in their own voice (`scripts/autoload/narrator.gd`): Barnaby
  warm and gravelly, Hilde clipped and clear, Pip high and quick, Otto deep and slow, the five
  villagers, Gunnar and the chief booming from giant throats, and the Old Squall howling
  through its own wind and echo. Every clip is in `assets/voice/`, found by who says it and
  what they say (so Hilde's line said by Barnaby in a solo run is Barnaby's own recording),
  and made offline by `tools/narrate.py` from blends of Kokoro-82M's stock synthetic voices
  (Apache-2.0; no real person's voice is cloned). The text types out quickly while the voice
  speaks at its own pace, the music steps back a little underneath, the next line waits,
  Enter stops it and moves on, and holding Enter skips the scene in silence.
- **Key words in colour.** The words the story turns on (the Old Squall, Moss and home, the
  giants and their moot, the high pass north, the carvings) are picked out in their own
  colours wherever they are said, so a glance at a line tells you what it is about.
- **Light.** Sun shafts are a screen pass (`shaders/god_rays.gdshader`) that marches toward
  the sun through what is drawn: bright sky between the trunks lets light through, anything
  dark blocks it, so beams pour through the gaps and every silhouette casts a shadow down
  through them. Each place gives it its own colour (honey gold in the giants' misty wood).
- **Film look.** One grade pass over each frame (`shaders/post/grade.gdshader`): lifted warm
  shadows, highlights that ease into cream instead of clipping, a soft vignette, ordered
  grain on the pixel grid and a whisper of halation around the brightest lights. Each place
  has its own preset (`FilmGrade`), sliding from one to the next as the light changes.
- **Light on hardware.** It uses the Compatibility renderer, so it runs on almost anything.

```
scenes/main.tscn          entry scene
scripts/main.gd           wiring: layers, cameras, the campaign's flow
scripts/autoload/         Settings (+ input map), Audio, Narrator, Net (rooms), Run (the campaign)
scripts/core/             sprites, crew, pixel font, particle bursts, daylight
scripts/player/           the lumberjack (local or puppet), chop-boost, seeds
scripts/levels/           Campaign and the nine LevelDefs
scripts/world/            Level and everything in it; one folder per level's own pieces
scripts/story/            Story (lines fitted to the crew), level line tables, cutscene scenes
scripts/ui/               HUD, menus and lobby, cutscenes, dialogue box, end card
scripts/net/              the network check (NetCheck) and its second-process probe
shaders/                  backdrop, god rays, backdrops/ per level, post/ (the film grade)
docs/                     screenshots (ignored by Godot)
assets/voice/             every voice clip: the storyteller's and the cast's (tools/narrate.py)
tools/                    release script, pre-release check, line checker, music composer,
                          narrator, sprite previewer
tools/windows/play.ps1    what Play.bat does: update, fetch Godot once, import, play
Play.bat                  double-click to play on Windows from a clone
```

### Tinkering

- Check the whole game headless: `godot --headless --path . res://tools/verify.tscn` loads
  every script and plays every level for a moment (exit code 0 = all good), and
  `godot --headless --path . res://tools/check_lines.tscn` checks every line of text for
  every crew (only the font's letters, nothing wider than its box, a voice clip for each).
- Edit a route in its `scripts/levels/l*_*.gd` (the `LAYOUT` table; kinds are listed in
  `scripts/levels/level_def.gd`).
- Check the network framework from the command line (the release script runs this before
  packaging): `godot --headless --path . -- --net-check`, or an exported build with
  `--headless -- --net-check`. It prints a report and exits 0 if every required check passed,
  1 if not (warnings, like a firewall dropping LAN broadcasts, don't fail it).
- Try a room on one computer: run the game twice, Create Room in one and Join Room in the
  other (it finds rooms on the same machine). `HB_PORT=7800` moves both ports for testing.
- Re-render the soundtrack: `python3 tools/compose_music.py` (needs numpy and ffmpeg).
- Changed a line? Record it again: export the lines with
  `LINES_EXPORT=/tmp/spoken.json godot --headless --path . res://tools/check_lines.tscn`,
  then run `tools/narrate.py /tmp/spoken.json` (its opening comment says how to set it up);
  only new or changed lines are rendered.
- Preview sprite art: `python3 tools/preview_sprites.py sheet.png` (needs Pillow).

## Publishing on itch.io

Everything needed is in the repo: `export_presets.cfg` has Windows, Linux, macOS and Web
presets, and one script checks the game and builds all four.

1. Install the Godot 4.7 export templates (Editor → Manage Export Templates → Download).
2. Run `tools/release.sh`. It stops before packaging anything unless every script compiles,
   every level loads and plays with no script errors, and the network self-test passes.
   Then it exports and zips each build into `build/itch/`:
   `chop-chop-home-windows.zip`, `-linux.zip`, `-macos.zip` and `-web.zip`.
3. On itch.io, create a project (Kind: Downloadable, or HTML for the web zip), upload each
   zip and tick its platform (Windows, Linux, macOS; "This file will be played in the
   browser" for the web zip, viewport 1280x720, with a fullscreen button). Or, with
   [butler](https://itch.io/docs/butler/) installed and logged in:
   `ITCH_TARGET=your-name/chop-chop-home tools/release.sh --push`.

Rooms need the download builds; the web build plays solo (browsers can't open ENet
sockets) and says so on the title screen. The macOS build is signed ad hoc, not notarised,
so players open it with right-click → Open the first time.
