class_name PaperConfetti
extends Control
## Cut-paper confetti for a Shop purchase: two cannons shoot from the bottom
## corners, a soft shower falls from the top, and the paper flutters down
## (squares, curly strips, dots and small triangles; the back of the paper is
## a little darker). Takes no touches and only runs while paper is in the air.

## Sizes and speeds are made for a 1558-high screen and scale with ours.
const DESIGN_HEIGHT := 1558.0
const GRAVITY := 1500.0
const DRAG := 1.5
## Paper held by the air: the slowest a piece falls once it turns down.
const FALL_SPEED := 230.0
const LIFE_SECONDS := 4.6
const GOLD: Array[Color] = [Color("FFD36B"), Color("E8B04A"), Color("FFF3D6")]

var _pieces: Array[Dictionary] = []
var _colors: Array[Color] = []
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## The whole show: [param tint] colours the paper beside the gold.
## [param delay] waits for the card to open first.
func celebrate(tint: Array[Color], delay: float = 0.2) -> void:
	_rng.randomize()
	_colors = GOLD.duplicate()
	_colors.append_array(tint)
	var show := create_tween()
	show.tween_interval(delay)
	show.tween_callback(func() -> void: _cannon(Vector2(-10.0, size.y * 0.93), deg_to_rad(-62.0), 95))
	show.tween_interval(0.1)
	show.tween_callback(func() -> void: _cannon(Vector2(size.x + 10.0, size.y * 0.93), deg_to_rad(-118.0), 95))
	show.tween_interval(0.17)
	show.tween_callback(func() -> void: _shower(70))
	FramePacer.wake(delay + LIFE_SECONDS + 0.3)


func clear() -> void:
	_pieces.clear()
	set_process(false)
	queue_redraw()


func is_flying() -> bool:
	return not _pieces.is_empty()


func _unit() -> float:
	return maxf(size.y, 1.0) / DESIGN_HEIGHT


func _piece(at: Vector2, velocity: Vector2, index: int) -> Dictionary:
	var unit := _unit()
	var kind := _rng.randi() % 10   # 0-4 squares, 5-7 strips, 8 dots, 9 triangles
	var piece_size := Vector2(_rng.randf_range(12, 20), _rng.randf_range(8, 13))
	if kind >= 5 and kind <= 7:
		piece_size = Vector2(_rng.randf_range(34, 58), _rng.randf_range(5, 7))
	elif kind == 8:
		piece_size = Vector2.ONE * _rng.randf_range(7, 10)
	return {
		"pos": at, "vel": velocity, "kind": kind, "size": piece_size * unit,
		"angle": _rng.randf_range(0, TAU), "spin": _rng.randf_range(-7, 7),
		"flip": _rng.randf_range(0, TAU), "flip_speed": _rng.randf_range(5, 11),
		"sway": _rng.randf_range(0, TAU), "sway_speed": _rng.randf_range(2.0, 3.6),
		"sway_amp": _rng.randf_range(40, 90) * unit,
		"color": _colors[index % _colors.size()], "age": 0.0, "life": _rng.randf_range(3.0, 3.8),
	}


func _cannon(at: Vector2, aim: float, count: int) -> void:
	var unit := _unit()
	for index: int in count:
		var velocity := Vector2.from_angle(aim + _rng.randf_range(-0.28, 0.28)) * _rng.randf_range(2300.0, 3500.0) * unit
		_pieces.append(_piece(at, velocity, index))
	set_process(true)


func _shower(count: int) -> void:
	var unit := _unit()
	for index: int in count:
		var piece := _piece(Vector2(_rng.randf_range(0, size.x), _rng.randf_range(-260, -20) * unit), Vector2(0, _rng.randf_range(120, 230) * unit), index)
		piece["spin"] = _rng.randf_range(-5, 5)
		piece["life"] = _rng.randf_range(4.0, 4.6)
		_pieces.append(piece)
	set_process(true)


func _process(delta: float) -> void:
	var unit := _unit()
	for piece: Dictionary in _pieces:
		var velocity: Vector2 = piece["vel"]
		velocity *= 1.0 - DRAG * delta
		velocity.y += GRAVITY * unit * delta
		if velocity.y > FALL_SPEED * unit:
			velocity.y = lerpf(velocity.y, FALL_SPEED * unit, 1.0 - exp(-8.0 * delta))
		piece["vel"] = velocity
		piece["sway"] = float(piece["sway"]) + float(piece["sway_speed"]) * delta
		var drift := cos(float(piece["sway"])) * float(piece["sway_amp"]) * delta if velocity.y > 0.0 else 0.0
		piece["pos"] = (piece["pos"] as Vector2) + velocity * delta + Vector2(drift, 0.0)
		piece["angle"] = float(piece["angle"]) + float(piece["spin"]) * delta
		piece["flip"] = float(piece["flip"]) + float(piece["flip_speed"]) * delta
		piece["age"] = float(piece["age"]) + delta
	var bottom := size.y + 60.0 * unit
	_pieces = _pieces.filter(func(piece: Dictionary) -> bool: return float(piece["age"]) < float(piece["life"]) and (piece["pos"] as Vector2).y < bottom)
	if _pieces.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	for piece: Dictionary in _pieces:
		var fade := clampf((float(piece["life"]) - float(piece["age"])) / 0.6, 0.0, 1.0)
		var face := cos(float(piece["flip"]))
		var color: Color = piece["color"]
		if face < 0.0:
			color = color.darkened(0.25)
		color.a = fade
		var piece_size: Vector2 = piece["size"]
		var kind: int = piece["kind"]
		draw_set_transform(piece["pos"], piece["angle"], Vector2(1.0, maxf(absf(face), 0.15)))
		if kind <= 4:
			draw_rect(Rect2(-piece_size * 0.5, piece_size), color)
		elif kind <= 7:
			var points := PackedVector2Array()
			for step: int in 9:
				points.append(Vector2(-piece_size.x * 0.5 + piece_size.x * step / 8.0, sin(step * 0.9 + float(piece["flip"]) * 0.5) * piece_size.y * 0.8))
			draw_polyline(points, color, piece_size.y, true)
		elif kind == 8:
			draw_circle(Vector2.ZERO, piece_size.x * 0.5, color)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(0, -piece_size.y * 0.7), Vector2(piece_size.x * 0.5, piece_size.y * 0.5), Vector2(-piece_size.x * 0.5, piece_size.y * 0.5)]), color)
	draw_set_transform(Vector2.ZERO)
