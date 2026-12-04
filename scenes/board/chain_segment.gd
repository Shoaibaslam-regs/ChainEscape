class_name ChainSegment
extends Node2D
## One chain between a locked arrow and its key, drawn link by link. Its
## drawing is cached by the engine until the chain is removed or resized.

var cell_size: float = 64.0:
	set(value):
		if is_equal_approx(value, cell_size):
			return
		cell_size = value
		queue_redraw()

## 0..1: how much of the chain is forged, from the lock end (level start).
var reveal: float = 1.0:
	set(value):
		value = clampf(value, 0.0, 1.0)
		if is_equal_approx(value, reveal):
			return
		reveal = value
		queue_redraw()

var metal := PackedColorArray():
	set(value):
		metal = value
		queue_redraw()

var _from: Vector2
var _to: Vector2


## Revealed (hidden links): the chain forges out of its lock.
func play_forge(seconds: float = 0.28) -> void:
	reveal = 0.0
	create_tween().tween_property(self, "reveal", 1.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Hidden again: fades away, then frees itself.
func play_fade_out(seconds: float = 0.3) -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, seconds)
	tween.tween_callback(queue_free)


## This chain blocked an arrow's flight: it flashes red and shakes across
## its length.
func play_blocking() -> void:
	var across := (_to - _from).normalized().orthogonal() * cell_size * 0.06
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color(1.7, 0.55, 0.45), 0.06)
	for offset: Vector2 in [across, -across, across * 0.5, Vector2.ZERO]:
		tween.tween_property(self, "position", offset, 0.05)
	tween.tween_property(self, "modulate", Color.WHITE, 0.25)


func setup(segment: PackedVector2Array, p_cell_size: float) -> void:
	_from = segment[0]
	_to = segment[1]
	cell_size = p_cell_size
	queue_redraw()


func _draw() -> void:
	var angle := _from.angle_to_point(_to)
	var points := ChainLayer.link_positions(_from, _to, cell_size)
	if reveal <= 0.0:
		return
	# While forging, links appear one by one; the newest one swells in.
	var shown := points.size() * reveal
	for index: int in points.size():
		if index >= ceili(shown):
			break
		var grow := clampf(shown - index, 0.0, 1.0)
		ChainLayer.draw_link(self, points[index], angle, index % 2 == 1, cell_size * (0.6 + 0.4 * grow), grow, metal)
	# While forging, a golden spark rides the growing tip.
	if reveal < 1.0:
		var tip := points[clampi(ceili(shown) - 1, 0, points.size() - 1)]
		Stamp.draw_disc(self, tip, cell_size * 0.13, Color(Palette.GOLD, 0.3))
		Stamp.draw_disc(self, tip, cell_size * 0.05, Color(Palette.GOLD_LIGHT, 0.9))
