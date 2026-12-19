class_name ThemeSwatch
extends Button
## One arrow theme in Settings: its gem picture (emerald, sapphire, ruby,
## black, snowflake), or for Gold, the default, a polished gold arrow. The one
## last tapped stands on a gold-edged tile, locked or not; the theme in use has
## a gold tick, and a locked one is dimmed with a small padlock.
## Its name is below, or what unlocks it (points, or "In the Shop").

const CAPTION_SIZE := 21
const CAPTION_HEIGHT := 38.0

## The gold arrow, pointing up, in units of the swatch's radius.
const ARROW: Array[Vector2] = [
	Vector2(-0.24, 0.85), Vector2(-0.24, 0.0), Vector2(-0.6, 0.0),
	Vector2(0.0, -0.85),
	Vector2(0.6, 0.0), Vector2(0.24, 0.0), Vector2(0.24, 0.85),
]

var theme_id: String = ""
var caption: String = ""
var points: int = 0
## Bought in the Shop, never earned with points.
var in_shop: bool = false
var colors: PackedColorArray = PackedColorArray()
## The gem picture; null draws the gold arrow.
var icon_texture: Texture2D
var is_locked: bool = false:
	set(value):
		is_locked = value
		queue_redraw()
## Only the picture, filling the swatch: no name, marks or tile (Arrow style).
var art_only: bool = false
## The gem last tapped.
var is_focused: bool = false:
	set(value):
		is_focused = value
		queue_redraw()
## The theme in use.
var is_selected: bool = false:
	set(value):
		is_selected = value
		queue_redraw()


const CHECK := preload("res://assets/icons/check.svg")

## Grows the gem for a moment (a tap).
var _gem_scale: float = 1.0:
	set(value):
		_gem_scale = value
		queue_redraw()
var _pop_tween: Tween


## A little bounce: the tap was felt, locked or not.
func pop() -> void:
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	_gem_scale = 0.85
	_pop_tween = create_tween()
	_pop_tween.tween_property(self, "_gem_scale", 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(88, 136)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	var room := Vector2(size.x, size.y - (0.0 if art_only else CAPTION_HEIGHT))
	var center := room * 0.5
	var radius := minf(minf(room.x, room.y) * 0.42, 140.0 if art_only else 70.0)
	if art_only:
		_draw_picture(center, radius, Color.WHITE)
		return
	if is_focused:
		var tile := StyleBoxFlat.new()
		tile.bg_color = Color(Palette.GOLD, 0.16)
		tile.border_color = Palette.GOLD
		tile.set_border_width_all(3)
		tile.set_corner_radius_all(22)
		draw_style_box(tile, Rect2(Vector2(2, 0), size - Vector2(4, 0)))
	var font := GameTheme.font(800 if is_focused else 600)
	var text := caption
	if is_locked:
		text = "In the Shop" if in_shop else "%s points" % SkinUnlockPanel._thousands(points)
	var color := Palette.for_mode(Palette.GOLD) if is_focused else Palette.TEXT_SECONDARY
	# Long captions shrink to stay on the swatch.
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_SIZE).x
	var caption_size := mini(CAPTION_SIZE, floori(CAPTION_SIZE * (size.x - 8.0) / maxf(wide, 1.0)))
	draw_string(font, Vector2(0, size.y - 13.0), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, caption_size, color)
	var badge := center + Vector2(radius * 0.8, radius * 0.66)
	var tint := Color(1, 1, 1, 0.6) if is_locked else Color.WHITE
	_draw_picture(center, radius, tint)
	if is_locked:
		_draw_padlock(badge, minf(radius / 20.0, 1.9))
	elif is_selected:
		Stamp.draw_disc(self, badge, 17.0, Palette.GOLD_DARK)
		Stamp.draw_disc(self, badge, 15.0, Palette.GOLD)
		draw_texture_rect(CHECK, Rect2(badge - Vector2.ONE * 10.0, Vector2.ONE * 20.0), false)


func _draw_picture(center: Vector2, radius: float, tint: Color) -> void:
	if icon_texture != null:
		var side := radius * 1.9 * _gem_scale
		# Whole, in its own proportions (the Shop's arrows are tall).
		var art := icon_texture.get_size()
		var box := art * (side / maxf(art.x, art.y))
		draw_texture_rect(icon_texture, Rect2(center - box * 0.5, box), false, tint)
	else:
		_draw_gold_arrow(center, radius * 0.95 * _gem_scale, tint.a)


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
