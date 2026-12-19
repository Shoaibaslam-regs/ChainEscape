class_name ProfileScreen
extends Control
## The player's account: avatar, name, rank, stats, best medals (the way into
## Achievements), and social login (Facebook, "coming soon" until the OAuth flow is plugged into
## SocialLogin). Opened from the player card on Home.

signal back_requested
signal achievements_requested
## CUSTOMIZE: the avatar and frame screen.
signal customize_requested

const USER_ICON := preload("res://assets/icons/profile_user.svg")
const STAR_ICON := preload("res://assets/icons/profile_star.svg")
const CHEVRON_ICON := preload("res://assets/icons/chevron_right.svg")

const VAULT_PILL := preload("res://assets/profile/vault_pill_small.svg")
## The title badge's size and how much of it overlaps the pill's left end.
const TITLE_BADGE_SIDE := 68.0
const TITLE_BADGE_OVERLAP := 42.0
const PENCIL_ICON := preload("res://assets/icons/pencil.svg")
const GLOBE_ICON := preload("res://assets/icons/globe.svg")
const STAR_FULL_ICON := preload("res://assets/icons/star_full.svg")
const LEVELS_ICON := preload("res://assets/icons/stat_levels.svg")
const TROPHY_ICON := preload("res://assets/icons/trophy_cup.svg")
const CHAIN_ICON := preload("res://assets/icons/chain_link.svg")
const NAVY := Color("1B2440")
const RANK_GOLD := Color("D98A12")
const HERO_SIDE := 236.0
const FACEBOOK_ICON := preload("res://assets/icons/facebook.svg")
const BACKGROUND := preload("res://scenes/ui/screen_background.tscn")
const FACEBOOK_BLUE := Color("1877F2")
const MEDALS_SHOWN := 5
const GLOW := Color("FFCF6B")
const NAME_HELP := "Tap your name to change it"
const NAME_INVALID := "Use 2 to 16 letters or numbers"

var _profile: ProfileStore
var _tracker: AchievementTracker
var _points: int = 0
var _login := SocialLogin.new()

var _name_edit := LineEdit.new()
## The name's size, and the smallest a long name shrinks to.
const NAME_FONT := 36
const NAME_MIN_FONT := 24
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
var _vault_row := HBoxContainer.new()
var _vault_badge := TextureRect.new()
var _vault_glow := TextureRect.new()
var _vault_title := Label.new()
var _levels: int = -1
var _vault_prizes := PackedStringArray()
## Where the avatar stands, and the row of best medals.
var _stage := Control.new()
var _medals := HBoxContainer.new()
var _stat_labels: Array[Label] = []
var _stars: int = 0
var _hero_flag := FlagBadge.new()
## The name's pill; a Vault name plate replaces its look (see _show_plate).
var _name_pill := PanelContainer.new()
var _plate_id: String = NamePlate.NONE
var _picker := CountryPicker.new()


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
	var space := func() -> void: layout.add_theme_constant_override("separation", 22 if size.y >= 1450.0 else 12)
	resized.connect(space)
	space.call()
	scroll.add_child(layout)

	layout.add_child(_build_hero())
	layout.add_child(_build_rank())
	layout.add_child(_build_stats())
	layout.add_child(_build_achievements_card())
	layout.add_child(_build_choice(_customize_button, "CustomizeButton", USER_ICON, "Customize", _customize_label))
	layout.add_child(_build_choice(_country_button, "CountryButton", GLOBE_ICON, "Country", _country_label))
	_customize_label.text = "Avatar & frame"
	_customize_button.pressed.connect(customize_requested.emit)
	_customize_gift = GiftBadge.attach(_customize_button, 37.0)
	_country_button.pressed.connect(func() -> void: _picker.open(_profile.country if _profile != null else CountryCatalog.NONE))
	add_child(_picker)
	# Over everything on the screen (the Achievements bar sits a layer up).
	_picker.z_index = 10
	_picker.chosen.connect(func(code: String) -> void:
		if _profile != null:
			_profile.set_country(code)
		_refresh())
	# Facebook and its note stay pinned at the bottom, below the scroll.
	outer.add_child(_build_account())


## A premium card (gold edge, soft fill: PremiumCard).
static func _card_box(_radius: int = 36) -> StyleBoxTexture:
	return PremiumCard.box(PremiumCard.Kind.CARD, 22.0, 14.0)


## A rounded pill (the Vault title and the name).
static func _pill_box(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(2)
	box.set_corner_radius_all(60)
	box.content_margin_left = 18
	box.content_margin_right = 14
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	box.anti_aliasing = true
	return box


## The hero card: the framed avatar (a pencil opens Customize) on the left;
## the Vault title, the name and its hint on the right.
func _build_hero() -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _card_box(40))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	_stage.custom_minimum_size = Vector2(HERO_SIDE, HERO_SIDE)
	row.add_child(_stage)
	_stage.add_child(_build_glow())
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
	var edit_look := _round_pencil("EditAvatarButton")
	edit_look.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	edit_look.offset_left = -64
	edit_look.offset_top = -64
	edit_look.offset_right = -2
	edit_look.offset_bottom = -2
	edit_look.pressed.connect(customize_requested.emit)
	_stage.add_child(edit_look)

	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 14)
	row.add_child(side)
	# The Vault title (hidden before the first Vault chest): the badge the
	# player won in the Vault (Lockpicker, Safecracker, Vault Lord), glowing
	# in its rarity colour, over the left end of a small gold pill that is
	# only as wide as the title (Figma page "PROFILE TITLE").
	_vault_row.add_theme_constant_override("separation", -TITLE_BADGE_OVERLAP)
	_vault_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(_vault_row)
	_vault_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vault_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_vault_badge.custom_minimum_size = Vector2.ONE * TITLE_BADGE_SIDE
	_vault_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_vault_badge.z_index = 1
	_vault_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vault_row.add_child(_vault_badge)
	var glow := Gradient.new()
	glow.set_color(0, Color(1, 1, 1, 0.6))
	glow.set_color(1, Color(1, 1, 1, 0.0))
	var glow_texture := GradientTexture2D.new()
	glow_texture.gradient = glow
	glow_texture.fill = GradientTexture2D.FILL_RADIAL
	glow_texture.fill_from = Vector2(0.5, 0.5)
	glow_texture.fill_to = Vector2(0.5, 1.0)
	_vault_glow.texture = glow_texture
	_vault_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vault_glow.show_behind_parent = true
	_vault_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow_side := TITLE_BADGE_SIDE * 1.5
	_vault_glow.size = Vector2.ONE * glow_side
	_vault_glow.position = Vector2.ONE * (TITLE_BADGE_SIDE - glow_side) * 0.5
	_vault_badge.add_child(_vault_glow)
	var vault_pill := PanelContainer.new()
	var gold_pill := StyleBoxTexture.new()
	gold_pill.texture = VAULT_PILL
	gold_pill.set_texture_margin(SIDE_LEFT, 20)
	gold_pill.set_texture_margin(SIDE_RIGHT, 20)
	gold_pill.set_texture_margin(SIDE_TOP, 19)
	gold_pill.set_texture_margin(SIDE_BOTTOM, 20)
	gold_pill.content_margin_left = TITLE_BADGE_OVERLAP + 4
	gold_pill.content_margin_right = 16
	gold_pill.content_margin_top = 2
	gold_pill.content_margin_bottom = 5
	vault_pill.add_theme_stylebox_override("panel", gold_pill)
	vault_pill.custom_minimum_size = Vector2(0, 40)
	vault_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vault_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vault_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vault_row.add_child(vault_pill)
	_vault_title.add_theme_font_override("font", GameTheme.font(900))
	_vault_title.add_theme_font_size_override("font_size", 20)
	_vault_title.add_theme_color_override("font_color", Color("5C3405"))
	_vault_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vault_pill.add_child(_vault_title)

	# The name row: flag, then the name pill (tap it to edit the name). The
	# flag sits beside the pill, never on it, so a name plate shows whole,
	# end caps and all.
	var name_row := HBoxContainer.new()
	name_row.name = "NameRow"
	name_row.add_theme_constant_override("separation", 8)
	side.add_child(name_row)
	_hero_flag.custom_minimum_size = Vector2(46, 46)
	_hero_flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(_hero_flag)
	var name_pill := _name_pill
	name_pill.name = "NamePill"
	name_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_pill.add_theme_stylebox_override("panel", _pill_box(Palette.SURFACE if not Palette.is_light else Color.WHITE, Color(Palette.GOLD, 0.35)))
	# A name plate is painted over the pill's box, under the name.
	name_pill.draw.connect(func() -> void: NamePlate.draw(name_pill, Rect2(Vector2.ZERO, name_pill.size), _plate_id, true))
	name_pill.resized.connect(_fit_name)
	name_row.add_child(name_pill)
	_name_edit.name = "NameEdit"
	_name_edit.max_length = ProfileStore.NAME_MAX
	_name_edit.placeholder_text = "Your name"
	_name_edit.select_all_on_focus = true
	_name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.custom_minimum_size = Vector2(80, 64)
	_name_edit.add_theme_font_override("font", GameTheme.font(800))
	_name_edit.add_theme_font_size_override("font_size", NAME_FONT)
	_name_edit.add_theme_color_override("font_color", Palette.TEXT)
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
	_name_note.add_theme_font_override("font", GameTheme.font(700))
	_name_note.add_theme_font_size_override("font_size", 21)
	_name_note.add_theme_color_override("font_color", Palette.TEXT_SECONDARY)
	_name_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Only shown to explain a rejected name.
	_name_note.text = NAME_HELP
	_name_note.visible = false
	side.add_child(_name_note)
	return card


## A round white button with a pencil (edit).
func _round_pencil(node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = Vector2(62, 62)
	button.icon = PENCIL_ICON
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var round := StyleBoxFlat.new()
	round.bg_color = Color("FFFDF7")
	round.border_color = Color(Palette.GOLD, 0.6)
	round.set_border_width_all(2)
	round.set_corner_radius_all(40)
	round.set_content_margin_all(12)
	round.anti_aliasing = true
	var pressed := round.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("F1E6CC")
	for state: String in ["normal", "hover", "focus"]:
		button.add_theme_stylebox_override(state, round)
	button.add_theme_stylebox_override("pressed", pressed)
	return button


## Warm light behind the avatar.
func _build_glow() -> Control:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(GLOW, 0.4), Color(GLOW, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	var glow := TextureRect.new()
	glow.texture = texture
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return glow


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


## "155 points to Locksmith" with a gold star, and the bar under it.
func _build_rank() -> Control:
	var card := PanelContainer.new()
	var box := _card_box(30)
	box.content_margin_top = 8
	box.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	card.add_child(column)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	var star := TextureRect.new()
	star.texture = STAR_FULL_ICON
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.custom_minimum_size = Vector2(44, 44)
	row.add_child(star)
	var parts: Array[Array] = [[_next_rank_label, 900, Palette.TEXT], [_next_rank_to, 700, Palette.TEXT], [_next_rank_name, 900, RANK_GOLD if Palette.is_light else Palette.GOLD]]
	var words := HBoxContainer.new()
	words.add_theme_constant_override("separation", 8)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	for part: Array in parts:
		var label := part[0] as Label
		label.add_theme_font_override("font", GameTheme.font(part[1]))
		label.add_theme_font_size_override("font_size", 28)
		label.add_theme_color_override("font_color", part[2])
		words.add_child(label)
	_rank_bar.custom_minimum_size = Vector2(0, 16)
	_rank_bar.show_percentage = false
	column.add_child(_rank_bar)
	return card


## Levels, stars, points and chains, each with its icon, split by fine lines.
func _build_stats() -> Control:
	var card := PanelContainer.new()
	var box := _card_box(34)
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	card.add_child(row)
	var icons: Array[Texture2D] = [LEVELS_ICON, STAR_FULL_ICON, TROPHY_ICON, CHAIN_ICON]
	var captions := ["Levels", "Stars", "Points", "Chains"]
	for index: int in captions.size():
		if index > 0:
			var line := ColorRect.new()
			line.color = Color(Palette.TEXT, 0.1)
			line.custom_minimum_size = Vector2(2, 0)
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(line)
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", -4)
		row.add_child(column)
		var icon := TextureRect.new()
		icon.texture = icons[index]
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(0, 40)
		if index == 3:
			icon.self_modulate = Color("3E8BF0")
		column.add_child(icon)
		var value := Label.new()
		value.add_theme_font_override("font", GameTheme.font(900))
		value.add_theme_font_size_override("font_size", 38)
		value.add_theme_color_override("font_color", Palette.TEXT)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(value)
		_stat_labels.append(value)
		var label := Label.new()
		label.add_theme_font_override("font", GameTheme.font(700))
		label.add_theme_font_size_override("font_size", 24)
		label.add_theme_color_override("font_color", Palette.TEXT_SECONDARY)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.text = captions[index]
		column.add_child(label)
	return card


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
	var shelf_box := _card_box(34)
	shelf_box.content_margin_top = 36
	shelf_box.content_margin_bottom = 12
	shelf.add_theme_stylebox_override("panel", shelf_box)
	column.add_child(shelf)
	_medals.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_medals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shelf.add_child(_medals)
	return _achievements_button


## A card row: a gold line icon, a title and a quieter line under it, and a
## chevron; the whole card is the button.
func _build_choice(button: Button, node_name: String, icon: Texture2D, title_text: String, value: Label) -> Control:
	button.name = node_name
	button.custom_minimum_size = Vector2(0, 112)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PremiumCard.style_button(button, _card_box(34))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 30
	row.offset_right = -26
	row.add_theme_constant_override("separation", 26)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	var picture := TextureRect.new()
	picture.texture = icon
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(56, 56)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.self_modulate = Palette.for_mode(Palette.GOLD) if not Palette.is_light else Color("C9861A")
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(picture)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", -4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)
	var title := Label.new()
	title.add_theme_font_override("font", GameTheme.font(800))
	title.add_theme_font_size_override("font_size", 31)
	title.add_theme_color_override("font_color", Palette.TEXT)
	title.text = title_text
	column.add_child(title)
	value.add_theme_font_size_override("font_size", 23)
	value.add_theme_color_override("font_color", Palette.TEXT_SECONDARY)
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(value)
	var chevron := TextureRect.new()
	chevron.texture = CHEVRON_ICON
	chevron.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chevron.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chevron.custom_minimum_size = Vector2(38, 38)
	chevron.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chevron.self_modulate = Palette.TEXT
	chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	_vault_row.visible = not vault_title.is_empty()
	if not vault_title.is_empty():
		_vault_title.text = String(vault_title["name"])
		_vault_badge.texture = load(VaultIcon.PRIZE_ART % String(vault_title["id"])) as Texture2D
		_vault_glow.modulate = VaultTrack.RARITY_COLORS.get(String(vault_title.get("rarity", "")), Palette.GOLD)
	AvatarCatalog.apply_to(_hero_badge, AvatarCatalog.resolve(_profile.avatar_id, level))
	_hero_flag.country = _profile.country
	var country_name := CountryCatalog.name_of(_profile.country)
	_country_label.text = country_name if not country_name.is_empty() else "Choose your flag"
	_hero_frame.frame_id = FrameCatalog.resolve(_profile.frame_id, _tracker, level, _vault_prizes)
	_show_plate(_profile.plate_id if NamePlate.is_unlocked(_profile.plate_id, _vault_prizes) else NamePlate.NONE)
	_place_hero()
	var rank := Rank.for_points(_points)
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
		_name_pill.add_theme_stylebox_override("panel", _pill_box(Palette.SURFACE if not Palette.is_light else Color.WHITE, Color(Palette.GOLD, 0.35)))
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
	return _vault_title.text if _vault_row.visible else ""
