extends Node2D
class_name CanvasEngine

## Real pixel-level MS Paint canvas powered by Image + ImageTexture.
## Supports Pencil, Brush, Airbrush, Eraser, Flood Fill, Line, Rect, Ellipse,
## Marching-Ants Selection, Undo Stack, Color Inversion, and Pixel Text.

const CANVAS_W: int = 880
const CANVAS_H: int = 520

var image: Image
var texture: ImageTexture
var _undo_stack: Array[Image] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Live preview shapes (rubber-band while dragging)
var preview_type: String = "" # "", "line", "rect", "ellipse", "select"
var preview_start: Vector2 = Vector2.ZERO
var preview_end: Vector2 = Vector2.ZERO
var preview_color: Color = Color.BLACK
var preview_width: int = 2
var preview_filled: bool = false

# Active marching-ants selection box
var selection_active: bool = false
var selection_rect: Rect2 = Rect2()
var selection_broken: bool = false
var _ants_phase: float = 0.0

# Optional cosmic aurora shader overlay (activated in Act IV)
var _aurora_rect: ColorRect
var _aurora_mat: ShaderMaterial

# Mini 5x7 pixel font for authentic MS Paint Text Tool stamping
const PIXEL_FONT: Dictionary = {
	"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
	"R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
	"T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
	"I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
	"N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
	"K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
	"L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
	"G": ["01110", "10001", "10000", "10111", "10001", "10001", "01110"],
	"E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
	"H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
	"O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
	"S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
	"V": ["10001", "10001", "10001", "10001", "01010", "01010", "00100"],
	"Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
	"M": ["10001", "11011", "10101", "10001", "10001", "10001", "10001"],
	"C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
	"!": ["00100", "00100", "00100", "00100", "00100", "00000", "00100"],
	"-": ["00000", "00000", "00000", "11111", "00000", "00000", "00000"],
	" ": ["00000", "00000", "00000", "00000", "00000", "00000", "00000"]
}

func _ready() -> void:
	_rng.randomize()
	image = Image.create_empty(CANVAS_W, CANVAS_H, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	texture = ImageTexture.create_from_image(image)

	_aurora_rect = ColorRect.new()
	_aurora_rect.size = Vector2(CANVAS_W, CANVAS_H)
	_aurora_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aurora_mat = ShaderMaterial.new()
	_aurora_mat.shader = load("res://shaders/living_aurora.gdshader")
	_aurora_mat.set_shader_parameter("intensity", 0.0)
	_aurora_rect.material = _aurora_mat
	add_child(_aurora_rect)

func reset_canvas() -> void:
	image.fill(Color.WHITE)
	_undo_stack.clear()
	preview_type = ""
	selection_active = false
	selection_broken = false
	set_aurora_intensity(0.0)
	flush()

func set_aurora_intensity(val: float) -> void:
	if _aurora_mat != null:
		_aurora_mat.set_shader_parameter("intensity", clampf(val, 0.0, 1.0))

func push_undo() -> void:
	if _undo_stack.size() >= 12:
		_undo_stack.remove_at(0)
	_undo_stack.append(image.duplicate())

func undo() -> bool:
	if _undo_stack.is_empty():
		return false
	image = _undo_stack.pop_back()
	flush()
	return true

func flush() -> void:
	texture.update(image)
	queue_redraw()

func _process(delta: float) -> void:
	if _aurora_mat != null:
		var t: float = Time.get_ticks_msec() * 0.001
		_aurora_mat.set_shader_parameter("time_sec", t)
	if selection_active or preview_type != "":
		_ants_phase += delta * 28.0
		queue_redraw()

func _draw() -> void:
	# Drop shadow & crisp white canvas paper
	draw_rect(Rect2(Vector2(3, 3), Vector2(CANVAS_W, CANVAS_H)), Color(0.25, 0.25, 0.25, 0.55))
	draw_texture(texture, Vector2.ZERO)

	# Classic MS Paint tiny blue resize handles at edges and corners
	var handle_col := Color(0.0, 0.0, 0.55)
	var handle_pts: Array[Vector2] = [
		Vector2(CANVAS_W * 0.5, CANVAS_H),
		Vector2(CANVAS_W, CANVAS_H * 0.5),
		Vector2(CANVAS_W, CANVAS_H)
	]
	for hp in handle_pts:
		draw_rect(Rect2(hp, Vector2(4, 4)), handle_col)

	# Live preview while ghost cursor is dragging a shape/selection
	if preview_type != "":
		var r := Rect2(preview_start, preview_end - preview_start).abs()
		match preview_type:
			"line":
				draw_line(preview_start, preview_end, preview_color, float(preview_width))
			"rect":
				if preview_filled:
					draw_rect(r, preview_color, true)
				else:
					draw_rect(r, preview_color, false, float(preview_width))
			"ellipse":
				_draw_preview_ellipse(r, preview_color, preview_width, preview_filled)
			"select":
				_draw_marching_ants(r)

	if selection_active and not selection_broken:
		_draw_marching_ants(selection_rect)

func _draw_preview_ellipse(r: Rect2, col: Color, width: int, filled: bool) -> void:
	var center := r.get_center()
	var rx: float = maxf(r.size.x * 0.5, 1.0)
	var ry: float = maxf(r.size.y * 0.5, 1.0)
	var pts := PackedVector2Array()
	var segs: int = 40
	for i in range(segs + 1):
		var a: float = (float(i) / float(segs)) * TAU
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	if filled:
		draw_colored_polygon(pts, col)
	else:
		draw_polyline(pts, col, float(width))

func _draw_marching_ants(r: Rect2) -> void:
	var corners: Array[Vector2] = [
		r.position,
		Vector2(r.end.x, r.position.y),
		r.end,
		Vector2(r.position.x, r.end.y)
	]
	for i in range(4):
		var p0: Vector2 = corners[i]
		var p1: Vector2 = corners[(i + 1) % 4]
		var dist: float = p0.distance_to(p1)
		if dist < 2.0:
			continue
		var dir: Vector2 = (p1 - p0) / dist
		var step: float = 8.0
		var offset: float = fmod(_ants_phase, step * 2.0)
		var d: float = -offset
		while d < dist:
			var a: float = clampf(d, 0.0, dist)
			var b: float = clampf(d + step, 0.0, dist)
			if b > a:
				draw_line(p0 + dir * a, p0 + dir * b, Color.BLACK, 1.5)
			var c: float = clampf(d + step, 0.0, dist)
			var e: float = clampf(d + step * 2.0, 0.0, dist)
			if e > c:
				draw_line(p0 + dir * c, p0 + dir * e, Color.WHITE, 1.5)
			d += step * 2.0

# --- Pixel Drawing Operations ---

func _set_px(x: int, y: int, col: Color) -> void:
	if x >= 0 and x < CANVAS_W and y >= 0 and y < CANVAS_H:
		image.set_pixel(x, y, col)

func draw_disc(center: Vector2, radius: int, col: Color) -> void:
	var cx: int = int(round(center.x))
	var cy: int = int(round(center.y))
	if radius <= 1:
		_set_px(cx, cy, col)
		return
	var r2: int = radius * radius
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			if dx * dx + dy * dy <= r2:
				_set_px(cx + dx, cy + dy, col)

func draw_square_stamp(center: Vector2, half_size: int, col: Color) -> void:
	var cx: int = int(round(center.x))
	var cy: int = int(round(center.y))
	for dy in range(-half_size, half_size + 1):
		for dx in range(-half_size, half_size + 1):
			_set_px(cx + dx, cy + dy, col)

func stroke_segment(p0: Vector2, p1: Vector2, radius: int, col: Color, square: bool = false) -> void:
	var dist: float = p0.distance_to(p1)
	var steps: int = maxi(int(ceil(dist)), 1)
	for i in range(steps + 1):
		var p: Vector2 = p0.lerp(p1, float(i) / float(steps))
		if square:
			draw_square_stamp(p, radius, col)
		else:
			draw_disc(p, radius, col)
	flush()

func spray_at(center: Vector2, radius: float, col: Color, count: int = 24) -> void:
	for _i in range(count):
		var a: float = _rng.randf() * TAU
		var r: float = sqrt(_rng.randf()) * radius
		var px: int = int(round(center.x + cos(a) * r))
		var py: int = int(round(center.y + sin(a) * r))
		_set_px(px, py, col)
	flush()

func commit_rect(r: Rect2, col: Color, width: int = 2, filled: bool = false) -> void:
	var rect := r.abs()
	var x0: int = clampi(int(rect.position.x), 0, CANVAS_W - 1)
	var y0: int = clampi(int(rect.position.y), 0, CANVAS_H - 1)
	var x1: int = clampi(int(rect.end.x), 0, CANVAS_W - 1)
	var y1: int = clampi(int(rect.end.y), 0, CANVAS_H - 1)
	if filled:
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				image.set_pixel(x, y, col)
	else:
		stroke_segment(Vector2(x0, y0), Vector2(x1, y0), width / 2, col, true)
		stroke_segment(Vector2(x1, y0), Vector2(x1, y1), width / 2, col, true)
		stroke_segment(Vector2(x1, y1), Vector2(x0, y1), width / 2, col, true)
		stroke_segment(Vector2(x0, y1), Vector2(x0, y0), width / 2, col, true)
	flush()

func commit_ellipse(r: Rect2, col: Color, width: int = 2, filled: bool = false) -> void:
	var rect := r.abs()
	var center := rect.get_center()
	var rx: float = maxf(rect.size.x * 0.5, 1.0)
	var ry: float = maxf(rect.size.y * 0.5, 1.0)
	if filled:
		var x0: int = clampi(int(rect.position.x), 0, CANVAS_W - 1)
		var y0: int = clampi(int(rect.position.y), 0, CANVAS_H - 1)
		var x1: int = clampi(int(rect.end.x), 0, CANVAS_W - 1)
		var y1: int = clampi(int(rect.end.y), 0, CANVAS_H - 1)
		for y in range(y0, y1 + 1):
			var dy: float = (float(y) - center.y) / ry
			var dy2: float = dy * dy
			if dy2 > 1.0:
				continue
			for x in range(x0, x1 + 1):
				var dx: float = (float(x) - center.x) / rx
				if dx * dx + dy2 <= 1.0:
					image.set_pixel(x, y, col)
	else:
		var segs: int = 64
		var prev: Vector2 = center + Vector2(rx, 0.0)
		for i in range(1, segs + 1):
			var a: float = (float(i) / float(segs)) * TAU
			var curr: Vector2 = center + Vector2(cos(a) * rx, sin(a) * ry)
			stroke_segment(prev, curr, maxi(width / 2, 1), col)
			prev = curr
	flush()

func flood_fill(start_pos: Vector2, fill_color: Color) -> void:
	var sx: int = clampi(int(round(start_pos.x)), 0, CANVAS_W - 1)
	var sy: int = clampi(int(round(start_pos.y)), 0, CANVAS_H - 1)
	var target: Color = image.get_pixel(sx, sy)
	if target.is_equal_approx(fill_color):
		return

	# Fast iterative scanline flood fill
	var stack: Array[Vector2i] = [Vector2i(sx, sy)]
	var visited := PackedByteArray()
	visited.resize(CANVAS_W * CANVAS_H)

	while not stack.is_empty():
		var pt: Vector2i = stack.pop_back()
		var x: int = pt.x
		var y: int = pt.y
		if y < 0 or y >= CANVAS_H:
			continue
		var row_off: int = y * CANVAS_W
		if visited[row_off + x] == 1:
			continue
		if not _colors_close(image.get_pixel(x, y), target):
			continue

		var lx: int = x
		while lx > 0 and visited[row_off + lx - 1] == 0 and _colors_close(image.get_pixel(lx - 1, y), target):
			lx -= 1
		var rx: int = x
		while rx < CANVAS_W - 1 and visited[row_off + rx + 1] == 0 and _colors_close(image.get_pixel(rx + 1, y), target):
			rx += 1

		var above_added: bool = false
		var below_added: bool = false
		for cx in range(lx, rx + 1):
			image.set_pixel(cx, y, fill_color)
			visited[row_off + cx] = 1
			if y > 0:
				var up_match: bool = visited[(y - 1) * CANVAS_W + cx] == 0 and _colors_close(image.get_pixel(cx, y - 1), target)
				if up_match and not above_added:
					stack.append(Vector2i(cx, y - 1))
					above_added = true
				elif not up_match:
					above_added = false
			if y < CANVAS_H - 1:
				var dn_match: bool = visited[(y + 1) * CANVAS_W + cx] == 0 and _colors_close(image.get_pixel(cx, y + 1), target)
				if dn_match and not below_added:
					stack.append(Vector2i(cx, y + 1))
					below_added = true
				elif not dn_match:
					below_added = false
	flush()

func _colors_close(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.04 and absf(a.g - b.g) < 0.04 and absf(a.b - b.b) < 0.04

func invert_colors() -> void:
	for y in range(CANVAS_H):
		for x in range(CANVAS_W):
			var c: Color = image.get_pixel(x, y)
			image.set_pixel(x, y, Color(1.0 - c.r, 1.0 - c.g, 1.0 - c.b, 1.0))
	flush()

func paint_night_cosmos_base() -> void:
	# Deep artistic midnight indigo gradient when Inkling transforms the canvas
	for y in range(CANVAS_H):
		var t: float = float(y) / float(CANVAS_H)
		var col := Color(
			lerpf(0.03, 0.09, t),
			lerpf(0.04, 0.06, t),
			lerpf(0.14, 0.24, t),
			1.0
		)
		for x in range(CANVAS_W):
			var orig: Color = image.get_pixel(x, y)
			# Blend existing strokes slightly so memories of the old painting shimmer underneath
			var blended := col.lerp(orig, 0.14)
			image.set_pixel(x, y, blended)
	flush()

func stamp_pixel_text(text: String, origin: Vector2, scale_px: int, col: Color) -> void:
	var upper: String = text.to_upper()
	var cursor_x: int = int(origin.x)
	var cursor_y: int = int(origin.y)
	for i in range(upper.length()):
		var ch: String = upper.substr(i, 1)
		if PIXEL_FONT.has(ch):
			var rows: Array = PIXEL_FONT[ch]
			for ry in range(rows.size()):
				var row_str: String = rows[ry]
				for rx in range(row_str.length()):
					if row_str.substr(rx, 1) == "1":
						for sy in range(scale_px):
							for sx in range(scale_px):
								_set_px(cursor_x + rx * scale_px + sx, cursor_y + ry * scale_px + sy, col)
		cursor_x += 6 * scale_px
	flush()

func clear_character_footprint(center: Vector2, radius: Vector2, bg_color: Color) -> void:
	# Leaves a subtle silhouette where Inkling stood before leaping off the paper
	var x0: int = clampi(int(center.x - radius.x), 0, CANVAS_W - 1)
	var x1: int = clampi(int(center.x + radius.x), 0, CANVAS_W - 1)
	var y0: int = clampi(int(center.y - radius.y), 0, CANVAS_H - 1)
	var y1: int = clampi(int(center.y + radius.y), 0, CANVAS_H - 1)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var c: Color = image.get_pixel(x, y)
			# Only clear ink/scarf pixels (dark or bright red)
			if (c.r < 0.22 and c.g < 0.22 and c.b < 0.22) or (c.r > 0.8 and c.g < 0.2 and c.b < 0.2):
				image.set_pixel(x, y, bg_color)
	flush()
