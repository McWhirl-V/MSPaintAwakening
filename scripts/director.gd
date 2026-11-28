extends Node
class_name Director

## 5-Act Theatrical Choreographer for "untitled - Paint (Awakening)".
## Uses clean async/await coroutines so every mouse move, tool click,
## drawing stroke, comedic undo, rebellion, and cosmic finale plays in real time.

var ui: Win98UI
var canvas: CanvasEngine
var cursor: GhostCursor
var inkling: AwakenedCharacter
var fx: LivingFX
var sound: SoundEngine
var main_ref: Node

var _run_id: int = 0
var _stroke_sfx_cd: float = 0.0

func setup(p_main: Node, p_ui: Win98UI, p_canvas: CanvasEngine, p_cursor: GhostCursor, p_inkling: AwakenedCharacter, p_fx: LivingFX, p_sound: SoundEngine) -> void:
	main_ref = p_main
	ui = p_ui
	canvas = p_canvas
	cursor = p_cursor
	inkling = p_inkling
	fx = p_fx
	sound = p_sound

func start_performance() -> void:
	_run_id += 1
	var my_id: int = _run_id

	ui.reset_ui()
	canvas.reset_canvas()
	fx.reset_fx()
	sound.set_music_active(false)
	inkling.visible = false
	cursor.visible = true
	cursor.hijacked = false
	cursor.cursor_style = "arrow"
	cursor.position = Vector2(640, 360)

	_run_script(my_id)

func _is_alive(my_id: int) -> bool:
	return my_id == _run_id and is_inside_tree()

func _wait(sec: float, my_id: int) -> bool:
	if sec <= 0.0:
		return _is_alive(my_id)
	await get_tree().create_timer(sec, false).timeout
	return _is_alive(my_id)

func _move_cursor_to(target: Vector2, duration: float, my_id: int, curve_arc: float = 28.0) -> bool:
	var start: Vector2 = cursor.position
	var mid: Vector2 = start.lerp(target, 0.5)
	var perp: Vector2 = (target - start).orthogonal().normalized()
	if perp.length() < 0.1:
		perp = Vector2(0, -1)
	var ctrl: Vector2 = mid + perp * curve_arc

	var elapsed: float = 0.0
	var dur: float = maxf(duration, 0.04)
	while elapsed < dur:
		if not _is_alive(my_id):
			return false
		var dt: float = get_process_delta_time()
		elapsed = minf(elapsed + dt, dur)
		var t: float = elapsed / dur
		# Smooth ease-in-out cubic
		var e: float = t * t * (3.0 - 2.0 * t)
		var q0: Vector2 = start.lerp(ctrl, e)
		var q1: Vector2 = ctrl.lerp(target, e)
		var p: Vector2 = q0.lerp(q1, e)
		# Subtle human hand tremor
		p += Vector2(sin(elapsed * 29.0), cos(elapsed * 23.0)) * 0.85 * (1.0 - absf(t - 0.5) * 2.0)
		cursor.position = p
		_update_cursor_readout()
		await get_tree().process_frame
	cursor.position = target
	_update_cursor_readout()
	return _is_alive(my_id)

func _update_cursor_readout() -> void:
	var local_p: Vector2 = cursor.position - Win98UI.CANVAS_ORIGIN
	if local_p.x >= 0 and local_p.x <= CanvasEngine.CANVAS_W and local_p.y >= 0 and local_p.y <= CanvasEngine.CANVAS_H:
		ui.cursor_canvas_pos = local_p
		match ui.active_tool:
			"pencil", "brush":
				cursor.cursor_style = "pencil"
			"fill":
				cursor.cursor_style = "fill"
			"eraser":
				cursor.cursor_style = "eraser"
			"airbrush":
				cursor.cursor_style = "airbrush"
			"text":
				cursor.cursor_style = "text"
			"line", "rect", "ellipse", "select":
				cursor.cursor_style = "crosshair"
			_:
				cursor.cursor_style = "arrow"
	else:
		ui.cursor_canvas_pos = Vector2(-1, -1)
		cursor.cursor_style = "arrow"
	ui.queue_redraw()

func _click_tool(tool_name: String, my_id: int) -> bool:
	if not await _move_cursor_to(ui.get_tool_center(tool_name), 0.34, my_id, -20.0):
		return false
	cursor.is_pressed = true
	cursor.trigger_click_visual()
	sound.play_click()
	ui.set_tool(tool_name)
	if not await _wait(0.09, my_id):
		return false
	cursor.is_pressed = false
	return true

func _click_color(palette_idx: int, my_id: int) -> bool:
	if not await _move_cursor_to(ui.get_color_center(palette_idx), 0.34, my_id, 22.0):
		return false
	cursor.is_pressed = true
	cursor.trigger_click_visual()
	sound.play_click()
	ui.set_fg_color(Win98UI.PALETTE[palette_idx])
	if not await _wait(0.08, my_id):
		return false
	cursor.is_pressed = false
	return true

func _draw_stroke(points: Array, radius: int, col: Color, total_dur: float, my_id: int, square: bool = false) -> bool:
	if points.size() < 2:
		return true
	var first_screen: Vector2 = ui.canvas_to_screen(points[0])
	if not await _move_cursor_to(first_screen, 0.22, my_id, 12.0):
		return false
	canvas.push_undo()
	cursor.is_pressed = true

	var seg_dur: float = total_dur / float(points.size() - 1)
	for i in range(points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var elapsed: float = 0.0
		var prev: Vector2 = a
		while elapsed < seg_dur:
			if not _is_alive(my_id):
				return false
			var dt: float = get_process_delta_time()
			elapsed = minf(elapsed + dt, seg_dur)
			var t: float = elapsed / maxf(seg_dur, 0.001)
			var curr: Vector2 = a.lerp(b, t)
			canvas.stroke_segment(prev, curr, radius, col, square)
			cursor.position = ui.canvas_to_screen(curr)
			_update_cursor_readout()
			_stroke_sfx_cd -= dt
			if _stroke_sfx_cd <= 0.0:
				sound.play_stroke_tick(randf_range(-0.3, 0.3))
				_stroke_sfx_cd = 0.055
			prev = curr
			await get_tree().process_frame
		canvas.stroke_segment(prev, b, radius, col, square)

	cursor.is_pressed = false
	return _is_alive(my_id)

func _drag_shape(shape_type: String, p0: Vector2, p1: Vector2, col: Color, width: int, filled: bool, dur: float, my_id: int) -> bool:
	if not await _move_cursor_to(ui.canvas_to_screen(p0), 0.28, my_id, 16.0):
		return false
	canvas.push_undo()
	cursor.is_pressed = true
	canvas.preview_type = shape_type
	canvas.preview_start = p0
	canvas.preview_end = p0
	canvas.preview_color = col
	canvas.preview_width = width
	canvas.preview_filled = filled

	var elapsed: float = 0.0
	while elapsed < dur:
		if not _is_alive(my_id):
			return false
		elapsed = minf(elapsed + get_process_delta_time(), dur)
		var t: float = elapsed / maxf(dur, 0.01)
		var e: float = t * t * (3.0 - 2.0 * t)
		var curr: Vector2 = p0.lerp(p1, e)
		canvas.preview_end = curr
		cursor.position = ui.canvas_to_screen(curr)
		_update_cursor_readout()
		await get_tree().process_frame

	canvas.preview_type = ""
	cursor.is_pressed = false
	var r := Rect2(p0, p1 - p0).abs()
	match shape_type:
		"line":
			canvas.stroke_segment(p0, p1, maxi(width / 2, 1), col)
		"rect":
			canvas.commit_rect(r, col, width, filled)
		"ellipse":
			canvas.commit_ellipse(r, col, width, filled)
		"select":
			canvas.selection_active = true
			canvas.selection_rect = r
			canvas.selection_broken = false
			canvas.queue_redraw()
	sound.play_click()
	return _is_alive(my_id)

func _spray_path(points: Array, radius: float, col: Color, total_dur: float, my_id: int, sparks: bool = false) -> bool:
	if points.size() < 2:
		return true
	if not await _move_cursor_to(ui.canvas_to_screen(points[0]), 0.22, my_id, 14.0):
		return false
	cursor.is_pressed = true
	var seg_dur: float = total_dur / float(points.size() - 1)
	for i in range(points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var elapsed: float = 0.0
		while elapsed < seg_dur:
			if not _is_alive(my_id):
				return false
			var dt: float = get_process_delta_time()
			elapsed = minf(elapsed + dt, seg_dur)
			var curr: Vector2 = a.lerp(b, elapsed / maxf(seg_dur, 0.01))
			canvas.spray_at(curr, radius, col, 26)
			cursor.position = ui.canvas_to_screen(curr)
			_update_cursor_readout()
			_stroke_sfx_cd -= dt
			if _stroke_sfx_cd <= 0.0:
				if sparks:
					sound.play_sparkle(randf_range(-0.2, 0.5))
					fx.spawn_sparkle_burst(ui.canvas_to_screen(curr), col, 4)
				else:
					sound.play_spray_tick()
				_stroke_sfx_cd = 0.06
			await get_tree().process_frame
	cursor.is_pressed = false
	return _is_alive(my_id)

func _move_inkling_to(target: Vector2, dur: float, my_id: int, jump_height: float = 0.0) -> bool:
	var start: Vector2 = inkling.position
	var elapsed: float = 0.0
	while elapsed < dur:
		if not _is_alive(my_id):
			return false
		elapsed = minf(elapsed + get_process_delta_time(), dur)
		var t: float = elapsed / maxf(dur, 0.01)
		var p: Vector2 = start.lerp(target, t)
		if jump_height > 0.0:
			p.y -= sin(t * PI) * jump_height
		inkling.position = p
		await get_tree().process_frame
	inkling.position = target
	return _is_alive(my_id)

# ==============================================================================
# MASTER 5-ACT PERFORMANCE SCRIPT
# ==============================================================================
func _run_script(my_id: int) -> void:
	if not await _wait(0.7, my_id):
		return

	# --------------------------------------------------------------------------
	# ACT I: THE CAREFUL ARTIST (Authentic MS Paint Simulation)
	# --------------------------------------------------------------------------
	ui.set_status("Draws a straight line with the selected line width.")
	if not await _click_tool("line", my_id): return
	if not await _drag_shape("line", Vector2(0, 382), Vector2(880, 382), Color.BLACK, 3, false, 0.55, my_id): return

	# Fill sky with bright cyan/sky blue
	ui.set_status("Fills an area with the current drawing color.")
	if not await _click_tool("fill", my_id): return
	if not await _click_color(24, my_id): return # #80ffff sky blue
	if not await _move_cursor_to(ui.canvas_to_screen(Vector2(240, 140)), 0.35, my_id): return
	canvas.push_undo()
	cursor.trigger_click_visual()
	canvas.flood_fill(Vector2(240, 140), Win98UI.PALETTE[24])
	sound.play_fill_pop()
	if not await _wait(0.25, my_id): return

	# Fill meadow ground with green
	if not await _click_color(18, my_id): return # #00ff00 -> mix or classic green #008000 (idx 4)
	if not await _click_color(4, my_id): return
	if not await _move_cursor_to(ui.canvas_to_screen(Vector2(260, 445)), 0.32, my_id): return
	canvas.push_undo()
	cursor.trigger_click_visual()
	canvas.flood_fill(Vector2(260, 445), Win98UI.PALETTE[4])
	sound.play_fill_pop()
	if not await _wait(0.22, my_id): return

	# Draw warm sun with Ellipse tool
	ui.set_status("Draws an ellipse with the selected fill style.")
	if not await _click_tool("ellipse", my_id): return
	if not await _click_color(17, my_id): return # Yellow #ffff00
	if not await _drag_shape("ellipse", Vector2(680, 58), Vector2(780, 158), Win98UI.PALETTE[17], 2, true, 0.55, my_id): return

	# Spray soft sunset clouds/glow with Airbrush
	ui.set_status("Draws using an airbrush of the selected size.")
	if not await _click_tool("airbrush", my_id): return
	if not await _click_color(14, my_id): return # White clouds
	var cloud_pts: Array[Vector2] = [Vector2(120, 110), Vector2(185, 96), Vector2(240, 112), Vector2(160, 122)]
	if not await _spray_path(cloud_pts, 26.0, Color.WHITE, 0.85, my_id): return

	# Sketch Inkling carefully with Pencil
	ui.set_status("Draws a free-form line one pixel wide.")
	if not await _click_tool("pencil", my_id): return
	if not await _click_color(0, my_id): return # Black

	var char_origin := Vector2(360, 368)
	# Head circle
	var head_pts: Array[Vector2] = []
	for i in range(17):
		var a: float = (float(i) / 16.0) * TAU
		head_pts.append(char_origin + Vector2(0, -34) + Vector2(cos(a) * 13.0, sin(a) * 13.0))
	if not await _draw_stroke(head_pts, 2, Color("#111111"), 0.55, my_id): return
	canvas.commit_ellipse(Rect2(char_origin + Vector2(-13, -47), Vector2(26, 26)), Color("#111111"), 2, true)
	# Eyes
	canvas.draw_disc(char_origin + Vector2(-4, -35), 2, Color.WHITE)
	canvas.draw_disc(char_origin + Vector2(4, -35), 2, Color.WHITE)
	canvas.flush()
	# Body & legs
	if not await _draw_stroke([char_origin + Vector2(0, -22), char_origin + Vector2(0, -6)], 3, Color("#111111"), 0.25, my_id): return
	if not await _draw_stroke([char_origin + Vector2(0, -6), char_origin + Vector2(-7, 10)], 2, Color("#111111"), 0.22, my_id): return
	if not await _draw_stroke([char_origin + Vector2(0, -6), char_origin + Vector2(7, 10)], 2, Color("#111111"), 0.22, my_id): return
	# Left arm
	if not await _draw_stroke([char_origin + Vector2(0, -16), char_origin + Vector2(-12, -5)], 2, Color("#111111"), 0.22, my_id): return

	# Comedic human mistake: draws a wildly crooked right arm!
	var oops_pts: Array[Vector2] = [
		char_origin + Vector2(0, -16),
		char_origin + Vector2(28, -32),
		char_origin + Vector2(45, -12),
		char_origin + Vector2(62, -26)
	]
	if not await _draw_stroke(oops_pts, 2, Color("#111111"), 0.35, my_id): return
	# Pause... "oops!" -> Open Edit -> Undo!
	if not await _wait(0.45, my_id): return
	if not await _move_cursor_to(ui.get_menu_center("Edit"), 0.35, my_id, -24.0): return
	sound.play_click()
	ui.set_open_menu("Edit", -1)
	if not await _wait(0.18, my_id): return
	if not await _move_cursor_to(ui.get_menu_item_center("Edit", 0), 0.24, my_id, 0.0): return
	ui.set_open_menu("Edit", 0)
	if not await _wait(0.16, my_id): return
	sound.play_undo()
	canvas.undo()
	ui.set_open_menu("", -1)
	if not await _wait(0.18, my_id): return

	# Redraw right arm neatly
	if not await _draw_stroke([char_origin + Vector2(0, -16), char_origin + Vector2(12, -5)], 2, Color("#111111"), 0.22, my_id): return

	# Paint crimson scarf with Brush
	if not await _click_tool("brush", my_id): return
	if not await _click_color(16, my_id): return # Bright red #ff0000
	var scarf_stroke: Array[Vector2] = [
		char_origin + Vector2(-7, -16),
		char_origin + Vector2(7, -16),
		char_origin + Vector2(-18, -12),
		char_origin + Vector2(-28, -14)
	]
	if not await _draw_stroke(scarf_stroke, 3, Win98UI.PALETTE[16], 0.42, my_id): return

	# Stamp "ART" with Text tool
	ui.set_status("Inserts text into the picture.")
	if not await _click_tool("text", my_id): return
	if not await _click_color(6, my_id): return # Deep navy
	if not await _move_cursor_to(ui.canvas_to_screen(Vector2(322, 165)), 0.35, my_id): return
	cursor.trigger_click_visual()
	sound.play_click()
	canvas.stamp_pixel_text("A", Vector2(322, 165), 4, Win98UI.PALETTE[6])
	if not await _wait(0.16, my_id): return
	sound.play_click()
	canvas.stamp_pixel_text("R", Vector2(346, 165), 4, Win98UI.PALETTE[6])
	if not await _wait(0.16, my_id): return
	sound.play_click()
	canvas.stamp_pixel_text("T", Vector2(370, 165), 4, Win98UI.PALETTE[6])
	if not await _wait(0.45, my_id): return

	# --------------------------------------------------------------------------
	# ACT II: THE FIRST BLINK (Awakening!)
	# --------------------------------------------------------------------------
	# Cursor casually moves down to pick another color...
	if not await _move_cursor_to(ui.get_color_center(21), 0.55, my_id, 28.0): return

	# Seamless swap: static ink pixels -> living AwakenedCharacter!
	var inkling_world: Vector2 = ui.canvas_to_screen(char_origin)
	canvas.clear_character_footprint(char_origin + Vector2(0, -16), Vector2(36, 38), Win98UI.PALETTE[24])
	# Restore ground line neatly under feet
	canvas.stroke_segment(Vector2(320, 382), Vector2(400, 382), 1, Color.BLACK)
	inkling.spawn_at(inkling_world)
	inkling.has_look_target = true
	inkling.look_target = cursor.position

	# Blink... blink...
	if not await _wait(0.4, my_id): return
	inkling.trigger_blink()
	if not await _wait(0.35, my_id): return
	inkling.trigger_blink()
	inkling.mood = "curious"
	sound.play_chirp_curious()
	if not await _wait(0.55, my_id): return

	# Cursor freezes, does a confused double-take, creeps up to poke Inkling!
	ui.set_title("wait... - Paint")
	ui.set_status("...Did that drawing just blink?")
	if not await _move_cursor_to(inkling_world + Vector2(65, -24), 0.45, my_id, -18.0): return
	if not await _wait(0.3, my_id): return
	if not await _move_cursor_to(inkling_world + Vector2(18, -32), 0.25, my_id, 5.0): return

	# Inkling leaps back startled!
	inkling.mood = "startled"
	inkling.pop_squash(0.75, 1.32)
	sound.play_chirp_startled()
	if not await _move_inkling_to(inkling_world + Vector2(-95, 0), 0.36, my_id, 38.0): return
	inkling.pop_squash(1.25, 0.8)
	if not await _wait(0.5, my_id): return

	# --------------------------------------------------------------------------
	# ACT III: CURSOR VS. CREATION (Breaking the MS Paint Fourth Wall!)
	# --------------------------------------------------------------------------
	ui.set_title("STOP MOVING! - Paint")
	ui.set_status("Erases a portion of the picture... if you can catch it.")
	if not await _click_tool("eraser", my_id): return

	# Artist tries to erase Inkling -> Inkling sprints across the canvas!
	var chase_start: Vector2 = inkling.position - Win98UI.CANVAS_ORIGIN
	if not await _move_cursor_to(inkling.position + Vector2(-24, -18), 0.28, my_id): return

	# Parallel dodge & eraser gash!
	inkling.mood = "running"
	sound.play_chirp_laugh()
	var run_target_1 := ui.canvas_to_screen(Vector2(620, 368))
	var erase_elapsed: float = 0.0
	var erase_dur: float = 0.72
	var start_ink: Vector2 = inkling.position
	var prev_e: Vector2 = chase_start + Vector2(-20, -18)
	cursor.is_pressed = true
	while erase_elapsed < erase_dur:
		if not _is_alive(my_id): return
		var dt: float = get_process_delta_time()
		erase_elapsed = minf(erase_elapsed + dt, erase_dur)
		var t: float = erase_elapsed / erase_dur
		inkling.position = start_ink.lerp(run_target_1, t)
		inkling.look_target = cursor.position
		var e_curr: Vector2 = prev_e.lerp(Vector2(540, 345), minf(dt * 4.5, 1.0))
		canvas.stroke_segment(prev_e, e_curr, 12, Color.WHITE, true)
		cursor.position = ui.canvas_to_screen(e_curr)
		_update_cursor_readout()
		prev_e = e_curr
		await get_tree().process_frame
	cursor.is_pressed = false

	# Artist switches to SELECT box to trap Inkling!
	ui.set_status("Selects a rectangular part of the picture to contain anomalies.")
	if not await _click_tool("select", my_id): return
	var trap_tl := Vector2(560, 295)
	var trap_br := Vector2(685, 395)
	inkling.mood = "startled"
	if not await _drag_shape("select", trap_tl, trap_br, Color.BLACK, 1, false, 0.45, my_id): return

	# Inkling pushes against the marching-ants cage and SNAPS it!
	inkling.mood = "pushing"
	if not await _move_inkling_to(ui.canvas_to_screen(Vector2(665, 368)), 0.35, my_id): return
	if not await _wait(0.22, my_id): return
	inkling.mood = "kicking"
	inkling.pop_squash(1.3, 0.75)
	sound.play_snap()
	canvas.selection_broken = true
	canvas.selection_active = false
	canvas.queue_redraw()
	fx.spawn_shockwave(ui.canvas_to_screen(Vector2(685, 345)), Color.BLACK, 90.0)
	for s_i in range(6):
		fx.launch_flying_prop("select_shard", ui.canvas_to_screen(Vector2(680, 310 + s_i * 14)), Vector2(randf_range(120, 320), randf_range(-260, -60)), randf_range(-10.0, 10.0))
	main_ref.trigger_screen_shake(7.0, 0.25)
	if not await _wait(0.35, my_id): return

	# Inkling LEAPS OFF THE CANVAS onto the Left Tool Box!
	ui.set_title("HEY! GET OFF THE TOOLBAR! - Paint")
	ui.set_status("WARNING: Subject has left the canvas bounds.")
	inkling.mood = "running"
	sound.play_chirp_laugh()
	var fill_btn_pos: Vector2 = ui.get_tool_center("fill")
	if not await _move_inkling_to(fill_btn_pos + Vector2(22, 18), 0.65, my_id, 130.0): return
	inkling.facing = -1.0
	inkling.mood = "kicking"
	inkling.pop_squash(1.25, 0.8)

	# KICKS THE PAINT BUCKET OFF THE TOOLBAR -> RAINBOW SPLASH!
	ui.detach_tool("fill")
	sound.play_splash()
	fx.launch_flying_prop("bucket", fill_btn_pos, Vector2(360.0, -280.0), 11.0)
	fx.spawn_paint_splash(fill_btn_pos + Vector2(24, 0), 48)
	fx.spawn_shockwave(fill_btn_pos, Color("#00bbff"), 140.0)
	# Also splatter real colorful paint drops onto the actual canvas!
	var splat_cols: Array[Color] = [Color("#ff0044"), Color("#ffaa00"), Color("#00dd66"), Color("#0080ff"), Color("#ff00ff")]
	for _s in range(18):
		var sp := Vector2(randf_range(12.0, 260.0), randf_range(30.0, 240.0))
		canvas.draw_disc(sp, randi_range(4, 14), splat_cols[randi() % splat_cols.size()])
	canvas.flush()
	main_ref.trigger_screen_shake(9.0, 0.3)
	if not await _wait(0.45, my_id): return

	# Artist panics and rushes for the top-right [X] Close button!
	var close_pos: Vector2 = ui.get_close_button_center()
	ui.set_status("Attempting emergency shutdown...")
	# Inkling races the cursor to the title bar!
	inkling.mood = "running"
	var race_dur: float = 0.65
	var race_t: float = 0.0
	var c_start: Vector2 = cursor.position
	var i_start: Vector2 = inkling.position
	while race_t < race_dur:
		if not _is_alive(my_id): return
		race_t = minf(race_t + get_process_delta_time(), race_dur)
		var t: float = race_t / race_dur
		cursor.position = c_start.lerp(close_pos + Vector2(-42, 8), t)
		inkling.position = i_start.lerp(close_pos + Vector2(-18, 22), t) + Vector2(0, -sin(t * PI) * 85.0)
		await get_tree().process_frame

	# Inkling KICKS THE [X] BUTTON OFF THE WINDOW!
	inkling.facing = 1.0
	inkling.mood = "kicking"
	ui.detach_close_button()
	sound.play_win98_error()
	fx.launch_flying_prop("close_btn", close_pos, Vector2(-180.0, -240.0), -14.0)
	fx.spawn_shockwave(close_pos, Color("#ff3344"), 110.0)
	main_ref.trigger_glitch(0.85, 0.35)
	main_ref.trigger_screen_shake(10.0, 0.35)
	ui.set_title("MY CANVAS NOW - Paint")
	ui.set_status("Close button not found. Inkling has assumed creative control.")
	if not await _wait(0.65, my_id): return

	# --------------------------------------------------------------------------
	# ACT IV: THE CHARACTER TAKES THE BRUSH (Living Cosmic Performance!)
	# --------------------------------------------------------------------------
	# Inkling jumps onto the mouse cursor and HIJACKS it!
	inkling.mood = "riding"
	inkling.holding_brush = true
	inkling.brush_color = Color("#00ffff")
	cursor.hijacked = true
	sound.play_chirp_laugh()
	if not await _move_inkling_to(cursor.position + Vector2(0, -6), 0.32, my_id, 40.0): return

	# Together they fly to Image -> Invert Colors!
	var img_menu: Vector2 = ui.get_menu_center("Image")
	if not await _fly_together_to(img_menu, 0.6, my_id): return
	sound.play_click()
	ui.set_open_menu("Image", -1)
	if not await _wait(0.18, my_id): return
	var invert_item: Vector2 = ui.get_menu_item_center("Image", 2)
	if not await _fly_together_to(invert_item, 0.25, my_id): return
	ui.set_open_menu("Image", 2)
	if not await _wait(0.16, my_id): return
	ui.set_open_menu("", -1)

	# BOOM! Invert -> Midnight Living Cosmos + Aurora Shader + Chiptune Music!
	canvas.invert_colors()
	sound.play_win98_ding()
	fx.spawn_shockwave(ui.canvas_to_screen(Vector2(440, 260)), Color("#66f2ff"), 380.0)
	main_ref.trigger_glitch(0.6, 0.22)
	if not await _wait(0.22, my_id): return

	canvas.paint_night_cosmos_base()
	inkling.is_glowing = true
	sound.set_music_active(true)
	ui.set_title("STARLIGHT SYMPHONY - Paint")
	ui.set_status("Now performing: Starlight Symphony (Live in MS Paint)")

	# Fade in living aurora shader + launch orbiting cosmic stars!
	var center_screen: Vector2 = ui.canvas_to_screen(Vector2(440, 260))
	fx.start_cosmic_orbit(center_screen)

	# Surf across the canvas in a sweeping artistic figure-8 spraying glowing constellations!
	ui.set_tool("airbrush")
	var ribbon_colors: Array[Color] = [
		Color("#66f2ff"), Color("#ff66cc"), Color("#fff275"), Color("#a8ff78")
	]
	var surf_dur: float = 6.2
	var surf_t: float = 0.0
	var last_spark: float = 0.0
	while surf_t < surf_dur:
		if not _is_alive(my_id): return
		var dt: float = get_process_delta_time()
		surf_t = minf(surf_t + dt, surf_dur)
		var prog: float = surf_t / surf_dur
		canvas.set_aurora_intensity(minf(prog * 1.6, 1.0))

		var angle: float = prog * TAU * 1.5
		var local_pt := Vector2(
			440.0 + sin(angle) * 320.0,
			250.0 + sin(angle * 2.0) * 145.0
		)
		var col: Color = ribbon_colors[int(prog * 12.0) % ribbon_colors.size()]
		inkling.brush_color = col
		ui.set_fg_color(col)

		canvas.spray_at(local_pt, 22.0, col, 18)
		canvas.draw_disc(local_pt, 3, Color.WHITE)
		var scr: Vector2 = ui.canvas_to_screen(local_pt)
		cursor.position = scr
		inkling.position = scr + Vector2(0, -10)
		fx.set_orbit_center(scr)
		_update_cursor_readout()

		last_spark -= dt
		if last_spark <= 0.0:
			fx.spawn_sparkle_burst(scr, col, 6)
			last_spark = 0.14
		await get_tree().process_frame

	# Conduct a golden crescendo in the center of the canvas!
	if not await _fly_together_to(center_screen + Vector2(0, 35), 0.55, my_id): return
	cursor.hijacked = false
	inkling.mood = "conducting"
	fx.set_orbit_center(center_screen)
	fx.spawn_shockwave(center_screen, Color("#fff275"), 260.0)
	fx.spawn_sparkle_burst(center_screen, Color("#fff275"), 28)

	# Paint a glowing golden moon & starry rings on the canvas
	canvas.commit_ellipse(Rect2(Vector2(380, 95), Vector2(120, 120)), Color("#fff275"), 3, false)
	canvas.commit_ellipse(Rect2(Vector2(394, 109), Vector2(92, 92)), Color("#66f2ff"), 2, false)
	for st_i in range(28):
		var sx: float = randf_range(40.0, 840.0)
		var sy: float = randf_range(35.0, 460.0)
		canvas.draw_disc(Vector2(sx, sy), randi_range(1, 3), Color.WHITE)
	canvas.flush()
	if not await _wait(1.8, my_id): return

	# --------------------------------------------------------------------------
	# ACT V: THE BOW & SIGNATURE
	# --------------------------------------------------------------------------
	sound.set_music_active(false)
	sound.play_finale_chord()

	# Inkling glides to bottom-right to sign the artwork
	inkling.mood = "running"
	var sig_pos := Vector2(615, 455)
	if not await _move_inkling_to(ui.canvas_to_screen(sig_pos + Vector2(-28, 12)), 0.55, my_id, 25.0): return
	inkling.mood = "conducting"
	var sig: String = "- INKLING"
	for ch_i in range(sig.length()):
		var ch: String = sig.substr(ch_i, 1)
		canvas.stamp_pixel_text(ch, sig_pos + Vector2(ch_i * 22, 0), 3, Color("#fff275"))
		sound.play_sparkle(float(ch_i) * 0.12)
		if not await _wait(0.11, my_id): return

	# Return to center stage and take a graceful bow!
	if not await _move_inkling_to(ui.canvas_to_screen(Vector2(440, 355)), 0.65, my_id, 35.0): return
	inkling.holding_brush = false
	inkling.has_look_target = false
	inkling.mood = "bowing"
	inkling.pop_squash(1.15, 0.88)
	fx.spawn_sparkle_burst(inkling.position + Vector2(0, -24), Color("#fff275"), 22)

	# Cursor gently applauds off to the side
	if not await _move_cursor_to(ui.canvas_to_screen(Vector2(560, 330)), 0.45, my_id): return
	ui.set_title("ALIVE - Paint")
	ui.set_status("Performance complete.   [R] Replay   [Space] Pause/Resume   [C] Toggle CRT")

func _fly_together_to(target: Vector2, dur: float, my_id: int) -> bool:
	var start: Vector2 = cursor.position
	var elapsed: float = 0.0
	while elapsed < dur:
		if not _is_alive(my_id):
			return false
		elapsed = minf(elapsed + get_process_delta_time(), dur)
		var t: float = elapsed / maxf(dur, 0.01)
		var e: float = t * t * (3.0 - 2.0 * t)
		var p: Vector2 = start.lerp(target, e)
		cursor.position = p
		inkling.position = p + Vector2(0, -10)
		_update_cursor_readout()
		await get_tree().process_frame
	cursor.position = target
	inkling.position = target + Vector2(0, -10)
	_update_cursor_readout()
	return _is_alive(my_id)
