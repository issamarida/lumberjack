class_name CarvingLore
## What each of the crew's carvings is called, and the memory carved into it.
##
## Three carvings hide in every level, and each one is a little bear, owl,
## fish or cat (Carving.LOOKS[(level + index) % 4]); the names here match.
## When one is found the HUD shows its name and memory for a moment, and the
## fireside ending names the ones standing on the mantel.
##
## Some memories name a crewmate. Like every other line, they only do so
## when that crewmate is in the run: each carving lists its versions best
## first, a version names the crewmates it needs in "needs", and the last
## version names nobody but Barnaby and Moss, so it always fits.
##
## Levels are numbered as the campaign will run: 8 is the Old Squall's
## ridge (Stormcrag) and 9 the sunny forest home.

const LORE := {
	1: [
		[
			{"needs": ["otto", "pip"], "name": "OTTO'S FIRST OWL", "memory": "CARVED THE WINTER PIP JOINED THE CREW."},
			{"needs": ["otto"], "name": "OTTO'S FIRST OWL", "memory": "CARVED HIS FIRST WINTER ON THE CREW. IT STILL LOOKS SURPRISED."},
			{"name": "THE FIRST OWL", "memory": "BARNABY'S FIRST OWL. IT STILL LOOKS SURPRISED ABOUT IT."},
		],
		[{"name": "THE ONE THAT GOT AWAY", "memory": "A PIKE AS LONG AS AN OAR. THIS ONE STAYED PUT."}],
		[{"name": "MOSS ON THE WOODPILE", "memory": "HIS FAVOURITE SPOT, SUN OR SNOW. CARVED FROM LIFE."}],
	],
	2: [
		[{"name": "THE RIVER TROUT", "memory": "WHITTLED ON THE RAFT, ONE BEND OF THE RIVER AT A TIME."}],
		[{"name": "THE KETTLE CAT", "memory": "MOSS, CURLED ROUND THE KETTLE TO KEEP IT COMPANY."}],
		[{"name": "THE CANDLE BEAR", "memory": "CARVED WHILE LAST AUTUMN'S SQUALL RATTLED THE SHUTTERS."}],
	],
	3: [
		[
			{"needs": ["hilde"], "name": "THE CHERRYWOOD CAT", "memory": "HILDE SAYS IT LOOKS LIKE IT'S PLOTTING. IT IS."},
			{"name": "THE CHERRYWOOD CAT", "memory": "IT LOOKS LIKE IT'S PLOTTING SOMETHING. IT IS."},
		],
		[
			{"needs": ["pip"], "name": "PIP'S BEAR", "memory": "HIS VERY FIRST CARVING. THREE LEGS, AND PROUD OF EVERY ONE."},
			{"name": "THE LOPSIDED BEAR", "memory": "BARNABY'S VERY FIRST CARVING. KEPT FOR LUCK."},
		],
		[{"name": "THE SLEEPY OWL", "memory": "CARVED WITH ITS EYES SHUT. OWLS NEED THEIR REST TOO."}],
	],
	4: [
		[
			{"needs": ["pip"], "name": "THE HONEY BEAR", "memory": "PAWS DEEP IN A HONEY POT. PIP ONCE TRIED TO LICK IT."},
			{"name": "THE HONEY BEAR", "memory": "PAWS DEEP IN A HONEY POT, AND NOT A BIT SORRY."},
		],
		[
			{"needs": ["otto"], "name": "THE BEARDED OWL", "memory": "OTTO GAVE IT HIS OWN BEARD. NOBODY HAD THE HEART TO SAY."},
			{"name": "THE SNOWY OWL", "memory": "PALE BIRCH. SET IT ON A SNOWBANK AND IT VANISHES."},
		],
		[{"name": "THE LEAPING SALMON", "memory": "CARVED MID-LEAP, THE WAY THEY CLIMB THE FALLS."}],
	],
	5: [
		[{"name": "THE MOONLIGHT OWL", "memory": "CARVED ON THE DOCK UNDER A FULL MOON, IN ONE SITTING."}],
		[{"name": "THE SUPPER FISH", "memory": "SO LIFELIKE THAT MOSS TRIED TO EAT IT. TWICE."}],
		[{"name": "MOSS THE MIGHTY", "memory": "MOSS, CARVED TWICE LIFE SIZE. HE THOUGHT THAT WAS FAIR."}],
	],
	6: [
		[{"name": "THE OLD CATFISH", "memory": "THE LAKE'S OLDEST RESIDENT, AND MOSS'S OLDEST ENEMY."}],
		[
			{"needs": ["hilde"], "name": "THE POM-POM CAT", "memory": "A CAT IN HILDE'S CAP. SHE PRETENDS TO HATE IT."},
			{"name": "THE CAT IN A CAP", "memory": "MOSS IN A KNITTED CAP. HE DID NOT CARE FOR IT."},
		],
		[{"name": "THE TALL-TALE BEAR", "memory": "BARNABY MET IT ONCE, HE SAYS. IT GROWS WITH EVERY TELLING."}],
	],
	7: [
		[{"name": "MOSS AND THE LIGHTS", "memory": "MOSS ON THE PORCH RAIL, EARS UP AT THE NORTHERN LIGHTS."}],
		[
			{"needs": ["otto"], "name": "THE SNOWBOUND BEAR", "memory": "OTTO CARVED IT WHILE SNOWED IN UP HERE. IT HAS HIS FROWN."},
			{"name": "THE SNOWBOUND BEAR", "memory": "CARVED WHILE SNOWED IN AT THE TOP OF THE PASS. IT LOOKS COLD."},
		],
		[
			{"needs": ["hilde"], "name": "THE FIRST-FROST OWL", "memory": "PUFFED UP AGAINST THE COLD. HILDE KNITTED IT A SCARF."},
			{"name": "THE FIRST-FROST OWL", "memory": "FEATHERS PUFFED UP AGAINST THE COLD, LIKE EVERY OWL ON THE FIRST FROSTY NIGHT."},
		],
	],
	8: [
		[
			{"needs": ["otto"], "name": "THE STUBBORN BEAR", "memory": "FEET PLANTED, CHIN UP. OTTO SAYS IT'S BARNABY TO THE LIFE."},
			{"name": "THE STUBBORN BEAR", "memory": "FEET PLANTED, CHIN UP. NO STORM WAS GOING TO SHIFT IT."},
		],
		[
			{"needs": ["hilde"], "name": "HILDE'S WEATHER OWL", "memory": "SHE SWEARS ITS FEATHERS RUFFLE BEFORE A STORM."},
			{"name": "THE WEATHER OWL", "memory": "IT SAT ON THE SILL AND KEPT AN EYE OUT FOR SQUALLS."},
		],
		[{"name": "THE RAINBOW TROUT", "memory": "SPECKLED WITH EVERY PAINT POT IN THE CABIN."}],
	],
	9: [
		[{"name": "THE DOORSTEP OWL", "memory": "IT ALWAYS GUARDED THE CABIN DOOR. SOON IT WILL AGAIN."}],
		[
			{"needs": ["pip"], "name": "THE FIRST CATCH", "memory": "PIP'S FIRST FISH. THE REAL ONE WAS A GOOD DEAL SMALLER."},
			{"name": "THE PRIZE FISH", "memory": "BARNABY'S BIGGEST CATCH. THE REAL ONE WAS A GOOD DEAL SMALLER."},
		],
		[{"name": "MOSS, WAITING UP", "memory": "CARVED THE NIGHT BEFORE THE RAFT LEFT. HE'S WAITING STILL."}],
	],
}

## What each look is called, for a carving the table does not know.
const WORDS := {"carving_bear": "BEAR", "carving_owl": "OWL", "carving_fish": "FISH", "carving_cat": "CAT"}


## The sprite of carving `index` (0..2) in level `level`.
static func look(level: int, index: int) -> String:
	return Carving.LOOKS[(level + index) % Carving.LOOKS.size()]


## {"name", "memory"} for one carving, fitted to the crew in the run.
static func entry(level: int, index: int) -> Dictionary:
	var present := Story.crew()
	var versions: Array = (LORE.get(level, []) as Array)[index] if index < (LORE.get(level, []) as Array).size() else []
	for v: Dictionary in versions:
		var fits := true
		for key: String in v.get("needs", []):
			if not Crew.index_of(key) in present:
				fits = false
		if fits:
			return {"name": v["name"], "memory": v["memory"]}
	return {"name": "A LITTLE " + str(WORDS.get(look(level, index), "CARVING")), "memory": "CARVED BY THE LAKE FOR THE SOUTHERN MARKET."}


static func name_of(level: int, index: int) -> String:
	return entry(level, index)["name"]


## The carvings on the mantel at the end, as [level, index] in journey
## order: every one found, less the one traded to the giants' chief.
static func on_mantel() -> Array:
	var traded := traded_key()
	var out: Array = []
	for key: String in Run.carvings:
		if key != traded:
			var parts := key.split(":")
			out.append([int(parts[0]), int(parts[1])])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	return out


## Which carving went to the chief, or "" if none did. The chief takes one
## found in his own village if there is one, else the first one found (the
## same choice GiantChief._trade makes).
static func traded_key() -> String:
	if not Run.traded:
		return ""
	var pick := ""
	for key: String in Run.carvings:
		if pick == "" or key.begins_with("6:"):
			pick = key
	return pick
