class_name CrownHeader
extends HBoxContainer
## A screen's top bar in the Profile design: a back button on the left, the
## title in the middle with a small gold crown above it and a fine gold line
## fading out on each side, and an optional button on the right (the same
## width is kept empty when there is none, so the title stays centred).
## With [param plain] the title sits on the left beside Back, as in Settings:
## no crown, no lines.

const BACK_ICON := preload("res://assets/icons/back.svg")
const CROWN := preload("res://assets/icons/crown_small.svg")
const BUTTON_SIDE := 88.0

var _title := Label.new()
var _middle := Control.new()
var back_button := Button.new()


## [param right]: a button for the right side, or null.
func _init(title_text: String = "", right: Button = null, plain: bool = false) -> void:
	add_theme_constant_override("separation", 12)
	back_button.name = "BackButton"
	back_button.custom_minimum_size = Vector2.ONE * BUTTON_SIDE
	back_button.theme_type_variation = &"IconButton"
	back_button.icon = BACK_ICON
	back_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back_button.expand_icon = true
	back_button.tooltip_text = "Back"
	add_child(back_button)
	_middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_middle.custom_minimum_size = Vector2(0, 100)
	_middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not plain:
		_middle.draw.connect(_draw_middle)
	add_child(_middle)
	_title.text = title_text
	_title.add_theme_font_override("font", GameTheme.font(900))
	_title.add_theme_font_size_override("font_size", 54)
	_title.add_theme_color_override("font_color", Palette.TEXT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if plain else HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title.offset_top = 0 if plain else 22
	_title.offset_left = 14 if plain else 0
	_middle.add_child(_title)
	if right != null:
		right.custom_minimum_size = Vector2.ONE * BUTTON_SIDE
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_child(right)
	elif not plain:
		var spacer := Control.new()
		spacer.custom_minimum_size = Vector2.ONE * BUTTON_SIDE
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(spacer)
	back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## The crown over the title and a gold line each side of it.
func _draw_middle() -> void:
	var font := _title.get_theme_font("font")
	var width := font.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _title.get_theme_font_size("font_size")).x
	var center := Vector2(_middle.size.x * 0.5, 22 + (_middle.size.y - 22) * 0.5)
	var crown := Vector2(52, 39)
	_middle.draw_texture_rect(CROWN, Rect2(Vector2(center.x - crown.x * 0.5, 0), crown), false)
	var gap := width * 0.5 + 18.0
	var reach := maxf(_middle.size.x * 0.5 - gap - 6.0, 0.0)
	if reach < 12.0:
		return
	var gold := Palette.for_mode(Palette.GOLD)
	for side: float in [-1.0, 1.0]:
		var from := Vector2(center.x + side * gap, center.y + 4)
		var to := Vector2(center.x + side * (gap + reach), center.y + 4)
		_middle.draw_polyline_colors(PackedVector2Array([from, to]), PackedColorArray([Color(gold, 0.85), Color(gold, 0.0)]), 2.0, true)
		Stamp.draw_disc(_middle, from, 3.0, Color(gold, 0.9))
