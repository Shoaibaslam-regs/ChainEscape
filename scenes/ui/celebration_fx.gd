class_name CelebrationFx
extends Control
## Level complete effects, drawn in one layer (takes no touches):
##   rays     soft gold rays slowly turning behind [member focus];
##   burst()  confetti flying out from a point, then tumbling down;
##   sparkle() a quick ring of light (a star landing).
## Only processes while something moves; the rays alone turn slowly.

const RAY_COUNT := 14
const RAY_SPEED := 0.12
const CONFETTI_COLORS: Array[Color] = [Color("FFF0BF"), Color("E8B04A"), Color("F5D79A"), Color("45C2B1"), Color("FFFFFF")]
const GRAVITY := 900.0
const SPARKLE_SECONDS := 0.5

## Where the rays meet (local coordinates).
var focus: Vector2 = Vector2.ZERO
## 0..1 strength of the rays (fades in on open).
var rays: float = 0.0:
	set(value):
		rays = value
		queue_redraw()

var confetti_colors: Array[Color] = CONFETTI_COLORS

var _ray_angle: float = 0.0
## Each: {pos, vel, spin, angle, color, size, life}
var _confetti: Array[Dictionary] = []
## Each: {pos, age}
var _sparkles: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func burst(at: Vector2, count: int = 70, power: float = 900.0) -> void:
	_rng.randomize()
	for index: int in count:
		var angle := _rng.randf_range(-PI, 0.0) + _rng.randf_range(-0.35, 0.35)
		var speed := _rng.randf_range(0.35, 1.0) * power
		_confetti.append({
			"pos": at,
			"vel": Vector2.from_angle(angle) * speed,
			"spin": _rng.randf_range(-9.0, 9.0),
			"angle": _rng.randf_range(0.0, TAU),
			"color": confetti_colors[index % confetti_colors.size()],
			"size": Vector2(_rng.randf_range(8.0, 16.0), _rng.randf_range(4.0, 8.0)),
			"life": _rng.randf_range(1.3, 2.0),
		})


func sparkle(at: Vector2) -> void:
	_sparkles.append({"pos": at, "age": 0.0})


func clear() -> void:
	_confetti.clear()
	_sparkles.clear()
	rays = 0.0


func is_bursting() -> bool:
	return not _confetti.is_empty()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_ray_angle = fmod(_ray_angle + RAY_SPEED * delta, TAU)
	for piece: Dictionary in _confetti:
		piece["vel"] = (piece["vel"] as Vector2) * (1.0 - 1.6 * delta) + Vector2(0, GRAVITY * delta)
		piece["pos"] = (piece["pos"] as Vector2) + (piece["vel"] as Vector2) * delta
		piece["angle"] = float(piece["angle"]) + float(piece["spin"]) * delta
		piece["life"] = float(piece["life"]) - delta
	_confetti = _confetti.filter(func(piece: Dictionary) -> bool: return float(piece["life"]) > 0.0)
	for spark: Dictionary in _sparkles:
		spark["age"] = float(spark["age"]) + delta
	_sparkles = _sparkles.filter(func(spark: Dictionary) -> bool: return float(spark["age"]) < SPARKLE_SECONDS)
	if rays > 0.0 or not _confetti.is_empty() or not _sparkles.is_empty():
		queue_redraw()


func _draw() -> void:
	if rays > 0.0:
		var reach := size.length()
		for index: int in RAY_COUNT:
			var angle := _ray_angle + TAU * index / RAY_COUNT
			var half := TAU / RAY_COUNT * 0.22
			var points := PackedVector2Array([focus, focus + Vector2.from_angle(angle - half) * reach, focus + Vector2.from_angle(angle + half) * reach])
			var colors := PackedColorArray([Color(Palette.GOLD, 0.16 * rays), Color(Palette.GOLD, 0.0), Color(Palette.GOLD, 0.0)])
			draw_polygon(points, colors)
		Stamp.draw_disc(self, focus, 150.0, Color(Palette.GOLD, 0.06 * rays))
	for spark: Dictionary in _sparkles:
		var t := float(spark["age"]) / SPARKLE_SECONDS
		var center: Vector2 = spark["pos"]
		draw_arc(center, lerpf(20.0, 90.0, t), 0.0, TAU, 32, Color(Palette.GOLD_LIGHT, 1.0 - t), lerpf(8.0, 1.0, t), true)
		for ray: int in 8:
			var direction := Vector2.from_angle(TAU * ray / 8.0)
			draw_line(center + direction * lerpf(30.0, 70.0, t), center + direction * lerpf(44.0, 100.0, t), Color(Color.WHITE, 1.0 - t), 3.0, true)
	for piece: Dictionary in _confetti:
		var fade := clampf(float(piece["life"]) / 0.4, 0.0, 1.0)
		var color: Color = piece["color"]
		var piece_size: Vector2 = piece["size"]
		draw_set_transform(piece["pos"], piece["angle"], Vector2(1.0, absf(cos(float(piece["angle"]) * 1.7)) * 0.8 + 0.2))
		draw_rect(Rect2(-piece_size * 0.5, piece_size), Color(color, fade))
	draw_set_transform(Vector2.ZERO)
