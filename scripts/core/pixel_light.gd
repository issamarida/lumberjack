class_name PixelLight
## Light kept chunky and 8-bit: a PointLight2D with a hard-stepped texture
## (flat bands, bright to dim, with a thin ordered-dither seam between them,
## no smooth falloff). Textures are baked at 1:1, so a light standing on a
## whole pixel lands its bands exactly on the grid.
##
## Under a level's darkening tint (its CanvasModulate), lights warm or cool
## what stands near them; things that shine by themselves (a fire's flames,
## sparks) use unshaded() so the tint never touches them.

static var _tex := {}
static var _unshaded: CanvasItemMaterial
static var _glow: CanvasItemMaterial


## A banded light texture: `bands` are [outer edge (0..1 of radius), level].
static func texture(radius: int, bands: Array) -> Texture2D:
	var key := "%d:%s" % [radius, str(bands)]
	if _tex.has(key):
		return _tex[key]
	var size := radius * 2
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var seam := maxf(1.0, radius / 14.0)
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5 - radius, y + 0.5 - radius).length()
			var v := 0.0
			for i in bands.size():
				var edge: float = bands[i][0] * radius
				if d < edge:
					v = bands[i][1]
					# Inside the seam, some pixels already take the next band.
					var into := (edge - d) / seam
					if into < 1.0 and Sprites.bayer(x, y) > into:
						v = bands[i + 1][1] if i + 1 < bands.size() else 0.0
					break
			if v > 0.0:
				img.set_pixel(x, y, Color(v, v, v, 1.0))
	var t := ImageTexture.create_from_image(img)
	_tex[key] = t
	return t


static func make(radius: int, bands: Array, color: Color, energy := 1.0) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = texture(radius, bands)
	light.color = color
	light.energy = energy
	return light


## For things that shine by themselves: the darkening tint does not touch them.
static func unshaded() -> CanvasItemMaterial:
	if _unshaded == null:
		_unshaded = CanvasItemMaterial.new()
		_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _unshaded


## Additive and self-lit: halos and glints.
static func glow() -> CanvasItemMaterial:
	if _glow == null:
		_glow = CanvasItemMaterial.new()
		_glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _glow
