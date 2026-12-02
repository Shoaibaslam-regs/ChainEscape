class_name HintGlow
extends Node2D
## A pulsing gold halo around the arrow a hint points at. Lives on the
## BoardView in board coordinates; fades away after a few pulses.
##
## Entrance (like a twist's, but its own): a spark of light leaves the hint
## bulb, curves across the board on a sparkling white-gold trail, and
## blooms into the halo around the arrow.

const PULSES := 3
const PULSE_SECONDS := 0.9

var _cell_size: float = 100.0
var _phase: float = 0.0:
	set(value):
		_phase = value
		queue_redraw()
var _tween: Tween
var _target_id: int = -1
const TRAVEL_SECONDS := 0.5
const BLOOM_SECONDS := 0.35
const TRAIL_LENGTH := 10
## The travelling spark, relative to the halo's centre; trail behind it.
var _spark: Vector2 = Vector2.ZERO
var _trail: Array[Vector2] = []
var _travelling: bool = false
## 0..1 as the spark opens into the halo.
var _bloom: float = 1.0:
	set(value):
		_bloom = value
		queue_redraw()


func _init() -> void:
	hide()


## [param from]: where the light comes from (the hint bulb, in board
## coordinates); without it the halo simply appears.
func show_at(center: Vector2, cell_size: float, arrow_id: int, from: Variant = null) -> void:
	stop()
	position = center
	_cell_size = cell_size
	_target_id = arrow_id
	modulate.a = 1.0
	_phase = 0.0
	_trail.clear()
	show()
	_tween = create_tween()
	if from is Vector2:
		var start: Vector2 = from - center
		var bend := Vector2(start.x * 0.15, start.y * 0.55) + Vector2(-start.y, start.x).normalized() * cell_size * 1.2
		_travelling = true
		_bloom = 0.0
		_tween.tween_method(_travel.bind(start, bend), 0.0, 1.0, TRAVEL_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tween.tween_callback(func() -> void:
			_travelling = false
			_trail.clear())
		_tween.tween_property(self, "_bloom", 1.0, BLOOM_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_bloom = 1.0
	_tween.tween_property(self, "_phase", float(PULSES), PULSE_SECONDS * PULSES).from(0.0)
	_tween.tween_property(self, "modulate:a", 0.0, 0.3)
	_tween.tween_callback(stop)


func _travel(t: float, start: Vector2, bend: Vector2) -> void:
	_spark = start.lerp(bend, t).lerp(bend.lerp(Vector2.ZERO, t), t)
	_trail.push_front(_spark)
	if _trail.size() > TRAIL_LENGTH:
		_trail.pop_back()
	queue_redraw()


func is_travelling() -> bool:
	return _travelling


func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_target_id = -1
	_travelling = false
	_trail.clear()
	hide()


func get_target_id() -> int:
	return _target_id if visible else -1


func _draw() -> void:
	if _travelling:
		_draw_spark()
		return
	var t := fmod(_phase, 1.0)
	var base := _cell_size * 0.42 * (0.25 + 0.75 * _bloom)
	if _bloom < 1.0:
		# The spark opening: a bright core that fades as the halo grows.
		Stamp.draw_disc(self, Vector2.ZERO, _cell_size * 0.16 * (1.0 - _bloom) + 2.0, Color(1, 1, 1, 1.0 - _bloom))
	# A soft steady glow plus a ring that expands and fades each pulse.
	Stamp.draw_disc(self, Vector2.ZERO, base, Color(Palette.GOLD, 0.16))
	draw_arc(Vector2.ZERO, base, 0.0, TAU, 48, Color(Palette.GOLD_LIGHT, 0.9), maxf(_cell_size * 0.04, 2.0), true)
	draw_arc(Vector2.ZERO, base * (1.0 + 0.6 * t), 0.0, TAU, 48, Color(Palette.GOLD, 0.7 * (1.0 - t)), maxf(_cell_size * 0.05, 2.0), true)


## The travelling light: a white-gold spark with twinkling dots behind it.
func _draw_spark() -> void:
	for index: int in range(1, _trail.size()):
		var fade := 1.0 - float(index) / _trail.size()
		draw_line(_trail[index - 1], _trail[index], Color(Palette.GOLD_LIGHT, 0.45 * fade), _cell_size * 0.08 * fade + 1.0, true)
		if index % 2 == 0:
			Stamp.draw_disc(self, _trail[index] + Vector2(0, _cell_size * 0.08 * fade).rotated(index * 2.1), _cell_size * 0.03 * fade + 1.0, Color(1, 1, 1, 0.9 * fade))
	Stamp.draw_disc(self, _spark, _cell_size * 0.2, Color(Palette.GOLD, 0.25))
	Stamp.draw_disc(self, _spark, _cell_size * 0.1, Color(Palette.GOLD_LIGHT, 0.9))
	Stamp.draw_disc(self, _spark, _cell_size * 0.05, Color.WHITE)
	for ray: int in 4:
		var direction := Vector2.from_angle(PI * 0.25 + ray * PI * 0.5)
		draw_line(_spark - direction * _cell_size * 0.18, _spark + direction * _cell_size * 0.18, Color(1, 1, 1, 0.6), 1.5, true)
