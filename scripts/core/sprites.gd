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
	"#": Color("ffffff"),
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

const LEAF := [".##", "##."]
const PUFF := [".#.", "###", ".#."]
const PLUS := [".#.", "###", ".#."]
const DOT := ["#"]
const STREAK := ["#", "#", "#", "#"]
const CURSOR := ["..##", ".###", "##..", "#..."]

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


static func seated() -> Texture2D:
	if not _cache.has("seated"):
		var rows: Array = []
		for row: String in UPPER:
			rows.append(row + "......")
		rows.append_array(SEATED_LEGS)
		_cache["seated"] = make(rows)
	return _cache["seated"]


static func lumberjack_frames() -> Dictionary:
	if _cache.has("lumberjack"):
		return _cache["lumberjack"]
	var frames := {
		"idle0": make(_compose(LEGS["stand"], 0)),
		"idle1": make(_compose(LEGS["stand"], 1)),
		"run_a": make(_compose(LEGS["run_a"], 0)),
		"run_b": make(_compose(LEGS["run_b"], 1)),
		"run_c": make(_compose(LEGS["run_c"], 0)),
		"jump": make(_compose(LEGS["jump"], 0)),
		"fall": make(_compose(LEGS["fall"], 0)),
	}
	_cache["lumberjack"] = frames
	return frames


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


static func _compose(legs: Array, bob: int) -> Array:
	var rows: Array = []
	for i in 18:
		rows.append("..............")
	for i in UPPER.size():
		if i + bob < 13 + bob and i + bob < 18:
			rows[i + bob] = UPPER[i]
	for i in legs.size():
		var base: String = rows[13 + i]
		var leg: String = legs[i]
		var merged := ""
		for x in leg.length():
			merged += base[x] if leg[x] == "." else leg[x]
		rows[13 + i] = merged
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
	return DOT
