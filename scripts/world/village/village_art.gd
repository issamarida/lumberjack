class_name VillageArt
## The storm village's people and things, drawn as text one character per
## pixel, at the same density as the crew (see Sprites). Textures are built
## once and cached.
##
## Villagers face right. Each one has a top half (head and shoulders) and a
## bottom half; the slumped pose under the tarp is composed from the same
## rows: head bowed, eyes shut, sitting on an upturned crate.

const PAL := {
	"K": Color("2b1a17"),                       # ink / outline
	"S": Color("f4c08f"), "s": Color("d08a5e"), # skin
	"N": Color("b07a52"), "n": Color("7e5032"), # Bram's skin
	"V": Color("e88a7a"),                       # rosy cheeks
	"W": Color("efe8dc"), "w": Color("b3aaa0"), # white and grey hair
	"P": Color("9a5a8a"), "p": Color("643a5c"), # Maude's plum shawl
	"A": Color("efe2c4"), "a": Color("c9b896"), # apron
	"T": Color("3f6b6a"), "t": Color("2b4a4a"), # Maude's teal skirt
	"O": Color("5b3a24"), "o": Color("3e2618"), # boots
	"B": Color("3a2a22"), "b": Color("5a4232"), # Bram's black hair and beard
	"G": Color("6f8a6a"), "g": Color("4d6249"), # Bram's shirt
	"L": Color("9a6a3e"), "l": Color("6a4428"), # leather apron
	"Y": Color("f0c43a"), "y": Color("b8892a"), # Fenn's oilskins
	"U": Color("3b4a6e"), "u": Color("283350"), # trousers
	"R": Color("d0463b"), "r": Color("8f2a2a"), # Nell's headscarf
	"Q": Color("fff1cf"),                       # cream: polka dots, flour
	"M": Color("5d7fb0"), "m": Color("3e5a86"), # Nell's dress
	"E": Color("7a5a3a"), "e": Color("54402c"), # the elder's long coat
	"C": Color("c9a27a"),                       # his cane
	"D": Color("3f8a5a"),                       # Fenn's green boots
	# Things.
	"F": Color("e8534a"), "f": Color("a33236"), # apple red
	"Z": Color("c3cf5a"), "z": Color("8fae3c"), # pear, leaves
	"H": Color("d9a36a"), "h": Color("a8703a"), # bread crust, wood
	"I": Color("f6c13d"), "i": Color("c98a2b"), # cheese, honey
	"J": Color("a8d8f0"), "j": Color("6f9fc0"), # glass
	"X": Color("ef7b2f"), "x": Color("b8502a"), # carrot
	"q": Color("c58cf0"),                       # turnip top
	"c": Color("fff8ea"),                       # eggshell
	"k": Color("4a6a28"),                       # dark leaf
	"#": Color("ffffff"),
}

# --- the villagers ------------------------------------------------------------

## Maude: a worried old lady. White bun, plum shawl, teal skirt, apron.
const MAUDE_UP := [
	".KKK..........",
	"KWWwK.KKKK....",
	"KWwWKKWWWWK...",
	".KKKWWWWWWWK..",
	"...KWwSSSSSK..",
	"...KWSSSSKSK..",
	"...KwSSSSSSSK.",
	"...KSVSSSSKK..",
	"....KSSSSSK...",
	"...KPPPPPPPK..",
	"..KPpPPPPPpPK.",
	"..KPpPAAAPpPK.",
	".KSKPAAAAAPKSK",
]
const MAUDE_LOW := [
	"..KTTAAAAATTK.",
	"..KTTAAAAATTK.",
	"..KTtAaaaAtTK.",
	"..KTTTTTTTTTK.",
	"...KOOK..KOOK.",
	"...KKKK..KKKK.",
]

## Bram the carpenter: broad, black beard, leather apron, sleeves rolled.
const BRAM_UP := [
	"....KKKKK.....",
	"...KBBBBBK....",
	"..KBBBBBBBK...",
	"..KBNNNNNNK...",
	"..KNNNNNKNK...",
	"..KNNNNNNNNK..",
	"..KBBNNNBBK...",
	"..KBBBBBBBK...",
	"..KKBBBBBKK...",
	".KGKKBBBKKGK..",
	"KGGLLKKKLLGGK.",
	"KGgLLLLLLLgGK.",
	"KNgLLLLLLLgNK.",
	".KKLLlLLlLLKK.",
]
const BRAM_LOW := [
	"...KLLLLLLK...",
	"...KbbbbbbK...",
	"...KbbKKbbK...",
	"..KOOOK.KOOOK.",
	"..KKKKK.KKKKK.",
]

## Fenn the fisher: a sou'wester with a wide brim, yellow oilskins, boots.
const FENN_UP := [
	"....KKKK......",
	"...KYYYYK.....",
	"..KYYYYYYK....",
	".KYyyyyyyYK...",
	"KYYKSSSSSSKKK.",
	"KYKSSSSSKSKYK.",
	".KKSSSSSSSSK..",
	"...KSwwwSSK...",
	"...KKSSSSK....",
	"..KYYYYYYYK...",
	".KYyYYKYYyYK..",
	".KYyYYKYYyYK..",
	".KSyYYKYYySK..",
]
const FENN_LOW := [
	"..KYYYYYYYYK..",
	"...KUUUUUUK...",
	"...KDDKKDDK...",
	"..KDDDK.KDDDK.",
	"..KKKKK.KKKKK.",
]

## Nell the baker: a red polka-dot headscarf, rosy cheeks, floury apron.
const NELL_UP := [
	"....KKKKK.....",
	"...KRRQRRK....",
	"..KRQRRRQRK...",
	".KRRRRRRRRRK..",
	"KrKRSSSSSSK...",
	"KrKSSSSSKSK...",
	".KKSSSSSSSSK..",
	"..KSVSSSVSK...",
	"...KKSSSKK....",
	"..KMMQQQMMK...",
	".KMMQQQQQMMK..",
	"KMMKQQaQQKMMK.",
	"KSMKQQQQQKMSK.",
]
const NELL_LOW := [
	".KMMQQQQQQMMK.",
	".KMMQQQQQQMMK.",
	".KMmMMMMMMmMK.",
	"..KOOK..KOOK..",
	"..KKKK..KKKK..",
]

## The elder: bald and bright-eyed, bushy white brows and moustache, a long
## brown coat and a knobbly cane.
const ELDER_UP := [
	"....KKKK......",
	"...KSSSSK.....",
	"..KWSSSSSK....",
	"..KWSSSSSSK...",
	"..KWSWWKWWK...",
	"..KSSSSSSSSK..",
	"..KSWWWWWWK...",
	"...KWWWWWK....",
	"....KSSSK.....",
	"...KEEEEEK.KK.",
	"..KEeEEEEeEKCK",
	"..KEeEEEEeEKC.",
	"..KSeEEEEeKSC.",
]
const ELDER_LOW := [
	"..KEeEEEEeEKC.",
	"..KEEEeeEEEKC.",
	"...KUUKKUUK.C.",
	"...KOOK.KOOKC.",
	"...KKKK.KKKKK.",
]

## Who is who: [top half, bottom half, the eye (column, row)].
const PEOPLE := {
	"MAUDE": [MAUDE_UP, MAUDE_LOW, Vector2i(9, 5)],
	"BRAM": [BRAM_UP, BRAM_LOW, Vector2i(8, 4)],
	"FENN": [FENN_UP, FENN_LOW, Vector2i(8, 5)],
	"NELL": [NELL_UP, NELL_LOW, Vector2i(8, 5)],
	"ELDER": [ELDER_UP, ELDER_LOW, Vector2i(7, 4)],
}

# --- things -------------------------------------------------------------------

## A split length of willow, bark on, its cut end showing the rings.
const LOG := [
	".KKKKKKKKKK.",
	"KhHhHHhHHKhK",
	"KHHHHhHHKHHK",
	"KhHHHHHhKHhK",
	"KHhHHHHHKhHK",
	".KKKKKKKKKK.",
]

## A plank from the raft, still lashed with a turn of rope.
const PLANK := [
	".KKKKKKKKKKKKKK.",
	"KHHHHHaHHHHHHHHK",
	"KHhHHHaHHHhHHHhK",
	"KhhhhhahhhhhhhhK",
	".KKKKKKKKKKKKKK.",
]

const APPLE := [
	"...kz...",
	"..KKzK..",
	".KFFFFK.",
	"KFQFFFfK",
	"KFFFFFfK",
	"KFFFFffK",
	".KFffFK.",
	"..KKKK..",
]
const PEAR := [
	"...hz...",
	"...Kk...",
	"..KZZK..",
	"..KZZK..",
	".KZQZzK.",
	"KZZZZzzK",
	"KZZZzzzK",
	".KKKKKK.",
]
const LOAF := [
	"..KKKKK...",
	".KHHHHHK..",
	"KHQHHQHHK.",
	"KhHHhHHhHK",
	"KhhhhhhhhK",
	".KKKKKKKK.",
]
const CHEESE := [
	"....KKK.",
	"..KKIIIK",
	"KKIIiIIK",
	"KIIIIIiK",
	"KIiIIIIK",
	"KiiiiiiK",
	".KKKKKK.",
]
const JAM := [
	".KKKKK..",
	"KQQQQQK.",
	".KhhhK..",
	"KJffFJK.",
	"KJfffJK.",
	"KJfffjK.",
	".KKKKK..",
]
const HONEY := [
	"..KKKK..",
	".KiiiiK.",
	"KIIIIIIK",
	"KiiiiiiK",
	"KIIQIIIK",
	"KIIIIiiK",
	".KKKKKK.",
]
const CARROT := [
	"..z.kz..",
	"...zkk..",
	"..KXXK..",
	"..KXxK..",
	"..KXXK..",
	"...KxK..",
	"...KXK..",
	"....K...",
]
const TURNIP := [
	".z.kz.z.",
	"..zkkz..",
	".KqqqqK.",
	"KqqcqqqK",
	"KccccccK",
	".KccccK.",
	"..KccK..",
	"...KK...",
]
const EGGS := [
	"..KK.KK.",
	".KccKccK",
	"KhKccKcK",
	"KhhhhhhK",
	"KhHhHhhK",
	".KKKKKK.",
]
const PIE := [
	"..KKKKK...",
	".KHQHQHK..",
	"KHHhHHhHK.",
	"KfHHfHHfK.",
	"KhhhhhhhhK",
	".KKKKKKKK.",
]

## The ten lots of winter stores, in the order they are placed.
const FOOD := ["apple", "honey", "loaf", "cheese", "jam", "carrot", "turnip", "eggs", "pie", "pear"]

## Task icons on the notice board: a cat's face, a log, a plank, a loaf.
const ICON_CAT := [
	"K.....K.",
	"KK...KK.",
	"KTTTTTK.",
	"KTETTEK.",
	"KTTvTTK.",
	".KTTTK..",
	"..KKK...",
]

## A speech bubble: stand here and chop to talk.
const SPEECH := [
	".KKKKKKK.",
	"KQQQQQQQK",
	"KQKQKQKQK",
	"KQQQQQQQK",
	".KKQKKKK.",
	"...KK....",
]

## Something to say: a little "!" over anyone with a favour to ask.
const BANG := [
	"KK",
	"YK",
	"YK",
	"KK",
	"YK",
	"KK",
]

static var _cache := {}


static func tex(name: String) -> Texture2D:
	if not _cache.has(name):
		_cache[name] = Sprites.make(_rows(name), _pal())
	return _cache[name]


static func _pal() -> Dictionary:
	if not _cache.has("_pal"):
		var p := PAL.duplicate()
		# Moss's colours, for the cat icon.
		p["T"] = Sprites.PAL["T"]
		p["E"] = Sprites.PAL["E"]
		p["v"] = Sprites.PAL["v"]
		_cache["_pal"] = p
	return _cache["_pal"]


static func _rows(name: String) -> Array:
	match name:
		"log": return LOG
		"plank": return PLANK
		"apple": return APPLE
		"pear": return PEAR
		"loaf": return LOAF
		"cheese": return CHEESE
		"jam": return JAM
		"honey": return HONEY
		"carrot": return CARROT
		"turnip": return TURNIP
		"eggs": return EGGS
		"pie": return PIE
		"speech": return SPEECH
		"bang": return BANG
	return ["#"]


static func icon_cat() -> Texture2D:
	if not _cache.has("icon_cat"):
		_cache["icon_cat"] = Sprites.make(ICON_CAT, _pal())
	return _cache["icon_cat"]


## A villager's frames: "stand", "blink", "sit" (slumped, eyes shut) and
## "step" (one boot forward, for walking).
static func person(who: String) -> Dictionary:
	var key := "person_" + who
	if _cache.has(key):
		return _cache[key]
	var spec: Array = PEOPLE[who]
	var up: Array = spec[0]
	var low: Array = spec[1]
	var eye: Vector2i = spec[2]
	var frames := {}
	frames["stand"] = Sprites.make(up + low, PAL)
	frames["blink"] = Sprites.make(_shut(up, eye) + low, PAL)
	frames["sit"] = Sprites.make(_sit(up, low, eye), PAL)
	frames["step"] = Sprites.make(up + _step(low), PAL)
	_cache[key] = frames
	return frames


## The dialogue box face: the head rows, trimmed to 12 wide.
static func face(who: String) -> Texture2D:
	var key := "face_" + who
	if not _cache.has(key):
		var up: Array = (PEOPLE[who] as Array)[0]
		var rows: Array = []
		for i in mini(9, up.size()):
			rows.append((up[i] as String).substr(1, 12))
		_cache[key] = Sprites.make(rows, PAL)
	return _cache[key]


static func faces() -> Dictionary:
	var out := {}
	for who: String in PEOPLE:
		out[who] = face(who)
	return out


## Height of a villager standing, feet to crown.
static func height(who: String) -> int:
	var spec: Array = PEOPLE[who]
	return (spec[0] as Array).size() + (spec[1] as Array).size()


## Eyes shut: the pupil becomes a soft lid.
static func _shut(up: Array, eye: Vector2i) -> Array:
	var out := up.duplicate()
	var row: String = out[eye.y]
	out[eye.y] = row.substr(0, eye.x) + "s" + row.substr(eye.x + 1)
	return out


## Slumped on an upturned crate: head bowed forward over the chest, eyes
## shut, knees drawn up. Same width, five rows shorter.
static func _sit(up: Array, low: Array, eye: Vector2i) -> Array:
	var shut := _shut(up, eye)
	var head := 9
	var rows: Array = []
	for i in head:
		var r: String = shut[i]
		rows.append("." + r.substr(0, r.length() - 1))
	# The bowed head sinks into the shoulders: drop the first shoulder row.
	for i in range(head + 1, up.size()):
		rows.append(shut[i])
	# Knees drawn up in front, boots tucked under.
	var top: String = low[0]
	var knee := ""
	for x in top.length():
		knee += top[x] if x < 11 else ("K" if x == 11 else ".")
	rows.append(knee)
	rows.append(low[low.size() - 2])
	rows.append(low[low.size() - 1])
	return rows


## A walking step: one boot forward.
static func _step(low: Array) -> Array:
	var out := low.duplicate()
	var n := out.size()
	out[n - 2] = "." + (out[n - 2] as String).substr(0, 13)
	out[n - 1] = "." + (out[n - 1] as String).substr(0, 13)
	return out
