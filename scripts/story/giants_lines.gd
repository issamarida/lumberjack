class_name GiantsLines
## Everything said in Level 6, as Story specs (fitted to whoever is in the
## run: solo lines in the singular, crewmates' lines handed to someone
## present or dropped). Giants speak with {"npc": NAME}.
##
## The story: every autumn the Old Squall rolls down off the giants'
## mountain and the giants see it off with spears: red war spears to sting
## it, golden rope-spears to pin it and haul it down off the peaks. This
## year it slipped past them in the night, so today is the Moot: the whole
## village out on the throwing range, practising for when it comes back.
## The only road north runs straight down that range. Gunnar tells the crew
## so, the horn blows, and they cross it under the giants' throws: strike
## the red ones for a lift, ride the golden ones across on their ropes. At
## the far end Chief Halldor keeps the old custom (nobody sits at his fire
## till they have crossed his own throws), and it turns out the stumps
## they woke among were felled for rope-poles, not for looks.
##
## {LOOK} in the chief's lines is the carving he is given ("BEAR", "OWL"...).

const CHIEF := "CHIEF HALLDOR"
const GUNNAR := "GUNNAR"

## Waking in the hollow, among stumps the size of houses (said on the move).
## Somewhere ahead, something big is driving posts into the ground.
const WAKE := [
	{"who": "barnaby", "text": "WHO IN THE WORLD CHOPPED THESE?"},
	{"who": "otto", "text": "NOBODY WITH AN AXE OUR SIZE.", "else": "drop"},
	{"who": "pip", "text": "...AND WHAT'S MAKING THAT THUMPING?", "else": "barnaby"},
]

## The village gate: a boot the size of a cabin (said on the move).
const BOOT := [
	{"who": "pip", "text": "IS THAT A BOOT? THAT'S A BOOT.", "else": "barnaby"},
	{"who": "hilde", "text": "THEN SOMEWHERE THERE'S A FOOT.", "else": "drop"},
]

## Gunnar at the chopping stump, by the start of the range (pauses). The
## horn blows on the line marked "cue": "horn", and the range opens when
## the conversation closes.
const MOOT := [
	{"npc": GUNNAR, "solo": "LITTLE FOLK? ON MOOT DAY? YOU PICKED A MORNING FOR IT.",
		"crew": "LITTLE FOLK? A WHOLE CREW, ON MOOT DAY? YOU PICKED A MORNING FOR IT."},
	{"who": "barnaby", "text": "MOOT DAY?"},
	{"npc": GUNNAR, "text": "EVERY AUTUMN THE OLD SQUALL ROLLS OFF OUR MOUNTAIN, AND WE SEE IT OFF WITH SPEARS."},
	{"npc": GUNNAR, "text": "THIS YEAR IT SLIPPED BY US IN THE NIGHT. SO TODAY WE PRACTISE, FOR WHEN IT COMES BACK."},
	{"who": "hilde", "text": "AND THE ROAD NORTH?", "else": "barnaby"},
	{"npc": GUNNAR, "text": "RUNS RIGHT DOWN THE RANGE.", "cue": "horn"},
	{"npc": GUNNAR, "text": "...WHICH IS OPEN. RED SPEARS STING: HIT ONE ON THE FLY, IT'LL THROW YOU SKY HIGH."},
	{"npc": GUNNAR, "text": "GOLD ONES CARRY ROPE. ONE BITES AT YOUR FEET? STEP ON, AND GET HAULED ACROSS."},
	{"npc": GUNNAR, "text": "CHIEF'S AT THE FAR END. TELL HIM GUNNAR SENT YOU!"},
	{"only": "crew", "who": "pip", "text": "WE'RE CROSSING THAT ON PURPOSE?", "else": "drop"},
	{"only": "solo", "who": "barnaby", "text": "WELL. NORTH IS NORTH."},
]

## The chief's calls from his ledge, in a speech bubble between waves (not
## in the dialogue bar, so the clearing stays in view). It is his custom:
## nobody sits at his fire till they have crossed his throws.
const TAUNTS := {
	"open": {"solo": "GUNNAR'S LITTLE ONE! CROSS MY THROWS, AND YOU EAT AT MY FIRE!", "crew": "GUNNAR'S LITTLE ONES! CROSS MY THROWS, AND YOU EAT AT MY FIRE!"},
	"wave1": "RED ONES FIRST! STRIKE 'EM, DON'T DODGE 'EM!",
	"wave2": "HO HO! QUICK FEET! NOW FASTER!",
	"wave3": "GOLD ONE! THIS IS HOW WE HAUL THE SQUALL DOWN! RIDE IT!",
	"again": "UP YOU GET! AGAIN!",
}

## Reaching his ledge (pauses). The offer depends on whether any carvings
## survived the journey.
const LAUGH := [
	{"npc": CHIEF, "text": "HAAA HA HA HA!"},
	{"npc": CHIEF, "text": "A HUNDRED YEARS NOBODY'S CROSSED MY THROWS. NOT EVEN THE SQUALL!"},
	{"who": "barnaby", "text": "GUNNAR SENT US, CHIEF. WE'RE JUST TRYING TO GET HOME."},
]
const OFFER := [
	{"who": "barnaby", "solo": "I'VE NOTHING BUT MY CARVINGS. A SEAT AT YOUR FIRE'S WORTH ONE.",
		"crew": "WE'VE NOTHING BUT OUR CARVINGS. A SEAT AT YOUR FIRE'S WORTH ONE."},
]
const OFFER_NONE := [
	{"who": "barnaby", "solo": "THE SQUALL TOOK EVERY CARVING I HAD.",
		"crew": "THE SQUALL TOOK EVERY CARVING WE HAD."},
	{"who": "barnaby", "text": "HOLD STILL A MOMENT. I'LL WHITTLE YOU ONE."},
]

## He holds the little carving up to his eye (pauses), and owns up to the
## ragged stumps the crew woke among.
const ADMIRE := [
	{"npc": CHIEF, "text": "WELL, I'LL BE. A LITTLE {LOOK}! CUTS AS CLEAN AS NEW SNOW."},
	{"npc": CHIEF, "text": "WE FELL TREES FOR ROPE-POLES, TO HAUL A STORM DOWN. NEVER LEARNED TO MAKE THEM PRETTY."},
	{"who": "otto", "text": "PRETTY JUST TAKES PATIENCE.", "else": "drop"},
	{"npc": CHIEF, "solo": "FAIR TRADE, THEN. HAND ME THAT AXE OF YOURS.",
		"crew": "FAIR TRADE, THEN. HAND ME THOSE AXES OF YOURS."},
]

## After the whetstone (pauses): where the Squall went, and the way after it.
const SEND_OFF := [
	{"npc": CHIEF, "text": "THERE. SHARP ENOUGH TO SPLIT A SUNBEAM."},
	{"who": "hilde", "text": "AND IT REACHES FURTHER. FEEL THAT SWING.", "else": "barnaby"},
	{"npc": CHIEF, "text": "NOW, THE SQUALL. IT'S SAT DOWN OVER A LAKE NORTH OF HERE, AND IT WON'T BUDGE."},
	{"who": "barnaby", "solo": "A LAKE WITH A CABIN ON IT? MOSS IS DOWN THERE, MINDING THE KETTLE!",
		"crew": "A LAKE WITH A CABIN ON IT? THAT'S OURS! MOSS IS DOWN THERE!"},
	{"who": "hilde", "text": "THE BLACK CLOUD WE SAW FROM THE FALLS.", "else": "drop"},
	{"npc": CHIEF, "text": "THEN TAKE THE HIGH PASS, OVER OUR MOUNTAIN. QUICKEST WAY NORTH."},
	{"npc": CHIEF, "text": "GO NOW. WHEN THE FIRST SNOW SETTLES, THE PASS SHUTS TILL SPRING."},
	{"npc": CHIEF, "text": "AND WHEN YOU MEET IT: STRIKE WHAT FLIES, STAND ON WHAT STICKS, CHOP IT WHERE IT STOOPS."},
	{"who": "barnaby", "solo": "THANK YOU, CHIEF. I WON'T FORGET YOUR FIRE.",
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
