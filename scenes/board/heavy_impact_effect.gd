class_name HeavyImpactEffect
extends Node2D
## The heavy arrow pushes off: a low shockwave ring spreads from its cell
## and stone chips (the design's stone dust colours) kick out and fall.
## Purely visual; frees itself when done.

const SECONDS := 0.7
const CHIPS := 9
const CHIP_COLORS: Array[Color] = [Color("8E969E"), Color("BBA080"), Color("D0D3D1"), Color("66503B")]

var _cell_size: float = 64.0
var _progress: float = 0.0:
	set(value):
		_progress = value
		queue_redraw()
var _chips: Array[Vector3] = []


func setup(cell_size: float) -> void:
	_cell_size = cell_size
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for index: int in CHIPS:
		# Angle (mostly sideways and up), speed, size.
		var angle := lerpf(-PI, 0.0, (index + rng.randf()) / CHIPS)
		_chips.append(Vector3(angle, rng.randf_range(0.5, 1.0), rng.randf_range(0.04, 0.08)))


func _ready() -> void:
	var tween := create_tween()
	tween.tween_property(self, "_progress", 1.0, SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(queue_free)


func _draw() -> void:
	var t := _progress
	var ring := 1.0 - t
	draw_set_transform(Vector2(0, _cell_size * 0.22), 0.0, Vector2(1.0, 0.35))
	draw_arc(Vector2.ZERO, _cell_size * lerpf(0.25, 0.95, t), 0.0, TAU, 40, Color(CHIP_COLORS[2], 0.55 * ring), maxf(_cell_size * 0.05 * ring, 1.0), true)
	draw_set_transform(Vector2.ZERO)
	for index: int in _chips.size():
		var chip := _chips[index]
		var reach := chip.y * _cell_size * 0.7 * t
		var at := Vector2(cos(chip.x), sin(chip.x)) * reach + Vector2(0, _cell_size * (0.2 + 0.9 * t * t))
		var side := chip.z * _cell_size * (1.0 - 0.4 * t)
		var color: Color = CHIP_COLORS[index % CHIP_COLORS.size()]
		var points := PackedVector2Array([at + Vector2(0, -side), at + Vector2(side, 0), at + Vector2(0, side * 0.8), at + Vector2(-side, 0)])
		draw_colored_polygon(points, Color(color, 1.0 - t))
