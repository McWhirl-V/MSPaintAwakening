extends Node2D
class_name GhostCursor

## Simulated human-like Windows 98 cursor with Bezier curves, subtle tremor,
## dynamic tool icons (arrow, pencil, fill bucket, eraser, crosshair, spray),
## and a "hijacked" state when Inkling rides it across the screen.

var cursor_style: String = "arrow" # arrow, pencil, fill, eraser, crosshair, airbrush, text
var is_pressed: bool = false
var hijacked: bool = false
var click_ripple_t: float = 0.0
var _tremor_t: float = 0.0

func _process(delta: float) -> void:
	_tremor_t += delta
	if click_ripple_t > 0.0:
		click_ripple_t = maxf(click_ripple_t - delta * 4.5, 0.0)
	queue_redraw()

func trigger_click_visual() -> void:
	click_ripple_t = 1.0
	queue_redraw()

func _draw() -> void:
	# Subtle click ring feedback
	if click_ripple_t > 0.0:
		var r: float = lerpf(18.0, 4.0, click_ripple_t)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 20, Color(1.0, 0.9, 0.2, click_ripple_t * 0.7), 1.5)

	var scale_f: float = 0.92 if is_pressed else 1.0
	var tilt: float = sin(_tremor_t * 14.0) * 0.14 if hijacked else 0.0
	draw_set_transform(Vector2.ZERO, tilt, Vector2(scale_f, scale_f))

	match cursor_style:
		"arrow":
			_draw_win98_arrow()
		"pencil":
			_draw_pencil_cursor()
		"fill":
			_draw_fill_cursor()
		"eraser":
			_draw_eraser_cursor()
		"airbrush":
			_draw_airbrush_cursor()
		"crosshair":
			_draw_crosshair_cursor()
		"text":
			_draw_text_cursor()
		_:
			_draw_win98_arrow()

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_win98_arrow() -> void:
	var pts := PackedVector2Array([
		Vector2(0, 0), Vector2(0, 18), Vector2(4.5, 14),
		Vector2(8, 21), Vector2(10.5, 19.5), Vector2(7, 13),
		Vector2(13, 13), Vector2(0, 0)
	])
	draw_colored_polygon(pts, Color.WHITE)
	draw_polyline(pts, Color.BLACK, 1.5)

func _draw_pencil_cursor() -> void:
	# Tip at (0, 0)
	draw_line(Vector2(2, -2), Vector2(16, -16), Color("#ffcc00"), 4.5)
	draw_line(Vector2(2, -2), Vector2(16, -16), Color.BLACK, 1.2)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1, -5), Vector2(5, -1)]), Color("#222222"))
	draw_colored_polygon(PackedVector2Array([Vector2(14, -14), Vector2(18, -18), Vector2(21, -15), Vector2(17, -11)]), Color("#ff8899"))

func _draw_fill_cursor() -> void:
	# Spout at (0, 0)
	draw_colored_polygon(PackedVector2Array([Vector2(4, -6), Vector2(13, -15), Vector2(21, -7), Vector2(12, 2)]), Color("#e8e8e8"))
	draw_polyline(PackedVector2Array([Vector2(4, -6), Vector2(13, -15), Vector2(21, -7), Vector2(12, 2), Vector2(4, -6)]), Color.BLACK, 1.4)
	draw_colored_polygon(PackedVector2Array([Vector2(4, -6), Vector2(-1, 0), Vector2(2, 4), Vector2(6, -1)]), Color("#00aaff"))

func _draw_eraser_cursor() -> void:
	var r := Rect2(Vector2(-10, -10), Vector2(20, 20))
	draw_rect(r, Color.WHITE)
	draw_rect(r, Color.BLACK, false, 1.5)

func _draw_airbrush_cursor() -> void:
	draw_rect(Rect2(Vector2(4, -4), Vector2(9, 13)), Color("#cc2222"))
	draw_rect(Rect2(Vector2(4, -4), Vector2(9, 13)), Color.BLACK, false, 1.2)
	draw_rect(Rect2(Vector2(6, -8), Vector2(4, 4)), Color.BLACK)
	for pt in [Vector2(-4, -8), Vector2(-1, -10), Vector2(-2, -5), Vector2(-6, -4)]:
		draw_rect(Rect2(pt, Vector2(2, 2)), Color.BLACK)

func _draw_crosshair_cursor() -> void:
	draw_line(Vector2(-10, 0), Vector2(-3, 0), Color.BLACK, 1.6)
	draw_line(Vector2(3, 0), Vector2(10, 0), Color.BLACK, 1.6)
	draw_line(Vector2(0, -10), Vector2(0, -3), Color.BLACK, 1.6)
	draw_line(Vector2(0, 3), Vector2(0, 10), Color.BLACK, 1.6)
	draw_rect(Rect2(Vector2(-1, -1), Vector2(2, 2)), Color.WHITE)

func _draw_text_cursor() -> void:
	draw_line(Vector2(0, -9), Vector2(0, 9), Color.BLACK, 1.6)
	draw_line(Vector2(-4, -9), Vector2(4, -9), Color.BLACK, 1.5)
	draw_line(Vector2(-4, 9), Vector2(4, 9), Color.BLACK, 1.5)
