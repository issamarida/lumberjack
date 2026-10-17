class_name Footbridge
extends Node2D
## The footbridge over the brook, washed out in the night: two stone
## abutments, a few splintered stubs and a dangling rope. Every raft plank
## the crew finds down the riverbank adds a span (as soon as it is found),
## so the bridge grows while they are away; with all three you walk across
## instead of splashing through. Origin is the deck's left end.

const SEGMENTS := 3
const STONE := [Color("a39a8c"), Color("8a8174"), Color("b8ae9e")]

var width := 64
var tasks: VillageTasks
var _cols: Array[CollisionShape2D] = []
var _shown := 0
var _plank: Texture2D


func _init(w := 64, village: VillageTasks = null) -> void:
	width = w
	tasks = village
	z_index = 1


func _ready() -> void:
	_plank = VillageArt.tex("plank")
	var span := _span()
	for i in SEGMENTS:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var col := Branch.make_collider(int(span))
		col.disabled = true
		body.add_child(col)
		body.position = Vector2(4 + i * span, 0)
		add_child(body)
		_cols.append(col)
	if tasks:
		tasks.counted.connect(func(t: int, _n: int, _j: int) -> void:
			if t == VillageTasks.BRIDGE:
				_refresh(true))
		_refresh(false)


func _span() -> float:
	return (width - 8) / float(SEGMENTS)


func _refresh(with_fx: bool) -> void:
	var n := clampi(tasks.count[VillageTasks.BRIDGE], 0, SEGMENTS)
	for i in SEGMENTS:
		_cols[i].set_deferred("disabled", i >= n)
	if with_fx and n > _shown:
		var at := global_position + Vector2(4 + (n - 0.5) * _span(), 2)
		Fx.puff(get_parent(), at, 6)
		Fx.chips(get_parent(), at, Vector2(6, 1))
	_shown = n
	queue_redraw()


func is_solid() -> bool:
	return _shown >= SEGMENTS


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func _draw() -> void:
	# Abutments: squat stone piers either side.
	for x: int in [-2, width - 6]:
		for y in range(0, 14, 3):
			draw_rect(Rect2(x, y, 8, 3), STONE[(y / 3 + x) % 3])
			draw_rect(Rect2(x, y + 2, 8, 1), Color("6a6258"))
	var span := _span()
	for i in SEGMENTS:
		var x := 4.0 + i * span
		if i < _shown:
			# A raft plank laid across, rope lashing at each end.
			draw_texture_rect(_plank, Rect2(x - 1, -1, span + 2, 5), false)
			draw_rect(Rect2(x, 4, 1, 4), Color("5e3a22"))
		elif i == 0:
			draw_rect(Rect2(x, 0, 4, 3), Color("8a6a4e"))
			draw_rect(Rect2(x + 4, 1, 2, 2), Color("8a6a4e"))
		elif i == SEGMENTS - 1:
			draw_rect(Rect2(x + span - 5, 0, 5, 3), Color("8a6a4e"))
	# The rail: rope strung post to post, sagging where there is no deck.
	draw_rect(Rect2(0, -12, 2, 12), Color("6b4a35"))
	draw_rect(Rect2(width - 2, -12, 2, 12), Color("6b4a35"))
	for x in range(2, width - 2):
		var u := (x - width / 2.0) / (width / 2.0)
		var sag := 3.0 if _shown >= SEGMENTS else 14.0
		draw_rect(Rect2(x, -11 + roundf((1.0 - u * u) * sag), 1, 1), Color("c9a27a"))
