class_name TaskPickup
extends Area2D
## Something the village needs, lying where the storm left it: a willow log,
## one of the crew's own raft planks, a lot of the scattered winter stores,
## or Smudge the cat (who looks just like Moss).
##
## Like a mango, the first lumberjack to touch it takes it at once and asks
## the host for it; every machine then counts the grant (VillageTasks.add).
## Origin is on the ground under it.

var task := 0
var look := "log"
var tasks: VillageTasks
var _taken := false
var _counted := false
var _t := 0.0
var _sprite: Sprite2D
var _meow := 2.0


func _init(task_index := 0, item := "log", village: VillageTasks = null) -> void:
	task = task_index
	look = item
	tasks = village
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	z_index = 1


func _ready() -> void:
	var shape := CircleShape2D.new()
	shape.radius = 8.0
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -6)
	add_child(col)
	_sprite = Sprite2D.new()
	_sprite.texture = _texture(0.0)
	_sprite.centered = false
	add_child(_sprite)
	_place()
	if look != "cat":
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		var glow := Sprite2D.new()
		glow.texture = Sprites.glow(9, Color("ffe2a8"))
		glow.material = mat
		glow.position = Vector2(0, -5)
		glow.show_behind_parent = true
		add_child(glow)
	body_entered.connect(_on_body_entered)
	_t = position.x * 0.05


func _texture(t: float) -> Texture2D:
	if look == "cat":
		if fmod(t, 3.7) > 3.55:
			return Sprites.tex("cat_blink")
		return Sprites.tex("cat_b" if fmod(t, 1.6) > 0.8 else "cat_a")
	return VillageArt.tex(look)


func _place() -> void:
	var size := _sprite.texture.get_size()
	_sprite.position = Vector2(-floorf(size.x / 2.0), -size.y)
	if look == "cat":
		_sprite.position.x -= 2


func _process(delta: float) -> void:
	if _taken:
		return
	_t += delta
	if look == "cat":
		_sprite.texture = _texture(_t)
		# The odd plaintive meow, only if somebody is close enough to hear.
		_meow -= delta
		var me := Lumberjack.local_player
		if _meow <= 0.0:
			_meow = randf_range(2.5, 4.5)
			if me and me.global_position.distance_to(global_position) < 200.0:
				Audio.play("meow", -8.0, 0.1)
	else:
		# Food and wood bob gently so they read as things to grab.
		_sprite.position.y = -_sprite.texture.get_size().y - 1.0 + roundf(sin(_t * 2.2) * 1.0)


func _on_body_entered(body: Node2D) -> void:
	var p := body as Lumberjack
	if _taken or p == null or not p.is_local or p.bubbled:
		return
	if tasks and tasks.state[task] != VillageTasks.AWAY:
		return
	_take()
	if Level.current:
		Level.current.claim(self, "take")


func on_granted(what: String, peer: int) -> void:
	if what != "take" or _counted:
		return
	_counted = true
	_take()
	if tasks:
		tasks.add(task, peer)


func _take() -> void:
	if _taken:
		return
	_taken = true
	var at := global_position + Vector2(0, -6)
	match look:
		"cat":
			Audio.play("meow", -2.0)
			Fx.burst(get_parent(), at, "heart_small", 4, 0.9, ["e8534a", "ff8a80"], {"spread": 60.0, "speed": Vector2(14, 30), "gravity": Vector2(0, -10)})
		"log", "plank":
			Audio.play("tok", -2.0)
			Fx.chips(get_parent(), at, Vector2(4, 2))
		_:
			Audio.play("mango", -2.0)
			Fx.sparkle(get_parent(), at)
	visible = false
	set_deferred("monitoring", false)
