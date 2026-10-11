class_name Level
extends Node2D
## The ridge path, west to east: earth-and-stone pillars rising out of a
## flooded jungle chasm. Built from the LAYOUT table below so the whole
## route can be read (and tuned) at a glance.
##
## Jump physics for reference: a full jump rises ~44px and carries ~68px on
## flat ground. Gaps here stay at or under ~38px; climbs at or under ~26px.

signal checkpoint_reached(pos: Vector2)
signal mango_collected
signal home_reached(door_x: float)

const WIDTH := 3440
const DEATH_Y := 250.0
const START := Vector2(40, 132)

const LAYOUT := [
	# Background trunks: [x, width]
	["trunk", -30, 40], ["trunk", 318, 30], ["trunk", 606, 34], ["trunk", 884, 36],
	["trunk", 1262, 32], ["trunk", 1528, 30], ["trunk", 1958, 34], ["trunk", 2326, 36],
	["trunk", 2656, 30], ["trunk", 2972, 34], ["trunk", 3150, 40],

	# 1. Morning: a gentle start.
	["ledge", 0, 132, 200],
	["lantern", 28, 132, true],
	["sign", 92, 132, "W JUMP"],
	["mango", 170, 112],
	["ledge", 232, 116, 92],
	["mango", 278, 96],
	["ledge", 352, 128, 84],
	["butterfly", 160, 100],

	# 2. First palm. Watch the shadow.
	["ledge", 466, 108, 130],
	["sign", 488, 108, "SPACE CHOP"],
	["palm", 548, 10],
	["mango", 590, 72],

	# 3. The giant leaf.
	["spring", 622, 152, 30],
	["ledge", 676, 66, 110],
	["mango", 730, 30],
	["butterfly", 720, 44],
	["ledge", 816, 92, 72],

	# 4. Lantern, palm, and a swinging log.
	["ledge", 918, 102, 140],
	["lantern", 936, 102, false],
	["palm", 1010, 4],
	["mover", 1090, 100, 44, 120, 0, 4.0],
	["mango", 1170, 76],
	["ledge", 1290, 108, 100],
	["butterfly", 1320, 80],

	# 5. Dry wood: keep moving.
	["brittle", 1418, 96, 36],
	["brittle", 1484, 84, 36],
	["mango", 1470, 52],
	["ledge", 1550, 80, 110],
	["lantern", 1566, 80, false],

	# 6. Coconut grove.
	["ledge", 1690, 118, 270],
	["palm", 1740, 18],
	["palm", 1830, 20],
	["palm", 1920, 16],
	["mango", 1790, 98],
	["mango", 1880, 98],

	# 7. Up the ladder of branches.
	["ledge", 1990, 98, 44],
	["ledge", 2056, 74, 44],
	["ledge", 2122, 50, 44],
	["ledge", 2188, 30, 130],
	["lantern", 2206, 30, false],
	["mango", 2290, 6],
	["butterfly", 2250, 10],

	# 8. Down the lift, past the grove's last palm.
	["mover", 2350, 30, 44, 0, 100, 5.0],
	["ledge", 2430, 136, 90],
	["palm", 2480, 34],
	["brittle", 2552, 124, 36],
	["brittle", 2618, 112, 36],
	["ledge", 2684, 100, 90],
	["mango", 2730, 80],
	["mover", 2808, 100, 44, 110, 0, 4.0],
	["butterfly", 2720, 70],

	# 9. Almost home.
	["ledge", 3000, 96, 80],
	["lantern", 3016, 96, false],
	["palm", 3060, -2],
	["spring", 3108, 150, 30],
	["mango", 3132, 104],
	["ledge", 3156, 74, 280],
	["sign", 3168, 74, "HOME"],
	["homestead", 3158, 74],
	["cabin", 3330, 74],
	["butterfly", 3260, 40],
]

var mango_total := 0
var cabin: Cabin
var _platforms: Array[Node2D] = []


func _ready() -> void:
	var decor := Decor.new()
	add_child(decor)
	var n := 0
	for e: Array in LAYOUT:
		n += 1
		var at := Vector2(e[1], e[2]) if e.size() > 2 else Vector2.ZERO
		match e[0]:
			"trunk":
				decor.add_trunk(e[1], e[2], n)
			"ledge":
				_platform(Ledge.new(e[3], n), at)
			"brittle":
				_platform(BrittleBranch.new(e[3], n), at)
			"spring":
				_platform(SpringLeaf.new(e[3]), at)
			"mover":
				_platform(MovingBranch.new(e[3], Vector2(e[4], e[5]), e[6], n), at)
			"palm":
				var palm := Palm.new(n)
				palm.level = self
				_place(palm, at)
			"lantern":
				var lantern := Lantern.new(e[3])
				lantern.lit.connect(func(l: Lantern) -> void: checkpoint_reached.emit(l.position))
				_place(lantern, at)
			"mango":
				var mango := Mango.new()
				mango.collected.connect(func() -> void: mango_collected.emit())
				mango_total += 1
				_place(mango, at)
			"sign":
				_place(Signpost.new(e[3]), at)
			"butterfly":
				_place(Butterfly.new(n), at)
			"homestead":
				_place(Homestead.new(), at)
			"cabin":
				cabin = Cabin.new()
				cabin.entered.connect(func(x: float) -> void: home_reached.emit(x))
				_place(cabin, at)
	decor.add_forest(WIDTH, 11)
	decor.add_vines(WIDTH, 7)
	_wall(-4.0)
	_wall(WIDTH + 4.0)


## Highest walkable surface crossed while moving from y_from down to y_to at x.
func surface_at(x: float, y_from: float, y_to: float) -> float:
	var best := INF
	for p in _platforms:
		if not p.call("is_solid"):
			continue
		var r: Rect2 = p.call("surface")
		if x >= r.position.x and x <= r.end.x and y_from <= r.position.y + 1.0 and y_to >= r.position.y:
			best = minf(best, r.position.y)
	return best


## First walkable surface at or below y at x (for coconut shadows).
func surface_below(x: float, y: float) -> float:
	var best := INF
	for p in _platforms:
		if not p.call("is_solid"):
			continue
		var r: Rect2 = p.call("surface")
		if x >= r.position.x and x <= r.end.x and r.position.y >= y:
			best = minf(best, r.position.y)
	return best


func _platform(node: Node2D, at: Vector2) -> void:
	_platforms.append(node)
	_place(node, at)


func _place(node: Node2D, at: Vector2) -> void:
	node.position = at
	add_child(node)


func _wall(x: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := RectangleShape2D.new()
	shape.size = Vector2(8, 600)
	var col := CollisionShape2D.new()
	col.shape = shape
	body.add_child(col)
	body.position = Vector2(x, 0)
	add_child(body)
