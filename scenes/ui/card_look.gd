class_name CardLook
extends RefCounted
## The floating card shared by Level Finish and Achievements (Figma "LEVEL
## FINISH · SCREEN REFRESH", row CARD VERSION): its colours on the plain
## light and dark screens and in every arrow theme's scene, and its parts:
## boxes, light text, gold lettering and buttons. Flat: no shadows, no glows.

## The design is 390 wide, the game 720.
const K := 720.0 / 390.0
const CARD_WIDTH := 350.0
const INNER_WIDTH := 318.0
## Space kept between the card and the screen's edges (design px).
const SCREEN_MARGIN := 16.0

## Gold lettering on light and on dark cards: top, middle, bottom.
const GOLD_ON_LIGHT: Array[Color] = [Color("E8B04A"), Color("C28D33"), Color("9C6B1C")]
const GOLD_ON_DARK: Array[Color] = [Color("FFF1C4"), Color("F4D187"), Color("E8B04A")]

## The Black theme's own soft text (lavender, not its gold).
const THEME_TEXT := {
	"onyx": {"text": Color("FFFFFF"), "caption": Color("CFC8E6"), "value": Color("B8B5C9")},
}

const LIGHT := {
	"dim": Color(0.169, 0.129, 0.078, 0.5),
	"card": [Color("FFFEFA"), Color("FFF6E6")], "edge": Color("EBD3A0"),
	"inner": [Color("FFFEFA"), Color("FFF4E2")], "inner_edge": Color("EBD3A0"),
	"pill": Color(1, 1, 1, 0.9), "pill_edge": Color("EBD3A0"), "pill_text": Color("9C6B1C"),
	"gold": GOLD_ON_LIGHT, "heading": Color("9C6B1C"),
	"text": Color("1E2230"), "caption": Color("6B7080"), "value": Color("6B7080"),
	"track": Color("EBDDBB"), "disc": Color("FFF4DC"), "divider": Color(Color("EBD3A0"), 0.8),
	"vault": Color("EFE6FD"), "vault_edge": Color("D9C6FA"), "vault_text": Color("6A3FC0"),
	"soft": Color("FFFFFF"), "soft_edge": Color("EBD3A0"), "star_empty": Color("DDD1BB"), "steel": Color.WHITE,
}
const DARK := {
	"dim": Color(0.02, 0.027, 0.043, 0.66),
	"card": [Color("1D2230"), Color("161A22")], "edge": Color(Color("E8B04A"), 0.55),
	"inner": [Color("262C3B"), Color("222835")], "inner_edge": Color(Color("E8B04A"), 0.35),
	"pill": Color("161A22"), "pill_edge": Color(Color("E8B04A"), 0.6), "pill_text": Color("F5D79A"),
	"gold": GOLD_ON_DARK, "heading": Color("F5D79A"),
	"text": Color("EEF1F6"), "caption": Color("A3ACBD"), "value": Color("B4BCCB"),
	"track": Color(1, 1, 1, 0.16), "disc": Color("FFF4DC"), "divider": Color(Color("E8B04A"), 0.45),
	"vault": Color("3A2C7A"), "vault_edge": Color("7A64E0"), "vault_text": Color("E4DBFF"),
	"soft": Color("1F2430"), "soft_edge": Color(Color("E8B04A"), 0.45), "star_empty": Color("4A5164"),
	# Lifts the dark steel chain icon off a dark card.
	"steel": Color(1.7, 1.7, 1.7),
}


## The card's colours for [param theme] (an ArrowTheme): its scene's own
## colours, or the plain light / dark ones.
static func of(theme: Dictionary = {}) -> Dictionary:
	var scene := ThemeScreen.of(theme)
	if scene.is_empty():
		return LIGHT if Palette.is_light else DARK
	var card := Color(scene["button"])
	var title := Color(scene["title"])
	var line := Color(Color(scene["line"]), 1.0)
	var bright := card.get_luminance() > 0.5
	var look := (LIGHT if bright else DARK).duplicate()
	var panel := Color(scene["panel"])
	look.merge({
		"dim": Color(0.04, 0.16, 0.24, 0.42) if bright else Color(0.055, 0.039, 0.11, 0.6),
		"card": [Color(card, 1.0 if bright else 0.97), Color(card, 1.0 if bright else 0.97)], "edge": Color(line, 0.7),
		"inner": [Color(panel, 0.8), Color(panel, 0.8)], "inner_edge": Color(line, 0.55),
		"pill": Color(card, 0.85), "pill_edge": line, "pill_text": title, "heading": title,
		"text": title, "caption": title.lerp(card, 0.22), "value": title.lerp(card, 0.28),
		"track": Color(line, 0.35) if bright else Color(1, 1, 1, 0.18),
		"divider": Color(line, 0.8),
		"soft": Color(card, 0.82), "soft_edge": Color(line, 0.55),
		"star_empty": card.lerp(title, 0.25),
	}, true)
	look.merge(THEME_TEXT.get(theme.get("id", ""), {}), true)
	return look


static func px(value: float) -> float:
	return value * K


# --- Text ------------------------------------------------------------------------

static var _fonts: Dictionary = {}


## Cairo with its tall built-in line gap trimmed to the design's, so text
## sits where the design puts it. [param size] in game px.
static func font(weight: int, size: int, spacing: int = 0) -> Font:
	var key := Vector3i(weight, size, spacing)
	if not _fonts.has(key):
		var made := GameTheme.font(weight, spacing).duplicate() as FontVariation
		made.spacing_top = -roundi(size * 0.35)
		made.spacing_bottom = -roundi(size * 0.32)
		_fonts[key] = made
	return _fonts[key]


## [param size] and [param spacing] in design px.
static func style(label: Label, size: float, weight: int, color: Color, spacing: float = 0.0) -> Label:
	var pixels := roundi(px(size))
	label.add_theme_font_override("font", font(weight, pixels, roundi(px(spacing))))
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("line_spacing", 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


static func text(words: String, size: float, weight: int, color: Color, spacing: float = 0.0) -> Label:
	var label := style(Label.new(), size, weight, color, spacing)
	label.text = words
	return label


## A centred line across the card; wraps if it is too long.
static func line(words: String, size: float, weight: int, color: Color) -> Label:
	var label := text(words, size, weight, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## The big gold word (PERFECT!, ACHIEVEMENTS).
static func gold_title(words: String, size: float, look: Dictionary) -> MetalLabel:
	var label := MetalLabel.new()
	style(label, size, 700, Color.WHITE)
	label.colors.assign(look["gold"])
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


# --- Boxes -----------------------------------------------------------------------

## A flat rounded box, top-to-bottom [param colors], with a thin edge. Its
## content goes in "Body"; [param margins]: left, top, right, bottom (design px).
static func box(colors: Array, edge: Color, radius: float, margins: Vector4) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(fill(colors, edge, radius))
	var body := MarginContainer.new()
	body.name = "Body"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("margin_left", roundi(px(margins.x)))
	body.add_theme_constant_override("margin_top", roundi(px(margins.y)))
	body.add_theme_constant_override("margin_right", roundi(px(margins.z)))
	body.add_theme_constant_override("margin_bottom", roundi(px(margins.w)))
	panel.add_child(body)
	return panel


static func fill(colors: Array, edge: Color, radius: float) -> GradientCard:
	var card := GradientCard.new()
	card.name = "Fill"
	card.literal = true
	card.vertical = true
	card.setup(colors[0], colors[-1], edge, px(radius), px(1.0) if edge.a > 0.0 else 0.0)
	return card


static func pill(words: String, size: float, colors: Dictionary) -> PanelContainer:
	var panel := box([colors["fill"], colors["fill"]], colors["edge"], 16.0, colors.get("margins", Vector4(15, 5, 15, 5)))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var label := text(words, size, 600, colors["text"], colors.get("spacing", 0.8))
	label.name = "Label"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.get_node("Body").add_child(label)
	return panel


## A slim rounded bar; set its "share" with [method set_bar].
static func bar(look: Dictionary) -> GradientCard:
	var track := fill([look["track"], look["track"]], Color.TRANSPARENT, 4.5)
	track.custom_minimum_size = Vector2(0, px(9))
	var gold := fill([Color("F5CF78"), Color("D9982E")], Color.TRANSPARENT, 4.5)
	track.add_child(gold)
	track.resized.connect(func() -> void: set_bar(track, track.get_meta("share", 0.0)))
	return track


static func set_bar(track: GradientCard, share: float) -> void:
	track.set_meta("share", share)
	var gold := track.get_node("Fill") as GradientCard
	gold.visible = share > 0.0
	# Never narrower than its own round ends.
	gold.size = Vector2(maxf(track.size.x * clampf(share, 0.0, 1.0), track.size.y), track.size.y)


# --- Buttons ---------------------------------------------------------------------

static func _button(colors: Array, edge: Color, radius: float, height: float) -> Button:
	var button := Button.new()
	for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.custom_minimum_size = Vector2(0, px(height))
	var back := fill(colors, edge, radius)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(back)
	# Pressed: a touch darker.
	button.button_down.connect(func() -> void: button.self_modulate = Color.WHITE; button.modulate = Color(0.9, 0.9, 0.9))
	button.button_up.connect(func() -> void: button.modulate = Color.WHITE)
	return button


## The gold main button: a word and a smaller line under it.
## [param raised]: the premium cards' version, with bolder words.
static func gold_button(words: String, under: String, raised := false) -> Button:
	var button := _button([Color("F8D480"), Color("E3A840")] if raised else [Color("FFE29A"), Color("E8B04A")], Color.TRANSPARENT, 18.0 if raised else 22.0, 54.0)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(column)
	var main := text(words, 18, 900, Color("2A1B05"), 0.4) if raised else text(words, 17, 700, Color("1A1408"), 0.4)
	main.name = "MainLabel"
	main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(main)
	var small := text(under, 12, 600, Color("6E4A12"))
	small.name = "UnderLabel"
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	small.visible = not under.is_empty()
	column.add_child(small)
	return button


## A sweep of light over a gold button.
static func add_shine(button: Button) -> ShineSweep:
	var shine := ShineSweep.new()
	button.get_node("Fill").add_child(shine)
	return shine


static func button_text(button: Button) -> String:
	return (button.find_child("MainLabel", true, false) as Label).text


## Every other button: an icon beside a word. [param icon_color]: white keeps
## the icon's own colours.
static func soft_button(words: String, icon: Texture2D, icon_color: Color, look: Dictionary) -> Button:
	var button := _button([look["soft"], look["soft"]], look["soft_edge"], 18.0, 42.0)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", roundi(px(8)))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	var picture := image(icon, 18.0)
	picture.modulate = icon_color
	row.add_child(picture)
	row.add_child(text(words, 13, 600, look["text"]))
	return button


static func image(texture: Texture2D, side: float) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2.ONE * px(side)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


# --- The card on the screen --------------------------------------------------------

## A new card and its column: rows are added to the column with [method add_row].
static func card(look: Dictionary, top: float, bottom: float) -> PanelContainer:
	var panel := box(look["card"], look["edge"], 32.0, Vector4((CARD_WIDTH - INNER_WIDTH) * 0.5, top, (CARD_WIDTH - INNER_WIDTH) * 0.5, bottom))
	panel.name = "Card"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.custom_minimum_size.x = px(CARD_WIDTH)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 0)
	panel.get_node("Body").add_child(column)
	return panel


## The cut-corner card (CutCard) with its column, [param inner] design px wide.
static func cut_card(shape: CutCard, width: float, inner: float, top: float, bottom: float) -> PanelContainer:
	var panel := box([Color.TRANSPARENT], Color.TRANSPARENT, 0.0, Vector4((width - inner) * 0.5, top, (width - inner) * 0.5, bottom))
	panel.get_node("Fill").free()
	panel.add_child(shape)
	panel.move_child(shape, 0)
	panel.name = "Card"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.custom_minimum_size.x = px(width)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 0)
	panel.get_node("Body").add_child(column)
	return panel


## Adds [param row] under the column's last one, [param gap] design px below.
static func add_row(column: VBoxContainer, row: Control, gap: float) -> void:
	if gap > 0.0:
		var space := Control.new()
		space.custom_minimum_size.y = px(gap)
		space.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(space)
	column.add_child(row)


## Centres [param card] in [param area], with [param above] design px of art
## standing over its top edge; on a screen too short or narrow it shrinks.
static func place(panel: Control, area: Vector2, above: float) -> void:
	var wanted := panel.get_combined_minimum_size()
	panel.size = wanted
	var full := Vector2(wanted.x, wanted.y + px(above))
	var room := area - Vector2.ONE * px(SCREEN_MARGIN) * 2.0
	var fit := minf(1.0, minf(room.x / full.x, room.y / full.y))
	panel.pivot_offset = Vector2.ZERO
	panel.scale = Vector2.ONE * fit
	panel.position = (area - full * fit) * 0.5 + Vector2(0, px(above) * fit)
