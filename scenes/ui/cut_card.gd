class_name CutCard
extends Control
## The premium card shape shared by Level Finish and "New theme unlocked":
## cut corners, a gold rim shaded top to bottom, a thin line inside it and a
## small gem in each corner. Draws behind (or over) the card's content.
## Sizes are design px (CardLook.K).

const CUT := 26.0
const RIM := 3.0
const LINE_INSET := 8.0
const GEM_INSET := 17.0
const GEM := 5.0
const RIM_COLORS: Array[Color] = [Color("FCE3A2"), Color("DB9F3B"), Color("8F611A")]
const GEM_EDGE := Color("F0C768")

## Top and bottom of the fill; empty: only the rim (something else fills it).
var fill: Array = []
var line := Color.TRANSPARENT
var gem := Color("8456DD")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p_fill: Array, p_line: Color, p_gem: Color) -> CutCard:
	fill = p_fill
	line = p_line
	gem = p_gem
	queue_redraw()
	return self


## The card's outline [param inset] px inside its edge, from the top middle
## round and back, with a point halfway down each side (for the shading).
func _outline(inset: float, cut: float) -> PackedVector2Array:
	var a := Vector2.ONE * inset
	var b := size - a
	var middle := size * 0.5
	return PackedVector2Array([
		Vector2(middle.x, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), Vector2(b.x, middle.y), Vector2(b.x, b.y - cut), Vector2(b.x - cut, b.y),
		Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), Vector2(a.x, middle.y), Vector2(a.x, a.y + cut), Vector2(a.x + cut, a.y), Vector2(middle.x, a.y)])


func _draw() -> void:
	var k := CardLook.K
	if not fill.is_empty():
		var shape := _outline(k, CUT * k)
		shape.remove_at(shape.size() - 1)
		var shades := PackedColorArray()
		for point: Vector2 in shape:
			shades.append((fill[0] as Color).lerp(fill[-1], point.y / size.y))
		draw_polygon(shape, shades)
	var rim := _outline(RIM * 0.5 * k, CUT * k)
	var golds := PackedColorArray()
	for point: Vector2 in rim:
		var down := point.y / size.y
		golds.append(RIM_COLORS[0].lerp(RIM_COLORS[1], down * 2.0) if down < 0.5 else RIM_COLORS[1].lerp(RIM_COLORS[2], down * 2.0 - 1.0))
	draw_polyline_colors(rim, golds, RIM * k, true)
	draw_polyline(_outline(LINE_INSET * k, (CUT - 2.0) * k), line, k, true)
	var far := size - Vector2.ONE * GEM_INSET * k
	var near := GEM_INSET * k
	for at: Vector2 in [Vector2(near, near), Vector2(far.x, near), Vector2(near, far.y), far]:
		draw_diamond(self, at, GEM * k, gem, GEM_EDGE, 1.3 * k)


## A small upright diamond, [param reach] from middle to tip.
static func draw_diamond(on: CanvasItem, at: Vector2, reach: float, color: Color, edge := Color.TRANSPARENT, width := 1.0) -> void:
	var points := PackedVector2Array([at + Vector2(0, -reach), at + Vector2(reach, 0), at + Vector2(0, reach), at + Vector2(-reach, 0)])
	on.draw_colored_polygon(points, color)
	points.append(points[0])
	points.append(points[1])
	on.draw_polyline(points, edge if edge.a > 0.0 else color, width, true)
