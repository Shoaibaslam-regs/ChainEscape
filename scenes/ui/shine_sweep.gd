class_name ShineSweep
extends Control
## A soft diagonal band of light that sweeps across its parent now and
## then (the Play button). The band is cut to the parent's round corners, so
## it never shows past them.

const BAND_WIDTH := 90.0
const SLANT := 60.0
const SWEEP_SECONDS := 0.9
const PAUSE_SECONDS := 4.0
const COLOR := Color(1, 1, 1, 0.28)

var _x: float = -200.0:
	set(value):
		_x = value
		queue_redraw()
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## [param first_delay]: seconds before the first sweep (later ones wait
## [constant PAUSE_SECONDS]).
func start(first_delay: float = 1.2) -> void:
	stop()
	_tween = create_tween()
	_tween.tween_interval(first_delay)
	_tween.tween_callback(_loop)


func _loop() -> void:
	_tween = create_tween().set_loops()
	_tween.tween_callback(func() -> void: _x = -BAND_WIDTH - SLANT)
	_tween.tween_property(self, "_x", size.x + BAND_WIDTH, SWEEP_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_interval(PAUSE_SECONDS)


func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_x = -1000.0


func is_running() -> bool:
	return _tween != null and _tween.is_valid()


## The parent's corner radius.
func _corner() -> float:
	var card := get_parent() as GradientCard
	if card != null:
		return card.radius
	var button := get_parent() as Button
	var box := button.get_theme_stylebox("normal") as StyleBoxFlat if button != null else null
	return float(box.corner_radius_top_left) if box != null else 0.0


## This control's box with round corners.
func _shape() -> PackedVector2Array:
	var radius := minf(_corner(), minf(size.x, size.y) * 0.5)
	if radius < 1.0:
		return PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
	var points := PackedVector2Array()
	var centers: Array[Vector2] = [Vector2(radius, radius), Vector2(size.x - radius, radius), size - Vector2(radius, radius), Vector2(radius, size.y - radius)]
	for corner: int in 4:
		for step: int in 9:
			points.append(centers[corner] + Vector2.from_angle(PI + (corner + step / 8.0) * PI * 0.5) * radius)
	return points


func _draw() -> void:
	if _x < -BAND_WIDTH * 4.0 or size.x < 1.0 or size.y < 1.0:
		return
	var h := size.y
	var half := BAND_WIDTH * 0.5
	var shape := _shape()
	# Three strips: rising, full, fading. Each corner point left after the cut
	# takes the band's strength where it is.
	for from: float in [-half, 0.0, half]:
		var strip := PackedVector2Array([Vector2(_x + SLANT + from, 0), Vector2(_x + SLANT + from + half, 0), Vector2(_x + from + half, h), Vector2(_x + from, h)])
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(strip, shape):
			var colors := PackedColorArray()
			for point: Vector2 in piece:
				var across := point.x - _x - SLANT * (1.0 - point.y / h)
				var past := maxf(-across, across - half)
				colors.append(Color(COLOR, COLOR.a * clampf(1.0 - past / half, 0.0, 1.0)))
			draw_polygon(piece, colors)
