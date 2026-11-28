extends Node2D
class_name AwakenedCharacter

## "Inkling" - The hand-drawn MS Paint character who awakens mid-painting.
## Features expressive eye tracking, blinking, squash-and-stretch, flowing
## multi-segment crimson scarf, and full theatrical pose library.

var mood: String = "idle" # idle, curious, startled, running, pushing, kicking, riding, conducting, bowing
var facing: float = 1.0
var look_target: Vector2 = Vector2.ZERO
var has_look_target: bool = false
var is_glowing: bool = false
var holding_brush: bool = false
var brush_color: Color = Color("#00ffff")

var _time: float = 0.0
var _blink_timer: float = 1.8
var _is_blinking: bool = false
var _scarf_pts: Array[Vector2] = []
var _prev_pos: Vector2 = Vector2.ZERO
var _vel: Vector2 = Vector2.ZERO
var _squash := Vector2.ONE

func _ready() -> void:
	visible = false
	for i in range(6):
		_scarf_pts.append(Vector2(-float(i) * 6.0, 0.0))

func spawn_at(world_pos: Vector2) -> void:
	position = world_pos
	_prev_pos = world_pos
	visible = true
	mood = "idle"
	is_glowing = false
	holding_brush = false
	_scarf_pts.clear()
	for i in range(6):
		_scarf_pts.append(world_pos + Vector2(-float(i) * 6.0, -4.0))
	queue_redraw()

func trigger_blink() -> void:
	_is_blinking = true
	_blink_timer = 0.14

func pop_squash(sx: float, sy: float) -> void:
	_squash = Vector2(sx, sy)

func _process(delta: float) -> void:
	if not visible:
		return

	_time += delta
	_vel = (position - _prev_pos) / maxf(delta, 0.001)
	_prev_pos = position

	if _vel.x > 18.0:
		facing = 1.0
	elif _vel.x < -18.0:
		facing = -1.0

	# Spring squash back to (1, 1)
	_squash = _squash.lerp(Vector2.ONE, minf(delta * 10.0, 1.0))

	# Natural blinking
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_is_blinking = not _is_blinking
		_blink_timer = 0.13 if _is_blinking else randf_range(1.6, 3.4)

	# Simulate flowing scarf tail in world space
	var anchor := position + Vector2(0.0, -14.0)
	_scarf_pts[0] = anchor
	var wind := Vector2(-facing * 35.0, sin(_time * 7.0) * 14.0)
	if mood == "riding" or mood == "running":
		wind = -_vel * 0.15 + Vector2(-facing * 50.0, sin(_time * 14.0) * 18.0)

	for i in range(1, _scarf_pts.size()):
		var prev_p: Vector2 = _scarf_pts[i - 1]
		var target_p: Vector2 = _scarf_pts[i] + wind * delta
		var diff: Vector2 = target_p - prev_p
		var seg_len: float = 6.5
		if diff.length() > 0.001:
			_scarf_pts[i] = prev_p + diff.normalized() * seg_len

	queue_redraw()

func _draw() -> void:
	if not visible:
		return

	# Subtle golden/cyan aura during Act IV & V cosmic performance
	if is_glowing:
		var pulse: float = 0.5 + 0.5 * sin(_time * 5.0)
		draw_circle(Vector2(0, -24), 34.0 + pulse * 6.0, Color(0.25, 0.85, 1.0, 0.14))
		draw_circle(Vector2(0, -24), 24.0 + pulse * 4.0, Color(1.0, 0.85, 0.35, 0.16))

	# Flowing crimson scarf (drawn in local space from world points)
	var scarf_local := PackedVector2Array()
	for wp in _scarf_pts:
		scarf_local.append(wp - position)
	if scarf_local.size() >= 2:
		draw_polyline(scarf_local, Color("#cc0000"), 6.5, true)
		draw_polyline(scarf_local, Color("#ff2222"), 3.5, true)

	# Apply squash & stretch + subtle pose tilt
	var body_tilt: float = 0.0
	var bob_y: float = 0.0
	match mood:
		"idle":
			bob_y = sin(_time * 4.0) * 1.5
		"curious":
			body_tilt = 0.16 * facing
		"startled":
			bob_y = -4.0 + sin(_time * 24.0) * 2.0
		"running":
			body_tilt = 0.18 * facing
			bob_y = -absf(sin(_time * 16.0)) * 6.0
		"pushing":
			body_tilt = 0.28 * facing
		"kicking":
			body_tilt = -0.25 * facing
		"riding":
			body_tilt = clampf(_vel.x * 0.0008, -0.35, 0.35)
			bob_y = sin(_time * 10.0) * 2.5
		"conducting":
			bob_y = sin(_time * 6.5) * 3.0
		"bowing":
			body_tilt = 0.38 * facing
			bob_y = 4.0

	draw_set_transform(Vector2(0.0, bob_y), body_tilt, _squash)

	var ink := Color("#111111")
	if is_glowing:
		ink = Color("#f4f8ff")

	# Legs
	var stride: float = sin(_time * 16.0) * 10.0 if mood == "running" else 0.0
	var hip := Vector2(0.0, -6.0)
	if mood == "kicking":
		draw_line(hip, Vector2(-6.0 * facing, 8.0), ink, 4.0)
		draw_line(hip, Vector2(18.0 * facing, -10.0), ink, 4.2)
	elif mood == "riding":
		draw_line(hip, Vector2(-7.0 * facing, 6.0), ink, 4.0)
		draw_line(hip, Vector2(8.0 * facing, 4.0), ink, 4.0)
	else:
		draw_line(hip, Vector2(-6.0 + stride, 10.0), ink, 4.0)
		draw_line(hip, Vector2(6.0 - stride, 10.0), ink, 4.0)

	# Torso (charming slightly tapered ink cloak/body)
	var neck := Vector2(0.0, -22.0)
	draw_line(neck, hip, ink, 5.5)

	# Scarf collar around neck
	draw_line(Vector2(-7.0, -16.0), Vector2(7.0, -16.0), Color("#ff1a1a"), 6.0)

	# Arms
	var shoulder := Vector2(0.0, -16.0)
	var l_hand := Vector2(-12.0, -6.0)
	var r_hand := Vector2(12.0, -6.0)
	match mood:
		"startled":
			l_hand = Vector2(-16.0, -28.0 + sin(_time * 26.0) * 3.0)
			r_hand = Vector2(16.0, -28.0 - sin(_time * 26.0) * 3.0)
		"pushing":
			l_hand = Vector2(16.0 * facing, -18.0)
			r_hand = Vector2(15.0 * facing, -10.0)
		"running":
			l_hand = Vector2(-12.0 - stride * 0.8, -8.0)
			r_hand = Vector2(12.0 + stride * 0.8, -8.0)
		"conducting":
			l_hand = Vector2(-16.0, -22.0 + sin(_time * 7.0) * 8.0)
			r_hand = Vector2(18.0, -26.0 + cos(_time * 7.0) * 9.0)
		"bowing":
			l_hand = Vector2(-14.0, -8.0)
			r_hand = Vector2(10.0 * facing, -2.0)
		"riding":
			l_hand = Vector2(-12.0 * facing, -20.0)
			r_hand = Vector2(15.0 * facing, -18.0)
		_:
			l_hand = Vector2(-11.0, -5.0 + sin(_time * 3.5) * 1.5)
			r_hand = Vector2(11.0, -5.0 - sin(_time * 3.5) * 1.5)

	draw_line(shoulder, l_hand, ink, 3.8)
	draw_line(shoulder, r_hand, ink, 3.8)

	# Magic paintbrush in right hand when stolen!
	if holding_brush:
		var tip := r_hand + Vector2(14.0 * facing, -14.0)
		draw_line(r_hand, tip, Color("#c87832"), 3.2)
		draw_circle(tip, 4.5, brush_color)

	# Expressive round ink head
	var head_c := Vector2(0.0, -34.0)
	draw_circle(head_c, 13.5, ink)
	if is_glowing:
		draw_arc(head_c, 13.5, 0.0, TAU, 24, Color("#111111"), 1.6)

	# Eye gaze offset
	var gaze := Vector2(facing * 2.5, 0.0)
	if has_look_target:
		var dir := (look_target - (position + head_c))
		if dir.length() > 1.0:
			gaze = dir.normalized() * 3.2

	var eye_col := Color("#111111") if is_glowing else Color.WHITE
	var l_eye := head_c + Vector2(-4.2, -1.0) + gaze
	var r_eye := head_c + Vector2(4.2, -1.0) + gaze

	if _is_blinking:
		draw_line(l_eye + Vector2(-2.5, 0), l_eye + Vector2(2.5, 0), eye_col, 1.8)
		draw_line(r_eye + Vector2(-2.5, 0), r_eye + Vector2(2.5, 0), eye_col, 1.8)
	elif mood == "startled":
		draw_circle(l_eye, 3.6, eye_col)
		draw_circle(r_eye, 3.6, eye_col)
	elif mood == "bowing":
		# Happy curved eyes ^_^
		draw_arc(l_eye + Vector2(0, 1.5), 2.8, PI, TAU, 8, eye_col, 1.8)
		draw_arc(r_eye + Vector2(0, 1.5), 2.8, PI, TAU, 8, eye_col, 1.8)
	else:
		draw_circle(l_eye, 2.7, eye_col)
		draw_circle(r_eye, 2.7, eye_col)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
