class_name GiantsAir
extends Node2D
## Rides along with the camera through the giants' wood: motes of pollen
## turning in the shafts of morning light, and now and then a leaf as big as
## your hand coming down from a canopy you cannot see.

func _ready() -> void:
	var motes := CPUParticles2D.new()
	motes.texture = Sprites.tex("dot")
	motes.amount = 30
	motes.lifetime = 9.0
	motes.preprocess = 9.0
	motes.local_coords = false
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(200, 100)
	motes.direction = Vector2(1, -0.2)
	motes.spread = 40.0
	motes.initial_velocity_min = 3.0
	motes.initial_velocity_max = 8.0
	motes.gravity = Vector2(1, 0.5)
	motes.tangential_accel_min = -3.0
	motes.tangential_accel_max = 3.0
	motes.color_initial_ramp = Fx.palette_ramp(["fff8ea", "fff2b0", "f2e6cc"])
	var twinkle := Gradient.new()
	twinkle.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	twinkle.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	motes.color_ramp = twinkle
	motes.z_index = 9
	add_child(motes)

	var leaves := CPUParticles2D.new()
	leaves.texture = Sprites.tex("leaf")
	leaves.amount = 8
	leaves.lifetime = 12.0
	leaves.preprocess = 12.0
	leaves.local_coords = false
	leaves.position = Vector2(0, -120)
	leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	leaves.emission_rect_extents = Vector2(230, 4)
	leaves.direction = Vector2(0.3, 1)
	leaves.spread = 25.0
	leaves.initial_velocity_min = 5.0
	leaves.initial_velocity_max = 11.0
	leaves.gravity = Vector2(2, 8)
	leaves.damping_min = 1.0
	leaves.damping_max = 2.0
	leaves.angle_max = 360.0
	leaves.angular_velocity_min = -80.0
	leaves.angular_velocity_max = 80.0
	leaves.color_initial_ramp = Fx.palette_ramp(Fx.LEAVES)
	leaves.z_index = 9
	add_child(leaves)
