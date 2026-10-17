class_name DreamTrail
extends CPUParticles2D
## A lumberjack's own trail of sparkles through the dream, in the colour of
## their flannel, so the crew can find each other in the busy light. The
## level makes one for every lumberjack on every machine (puppets too) and
## owns it: it follows its lumberjack and goes when they do.

var who: Lumberjack


func _init(target: Lumberjack) -> void:
	who = target
	var c := Crew.color_of(target.jack)
	texture = Sprites.tex("dot")
	amount = 16
	lifetime = 0.9
	local_coords = false
	emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emission_rect_extents = Vector2(3, 5)
	direction = Vector2.UP
	spread = 180.0
	initial_velocity_min = 2.0
	initial_velocity_max = 9.0
	gravity = Vector2(0, 14)
	damping_min = 4.0
	damping_max = 10.0
	scale_amount_min = 1.0
	scale_amount_max = 2.0
	color_initial_ramp = Fx.palette_ramp([c.lightened(0.55).to_html(false), c.to_html(false), c.lightened(0.25).to_html(false), "ffffff"])
	var twinkle := Gradient.new()
	twinkle.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	twinkle.offsets = PackedFloat32Array([0.0, 0.25, 0.4, 0.6, 0.8])
	twinkle.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color.WHITE, Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.2)])
	color_ramp = twinkle
	z_index = 1
	name = "Trail%d" % target.jack


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(who) or not who.is_inside_tree():
		queue_free()
		return
	global_position = (who.global_position + Vector2(0, -7)).round()
	var moving := who.velocity.length() > 12.0 or who.bubbled
	emitting = Settings.leaves and who.is_visible_in_tree() and (moving or Engine.get_physics_frames() % 40 < 6)
