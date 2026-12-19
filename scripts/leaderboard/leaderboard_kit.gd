class_name LeaderboardKit
extends RefCounted
## The leaderboard's looks (Figma "LEADERBOARD · HANGING BANNERS · GAME
## THEME"): colours as [light, dark] pairs and the parts its pages share.
## Sizes are design pixels (390 wide).
##
## Text printed on cloth keeps its colour in both modes, so those colours
## stay clear of the ones Palette swaps.

const BG := [[Color("FFFDF8"), Color("FFF6E2"), Color("FDEBC4")], [Color("0C1021"), Color("141B35"), Color("27346B")]]
const HALO := [Color(1.0, 0.85, 0.54, 0.55), Color(0.95, 0.78, 0.4, 0.3)]
const CARD := [Color("FFFFFF"), Color("1C2340")]
const LINE := [Color("F1DFBF"), Color("343D59")]
const INK := [Color("1E2230"), Color("FFF6E8")]
const SOFT := [Color("5A5E6E"), Color("C4C7DA")]
const FAINT := [Color("8A8E9C"), Color("8F9AB8")]
const GOLD_TEXT := [Color("9C6B1C"), Color("F1CC86")]
const FIELD_EDGE := [Color("E9D6A6"), Color("4A5478")]
const CHIP := [Color("FFEFCB"), Color("343D59")]
const UP := [Color("1E8A5A"), Color("5FD9A2")]
const DOWN := [Color("C9483C"), Color("F0857A")]
const RANK_DISC := [Color("FFF1D2"), Color("2A3358")]
const STAGE := [[Color("FFFFFF"), Color("FFF1D2")], [Color("1D2547"), Color("12182F")]]
const STAGE_EDGE := [Color("EDCF8C"), Color("84703F")]
const YOU := [[Color("FFF6DE"), Color("FBDD9C")], [Color("1E2A6A"), Color("0E1330")]]
const YOU_TRACK := [Color(0.79, 0.59, 0.23, 0.28), Color(1, 1, 1, 0.15)]
const SHEET := [[Color("FFFEFA"), Color("FFF6E2")], [Color("1A2244"), Color("0F1427")]]
const DIM := [Color(0.1, 0.085, 0.03, 0.5), Color(0.02, 0.027, 0.06, 0.66)]
const GOLD_TOP := Color("FFE19A")
const GOLD_LOW := Color("EDB649")
const GOLD_INK := Color("3A2406")

## Cloths: [top, bottom, edge, stitches, words, soft words].
const CLOTHS: Dictionary[String, Array] = {
	"gold": [Color("FFE7A0"), Color("EDAE35"), Color("B9822E"), Color("FFFFFF"), Color("5A3A08"), Color("6B4A12")],
	"silver": [Color("F3F6FB"), Color("B7C4D8"), Color("8C9BB2"), Color("FFFFFF"), Color("37445A"), Color("4A5870")],
	"bronze": [Color("FFE0C6"), Color("DE9560"), Color("A8632F"), Color("FFFFFF"), Color("5A2C10"), Color("6E3C1C")],
	# The player's own.
	"navy": [Color("33458F"), Color("141C46"), Color("E9B64C"), Color("F7D793"), Color("FFF3D6"), Color("D9DEF5")],
}


static func text(words: String, weight: int, size: float, color: Variant, x: float, y: float, w: float, h: float, parent: Control, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	return DesignKit.line(DesignKit.text(words, weight, size, color), x, y, w, h, parent, align)


## A label whose words must fit its width: they get smaller first.
static func fitted(words: String, weight: int, size: float, least: float, color: Variant, x: float, y: float, w: float, h: float, parent: Control, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var font := GameTheme.font(weight)
	while size > least and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(DesignKit.px(size))).x > DesignKit.px(w):
		size -= 0.5
	var label := text(words, weight, size, color, x, y, w, h, parent, align)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return label


static func width_of(words: String, weight: int, size: float) -> float:
	return GameTheme.font(weight).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(DesignKit.px(size))).x / DesignKit.K


static func gradient(from: Color, to: Color, edge: Color, corner: float, line: float = 1.0, middle := Color.TRANSPARENT) -> GradientCard:
	var card := GradientCard.new()
	card.literal = true
	card.vertical = true
	card.setup(from, to, edge, DesignKit.px(corner), maxf(DesignKit.px(line), 2.0) if edge.a > 0.0 else 0.0, middle)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card


## The page's backdrop: the game's cream (or night), full screen.
static func backdrop() -> GradientCard:
	var shades: Array = BG[0 if Palette.is_light else 1]
	var card := gradient(shades[0], shades[2], Color.TRANSPARENT, 0.0, 0.0, shades[1])
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return card


static func halo(x: float, y: float, w: float, h: float, parent: Control) -> TextureRect:
	var glow := DesignKit.picture(VaultChest.soft_texture(), DesignKit.pick(HALO))
	glow.name = "SoftHalo"
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	DesignKit.place(glow, x, y, w, h, parent)
	return glow


## The gold bar the banners hang from.
static func rod(x: float, y: float, w: float, parent: Control, ends: bool = false) -> Control:
	var bar := gradient(Color("FFF0C0"), Color("B9822E"), Color.TRANSPARENT, 4.0, 0.0, Color("E8B04C"))
	bar.name = "GoldBar"
	DesignKit.place(bar, x, y, w, 8, parent)
	if ends:
		for at: float in [x - 6.0, x + w - 8.0]:
			DesignKit.place(gradient(Color("FFE9A8"), Color("D59A2E"), Color("B9822E"), 7.0), at, y - 3.0, 14, 14, parent)
	return bar


static func pill(fill: Variant, edge: Variant, x: float, y: float, w: float, h: float, parent: Control, corner: float = -1.0) -> Panel:
	var node := DesignKit.panel(DesignKit.box(fill, edge, h * 0.5 if corner < 0.0 else corner))
	DesignKit.place(node, x, y, w, h, parent)
	return node


## The big gold button.
static func gold_button(node_name: String, words: String, x: float, y: float, w: float, parent: Control) -> Button:
	var node := DesignKit.button(node_name)
	DesignKit.place(node, x, y, w, 56, parent)
	var face := gradient(GOLD_TOP, GOLD_LOW, Color.TRANSPARENT, 20.0)
	DesignKit.place(face, 0, 0, w, 56, node)
	text(words, 900, 17, GOLD_INK, 0, 0, w, 56, node)
	press_feel(node, face)
	return node


static func link_button(node_name: String, words: String, x: float, y: float, w: float, color: Variant, parent: Control) -> Button:
	var node := DesignKit.button(node_name)
	DesignKit.place(node, x, y, w, 40, parent)
	press_feel(node, text(words, 800, 14, color, 0, 0, w, 40, node))
	return node


static func press_feel(node: BaseButton, face: CanvasItem) -> void:
	node.button_down.connect(func() -> void: face.modulate = Color(0.9, 0.9, 0.9))
	node.button_up.connect(func() -> void: face.modulate = Color.WHITE)


## The flag and the country's name, in the middle of [param w] (or from its
## left end). No country: nothing.
static func country(code: String, size: float, color: Variant, x: float, y: float, w: float, parent: Control, centred: bool = true, extra: String = "") -> void:
	var words := CountryCatalog.name_of(code) if not code.is_empty() else ""
	if not extra.is_empty():
		words = extra if words.is_empty() else "%s · %s" % [words, extra]
	if words.is_empty():
		return
	var flag_side := size * 1.22
	var flag_room := flag_side + 5.0 if not code.is_empty() else 0.0
	while size > 8.0 and width_of(words, 700, size) > w - flag_room:
		size -= 0.5
	var words_w := minf(width_of(words, 700, size) + 2.0, w - flag_room)
	var from := x + (w - flag_room - words_w) * 0.5 if centred else x
	if not code.is_empty():
		var flag := FlagBadge.new()
		flag.country = code
		DesignKit.place(flag, from, y + (18.0 - flag_side) * 0.5, flag_side, flag_side, parent)
	var label := text(words, 700, size, color, from + flag_room, y, words_w, 18, parent, HORIZONTAL_ALIGNMENT_LEFT)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


## The player's name on their plate, or plain with no plate.
static func name_plate(player: Dictionary, x: float, y: float, w: float, h: float, parent: Control, plain: Variant, centred: bool = true) -> void:
	var plate := String(player.get("plate", ""))
	if NamePlate.exists(plate):
		# With its own shimmer, as on Profile.
		var bar := NamePlate.new()
		bar.plate_id = plate
		DesignKit.place(bar, x, y, w, h, parent)
		fitted(String(player["name"]), 800, h * 0.51, 7.0, NamePlate.PLATES[plate][2], x + h * 0.45, y, w - h * 0.9, h, parent)
	else:
		fitted(String(player["name"]), 800, h * 0.65, 8.0, plain, x, y, w, h, parent, HORIZONTAL_ALIGNMENT_CENTER if centred else HORIZONTAL_ALIGNMENT_LEFT)


## A white card with a small heading over a value.
static func stat(heading: String, value: String, x: float, y: float, w: float, h: float, parent: Control, color: Variant = INK) -> Label:
	var card := pill(CARD, LINE, x, y, w, h, parent, 18.0)
	var top := (h - 42.0) * 0.5
	fitted(heading, 800, 11, 8, SOFT, 4, top, w - 8, 16, card)
	return fitted(value, 800, 16, 10, color, 4, top + 18, w - 8, 24, card)


static func points_text(points: int) -> String:
	return "%s %s" % [LeaderboardSource.commas(points), "pt" if points == 1 else "pts"]


## A banner [param w] wide, with a player on it. [param ranked]: the place
## and points under the name.
static func player_banner(player: Dictionary, cloth: String, size: Vector2, rank: int) -> ClothBanner:
	var look: Array = CLOTHS[cloth]
	var banner := ClothBanner.new(size, look)
	var w := size.x
	# Labels measure themselves only on screen.
	banner.ready.connect(_print_player.bind(banner, player, look, w, rank), CONNECT_ONE_SHOT)
	return banner


static func _print_player(banner: ClothBanner, player: Dictionary, look: Array, w: float, rank: int) -> void:
	var s := w / 120.0
	var face := banner.face
	var portrait := PlayerLook.new()
	portrait.name = "Look"
	DesignKit.place(portrait, 7.0 * s, 8.0 * s, 106.0 * s, 106.0 * s, face)
	portrait.ready_to_show.connect(banner.refresh)
	portrait.dress(String(player.get("avatar", "")), String(player.get("frame", FrameCatalog.NONE)))
	country(String(player.get("country", "")), maxf(12.5 * s, 10.5), look[4], 8.0 * s, 116.0 * s, w - 16.0 * s, face)
	name_plate(player, 4.0 * s, 136.0 * s, w - 8.0 * s, 25.0 * s, face, look[4])
	text(str(rank), 900, 32.0 * s, look[4], 0, 163.0 * s, w, 34.0 * s, face)
	fitted(points_text(int(player.get("points", 0))), 800, maxf(15.0 * s, 12.0), 9.0, look[4], 6.0 * s, 195.0 * s, w - 12.0 * s, 22.0 * s, face)
	banner.live = has_moving_look(player)
	banner.refresh()


## True when the player's frame or plate moves.
static func has_moving_look(player: Dictionary) -> bool:
	return String(player.get("frame", FrameCatalog.NONE)) != FrameCatalog.NONE or NamePlate.SHIMMERS.has(String(player.get("plate", "")))
