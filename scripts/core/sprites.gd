class_name Sprites
## Every small sprite in the game, drawn as text, one character per pixel.
## Textures are built once on first use and cached. ("." is transparent.)
##
## tools/preview_sprites.py renders this file to a PNG sheet for quick checks.

const PAL := {
	"K": Color("2b1a17"), # ink / outline
	"H": Color("e8a33d"), "h": Color("b8702a"), # beanie
	"S": Color("f4c08f"), "s": Color("d08a5e"), # skin
	"B": Color("c4632b"), "b": Color("8f4120"), # ginger beard
	"R": Color("d0463b"), "r": Color("7a2730"), # plaid flannel
	"J": Color("4a6a94"), "j": Color("33486a"), # jeans
	"O": Color("5b3a24"), # boots
	"W": Color("a8703a"), "w": Color("74471f"), # wood
	"A": Color("e3e4ea"), "a": Color("8b8fa3"), # steel
	"C": Color("7a4a26"), "c": Color("4a2c16"), "D": Color("a0683a"), "M": Color("f6efdc"), # coconut
	"G": Color("8fae3c"), "g": Color("5d7f2a"), # leaf
	"Y": Color("f6c13d"), "N": Color("ef7b2f"), "n": Color("c8432f"), # mango
	"L": Color("ffd76a"), "l": Color("c98a2b"), "F": Color("fff2b0"), "x": Color("6e6a62"), # lantern
	"P": Color("e8534a"), "p": Color("a33236"), "Q": Color("fff1cf"), "q": Color("7a5a48"), # hearts
	"T": Color("4b4a5a"), "t": Color("6e6d80"), "E": Color("9fd36a"), "v": Color("e8919a"), # Moss the cat
	"1": Color("4f9a52"), "2": Color("2c5e3a"), # Hilde's green flannel
	"3": Color("efe2c4"), "4": Color("c0452f"), # her knit cap
	"5": Color("ecc76a"), "6": Color("b48c3c"), # her braid
	"7": Color("4a86c8"), "8": Color("2a5287"), # Pip's blue flannel
	"9": Color("7a4a26"), "0": Color("4e2c14"), # his shaggy hair
	"e": Color("e88a7a"), # a young lad's blush
	"U": Color("e0b23a"), "u": Color("9c7420"), # Otto's mustard flannel
	"Z": Color("cfc8ba"), "z": Color("938b7d"), # his long beard
	"I": Color("6a5a48"), "i": Color("40342a"), # his flat cap
	"#": Color("ffffff"),
	"k": Color("4f86c6"), "V": Color("86c2ec"), "X": Color("c8ecff"), # ice
	"m": Color("33449a"), "o": Color("5f74d8"), "d": Color("c8d4ff"), "f": Color("2e5a52"), # frost bilberries
}

const UPPER := [
	"....KKKKK.....",
	"...KHHHHHK....",
	"..KHHHHHHHK...",
	"..KhhhhhhhK...",
	"..KSSSSSKSK...",
	"..KsSSSSSSSK..",
	"..KBBSSSBBK...",
	"..KBBBBBBBK...",
	".KRKBBBBBKRK..",
	"KRrRKbbbKRrRK.",
	"KRrRRKKKRRrRK.",
	"KSrRRrRRrRRSK.",
	".KKRRrRRrRKK..",
]

## Hilde: broad and steady. Pom-pom knit cap, a blonde braid down her back.
const UPPER_HILDE := [
	".....KKK......",
	"....K343K.....",
	"....KK3KK.....",
	"...K333333K...",
	"..K33333333K..",
	"..K44444444K..",
	"..K5SSSSKSK...",
	".K56SSSSSSSK..",
	".K65SSSSSSK...",
	".K56KSSSSK....",
	"K65K1KKKK1K...",
	"K56112112111K.",
	"K6K1121121121K",
	"KS112112112SK.",
	".KKK1121121KK.",
]

## Pip: the apprentice. Short, shaggy, no beard yet, and a very big axe.
const UPPER_PIP := [
	"...K.KK.......",
	"..K9K99K......",
	"..K999999K....",
	".K9909990K....",
	"..K9SSSKSK....",
	"..K0SSSSSSK...",
	"..KSeSSSSK....",
	"...KKSSSKK....",
	".K7K8KKK8K7K..",
	"K787K777K787K.",
	"KS877877878SK.",
	".KK7787787KK..",
]

## Otto: the lanky carver. Flat cap, a long grey beard down to his belt.
const UPPER_OTTO := [
	"..............",
	"...KKKKKK.....",
	"..KIIIIIIK....",
	"..KiiiiiiiKKK.",
	"..KSSSSSKKSK..",
	"..KsSSSSSSSSK.",
	"..KZZSSSSZZK..",
	"..KZZZZZZZZK..",
	"..KZzZZzZZK...",
	".KUKZzZZzZKUK.",
	"KUuKZzZZzZKuUK",
	"KUuUKZzZzKUuUK",
	"KSuUUKZzZKUuSK",
	".KKUUuKZKuUKK.",
]

const LEGS := {
	"stand": [
		"...KJJJJJK....",
		"...KJJJJJK....",
		"...KJjKJJK....",
		"..KOOOKOOOK...",
		"..KKKKKKKKK...",
	],
	"run_a": [
		"...KJJJJJK....",
		"..KJjjKJJJK...",
		".KJjK..KJJK...",
		"KOOK...KOOOK..",
		"KKK....KKKK...",
	],
	"run_b": [
		"...KJJJJJK....",
		"...KJJJJJK....",
		"...KjKJOOOK...",
		"..KOOOKKKK....",
		"..KKKK........",
	],
	"run_c": [
		"...KJJJJJK....",
		"..KJJJKjjjK...",
		".KJJK..KjjK...",
		"KOOK...KOOOK..",
		"KKK....KKKK...",
	],
	"jump": [
		"...KJJJJJK....",
		"..KJjjKJJJK...",
		"..KOOK.KJJK...",
		"..KKK..KOOOK..",
		".......KKKK...",
	],
	"fall": [
		"...KJJJJJK....",
		"..KJjKKJJK....",
		"..KJjK.KJJK...",
		".KOOK..KOOOK..",
		".KKK...KKKK...",
	],
}

const AXE := [
	".KK.....",
	"KWWKKKK.",
	"KWWAAAAK",
	"KWWaAAAK",
	"KwWKaaaK",
	"KwWK.KK.",
	"KwWK....",
	"KwWK....",
	"KwWK....",
	"KwWK....",
	"KwWK....",
	"KwWK....",
	".KK.....",
]

## Pip's axe is a size too big for him. He insists he'll grow into it.
const AXE_BIG := [
	".KK......",
	"KWWKKKKK.",
	"KWWAAAAAK",
	"KWWaAAAAK",
	"KwWKaaAAK",
	"KwWK.KaaK",
	"KwWK..KK.",
	"KwWK.....",
	"KwWK.....",
	"KwWK.....",
	"KwWK.....",
	"KwWK.....",
	"KwWK.....",
	"KwWK.....",
	".KK......",
]

## The sharpened axe from the giants' whetstone: same shape, brighter blade.
const AXE_SHARP := [
	".KK.....",
	"KWWKKKK.",
	"KWW##AAK",
	"KWWA#AAK",
	"KwWKAA#K",
	"KwWK.KK.",
	"KwWK....",
	"KwWK....",
	"KwWK....",
	"KwWK....",
	"KwWK....",
	"KwWK....",
	".KK.....",
]

const COCONUT := [
	"..KKK..",
	".KDCCK.",
	"KDCcCCK",
	"KCCCcCK",
	"KCcCCCK",
	".KCCcK.",
	"..KKK..",
]

const COCONUT_HALF := [
	".KKKK.",
	"KMMMMK",
	"KCCCCK",
	".KKKK.",
]

const MANGO := [
	"...gG..",
	"..gG...",
	".KKKK..",
	"KYYNNK.",
	"KYQNNnK",
	"KNNNnnK",
	".KNnnK.",
	"..KKK..",
]

const HEART := [
	".KK.KK.",
	"KPQKPPK",
	"KPPPPpK",
	".KPPpK.",
	"..KpK..",
	"...K...",
]

const HEART_EMPTY := [
	".KK.KK.",
	"KqqKqqK",
	"KqqqqqK",
	".KqqqK.",
	"..KqK..",
	"...K...",
]

const LANTERN_LIT := [
	"..KK..",
	".K..K.",
	"KKKKKK",
	"KlLLlK",
	"KLFFLK",
	"KLFFLK",
	"KlLLlK",
	"KKKKKK",
	"..KK..",
]

const LANTERN_DARK := [
	"..KK..",
	".K..K.",
	"KKKKKK",
	"KxaaxK",
	"KaxxaK",
	"KaxxaK",
	"KxaaxK",
	"KKKKKK",
	"..KK..",
]

const CAT_A := [
	".......K..K.",
	"......KTKKTK",
	"......KTTTTK",
	"......KTETEK",
	"K.KKKKKTTvTK",
	"KKTTTTTKTTK.",
	"KTTtTTTTKK..",
	".KtTTTTTTK..",
	".KTTtTTtTK..",
	"..KKKKKKKK..",
]

const CAT_B := [
	".......K..K.",
	"......KTKKTK",
	"......KTTTTK",
	"......KTETEK",
	"..KKKKKTTvTK",
	".KTTTTTKTTK.",
	"KTTtTTTTKK..",
	"KTtTTTTTTK..",
	"KTTTtTTtTK..",
	"KKKKKKKKKK..",
]

const CAT_BLINK := [
	".......K..K.",
	"......KTKKTK",
	"......KTTTTK",
	"......KTKTKK",
	"..KKKKKTTvTK",
	".KTTTTTKTTK.",
	"KTTtTTTTKK..",
	"KTtTTTTTTK..",
	"KTTTtTTtTK..",
	"KKKKKKKKKK..",
]

## Moss curled up in a lap: eyes shut, a tail flick, and the occasional peek.
const CAT_CURL := [
	"........K..K",
	"..KKKKKKTKKT",
	".KTTtTTTTTTK",
	"KTtTTTtTTKTK",
	"KTTTTTTTTTvK",
	".KKKKKKKKKK.",
]

const CAT_CURL_FLICK := [
	"........K..K",
	"K.KKKKKKTKKT",
	"KKTTtTTTTTTK",
	"KTtTTTtTTKTK",
	"KTTTTTTTTTvK",
	".KKKKKKKKKK.",
]

const CAT_CURL_PEEK := [
	"........K..K",
	"..KKKKKKTKKT",
	".KTTtTTTTTTK",
	"KTtTTTtTTETK",
	"KTTTTTTTTTvK",
	".KKKKKKKKKK.",
]

const HEART_SMALL := [".#.#.", "#####", ".###.", "..#.."]

## Barnaby sitting down at last, facing right: his usual top half, thighs
## out along the seat and boots planted on the floor.
const SEATED_LEGS := [
	"...KJJJJJJJJJK......",
	"...KJJJJJjjJJJK.....",
	"....KKKKKKKKKJJK....",
	"............KJjK....",
	"............KJjK....",
	"............KJjK....",
	"............KJjK....",
	"............KJjK....",
	"............KJjK....",
	"............KJjK....",
	"...........KOOOOOK..",
	"...........KKKKKKK..",
]

## Barnaby's carvings, scattered by the flood: bear, owl, fish and a cat.
const CARVING_BEAR := [
	".KK..KK.",
	"KWWKKWWK",
	"KWWWWWWK",
	"KWKWWKWK",
	".KWwwWK.",
	"KWWWWWWK",
	"KWwWWwWK",
	".KKKKKK.",
]

const CARVING_OWL := [
	"KK....KK",
	"KWKKKKWK",
	"KAKWWKAK",
	"KwKWWKwK",
	".KWllWK.",
	"KWlWWlWK",
	"KWWllWWK",
	".KKKKKK.",
]

const CARVING_FISH := [
	"...KKK...",
	"..KWWWK.K",
	".KWKWWWKW",
	"KWWWwWWWK",
	".KWWWwWKW",
	"..KWWWK.K",
	"...KKK...",
]

const CARVING_CAT := [
	"K..K....",
	"KWKWK...",
	"KWWWK...",
	"KKWKK.K.",
	".KWWKKWK",
	".KWWWWWK",
	".KWwWwWK",
	"..KKKKK.",
]

## Storm-torn bits of the forest, for the axe to meet on the way down.
const DEBRIS := [
	"..KK...",
	".KWWKK.",
	"KWwWWWK",
	".KKwWK.",
	"...KK..",
]

const TWIG := [
	".K...K.",
	"KWK.KGK",
	".KWWWK.",
	"...KWK.",
	"....K..",
]

const STALACTITE := [
	"KKKKK",
	"KAaaK",
	"KAaaK",
	".KaK.",
	".KaK.",
	".KAK.",
	"..K..",
]

## An icicle come loose (Level 7): glassy, pointed, ready to be struck.
const ICICLE := [
	"kVXVk",
	"kVXVk",
	".VXVk",
	".kXV.",
	".kXk.",
	"..X..",
	"..V..",
	"..k..",
]

## Bilberries gone blue with frost (Level 7's mangoes: up on the pass,
## fire is the only warm colour).
const FROSTBERRY := [
	"...f...",
	"..ff...",
	".KK.KK.",
	"KdoKdoK",
	"KomKomK",
	".KKdKK.",
	"..KomK.",
	"...KK..",
]

const ARROW := ["#....", "###..", "#####", "###..", "#...."]

const LEAF := [".##", "##."]
const PUFF := [".#.", "###", ".#."]
const PLUS := [".#.", "###", ".#."]
const DOT := ["#"]
const STREAK := ["#", "#", "#", "#"]
## A little axe points at the selected menu row.
const CURSOR := [".##..", "####.", ".###.", ".#...", "#...."]

static var _cache := {}


static func tex(sprite_name: String) -> Texture2D:
	if not _cache.has(sprite_name):
		_cache[sprite_name] = make(_rows(sprite_name))
	return _cache[sprite_name]


static func make(rows: Array, pal := PAL) -> ImageTexture:
	var h := rows.size()
	var w := (rows[0] as String).length()
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var row: String = rows[y]
		for x in w:
			var ch := row[x]
			if ch != ".":
				img.set_pixel(x, y, pal[ch])
	return ImageTexture.create_from_image(img)


## Top halves, by crew member: Barnaby, Hilde, Pip, Otto (see Crew).
const UPPERS := [UPPER, UPPER_HILDE, UPPER_PIP, UPPER_OTTO]
## Rows of each top half that make up the face, for bubble portraits.
const HEADS := [[0, 8], [0, 9], [0, 8], [1, 9]]


## One of the crew sitting down at last, facing right.
static func seated(jack := 0) -> Texture2D:
	var key := "seated%d" % jack
	if not _cache.has(key):
		var rows: Array = []
		for row: String in UPPERS[jack]:
			rows.append(row + "......")
		rows.append_array(SEATED_LEGS)
		_cache[key] = make(rows)
	return _cache[key]


static func lumberjack_frames(jack := 0) -> Dictionary:
	var key := "lumberjack%d" % jack
	if _cache.has(key):
		return _cache[key]
	var upper: Array = UPPERS[jack]
	var frames := {}
	for frame: Array in [["idle0", "stand", 0], ["idle1", "stand", 1], ["run_a", "run_a", 0], ["run_b", "run_b", 1],
			["run_c", "run_c", 0], ["jump", "jump", 0], ["fall", "fall", 0]]:
		frames[frame[0]] = make(_compose(upper, _legs_for(jack, LEGS[frame[1]]), frame[2]))
	_cache[key] = frames
	return frames


## Height of a crew member's frames in pixels (feet to the top of the hat).
static func height(jack := 0) -> int:
	return (UPPERS[jack] as Array).size() + _legs_for(jack, LEGS["stand"]).size()


## Pip is short (one row less leg); Otto is lanky (one row more).
static func _legs_for(jack: int, legs: Array) -> Array:
	if jack == 2:
		return legs.slice(1)
	if jack == 3:
		return [legs[0]] + legs
	return legs


## A tiny face for the dandelion seed that carries a bubbled lumberjack.
static func portrait(jack := 0) -> Texture2D:
	var key := "portrait%d" % jack
	if not _cache.has(key):
		var span: Array = HEADS[jack]
		var rows: Array = []
		for row: String in (UPPERS[jack] as Array).slice(span[0], span[1]):
			rows.append(row.substr(1, 12))
		_cache[key] = make(rows)
	return _cache[key]


## Pip carries the oversized axe; after the giants' whetstone every blade shines.
static func axe(jack := 0, sharp := false) -> Texture2D:
	var key := "axe%d%s" % [jack, "s" if sharp else ""]
	if not _cache.has(key):
		var rows: Array = AXE_BIG if jack == 2 else AXE
		if sharp:
			var bright: Array = []
			for i in rows.size():
				var row: String = rows[i]
				row = row.replace("a", "A")
				if i >= 2 and i <= 4:
					row = row.replace("AA", "#A")
				bright.append(row)
			rows = bright
		_cache[key] = make(rows)
	return _cache[key]


## A soft round light made of hard pixels: ordered-dithered falloff, three steps.
static func glow(radius: int, color: Color) -> Texture2D:
	var key := "glow%d%s" % [radius, color.to_html()]
	if _cache.has(key):
		return _cache[key]
	var size := radius * 2 + 1
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var d := Vector2(x - radius, y - radius).length() / radius
			var v := clampf(1.0 - d, 0.0, 1.0)
			var level := floorf(v * 3.0 + bayer(x, y))
			if level > 0.0:
				img.set_pixel(x, y, Color(color, minf(level, 3.0) * 0.16))
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


## Five 4x4 tiles from empty to solid, used for retro screen fades and dimming.
static func dither_set() -> Array[Texture2D]:
	if _cache.has("dither"):
		return _cache["dither"]
	var out: Array[Texture2D] = []
	for level in 5:
		var img := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
		for y in 4:
			for x in 4:
				if bayer(x, y) < level / 4.0:
					img.set_pixel(x, y, Color.WHITE)
		out.append(ImageTexture.create_from_image(img))
	_cache["dither"] = out
	return out


static func bayer(x: int, y: int) -> float:
	const M := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	return (M[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0


static func _compose(upper: Array, legs: Array, bob: int) -> Array:
	var h := upper.size() + legs.size()
	var rows: Array = []
	for i in h:
		rows.append("..............")
	for i in upper.size():
		if i + bob < h:
			rows[i + bob] = upper[i]
	for i in legs.size():
		var at := upper.size() + i
		var base: String = rows[at]
		var leg: String = legs[i]
		var merged := ""
		for x in leg.length():
			merged += base[x] if leg[x] == "." else leg[x]
		rows[at] = merged
	return rows


static func _rows(sprite_name: String) -> Array:
	match sprite_name:
		"axe": return AXE
		"coconut": return COCONUT
		"coconut_half": return COCONUT_HALF
		"mango": return MANGO
		"heart": return HEART
		"heart_empty": return HEART_EMPTY
		"lantern_lit": return LANTERN_LIT
		"lantern_dark": return LANTERN_DARK
		"leaf": return LEAF
		"puff": return PUFF
		"plus": return PLUS
		"cursor": return CURSOR
		"streak": return STREAK
		"cat_a": return CAT_A
		"cat_b": return CAT_B
		"cat_blink": return CAT_BLINK
		"heart_small": return HEART_SMALL
		"cat_curl": return CAT_CURL
		"cat_curl_flick": return CAT_CURL_FLICK
		"cat_curl_peek": return CAT_CURL_PEEK
		"axe_big": return AXE_BIG
		"axe_sharp": return AXE_SHARP
		"carving_bear": return CARVING_BEAR
		"carving_owl": return CARVING_OWL
		"carving_fish": return CARVING_FISH
		"carving_cat": return CARVING_CAT
		"debris": return DEBRIS
		"twig": return TWIG
		"stalactite": return STALACTITE
		"icicle": return ICICLE
		"frostberry": return FROSTBERRY
		"arrow": return ARROW
	return DOT
