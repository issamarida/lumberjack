class_name GiantsLines
## Everything said in Level 6, as Story specs (fitted to whoever is in the
## run: solo lines in the singular, crewmates' lines handed to someone
## present or dropped). Giants speak with {"npc": NAME}.
##
## The giants throw spears: red-banded war spears to dodge or strike, and
## long golden riding spears to hop on. They are the only folk who stand up
## to the Old Squall (every autumn they see it off the mountain with a spear
## in its belly), and the chief warns the crew that this year it has settled
## over their lake, and sends them north over the high pass before the
## first snow shuts it.
##
## {LOOK} in the chief's lines is the carving he is given ("BEAR", "OWL"...).

const CHIEF := "CHIEF HALLDOR"
const GUNNAR := "GUNNAR"

## Waking in the hollow, among stumps the size of houses (said on the move).
const WAKE := [
	{"who": "barnaby", "text": "WHO IN THE WORLD CHOPPED THESE?"},
	{"who": "otto", "text": "NOT ANYONE WITH AN AXE OUR SIZE.", "else": "drop"},
	{"who": "pip", "text": "THAT NOTCH IS TALLER THAN ME.", "else": "drop"},
]

## The village gate: a boot the size of a cabin (said on the move).
const BOOT := [
	{"who": "pip", "text": "IS THAT A BOOT? THAT'S A BOOT.", "else": "barnaby"},
	{"who": "hilde", "text": "THEN SOMEWHERE THERE'S A FOOT.", "else": "drop"},
]

## Barnaby admires the stumps. The giants do not take it well (pauses).
const INSULT := [
	{"who": "barnaby", "solo": "BIT RAGGED, THESE CUTS. BACK HOME I'D HAVE DONE THEM CLEANER.",
		"crew": "BIT RAGGED, THESE CUTS. BACK HOME WE'D HAVE DONE THEM CLEANER."},
	{"npc": GUNNAR, "text": "...RAGGED?"},
	{"npc": GUNNAR, "solo": "DID THE LITTLE FELLA JUST CALL OUR CUTS RAGGED?",
		"crew": "DID THE LITTLE FELLAS JUST CALL OUR CUTS RAGGED?"},
	{"npc": GUNNAR, "text": "LADS! SPEARS!"},
	{"who": "hilde", "text": "BARNABY. RUN.", "else": "drop"},
	{"only": "solo", "who": "barnaby", "text": "ME AND MY BIG MOUTH."},
]

## The chief's taunts, shouted from his ledge in a speech bubble between
## waves (not in the dialogue bar, so the arena stays in view).
const TAUNTS := {
	"open": {"solo": "SO YOU'RE THE ONE WITH OPINIONS ABOUT MY STUMPS!", "crew": "SO YOU'RE THE ONES WITH OPINIONS ABOUT MY STUMPS!"},
	"wave1": "WAR SPEARS! NOW, LET'S SEE HOW TIDY YOU DODGE!",
	"wave2": "HO HO! QUICK FEET! LET'S TRY THEM FASTER!",
	"wave3": "HERE'S A RIDING SPEAR! HOP ON, IF YOU DARE!",
	"again": "AGAIN! I'M ENJOYING THIS!",
}

## Reaching his ledge (pauses). The offer depends on whether any carvings
## survived the journey.
const LAUGH := [
	{"npc": CHIEF, "text": "HAAA HA HA HA!"},
	{"npc": CHIEF, "text": "NOBODY'S CROSSED MY THROWS IN A HUNDRED YEARS! NOT EVEN THE SQUALL!"},
	{"who": "barnaby", "text": "NO HARD FEELINGS, CHIEF? ABOUT THE CUTS."},
]
const OFFER := [
	{"who": "barnaby", "solo": "I CAME SOUTH TO TRADE MY CARVINGS. HERE. THIS ONE'S FOR YOU.",
		"crew": "WE CAME SOUTH TO TRADE OUR CARVINGS. HERE. THIS ONE'S FOR YOU."},
]
const OFFER_NONE := [
	{"who": "barnaby", "solo": "I CAME SOUTH TO TRADE MY CARVINGS, BUT THE SQUALL TOOK EVERY ONE.",
		"crew": "WE CAME SOUTH TO TRADE OUR CARVINGS, BUT THE SQUALL TOOK EVERY ONE."},
	{"who": "barnaby", "text": "HOLD STILL A MOMENT. I'LL MAKE YOU ONE."},
]

## He holds the little carving up to his eye (pauses).
const ADMIRE := [
	{"npc": CHIEF, "text": "WELL, I'LL BE. A LITTLE {LOOK}!"},
	{"npc": CHIEF, "text": "LOOK AT THOSE CUTS. CLEAN AS FRESH SNOW."},
	{"npc": CHIEF, "text": "ALL RIGHT, ALL RIGHT. THE STUMPS ARE OURS. WE'RE STRONG, NOT TIDY."},
	{"who": "otto", "text": "STRONG'S A START.", "else": "drop"},
	{"npc": CHIEF, "solo": "FAIR TRADE, THEN. HAND ME THAT AXE OF YOURS.",
		"crew": "FAIR TRADE, THEN. HAND ME THOSE AXES OF YOURS."},
]

## After the whetstone (pauses), the chief's warning about the Old Squall,
## then he points the way.
const SEND_OFF := [
	{"npc": CHIEF, "text": "THERE. SHARP ENOUGH TO SPLIT A SUNBEAM."},
	{"who": "pip", "text": "IT'S SO SHINY...", "else": "drop"},
	{"who": "hilde", "text": "AND IT REACHES FURTHER. FEEL THAT SWING.", "else": "barnaby"},
	{"npc": CHIEF, "text": "NOW HEAR THIS. EVERY AUTUMN THE OLD SQUALL ROLLS OFF OUR MOUNTAIN, AND WE SEE IT OFF WITH A SPEAR IN ITS BELLY."},
	{"npc": CHIEF, "text": "THIS YEAR IT SLIPPED BY US EARLY. NOW IT'S SAT DOWN OVER YOUR LAKE, AND IT WON'T BUDGE."},
	{"who": "barnaby", "solo": "OVER MY LAKE? MOSS IS DOWN THERE, MINDING THE KETTLE!", "crew": "OVER OUR LAKE? MOSS IS DOWN THERE, MINDING THE KETTLE!"},
	{"who": "hilde", "text": "THAT CLOUD WE SAW FROM THE FALLS. I KNEW IT.", "else": "drop"},
	{"npc": CHIEF, "text": "THEN TAKE THE HIGH PASS, UP OVER OUR MOUNTAIN. SHORTEST WAY NORTH, AND IT COMES DOWN BELOW STORMCRAG."},
	{"npc": CHIEF, "text": "BUT GO NOW. THE FIRST SNOW OF WINTER IS COMING, AND WHEN IT SETTLES, THE PASS SHUTS TILL SPRING."},
	{"npc": CHIEF, "text": "AND IF IT THROWS THINGS AT YOU: STRIKE WHAT FLIES, STAND ON WHAT STICKS, AND CHOP IT WHERE IT STOOPS."},
	{"who": "barnaby", "solo": "THANK YOU, CHIEF. AND SORRY ABOUT THE STUMPS.",
		"crew": "THANK YOU, CHIEF. WE'LL TELL THEM BACK HOME HOW YOU THROW."},
	{"npc": CHIEF, "text": "HA! OFF YOU GO, LITTLE ONES."},
]

## What each carving is called when the chief admires it.
const LOOKS := {"carving_bear": "BEAR", "carving_owl": "OWL", "carving_fish": "FISH", "carving_cat": "CAT"}


## A copy of `specs` with {LOOK} filled in.
static func with_look(specs: Array, look: String) -> Array:
	var out: Array = []
	for spec: Variant in specs:
		if typeof(spec) == TYPE_STRING:
			out.append((spec as String).replace("{LOOK}", look))
			continue
		var d: Dictionary = (spec as Dictionary).duplicate()
		for key: String in ["text", "solo", "crew"]:
			if d.has(key):
				d[key] = str(d[key]).replace("{LOOK}", look)
		out.append(d)
	return out
