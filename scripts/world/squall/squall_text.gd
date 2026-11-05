class_name SquallText
## Everything said on Stormcrag, as Story specs. The crew talks on the move
## (the storm never waits for them); the Old Squall speaks rarely, in a few
## booming words, like wind in a chimney. Its lines carry {"npc": SQUALL} so
## the dialogue bar (and any voice) knows who is talking.
##
## Mid-fight lines are barks: speech bubbles by the Squall's mouth or over a
## lumberjack's head, never the dialogue bar, so nothing stops the fight.

const SQUALL := "THE OLD SQUALL"

# --- the approach (dialogue bar, on the move) ------------------------------------

## Out of the avalanche's snow at the foot of the crag, under a black sky.
const ENTER := [
	{"who": "barnaby", "solo": "OFF THE MOUNTAIN IN ONE PIECE. ONE RIDGE LEFT.", "crew": "EVERYONE OUT OF THE SNOW? GOOD. ONE RIDGE LEFT."},
	{"who": "hilde", "text": "THAT'S NO CLOUD. THAT'S THE OLD SQUALL, SITTING SQUAT ON OUR LAKE.", "else": "barnaby"},
]

## The first sight of the cabin, far below.
const CABIN := [
	{"who": "pip", "text": "LOOK, DOWN THERE! THE CABIN! THE WINDOW'S LIT!", "else": "barnaby"},
	{"who": "barnaby", "solo": "MOSS KEPT THE KETTLE ON. ALL I HAVE TO DO IS GET PAST THAT.", "crew": "MOSS KEPT THE KETTLE ON. ALL WE HAVE TO DO IS GET PAST THAT."},
]

## Falling ice under the overhang: the lesson before the fight.
const ICE := [
	{"who": "otto", "text": "ICE, FALLING LIKE FRUIT. STRIKE IT IN THE AIR, THE WAY THE GIANTS DO.", "else": "barnaby"},
]

## The last stretch before its face.
const PLAN := [
	{"who": "hilde", "text": "THE CHIEF SAID IT: WAIT FOR IT TO STOOP, THEN GO FOR ITS EYE.", "else": "barnaby"},
	{"who": "barnaby", "solo": "RIGHT. ONE OLD LUMBERJACK AGAINST ONE OLD STORM.", "crew": "RIGHT. EVERY AXE WE'VE GOT AGAINST ONE OLD STORM. STAY CLOSE."},
]

# --- waking it (dialogue bar, the fight waits for it) -------------------------------

const WAKE := [
	{"npc": SQUALL, "text": "WHO GOES THERE? LITTLE AXES? I CHASED YOU SOUTH ONCE ALREADY."},
	{"npc": SQUALL, "text": "NO GIANTS CAME TO SEE ME OFF THIS YEAR. SO HERE I SIT. GO BACK SOUTH."},
	{"who": "barnaby", "solo": "NOT A CHANCE. THAT'S MY HOUSE YOU'RE SITTING ON.", "crew": "NOT A CHANCE. THAT'S OUR HOUSE YOU'RE SITTING ON."},
]

# --- barks: bubbles in the fight -------------------------------------------------------

## The Squall's own barks, by moment. One is picked at random each time.
const BARKS := {
	"phase1": [{"npc": SQUALL, "text": "THEN FREEZE!"}],
	"phase2": [{"npc": SQUALL, "text": "YOU WANT WIND? HAVE WIND!"}],
	"phase3": [{"npc": SQUALL, "text": "ENOUGH! DARK AS NIGHT, THEN!"}],
	"hit": [
		{"npc": SQUALL, "text": "OOF!"},
		{"npc": SQUALL, "text": "STOP THAT!"},
		{"npc": SQUALL, "text": "HOO! THAT STINGS!"},
		{"npc": SQUALL, "text": "MY EYE!"},
	],
	"miss": [
		{"npc": SQUALL, "text": "TOO SLOW!"},
		{"npc": SQUALL, "text": "HOO HOO!"},
	],
	"again": [
		{"npc": SQUALL, "text": "HOO HOO! BACK YOU GO."},
		{"npc": SQUALL, "text": "SOUTH! SOUTH WITH YOU!"},
	],
	"final": [{"npc": SQUALL, "text": "I... CAN'T... STOP..."}],
}

## The crew's barks over their own heads: [moment, spec].
const CREW_BARKS := {
	"stoop": [{"who": "barnaby", "text": "THE EYE! CHOP A FLAKE, UP TO IT!"}],
	"first_hit": [{"who": "pip", "text": "IT FELT THAT!", "else": "barnaby"}],
	"phase2": [{"who": "hilde", "text": "LEAN INTO THE WIND!", "else": "barnaby"}],
	"chain": [{"who": "otto", "text": "OR CLIMB TWO FLAKES IN A ROW. EITHER WAY UP.", "else": "barnaby"}],
	"phase3": [{"who": "otto", "text": "WATCH THE FLASHES. REMEMBER THE GROUND.", "else": "barnaby"}],
	"crumble": [{"who": "pip", "text": "THE EDGES ARE GOING!", "else": "barnaby"}],
	"lances": [{"who": "hilde", "text": "WATCH THE FROST LINES! THAT'S WHERE THEY FLY!", "else": "barnaby"}],
	"ring": [{"who": "pip", "text": "THEY'RE ALL POINTED AT ME! MOVE!", "else": "barnaby"}],
	"rake": [{"who": "otto", "text": "LOW ONES, JUMP. HIGH ONES, STAY DOWN.", "else": "barnaby"}],
	"foothold": [{"who": "otto", "text": "IT STUCK ONE IN THE ROCK. STAND ON IT.", "else": "barnaby"}],
	"gift": [{"who": "pip", "text": "IT DROPPED ONE OF OUR CARVINGS! IT HAD IT ALL THIS TIME!", "else": "barnaby"}],
}

# --- the aftermath (dialogue bar, on the move) -------------------------------------

const SIGH := [
	{"npc": SQUALL, "text": "OH... OH, THAT'S BETTER."},
	{"npc": SQUALL, "text": "EVERY AUTUMN SOMEBODY SEES ME OFF. THIS YEAR NOBODY DID, AND I FORGOT HOW TO STOP."},
	{"npc": SQUALL, "solo": "THANK YOU, LITTLE AXE. NEXT YEAR I'LL COME BY GENTLE.", "crew": "THANK YOU, LITTLE AXES. NEXT YEAR I'LL COME BY GENTLE."},
	{"who": "otto", "text": "LOOK. A RAINBOW, RIGHT OVER THE LAKE.", "else": "barnaby"},
]

## At the top of the path down.
const DOWN := [
	{"who": "barnaby", "solo": "DOWNHILL ALL THE WAY NOW. HOME, AND THE KETTLE.", "crew": "DOWNHILL ALL THE WAY NOW. COME ON, THE KETTLE'S WAITING."},
]
