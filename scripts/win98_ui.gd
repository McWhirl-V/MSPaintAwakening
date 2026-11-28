extends Node2D
class_name Win98UI

## Authentic Windows 98 / XP MS Paint window chrome, procedurally drawn for
## razor-sharp retro pixel authenticity with zero external image dependencies.

const WIN_W: float = 1280.0
const WIN_H: float = 720.0

# Classic Win98 System Colors
const COL_FACE := Color("#c0c0c0")
const COL_LIGHT := Color("#ffffff")
const COL_HIGHLIGHT := Color("#dfdfdf")
const COL_SHADOW := Color("#808080")
const COL_DARK := Color("#404040")
const COL_NAVY := Color("#000080")
const COL_BLUE_END := Color("#1084d0")
const COL_WORKSPACE := Color("#808080")
const COL_SELECT_BG := Color("#e4e4e4")

const TOOL_NAMES: Array[String] = [
	"free_select", "select",
	"eraser", "fill",
	"picker", "magnifier",
	"pencil", "brush",
	"airbrush", "text",
	"line", "curve",
	"rect", "polygon",
	"ellipse", "round_rect"
]

const MENU_NAMES: Array[String] = ["File", "Edit", "View", "Image", "Colors", "Help"]

# Authentic 28-color Windows 98 MS Paint Palette (2 rows x 14 columns)
const PALETTE: Array[Color] = [
	# Top row
	Color("#000000"), Color("#808080"), Color("#800000"), Color("#808000"),
	Color("#008000"), Color("#008080"), Color("#000080"), Color("#800080"),
	Color("#808040"), Color("#004040"), Color("#0080ff"), Color("#004080"),
	Color("#4000ff"), Color("#804000"),
	# Bottom row
	Color("#ffffff"), Color("#c0c0c0"), Color("#ff0000"), Color("#ffff00"),
	Color("#00ff00"), Color("#00ffff"), Color("#0000ff"), Color("#ff00ff"),
	Color("#ffff80"), Color("#00ff80"), Color("#80ffff"), Color("#8080ff"),
	Color("#ff0080"), Color("#ff8040")
]

# Layout constants
const CANVAS_ORIGIN := Vector2(74.0, 60.0)
const TOOLBOX_ORIGIN := Vector2(6.0, 56.0)
const TOOL_BTN_SIZE := Vector2(26.0, 26.0)
const PALETTE_ORIGIN := Vector2(46.0, 650.0)
const SWATCH_SIZE := Vector2(18.0, 18.0)

# Dynamic UI state
var window_title: String = "untitled - Paint"
var active_tool: String = "pencil"
var fg_color: Color = Color.BLACK
var bg_color: Color = Color.WHITE
var brush_option_index: int = 1
var status_text: String = "For Help, click Help Topics on the Help Menu."
var cursor_canvas_pos: Vector2 = Vector2(-1, -1)

# Meta-art chaos states
var close_button_detached: bool = false
var detached_tools: Dictionary = {} # tool_name -> true
var open_menu: String = "" # "", "Edit", "Image"
var highlighted_menu_item: int = -1
var ui_shake_offset: Vector2 = Vector2.ZERO
var palette_splatters: Array[Dictionary] = []

var menu_overlay: Node2D
var _font: Font

func _ready() -> void:
	_font = ThemeDB.fallback_font

func reset_ui() -> void:
	window_title = "untitled - Paint"
	active_tool = "pencil"
	fg_color = Color.BLACK
	bg_color = Color.WHITE
	brush_option_index = 1
	status_text = "For Help, click Help Topics on the Help Menu."
	cursor_canvas_pos = Vector2(-1, -1)
	close_button_detached = false
	detached_tools.clear()
	open_menu = ""
	highlighted_menu_item = -1
	ui_shake_offset = Vector2.ZERO
	palette_splatters.clear()
	queue_redraw()
	if menu_overlay != null:
		menu_overlay.queue_redraw()

func set_title(t: String) -> void:
	window_title = t
	queue_redraw()

func set_status(t: String) -> void:
	status_text = t
	queue_redraw()

func set_tool(tool_name: String) -> void:
	active_tool = tool_name
	queue_redraw()

func set_fg_color(col: Color) -> void:
	fg_color = col
	queue_redraw()

func detach_tool(tool_name: String) -> void:
	detached_tools[tool_name] = true
	queue_redraw()

func detach_close_button() -> void:
	close_button_detached = true
	queue_redraw()

func set_open_menu(menu_name: String, highlight_idx: int = -1) -> void:
	open_menu = menu_name
	highlighted_menu_item = highlight_idx
	queue_redraw()
	if menu_overlay != null:
		menu_overlay.queue_redraw()

func get_tool_rect(tool_name: String) -> Rect2:
	var idx: int = TOOL_NAMES.find(tool_name)
	if idx < 0:
		idx = 6
	var col_i: int = idx % 2
	var row_i: int = idx / 2
	var pos := TOOLBOX_ORIGIN + Vector2(col_i * (TOOL_BTN_SIZE.x + 1.0), row_i * (TOOL_BTN_SIZE.y + 1.0))
	return Rect2(pos, TOOL_BTN_SIZE)

func get_tool_center(tool_name: String) -> Vector2:
	return get_tool_rect(tool_name).get_center()

func get_color_rect(palette_idx: int) -> Rect2:
	var idx: int = clampi(palette_idx, 0, PALETTE.size() - 1)
	var row_i: int = idx / 14
	var col_i: int = idx % 14
	var pos := PALETTE_ORIGIN + Vector2(col_i * (SWATCH_SIZE.x + 2.0), row_i * (SWATCH_SIZE.y + 2.0))
	return Rect2(pos, SWATCH_SIZE)

func get_color_center(palette_idx: int) -> Vector2:
	return get_color_rect(palette_idx).get_center()

func get_menu_center(menu_name: String) -> Vector2:
	var idx: int = MENU_NAMES.find(menu_name)
	if idx < 0:
		idx = 0
	return Vector2(24.0 + idx * 46.0, 38.0)

func get_menu_item_center(menu_name: String, item_idx: int) -> Vector2:
	var base := get_menu_center(menu_name)
	return Vector2(base.x + 42.0, 52.0 + item_idx * 22.0 + 11.0)

func get_close_button_center() -> Vector2:
	return Vector2(WIN_W - 15.0, 15.0)

func canvas_to_screen(local_pt: Vector2) -> Vector2:
	return CANVAS_ORIGIN + local_pt

func _draw() -> void:
	var off := ui_shake_offset

	# 1. Outer Win98 window frame
	draw_rect(Rect2(off, Vector2(WIN_W, WIN_H)), COL_FACE)
	_draw_bevel_raised(Rect2(off, Vector2(WIN_W, WIN_H)))

	# 2. Title bar (classic Win98 blue horizontal gradient)
	var tb := Rect2(off + Vector2(3, 3), Vector2(WIN_W - 6, 24))
	var steps: int = 32
	for i in range(steps):
		var t: float = float(i) / float(steps)
		var x0: float = tb.position.x + tb.size.x * t
		var w: float = tb.size.x / float(steps) + 1.0
		draw_rect(Rect2(x0, tb.position.y, w, tb.size.y), COL_NAVY.lerp(COL_BLUE_END, t))

	# Tiny MS Paint palette icon in title bar
	var ico_pos := tb.position + Vector2(5, 4)
	draw_rect(Rect2(ico_pos, Vector2(14, 14)), Color("#dfdfdf"))
	draw_rect(Rect2(ico_pos + Vector2(2, 2), Vector2(4, 4)), Color("#ff0000"))
	draw_rect(Rect2(ico_pos + Vector2(7, 2), Vector2(4, 4)), Color("#ffff00"))
	draw_rect(Rect2(ico_pos + Vector2(2, 7), Vector2(4, 4)), Color("#0080ff"))
	draw_line(ico_pos + Vector2(7, 12), ico_pos + Vector2(13, 6), Color("#804000"), 2.0)

	# Title text
	draw_string(_font, tb.position + Vector2(25, 16), window_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)

	# Window control buttons (_, [], X)
	var btn_y: float = tb.position.y + 4.0
	var min_r := Rect2(off.x + WIN_W - 62.0, btn_y, 18.0, 16.0)
	var max_r := Rect2(off.x + WIN_W - 42.0, btn_y, 18.0, 16.0)
	var cls_r := Rect2(off.x + WIN_W - 22.0, btn_y, 18.0, 16.0)

	_draw_win_btn(min_r)
	draw_line(min_r.position + Vector2(4, 12), min_r.position + Vector2(12, 12), Color.BLACK, 2.0)

	_draw_win_btn(max_r)
	draw_rect(Rect2(max_r.position + Vector2(4, 3), Vector2(10, 9)), Color.BLACK, false, 1.5)
	draw_line(max_r.position + Vector2(4, 4), max_r.position + Vector2(14, 4), Color.BLACK, 2.0)

	if not close_button_detached:
		_draw_win_btn(cls_r)
		draw_line(cls_r.position + Vector2(5, 4), cls_r.position + Vector2(13, 12), Color.BLACK, 1.8)
		draw_line(cls_r.position + Vector2(13, 4), cls_r.position + Vector2(5, 12), Color.BLACK, 1.8)
	else:
		# Empty dark socket where X button used to be!
		draw_rect(cls_r, Color("#1a1a3a"))
		_draw_bevel_sunken(cls_r)

	# 3. Menu bar
	var mb_y: float = off.y + 28.0
	draw_rect(Rect2(off.x + 3.0, mb_y, WIN_W - 6.0, 20.0), COL_FACE)
	draw_line(Vector2(off.x + 3.0, mb_y + 19.0), Vector2(off.x + WIN_W - 3.0, mb_y + 19.0), COL_SHADOW, 1.0)
	for i in range(MENU_NAMES.size()):
		var m_name: String = MENU_NAMES[i]
		var mx: float = off.x + 8.0 + i * 46.0
		if open_menu == m_name:
			draw_rect(Rect2(mx - 2.0, mb_y + 1.0, 44.0, 17.0), COL_NAVY)
			draw_string(_font, Vector2(mx + 4.0, mb_y + 14.0), m_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		else:
			draw_string(_font, Vector2(mx + 4.0, mb_y + 14.0), m_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.BLACK)

	# 4. Left Tool Box
	var tb_panel := Rect2(off + Vector2(3, 50), Vector2(60, 590))
	draw_rect(tb_panel, COL_FACE)
	for tool_name in TOOL_NAMES:
		var r := get_tool_rect(tool_name)
		r.position += off
		if detached_tools.has(tool_name):
			# Sunken empty hole after Inkling kicks the tool off!
			draw_rect(r, Color("#7a7a7a"))
			_draw_bevel_sunken(r)
			continue
		var is_active: bool = (tool_name == active_tool)
		draw_rect(r, COL_SELECT_BG if is_active else COL_FACE)
		if is_active:
			_draw_bevel_sunken(r)
		else:
			_draw_bevel_raised(r)
		_draw_tool_icon(tool_name, r.position + (Vector2(1, 1) if is_active else Vector2.ZERO))

	# Tool Options Box underneath the 16 tools
	var opt_r := Rect2(off + Vector2(8, 280), Vector2(48, 72))
	draw_rect(opt_r, COL_FACE)
	_draw_bevel_sunken(opt_r)
	for i in range(3):
		var oy: float = opt_r.position.y + 10.0 + i * 20.0
		var row_r := Rect2(opt_r.position.x + 4.0, oy - 4.0, 40.0, 16.0)
		var sel: bool = (i == brush_option_index)
		if sel:
			draw_rect(row_r, COL_NAVY)
		var line_col := Color.WHITE if sel else Color.BLACK
		var thick: float = 2.0 + float(i) * 2.5
		draw_line(Vector2(row_r.position.x + 6.0, oy + 4.0), Vector2(row_r.end.x - 6.0, oy + 4.0), line_col, thick)

	# 5. Workspace Gray Background (Canvas sits on top of this)
	var ws_r := Rect2(off + Vector2(64, 50), Vector2(WIN_W - 68, 590))
	draw_rect(ws_r, COL_WORKSPACE)
	_draw_bevel_sunken(ws_r)

	# Classic Win98 Right & Bottom Scrollbars
	var vscroll := Rect2(ws_r.end.x - 16.0, ws_r.position.y + 2.0, 14.0, ws_r.size.y - 18.0)
	draw_rect(vscroll, COL_HIGHLIGHT)
	_draw_win_btn(Rect2(vscroll.position.x, vscroll.position.y, 14.0, 14.0))
	_draw_win_btn(Rect2(vscroll.position.x, vscroll.end.y - 14.0, 14.0, 14.0))
	_draw_win_btn(Rect2(vscroll.position.x, vscroll.position.y + 14.0, 14.0, 260.0))

	var hscroll := Rect2(ws_r.position.x + 2.0, ws_r.end.y - 16.0, ws_r.size.x - 18.0, 14.0)
	draw_rect(hscroll, COL_HIGHLIGHT)
	_draw_win_btn(Rect2(hscroll.position.x, hscroll.position.y, 14.0, 14.0))
	_draw_win_btn(Rect2(hscroll.end.x - 14.0, hscroll.position.y, 14.0, 14.0))
	_draw_win_btn(Rect2(hscroll.position.x + 14.0, hscroll.position.y, 480.0, 14.0))

	# 6. Bottom Color Palette Bar
	var pal_panel := Rect2(off + Vector2(3, 642), Vector2(WIN_W - 6, 50))
	draw_rect(pal_panel, COL_FACE)
	draw_line(pal_panel.position, Vector2(pal_panel.end.x, pal_panel.position.y), COL_LIGHT, 1.0)

	# Active FG/BG overlapping swatch box
	var fgbg_box := Rect2(off + Vector2(8, 650), Vector2(34, 38))
	draw_rect(fgbg_box, COL_HIGHLIGHT)
	_draw_bevel_sunken(fgbg_box)
	# Background swatch (bottom-right)
	var bg_sw := Rect2(fgbg_box.position + Vector2(14, 15), Vector2(15, 15))
	draw_rect(bg_sw, bg_color)
	draw_rect(bg_sw, Color.BLACK, false, 1.0)
	# Foreground swatch (top-left)
	var fg_sw := Rect2(fgbg_box.position + Vector2(5, 6), Vector2(15, 15))
	draw_rect(fg_sw, fg_color)
	draw_rect(fg_sw, Color.BLACK, false, 1.0)

	# 28 color swatches
	for i in range(PALETTE.size()):
		var sr := get_color_rect(i)
		sr.position += off
		draw_rect(sr, PALETTE[i])
		_draw_bevel_sunken(sr)

	# 7. Status Bar
	var st_r := Rect2(off + Vector2(3, 694), Vector2(WIN_W - 6, 22))
	draw_rect(st_r, COL_FACE)
	var st_left := Rect2(st_r.position + Vector2(2, 2), Vector2(WIN_W - 240, 18))
	var st_mid := Rect2(st_left.end.x + 4, st_r.position.y + 2, 110, 18)
	var st_right := Rect2(st_mid.end.x + 4, st_r.position.y + 2, 110, 18)
	_draw_bevel_sunken(st_left)
	_draw_bevel_sunken(st_mid)
	_draw_bevel_sunken(st_right)

	draw_string(_font, st_left.position + Vector2(6, 13), status_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.BLACK)
	if cursor_canvas_pos.x >= 0.0 and cursor_canvas_pos.y >= 0.0:
		var coord_str := "%d, %d" % [int(cursor_canvas_pos.x), int(cursor_canvas_pos.y)]
		draw_string(_font, st_mid.position + Vector2(8, 13), coord_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.BLACK)
	draw_string(_font, st_right.position + Vector2(8, 13), "880x520", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.BLACK)

func draw_dropdown_into(target: CanvasItem) -> void:
	if open_menu == "":
		return
	var off := ui_shake_offset
	var items: Array[String] = []
	if open_menu == "Edit":
		items = ["Undo        Ctrl+Z", "Repeat      Ctrl+Y", "Cut         Ctrl+X", "Copy        Ctrl+C", "Clear       Del"]
	elif open_menu == "Image":
		items = ["Flip/Rotate...", "Stretch/Skew...", "Invert Colors Ctrl+I", "Clear Image"]
	else:
		items = ["New", "Open...", "Save", "Exit"]

	var base := get_menu_center(open_menu) + off
	var menu_rect := Rect2(base.x - 18.0, 48.0 + off.y, 148.0, items.size() * 22.0 + 8.0)
	target.draw_rect(menu_rect, COL_FACE)
	target.draw_line(menu_rect.position, Vector2(menu_rect.end.x, menu_rect.position.y), COL_LIGHT, 1.0)
	target.draw_line(menu_rect.position, Vector2(menu_rect.position.x, menu_rect.end.y), COL_LIGHT, 1.0)
	target.draw_line(Vector2(menu_rect.position.x, menu_rect.end.y), menu_rect.end, COL_DARK, 1.0)
	target.draw_line(Vector2(menu_rect.end.x, menu_rect.position.y), menu_rect.end, COL_DARK, 1.0)
	target.draw_line(Vector2(menu_rect.position.x + 1, menu_rect.end.y - 1), Vector2(menu_rect.end.x - 1, menu_rect.end.y - 1), COL_SHADOW, 1.0)
	target.draw_line(Vector2(menu_rect.end.x - 1, menu_rect.position.y + 1), Vector2(menu_rect.end.x - 1, menu_rect.end.y - 1), COL_SHADOW, 1.0)
	for i in range(items.size()):
		var ir := Rect2(menu_rect.position.x + 3.0, menu_rect.position.y + 4.0 + i * 22.0, menu_rect.size.x - 6.0, 20.0)
		if i == highlighted_menu_item:
			target.draw_rect(ir, COL_NAVY)
			target.draw_string(_font, ir.position + Vector2(8, 14), items[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
		else:
			target.draw_string(_font, ir.position + Vector2(8, 14), items[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.BLACK)

func _draw_win_btn(r: Rect2) -> void:
	draw_rect(r, COL_FACE)
	_draw_bevel_raised(r)

func _draw_bevel_raised(r: Rect2) -> void:
	draw_line(r.position, Vector2(r.end.x, r.position.y), COL_LIGHT, 1.0)
	draw_line(r.position, Vector2(r.position.x, r.end.y), COL_LIGHT, 1.0)
	draw_line(Vector2(r.position.x, r.end.y), r.end, COL_DARK, 1.0)
	draw_line(Vector2(r.end.x, r.position.y), r.end, COL_DARK, 1.0)
	draw_line(Vector2(r.position.x + 1, r.end.y - 1), Vector2(r.end.x - 1, r.end.y - 1), COL_SHADOW, 1.0)
	draw_line(Vector2(r.end.x - 1, r.position.y + 1), Vector2(r.end.x - 1, r.end.y - 1), COL_SHADOW, 1.0)

func _draw_bevel_sunken(r: Rect2) -> void:
	draw_line(r.position, Vector2(r.end.x, r.position.y), COL_SHADOW, 1.0)
	draw_line(r.position, Vector2(r.position.x, r.end.y), COL_SHADOW, 1.0)
	draw_line(Vector2(r.position.x + 1, r.position.y + 1), Vector2(r.end.x - 1, r.position.y + 1), COL_DARK, 1.0)
	draw_line(Vector2(r.position.x + 1, r.position.y + 1), Vector2(r.position.x + 1, r.end.y - 1), COL_DARK, 1.0)
	draw_line(Vector2(r.position.x, r.end.y), r.end, COL_LIGHT, 1.0)
	draw_line(Vector2(r.end.x, r.position.y), r.end, COL_LIGHT, 1.0)

func _draw_tool_icon(tool_name: String, p: Vector2) -> void:
	var c := p + Vector2(13, 13)
	match tool_name:
		"free_select":
			# Star lasso icon
			var pts := PackedVector2Array([
				c + Vector2(0, -7), c + Vector2(2, -2), c + Vector2(7, -2),
				c + Vector2(3, 1), c + Vector2(5, 6), c + Vector2(0, 3),
				c + Vector2(-5, 6), c + Vector2(-3, 1), c + Vector2(-7, -2), c + Vector2(-2, -2), c + Vector2(0, -7)
			])
			draw_polyline(pts, Color.BLACK, 1.2)
		"select":
			draw_rect(Rect2(p + Vector2(5, 6), Vector2(16, 13)), Color.BLACK, false, 1.2)
			draw_line(p + Vector2(9, 6), p + Vector2(11, 6), COL_FACE, 2.0)
			draw_line(p + Vector2(15, 6), p + Vector2(17, 6), COL_FACE, 2.0)
			draw_line(p + Vector2(9, 19), p + Vector2(11, 19), COL_FACE, 2.0)
			draw_line(p + Vector2(15, 19), p + Vector2(17, 19), COL_FACE, 2.0)
		"eraser":
			draw_colored_polygon(PackedVector2Array([p + Vector2(6, 15), p + Vector2(13, 8), p + Vector2(20, 12), p + Vector2(13, 19)]), Color("#ff99aa"))
			draw_colored_polygon(PackedVector2Array([p + Vector2(6, 15), p + Vector2(13, 19), p + Vector2(10, 21), p + Vector2(5, 18)]), Color("#ffff88"))
			draw_polyline(PackedVector2Array([p + Vector2(6, 15), p + Vector2(13, 8), p + Vector2(20, 12), p + Vector2(13, 19), p + Vector2(6, 15)]), Color.BLACK, 1.1)
		"fill":
			# Classic tilting paint bucket spilling cyan paint!
			draw_colored_polygon(PackedVector2Array([p + Vector2(8, 12), p + Vector2(15, 5), p + Vector2(21, 11), p + Vector2(14, 18)]), Color("#dfdfdf"))
			draw_polyline(PackedVector2Array([p + Vector2(8, 12), p + Vector2(15, 5), p + Vector2(21, 11), p + Vector2(14, 18), p + Vector2(8, 12)]), Color.BLACK, 1.2)
			draw_colored_polygon(PackedVector2Array([p + Vector2(8, 12), p + Vector2(5, 16), p + Vector2(6, 21), p + Vector2(10, 18)]), Color("#0080ff"))
		"picker":
			draw_line(p + Vector2(7, 19), p + Vector2(17, 9), Color.BLACK, 2.0)
			draw_line(p + Vector2(15, 7), p + Vector2(20, 12), Color.BLACK, 2.5)
			draw_circle(p + Vector2(18, 8), 2.5, Color("#404040"))
		"magnifier":
			draw_circle(p + Vector2(11, 11), 5.0, Color("#b8e8ff"))
			draw_arc(p + Vector2(11, 11), 5.0, 0.0, TAU, 16, Color.BLACK, 1.4)
			draw_line(p + Vector2(15, 15), p + Vector2(20, 20), Color.BLACK, 2.5)
		"pencil":
			draw_line(p + Vector2(6, 19), p + Vector2(18, 7), Color("#ffcc00"), 3.5)
			draw_line(p + Vector2(6, 19), p + Vector2(18, 7), Color.BLACK, 1.0)
			draw_colored_polygon(PackedVector2Array([p + Vector2(5, 20), p + Vector2(7, 16), p + Vector2(9, 18)]), Color.BLACK)
		"brush":
			draw_line(p + Vector2(13, 5), p + Vector2(13, 14), Color("#804000"), 3.0)
			draw_colored_polygon(PackedVector2Array([p + Vector2(10, 14), p + Vector2(16, 14), p + Vector2(14, 21), p + Vector2(11, 20)]), Color.BLACK)
		"airbrush":
			draw_rect(Rect2(p + Vector2(12, 11), Vector2(7, 10)), Color("#c02020"))
			draw_rect(Rect2(p + Vector2(12, 11), Vector2(7, 10)), Color.BLACK, false, 1.0)
			draw_rect(Rect2(p + Vector2(14, 8), Vector2(3, 3)), Color.BLACK)
			for pt in [Vector2(6, 8), Vector2(9, 6), Vector2(8, 10), Vector2(5, 12), Vector2(10, 9)]:
				draw_rect(Rect2(p + pt, Vector2(1.5, 1.5)), Color.BLACK)
		"text":
			draw_string(_font, p + Vector2(8, 19), "A", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.BLACK)
		"line":
			draw_line(p + Vector2(6, 19), p + Vector2(20, 7), Color.BLACK, 1.8)
		"curve":
			draw_polyline(PackedVector2Array([p + Vector2(5, 18), p + Vector2(10, 8), p + Vector2(16, 17), p + Vector2(21, 8)]), Color.BLACK, 1.5)
		"rect":
			draw_rect(Rect2(p + Vector2(5, 7), Vector2(16, 12)), Color.BLACK, false, 1.5)
		"polygon":
			draw_polyline(PackedVector2Array([p + Vector2(6, 18), p + Vector2(9, 7), p + Vector2(19, 9), p + Vector2(16, 18), p + Vector2(6, 18)]), Color.BLACK, 1.4)
		"ellipse":
			var pts := PackedVector2Array()
			for i in range(17):
				var a: float = (float(i) / 16.0) * TAU
				pts.append(c + Vector2(cos(a) * 8.0, sin(a) * 5.5))
			draw_polyline(pts, Color.BLACK, 1.4)
		"round_rect":
			draw_rect(Rect2(p + Vector2(6, 7), Vector2(14, 12)), Color.BLACK, false, 1.4)
			draw_rect(Rect2(p + Vector2(5, 8), Vector2(16, 10)), Color.BLACK, false, 1.0)
