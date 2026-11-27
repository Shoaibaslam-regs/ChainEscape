class_name TwinBond
extends Node2D
## A pink bond between two twin arrows: a soft band of beads, so the pair
## reads as one piece. [member reveal] (0..1) draws it in from both ends.

const BEAD_SPACING_CELLS := 0.16
const END_INSET_CELLS := 0.3

var cell_size: float = 64.0:
	set(value):
		if is_equal_approx(value, cell_size):
			return
		cell_size = value
		queue_redraw()
var reveal: float = 1.0:
	set(value):
		reveal = clampf(value, 0.0, 1.0)
		queue_redraw()

var _from: Vector2
var _to: Vector2


func setup(from: Vector2, to: Vector2, p_cell_size: float) -> void:
	_from = from
	_to = to
	cell_size = p_cell_size
	queue_redraw()


func _draw() -> void:
	var direction := _from.direction_to(_to)
	var start := _from + direction * cell_size * END_INSET_CELLS
	var end := _to - direction * cell_size * END_INSET_CELLS
	var length := start.distance_to(end)
	if length <= 0.0 or reveal <= 0.0:
		return
	var count := maxi(int(length / (cell_size * BEAD_SPACING_CELLS)), 1)
	var color := ArrowView.TWIN_COLOR
	draw_line(start, end, Palette.OBSIDIAN, cell_size * 0.16, true)
	draw_line(start, end, Color(color, 0.45), cell_size * 0.11, true)
	for index: int in count + 1:
		var t := float(index) / count
		# Draws in from both ends toward the middle.
		if absf(t - 0.5) * 2.0 < 1.0 - reveal:
			continue
		var at := start.lerp(end, t)
		draw_circle(at, cell_size * 0.065, Palette.OBSIDIAN)
		draw_circle(at, cell_size * 0.048, color)
