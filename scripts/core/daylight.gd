class_name Daylight
## The day passes as the lumberjack travels: golden afternoon at the start,
## a blazing sunset over the coconut grove, violet dusk with stars and
## fireflies by the time he reaches the lake and his cabin.
##
## `journey` is 0 at the first branch and 1 at the cabin door. Everything that
## depends on the hour (sky, sun, rays, world tint, fireflies) reads from here.

const TINT_DAY := Color(1.0, 1.0, 1.0)
const TINT_SUNSET := Color(1.0, 0.86, 0.78)
const TINT_DUSK := Color(0.66, 0.62, 0.84)
const RAY_DAY := Color(1.0, 0.82, 0.48)
const RAY_SUNSET := Color(1.0, 0.6, 0.3)
const RAY_DUSK := Color(0.85, 0.45, 0.45)


static func sun_at(tod: float) -> Vector2:
	return Vector2(70.0 + 190.0 * tod, 26.0 + 104.0 * pow(tod, 1.5)).round()


static func tint_at(tod: float) -> Color:
	return _k3(TINT_DAY, TINT_SUNSET, TINT_DUSK, tod)


## Pushes one moment of the day into the backdrop and ray shaders.
static func apply(backdrop: ShaderMaterial, rays: ShaderMaterial, tod: float, canopy: float, lake: float) -> void:
	var sun := sun_at(tod)
	backdrop.set_shader_parameter("tod", tod)
	backdrop.set_shader_parameter("sun", sun)
	backdrop.set_shader_parameter("canopy", canopy)
	backdrop.set_shader_parameter("lake", lake)
	if rays:
		var ray := _k3(RAY_DAY, RAY_SUNSET, RAY_DUSK, tod)
		rays.set_shader_parameter("sun", sun)
		rays.set_shader_parameter("ray_color", Vector3(ray.r, ray.g, ray.b))
		rays.set_shader_parameter("strength", lerpf(0.42, 0.26, smoothstep(0.6, 1.0, tod)))


## The journey -> (tod, canopy, lake). The jungle thins and the lake opens up
## for the last stretch home.
static func journey(p: float) -> Vector3:
	p = clampf(p, 0.0, 1.0)
	return Vector3(p, 1.0 - 0.85 * smoothstep(0.84, 0.97, p), smoothstep(0.86, 0.98, p))


static func _k3(a: Color, s: Color, d: Color, t: float) -> Color:
	return a.lerp(s, t * 2.0) if t < 0.5 else s.lerp(d, t * 2.0 - 1.0)
