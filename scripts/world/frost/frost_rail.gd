class_name FrostRail
extends RefCounted
## The line the split log takes down the mountain: a polyline sampled a
## pixel at a time along its length, from the brink of the summit to the
## snowbank at the foot. Built from a few plain segments:
##
##   ["slope", dx, dy]           a straight run downhill
##   ["jump", dx, dy, height]    off a lip and through the air: a parabola
##                               `height` px above the line from its start to
##                               its end (the ground falls away under it into
##                               a gully, see ground_at)
##
## Where the sled is at any moment is a pure function of the time since it
## set off (point_at(distance_at(t))), so it is in the same place on every
## screen in a room.

## Speed along the rail (px/s): it sets off slowly and gathers pace.
const V0 := 50.0
const ACCEL := 110.0
const VMAX := 215.0

var points := PackedVector2Array()
## Per sample: true while the sled is in the air.
var airborne := PackedByteArray()
## [x0, x1, depth, y0, y1] under each jump: from its lip to where it lands,
## and how deep the gully between them is.
var gullies: Array = []
var length := 0.0


func _init(start: Vector2, segments: Array) -> void:
	var at := start
	points.append(at)
	airborne.append(0)
	for seg: Array in segments:
		var dx: float = seg[1]
		var dy: float = seg[2]
		var steps := maxi(2, int(Vector2(dx, dy).length()))
		var jump: bool = seg[0] == "jump"
		var lift: float = seg[3] if jump else 0.0
		for i in range(1, steps + 1):
			var u := float(i) / steps
			var p := at + Vector2(dx, dy) * u
			if jump:
				p.y -= 4.0 * lift * u * (1.0 - u)
			points.append(p)
			airborne.append(1 if jump and i < steps else 0)
		if jump:
			gullies.append([at.x, at.x + dx, 60.0 + lift, at.y, at.y + dy])
		at += Vector2(dx, dy)
	_resample()


## Even spacing: one sample per pixel of length.
func _resample() -> void:
	var out := PackedVector2Array([points[0]])
	var air := PackedByteArray([airborne[0]])
	var carry := 0.0
	for i in range(1, points.size()):
		var a := points[i - 1]
		var b := points[i]
		var seg := a.distance_to(b)
		var d := 1.0 - carry
		while d <= seg:
			out.append(a.lerp(b, d / seg))
			air.append(airborne[i])
			d += 1.0
		carry = seg - (d - 1.0)
	points = out
	airborne = air
	length = float(points.size() - 1)


func start() -> Vector2:
	return points[0]


func end() -> Vector2:
	return points[points.size() - 1]


## How far along the rail the sled is `t` seconds after setting off.
static func distance_at(t: float) -> float:
	if t <= 0.0:
		return 0.0
	var t1 := (VMAX - V0) / ACCEL
	if t < t1:
		return V0 * t + 0.5 * ACCEL * t * t
	return V0 * t1 + 0.5 * ACCEL * t1 * t1 + VMAX * (t - t1)


## Seconds for the whole run.
func duration() -> float:
	var t1 := (VMAX - V0) / ACCEL
	var d1 := V0 * t1 + 0.5 * ACCEL * t1 * t1
	if length <= d1:
		return (-V0 + sqrt(V0 * V0 + 2.0 * ACCEL * length)) / ACCEL
	return t1 + (length - d1) / VMAX


func point_at(d: float) -> Vector2:
	var f := clampf(d, 0.0, length)
	var i := mini(int(f), points.size() - 2)
	return points[i].lerp(points[i + 1], f - i)


func in_air(d: float) -> bool:
	var i := clampi(int(d), 0, airborne.size() - 1)
	return airborne[i] == 1


## The snow under the rail at world x: the rail itself, except where the
## ground falls away into a gully under a jump.
func ground_at(x: float) -> float:
	if x <= points[0].x:
		return points[0].y
	if x >= end().x:
		return end().y
	# Samples are a pixel apart along the rail, so x is close to monotonic.
	var lo := 0
	var hi := points.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if points[mid].x < x:
			lo = mid
		else:
			hi = mid
	var a := points[lo]
	var b := points[hi]
	var y := a.y if b.x == a.x else lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
	for g: Array in gullies:
		if x > g[0] and x < g[1]:
			var u := (x - float(g[0])) / (float(g[1]) - float(g[0]))
			# The line from the lip to the landing, and a gully below it.
			var base := lerpf(float(g[3]), float(g[4]), u)
			y = base + float(g[2]) * pow(sin(PI * u), 0.6)
	return y
