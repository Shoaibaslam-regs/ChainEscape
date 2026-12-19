class_name RibbonBanner
extends Control
## A gold ribbon across the top of a card: a raised band with folded tails
## tucked behind each end, and its words in dark ink (Level finish,
## Achievements).

const TAIL := 46.0
const TAIL_DROP := 22.0

var text: String = "":
	set(value):
		text = value
		_label.text = value
var _label := Label.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 104)
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.offset_bottom = -TAIL_DROP - 8.0
	_label.offset_left = TAIL
	_label.offset_right = -TAIL
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", GameTheme.font(900, 2))
	_label.add_theme_font_size_override("font_size", 48)
	_label.add_theme_color_override("font_color", Palette.GOLD_INK)
	_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_label)


func get_label() -> Label:
	return _label


func _draw() -> void:
	var band := Rect2(TAIL * 0.6, 0, size.x - TAIL * 1.2, size.y - TAIL_DROP)
	var dark := Palette.GOLD_DARK
	# The tails: folded ends behind the band, notched like a ribbon.
	for side: float in [-1.0, 1.0]:
		var edge := 0.0 if side < 0.0 else size.x
		var inner := band.position.x + TAIL * 0.9 if side < 0.0 else band.end.x - TAIL * 0.9
		var top := TAIL_DROP
		var bottom := size.y
		draw_colored_polygon(PackedVector2Array([
			Vector2(inner, top), Vector2(edge, top), Vector2(edge - side * TAIL * 0.45, (top + bottom) * 0.5),
			Vector2(edge, bottom), Vector2(inner, bottom)]), dark.darkened(0.08))
		# The fold's shadow where the tail tucks under the band.
		var fold := band.position.x if side < 0.0 else band.end.x
		draw_colored_polygon(PackedVector2Array([Vector2(fold, band.end.y), Vector2(fold - side * TAIL * 0.6, band.end.y), Vector2(fold, bottom)]), dark.darkened(0.35))
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.GOLD
	box.border_color = dark
	box.border_width_bottom = 5
	box.set_corner_radius_all(16)
	box.anti_aliasing = true
	draw_style_box(box, band)
	# A light sheen along the top of the band.
	var sheen := StyleBoxFlat.new()
	sheen.bg_color = Color(Palette.GOLD_LIGHT, 0.55)
	sheen.set_corner_radius_all(12)
	sheen.anti_aliasing = true
	draw_style_box(sheen, Rect2(band.position + Vector2(14, 7), Vector2(band.size.x - 28, band.size.y * 0.26)))
