class_name KeyShape
extends Node2D
## The gold key (the same key as the moves icons), drawn in code so it can
## break: [member part] draws the whole key, or just its head side or its
## blade side of the break. The break sits at this node's origin, across the
## shaft, so the two halves can fly apart from there.
##
## [member length] is the key's size in pixels; [member crack] (0..1) makes a
## glowing crack spread across the shaft before it snaps.

enum Part { WHOLE, HEAD, BLADE }

## The key's edge: a deep gold (no black outline), like the logo.
const EDGE := Color("B07A1E")

## Shape, in units of the key's length, with the break at x = 0.
const RING_CENTER := Vector2(-0.5, 0.0)
const RING_OUTER := 0.2
const RING_INNER := 0.085
const SHAFT_FROM := -0.33
const SHAFT_TO := 0.48
const SHAFT_HALF := 0.06
const TEETH: Array[Rect2] = [Rect2(0.24, 0.06, 0.08, 0.13), Rect2(0.37, 0.06, 0.08, 0.09)]
## The jagged edge of the break, top to bottom.
const BREAK_EDGE: Array[Vector2] = [Vector2(0.0, -0.06), Vector2(0.028, -0.02), Vector2(-0.02, 0.018), Vector2(0.0, 0.06)]

var part: Part = Part.WHOLE:
	set(value):
		part = value
		queue_redraw()
var length: float = 200.0:
	set(value):
		length = value
		queue_redraw()
var crack: float = 0.0:
	set(value):
		crack = value
		queue_redraw()


func _draw() -> void:
	var outline := maxf(length * 0.022, 2.0)
	if part != Part.BLADE:
		_draw_head(outline)
	_draw_shaft(outline)
	if part != Part.HEAD:
		for tooth: Rect2 in TEETH:
			var box := Rect2(tooth.position * length, tooth.size * length)
			draw_rect(box.grow(outline * 0.5), EDGE)
			draw_rect(box, Palette.GOLD_DARK)
	if crack > 0.0 and part == Part.WHOLE:
		var points := PackedVector2Array()
		for point: Vector2 in BREAK_EDGE:
			points.append(point * length * Vector2(1.0, crack))
		for index: int in range(1, points.size()):
			draw_line(points[index - 1], points[index], Color(Palette.GOLD_LIGHT, crack), maxf(length * 0.012, 1.5), true)
		draw_circle(Vector2.ZERO, length * 0.06 * crack, Color(1, 1, 1, 0.35 * crack))


## The round head with its hole, lit from the top.
func _draw_head(outline: float) -> void:
	var center := RING_CENTER * length
	var middle := (RING_OUTER + RING_INNER) * 0.5 * length
	var band := (RING_OUTER - RING_INNER) * length
	draw_arc(center, middle, 0.0, TAU, 48, EDGE, band + outline * 2.0, true)
	draw_arc(center, middle, 0.0, TAU, 48, Palette.GOLD, band, true)
	draw_arc(center, middle, PI * 1.1, PI * 1.9, 24, Color(Palette.GOLD_LIGHT, 0.85), band * 0.35, true)
	draw_arc(center, middle, PI * 0.15, PI * 0.85, 24, Color(Palette.GOLD_DARK, 0.9), band * 0.35, true)


## The shaft: the whole of it, or the part on this side of the break.
func _draw_shaft(outline: float) -> void:
	var top := -SHAFT_HALF
	var bottom := SHAFT_HALF
	var polygon: Array[Vector2] = []
	match part:
		Part.WHOLE:
			polygon = [Vector2(SHAFT_FROM, top), Vector2(SHAFT_TO, top), Vector2(SHAFT_TO, bottom), Vector2(SHAFT_FROM, bottom)]
		Part.HEAD:
			polygon = [Vector2(SHAFT_FROM, top)]
			polygon.append_array(BREAK_EDGE)
			polygon.append(Vector2(SHAFT_FROM, bottom))
		Part.BLADE:
			polygon = [Vector2(SHAFT_TO, top), Vector2(SHAFT_TO, bottom)]
			var edge := BREAK_EDGE.duplicate()
			edge.reverse()
			polygon.append_array(edge)
	var points := PackedVector2Array()
	for point: Vector2 in polygon:
		points.append(point * length)
	var outlined := points.duplicate()
	outlined.append(points[0])
	draw_polyline(outlined, EDGE, outline * 2.0, true)
	draw_colored_polygon(points, Palette.GOLD)
	# A bright edge along the top of the shaft.
	var shine_from := maxf(SHAFT_FROM, 0.0 if part == Part.BLADE else SHAFT_FROM) * length
	var shine_to := (0.0 if part == Part.HEAD else SHAFT_TO) * length
	draw_line(Vector2(shine_from + outline, top * length * 0.55), Vector2(shine_to - outline, top * length * 0.55), Color(Palette.GOLD_LIGHT, 0.8), length * 0.022, true)
