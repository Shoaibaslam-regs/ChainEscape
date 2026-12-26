class_name ProfileScreen
extends Control
## The player's account: avatar, name, rank, stats, best medals (the way into
## Achievements), and social login (Facebook, "coming soon" until the OAuth flow is plugged into
## SocialLogin). Opened from the player card on Home.

signal back_requested
signal achievements_requested
## CUSTOMIZE: the avatar and frame screen.
signal customize_requested
## The tier under the name: My tier on the leaderboard.
signal tier_requested
## The wallet row on MY STATS: the Shop.
signal shop_requested

const USER_ICON := preload("res://assets/icons/profile_user.svg")
const STAR_ICON := preload("res://assets/icons/profile_star.svg")
const CHEVRON_ICON := preload("res://assets/icons/chevron_right.svg")

const PENCIL_ICON := preload("res://assets/icons/pencil.svg")
const GLOBE_ICON := preload("res://assets/icons/globe.svg")
const STAR_FULL_ICON := preload("res://assets/icons/star_full.svg")
const LEVELS_ICON := preload("res://assets/icons/stat_levels.svg")
const TROPHY_ICON := preload("res://assets/icons/trophy_cup.svg")
const CHAIN_ICON := preload("res://assets/icons/chain_link.svg")
const COIN_ART := preload("res://assets/coins/coin.png")
const DIAMOND_ART := preload("res://assets/coins/diamond.png")
const NAVY := Color("1B2440")
const RANK_GOLD := Color("D98A12")
## The hero card (Figma 410:224, design px): its height, where its right
## side starts, its right margin, and the room a Vault title takes on top.
const AVATAR := 132.0
## The tier and title chips (design px): their height, gap and words' size.
const CHIP_HEIGHT := 28.0
const CHIP_GAP := 8.0
const CHIP_FONT := 12.5
## The bars' empty track.
const TRACK := [Color("EFE5D0"), Color("2A2F3C")]
const HERO_FILL := [Color.WHITE, Color("1D2230")]
const HERO_FILL_LOW := [Color("FFF7E6"), Color("151922")]
const HERO_EDGE := [Color("E2BD6C"), Color("5A4824")]
const PILL_FILL := [Color.WHITE, Color("20242F")]
const PILL_EDGE := [Color("F1DFBF"), Color("4A3E26")]
const FACEBOOK_ICON := preload("res://assets/icons/facebook.svg")
const BACKGROUND := preload("res://scenes/ui/screen_background.tscn")
const FACEBOOK_BLUE := Color("1877F2")
## Facebook sign-in under the page: off until the login is ready.
const SOCIAL_LOGIN := false
const MEDALS_SHOWN := 5
const NAME_HELP := "Tap your name to change it"
const NAME_INVALID := "Use 2 to 16 letters or numbers"

var _profile: ProfileStore
var _tracker: AchievementTracker
var _points: int = 0
var _login := SocialLogin.new()

var _name_edit := LineEdit.new()
## The name's size, and the smallest a long name shrinks to.
const NAME_FONT := 33
const NAME_MIN_FONT := 22
var _name_note := Label.new()
var _achievements_button := Button.new()
var _achievements_count := Label.new()
var _facebook_button := Button.new()
var _account_note := Label.new()
## The animated premium frame around the hero badge, and the picker tiles.
var _hero_frame := AnimatedFrame.new()
var _hero_badge: TextureRect
var _customize_button := Button.new()
## New frames and plates waiting in Customize.
var _customize_gift: GiftBadge
var _country_button := Button.new()
var _country_label := Label.new()
var _customize_label := Label.new()
var _next_rank_label := Label.new()
## "to" and the next rank's name (gold), after the points.
var _next_rank_to := Label.new()
var _next_rank_name := Label.new()
var _rank_bar := ProgressBar.new()
## The Vault title's chip (hidden before the first Vault chest).
var _title_chip := Panel.new()
var _title_chip_w := 0.0
var _tier_chip_w := 0.0
var _rank_line: Control
var _rank_star: TextureRect
## The player's rank now, and the way to the next ("35 points to Locksmith").
var _rank_now: Label
var _rank_next: HBoxContainer
var _vault_badge := TextureRect.new()
var _vault_title := Label.new()
var _levels: int = -1
var _vault_prizes := PackedStringArray()
## Where the avatar stands, and the row of best medals.
var _stage := Control.new()
var _medals := HBoxContainer.new()
var _stat_labels: Array[Label] = []
## MY STATS' wallet: coins and diamonds held; the row opens the Shop.
var _coins_label: Label
var _diamonds_label: Label
var _wallet_button := DesignKit.button("WalletButton", StyleBoxEmpty.new())
var _stars: int = 0
var _hero_flag := FlagBadge.new()
## The name's pill; a Vault name plate replaces its look (see _show_plate).
var _name_pill := PanelContainer.new()
var _plate_id: String = NamePlate.NONE
var _picker := CountryPicker.new()
var _tier_button := DesignKit.button("TierButton", StyleBoxEmpty.new())
var _hero := Control.new()
var _hero_back := CutCard.new()
var _hero_pencil: Button
## Where the finger went down, and whether it has since moved far enough to
## be a scroll (then lifting it is no tap).
var _touch_from := Vector2.ZERO
var _dragged := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	_login.finished.connect(_on_login_finished)


## [param levels]: levels cleared (-1: worked out from the points);
## [param vault_prizes]: the Vault prizes found (for the best title).
func setup(profile: ProfileStore, points: int, tracker: AchievementTracker, stars: int = 0, levels: int = -1, vault_prizes: PackedStringArray = PackedStringArray()) -> void:
	_profile = profile
	_stars = stars
	_levels = levels
	_vault_prizes = vault_prizes
	_points = points
	_tracker = tracker
	_refresh()
	# A new title shows here on Profile, so it has been seen.
	if GiftBadge.store != null:
		GiftBadge.store.mark_kind_seen(VaultTrack.KIND_TITLE)
	_customize_gift.count = GiftBadge.count_of([VaultTrack.KIND_FRAME, VaultTrack.KIND_PLATE])


func handle_back() -> bool:
	if _picker.visible:
		_picker.close()
		return true
	if _name_edit.has_focus():
		_name_edit.release_focus()
		return true
	back_requested.emit()
	return true


# --- Building -------------------------------------------------------------
# The layout follows the user's Profile concept (assets/file_0000...png): a
# title on the left; a hero card (the framed avatar with a
# pencil, and beside it the Vault title pill, the name pill and its hint);
# the next-rank line and bar; four stats with icons; Achievements under a
# navy header bar; Customize and Country as their own cards; Facebook.

func _build() -> void:
	add_child(BACKGROUND.instantiate())
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	margin.add_child(outer)

	var header := CrownHeader.new("Profile", null, true)
	header.back_button.pressed.connect(back_requested.emit)
	outer.add_child(header)

	# Everything below scrolls on short phones (drag, no bar).
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 14
	outer.add_child(scroll)
	var layout := VBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Roomy gaps between the sections on tall phones, tighter on 16:9 ones
	# so everything (Facebook included) still fits.
	var space := func() -> void: layout.add_theme_constant_override("separation", roundi(DesignKit.px(16 if size.y >= 1450.0 else 12)))
	resized.connect(space)
	space.call()
	scroll.add_child(layout)

	layout.add_child(_build_hero())
	layout.add_child(_section("MY STATS", _build_stats()))
	layout.add_child(_build_achievements_card())
	layout.add_child(_section("PERSONALIZE", _build_choices()))
	_customize_label.text = "Avatar & frame"
	_customize_button.pressed.connect(customize_requested.emit)
	_customize_gift = GiftBadge.attach(_customize_button, 37.0)
	_country_button.pressed.connect(_on_country)
	_let_scroll(layout)
	add_child(_picker)
	# Over everything on the screen (the Achievements bar sits a layer up).
	_picker.z_index = 10
	_picker.chosen.connect(func(code: String) -> void:
		if _profile != null:
			_profile.set_country(code)
		_refresh())
	# Facebook and its note stay pinned at the bottom, below the scroll.
	var account := _build_account()
	account.name = "Account"
	# Hidden for now (Facebook sign-in is not ready); SOCIAL_LOGIN brings it back.
	account.visible = SOCIAL_LOGIN
	outer.add_child(account)


## A drag that starts anywhere on the page scrolls it: the cards and rows
## under [param node] let the finger through to the scroll (the name's
## field keeps it, to type in), and their taps only count when the finger
## did not move.
func _let_scroll(node: Node) -> void:
	for child: Node in node.get_children():
		_let_scroll(child)
	var part := node as Control
	if part == null or part.mouse_filter != Control.MOUSE_FILTER_STOP or part is LineEdit:
		return
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE if part is Range else Control.MOUSE_FILTER_PASS
	var button := part as BaseButton
	if button == null:
		return
	# A scroll that ends over a button makes no click either.
	button.set_meta("click_if", func() -> bool: return not _dragged)
	for link: Dictionary in button.pressed.get_connections():
		var then: Callable = link["callable"]
		button.pressed.disconnect(then)
		button.pressed.connect(func() -> void:
			if not _dragged:
				then.call())


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var touch := event as InputEventScreenTouch
	var click := event as InputEventMouseButton
	if (touch != null and touch.pressed) or (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT):
		_touch_from = touch.position if touch != null else click.position
		_dragged = false
		return
	var at := Vector2.INF
	if event is InputEventScreenDrag:
		at = (event as InputEventScreenDrag).position
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
		at = (event as InputEventMouseMotion).position
	if at != Vector2.INF and at.distance_to(_touch_from) > DesignKit.px(12):
		_dragged = true


## The name's pill (Figma: white, a pale gold edge, fully round).
static func _pill_box() -> StyleBoxFlat:
	var box := DesignKit.box(PILL_FILL, PILL_EDGE, 22.0, 1.0)
	box.content_margin_left = DesignKit.px(10)
	box.content_margin_right = DesignKit.px(10)
	return box


## The player card: the framed avatar large in the middle, a soft light in
## the tier's colour behind it (a small round pencil on its corner opens
## Customize); the flag and the name on its plate; small chips for the
## leaderboard tier and the Vault title; and along the bottom, a fine gold
## line and the way to the next rank. The note under the card explains a
## rejected name.
func _build_hero() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_hero.name = "HeroCard"
	_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_hero)
	# The game's cut-corner gold card (as Level Finish), its corner gems in
	# the player's tier colour.
	_hero_back.name = "HeroBack"
	_hero_back.setup([DesignKit.pick(HERO_FILL), DesignKit.pick(HERO_FILL_LOW)], Color(Palette.GOLD, 0.35), Color("E8B04D"))
	_hero_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hero.add_child(_hero_back)
	_hero.add_child(_stage)
	var badge := TextureRect.new()
	badge.name = "HeroBadge"
	badge.texture = AvatarCatalog.BADGE_TEXTURE
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_stage.add_child(badge)
	badge.add_child(_hero_frame)
	_hero_frame.fit_around(badge)
	_hero_badge = badge
	_stage.resized.connect(_place_hero)
	# The pencil on the avatar's corner: opens Customize.
	_hero_pencil = _round_pencil("EditAvatarButton")
	_hero_pencil.pressed.connect(customize_requested.emit)
	_hero.add_child(_hero_pencil)

	# The flag, then the name on its pill (tap it to edit the name). The flag
	# sits beside the pill, never on it, so a name plate shows whole.
	_hero_flag.name = "HeroFlag"
	_hero.add_child(_hero_flag)
	var name_pill := _name_pill
	name_pill.name = "NamePill"
	name_pill.add_theme_stylebox_override("panel", _pill_box())
	# A name plate is painted over the pill's box, under the name.
	name_pill.draw.connect(func() -> void:
		NamePlate.draw(name_pill, Rect2(Vector2.ZERO, name_pill.size), _plate_id, true)
		# The plain pill is a small nameplate: a gold stud at each end.
		if _plate_id == NamePlate.NONE:
			var y := name_pill.size.y * 0.5
			for x: float in [DesignKit.px(14), name_pill.size.x - DesignKit.px(14)]:
				CutCard.draw_diamond(name_pill, Vector2(x, y), DesignKit.px(3.5), Color("E8B04D"), Color("B07A22"), 1.5))
	name_pill.resized.connect(_fit_name)
	_hero.add_child(name_pill)
	_name_edit.name = "NameEdit"
	_name_edit.max_length = ProfileStore.NAME_MAX
	_name_edit.placeholder_text = "Your name"
	_name_edit.select_all_on_focus = true
	_name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_name_edit.custom_minimum_size = Vector2(80, 0)
	_name_edit.add_theme_font_override("font", GameTheme.font(800))
	_name_edit.add_theme_font_size_override("font_size", NAME_FONT)
	_name_edit.add_theme_color_override("font_color", DesignKit.pick(DesignKit.INK))
	_name_edit.add_theme_color_override("caret_color", Palette.GOLD)
	var field := StyleBoxEmpty.new()
	var field_focus := StyleBoxFlat.new()
	field_focus.bg_color = Color(Palette.GOLD, 0.12)
	field_focus.set_corner_radius_all(14)
	_name_edit.add_theme_stylebox_override("normal", field)
	_name_edit.add_theme_stylebox_override("focus", field_focus)
	_name_edit.text_submitted.connect(func(_text: String) -> void: _name_edit.release_focus())
	_name_edit.focus_exited.connect(_commit_name)
	_name_edit.text_changed.connect(_fit_name.unbind(1))
	name_pill.add_child(_name_edit)

	# The chips: the tier (opens My tier) and the Vault title, once won.
	_tier_button.visible = false
	_tier_button.pressed.connect(tier_requested.emit)
	_hero.add_child(_tier_button)
	_title_chip.name = "TitleChip"
	_title_chip.add_theme_stylebox_override("panel", DesignKit.box(PILL_FILL, PILL_EDGE, 14.0))
	_title_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_chip.visible = false
	_hero.add_child(_title_chip)
	_vault_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vault_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_vault_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_chip.add_child(_vault_badge)
	DesignKit.weigh(_vault_title, 700)
	_vault_title.add_theme_font_size_override("font_size", roundi(DesignKit.px(CHIP_FONT)))
	_vault_title.add_theme_color_override("font_color", DesignKit.pick(DesignKit.KICKER))
	_vault_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_chip.add_child(_vault_title)
	_title_chip.visibility_changed.connect(_layout_hero)

	# The way to the next rank, along the card's foot.
	_rank_line = LeaderboardKit.gradient(Color(Palette.GOLD, 0.0), Color(Palette.GOLD, 0.0), Color.TRANSPARENT, 0.0, 0.0, Color(Palette.GOLD, 0.55))
	_rank_line.vertical = false
	_rank_line.name = "RankLine"
	_hero.add_child(_rank_line)
	_rank_star = DesignKit.picture(STAR_FULL_ICON)
	_hero.add_child(_rank_star)
	_rank_now = DesignKit.text("", 800, 13, DesignKit.INK)
	_rank_now.name = "RankNow"
	_hero.add_child(_rank_now)
	_rank_next = HBoxContainer.new()
	_rank_next.name = "RankNext"
	_rank_next.alignment = BoxContainer.ALIGNMENT_END
	_rank_next.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank_next.add_theme_constant_override("separation", roundi(DesignKit.px(4)))
	_hero.add_child(_rank_next)
	var parts: Array[Array] = [[_next_rank_label, 800, DesignKit.INK], [_next_rank_to, 600, DesignKit.MUTED], [_next_rank_name, 800, [RANK_GOLD, Palette.GOLD]]]
	for part: Array in parts:
		var label := part[0] as Label
		DesignKit.weigh(label, part[1])
		label.add_theme_font_size_override("font_size", roundi(DesignKit.px(12.5)))
		label.add_theme_color_override("font_color", DesignKit.pick(part[2]))
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.size_flags_vertical = Control.SIZE_FILL
		_rank_next.add_child(label)
	_rank_bar.name = "RankBar"
	_rank_bar.show_percentage = false
	_rank_bar.add_theme_stylebox_override("background", DesignKit.box(TRACK, Color.TRANSPARENT, 4.0))
	_rank_bar.add_theme_stylebox_override("fill", DesignKit.box(Color("E9A93A"), Color.TRANSPARENT, 4.0))
	_hero.add_child(_rank_bar)
	# Placed once the card is on the screen (the flag lays out on resize).
	_hero.custom_minimum_size.y = DesignKit.px(320.0)
	_hero.resized.connect(_layout_hero)

	_name_note.add_theme_font_override("font", GameTheme.font(700))
	_name_note.add_theme_font_size_override("font_size", 21)
	_name_note.add_theme_color_override("font_color", Palette.TEXT_SECONDARY)
	_name_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Only shown to explain a rejected name.
	_name_note.text = NAME_HELP
	_name_note.visible = false
	column.add_child(_name_note)
	return column


## Places the player card's parts (design px), all down the middle.
func _layout_hero() -> void:
	if not _hero.is_inside_tree():
		return
	var w := _hero.size.x / DesignKit.K
	var mid := w * 0.5
	var y := 18.0
	DesignKit.place(_stage, mid - AVATAR * 0.5, y, AVATAR, AVATAR)
	DesignKit.place(_hero_pencil, mid + AVATAR * 0.5 - 30.0, y + AVATAR - 34.0, 32, 32)
	y += AVATAR + 12.0
	# The name plate on the centre line, the flag beside it.
	var pill_w := minf(200.0, w - 100.0)
	var from := mid - pill_w * 0.5
	DesignKit.place(_hero_flag, from - 32.0, y + 9.0, 24, 24)
	DesignKit.place(_name_pill, from, y, pill_w, 42)
	y += 52.0
	var chips: Array[Array] = []
	if _tier_button.visible:
		chips.append([_tier_button, _tier_chip_w])
	if _title_chip.visible:
		chips.append([_title_chip, _title_chip_w])
	if not chips.is_empty():
		var total := -CHIP_GAP
		for chip: Array in chips:
			total += float(chip[1]) + CHIP_GAP
		var x := mid - minf(total, w - 24.0) * 0.5
		for chip: Array in chips:
			DesignKit.place(chip[0], x, y, chip[1], CHIP_HEIGHT)
			x += float(chip[1]) + CHIP_GAP
		y += CHIP_HEIGHT + 16.0
	else:
		y += 4.0
	DesignKit.place(_rank_line, 24, y, w - 48.0, 1.2)
	y += 12.0
	DesignKit.place(_rank_star, 24, y + 2.0, 17, 17)
	DesignKit.line(_rank_now, 46, y, 120, 21, _hero)
	DesignKit.place(_rank_next, w - 24.0 - 190.0, y, 190, 21)
	y += 28.0
	DesignKit.place(_rank_bar, 24, y, w - 48.0, 7)
	y += 7.0 + 16.0
	if not is_equal_approx(_hero.custom_minimum_size.y, DesignKit.px(y)):
		_hero.custom_minimum_size.y = DesignKit.px(y)
	# Sized while hidden (no flag yet), it would miss its resize.
	_hero_flag._layout()


## The player's leaderboard tier ([param rank] 0: no points this week): a
## small chip, its badge, the tier in its colour and the week's place.
func show_tier(tier: int, rank: int) -> void:
	for old: Node in _tier_button.get_children():
		_tier_button.remove_child(old)
		old.queue_free()
	_tier_button.visible = true
	var place := "#%d this week" % rank if rank > 0 else "No points yet"
	var name_w := LeaderboardKit.width_of(Tiers.NAMES[tier], 800, CHIP_FONT) + 2.0
	var place_w := LeaderboardKit.width_of(place, 600, CHIP_FONT - 1.0) + 2.0
	_tier_chip_w = 6.0 + 22.0 + 6.0 + name_w + 12.0 + place_w + 12.0
	var face := DesignKit.panel(DesignKit.box(PILL_FILL, PILL_EDGE, 14.0))
	face.name = "TierChip"
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tier_button.add_child(face)
	DesignKit.place(Tiers.shine(DesignKit.picture(Tiers.small_badge(tier)), tier), 6, 3, 22, 22, _tier_button).name = "TierBadge"
	var name_label := DesignKit.line(DesignKit.text(Tiers.NAMES[tier], 800, CHIP_FONT, Tiers.INKS[tier]), 34, 0, name_w, CHIP_HEIGHT, _tier_button)
	name_label.name = "TierName"
	DesignKit.place(DesignKit.panel(DesignKit.box(DesignKit.MUTED, Color.TRANSPARENT, 2.0)), 34.0 + name_w + 4.0, CHIP_HEIGHT * 0.5 - 1.5, 3, 3, _tier_button).modulate.a = 0.6
	var place_label := DesignKit.line(DesignKit.text(place, 600, CHIP_FONT - 1.0, DesignKit.MUTED), 34.0 + name_w + 12.0, 0, place_w, CHIP_HEIGHT, _tier_button)
	place_label.name = "TierPlace"
	# The card follows the tier: its corner gems.
	_hero_back.gem = DesignKit.pick(Tiers.INKS[tier]) if tier >= Tiers.AMETHYST else Color("E8B04D")
	_hero_back.queue_redraw()
	_layout_hero()


func get_tier_button() -> Button:
	return _tier_button


## A round white button with a pencil (edit).
func _round_pencil(node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.icon = PENCIL_ICON
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var round := StyleBoxFlat.new()
	# Light in both looks, so the dark pencil always shows.
	round.bg_color = Color("FFFDF7")
	round.border_color = DesignKit.pick(HERO_EDGE)
	round.set_border_width_all(2)
	round.set_corner_radius_all(40)
	round.set_content_margin_all(DesignKit.px(7))
	round.anti_aliasing = true
	var pressed := round.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("FFEFCB")
	for state: String in ["normal", "hover", "focus"]:
		button.add_theme_stylebox_override(state, round)
	button.add_theme_stylebox_override("pressed", pressed)
	return button


## Sizes the avatar so it (or its frame) fills the stage.
func _place_hero() -> void:
	var room := minf(_stage.size.x, _stage.size.y)
	var frame := FrameCatalog.find(_hero_frame.frame_id)
	var side := room * 0.8
	var centre := _stage.size * 0.5
	if frame.has("hole"):
		var hole: Vector3 = frame["hole"]
		side = room * 2.0 * hole.z / 1.08
		centre += (Vector2(hole.x, hole.y) - Vector2(0.5, 0.5)) * room
	_hero_badge.size = Vector2(side, side)
	_hero_badge.position = centre - _hero_badge.size * 0.5


## A small heading over [param content] (Figma "Section header").
func _section(heading: String, content: Control) -> Control:
	var column := VBoxContainer.new()
	column.name = "Section_" + heading.capitalize()
	column.add_theme_constant_override("separation", roundi(DesignKit.px(8)))
	var label := DesignKit.text(heading, 800, 11, DesignKit.MUTED, 1.3)
	label.name = "Heading"
	column.add_child(label)
	column.add_child(content)
	return column


## A flat tile: the card's fill and a thin gold edge.
static func _tile_box(corner: float = 18.0) -> StyleBoxFlat:
	return DesignKit.box(DesignKit.TILE, DesignKit.EDGE, corner)


## A small round medal holding a line icon.
static func _medallion(icon: Texture2D, side: float, tint: Color) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2.ONE * DesignKit.px(side)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var disc := DesignKit.panel(DesignKit.box(DesignKit.CREAM, Color.TRANSPARENT, side * 0.5))
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	DesignKit.place(disc, 0, 0, side, side, holder)
	var picture := DesignKit.picture(icon, tint)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	DesignKit.place(picture, side * 0.22, side * 0.22, side * 0.56, side * 0.56, holder)
	return holder


## MY STATS (Figma 517:286): one card. On top the wallet, coins | diamonds,
## each with a gold "+" (the row opens the Shop); a hairline; then levels,
## stars, points and chains with thin lines between them.
func _build_stats() -> Control:
	var card := PanelContainer.new()
	card.name = "Stats"
	card.add_theme_stylebox_override("panel", _tile_box(20.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	card.add_child(column)
	# The wallet row.
	_wallet_button.custom_minimum_size.y = DesignKit.px(64)
	_wallet_button.tooltip_text = "Shop"
	_wallet_button.pressed.connect(shop_requested.emit)
	column.add_child(_wallet_button)
	var wallet := HBoxContainer.new()
	wallet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wallet.offset_left = DesignKit.px(14)
	wallet.offset_right = -DesignKit.px(14)
	wallet.add_theme_constant_override("separation", roundi(DesignKit.px(12)))
	_wallet_button.add_child(wallet)
	_coins_label = _wallet_half(wallet, COIN_ART, "Coins", "WalletCoins")
	wallet.add_child(_divider(34))
	_diamonds_label = _wallet_half(wallet, DIAMOND_ART, "Diamonds", "WalletDiamonds")
	var hairline := _divider()
	hairline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(hairline)
	# The four stats.
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", roundi(DesignKit.px(6)))
	pad.add_theme_constant_override("margin_right", roundi(DesignKit.px(6)))
	pad.add_theme_constant_override("margin_top", roundi(DesignKit.px(12)))
	pad.add_theme_constant_override("margin_bottom", roundi(DesignKit.px(14)))
	column.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	pad.add_child(row)
	var icons: Array[Texture2D] = [LEVELS_ICON, STAR_FULL_ICON, TROPHY_ICON, CHAIN_ICON]
	var captions := ["Levels", "Stars", "Points", "Chains"]
	for index: int in captions.size():
		if index > 0:
			var line := _divider(40)
			line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(line)
		var stat := VBoxContainer.new()
		stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat.add_theme_constant_override("separation", 0)
		stat.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(stat)
		var picture := DesignKit.picture(icons[index], Color("3E8BF0") if index == 3 else Color.WHITE)
		picture.custom_minimum_size = Vector2.ONE * DesignKit.px(18)
		picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		stat.add_child(picture)
		var room := Control.new()
		room.custom_minimum_size.y = DesignKit.px(4)
		room.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stat.add_child(room)
		var value := DesignKit.text("0", 900, 17, DesignKit.INK)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		stat.add_child(value)
		_stat_labels.append(value)
		var label := DesignKit.text(captions[index], 700, 11, DesignKit.MUTED)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stat.add_child(label)
	return card


## A thin line in the card's edge colour: upright [param tall] design px,
## or (0) across, filling its row.
static func _divider(tall: float = 0.0) -> ColorRect:
	var line := ColorRect.new()
	line.color = DesignKit.pick(DesignKit.EDGE)
	var thin := maxf(roundf(DesignKit.K), 1.0)
	line.custom_minimum_size = Vector2(thin, DesignKit.px(tall)) if tall > 0.0 else Vector2(0, thin)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## One half of the wallet: the coin or diamond (36), the number over its
## caption, and the gold "+". Returns the number's label.
func _wallet_half(row: HBoxContainer, art: Texture2D, caption: String, node_name: String) -> Label:
	var half := HBoxContainer.new()
	half.name = node_name
	half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	half.add_theme_constant_override("separation", roundi(DesignKit.px(8)))
	half.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(half)
	var icon := DesignKit.picture(art)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.custom_minimum_size = Vector2.ONE * DesignKit.px(36)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	half.add_child(icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	half.add_child(words)
	var value := DesignKit.text("0", 900, 19, DesignKit.INK)
	value.name = node_name + "Value"
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(value)
	words.add_child(DesignKit.text(caption, 700, 11, DesignKit.MUTED))
	var plus := Control.new()
	plus.name = "Plus"
	plus.custom_minimum_size = Vector2.ONE * DesignKit.px(26)
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plus.draw.connect(func() -> void:
		var centre := plus.size * 0.5
		var r := plus.size.x * 0.5
		plus.draw_circle(centre, r, Color("C98A2A"))
		plus.draw_circle(centre, r - DesignKit.px(1.5), Color("E9B14C"))
		plus.draw_circle(centre - Vector2(0, r * 0.16), r - DesignKit.px(3.0), Color("FFDE88"))
		var arm := r * 0.42
		var ink := Color("5A3A0C")
		plus.draw_line(centre - Vector2(arm, 0), centre + Vector2(arm, 0), ink, DesignKit.px(2.4), true)
		plus.draw_line(centre - Vector2(0, arm), centre + Vector2(0, arm), ink, DesignKit.px(2.4), true))
	half.add_child(plus)
	return value


## The coins and diamonds held, on MY STATS.
func set_wallet(coins: int, diamonds: int) -> void:
	_coins_label.text = AchievementsScreen.with_commas(coins)
	_diamonds_label.text = AchievementsScreen.with_commas(diamonds)


func get_wallet_text() -> String:
	return "%s %s" % [_coins_label.text, _diamonds_label.text]


func get_wallet_button() -> Button:
	return _wallet_button


## A navy header bar (trophy, "Achievements", "12 / 21 ›") over a card of
## the best medals; the whole thing opens Achievements.
func _build_achievements_card() -> Control:
	_achievements_button.name = "AchievementsButton"
	_achievements_button.custom_minimum_size = Vector2(0, 206)
	var clear := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		_achievements_button.add_theme_stylebox_override(state, clear)
	_achievements_button.pressed.connect(achievements_requested.emit)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.add_theme_constant_override("separation", -26)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_achievements_button.add_child(column)
	var bar := PanelContainer.new()
	bar.z_index = 1
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var navy := StyleBoxFlat.new()
	navy.bg_color = NAVY
	navy.border_color = Color(Palette.GOLD, 0.55)
	navy.set_border_width_all(2)
	navy.set_corner_radius_all(40)
	navy.content_margin_left = 26
	navy.content_margin_right = 26
	navy.content_margin_top = 10
	navy.content_margin_bottom = 10
	navy.anti_aliasing = true
	bar.add_theme_stylebox_override("panel", navy)
	column.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(row)
	var cup := TextureRect.new()
	cup.texture = TROPHY_ICON
	cup.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cup.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cup.custom_minimum_size = Vector2(50, 50)
	cup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(cup)
	var label := Label.new()
	label.add_theme_font_override("font", GameTheme.font(800))
	label.add_theme_font_size_override("font_size", 32)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.text = "Achievements"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	_achievements_count.add_theme_font_override("font", GameTheme.font(900))
	_achievements_count.add_theme_font_size_override("font_size", 28)
	_achievements_count.add_theme_color_override("font_color", Palette.GOLD)
	row.add_child(_achievements_count)
	var shelf := PanelContainer.new()
	shelf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shelf_box := PremiumCard.box(PremiumCard.Kind.CARD, 22.0, 14.0)
	shelf_box.content_margin_top = 36
	shelf_box.content_margin_bottom = 12
	shelf.add_theme_stylebox_override("panel", shelf_box)
	column.add_child(shelf)
	_medals.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_medals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shelf.add_child(_medals)
	return _achievements_button


## Customize and Country, one row each: the icon on a small medal, a title
## and a quieter line under it, and a chevron.
func _build_choices() -> Control:
	var row := VBoxContainer.new()
	row.name = "Choices"
	row.add_theme_constant_override("separation", roundi(DesignKit.px(8)))
	row.add_child(_build_choice(_customize_button, "CustomizeButton", USER_ICON, "Customize", _customize_label))
	row.add_child(_build_choice(_country_button, "CountryButton", GLOBE_ICON, "Country", _country_label))
	return row


func _build_choice(button: Button, node_name: String, icon: Texture2D, title_text: String, value: Label) -> Control:
	button.name = node_name
	button.custom_minimum_size = Vector2(0, DesignKit.px(64))
	button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := _tile_box()
	var pressed := box.duplicate() as StyleBoxFlat
	pressed.bg_color = DesignKit.pick(DesignKit.CREAM)
	DesignKit.dress(button, box)
	button.add_theme_stylebox_override("pressed", pressed)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = DesignKit.px(12)
	row.offset_right = -DesignKit.px(14)
	row.add_theme_constant_override("separation", roundi(DesignKit.px(10)))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	var medal := _medallion(icon, 36.0, DesignKit.pick(DesignKit.KICKER))
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(medal)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", -2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)
	var title := DesignKit.text(title_text, 800, 14.5, DesignKit.INK)
	column.add_child(title)
	DesignKit.weigh(value, 600)
	value.add_theme_font_size_override("font_size", roundi(DesignKit.px(11.5)))
	value.add_theme_color_override("font_color", DesignKit.pick(DesignKit.MUTED))
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	value.custom_minimum_size.x = 10
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(value)
	var chevron := DesignKit.picture(CHEVRON_ICON, DesignKit.pick(DesignKit.MUTED))
	chevron.name = "Chevron"
	chevron.custom_minimum_size = Vector2.ONE * DesignKit.px(14)
	chevron.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chevron)
	return button


## "Continue with Facebook" as a bright blue pill (the f in a white disc),
## and the note between two fine lines.
func _build_account() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_facebook_button.name = "FacebookButton"
	_facebook_button.custom_minimum_size = Vector2(0, 90)
	_facebook_button.text = "Continue with Facebook"
	_facebook_button.icon = FACEBOOK_ICON
	_facebook_button.add_theme_constant_override("icon_max_width", 44)
	_facebook_button.add_theme_constant_override("h_separation", 24)
	_facebook_button.add_theme_font_override("font", GameTheme.font(800))
	_facebook_button.add_theme_font_size_override("font_size", 32)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_facebook_button.add_theme_color_override(state, Color.WHITE)
	var blue := StyleBoxFlat.new()
	blue.bg_color = FACEBOOK_BLUE
	blue.set_corner_radius_all(60)
	blue.content_margin_left = 32
	blue.content_margin_right = 32
	blue.anti_aliasing = true
	var blue_pressed := blue.duplicate() as StyleBoxFlat
	blue_pressed.bg_color = FACEBOOK_BLUE.darkened(0.2)
	for state: String in ["normal", "hover", "focus"]:
		_facebook_button.add_theme_stylebox_override(state, blue)
	_facebook_button.add_theme_stylebox_override("pressed", blue_pressed)
	_facebook_button.pressed.connect(_on_facebook_pressed)
	box.add_child(_facebook_button)
	var note_row := HBoxContainer.new()
	note_row.add_theme_constant_override("separation", 14)
	box.add_child(note_row)
	for side: int in 2:
		if side == 1:
			_account_note.name = "AccountNote"
			_account_note.add_theme_font_override("font", GameTheme.font(700))
			_account_note.add_theme_font_size_override("font_size", 22)
			_account_note.add_theme_color_override("font_color", Palette.TEXT_SECONDARY)
			_account_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_account_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_account_note.custom_minimum_size = Vector2(420, 0)
			_account_note.text = "Save your progress and play with friends."
			note_row.add_child(_account_note)
		var line := ColorRect.new()
		line.color = Color(Palette.TEXT, 0.18)
		line.custom_minimum_size = Vector2(0, 2)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		note_row.add_child(line)
	return box


## Country: the list, or, on the leaderboard before the week's results, a
## small shake (the row says when it can change).
func _on_country() -> void:
	if _profile == null:
		return
	if _profile.country_locked():
		_refresh()
		var row := _country_button.get_child(0) as Control
		var shake := create_tween()
		for x: float in [6.0, -5.0, 3.0, 0.0]:
			shake.tween_property(row, "position:x", DesignKit.px(12) + x, 0.05)
		return
	_picker.open(_profile.country)


func get_country_note() -> String:
	return _country_label.text


func get_country_button() -> Button:
	return _country_button


func get_country_picker() -> CountryPicker:
	return _picker


func get_hero_flag() -> FlagBadge:
	return _hero_flag


func get_customize_gift() -> GiftBadge:
	return _customize_gift


func get_customize_button() -> Button:
	return _customize_button


func get_hero_frame() -> AnimatedFrame:
	return _hero_frame


# --- State ----------------------------------------------------------------

func _refresh() -> void:
	if _profile == null:
		return
	if not _name_edit.has_focus():
		_name_edit.text = _profile.player_name
		_fit_name()
	var level := _levels if _levels >= 0 else _points / ProgressStore.POINTS_PER_LEVEL
	var vault_title := VaultTrack.title_for(_vault_prizes)
	if not vault_title.is_empty():
		_vault_title.text = String(vault_title["name"])
		_vault_badge.texture = load(VaultIcon.PRIZE_ART % String(vault_title["id"])) as Texture2D
		var title_w := LeaderboardKit.width_of(_vault_title.text, 700, CHIP_FONT) + 2.0
		_title_chip_w = 6.0 + 22.0 + 6.0 + title_w + 12.0
		DesignKit.place(_vault_badge, 6, 3, 22, 22)
		DesignKit.line(_vault_title, 34, 0, title_w, CHIP_HEIGHT, _title_chip)
	var had_title := _title_chip.visible
	_title_chip.visible = not vault_title.is_empty()
	if had_title == _title_chip.visible:
		_layout_hero()
	AvatarCatalog.apply_to(_hero_badge, AvatarCatalog.resolve(_profile.avatar_id, level))
	_hero_flag.country = _profile.country
	var country_name := CountryCatalog.name_of(_profile.country)
	_country_label.text = country_name if not country_name.is_empty() else "Choose your flag"
	# On the leaderboard the country is kept until the week's results.
	var locked := _profile.country_locked()
	if locked:
		_country_label.text = "%s  ·  Change after results, %s" % [country_name, _profile.country_unlock_text()]
	var chevron := _country_button.find_child("Chevron", true, false) as TextureRect
	if chevron != null:
		chevron.texture = DesignKit.LOCK if locked else CHEVRON_ICON
	_hero_frame.frame_id = FrameCatalog.resolve(_profile.frame_id, _tracker, level, _vault_prizes)
	_show_plate(_profile.plate_id if NamePlate.is_unlocked(_profile.plate_id, _vault_prizes) else NamePlate.NONE)
	_place_hero()
	var rank := Rank.for_points(_points)
	_rank_now.text = String(rank["name"])
	if int(rank["next_points"]) >= 0:
		_next_rank_label.text = "%s points" % AchievementsScreen.with_commas(int(rank["next_points"]) - _points)
		_next_rank_to.text = "to"
		_next_rank_name.text = String(rank["next_name"])
	else:
		_next_rank_label.text = "Top rank:"
		_next_rank_to.text = ""
		_next_rank_name.text = String(rank["name"])
	_next_rank_to.visible = not _next_rank_to.text.is_empty()
	_rank_bar.value = Rank.progress(_points) * 100.0
	var chains := _tracker.get_stat(AchievementTracker.STAT_CHAINS_BROKEN) if _tracker != null else 0
	var stats: Array[int] = [level, _stars, _points, chains]
	for index: int in stats.size():
		_stat_labels[index].text = AchievementsScreen.with_commas(stats[index])
	for medal: Node in _medals.get_children():
		medal.queue_free()
	if _tracker != null:
		for definition: Dictionary in _tracker.showcase(MEDALS_SHOWN):
			var medal := MedalView.create(definition["id"], _tracker.is_unlocked(definition["id"]), 0, true)
			medal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_medals.add_child(medal)
	var total := AchievementTracker.DEFINITIONS.size()
	var unlocked := _tracker.unlocked_count() if _tracker != null else 0
	_achievements_count.text = "%d / %d  ›" % [unlocked, total]
	if _profile.linked_provider == SocialLogin.FACEBOOK:
		_facebook_button.text = "Connected to Facebook"


## The name on its Vault plate (the plain pill with none).
func _show_plate(id: String) -> void:
	_plate_id = id
	if id.is_empty():
		_name_pill.add_theme_stylebox_override("panel", _pill_box())
	else:
		var room := StyleBoxEmpty.new()
		room.content_margin_left = 22
		room.content_margin_right = 20
		room.content_margin_top = 12
		room.content_margin_bottom = 14
		_name_pill.add_theme_stylebox_override("panel", room)
	_name_edit.add_theme_color_override("font_color", NamePlate.ink_of(id))
	# Amethyst and Diamond shimmer under the name.
	PlateShimmer.attach(_name_pill, id, true)
	_name_pill.queue_redraw()


## Long names shrink to fit the pill (down to NAME_MIN_FONT).
func _fit_name() -> void:
	var font := _name_edit.get_theme_font("font")
	var room := _name_edit.size.x - 16.0
	var shown := _name_edit.text if not _name_edit.text.is_empty() else _name_edit.placeholder_text
	if font == null or room <= 0.0 or shown.is_empty():
		return
	var wide := font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FONT).x
	var fitted := NAME_FONT if wide <= room else maxi(NAME_MIN_FONT, int(NAME_FONT * room / wide))
	if _name_edit.get_theme_font_size("font_size") != fitted:
		_name_edit.add_theme_font_size_override("font_size", fitted)


func _commit_name() -> void:
	if _profile == null:
		return
	if _profile.set_player_name(_name_edit.text):
		_name_edit.text = _profile.player_name
		_fit_name()
		_name_note.text = NAME_HELP
		_name_note.visible = false
	else:
		_name_edit.text = _profile.player_name
		_fit_name()
		_name_note.text = NAME_INVALID
		_name_note.visible = true


func _on_facebook_pressed() -> void:
	_login.sign_in(SocialLogin.FACEBOOK)


func _on_login_finished(success: bool, message: String) -> void:
	_account_note.text = message
	_account_note.add_theme_color_override("font_color", Palette.TEXT_SECONDARY if success else Palette.GOLD)


# --- For tests --------------------------------------------------------------

func get_name_edit() -> LineEdit:
	return _name_edit


func get_name_note() -> String:
	return _name_note.text


func get_account_note() -> String:
	return _account_note.text


func get_facebook_button() -> Button:
	return _facebook_button


func get_achievements_button() -> Button:
	return _achievements_button


## The Vault title shown, or "" before the first Vault chest.
func get_vault_title_text() -> String:
	return _vault_title.text if _title_chip.visible else ""
