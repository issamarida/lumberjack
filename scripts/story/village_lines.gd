class_name VillageLines
## Everything said in the storm village (Level 3), and what the crew says
## back. Every entry is a Story spec, so a line belongs to whoever is in the
## run: villagers speak with "npc", crewmates who are not here drop out, and
## solo runs read in the singular. The Old Squall flooded the village the
## same night it chased the crew down the river.
##
## Tasks are numbered as on the notice board: 0 the cat, 1 the wood,
## 2 the bridge, 3 the food.

## Who asks for each task (also the name on their dialogue face).
const ASKER := ["MAUDE", "BRAM", "FENN", "NELL"]

## The crew walks in through the south gate at dawn; the elder meets them.
const WELCOME := [
	{"npc": "ELDER", "solo": "WELL NOW. SOMEBODY WALKED OUT OF THE OLD SQUALL ON TWO FEET.", "crew": "WELL NOW. A WHOLE CREW WALKED OUT OF THE OLD SQUALL ON THEIR FEET."},
	{"npc": "ELDER", "text": "IT CAME EARLY THIS YEAR, AND ANGRY. THE RIVER ROSE IN THE NIGHT: ROOFS TORN OPEN, STORES SCATTERED, OUR BRIDGE GONE."},
	{"who": "barnaby", "solo": "IT CAUGHT ME ON THE RIVER TOO, AND SMASHED MY RAFT. I'M HEADED NORTH, FOR HOME. IS THE ROAD OPEN?",
		"crew": "IT CAUGHT US ON THE RIVER TOO, AND SMASHED OUR RAFT. WE'RE HEADED NORTH, FOR HOME. IS THE ROAD OPEN?"},
	{"npc": "ELDER", "text": "WE BARRED THE NORTH GATE WHEN THE WATER ROSE, AND NOBODY HERE HAS THE HEART TO LIFT IT."},
	{"npc": "ELDER", "solo": "LEND US A HAND, AND I'LL OPEN IT FOR YOU MYSELF.", "crew": "LEND US A HAND, ALL OF YOU, AND I'LL OPEN IT MYSELF."},
	{"npc": "ELDER", "text": "FOUR OF US ARE IN A FIX. THE NOTICE BOARD IN THE SQUARE KEEPS COUNT."},
	{"who": "hilde", "text": "WE'VE MENDED WORSE THAN A FEW ROOFS. POINT THE WAY.", "else": "drop"},
]

## The elder, any time before all four are done. {LEFT} is how many remain.
const ELDER_WAIT := [
	{"npc": "ELDER", "text": "ANY OF THE FOUR WILL DO. LOOK FOR THE GLUM FACES UNDER THE TARPS."},
]
const ELDER_DONE := [
	{"npc": "ELDER", "text": "GO ON, THEN. THE FALLS ARE A FINE SIGHT IN THE MORNING."},
]
const ELDER_SOME := [
	{"npc": "ELDER", "text": "{LEFT} MORE TO GO. AND LOOK, THE CLOUD'S ALREADY THINNING."},
]

## Each task: the ask (the crew sets off when it closes), and the thanks
## when the crew comes back with what was needed.
const ASK := [
	[
		{"npc": "MAUDE", "text": "OH, THANK GOODNESS. IT'S SMUDGE, MY CAT. SHE BOLTED AT THE THUNDER."},
		{"npc": "MAUDE", "text": "SHE'S UP ON THE HIGHEST ROOF IN THE OLD TOWN, AND SHE WON'T COME DOWN FOR ANYONE."},
		{"npc": "MAUDE", "text": "MUSHROOMS CAME UP ALL OVER THE ROOFS IN THE RAIN. BIG RED ONES. THEY'RE TERRIBLY BOUNCY."},
		{"who": "pip", "text": "A CAT UP A ROOF? I'M GREAT AT HEIGHTS!", "else": "drop"},
		{"who": "barnaby", "solo": "LEAVE IT TO ME.", "crew": "LEAVE IT TO US."},
	],
	[
		{"npc": "BRAM", "text": "HALF THE ROOFS IN THE VILLAGE ARE OPEN TO THE SKY, AND I'VE NOT A STICK OF TIMBER LEFT."},
		{"npc": "BRAM", "text": "THE OLD WILLOW BY THE MILL POND SPLIT IN THE SQUALL. GOOD WOOD, ACROSS THE WATER."},
		{"npc": "BRAM", "text": "BRING ME THREE LOGS. THE WILLOW KEEPS DROPPING TWIGS: CHOP THEM IN THE AIR AND YOU'LL FLY."},
		{"npc": "BRAM", "text": "AND DON'T FRET ABOUT A DUNKING. THE POND'S COLD, NOT DEEP."},
		{"who": "otto", "text": "WILLOW. SOFT AS BUTTER UNDER THE KNIFE.", "else": "drop"},
	],
	[
		{"npc": "FENN", "text": "THE RIVER TOOK OUR BRIDGE IN THE NIGHT. EVERY LAST BOARD OF IT."},
		{"npc": "FENN", "text": "BUT THERE'S PLANKS WASHED UP ALL DOWN THE BANK. STOUT ONES, STILL LASHED WITH ROPE."},
		{"who": "barnaby", "solo": "LASHED WITH ROPE? THOSE ARE FROM MY RAFT!", "crew": "LASHED WITH ROPE? THOSE ARE FROM OUR RAFT!"},
		{"npc": "FENN", "text": "THEN THEY'VE FETCHED UP IN THE RIGHT PLACE. THREE WILL DO. MIND THE DRIFTWOOD, IT SNAPS."},
	],
	[
		{"npc": "NELL", "text": "THE FLOOD BURST OUR STOREHOUSE AND SCATTERED THE WINTER STORES ALL OVER THE ORCHARD."},
		{"npc": "NELL", "text": "LOAVES, CHEESE, HONEY, JAM: TEN LOTS IN ALL. NOT A CRUMB TO SPARE."},
		{"npc": "NELL", "text": "LOOK HIGH AND LOW. FOOD HAS A WAY OF HIDING IN THE ODDEST CORNERS."},
		{"who": "pip", "text": "A FOOD HUNT? NOW THAT'S MY KIND OF FAVOUR!", "else": "drop"},
	],
]

const THANKS := [
	[
		{"npc": "MAUDE", "text": "SMUDGE! YOU SILLY, SILLY THING. COME HERE."},
		{"npc": "MAUDE", "solo": "BLESS YOU, DEAR. NOW MY STOVE CAN BURN AND MY CHIMNEY CAN SMOKE.", "crew": "BLESS YOU, DEARS. NOW MY STOVE CAN BURN AND MY CHIMNEY CAN SMOKE."},
	],
	[
		{"npc": "BRAM", "text": "THREE FINE LOGS! THAT'S EVERY ROOF IN THE VILLAGE SEEN TO."},
		{"who": "hilde", "text": "WE'LL HOLD THE LADDER.", "else": "drop"},
	],
	[
		{"npc": "FENN", "text": "THERE SHE STANDS: FINEST BRIDGE ON THE RIVER, AND ONCE A RAFT."},
		{"who": "otto", "text": "SHE'LL FLOAT, IF THE RIVER EVER COMES BACK FOR HER.", "else": "drop"},
	],
	[
		{"npc": "NELL", "text": "EVERY LAST BITE! YOU'VE SAVED OUR WINTER."},
		{"npc": "NELL", "solo": "NOW TAKE SOME FOR THE ROAD. YOU LOOK HALF STARVED.", "crew": "NOW TAKE SOME FOR THE ROAD. YOU ALL LOOK HALF STARVED."},
		{"who": "barnaby", "solo": "KEEP IT. I'LL FIND SOMETHING ON THE WAY.", "crew": "KEEP IT. WE'LL FIND SOMETHING ON THE WAY."},
		{"who": "pip", "text": "...WE WILL?", "else": "drop"},
		{"npc": "NELL", "text": "WELL... IF YOU'RE SURE. THE OVEN'S LIT, AT LEAST. SMELL THAT."},
	],
]

## Said once Smudge is safe in someone's arms, up on the roof.
const FOUND_CAT := [
	{"who": "barnaby", "text": "LOOKS JUST LIKE MOSS. HOPE THE OLD BOY'S MINDING THAT KETTLE."},
]

## A villager whose favour is done, if you stop by again (said on the move).
const AFTER := [
	[{"npc": "MAUDE", "solo": "SMUDGE HASN'T LEFT MY LAP SINCE. THANK YOU, DEAR.", "crew": "SMUDGE HASN'T LEFT MY LAP SINCE. THANK YOU, DEARS."}],
	[{"npc": "BRAM", "text": "LISTEN TO THAT SAW SING."}],
	[{"npc": "FENN", "text": "THE FISH ARE BITING AGAIN. SO'S THE WIND, MIND."}],
	[{"npc": "NELL", "text": "FIRST BREAD SINCE THE SQUALL. YOU'RE SURE YOU WON'T...? NO?"}],
]

## All four done: the elder lifts the bar on the north gate.
const FINALE := [
	{"npc": "ELDER", "text": "SMOKE IN EVERY CHIMNEY, AND THE SUN COME OUT TO SEE IT. WELL, WELL."},
	{"npc": "ELDER", "solo": "A PROMISE IS A PROMISE. THE NORTH ROAD IS YOURS, LUMBERJACK.", "crew": "A PROMISE IS A PROMISE. THE NORTH ROAD IS YOURS, LUMBERJACKS."},
	{"npc": "ELDER", "text": "IT CLIMBS UP BESIDE THE FALLS. MIND YOUR FOOTING, AND MIND THE SKY: THE SQUALL WENT THAT WAY TOO."},
	{"who": "barnaby", "solo": "THANK YOU. HOME'S THIS WAY.", "crew": "THANK YOU. COME ON, ALL OF YOU. HOME'S THIS WAY."},
]

## Shown over the stage while a task is under way (the counter's label).
const COUNTER := ["SMUDGE IS UP TOP", "LOGS", "PLANKS", "FOOD"]
const COUNTER_DONE := ["GOT HER!", "BACK TO BRAM", "BACK TO FENN", "BACK TO NELL"]


## A copy of `specs` with {LEFT} filled in.
static func fill(specs: Array, left: int) -> Array:
	var out: Array = []
	for spec: Variant in specs:
		if typeof(spec) == TYPE_DICTIONARY:
			var d: Dictionary = (spec as Dictionary).duplicate()
			for k: String in ["text", "solo", "crew"]:
				if d.has(k):
					d[k] = str(d[k]).replace("{LEFT}", ["NONE", "ONE", "TWO", "THREE", "FOUR"][clampi(left, 0, 4)])
			out.append(d)
		else:
			out.append(spec)
	return out
