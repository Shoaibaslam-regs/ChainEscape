class_name Palette
extends RefCounted
## The game's colours, in one place. Values come from the approved Phase 2
## design (docs/phase2_design.md); everything that draws or styles UI reads
## them from here.

# Dark ink: rims and discs behind badges, the same in both modes.
const OBSIDIAN := Color("0B0C10")

# Backgrounds, darkest first (dark mode). Light mode swaps them (set_light).
static var BACKGROUND := Color("0B0C10")
static var SPOTLIGHT := Color("1B1710")
static var SURFACE := Color("14161C")
static var WORKBENCH := Color("1A1E27")
static var CELL := Color("222835")
static var TILE := Color("2E3546")
## Pop-up cards and their soft buttons.
static var CARD := Color("161A22")
static var SOFT_BUTTON := Color("1F2430")
static var SOFT_BUTTON_PRESSED := Color("2A3140")

# Metals.
const GOLD := Color("E8B04A")
const GOLD_LIGHT := Color("FFF0BF")
const GOLD_DARK := Color("9C6B1C")
const GOLD_INK := Color("2A1D05")
const STEEL := Color("8C97AB")
const STEEL_LIGHT := Color("E6EBF2")
const STEEL_DARK := Color("4E5666")
const CHAIN := Color("B9C2D3")

# Signals.
const KEY := Color("45C2B1")
const CORAL := Color("E8695C")

# Text.
static var TEXT := Color("EEF1F6")
static var TEXT_SECONDARY := Color("A3ACBD")
static var TEXT_TERTIARY := Color("7D879A")

# Thin gold outline used on secondary buttons and cards.
const GOLD_OUTLINE := Color(0.91, 0.69, 0.29, 0.3)


## Light mode is on (a warm off-white #FFFEFA background).
## Nodes told (on_mode_changed) when light/dark mode changes.
const MODE_GROUP := &"mode_listeners"
static var is_light: bool = false

## Every colour that changes between the modes: [dark, light]. Scene files
## keep their dark colours; apply_to_tree() swaps them through this table,
## matching by colour (alpha is kept), so the same table goes both ways.
const PAIRS: Array[Array] = [
	# Backgrounds and the screen spotlight's warm centre.
	[Color("0B0C10"), Color("FFFEFA")],
	[Color("1B1710"), Color("FFF2D9")],
	[Color("14161C"), Color("F3EFE4")],
	[Color("1A1E27"), Color("F6F2E8")],
	[Color("222835"), Color("E9E3D5")],
	[Color("2E3546"), Color("DCD5C4")],
	[Color("161A22"), Color("FFFFFC")],
	[Color("1F2430"), Color("F1ECE0")],
	[Color("2A3140"), Color("E4DDCD")],
	# Text: light greys become dark inks.
	[Color("EEF1F6"), Color("1E2230")],
	[Color("C9D0DC"), Color("394052")],
	[Color("A3ACBD"), Color("5A6274")],
	[Color("7D879A"), Color("757C8D")],
	# Pale gold and teal text deepen so they read on off-white.
	[Color("F5D79A"), Color("9C6B1C")],
	[Color("6FD6C8"), Color("1E8C7E")],
	[Color("45C2B1"), Color("1F9A8A")],
	[Color("E8B04A"), Color("B07A1E")],
	# Dim veils behind pop-ups and thin dividers.
	[Color("080A0E"), Color("EFE9DC")],
	[Color("333B4A"), Color("E2DCCF")],
	# The Home design's navy (Figma): screen, cards, borders, text, gold.
	[Color("0C1020"), Color("FFFEFA")],
	[Color("1A2138"), Color("FFFFFC")],
	[Color("151C30"), Color("F6F2E8")],
	[Color("343D58"), Color("DCD5C4")],
	[Color("252D47"), Color("F1ECE0")],
	[Color("FFF6E7"), Color("1E2230")],
	[Color("A5B0CD"), Color("5A6274")],
	[Color("F1CC85"), Color("9C6B1C")],
	# Danger (Reset): soft coral deepens so it reads on off-white.
	[Color("F08A7F"), Color("C0473B")],
]


## Switches every changeable colour to light or dark mode. Call
## GameTheme.refresh() and apply_to_tree() after it.
static func set_light(light: bool) -> void:
	var changed := light != is_light
	is_light = light
	var index := 1 if light else 0
	BACKGROUND = PAIRS[0][index]
	SPOTLIGHT = PAIRS[1][index]
	SURFACE = PAIRS[2][index]
	WORKBENCH = PAIRS[3][index]
	CELL = PAIRS[4][index]
	TILE = PAIRS[5][index]
	CARD = PAIRS[6][index]
	SOFT_BUTTON = PAIRS[7][index]
	SOFT_BUTTON_PRESSED = PAIRS[8][index]
	TEXT = PAIRS[9][index]
	TEXT_SECONDARY = PAIRS[11][index]
	TEXT_TERTIARY = PAIRS[12][index]
	if changed:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			tree.call_group(MODE_GROUP, "on_mode_changed")


## [param color] in the current mode: if it is one side of a pair, the
## current mode's side (keeping its alpha); otherwise unchanged.
static func for_mode(color: Color) -> Color:
	# A table lookup, not a search through PAIRS: this runs for every colour
	# of every control a screen builds (light mode), so it must be quick.
	if _pair_of.is_empty():
		_fill_pair_of()
	var pair: Variant = _pair_of.get(_rgb_key(roundi(color.r * 255.0), roundi(color.g * 255.0), roundi(color.b * 255.0)))
	if pair == null:
		return color
	return Color((pair as Array)[1 if is_light else 0], color.a)


## Every 8-bit colour within a step of a pair's side -> that pair (the old
## search matched within 0.006, about 1.5 steps).
static var _pair_of: Dictionary = {}


static func _fill_pair_of() -> void:
	for pair: Array in PAIRS:
		for side: int in 2:
			var c: Color = pair[side]
			var r := roundi(c.r * 255.0)
			var g := roundi(c.g * 255.0)
			var b := roundi(c.b * 255.0)
			for dr: int in [-1, 0, 1]:
				for dg: int in [-1, 0, 1]:
					for db: int in [-1, 0, 1]:
						var key := _rgb_key(r + dr, g + dg, b + db)
						# The first pair in PAIRS wins, as in the old search.
						if not _pair_of.has(key):
							_pair_of[key] = pair


static func _rgb_key(r: int, g: int, b: int) -> int:
	return ((r + 1) << 20) | ((g + 1) << 10) | (b + 1)


const FONT_COLORS: Array[StringName] = [&"font_color", &"font_outline_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_placeholder_color", &"icon_normal_color", &"icon_hover_color", &"icon_pressed_color", &"icon_focus_color"]
const BOX_NAMES: Array[StringName] = [&"panel", &"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed", &"background", &"fill"]


## Recolours [param node]'s own colour overrides, backgrounds, gradient
## spotlights and drawn content for the current mode (and its children when
## [param deep]).
static func apply_to_node(node: Node, deep: bool = true) -> void:
	if node is Control:
		var control := node as Control
		for name: StringName in FONT_COLORS:
			if control.has_theme_color_override(name):
				control.add_theme_color_override(name, for_mode(control.get_theme_color(name)))
		for name: StringName in BOX_NAMES:
			if control.has_theme_stylebox_override(name):
				var style := control.get_theme_stylebox(name)
				if PremiumCard.is_premium(style):
					PremiumCard.refresh(style as StyleBoxTexture)
				var box := style as StyleBoxFlat
				if box != null:
					box.bg_color = for_mode(box.bg_color)
					box.border_color = for_mode(box.border_color)
	if node is ColorRect:
		(node as ColorRect).color = for_mode((node as ColorRect).color)
	if node is TextureRect and (node as TextureRect).texture is GradientTexture2D:
		var gradient := ((node as TextureRect).texture as GradientTexture2D).gradient
		if gradient != null:
			var colors := gradient.colors
			for index: int in colors.size():
				colors[index] = for_mode(colors[index])
			gradient.colors = colors
	if node is CanvasItem:
		(node as CanvasItem).queue_redraw()
	if deep:
		for child: Node in node.get_children():
			apply_to_node(child, true)
