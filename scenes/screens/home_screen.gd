class_name HomeScreen
extends Control
## The lobby, built to the Figma "Home · v2" design (a 390-wide frame,
## scaled ×720/390): the profile chip (framed avatar, name and flag, rank
## and stars, a pencil to Customize) and Settings; the Daily card (the
## streak's flame and count, this week's flames, Play and the time
## left); CHAIN ESCAPE and its tagline; the level dial (the level number
## in a gold ring that fills toward the next Vault, the Vault chest at its
## side, how far the Vault is); the gold PLAY; and the Treasures card
## (Level Vault progress, chests opened or waiting).
## There is no level select; play only moves forward. The dial's glow
## breathes and PLAY shines; Reduce motion makes it all still.

signal play_requested
signal settings_requested
signal daily_requested
signal profile_requested
## The pencil on the avatar: dress up (avatar, frame, name plate).
signal customize_requested
## The Treasures card (the Vault) was tapped.
signal vault_requested
## The Shop bag was tapped.
signal shop_requested
## The diamonds capsule: the Shop at its diamond packs.
signal diamond_packs_requested
## The leaderboard button in the top bar.
signal leaderboard_requested

## Design pixels to screen pixels (the design frame is 390 wide).
const K := 720.0 / 390.0
## The design's colours: [light, dark].
const BG := [Color("FFFEFA"), Color("0C1020")]
const HALO := [Color("FFF0D2"), Color("1E2540")]
const CHIP := [Color(1, 1, 1, 0.85), Color("1A2138")]
const CHIP_EDGE := [Color("EBD3A0"), Color("343D58")]
const INK := [Color("1F2233"), Color("FFF6E7")]
const MUTED := [Color("8A8E9C"), Color("A5B0CD")]
const GOLD_TEXT := [Color("B58A3A"), Color("F1CC85")]
const GOLD_DEEP := [Color("9C6B1C"), Color("F1CC85")]
const STARS := [Color("8A6A2A"), Color("F1CC85")]
const TRACK := [Color("F1E4C6"), Color("2A3150")]
const FACE := [Color("FFF1D6"), Color("1A2138")]
const FACE_CORE := [Color("FFFFFF"), Color("242C48")]
const TICK_OFF := [Color("D9C69C"), Color("4A5272")]
const VIOLET := [Color("6A3FB8"), Color("C7A8FF")]
# A little deeper than the first design (2026-12-27).
const DAILY_FROM := [Color("FFE9CF"), Color("241914")]
const DAILY_TO := [Color("FFCB94"), Color("331F12")]
const DAILY_EDGE := [Color("EE9446"), Color("8A5428")]
const EMBER := [Color("C2541A"), Color("FFB074")]
const EMBER_INK := [Color("8A3E12"), Color("FFD7B0")]
const CARD_FROM := [Color("FFFEFA"), Color("1A2138")]
const CARD_TO := [Color("FFF4E2"), Color("161C30")]
const PLAY_INK := Color("2B1D08")

const STAR_ICON := preload("res://assets/home/star.svg")
const RANKING_ICON := preload("res://assets/home/leaderboard.svg")
const PLAY_ICON := preload("res://assets/icons/play_solid.svg")
const SETTINGS_ICON := preload("res://assets/home/settings_v2.svg")
const PENCIL_ICON := preload("res://assets/home/pencil_badge.svg")
const SHOP_ICON := preload("res://assets/home/shop.svg")
const FLAME_BADGE := preload("res://assets/home/flame_badge.svg")
## The Streak Treasure: a chest every this many Daily days in a row.
const STREAK_TREASURE_DAYS := 20
const FLAME_LIT := preload("res://assets/home/flame_lit.svg")
const FLAME_TODAY := preload("res://assets/home/flame_today.svg")
const FLAME_OFF := preload("res://assets/home/flame_off.svg")

## The dial's glow breathes very slowly: a calm sign of life.
const BREATH_SECONDS := 3.2
const CASCADE_STEP := 0.07
const CASCADE_SECONDS := 0.45
## The title glints now and then.
const TITLE_GLINT_EVERY := 7.0
## How far past the gold's end the chest sits on the ring (a turn's part):
## none, it rides right on the end.
const CHEST_LEAD := 0.0
## The design's dial is 232 across; on short phones it gives way.
const DIAL_MAX := 232.0
const DIAL_MIN := 150.0
## The design frame's height, and its gaps from the top down: above the
## top bar, then under it, the Daily card, the title, the dial, PLAY, the
## Treasures card (to the frame's bottom).
const DESIGN_HEIGHT := 904.0
const GAPS: Array[float] = [46.0, 24.0, 33.0, 13.0, 47.0, 20.0, 36.0, 12.0]
## Below this many design px of height, CHAIN ESCAPE and its tagline give
## their room to the dial.
const BRAND_MIN_HEIGHT := 820.0
## The wallet row's height, and the Treasures tiles'.
const WALLET_HEIGHT := 38.0
const TREASURE_HEIGHT := 84.0
const COIN_ART := preload("res://assets/coins/coin.png")
const DIAMOND_ART := preload("res://assets/coins/diamond.png")
## A light runs along the gold of the ring and the Treasures bars this often.
const SHIMMER_EVERY := 3.6
const SHIMMER_SECONDS := 1.3
## The ring's dots (the design's ten).
const TICKS := 10

var _title := MetalLabel.new()
var _glint_timer := Timer.new()
var _clock := Timer.new()
var _layout := VBoxContainer.new()
var _header := HBoxContainer.new()
var _rank_button := Button.new()
var _portrait := TextureRect.new()
var _avatar_box := Control.new()
var _frame := AnimatedFrame.new()
var _customize_button := Button.new()
var _name_label := Label.new()
var _flag := FlagBadge.new()
var _rank_pill := PanelContainer.new()
var _rank_label := Label.new()
var _stars_label := Label.new()
## Home keeps the points for Profile and the tests (the chip shows the rank).
var _points_label := Label.new()
var _settings_button := Button.new()
var _shop_button := Button.new()
var _ranking_button := Button.new()
var _ranking_pill := Panel.new()
var _ranking_label := Label.new()
var _profile_gift: GiftBadge
## The free daily gift waits in the Shop.
var _shop_gift: GiftBadge
var _shop_gift_ready: Callable
## The same gift on the coins capsule.
var _coins_gift: GiftBadge
var _settings_gift: GiftBadge
var _daily_button := Button.new()
var _daily_card := GradientCard.new()
var _daily_glow := Control.new()
var _daily_heat := GradientCard.new()
var _pill_face := GradientCard.new()
var _streak_count := Label.new()
var _streak_words := Label.new()
var _week_row := HBoxContainer.new()
var _new_pill := PanelContainer.new()
var _daily_pill := PanelContainer.new()
var _daily_pill_text := Label.new()
var _daily_pill_time := Label.new()
var _brand := VBoxContainer.new()
var _dial := Control.new()
var _dial_chest := VaultIcon.new()
var _dial_level := Label.new()
var _dial_number := Label.new()
var _vault_hint := PanelContainer.new()
var _vault_label := Label.new()
var _play_button := Button.new()
var _play_card := GradientCard.new()
var _shine := ShineSweep.new()
var _level_label := Label.new()
var _vault_pill := Button.new()
var _vault_card := GradientCard.new()
var _vault_bar := Control.new()
var _vault_steps := Label.new()
var _chest_title := Label.new()
var _chest_steps := Label.new()
var _streak_bar := Control.new()
var _streak_button := Button.new()
var _streak_days := 0
var _chest_icon := VaultIcon.new()
var _streak_card := GradientCard.new()
var _treasures := HBoxContainer.new()
var _wallet := HBoxContainer.new()
var _coins_label := Label.new()
var _diamonds_label := Label.new()
var _wallet_faces: Array[GradientCard] = []
var _shop_store: ShopStore
## Where the shimmer is along the gold (0..1), or < 0 when resting.
var _shimmer := -1.0
var _shimmer_timer := Timer.new()
var _dial_shimmer := Control.new()

var _gaps: Array[Control] = []
var _wobble := 0.0
var _edge_cover := Control.new()
var _breath: Tween
var _glow: float = 1.0
var _glow_step := 0
var _dial_glow := Node2D.new()
var _reduced_motion := false
var _light := false
var _points_text := "0 POINTS"
var _achievements_text := ""
var _rank_name := ""
var _next_level := 1
var _daily_status := "New puzzle"
var _daily_solved := false
## Levels done toward the next Vault, of how many.
var _vault_done := 0
var _vault_total := 1
var _to_open := 0


func _ready() -> void:
	_light = Palette.is_light
	draw.connect(_draw_background)
	resized.connect(queue_redraw)
	_glint_timer.wait_time = TITLE_GLINT_EVERY
	_glint_timer.timeout.connect(func() -> void: _title.play_glint(0.8))
	add_child(_glint_timer)
	_clock.wait_time = 1.0
	_clock.timeout.connect(_tick_clock)
	add_child(_clock)
	_clock.start()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", _px(16))
	margin.add_theme_constant_override("margin_right", _px(16))
	add_child(margin)
	_layout.add_theme_constant_override("separation", 0)
	margin.add_child(_layout)
	# The design's rhythm (390 x 844): each block at its y, the gaps between
	# them spacers that give way on short phones (see _fit_rhythm).
	_gap(0)
	_build_header()
	_gap(1)
	_build_wallet()
	_gap(7)
	_build_daily()
	_gap(2)
	_build_brand()
	_gap(3)
	_build_dial()
	_gap(4)
	_build_play()
	_gap(5)
	_build_treasures()
	_gap(6)
	resized.connect(_fit_rhythm)
	_shimmer_timer.wait_time = SHIMMER_EVERY
	_shimmer_timer.timeout.connect(_run_shimmer)
	add_child(_shimmer_timer)
	_tick_clock()
	set_reduced_motion(false)


func _process(_delta: float) -> void:
	if _light != Palette.is_light:
		_light = Palette.is_light
		_recolour()
	# One level to the Vault: the chest on the ring wobbles.
	if _vault_total - _vault_done == 1 and _to_open == 0 and not _reduced_motion:
		_wobble += _delta
		_dial_chest.rotation = sin(_wobble * TAU / 1.4) * 0.12 * maxf(sin(_wobble * TAU / 2.8), 0.0)
	elif _dial_chest.rotation != 0.0:
		_dial_chest.rotation = 0.0


## A spacer: the design's gap [param index] (GAPS).
func _gap(index: int) -> void:
	var spacer := Control.new()
	spacer.name = "Gap%d" % index
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.custom_minimum_size.y = _px(GAPS[index])
	_layout.add_child(spacer)
	_gaps.append(spacer)


## Fits the design to the phone: taller phones give the dial's area the
## extra room; shorter ones first close the gaps (to half), then shrink the
## dial (down to DIAL_MIN).
func _fit_rhythm() -> void:
	var gap_total := 0.0
	for g: float in GAPS:
		gap_total += g
	var short := maxf(DESIGN_HEIGHT - size.y / K, 0.0)
	var squeeze := clampf(short / gap_total, 0.0, 0.5)
	for gap: Control in _gaps:
		var index := int(String(gap.name).trim_prefix("Gap"))
		gap.custom_minimum_size.y = roundi(GAPS[index] * (1.0 - squeeze) * K)
	# Short phones: the title gives its room to the dial.
	var roomy := size.y / K >= BRAND_MIN_HEIGHT
	_brand.visible = roomy
	for gap: Control in _gaps:
		if gap.name == "Gap3":
			gap.visible = roomy


static func _px(design: float) -> int:
	return roundi(design * K)


## The mode's colour of a [light, dark] pair.
static func _c(pair: Array) -> Color:
	return pair[0] if Palette.is_light else pair[1]


## A label in Cairo at [param weight], [param size] design pixels, with
## [param spacing] (design %, as Figma's letter spacing).
func _text(label: Label, weight: int, size: float, color: Variant, align := HORIZONTAL_ALIGNMENT_LEFT, spacing: float = 0.0) -> Label:
	label.add_theme_font_override("font", GameTheme.font(weight, roundi(size * K * spacing / 100.0)))
	label.add_theme_font_size_override("font_size", _px(size))
	label.set_meta("colour", color)
	label.add_theme_color_override("font_color", _c(color) if color is Array else color)
	label.add_theme_constant_override("line_spacing", 0)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _icon(texture: Texture2D, size: Vector2) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = size * K
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


## A rounded box: [param fill], an optional [param edge].
static func _box(fill: Color, edge: Color, corner: float, pad_x: float = 0.0, pad_y: float = 0.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(2 if edge.a > 0.0 else 0)
	box.set_corner_radius_all(_px(corner))
	box.content_margin_left = _px(pad_x)
	box.content_margin_right = _px(pad_x)
	box.content_margin_top = _px(pad_y)
	box.content_margin_bottom = _px(pad_y)
	box.anti_aliasing = true
	return box


## Every state of [param button] gets [param box]; pressed is a touch darker.
static func _style_button(button: Button, box: StyleBox) -> void:
	for state: String in ["normal", "hover", "focus", "disabled", "hover_pressed"]:
		button.add_theme_stylebox_override(state, box)
	var pressed := box.duplicate()
	if pressed is StyleBoxFlat:
		(pressed as StyleBoxFlat).bg_color = (pressed as StyleBoxFlat).bg_color.darkened(0.08)
	button.add_theme_stylebox_override("pressed", pressed)


## Tests and Main look some nodes up by name.
func _unique(node: Node, unique: String) -> void:
	node.name = unique
	node.owner = self
	node.unique_name_in_owner = true


## A full-rect, click-through box inside [param parent].
func _fill(node: Control, parent: Control) -> Control:
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node


# --- Background -------------------------------------------------------------

## The design's warm ivory with a soft golden halo behind the dial (no rays).
func _draw_background() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _c(BG))
	var soft := VaultChest.soft_texture()
	var center := Vector2(size.x * 0.5, size.y * 0.5)
	if _dial.is_inside_tree() and _dial.size.x > 0.0:
		center = _dial.get_global_rect().get_center() - get_global_rect().position
	var radii := Vector2(size.x * 0.95, size.x * 0.85)
	draw_texture_rect(soft, Rect2(center - radii, radii * 2.0), false, _c(HALO))


# --- Profile chip and Settings ----------------------------------------------

func _build_header() -> void:
	_header.custom_minimum_size.y = _px(54)
	_header.add_theme_constant_override("separation", _px(8))
	_layout.add_child(_header)
	_unique(_header, "TopBar")
	# The chip (name, rank, stars) opens Profile. It is 190 wide as designed
	# and grows to fit a longer name (up to the Shop button).
	_rank_button.custom_minimum_size = Vector2(_px(190), _px(54))
	_rank_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_rank_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_header.add_child(_rank_button)
	_unique(_rank_button, "RankButton")
	_rank_button.pressed.connect(profile_requested.emit)
	_header.resized.connect(_layout_chip)
	# Inside a frame the chip has no edge: the frame's open part round the
	# portrait is painted in the chip's own colour, so the chip's gold edge
	# never shows through beside the avatar (see _draw_edge_cover).
	_edge_cover.name = "ChipEdgeCover"
	_edge_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge_cover.draw.connect(_draw_edge_cover)
	_rank_button.add_child(_edge_cover)
	# The avatar with its equipped frame, 62 at (-7, -7): past the chip's edge.
	_avatar_box.size = Vector2.ONE * _px(62)
	_avatar_box.position = -Vector2.ONE * _px(7)
	_avatar_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank_button.add_child(_avatar_box)
	_portrait.name = "Emblem"
	_portrait.texture = AvatarCatalog.BADGE_TEXTURE
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset := _px(62) * 0.14
	_portrait.offset_left = inset
	_portrait.offset_top = inset
	_portrait.offset_right = -inset
	_portrait.offset_bottom = -inset
	_avatar_box.add_child(_portrait)
	_frame.name = "Frame"
	_portrait.add_child(_frame)
	_frame.item_rect_changed.connect(_edge_cover.queue_redraw)
	_profile_gift = GiftBadge.attach(_avatar_box, _px(20))
	# The name at (55, 4), in full: the chip grows, and only a name too long
	# for the room left gets smaller (then "…").
	_text(_name_label, 900, 15, INK)
	_name_label.text = "Player"
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name_label.clip_text = true
	_rank_button.add_child(_name_label)
	_unique(_name_label, "PlayerName")
	# Sized in _layout_chip (once in the tree, so the badge lays out its flag).
	_flag.name = "HomeFlag"
	_rank_button.add_child(_flag)
	# The rank pill and stars at (55, 27).
	var stats := HBoxContainer.new()
	stats.name = "Stats"
	stats.position = Vector2(_px(55), _px(27))
	stats.add_theme_constant_override("separation", _px(6))
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank_button.add_child(stats)
	_rank_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stats.add_child(_rank_pill)
	_rank_pill.add_child(_text(_rank_label, 800, 9, GOLD_DEEP, HORIZONTAL_ALIGNMENT_CENTER, 4.0))
	_text(_stars_label, 700, 10, STARS)
	_stars_label.text = "★ 0"
	stats.add_child(_stars_label)
	_unique(_stars_label, "StarsLabel")
	_points_label.visible = false
	_points_label.text = _points_text
	stats.add_child(_points_label)
	_unique(_points_label, "PointsLabel")
	# The pencil badge in the chip's lower right corner: Customize.
	_customize_button.name = "CustomizeButton"
	_customize_button.size = Vector2.ONE * _px(20)
	_customize_button.tooltip_text = "Customize"
	_customize_button.pressed.connect(customize_requested.emit)
	_rank_button.add_child(_customize_button)
	var badge_face := GradientCard.new()
	badge_face.name = "BadgeFace"
	badge_face.vertical = true
	badge_face.literal = true
	badge_face.setup(Color("FFE29A"), Color("E8B04A"), Color("FFFEFA"), _px(10), 2.0)
	_fill(badge_face, _customize_button)
	# Fills the badge with an even inset, so it stays centred.
	var pencil := _icon(PENCIL_ICON, Vector2.ZERO)
	pencil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pad := _px(4)
	pencil.offset_left = pad
	pencil.offset_top = pad
	pencil.offset_right = -pad
	pencil.offset_bottom = -pad
	_customize_button.add_child(pencil)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(gap)
	# Shop: the design's 46 square (cream, gold edge, the bag); a gift
	# sits on its corner while the free daily gift waits.
	_build_ranking_button()
	_shop_button.custom_minimum_size = Vector2.ONE * _px(46)
	_shop_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_shop_button.tooltip_text = "Shop"
	_shop_button.pressed.connect(_on_shop)
	_header.add_child(_shop_button)
	_unique(_shop_button, "ShopButton")
	var shop_art := _icon(SHOP_ICON, Vector2.ZERO)
	shop_art.size = Vector2.ONE * _px(65)
	shop_art.position = -Vector2(_px(8), _px(9))
	_shop_button.add_child(shop_art)
	_shop_gift = GiftBadge.attach(_shop_button, _px(22), true)
	_shop_gift.plain = false
	# The gift comes back at midnight, also with Home left open.
	var clock := Timer.new()
	clock.name = "ShopGiftClock"
	clock.autostart = true
	clock.timeout.connect(refresh_shop_gift)
	add_child(clock)
	# Settings: a 46 square with the gold sliders.
	_settings_button.custom_minimum_size = Vector2.ONE * _px(46)
	_settings_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_settings_button.pressed.connect(settings_requested.emit)
	_header.add_child(_settings_button)
	_unique(_settings_button, "SettingsButton")
	_settings_gift = GiftBadge.attach(_settings_button, _px(20))
	var middle := CenterContainer.new()
	_fill(middle, _settings_button)
	middle.add_child(_icon(SETTINGS_ICON, Vector2(24, 24)))
	_style_header()


func _style_header() -> void:
	_style_button(_rank_button, _box(_c(CHIP), _c(CHIP_EDGE), 27, 0, 0))
	_style_button(_settings_button, _box(_c(CHIP), _c(CHIP_EDGE), 15, 0, 0))
	_style_button(_shop_button, StyleBoxEmpty.new())
	_rank_pill.add_theme_stylebox_override("panel", _box(Color(Color("E8B04A"), 0.18), Color.TRANSPARENT, 8, 7, 0))
	_style_button(_customize_button, StyleBoxEmpty.new())
	_layout_chip()


## Places the chip's insides as designed and sizes it to the full name:
## at least 190 wide, at most up to the Shop button. A name too long even
## then shrinks (to 11) before it is cut with "…".
func _layout_chip() -> void:
	if not is_inside_tree():
		return
	var room := _header.size.x - _px(46) * 3 - _px(8) * 4
	if room <= 0.0:
		room = _px(250)
	var flag_w := (_px(16) + _px(6)) if _flag.visible else 0
	var font := _name_label.get_theme_font("font")
	var name_x := _px(55)
	# Name end to chip end: the flag and the pencil's room.
	var tail := flag_w + _px(34)
	var fit := _px(15)
	var text_w := font.get_string_size(_name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x
	while name_x + text_w + tail > room and fit > _px(11):
		fit -= 1
		text_w = font.get_string_size(_name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x
	_name_label.add_theme_font_size_override("font_size", fit)
	var width := clampf(name_x + text_w + tail, _px(190), room)
	var name_w := minf(text_w + 2.0, width - name_x - tail)
	_rank_button.custom_minimum_size.x = width
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_name_label.position = Vector2(name_x, _px(4))
	_name_label.size = Vector2(name_w, font.get_height(fit))
	_flag.position = Vector2(name_x + name_w + _px(6), _px(9))
	_flag.size = Vector2.ONE * _px(16)
	_customize_button.position = Vector2(width - _px(27), _px(37))


## The gold leaderboard button: a small banner on its bar, and the player's
## place in their tier this week under it.
func _build_ranking_button() -> void:
	_ranking_button.custom_minimum_size = Vector2.ONE * _px(46)
	_ranking_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ranking_button.tooltip_text = "Leaderboard"
	_ranking_button.pressed.connect(leaderboard_requested.emit)
	_style_button(_ranking_button, StyleBoxEmpty.new())
	_header.add_child(_ranking_button)
	_unique(_ranking_button, "LeaderboardButton")
	var face := LeaderboardKit.gradient(Color("FFE39B"), Color("E9B14C"), Color("FFF3CF"), 15.0)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ranking_button.add_child(face)
	var icon := DesignKit.picture(RANKING_ICON)
	icon.name = "LeaderboardIcon"
	DesignKit.place(icon, 9, 6, 28, 28, _ranking_button)
	LeaderboardKit.press_feel(_ranking_button, face)
	_ranking_pill.name = "LeaderboardRank"
	_ranking_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ranking_pill.add_theme_stylebox_override("panel", DesignKit.box(Color("2B1D09"), Color("F1CC84"), 8, 1.0))
	_ranking_button.add_child(_ranking_pill)
	_ranking_pill.add_child(_ranking_label)
	set_leaderboard_rank(0)


## This week's place in the player's tier group (0 hides it).
func set_leaderboard_rank(rank: int) -> void:
	_ranking_pill.visible = rank > 0
	_ranking_label.text = LeaderboardSource.short_rank(rank)
	_text(_ranking_label, 800, 9, Color("FFE39B"), HORIZONTAL_ALIGNMENT_CENTER)
	var width := maxf(LeaderboardKit.width_of(_ranking_label.text, 800, 9) + 10.0, 26.0)
	DesignKit.place(_ranking_pill, (46.0 - width) * 0.5, 35, width, 16)
	DesignKit.place(_ranking_label, 0, -0.5, width, 16)
	_ranking_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func get_leaderboard_button() -> Button:
	return _ranking_button


func get_leaderboard_rank_text() -> String:
	return _ranking_label.text if _ranking_pill.visible else ""


func get_shop_button() -> Button:
	return _shop_button


## No Shop yet: "Shop coming soon" shows under the button for a moment.
func _on_shop() -> void:
	shop_requested.emit()


# --- Daily card -------------------------------------------------------------

func _build_daily() -> void:
	_daily_button.custom_minimum_size.y = _px(118)
	_style_button(_daily_button, StyleBoxEmpty.new())
	_daily_button.pressed.connect(daily_requested.emit)
	_layout.add_child(_daily_button)
	_unique(_daily_button, "DailyButton")
	_daily_card.name = "DailyCard"
	_daily_card.vertical = true
	_fill(_daily_card, _daily_button)
	_daily_button.button_down.connect(func() -> void: _daily_card.modulate = Color(0.93, 0.9, 0.88))
	_daily_button.button_up.connect(func() -> void: _daily_card.modulate = Color.WHITE)
	_daily_button.resized.connect(_place_daily)
	# The ember glow (90 at (-7.5, 2.5), breathing) behind the big flame.
	_daily_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_glow.draw.connect(func() -> void:
		var soft := VaultChest.soft_texture()
		var c := Vector2(_px(37.5), _px(47.5))
		var r := Vector2.ONE * _px(69) * (0.92 + 0.08 * _glow)
		_daily_glow.draw_texture_rect(soft, Rect2(c - r, r * 2.0), false, Color(Color("FF9A2E"), 0.32)))
	_fill(_daily_glow, _daily_button)
	# The heat glow along the bottom (from 66.5 down).
	_daily_heat.name = "HeatGlow"
	_daily_heat.vertical = true
	_daily_heat.literal = true
	_daily_heat.setup(Color(Color("FF9A2E"), 0.0), Color(Color("FF8A1F"), 0.14), Color.TRANSPARENT, _px(22), 0.0)
	_daily_heat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_button.add_child(_daily_heat)
	var title := _text(Label.new(), 800, 12, EMBER, HORIZONTAL_ALIGNMENT_LEFT, 14.0)
	title.text = "DAILY"
	_at(title, 14.5, 8.5, _daily_button)
	_new_pill.name = "NewPill"
	_new_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_new_pill.add_theme_stylebox_override("panel", _box(Color(Color("1E9E8A"), 0.12), Color.TRANSPARENT, 8, 0, 0))
	var new_row := HBoxContainer.new()
	new_row.add_theme_constant_override("separation", _px(4))
	new_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_new_pill.add_child(new_row)
	var new_margin := Control.new()
	new_margin.custom_minimum_size.x = _px(6) - _px(4)
	new_row.add_child(new_margin)
	var dot := Control.new()
	dot.custom_minimum_size = Vector2.ONE * _px(6)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.draw.connect(func() -> void: dot.draw_circle(dot.size * 0.5, dot.size.x * 0.5, Color("17806F") if Palette.is_light else Color("5FD3BF")))
	new_row.add_child(dot)
	var new_words := _text(Label.new(), 800, 9, [Color("17806F"), Color("5FD3BF")])
	new_words.text = "New"
	new_row.add_child(new_words)
	var new_end := Control.new()
	new_end.custom_minimum_size.x = _px(7) - _px(4)
	new_row.add_child(new_end)
	_daily_button.add_child(_new_pill)
	# The streak's flame: the same flame as the Streak Treasure's, filling
	# the design's 40 x 46.7 spot.
	var flame := _icon(FLAME_BADGE, Vector2.ZERO)
	flame.name = "DailyFlame"
	flame.size = Vector2(_px(45.4), _px(46.667))
	flame.position = Vector2(_px(10), _px(36.5))
	_daily_button.add_child(flame)
	_text(_streak_count, 900, 34, [Color("E8561C"), Color("FF9A4E")])
	_streak_count.text = "0"
	_at(_streak_count, 56.5, 28.5, _daily_button)
	_text(_streak_words, 700, 12, EMBER_INK)
	_streak_words.text = "day streak"
	_at(_streak_words, 82.5, 48.5, _daily_button)
	# This week's flames at (14.5, 84.5): 16 x 20, 21 apart.
	_week_row.add_theme_constant_override("separation", _px(21) - _px(16))
	_week_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_week_row.position = Vector2(_px(14.5), _px(84.5))
	_daily_button.add_child(_week_row)
	# Play by the right edge; the time to the next challenge under it.
	_daily_pill.name = "PlayTodayPill"
	_daily_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The pill's gradient face sits behind it (a panel would inset it).
	_pill_face.literal = true
	_pill_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_button.add_child(_pill_face)
	_daily_button.add_child(_daily_pill)
	var pill_row := HBoxContainer.new()
	pill_row.add_theme_constant_override("separation", _px(6))
	pill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_pill.add_child(pill_row)
	pill_row.add_child(_text(_daily_pill_text, 900, 12, Color.WHITE))
	# "Next challenge in 08:14:22" under the pill, on the week flames' line.
	_daily_pill_time.name = "NextChallenge"
	_text(_daily_pill_time, 700, 11.5, EMBER_INK, HORIZONTAL_ALIGNMENT_RIGHT)
	_daily_button.add_child(_daily_pill_time)

	_style_daily()
	set_daily_week([], false)


## A label placed with its top-left at design ([param x], [param y]) in
## [param parent], as Figma places text (top of the line box).
func _at(label: Label, x: float, y: float, parent: Control) -> Label:
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.position = Vector2(_px(x), _px(y))
	parent.add_child(label)
	label.reset_size()
	return label


## The parts whose place follows the card's width or the streak's digits.
func _place_daily() -> void:
	var w := _daily_button.size.x
	_daily_heat.position = Vector2(0, _px(66.5))
	_daily_heat.size = Vector2(w, _daily_button.size.y - _px(66.5))
	_new_pill.reset_size()
	_new_pill.position = Vector2(w - _px(14.5) - _new_pill.size.x, _px(10.5))
	_daily_pill.reset_size()
	_daily_pill.position = Vector2(w - _px(14.5) - _daily_pill.size.x, _px(48.5))
	_daily_pill_time.reset_size()
	# Solved: just the time, centred under the pill; else "Ends in" to the right.
	var time_x := w - _px(14.5) - _daily_pill_time.size.x
	if _daily_solved:
		time_x = _daily_pill.position.x + (_daily_pill.size.x - _daily_pill_time.size.x) * 0.5
	_daily_pill_time.position = Vector2(time_x, _px(94.5) - _daily_pill_time.size.y * 0.5)
	_pill_face.position = _daily_pill.position
	_pill_face.size = _daily_pill.size
	_streak_count.reset_size()
	_streak_words.position.x = _streak_count.position.x + _streak_count.size.x + _px(4)


func _style_daily() -> void:
	_daily_card.setup(_c(DAILY_FROM), _c(DAILY_TO), _c(DAILY_EDGE), _px(22), 2.0)
	# Play: an ember gradient pill (FF9A2E → E8601C); solved: green.
	var pill := _box(Color("2FA36B") if _daily_solved else Color.TRANSPARENT, Color.TRANSPARENT, 13, 18, 4)
	_daily_pill.add_theme_stylebox_override("panel", pill)
	_pill_face.visible = not _daily_solved
	_pill_face.setup(Color("FF9A2E"), Color("E8601C"), Color.TRANSPARENT, _px(13), 0.0)


## This week's flames: [param week] as DailyStore.week (seven days ending
## today); [param solved_today] lights today's.
func set_daily_week(week: Array[Dictionary], solved_today: bool) -> void:
	_daily_solved = solved_today
	for child: Node in _week_row.get_children():
		child.queue_free()
	# The flames fill from the left: the days solved before today, then
	# today (lit once solved, waiting until then), then the unlit rest.
	var lit := 0
	for index: int in mini(week.size(), 7):
		var day: Dictionary = week[index]
		if bool(day.get("solved", false)) and not bool(day.get("is_today", false)):
			lit += 1
	lit = mini(lit, 6)
	for index: int in 7:
		var texture := FLAME_OFF
		if index < lit:
			texture = FLAME_LIT
		elif index == lit:
			texture = FLAME_LIT if solved_today else FLAME_TODAY
		_week_row.add_child(_icon(texture, Vector2(16, 20)))
	_new_pill.visible = not solved_today
	_week_row.reset_size()
	_style_daily()
	_tick_clock()
	_place_daily.call_deferred()


## The streak on the Daily card ([param days] in a row).
func set_daily_streak(days: int) -> void:
	_streak_count.text = str(days)
	_place_daily.call_deferred()
	_streak_days = days
	_refresh_chests()
	_streak_words.text = "day streak" if days != 1 else "day streak"


## [param status] e.g. "New puzzle", "Solved", "5-day streak".
func set_daily_status(status: String) -> void:
	_daily_status = status
	if status == "Solved" and not _daily_solved:
		_daily_solved = true
		_new_pill.visible = false
		_style_daily()
	_tick_clock()


## Once a second: the time left to play today, or until the next puzzle.
func _tick_clock() -> void:
	var seconds := DailyDate.seconds_until_tomorrow()
	# The pill says what to do; the time sits under it: how long today's
	# puzzle is left to play, or (solved) when the next one comes.
	var clock := "%02d:%02d:%02d" % [seconds / 3600, (seconds % 3600) / 60, seconds % 60]
	_daily_pill_text.text = "Solved ✓" if _daily_solved else "Play today"
	_daily_pill_time.text = clock if _daily_solved else "Ends in: %s" % clock
	if is_inside_tree():
		_place_daily.call_deferred()


func get_daily_status() -> String:
	return _daily_status


func get_daily_button() -> Button:
	return _daily_button


# --- Brand ------------------------------------------------------------------

func _build_brand() -> void:
	_brand.add_theme_constant_override("separation", -_px(8))
	_brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layout.add_child(_brand)
	_unique(_brand, "Hero")
	_title.name = "Title"
	_title.text = "CHAIN ESCAPE"
	_title.add_theme_font_override("font", GameTheme.font(900, roundi(30 * K * 0.06)))
	_title.add_theme_font_size_override("font_size", _px(30))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.add_child(_title)
	var tagline := HBoxContainer.new()
	tagline.name = "Tagline"
	tagline.alignment = BoxContainer.ALIGNMENT_CENTER
	tagline.add_theme_constant_override("separation", _px(8))
	tagline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.add_child(tagline)
	for side: int in 3:
		if side == 1:
			var words := _text(Label.new(), 800, 10, GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 22.0)
			words.text = "EVERY LOCK HAS A KEY"
			tagline.add_child(words)
			continue
		var rule := Control.new()
		rule.custom_minimum_size = Vector2(_px(26), _px(2))
		rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var flip := side == 2
		rule.draw.connect(func() -> void:
			var steps := 12
			for i: int in steps:
				var t := (i + 0.5) / steps
				var a := t if not flip else 1.0 - t
				rule.draw_rect(Rect2(rule.size.x * i / steps, 0, rule.size.x / steps + 0.5, rule.size.y), Color(Color("E8B04A"), a)))
		tagline.add_child(rule)


# --- Level dial -------------------------------------------------------------

func _build_dial() -> void:
	_dial.name = "Logo"
	_dial.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dial.custom_minimum_size.y = _px(DIAL_MIN)
	_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dial.draw.connect(_draw_dial)
	_dial.draw.connect(_dial_glow.queue_redraw)
	_dial_glow.show_behind_parent = true
	_dial_glow.draw.connect(_draw_dial_glow)
	_dial.add_child(_dial_glow)
	_dial_shimmer.name = "RingShimmer"
	_dial_shimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dial_shimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dial_shimmer.draw.connect(_draw_ring_shimmer)
	_dial.add_child(_dial_shimmer)
	_dial.resized.connect(_place_dial)
	_dial.item_rect_changed.connect(queue_redraw)
	_layout.add_child(_dial)
	_text(_dial_level, 800, 12, GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 24.0)
	_dial_level.text = "LEVEL"
	_dial_level.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_dial.add_child(_dial_level)
	_text(_dial_number, 900, 64, [Color.BLACK, INK[1]], HORIZONTAL_ALIGNMENT_CENTER)
	_dial_number.name = "LevelNumber"
	_dial_number.text = "1"
	_dial_number.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_dial.add_child(_dial_number)
	_vault_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dial.add_child(_vault_hint)
	_vault_hint.add_child(_text(_vault_label, 700, 11, VIOLET, HORIZONTAL_ALIGNMENT_CENTER))
	_vault_label.name = "VaultHint"
	_dial_chest.show = VaultIcon.Show.CHEST
	_dial_chest.chest_state = VaultIcon.ChestState.NEXT
	_dial_chest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dial.add_child(_dial_chest)
	_style_dial()


func _style_dial() -> void:
	_vault_hint.add_theme_stylebox_override("panel", _box(Color(Color("9B6BE8"), 0.10 if Palette.is_light else 0.22), Color.TRANSPARENT, 10, 10, 2))


## The dial's side: as in the design where it fits, smaller on short phones.
func _dial_side() -> float:
	return clampf(minf(_dial.size.x, _dial.size.y), _px(DIAL_MIN), _px(DIAL_MAX))


## The ring's box (232 design across at most) in the dial's middle, and
## design pixels inside it.
func _ring_box() -> Rect2:
	var side := _dial_side()
	return Rect2(_dial.size * 0.5 - Vector2.ONE * side * 0.5, Vector2.ONE * side)


## The words as designed, from the ring's top: LEVEL at 45, the number at
## 55, the Vault hint at 167; the chest rides the ring (see _chest_angle).
func _place_dial() -> void:
	var box := _ring_box()
	var s := box.size.x / DIAL_MAX
	var k := s / K
	_dial_level.add_theme_font_size_override("font_size", roundi(_px(12) * k))
	_dial_number.add_theme_font_size_override("font_size", roundi(_px(64) * k))
	_vault_label.add_theme_font_size_override("font_size", roundi(_px(11) * maxf(k, 0.85)))
	for label: Label in [_dial_level, _dial_number]:
		label.reset_size()
		label.size.x = box.size.x
	_dial_level.position = box.position + Vector2(3.0 * s, 45.0 * s)
	_dial_number.position = box.position + Vector2(1.5 * s, 55.0 * s)
	_vault_hint.reset_size()
	_vault_hint.position = box.position + Vector2((box.size.x - _vault_hint.size.x) * 0.5, 167.0 * s)
	_place_chest()
	_dial.queue_redraw()


## The Vault chest (30 wide) rides the ring right on the gold's end, so it
## moves round as the levels to the Vault are done.
func _place_chest() -> void:
	var box := _ring_box()
	var s := box.size.x / DIAL_MAX
	var part := clampf(float(_vault_done) / maxf(_vault_total, 1), 0.0, 1.0)
	var angle := -PI * 0.5 + TAU * (part + CHEST_LEAD)
	var center := box.get_center() + Vector2.from_angle(angle) * 100.0 * s
	_dial_chest.size = Vector2.ONE * 30.0 * s
	_dial_chest.pivot_offset = _dial_chest.size * 0.5
	_dial_chest.position = center - _dial_chest.size * 0.5


## The soft light behind the dial breathes. (On its own, so the dial itself is
## painted only when it changes.)
func _draw_dial_glow() -> void:
	var box := _ring_box()
	var reach := Vector2.ONE * 155.0 * box.size.x / DIAL_MAX * (0.96 + 0.04 * _glow)
	_dial_glow.draw_texture_rect(VaultChest.soft_texture(), Rect2(box.get_center() - reach, reach * 2.0), false, Color(Color("F2C766"), (0.42 if Palette.is_light else 0.2) * (0.85 + 0.15 * _glow)))


## The ring as drawn in Figma (232 box): the face (r 112, white heart to
## cream, a 1.5 gold edge), the track (r 100, 12 wide), the gold from the top
## clockwise with round ends (light gold top left to deep gold bottom
## right), and ten dots, cream where the gold has passed.
func _draw_dial() -> void:
	var box := _ring_box()
	var s := box.size.x / DIAL_MAX
	var center := box.get_center()
	# The face: a radial gradient, white at (116, 89) to cream at 134.4, as one
	# mesh of rings (discs painted over each other cost a phone 28 layers).
	var heart := box.position + Vector2(116.0, 89.12) * s
	var rings := 14
	var sides := 64
	var points := PackedVector2Array([heart])
	var colors := PackedColorArray([_c(FACE_CORE)])
	var corners := PackedInt32Array()
	for i: int in range(1, rings + 1):
		var out := float(i) / rings
		for side: int in sides:
			points.append(center + (heart - center) * (1.0 - out) + Vector2.from_angle(TAU * side / sides) * 112.0 * s * out)
			colors.append(_c(FACE_CORE).lerp(_c(FACE), out * 0.95))
			var here := 1 + (i - 1) * sides + side
			var next := 1 + (i - 1) * sides + (side + 1) % sides
			if i == 1:
				corners.append_array([0, here, next])
			else:
				corners.append_array([here - sides, here, next, here - sides, next, next - sides])
	RenderingServer.canvas_item_add_triangle_array(_dial.get_canvas_item(), corners, points, colors)
	_dial.draw_arc(center, 112.0 * s, 0.0, TAU, 96, _c(CHIP_EDGE), maxf(1.5 * s, 1.0), true)
	var ring := 100.0 * s
	var width := 12.0 * s
	_dial.draw_arc(center, ring, 0.0, TAU, 96, _c(TRACK), width, true)
	var part := clampf(float(_vault_done) / maxf(_vault_total, 1), 0.0, 1.0)
	if part > 0.0:
		# The gold's shade follows the design's diagonal gradient.
		var from := box.position + Vector2(20.9, 16.0) * s
		var axis := (Vector2(220.839, 211.046) - Vector2(20.9, 16.0)) * s
		var shade := func(point: Vector2) -> Color:
			return Color("FFE29A").lerp(Color("C08E3A"), clampf((point - from).dot(axis) / axis.length_squared(), 0.0, 1.0))
		var pieces := maxi(int(96 * part), 2)
		var arc := PackedVector2Array()
		var shades := PackedColorArray()
		for i: int in pieces + 1:
			arc.append(center + Vector2.from_angle(-PI * 0.5 + TAU * part * i / pieces) * ring)
			shades.append(shade.call(arc[i]))
		_dial.draw_polyline_colors(arc, shades, width, true)
		# Round ends.
		var start := center + Vector2.from_angle(-PI * 0.5) * ring
		var end := center + Vector2.from_angle(-PI * 0.5 + TAU * part) * ring
		_dial.draw_circle(start, width * 0.5, shade.call(start))
		_dial.draw_circle(end, width * 0.5, shade.call(end))
	# The dots (r 2.2): cream where the gold has passed.
	for i: int in TICKS:
		var at := float(i) / TICKS
		var point := center + Vector2.from_angle(-PI * 0.5 + TAU * at) * ring
		var lit := at < part - 0.001 or part >= 1.0
		_dial.draw_circle(point, 2.2 * s, Color("FFF8E0") if lit else _c(TICK_OFF))


## [param distance] levels to the next Vault (0: the next level is it);
## [param to_open] chests won and waiting to be opened.
func set_vault(distance: int, to_open: int) -> void:
	_to_open = to_open
	if to_open > 0:
		_vault_label.text = "Open your chest" if to_open == 1 else "Open %d chests" % to_open
	elif distance <= 0:
		_vault_label.text = "Next level is a Vault"
	else:
		_vault_label.text = "Vault in %d %s" % [distance, "level" if distance == 1 else "levels"]
	_refresh_chests()
	if is_inside_tree():
		_place_dial.call_deferred()


## The ring and the Treasures card: [param done] of [param total] levels
## toward the next Vault; [param opened] chests opened so far.
func set_vault_progress(done: int, total: int, opened: int) -> void:
	_vault_total = maxi(total, 1)
	_vault_done = clampi(done, 0, _vault_total)
	_vault_steps.text = "%d / %d levels" % [_vault_done, _vault_total]
	_chest_steps.set_meta("opened", opened)
	_refresh_chests()
	_place_chest()
	_dial.queue_redraw()
	_vault_bar.queue_redraw()


func _refresh_chests() -> void:
	_chest_steps.text = "Day %d / %d" % [_treasure_day(), STREAK_TREASURE_DAYS]
	_streak_bar.queue_redraw()


## The day reached toward the next Streak Treasure (1–20; 0 with no streak).
func _treasure_day() -> int:
	return 0 if _streak_days <= 0 else (_streak_days - 1) % STREAK_TREASURE_DAYS + 1


func get_streak_treasure_text() -> String:
	return _chest_steps.text


func get_streak_treasure_button() -> Button:
	return _streak_button


func get_vault_pill() -> Button:
	return _vault_pill


func get_vault_text() -> String:
	return _vault_label.text


# --- PLAY -------------------------------------------------------------------

func _build_play() -> void:
	var holder := MarginContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_constant_override("margin_left", -_px(1))
	_layout.add_child(holder)
	_play_button.custom_minimum_size = Vector2(0, _px(64))
	for state: String in ["normal", "hover", "focus", "disabled", "hover_pressed", "pressed"]:
		_play_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_play_button.pressed.connect(play_requested.emit)
	_play_button.button_down.connect(func() -> void: _play_card.modulate = Color(0.92, 0.9, 0.86))
	_play_button.button_up.connect(func() -> void: _play_card.modulate = Color.WHITE)
	holder.add_child(_play_button)
	_unique(_play_button, "PlayButton")
	_play_card.vertical = true
	_play_card.literal = true
	_play_card.setup(Color("FFE29A"), Color("E8B04A"), Color.TRANSPARENT, _px(22), 0.0)
	_fill(_play_card, _play_button)
	var row := HBoxContainer.new()
	_fill(row, _play_button)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", _px(10))
	var arrow := _icon(PLAY_ICON, Vector2(18, 20))
	arrow.self_modulate = PLAY_INK
	row.add_child(arrow)
	var play := _text(Label.new(), 900, 24, PLAY_INK, HORIZONTAL_ALIGNMENT_CENTER, 10.0)
	play.name = "PlayLabel"
	play.text = "PLAY"
	row.add_child(play)
	# The level line lives on the dial; this keeps it for Main and tests.
	_level_label.visible = false
	_level_label.text = "LEVEL 1"
	_play_button.add_child(_level_label)
	_unique(_level_label, "LevelLabel")
	_shine.modulate.a = 0.5
	_play_card.clip_contents = true
	_play_card.add_child(_shine)


## [param upcoming] is e.g. "VAULT IN 8" or "VAULT CHALLENGE" (optional).
func set_next_level(level_number: int, upcoming: String = "") -> void:
	_next_level = level_number
	_dial_number.text = str(level_number)
	_level_label.text = "LEVEL %d" % level_number
	if not upcoming.is_empty():
		_level_label.text += "  ·  " + upcoming


func get_play_button() -> Button:
	return _play_button


func get_level_text() -> String:
	return _level_label.text


# --- Treasures --------------------------------------------------------------

## Two tiles side by side (redesigned 2026-12-27): the Level Vault (opens
## the Vault) and the Streak Treasure (opens the Daily). Each: its chest on
## a soft disc in its colour, the name and how far, and a full-width bar the
## shimmer runs along.
func _build_treasures() -> void:
	_treasures.name = "Treasures"
	_treasures.add_theme_constant_override("separation", _px(10))
	_treasures.custom_minimum_size.y = _px(TREASURE_HEIGHT)
	_treasures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layout.add_child(_treasures)
	_vault_pill.pressed.connect(vault_requested.emit)
	_treasure_tile(_vault_pill, _vault_card, "VaultPill", Color("8A5CE0"))
	_unique(_vault_pill, "VaultPill")
	var vault_icon := VaultIcon.new()
	vault_icon.show = VaultIcon.Show.CHEST
	vault_icon.chest_state = VaultIcon.ChestState.CLOSED
	vault_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vault_icon.size = Vector2.ONE * _px(36)
	vault_icon.position = Vector2(_px(14), _px(13))
	_vault_pill.add_child(vault_icon)
	var vault_title := _text(Label.new(), 900, 12.5, INK)
	vault_title.text = "Level Vault"
	_at(vault_title, 60, 13, _vault_pill)
	_at(_text(_vault_steps, 700, 10.5, VIOLET), 60, 31, _vault_pill)
	_bar(_vault_bar, _vault_pill, func() -> float: return float(_vault_done) / maxf(_vault_total, 1), Color("B48CF0"), Color("6A3FB8"))
	# The Streak Treasure: the flame with a tiny chest at its lower right.
	_streak_button.name = "StreakTreasureButton"
	_streak_button.pressed.connect(daily_requested.emit)
	_treasure_tile(_streak_button, _streak_card, "StreakTreasureButton", Color("FF8A1F"))
	var flame := _icon(FLAME_BADGE, Vector2.ZERO)
	flame.name = "StreakTreasureFlame"
	flame.size = Vector2(_px(32), _px(33))
	flame.position = Vector2(_px(15), _px(13))
	_streak_button.add_child(flame)
	_chest_icon.name = "StreakTreasureChest"
	_chest_icon.show = VaultIcon.Show.CHEST
	_chest_icon.chest_state = VaultIcon.ChestState.CLOSED
	_chest_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chest_icon.size = Vector2.ONE * _px(14)
	_chest_icon.position = Vector2(_px(36), _px(35))
	_streak_button.add_child(_chest_icon)
	_chest_title.text = "Streak Treasure"
	_at(_text(_chest_title, 900, 12.5, INK), 60, 13, _streak_button)
	_at(_text(_chest_steps, 700, 10.5, EMBER), 60, 31, _streak_button)
	_bar(_streak_bar, _streak_button, func() -> float: return float(_treasure_day()) / STREAK_TREASURE_DAYS, Color("FFD15C"), Color("FF8A1F"))
	_style_treasures()
	_refresh_chests()


## One Treasures tile: [param button] over its [param card], and the soft
## disc in [param accent] behind its chest.
func _treasure_tile(button: Button, card: GradientCard, node_name: String, accent: Color) -> void:
	button.name = node_name
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = _px(TREASURE_HEIGHT)
	_style_button(button, StyleBoxEmpty.new())
	_treasures.add_child(button)
	card.vertical = true
	_fill(card, button)
	button.button_down.connect(func() -> void: card.modulate = Color(0.93, 0.92, 0.9))
	button.button_up.connect(func() -> void: card.modulate = Color.WHITE)
	var disc := Control.new()
	disc.name = "Disc"
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.position = Vector2(_px(8), _px(7))
	disc.size = Vector2.ONE * _px(48)
	disc.draw.connect(func() -> void:
		var c := disc.size * 0.5
		disc.draw_circle(c, c.x, Color(accent, 0.12 if Palette.is_light else 0.2))
		disc.draw_circle(c, c.x * 0.78, Color(accent, 0.12 if Palette.is_light else 0.18)))
	button.add_child(disc)


## A full-width 8-high bar along a tile's foot: a track, filled by
## [param part] with a left-to-right gradient; the shimmer runs along it.
func _bar(bar: Control, tile: Control, part: Callable, from: Color, to: Color) -> void:
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.anchor_right = 1.0
	bar.offset_left = _px(14)
	bar.offset_right = -_px(14)
	bar.offset_top = _px(62)
	bar.offset_bottom = _px(70)
	bar.draw.connect(func() -> void: _draw_bar(bar, float(part.call()), from, to))
	tile.add_child(bar)


func _draw_bar(bar: Control, part: float, from: Color, to: Color) -> void:
	var h := bar.size.y
	var r := h * 0.5
	var track := StyleBoxFlat.new()
	track.bg_color = _c(TRACK)
	track.set_corner_radius_all(roundi(r))
	track.anti_aliasing = true
	bar.draw_style_box(track, Rect2(Vector2.ZERO, bar.size))
	var w := maxf(bar.size.x * clampf(part, 0.0, 1.0), h)
	if part <= 0.0:
		return
	# Round ends in their colours, the gradient between them.
	bar.draw_circle(Vector2(r, r), r, from, true, -1.0, true)
	bar.draw_circle(Vector2(w - r, r), r, to, true, -1.0, true)
	bar.draw_polygon(PackedVector2Array([Vector2(r, 0), Vector2(w - r, 0), Vector2(w - r, h), Vector2(r, h)]), PackedColorArray([from, to, to, from]))
	# The shimmer: a soft white band crossing the filled part.
	if _shimmer >= 0.0 and w > h * 2.0:
		var band := maxf(w * 0.28, h * 3.0)
		var x := lerpf(-band, w + band, _shimmer)
		var left := clampf(x - band * 0.5, r, w - r)
		var mid := clampf(x, r, w - r)
		var right := clampf(x + band * 0.5, r, w - r)
		var clear := Color(1, 1, 1, 0.0)
		var lit := Color(1, 1, 1, 0.6)
		if mid > left:
			bar.draw_polygon(PackedVector2Array([Vector2(left, 0), Vector2(mid, 0), Vector2(mid, h), Vector2(left, h)]), PackedColorArray([clear, lit, lit, clear]))
		if right > mid:
			bar.draw_polygon(PackedVector2Array([Vector2(mid, 0), Vector2(right, 0), Vector2(right, h), Vector2(mid, h)]), PackedColorArray([lit, clear, clear, lit]))


func _style_treasures() -> void:
	for card: GradientCard in [_vault_card, _streak_card]:
		card.setup(_c(CARD_FROM), _c(CARD_TO), _c(CHIP_EDGE), _px(20), 2.0)
	for tile: Control in [_vault_pill, _streak_button]:
		var disc := tile.get_node_or_null("Disc") as Control
		if disc != null:
			disc.queue_redraw()


# --- Wallet -----------------------------------------------------------------

## Coins and diamonds, two cream capsules side by side above the Daily card;
## each opens the Shop (a gold "+" at its end).
func _build_wallet() -> void:
	_wallet.name = "Wallet"
	_wallet.add_theme_constant_override("separation", _px(10))
	_wallet.custom_minimum_size.y = _px(WALLET_HEIGHT)
	_wallet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layout.add_child(_wallet)
	var coins := _wallet_capsule(COIN_ART, _coins_label, "WalletCoins")
	# The daily check-in waits in the Shop: the same gift as on the Shop button.
	_coins_gift = GiftBadge.attach(coins, _px(20), true)
	_coins_gift.name = "CoinsGift"
	_coins_gift.plain = false
	_wallet_capsule(DIAMOND_ART, _diamonds_label, "WalletDiamonds")
	_style_wallet()


func _wallet_capsule(art: Texture2D, value: Label, node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.tooltip_text = "Shop"
	_style_button(button, StyleBoxEmpty.new())
	# Coins open the Shop (the check-in waits there); diamonds, its packs.
	button.pressed.connect(diamond_packs_requested.emit if node_name == "WalletDiamonds" else shop_requested.emit)
	_wallet.add_child(button)
	var face := GradientCard.new()
	face.vertical = true
	_fill(face, button)
	_wallet_faces.append(face)
	button.button_down.connect(func() -> void: face.modulate = Color(0.93, 0.92, 0.9))
	button.button_up.connect(func() -> void: face.modulate = Color.WHITE)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = _px(6)
	row.offset_right = -_px(6)
	row.add_theme_constant_override("separation", _px(8))
	button.add_child(row)
	var icon := _icon(art, Vector2(28, 28))
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	row.add_child(icon)
	_text(value, 900, 15, INK)
	value.name = node_name + "Value"
	value.text = "0"
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(value)
	var plus := Control.new()
	plus.name = "Plus"
	plus.custom_minimum_size = Vector2.ONE * _px(24)
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plus.draw.connect(func() -> void:
		var centre := plus.size * 0.5
		var r := plus.size.x * 0.5
		plus.draw_circle(centre, r, Color("C98A2A"))
		plus.draw_circle(centre, r - 2.0, Color("E9B14C"))
		plus.draw_circle(centre - Vector2(0, r * 0.16), r - 4.0, Color("FFDE88"))
		var arm := r * 0.42
		var ink := Color("5A3A0C")
		plus.draw_line(centre - Vector2(arm, 0), centre + Vector2(arm, 0), ink, 3.5, true)
		plus.draw_line(centre - Vector2(0, arm), centre + Vector2(0, arm), ink, 3.5, true))
	row.add_child(plus)
	return button


func _style_wallet() -> void:
	for face: GradientCard in _wallet_faces:
		face.setup(_c(CARD_FROM), _c(CARD_TO), _c(CHIP_EDGE), _px(19), 2.0)


## The coins and diamonds held.
func set_wallet(coins: int, diamonds: int) -> void:
	_coins_label.text = AchievementsScreen.with_commas(coins)
	_diamonds_label.text = AchievementsScreen.with_commas(diamonds)


## Keeps the wallet in step with [param shop] while Home is shown.
func watch_wallet(shop: ShopStore) -> void:
	_shop_store = shop
	set_wallet(shop.coins(), shop.diamonds())
	shop.changed.connect(_on_wallet_changed)


func _on_wallet_changed() -> void:
	if _shop_store != null:
		set_wallet(_shop_store.coins(), _shop_store.diamonds())


func get_wallet_text() -> String:
	return "%s %s" % [_coins_label.text, _diamonds_label.text]


# --- Shimmer ----------------------------------------------------------------

## A light runs once along the ring's gold and the Treasures bars.
func _run_shimmer() -> void:
	if _reduced_motion or not is_visible_in_tree():
		return
	FramePacer.wake(SHIMMER_SECONDS + 0.1)
	var run := create_tween()
	run.tween_method(_set_shimmer, 0.0, 1.0, SHIMMER_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	run.tween_callback(_set_shimmer.bind(-1.0))


func _set_shimmer(value: float) -> void:
	_shimmer = value
	_dial_shimmer.queue_redraw()
	_vault_bar.queue_redraw()
	_streak_bar.queue_redraw()


func is_shimmering() -> bool:
	return _shimmer >= 0.0


## The ring's shimmer: a short bright run of light along the gold.
func _draw_ring_shimmer() -> void:
	var part := clampf(float(_vault_done) / maxf(_vault_total, 1), 0.0, 1.0)
	if _shimmer < 0.0 or part <= 0.0:
		return
	var box := _ring_box()
	var s := box.size.x / DIAL_MAX
	var center := box.get_center()
	var ring := 100.0 * s
	var width := 12.0 * s * 0.7
	# The light's head moves from the gold's start to past its end.
	var span := maxf(part * 0.35, 0.04)
	var head := lerpf(0.0, part + span, _shimmer)
	var from := maxf(head - span, 0.0)
	var to := minf(head, part)
	if to <= from:
		return
	var pieces := 24
	var arc := PackedVector2Array()
	var shades := PackedColorArray()
	for i: int in pieces + 1:
		var t := lerpf(from, to, float(i) / pieces)
		arc.append(center + Vector2.from_angle(-PI * 0.5 + TAU * t) * ring)
		# Brightest at the head, fading behind it.
		var near := 1.0 - clampf((head - t) / span, 0.0, 1.0)
		shades.append(Color(1, 1, 1, 0.75 * near * near))
	_dial_shimmer.draw_polyline_colors(arc, shades, width, true)


# --- Player -----------------------------------------------------------------

## Rank and points.
func set_points(points: int) -> void:
	var rank := Rank.for_points(points)
	_rank_name = String(rank["name"]).to_upper()
	_rank_label.text = String(rank["name"])
	_points_text = "%d %s" % [points, "POINT" if points == 1 else "POINTS"]
	_points_label.text = _points_text
	if rank["next_points"] >= 0:
		_rank_button.tooltip_text = "%d points to %s" % [int(rank["next_points"]) - points, rank["next_name"]]


func set_profile(player_name: String) -> void:
	_name_label.text = player_name
	_layout_chip()


## The premium animated frame around the portrait (FrameCatalog id).
func set_frame(frame_id: String) -> void:
	_frame.frame_id = frame_id
	_frame.visible = frame_id != FrameCatalog.NONE
	_place_portrait()
	_frame.fit_around(_portrait, 1.0)


## Behind a frame: its hole and the open band round it (to 1.3 x the
## hole's radius, under the frame's own border) in the chip's colour; a
## disc for round frames, a square for square ones (their corners are solid).
func _draw_edge_cover() -> void:
	if not _frame.visible:
		return
	var frame := FrameCatalog.find(_frame.frame_id)
	if not frame.has("hole"):
		return
	var hole: Vector3 = frame["hole"]
	var box := _frame.get_global_rect()
	box.position -= _edge_cover.get_global_rect().position
	var center := box.position + Vector2(hole.x, hole.y) * box.size.x
	var r := hole.z * box.size.x * 1.3
	var fill := Color("FFFFFE") if Palette.is_light else Color(_c(CHIP), 1.0)
	if _frame_is_square(String(frame.get("texture", ""))):
		_edge_cover.draw_rect(Rect2(center - Vector2.ONE * r, Vector2.ONE * r * 2.0), fill)
	else:
		_edge_cover.draw_circle(center, r, fill, true, -1.0, true)


## A frame is square when its picture is solid near a corner.
static var _square_frames: Dictionary[String, bool] = {}
static func _frame_is_square(path: String) -> bool:
	if path.is_empty():
		return false
	if not _square_frames.has(path):
		var texture := load(path) as Texture2D
		var image := texture.get_image() if texture != null else null
		var square := false
		if image != null:
			if image.is_compressed():
				image.decompress()
			var at := Vector2i(roundi(image.get_width() * 0.08), roundi(image.get_height() * 0.5))
			square = image.get_pixelv(at).a > 0.5 and image.get_pixel(roundi(image.get_width() * 0.12), roundi(image.get_height() * 0.12)).a > 0.5
		_square_frames[path] = square
	return _square_frames[path]


## The avatar covers the chip's round left end, so none of the chip's edge
## shows from behind it. Framed: the portrait sits inside the 62 box (the
## frame covers the end, as designed). Unframed: the portrait itself is a
## 56 disc on the end's own centre (27, 27): it hides the end's curve and
## gold edge (radius 27) and ends at x 55, where the name begins.
func _place_portrait() -> void:
	var framed := _frame.visible
	_avatar_box.position = -Vector2.ONE * _px(7 if framed else 4)
	var inset := _px(62) * 0.14 if framed else float(_px(3))
	if _frame.frame_id == FrameCatalog.SOVEREIGN:
		# Its border and crown are wide: a smaller avatar keeps them off the name.
		inset = _px(62) * 0.2
	_portrait.offset_left = inset
	_portrait.offset_top = inset
	_portrait.offset_right = -inset
	_portrait.offset_bottom = -inset


## The player's flag beside the name (none chosen: no flag).
func set_country(code: String) -> void:
	_flag.country = code
	_layout_chip()


## New Vault prizes waiting: [param on_profile] down the Profile path,
## [param in_settings] in Settings.
func set_new_prizes(on_profile: int, in_settings: int) -> void:
	_profile_gift.count = on_profile
	_settings_gift.count = in_settings


## [param ready] () -> bool: is today's free Shop gift still unclaimed?
func set_shop_gift(ready: Callable) -> void:
	_shop_gift_ready = ready
	refresh_shop_gift()


func refresh_shop_gift() -> void:
	var waiting: bool = _shop_gift_ready.is_valid() and _shop_gift_ready.call()
	for gift: GiftBadge in [_shop_gift, _coins_gift]:
		if gift != null and gift.plain != waiting:
			gift.plain = waiting


func get_coins_gift() -> GiftBadge:
	return _coins_gift


func get_shop_gift() -> GiftBadge:
	return _shop_gift


func get_profile_gift() -> GiftBadge:
	return _profile_gift


func get_settings_gift() -> GiftBadge:
	return _settings_gift


func set_avatar(avatar_id: String) -> void:
	AvatarCatalog.apply_to(_portrait, avatar_id)


func get_frame() -> AnimatedFrame:
	return _frame


func set_stars(stars: int) -> void:
	_stars_label.text = "★ %d" % stars


## Achievements unlocked (Profile shows them; Home keeps the count).
func set_rewards(tracker: AchievementTracker) -> void:
	_achievements_text = "%d/%d" % [tracker.unlocked_count(), AchievementTracker.DEFINITIONS.size()]


func get_player_name_text() -> String:
	return _name_label.text


func get_points_text() -> String:
	return _points_text


func get_rank_text() -> String:
	return _rank_name


func get_stats_line_text() -> String:
	return "%s ★ %s" % [_points_text, get_stars_text()]


func get_stars_text() -> String:
	return _stars_label.text.trim_prefix("★ ")


func get_rewards_text() -> String:
	return _achievements_text


## The profile chip opens Profile (Achievements are there).
func get_view_all_button() -> Button:
	return _rank_button


func get_customize_button() -> Button:
	return _customize_button


# --- Mode and motion --------------------------------------------------------

## Light and dark: every colour comes from its [light, dark] pair.
func _recolour() -> void:
	for label: Label in find_children("*", "Label", true, false):
		if not label.has_meta("colour"):
			continue
		var colour: Variant = label.get_meta("colour")
		if colour is Array:
			label.add_theme_color_override("font_color", _c(colour))
	_style_header()
	_style_daily()
	_style_dial()
	_style_treasures()
	_style_wallet()
	queue_redraw()
	_dial.queue_redraw()
	_vault_bar.queue_redraw()
	_streak_bar.queue_redraw()


## Reduce motion: no breathing, shine or cascade.
func set_reduced_motion(reduced: bool) -> void:
	_reduced_motion = reduced
	if _breath != null and _breath.is_valid():
		_breath.kill()
	_set_glow(1.0)
	_glint_timer.stop()
	_shimmer_timer.stop()
	_set_shimmer(-1.0)
	if reduced:
		_shine.stop()
		for node: CanvasItem in _cascade_nodes():
			node.modulate.a = 1.0
		return
	_breath = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_breath.tween_method(_set_glow, 1.0, 0.0, BREATH_SECONDS)
	_breath.tween_method(_set_glow, 0.0, 1.0, BREATH_SECONDS)
	_glint_timer.start()
	_shimmer_timer.start()
	_run_shimmer.call_deferred()
	_play_cascade()
	_shine.start.call_deferred()


func _set_glow(value: float) -> void:
	# 30 steps a second are smooth for a slow breath.
	var step := Time.get_ticks_msec() / 33
	if step == _glow_step and value < 1.0:
		return
	_glow_step = step
	_glow = value
	_dial_glow.queue_redraw()
	_daily_glow.queue_redraw()


func is_breathing() -> bool:
	return _breath != null and _breath.is_valid()


func is_shining() -> bool:
	return _shine.is_running()


## Android back on Home is not handled here, so Main exits the app.
func handle_back() -> bool:
	return false


func _cascade_nodes() -> Array[CanvasItem]:
	return [_header, _wallet, _daily_button, _brand, _dial, _play_button, _treasures]


## Each block fades in a beat after the one above it.
func _play_cascade() -> void:
	var nodes := _cascade_nodes()
	for index: int in nodes.size():
		var node := nodes[index]
		node.modulate.a = 0.0
		create_tween().tween_property(node, "modulate:a", 1.0, CASCADE_SECONDS) \
			.set_delay(0.05 + index * CASCADE_STEP).set_trans(Tween.TRANS_SINE)
