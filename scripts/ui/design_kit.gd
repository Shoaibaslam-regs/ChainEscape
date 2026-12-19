class_name DesignKit
extends RefCounted
## Builds screens straight from the Figma frames, which are 390 wide: sizes
## are given in design pixels and colours as [light, dark] pairs. Used by
## Settings, Arrow style and the Shop preview.

const K := 720.0 / 390.0
const WIDTH := 390.0
## Pages grow with the screen up to this much (foldables, tablets).
const MAX_FIT := 1.25

const INK := [Color("1E2230"), Color("EEF1F6")]
const MUTED := [Color("5A6274"), Color("A3ACBD")]
const KICKER := [Color("9C6B1C"), Color("E8B04D")]
const EDGE := [Color("EBD3A0"), Color("3A3524")]
const CARD_TOP := [Color("FFFEFA"), Color("191D27")]
const CARD_BOTTOM := [Color("FFF6E8"), Color("141821")]
const TILE := [Color("FFFDF8"), Color("171B24")]
const CREAM := [Color("FFF0D2"), Color("2A2416")]
const CREAM_INK := [Color("7A5212"), Color("F0CF8E")]
const CONTROL := [Color(1, 1, 1, 0.85), Color("191D27")]
const GREY := [Color("EFE7D6"), Color("2C3140")]
const GREY_INK := [Color("4A5162"), Color("B4BCCB")]
## The gold of filled controls. (One shade off Palette.GOLD, which light mode
## deepens for text.)
const GOLD := Color("E8B04D")
const GOLD_INK := Color("2A1D08")

const TICK := preload("res://assets/icons/arrow_style/tick.svg")
const LOCK := preload("res://assets/icons/arrow_style/lock.svg")
const BACK := preload("res://assets/icons/back.svg")


static func px(design: float) -> float:
	return design * K


static func pick(pair: Variant) -> Color:
	if pair is Color:
		return pair
	return pair[0] if Palette.is_light else pair[1]


static func box(fill: Variant, edge: Variant = Color.TRANSPARENT, corner: float = 22.0, line: float = 1.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = pick(fill)
	style.border_color = pick(edge)
	style.set_border_width_all(maxi(roundi(px(line)), 2) if style.border_color.a > 0.0 else 0)
	style.set_corner_radius_all(roundi(px(corner)))
	style.corner_detail = 10
	style.anti_aliasing = true
	return style


## A label; [param size] in design pixels.
static func text(words: String, weight: int, size: float, color: Variant, spacing: float = 0.0) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_override("font", GameTheme.font(weight, roundi(px(spacing))))
	label.add_theme_font_size_override("font_size", roundi(px(size)))
	label.add_theme_color_override("font_color", pick(color))
	label.add_theme_constant_override("line_spacing", 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func ink(label: Label, color: Variant) -> void:
	label.add_theme_color_override("font_color", pick(color))


static func weigh(label: Label, weight: int) -> void:
	label.add_theme_font_override("font", GameTheme.font(weight))


## Puts [param node] at a place in design pixels.
static func place(node: Control, x: float, y: float, w: float, h: float, parent: Control = null) -> Control:
	if parent != null and node.get_parent() == null:
		parent.add_child(node)
	node.position = Vector2(px(x), px(y))
	node.size = Vector2(px(w), px(h))
	return node


## A label filling a box, its words in the middle of it vertically.
static func line(label: Label, x: float, y: float, w: float, h: float, parent: Control, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	place(label, x, y, w, h, parent)
	label.set_meta("line_height", px(h))
	set_y(label, y)
	return label


## Moves a [method line] label: Cairo's lines are taller than the design's
## boxes, so the words are kept in the middle of the box.
static func set_y(label: Label, y: float) -> void:
	label.position.y = px(y) - (maxf(label.size.y, label.get_combined_minimum_size().y) - float(label.get_meta("line_height"))) * 0.5


static func panel(style: StyleBox) -> Panel:
	var node := Panel.new()
	node.add_theme_stylebox_override("panel", style)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## A card: cream at the top, warmer below, with a thin gold edge.
static func card(corner: float = 22.0) -> GradientCard:
	var node := GradientCard.new()
	node.literal = true
	node.vertical = true
	node.setup(pick(CARD_TOP), pick(CARD_BOTTOM), pick(EDGE), px(corner), maxf(px(1.0), 2.0))
	return node


static func picture(texture: Texture2D, tint: Color = Color.WHITE) -> TextureRect:
	var art := TextureRect.new()
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.self_modulate = tint
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art


## A button with the same look in every state.
static func button(node_name: String, style: StyleBox = null) -> Button:
	var node := Button.new()
	node.name = node_name
	node.focus_mode = Control.FOCUS_NONE
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	dress(node, style if style != null else StyleBoxEmpty.new())
	return node


static func dress(node: Button, style: StyleBox) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		node.add_theme_stylebox_override(state, style)


## The square back button at the top left.
static func back_button(node_name: String) -> Button:
	var node := button(node_name, box(CONTROL, EDGE, 15))
	node.size = Vector2(px(46), px(46))
	place(picture(BACK), 11, 11, 22, 22, node)
	return node


## A round mark in a tile's corner: the gold tick, or the grey padlock.
static func mark(node_name: String, tick: bool) -> Panel:
	var node := panel(box(GOLD if tick else GREY, Color.TRANSPARENT, 11))
	node.name = node_name
	node.size = Vector2(px(22), px(22))
	place(picture(TICK if tick else LOCK, Color.WHITE if tick or Palette.is_light else Color(1.6, 1.6, 1.6)), 4, 4, 14, 14, node)
	return node


## How much a page of [param width] screen pixels is enlarged.
static func fit_of(width: float) -> float:
	return clampf(width / px(WIDTH), 0.2, MAX_FIT) if width > 0.0 else 1.0


## Room left at the top: status bar height on tall phones, little on short
## ones. [param height] in design pixels.
static func top_of(height: float) -> float:
	return clampf(remap(height, 700.0, 840.0, 20.0, 46.0), 20.0, 46.0)
