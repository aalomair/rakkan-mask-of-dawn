class_name Rail
extends RefCounted
## The corridor rail: a Catmull-Rom spline sampled by arc-distance s (metres).
## s = 0 is the start line; s = STAGE_LENGTH is the warp gate. Forward is -Z.

const STAGE_LENGTH := 420.0
const HALF_W := 3.42          # walkable half-width on the main corridor
const GROUND_HALF := 3.9      # visual slab half-width
const SPACING := 20.0
const ACT2_START := 128.0
const ACT3_START := 284.0
const CHASE_START := 332.0
const SWITCH_S := 404.0
const PORTAL_S := 412.0
const GOLDEN_S := 288.0

# Gentle S-curves across the island; 23 control points cover 0..440 m.
const CTRL_X := [0.0, 1.4, 2.6, 2.0, 0.2, -2.2, -3.0, -2.2, 0.2, 2.4, 2.8, 1.2, -1.0, -2.6, -2.0, 0.0, 2.0, 2.8, 1.8, -0.4, -2.0, -1.2, 0.4]
const CTRL_Y := [0.0, 0.0, 0.15, 0.35, 0.25, 0.05, -0.1, 0.0, 0.1, 0.2, 0.1, 0.0, -0.05, 0.05, 0.2, 0.3, 0.2, 0.0, -0.1, 0.0, 0.1, 0.05, 0.0]


static func center_x(s: float) -> float:
	var f := clampf(s, 0.0, 440.0) / SPACING
	var i := int(floor(f))
	var t := f - float(i)
	var n := CTRL_X.size()
	var p0: float = CTRL_X[clampi(i - 1, 0, n - 1)]
	var p1: float = CTRL_X[clampi(i, 0, n - 1)]
	var p2: float = CTRL_X[clampi(i + 1, 0, n - 1)]
	var p3: float = CTRL_X[clampi(i + 2, 0, n - 1)]
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


static func center_y(s: float) -> float:
	# The rail stays flat for gameplay; decorative camera yaw only. Kept for API completeness.
	return 0.0


static func point(s: float) -> Vector3:
	return Vector3(center_x(s), 0.0, -s)


static func tangent(s: float) -> Vector3:
	var d := 0.25
	var a := Vector3(center_x(s - d), 0.0, -(s - d))
	var b := Vector3(center_x(s + d), 0.0, -(s + d))
	return (b - a).normalized()


static func right(s: float) -> Vector3:
	var t := tangent(s)
	return Vector3(-t.z, 0.0, t.x).normalized()


static func to_world(s: float, lateral: float = 0.0, y: float = 0.0) -> Vector3:
	return point(s) + right(s) * lateral + Vector3(0.0, y, 0.0)


static func basis(s: float) -> Basis:
	var t := tangent(s)
	var r := right(s)
	var up := r.cross(t).normalized() * -1.0
	# x = right, y = up, z = -tangent (so local -Z faces forward along the rail)
	return Basis(r, Vector3.UP, -t)


static func yaw(s: float) -> float:
	return basis(s).get_euler().y


static func from_world(pos: Vector3) -> Vector2:
	# s is exact because point(s).z = -s; lateral is measured against the local right vector.
	var s := -pos.z
	return Vector2(s, (pos - point(s)).dot(right(s)))


static func style_at(s: float) -> String:
	return "beach" if s < ACT2_START else "ruins"
