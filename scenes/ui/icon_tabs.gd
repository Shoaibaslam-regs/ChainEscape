class_name IconTabs
extends HBoxContainer
## Tabs in one long bar, icons only, with cut corners like the name plates.
## A gold block slides to the chosen one.

const HEIGHT := 92.0
const INSET := 7.0
const ICON := 44.0

var _buttons: Array[Button] = []
var _icons: Array[Texture2D] = []
## Where the gold block is, in tabs (1.5 = halfway from the 2nd to the 3rd).
var _at := 0.0
var _tween: Tween


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	sort_children.connect(queue_redraw)


## [param words] names the tab in its tooltip; it is not shown.
func add_tab(button: Button, words: String, icon: Texture2D) -> void:
	button.name = words + "Tab"
	button.tooltip_text = words
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DesignKit.dress(button, StyleBoxEmpty.new())
	_buttons.append(button)
	_icons.append(icon)
	add_child(button)


func choose(index: int) -> void:
	if _tween != null:
		_tween.kill()
	if not is_inside_tree() or not AnimatedFrame.animate:
		_slide(index)
		return
	_tween = create_tween()
	_tween.tween_method(_slide, _at, float(index), 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _slide(at: float) -> void:
	_at = at
	queue_redraw()


func _draw() -> void:
	if _buttons.is_empty():
		return
	draw_style_box(_cut(DesignKit.pick(DesignKit.CREAM), DesignKit.pick(DesignKit.EDGE), 24), Rect2(Vector2.ZERO, size))
	var wide := (size.x - INSET * 2.0) / _buttons.size()
	draw_style_box(_cut(DesignKit.GOLD, Color("FFE7A8"), 19), Rect2(INSET + wide * _at, INSET, wide, size.y - INSET * 2.0))
	for tab: int in _buttons.size():
		var center := Vector2(INSET + wide * (tab + 0.5), size.y * 0.5)
		# The icon darkens as the gold reaches it.
		var gold := clampf(1.0 - absf(_at - tab), 0.0, 1.0)
		draw_texture_rect(_icons[tab], Rect2(center - Vector2.ONE * ICON * 0.5, Vector2.ONE * ICON), false, DesignKit.pick(DesignKit.MUTED).lerp(DesignKit.GOLD_INK, gold))


## A box with cut (not round) corners.
static func _cut(fill: Color, edge: Color, corner: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(2)
	box.set_corner_radius_all(corner)
	box.corner_detail = 1
	return box
