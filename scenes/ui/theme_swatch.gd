class_name ThemeSwatch
extends Button
## One arrow theme in Settings: its gem picture (emerald, sapphire, ruby,
## black, snowflake), or for Gold, the default, a polished gold arrow. A gold
## ring marks the chosen one; a locked theme is dimmed with a small padlock.

## The gold arrow, pointing up, in units of the swatch's radius.
const ARROW: Array[Vector2] = [
	Vector2(-0.24, 0.85), Vector2(-0.24, 0.0), Vector2(-0.6, 0.0),
	Vector2(0.0, -0.85),
	Vector2(0.6, 0.0), Vector2(0.24, 0.0), Vector2(0.24, 0.85),
]

var theme_id: String = ""
var colors: PackedColorArray = PackedColorArray()
## The gem picture; null draws the gold arrow.
var icon_texture: Texture2D
var is_locked: bool = false:
	set(value):
		is_locked = value
		queue_redraw()
var is_selected: bool = false:
	set(value):
		is_selected = value
		queue_redraw()


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(88, 96)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.4
	if is_selected:
		draw_arc(center, radius + 6.0, 0.0, TAU, 48, Palette.GOLD, 4.0, true)
	var tint := Color(1, 1, 1, 0.45) if is_locked else Color.WHITE
	if icon_texture != null:
		var side := radius * 1.9
		draw_texture_rect(icon_texture, Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, tint)
	else:
		_draw_gold_arrow(center, radius * 0.95, tint.a)
	if is_locked:
		_draw_padlock(center + Vector2(radius * 0.7, radius * 0.7), radius / 20.0)


## Gold: a polished gold arrow lit from the top, with a dark rim and a shine.
func _draw_gold_arrow(center: Vector2, radius: float, alpha: float) -> void:
	var points := PackedVector2Array()
	var shades := PackedColorArray()
	for point: Vector2 in ARROW:
		points.append(center + point * radius)
		var height := clampf(point.y * 0.5 + 0.5, 0.0, 1.0)
		var shade := Color(colors[0]).lerp(colors[1], minf(height * 2.0, 1.0)) if height < 0.5 else Color(colors[1]).lerp(colors[2], (height - 0.5) * 2.0)
		shades.append(Color(shade, alpha))
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, Color(Color(colors[2]).darkened(0.55), alpha), 3.0, true)
	draw_polygon(points, shades)
	draw_line(center + Vector2(-0.1, 0.7) * radius, center + Vector2(-0.1, 0.05) * radius, Color(1, 1, 1, 0.5 * alpha), 2.5, true)


func _draw_padlock(center: Vector2, unit: float) -> void:
	draw_circle(center, unit * 9.0, Palette.OBSIDIAN)
	draw_arc(center + Vector2(0, -unit * 2.0), unit * 3.0, PI, TAU, 10, Palette.STEEL_LIGHT, unit * 1.6, true)
	draw_rect(Rect2(center + Vector2(-unit * 4.5, -unit * 2.0), Vector2(unit * 9.0, unit * 7.0)), Palette.STEEL_LIGHT)
