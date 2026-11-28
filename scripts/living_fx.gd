extends Node2D
class_name LivingFX

## Meta-art visual effects rendered OVER the entire Win98 Paint window:
## paint splashes, flying detached UI icons (X button, Paint Bucket),
## broken selection lines, shockwaves, and Act IV orbiting cosmic stars.

var _particles: Array[Dictionary] = []
var _flying_props: Array[Dictionary] = []
var _shockwaves: Array[Dictionary] = []
var _orbit_stars: Array[Dictionary] = []
var _orbit_center: Vector2 = Vector2(514.0, 320.0)
var _orbit_active: bool = false
var _time: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()

func reset_fx() -> void:
	_particles.clear()
	_flying_props.clear()
	_shockwaves.clear()
	_orbit_stars.clear()
	_orbit_active = false
	queue_redraw()

func spawn_paint_splash(origin: Vector2, count: int = 36) -> void:
	var colors: Array[Color] = [
		Color("#ff0044"), Color("#ffaa00"), Color("#ffee00"),
		Color("#00dd66"), Color("#00bbff"), Color("#aa44ff"), Color("#ff44cc")
	]
	for _i in range(count):
		var a: float = _rng.randf() * TAU
		var spd: float = _rng.randf_range(90.0, 420.0)
		_particles.append({
			"pos": origin,
			"vel": Vector2(cos(a) * spd, sin(a) * spd - 90.0),
			"r": _rng.randf_range(3.0, 9.5),
			"col": colors[_rng.randi() % colors.size()],
			"life": _rng.randf_range(0.7, 1.5),
			"max_life": 1.5,
			"gravity": 520.0,
			"star": false
		})

func spawn_sparkle_burst(origin: Vector2, col: Color, count: int = 16) -> void:
	for _i in range(count):
		var a: float = _rng.randf() * TAU
		var spd: float = _rng.randf_range(40.0, 190.0)
		_particles.append({
			"pos": origin,
			"vel": Vector2(cos(a) * spd, sin(a) * spd),
			"r": _rng.randf_range(2.5, 6.0),
			"col": col,
			"life": _rng.randf_range(0.5, 1.1),
			"max_life": 1.1,
			"gravity": 20.0,
			"star": true
		})

func spawn_shockwave(origin: Vector2, col: Color = Color.WHITE, max_r: float = 160.0) -> void:
	_shockwaves.append({
		"pos": origin,
		"r": 8.0,
		"max_r": max_r,
		"col": col,
		"life": 0.45,
		"max_life": 0.45
	})

func launch_flying_prop(kind: String, origin: Vector2, vel: Vector2, spin: float) -> void:
	_flying_props.append({
		"kind": kind, # "close_btn", "bucket", "select_shard"
		"pos": origin,
		"vel": vel,
		"rot": 0.0,
		"spin": spin,
		"life": 3.0
	})

func start_cosmic_orbit(center: Vector2) -> void:
	_orbit_center = center
	_orbit_active = true
	_orbit_stars.clear()
	var cols: Array[Color] = [
		Color("#fff275"), Color("#66f2ff"), Color("#ff66cc"),
		Color("#a8ff78"), Color("#ffffff")
	]
	for i in range(26):
		_orbit_stars.append({
			"angle": (float(i) / 26.0) * TAU,
			"radius": _rng.randf_range(58.0, 210.0),
			"speed": _rng.randf_range(0.7, 1.9) * (1.0 if i % 2 == 0 else -1.0),
			"size": _rng.randf_range(3.0, 7.5),
			"col": cols[i % cols.size()],
			"ellip": _rng.randf_range(0.55, 1.0)
		})

func set_orbit_center(center: Vector2) -> void:
	_orbit_center = center

func _process(delta: float) -> void:
	_time += delta

	var i: int = _particles.size() - 1
	while i >= 0:
		var p: Dictionary = _particles[i]
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			_particles.remove_at(i)
		else:
			var vel: Vector2 = p["vel"]
			vel.y += float(p["gravity"]) * delta
			p["vel"] = vel
			p["pos"] = Vector2(p["pos"]) + vel * delta
		i -= 1

	var j: int = _flying_props.size() - 1
	while j >= 0:
		var fp: Dictionary = _flying_props[j]
		fp["life"] = float(fp["life"]) - delta
		if float(fp["life"]) <= 0.0:
			_flying_props.remove_at(j)
		else:
			var fvel: Vector2 = fp["vel"]
			fvel.y += 780.0 * delta
			fp["vel"] = fvel
			fp["pos"] = Vector2(fp["pos"]) + fvel * delta
			fp["rot"] = float(fp["rot"]) + float(fp["spin"]) * delta
		j -= 1

	var k: int = _shockwaves.size() - 1
	while k >= 0:
		var sw: Dictionary = _shockwaves[k]
		sw["life"] = float(sw["life"]) - delta
		if float(sw["life"]) <= 0.0:
			_shockwaves.remove_at(k)
		else:
			var prog: float = 1.0 - float(sw["life"]) / float(sw["max_life"])
			sw["r"] = lerpf(8.0, float(sw["max_r"]), prog)
		k -= 1

	if _orbit_active:
		for st in _orbit_stars:
			st["angle"] = float(st["angle"]) + float(st["speed"]) * delta

	queue_redraw()

func _draw() -> void:
	# Orbiting cosmic stars & geometric halos
	if _orbit_active:
		var pulse: float = 1.0 + 0.06 * sin(_time * 6.0)
		draw_arc(_orbit_center, 115.0 * pulse, 0.0, TAU, 48, Color(0.4, 0.9, 1.0, 0.28), 1.5)
		draw_arc(_orbit_center, 175.0 / pulse, 0.0, TAU, 56, Color(1.0, 0.5, 0.85, 0.22), 1.2)
		for st in _orbit_stars:
			var a: float = float(st["angle"])
			var rad: float = float(st["radius"])
			var ellip: float = float(st["ellip"])
			var pos := _orbit_center + Vector2(cos(a) * rad, sin(a) * rad * ellip)
			var sz: float = float(st["size"]) * (0.75 + 0.35 * sin(_time * 8.0 + a))
			_draw_four_star(pos, sz, st["col"])

	# Shockwaves
	for sw in _shockwaves:
		var alpha: float = clampf(float(sw["life"]) / float(sw["max_life"]), 0.0, 1.0)
		var col: Color = sw["col"]
		col.a = alpha * 0.85
		draw_arc(sw["pos"], float(sw["r"]), 0.0, TAU, 36, col, 3.0 * alpha + 1.0)

	# Particles
	for p in _particles:
		var alpha: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var col: Color = p["col"]
		col.a = alpha
		if bool(p["star"]):
			_draw_four_star(p["pos"], float(p["r"]), col)
		else:
			draw_circle(p["pos"], float(p["r"]) * alpha, col)

	# Flying UI props
	for fp in _flying_props:
		draw_set_transform(fp["pos"], float(fp["rot"]), Vector2.ONE)
		var kind: String = fp["kind"]
		if kind == "close_btn":
			var r := Rect2(Vector2(-9, -8), Vector2(18, 16))
			draw_rect(r, Color("#c0c0c0"))
			draw_rect(r, Color("#404040"), false, 1.5)
			draw_line(Vector2(-4, -4), Vector2(4, 4), Color.BLACK, 2.0)
			draw_line(Vector2(4, -4), Vector2(-4, 4), Color.BLACK, 2.0)
		elif kind == "bucket":
			draw_colored_polygon(PackedVector2Array([Vector2(-8, 0), Vector2(0, -10), Vector2(9, -1), Vector2(1, 9)]), Color("#e4e4e4"))
			draw_polyline(PackedVector2Array([Vector2(-8, 0), Vector2(0, -10), Vector2(9, -1), Vector2(1, 9), Vector2(-8, 0)]), Color.BLACK, 1.6)
			draw_circle(Vector2(-8, 4), 4.5, Color("#00aaff"))
		elif kind == "select_shard":
			draw_line(Vector2(-12, 0), Vector2(12, 0), Color.BLACK, 2.0)
			draw_line(Vector2(-4, 0), Vector2(4, 0), Color.WHITE, 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_four_star(center: Vector2, sz: float, col: Color) -> void:
	var pts := PackedVector2Array([
		center + Vector2(0, -sz),
		center + Vector2(sz * 0.28, -sz * 0.28),
		center + Vector2(sz, 0),
		center + Vector2(sz * 0.28, sz * 0.28),
		center + Vector2(0, sz),
		center + Vector2(-sz * 0.28, sz * 0.28),
		center + Vector2(-sz, 0),
		center + Vector2(-sz * 0.28, -sz * 0.28)
	])
	draw_colored_polygon(pts, col)
