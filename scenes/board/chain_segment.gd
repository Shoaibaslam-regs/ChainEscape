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

var _from: Vector2
var _to: Vector2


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
		ChainLayer.draw_link(self, points[index], angle, index % 2 == 1, cell_size * (0.6 + 0.4 * grow), grow)
