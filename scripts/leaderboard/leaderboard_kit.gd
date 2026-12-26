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
## Climbing is royal gold, falling steel blue (never green and red).
const UP := [Color("B27A14"), Color("F6CC69")]
const DOWN := [Color("66708F"), Color("A3AECF")]
const UP_STRIP := [Color("FFE9B8"), Color("4A3C1E")]
const DOWN_STRIP := [Color("E6E9F2"), Color("2C3556")]
## A tier's bar: the shares that move up, stay and move down.
const BAR_UP := [Color("D99A24"), Color("F1BE52")]
const BAR_STAY := [Color("F0DCAE"), Color("7E7560")]
const BAR_DOWN := [Color("9CA5C0"), Color("56628A")]
const NUMBER := [Color("8A560A"), Color("F6CC69")]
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

const CLOTH_CREAM := Color("FFF6E2")
const CLOTH_BROWN := Color("2E1C04")
const CLOTH_NIGHT := Color("1B2436")
const CLOTH_SEA := Color("08283C")
const CLOTH_ICE := Color("F4FCFF")
const STITCHES: Array[float] = [0.65, 0.45, 0.3]
const SCALE_SHADES: Array[float] = [1.0, 0.76, 0.54]
## My tier: all three in the tier's colour, the 1st bright, the 2nd dimmer,
## the 3rd dimmest: [top, bottom, edge, words, colours between].
const TIER_CLOTHS: Array[Array] = [
	[[Color("F6C39A"), Color("CB7B3F"), Color("8A4A1E"), CLOTH_BROWN], [Color("DDA276"), Color("A8612E"), Color("7A4019"), CLOTH_BROWN], [Color("AE7347"), Color("74401C"), Color("5A3013"), CLOTH_CREAM]],
	[[Color("FAFBFE"), Color("BCC7D8"), Color("8590A6"), CLOTH_NIGHT], [Color("D9DFEA"), Color("98A5BA"), Color("6F7B91"), CLOTH_NIGHT], [Color("AAB4C6"), Color("6B7890"), Color("525E74"), CLOTH_NIGHT]],
	[[Color("FFEBAA"), Color("F4B32E"), Color("B67D22"), CLOTH_BROWN], [Color("F4CE7B"), Color("CE9026"), Color("94651B"), CLOTH_BROWN], [Color("CF9A4B"), Color("8A5916"), Color("6A4410"), CLOTH_CREAM]],
	[[Color("A96FF2"), Color("5F25AE"), Color("E9C877"), CLOTH_CREAM], [Color("8A58CB"), Color("4B1C8C"), Color("C2A05A"), CLOTH_CREAM], [Color("6A429D"), Color("35126A"), Color("957A42"), CLOTH_CREAM]],
	[[Color("F6FEFF"), Color("3E9BD2"), Color("8FD3EE"), CLOTH_SEA, [[0.34, Color("C2EEFB")], [0.7, Color("7CCFF0")]]], [Color("CFEAF4"), Color("2A73A3"), Color("6FB2D2"), CLOTH_SEA, [[0.34, Color("8CC8E1")], [0.7, Color("4C9CC8")]]], [Color("86B6CE"), Color("143F60"), Color("5E93B0"), CLOTH_ICE, [[0.34, Color("4A86AA")], [0.7, Color("235C82")]]]],
	[[Color("E5343F"), Color("8C0D1D"), Color("F0C25C"), CLOTH_CREAM], [Color("BD2833"), Color("6F0A17"), Color("C69D48"), CLOTH_CREAM], [Color("8F1D27"), Color("4E0710"), Color("937334"), CLOTH_CREAM]],
]

## Cloths (see ClothBanner): [top, bottom, edge, stitches, words, soft words].
const CLOTHS: Dictionary[String, Array] = {
	# The ranking's first three: mythic red, royal purple, teal.
	"1": [Color("D3202F"), Color("4E0510"), Color("F0C25C"), Color("FFDF8E"), CLOTH_CREAM, CLOTH_CREAM, {"middle": [[0.55, Color("930F1E")]], "stitch": 0.8}],
	"2": [Color("7A3CC4"), Color("2A0D57"), Color("C9A75A"), Color("F3D999"), CLOTH_CREAM, CLOTH_CREAM, {"middle": [[0.55, Color("4E1F8E")]], "stitch": 0.7}],
	"3": [Color("1E8E9B"), Color("0C4A57"), Color("C9A75A"), Color("F3D999"), CLOTH_CREAM, CLOTH_CREAM, {"stitch": 0.7}],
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


## The cloth of place [param rank] in a tier's group.
static func tier_cloth(tier: int, rank: int) -> Array:
	var dim := clampi(rank, 1, 3) - 1
	var look: Array = TIER_CLOTHS[Tiers.valid(tier)][dim]
	var more := {"stitch": STITCHES[dim], "middle": look[4] if look.size() > 4 else []}
	if tier == Tiers.DIAMOND:
		more.merge({"pattern": "facets", "strength": STITCHES[dim] / STITCHES[0]})
	elif tier == Tiers.LEGEND:
		more.merge({"pattern": "scales", "strength": SCALE_SHADES[dim]})
	return [look[0], look[1], look[2], Color.WHITE, look[3], look[3], more]


## The ranking's cloth of place [param rank].
static func rank_cloth(rank: int) -> Array:
	return CLOTHS[str(rank)] if rank >= 1 and rank <= 3 else CLOTHS["navy"]


## A banner with a player on it. [param lock]: the place is on a padlock at
## the tip (the ranking's first three), else in words on the cloth.
## [param badge]: with the small badge of the player's tier.
static func player_banner(player: Dictionary, look: Array, size: Vector2, rank: int, lock: bool, badge: bool) -> ClothBanner:
	var banner := ClothBanner.new(size, look)
	if lock:
		banner.hang_lock(load("res://assets/tiers/lock_%d.webp" % rank), 44.0 if size.x > 120.0 else 34.5 if rank == 1 else 30.8)
	# Labels measure themselves only on screen.
	banner.ready.connect(_print_player.bind(banner, player, look, size.x, rank, lock, badge), CONNECT_ONE_SHOT)
	return banner


## [param into]: where the words and pictures go (the banner's face, or a
## new face rolling in, ClothBanner.change_look).
## Rolls [param player] onto [param banner] with the cloth [param look]
## (the old player rolls away under the new cloth).
static func roll_in_player(banner: ClothBanner, player: Dictionary, look: Array, rank: int, lock: bool, badge: bool, seconds: float = 1.6) -> void:
	var w := banner.face.size.x / ClothBanner.K
	banner.change_look(look, seconds, func(into: Control) -> void:
		_print_player(banner, player, look, w, rank, lock, badge, into))


static func _print_player(banner: ClothBanner, player: Dictionary, look: Array, w: float, rank: int, lock: bool, badge: bool, into: Control = null) -> void:
	var face := into if into != null else banner.face
	# Wider than the board's: the player's card.
	var u := maxf(w / 106.0, 1.0)
	var side := w * (0.883 if w > 100.0 else 0.815)
	var portrait := PlayerLook.new()
	portrait.name = "Look"
	DesignKit.place(portrait, (w - side) * 0.5, 7.1 * u, side, side, face)
	portrait.ready_to_show.connect(banner.refresh)
	portrait.dress(String(player.get("avatar", "")), String(player.get("frame", FrameCatalog.NONE)), player)
	var y := 7.6 * u + side
	country(String(player.get("country", "")), 11.1 * u, look[4], 7.0 * u, y, w - 14.0 * u, face)
	y += 18.0 * u
	name_plate(player, w * 0.04, y, w * 0.92, w * 0.204, face, look[4])
	if lock:
		y += 24.4 * u
	else:
		var tall := 25.0 if w > 100.0 else 21.0
		fitted(Tiers.place_text(rank), 900, tall * u, 12.0, look[4], 6.0, y + 19.0 * u, w - 12.0, 30.0 * u, face)
		y += (50.5 if w > 100.0 else 45.0) * u
	var points := points_text(int(player.get("points", 0)))
	var size := 13.3 * u
	var room := w - 12.0 - (26.0 if badge else 0.0)
	while size > 9.0 and width_of(points, 800, size) > room:
		size -= 0.5
	var words_w := width_of(points, 800, size) + 2.0
	var x := (w - words_w - (25.0 if badge else 0.0)) * 0.5
	if badge:
		DesignKit.place(Tiers.shine(DesignKit.picture(Tiers.small_badge(int(player.get("tier", 0)))), int(player.get("tier", 0))), x, y - 0.5, 22, 22, face).name = "TierBadge"
		x += 25.0
	text(points, 800, size, look[4], x, y, words_w, 21.0 * u, face)
	banner.set_meta("player", player)
	banner.live = has_moving_look(player)
	banner.refresh()


## True when the player's frame or plate moves.
static func has_moving_look(player: Dictionary) -> bool:
	return String(player.get("frame", FrameCatalog.NONE)) != FrameCatalog.NONE or NamePlate.SHIMMERS.has(String(player.get("plate", "")))
