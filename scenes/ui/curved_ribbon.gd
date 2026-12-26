class_name CurvedRibbon
extends Control
## Level Finish's satin ribbon: a band bending up in the middle, lit along
## its crown, its notched tails folded behind each end and gold piping, with
## the word of praise following the curve. Wider than the card it sits on.
## Drawn in design px (the Figma ribbon is a 393 x 124 drawing).

const HEIGHT := 104.0
## The drawing's middle, and how far above this control's top it starts.
const MIDDLE := 196.5
const RISE := 4.0
const BAND_WIDTH := 305.0
const BAND_TOP := 16.0
const BAND_HEIGHT := 60.0
const SAG := 20.0
const COLUMNS := 48
const ROWS := 20
const FONT_SIZE := 32.0
const LETTER_GAP := 1.9
const WORD_WIDTH := 258.0
const INK := Color("FFF8E6")
const PIPING: Array[Color] = [Color("B47A22"), Color("FFE7A6")]
const BRONZE := {
	"ends": Color("7A3A18"), "shoulder": Color("A6582A"), "crown": Color("CF8148"), "shade": Color("2E1206"),
	"tail": [Color("9E5428"), Color("793C1A"), Color("4A220C")], "fold": Color("2A1005"), "under": Color("4A220C"),
}
const SILVER := {
	"ends": Color("4E5A70"), "shoulder": Color("727F96"), "crown": Color("A2AEC2"), "shade": Color("1A2030"),
	"tail": [Color("6E7B92"), Color("525E74"), Color("323B4D")], "fold": Color("1C2230"), "under": Color("2E3546"),
}
const GOLD := {
	"ends": Color("94560A"), "shoulder": Color("C9841A"), "crown": Color("F2B23A"), "shade": Color("4A2604"),
	"tail": [Color("BE7A16"), Color("925A0E"), Color("5E3606")], "fold": Color("3A1F03"), "under": Color("643A08"),
}
## Purple satin. ends / shoulder / crown: the band from its ends to its
## middle; tail: from tip to fold; under: the band's lower edge.
const SATIN := {
	"ends": Color("4B2B9E"), "shoulder": Color("6B44C8"), "crown": Color("9068EC"), "shade": Color("170838"),
	"tail": [Color("6A43C4"), Color("4A2C9A"), Color("2C1763")], "fold": Color("1B0D3D"), "under": Color("2A1560"),
}

## Medals use their own metal's satin (BRONZE, SILVER, GOLD).
var satin: Dictionary = SATIN
var ink := INK
var text: String = "":
	set(value):
		text = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, CardLook.px(HEIGHT))


## The band's top edge at [param along] (-0.5 left end .. 0.5 right end).
static func _crest(along: float) -> float:
	return BAND_TOP + SAG * 4.0 * along * along


func _point(along: float, down: float) -> Vector2:
	return Vector2(MIDDLE + BAND_WIDTH * along, _crest(along) + down)


func _draw() -> void:
	var origin := Vector2(size.x * 0.5 - MIDDLE * CardLook.K, -RISE * CardLook.K)
	for side: float in [1.0, -1.0]:
		# The right tail is the left one mirrored.
		draw_set_transform(origin + Vector2(0.0 if side > 0.0 else MIDDLE * 2.0 * CardLook.K, 0.0), 0.0, Vector2(side, 1.0) * CardLook.K)
		_draw_tail()
	draw_set_transform(origin, 0.0, Vector2.ONE * CardLook.K)
	_strip(BAND_HEIGHT - 2.0, BAND_HEIGHT + 4.0, 1, func(_along: float, _down: float) -> Color: return satin["under"])
	_strip(0.0, BAND_HEIGHT, ROWS, _satin)
	for down: float in [4.5, BAND_HEIGHT - 4.5]:
		var line := PackedVector2Array()
		var golds := PackedColorArray()
		for index: int in COLUMNS + 1:
			var along := float(index) / COLUMNS - 0.5
			line.append(_point(along, down))
			golds.append(PIPING[1].lerp(PIPING[0], absf(along) * 2.0))
		draw_polyline_colors(line, golds, 2.4, true)
	_draw_word(origin)


## A curved strip of the band between two depths, shaded by [param shade].
func _strip(from: float, to: float, rows: int, shade: Callable) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for row: int in rows + 1:
		var down := lerpf(from, to, float(row) / rows)
		for column: int in COLUMNS + 1:
			var along := float(column) / COLUMNS - 0.5
			points.append(_point(along, down))
			colors.append(shade.call(along, down))
			if row < rows and column < COLUMNS:
				var at := row * (COLUMNS + 1) + column
				indices.append_array([at, at + 1, at + COLUMNS + 1, at + 1, at + COLUMNS + 2, at + COLUMNS + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors)
	# Smooth its long edges.
	for row: int in [0, rows]:
		var start := row * (COLUMNS + 1)
		draw_polyline_colors(points.slice(start, start + COLUMNS + 1), colors.slice(start, start + COLUMNS + 1), 0.6, true)


## The band's satin: brighter to the middle, a sheen along its crown, darker
## toward its lower edge.
func _satin(along: float, down: float) -> Color:
	var out := absf(along) * 2.0
	var color: Color = (satin["crown"] as Color).lerp(satin["shoulder"], out / 0.68) if out < 0.68 else (satin["shoulder"] as Color).lerp(satin["ends"], (out - 0.68) / 0.32)
	var sheen := 0.27 * pow(clampf(1.0 - absf(down - 18.0) / 17.0, 0.0, 1.0), 1.3) * lerpf(1.0, 0.15, out)
	color = color.lerp(Color.WHITE, sheen)
	var dark := 0.1 * clampf(1.0 - down / 5.0, 0.0, 1.0) + 0.32 * pow(clampf((down - 33.0) / 27.0, 0.0, 1.0), 1.5)
	return color.lerp(satin["shade"], dark)


## The left tail: from the fold behind the band out to its notched end.
func _draw_tail() -> void:
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for index: int in 9:
		var t := index / 8.0
		top.append(Vector2(6, 63).bezier_interpolate(Vector2(31.3, 53.6), Vector2(58, 46.6), Vector2(86, 42), t))
		bottom.append(Vector2(6, 121).bezier_interpolate(Vector2(31.3, 112.3), Vector2(58, 105.6), Vector2(86, 101), t))
	var shape := top.duplicate()
	var back := bottom.duplicate()
	back.reverse()
	shape.append_array(back)
	shape.append(Vector2(24, 90))
	var colors := PackedColorArray()
	for point: Vector2 in shape:
		var t := (point.x - 6.0) / 80.0
		var tail: Array = satin["tail"]
		colors.append((tail[0] as Color).lerp(tail[1], t / 0.55) if t < 0.55 else (tail[1] as Color).lerp(tail[2], (t - 0.55) / 0.45))
	draw_polygon(shape, colors)
	shape.append(shape[0])
	colors.append(colors[0])
	draw_polyline_colors(shape, colors, 0.6, true)
	var lines := [PackedVector2Array(), PackedVector2Array()]
	for index: int in 9:
		var t := index / 8.0
		lines[0].append(Vector2(13, 65.5).bezier_interpolate(Vector2(35, 57.5), Vector2(59.3, 51.3), Vector2(86, 47), t))
		lines[1].append(Vector2(13, 114.5).bezier_interpolate(Vector2(35, 106.5), Vector2(59.3, 100.3), Vector2(86, 96), t))
	for line: PackedVector2Array in lines:
		draw_polyline(line, Color("E3B04C"), 1.8, true)
	# The fold where it tucks behind the band.
	draw_colored_polygon(PackedVector2Array([Vector2(44, 95.9), Vector2(86, 86.5), Vector2(86, 100.9)]), satin["fold"])


## Each letter stands square on the curve. Long words shrink to fit.
func _draw_word(origin: Vector2) -> void:
	var font := GameTheme.font(900)
	var pixels := roundi(CardLook.px(FONT_SIZE))
	var gap := CardLook.px(LETTER_GAP)
	var wide := _word_width(font, pixels, gap)
	var fit := minf(1.0, CardLook.px(WORD_WIDTH) / maxf(wide, 1.0))
	if fit < 1.0:
		pixels = floori(pixels * fit)
		gap *= fit
		wide = _word_width(font, pixels, gap)
	var capital := pixels * 0.7
	var x := -wide * 0.5
	for index: int in text.length():
		var width := font.get_char_size(text.unicode_at(index), pixels).x
		var along := (x + width * 0.5) / CardLook.px(BAND_WIDTH)
		var at := origin + _point(along, BAND_HEIGHT * 0.5) * CardLook.K
		draw_set_transform(at, atan(SAG * 8.0 * along / BAND_WIDTH), Vector2.ONE)
		draw_char(font, Vector2(-width * 0.5, capital * 0.5), text[index], pixels, ink)
		x += width + gap
	draw_set_transform(Vector2.ZERO)


func _word_width(font: Font, pixels: int, gap: float) -> float:
	var wide := -gap
	for index: int in text.length():
		wide += font.get_char_size(text.unicode_at(index), pixels).x + gap
	return wide
