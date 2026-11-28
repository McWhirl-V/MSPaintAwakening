extends Node2D

## Root orchestrator for "untitled - Paint (Awakening)".
## Builds the layered Win98 Paint window, pixel canvas, awakened character,
## meta-art FX, ghost cursor, procedural sound, and CRT/glitch post-process.
##
## Hotkeys:
##   R     -> Replay performance from the beginning
##   Space -> Pause / Resume performance
##   C     -> Toggle subtle Win98 CRT monitor filter

var ui: Win98UI
var canvas: CanvasEngine
var inkling: AwakenedCharacter
var fx: LivingFX
var menu_overlay: MenuOverlay
var cursor: GhostCursor
var sound: SoundEngine
var director: Director

var _crt_layer: CanvasLayer
var _crt_rect: ColorRect
var _crt_mat: ShaderMaterial
var _crt_enabled: bool = true

var _shake_strength: float = 0.0
var _shake_time: float = 0.0
var _glitch_strength: float = 0.0
var _glitch_time: float = 0.0
var _is_paused: bool = false

func _ready() -> void:
	# Hide OS cursor during the pure automated performance for clean recording
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)

	# 1. Win98 Paint Chrome
	ui = Win98UI.new()
	ui.z_index = 0
	add_child(ui)

	# 2. Pixel-Level Canvas Engine positioned inside the workspace
	canvas = CanvasEngine.new()
	canvas.position = Win98UI.CANVAS_ORIGIN
	canvas.z_index = 1
	add_child(canvas)

	# 3. Awakened Character ("Inkling")
	inkling = AwakenedCharacter.new()
	inkling.z_index = 3
	add_child(inkling)

	# 4. Meta-Art FX Layer (splashes, flying X button/bucket, cosmic orbits)
	fx = LivingFX.new()
	fx.z_index = 4
	add_child(fx)

	# 5. Dropdown Menu Overlay (always above canvas, character & FX)
	menu_overlay = MenuOverlay.new()
	menu_overlay.ui = ui
	menu_overlay.z_index = 6
	ui.menu_overlay = menu_overlay
	add_child(menu_overlay)

	# 6. Simulated Ghost Cursor (always on top)
	cursor = GhostCursor.new()
	cursor.z_index = 8
	add_child(cursor)

	# 6. Procedural Retro Audio Synthesizer
	sound = SoundEngine.new()
	add_child(sound)

	# 7. Fullscreen subtle Win98 CRT & Glitch Shader Layer
	_crt_layer = CanvasLayer.new()
	_crt_layer.layer = 10
	_crt_rect = ColorRect.new()
	_crt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crt_mat = ShaderMaterial.new()
	_crt_mat.shader = load("res://shaders/crt_retro.gdshader")
	_crt_mat.set_shader_parameter("crt_strength", 0.22)
	_crt_mat.set_shader_parameter("glitch_amount", 0.0)
	_crt_rect.material = _crt_mat
	_crt_layer.add_child(_crt_rect)
	add_child(_crt_layer)

	# 8. Director (5-Act Choreography)
	director = Director.new()
	add_child(director)
	director.setup(self, ui, canvas, cursor, inkling, fx, sound)
	director.start_performance()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R:
				_is_paused = false
				Engine.time_scale = 1.0
				director.start_performance()
			KEY_SPACE:
				_is_paused = not _is_paused
				Engine.time_scale = 0.0 if _is_paused else 1.0
			KEY_C:
				_crt_enabled = not _crt_enabled
				_crt_mat.set_shader_parameter("crt_strength", 0.22 if _crt_enabled else 0.0)
			KEY_ESCAPE:
				Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func trigger_screen_shake(strength: float, duration: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_time = maxf(_shake_time, duration)

func trigger_glitch(amount: float, duration: float) -> void:
	_glitch_strength = maxf(_glitch_strength, amount)
	_glitch_time = maxf(_glitch_time, duration)

func _process(delta: float) -> void:
	if _crt_mat != null:
		_crt_mat.set_shader_parameter("time_sec", Time.get_ticks_msec() * 0.001)

	if _shake_time > 0.0:
		_shake_time = maxf(_shake_time - delta, 0.0)
		var off := Vector2(randf_range(-_shake_strength, _shake_strength), randf_range(-_shake_strength, _shake_strength))
		ui.ui_shake_offset = off
		canvas.position = Win98UI.CANVAS_ORIGIN + off
		ui.queue_redraw()
		menu_overlay.queue_redraw()
		if _shake_time <= 0.0:
			_shake_strength = 0.0
			ui.ui_shake_offset = Vector2.ZERO
			canvas.position = Win98UI.CANVAS_ORIGIN
			ui.queue_redraw()
			menu_overlay.queue_redraw()

	if _glitch_time > 0.0:
		_glitch_time = maxf(_glitch_time - delta, 0.0)
		_crt_mat.set_shader_parameter("glitch_amount", _glitch_strength)
		if _glitch_time <= 0.0:
			_glitch_strength = 0.0
			_crt_mat.set_shader_parameter("glitch_amount", 0.0)
