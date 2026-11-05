class_name BrittleBranch
extends StaticBody2D
## Footing that gives way. Two looks:
##   "rubble": a teetering stack of loose rubble under a cracked slab. It
##       grinds when you land and collapses about a third of a second later.
##   "log":    a snapping log, its crack showing pale inner wood. It holds
##       for 0.42 s, shakes and creaks, and snaps and falls at 0.84 s.
## Either one settles back into place 3 s after it falls.
##
## The timer starts under the first pair of boots and is not reset by anyone
## else landing: the first landing is claimed from the host, and every
## machine runs the same countdown from that moment on the shared clock.

enum State { SOLID, PRIMED, SHAKING, FALLING, GONE }

const REGROW_TIME := 3.0
## How long footing holds once boots land, against the original timings:
## 30% quicker, so a crossing has to keep moving.
const QUICK := 0.7
## look -> [quiet seconds before shaking, shaking seconds]
const TIMING := {"rubble": [0.0, 0.5 * QUICK], "log": [0.6 * QUICK, 0.6 * QUICK]}

var width: int
var seed_id: int
var look := "rubble"
var state := State.SOLID
var _tex: Texture2D
var _col: CollisionShape2D
var _t := 0.0
var _home := Vector2.ZERO
var _offset := Vector2.ZERO
var _vy := 0.0
var _round := 0


func _init(w := 36, s := 0, kind := "rubble") -> void:
	width = w
	seed_id = s
	look = kind if TIMING.has(kind) else "rubble"
	collision_layer = 1
	collision_mask = 0


func _ready() -> void:
	_home = position
	_col = Branch.make_collider(width)
	add_child(_col)
	if look == "log":
		_tex = BrittleBranch.bake_log(width, seed_id, true)
	else:
		_tex = Ledge.bake(width, int(Ledge.depth() - position.y), seed_id, true)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func is_solid() -> bool:
	return state == State.SOLID or state == State.PRIMED or state == State.SHAKING


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func on_stood(player: Node2D, _landed: bool) -> void:
	if state != State.SOLID:
		return
	_trigger()
	var level := Level.current
	if level and player is Lumberjack and (player as Lumberjack).is_local:
		level.claim(self, "t%d" % _round)


## The host's word that this round's first landing happened.
func on_granted(what: String, _peer: int) -> void:
	if what == "t%d" % _round and state == State.SOLID:
		_trigger()


func _trigger() -> void:
	var timing: Array = TIMING[look]
	_t = timing[0]
	state = State.PRIMED if _t > 0.0 else State.SHAKING
	if state == State.SHAKING:
		_t = timing[1]
		Audio.play("creak", -2.0)


func _physics_process(delta: float) -> void:
	match state:
		State.PRIMED:
			_t -= delta
			if _t <= 0.0:
				state = State.SHAKING
				_t = (TIMING[look] as Array)[1]
				Audio.play("creak", -2.0)
		State.SHAKING:
			_t -= delta
			_offset = Vector2(randi_range(-1, 1), 0)
			if _t <= 0.0:
				state = State.FALLING
				_vy = 0.0
				_t = 1.0
				_col.set_deferred("disabled", true)
				if look == "log":
					Fx.chips(get_parent(), global_position + Vector2(width / 2.0, 3), Vector2(width / 2.0, 2))
					Audio.play("snap", -2.0)
				else:
					Fx.rubble(get_parent(), global_position + Vector2(width / 2.0, 4), Vector2(width / 2.0, 2))
					Audio.play("crack", -3.0)
		State.FALLING:
			_vy += 420.0 * delta
			_offset.y += _vy * delta
			_offset.x = 0
			_t -= delta
			if _t <= 0.0:
				state = State.GONE
				_t = REGROW_TIME
		State.GONE:
			_t -= delta
			if _t <= 0.0:
				state = State.SOLID
				_round += 1
				_offset = Vector2.ZERO
				_col.set_deferred("disabled", false)
				Fx.puff(get_parent(), _home + Vector2(width / 2.0, 0), 6)
	queue_redraw()


func _draw() -> void:
	if state == State.GONE:
		return
	var alpha := 1.0 if state != State.FALLING else clampf(_t * 1.6, 0.0, 1.0)
	var at := _offset.round()
	if look == "log":
		draw_texture(_tex, Vector2(-Branch.MARGIN, -Branch.MARGIN) + at, Color(1, 1, 1, alpha))
		return
	draw_texture(_tex, Vector2(-Ledge.LIP, -Ledge.TUFT) + at, Color(1, 1, 1, alpha))
	draw_texture_rect(Ledge.depth_fade(), Rect2(Vector2(-Ledge.LIP, 0) + at, Vector2(width + Ledge.LIP * 2, Ledge.depth() - _home.y)), true, Color(1, 1, 1, alpha))


## A fallen log seen side-on: rough bark, a cut end, and (if `cracked`) a
## jagged split down the middle showing the pale wood inside. Snapping logs
## always show the crack; safe logs never do.
static func bake_log(w: int, s: int, cracked: bool) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 3313 + w
	var m := Branch.MARGIN
	var img := Image.create_empty(w + m * 2, 9 + m * 2, false, Image.FORMAT_RGBA8)
	var bark := Color("6b4a35")
	var bark_hi := Color("8f6a4c")
	var bark_dk := Color("3e2a1e")
	var inner := Color("f0d9a8")
	var inner_dk := Color("c9a46e")
	for x in w:
		img.fill_rect(Rect2i(m + x, m, 1, 8), bark)
		img.set_pixel(m + x, m, bark_hi)
		img.set_pixel(m + x, m + 7, bark_dk)
		if rng.randf() < 0.35:
			img.set_pixel(m + x, m + rng.randi_range(2, 5), bark_dk)
	# Cut ends showing growth rings.
	for end_x: int in [m, m + w - 2]:
		img.fill_rect(Rect2i(end_x, m + 1, 2, 6), Color("c9a27a"))
		img.set_pixel(end_x, m + 3, Color("8a6240"))
		img.set_pixel(end_x + 1, m + 4, Color("8a6240"))
	if cracked:
		# A jagged split through the bark, pale heartwood showing.
		var cx := w / 2 + rng.randi_range(-w / 6, w / 6)
		for y in range(0, 8):
			var jag := (1 if y % 3 == 1 else 0) - (1 if y % 3 == 2 else 0)
			img.set_pixel(m + cx + jag, m + y, bark_dk)
			img.set_pixel(m + cx + jag + 1, m + y, inner)
			img.set_pixel(m + cx + jag + 2, m + y, inner_dk if y > 4 else inner)
			img.set_pixel(m + cx + jag + 3, m + y, bark_dk)
		for k in 4:
			Branch.put(img, m + cx - 2 - k, m + 1 + k % 2, inner_dk)
			Branch.put(img, m + cx + 5 + k, m + 6 - k % 2, inner_dk)
	# A little moss and a mushroom on top.
	for i in w / 12:
		Branch.put(img, m + rng.randi_range(2, w - 3), m - 1, Color("5d7f2a"))
	return ImageTexture.create_from_image(img)
