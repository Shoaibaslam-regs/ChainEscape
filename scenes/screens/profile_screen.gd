class_name ProfileScreen
extends Control
## The player's account: avatar, name, rank, stats, best medals (the way into
## Achievements), and social login (Facebook, "coming soon" until the OAuth flow is plugged into
## SocialLogin). Opened from the player card on Home.

signal back_requested
signal achievements_requested
## CUSTOMIZE: the avatar and frame screen.
signal customize_requested

const BACK_ICON := preload("res://assets/icons/back.svg")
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
var _name_note := Label.new()
var _rank_label := Label.new()
var _achievements_button := Button.new()
var _achievements_count := Label.new()
var _facebook_button := Button.new()
var _account_note := Label.new()
## The animated premium frame around the hero badge, and the picker tiles.
var _hero_frame := AnimatedFrame.new()
var _hero_badge: TextureRect
var _customize_button := Button.new()
var _country_button := Button.new()
var _country_label := Label.new()
var _customize_label := Label.new()
var _next_rank_label := Label.new()
var _rank_bar := ProgressBar.new()
## Where the avatar stands, and the row of best medals.
var _stage := Control.new()
var _medals := HBoxContainer.new()
var _stat_labels: Array[Label] = []
var _stars: int = 0
var _hero_flag := FlagBadge.new()
var _picker := CountryPicker.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	_login.finished.connect(_on_login_finished)


func setup(profile: ProfileStore, points: int, tracker: AchievementTracker, stars: int = 0) -> void:
	_profile = profile
	_stars = stars
	_points = points
	_tracker = tracker
	_refresh()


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

func _build() -> void:
	add_child(BACKGROUND.instantiate())
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 48)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 32)
	add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 16)
	margin.add_child(layout)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 24)
	layout.add_child(top)
	var back := Button.new()
	back.name = "BackButton"
	back.custom_minimum_size = Vector2(88, 88)
	back.theme_type_variation = &"IconButton"
	back.icon = BACK_ICON
	back.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.expand_icon = true
	back.tooltip_text = "Back"
	back.pressed.connect(back_requested.emit)
	top.add_child(back)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 42)
	title.text = "PROFILE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(title)

	layout.add_child(_build_hero())
	layout.add_child(_build_stats())
	layout.add_child(_build_achievements_card())
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 16)
	choices.add_child(_build_choice(_customize_button, "CustomizeButton", "AVATAR & FRAME", _customize_label))
	choices.add_child(_build_choice(_country_button, "CountryButton", "COUNTRY", _country_label))
	_customize_label.text = "Customize  ›"
	_customize_button.pressed.connect(customize_requested.emit)
	_country_button.pressed.connect(func() -> void: _picker.open(_profile.country if _profile != null else CountryCatalog.NONE))
	layout.add_child(choices)
	add_child(_picker)
	_picker.chosen.connect(func(code: String) -> void:
		if _profile != null:
			_profile.set_country(code)
		_refresh())
	layout.add_child(_build_account())


## The avatar in its frame, large, with the name and rank below. Takes the
## spare height on tall phones.
func _build_hero() -> Control:
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 3.0
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	card.add_child(column)
	_stage.custom_minimum_size = Vector2(0, 220)
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_stage)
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
	_name_edit.name = "NameEdit"
	_name_edit.max_length = ProfileStore.NAME_MAX
	_name_edit.placeholder_text = "Your name"
	_name_edit.select_all_on_focus = true
	_name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_edit.expand_to_text_length = true
	_name_edit.custom_minimum_size = Vector2(200, 0)
	_name_edit.add_theme_font_override("font", GameTheme.font(800))
	_name_edit.add_theme_font_size_override("font_size", 38)
	_name_edit.add_theme_color_override("font_color", Palette.TEXT)
	_name_edit.add_theme_color_override("caret_color", Palette.GOLD)
	var field := StyleBoxFlat.new()
	field.bg_color = Palette.SURFACE
	field.set_corner_radius_all(16)
	field.content_margin_left = 18
	field.content_margin_right = 18
	var field_focus := field.duplicate() as StyleBoxFlat
	field_focus.set_border_width_all(3)
	field_focus.border_color = Palette.GOLD
	_name_edit.add_theme_stylebox_override("normal", field)
	_name_edit.add_theme_stylebox_override("focus", field_focus)
	_name_edit.text_submitted.connect(func(_text: String) -> void: _name_edit.release_focus())
	_name_edit.focus_exited.connect(_commit_name)
	# The flag sits before the name.
	_hero_flag.custom_minimum_size = Vector2(46, 46)
	_hero_flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var name_row := HBoxContainer.new()
	name_row.alignment = BoxContainer.ALIGNMENT_CENTER
	name_row.add_theme_constant_override("separation", 12)
	name_row.add_child(_hero_flag)
	name_row.add_child(_name_edit)
	column.add_child(name_row)
	_name_note.theme_type_variation = &"CaptionLabel"
	_name_note.add_theme_font_size_override("font_size", 20)
	_name_note.add_theme_color_override("font_color", Palette.TEXT_TERTIARY)
	_name_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_note.text = NAME_HELP
	column.add_child(_name_note)
	var rank_row := HBoxContainer.new()
	column.add_child(rank_row)
	_rank_label.theme_type_variation = &"OverlineLabel"
	_rank_label.add_theme_color_override("font_color", Palette.GOLD)
	_rank_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rank_row.add_child(_rank_label)
	_next_rank_label.theme_type_variation = &"CaptionLabel"
	_next_rank_label.add_theme_font_size_override("font_size", 20)
	_next_rank_label.add_theme_color_override("font_color", Palette.TEXT_SECONDARY)
	rank_row.add_child(_next_rank_label)
	_rank_bar.custom_minimum_size = Vector2(0, 12)
	_rank_bar.show_percentage = false
	column.add_child(_rank_bar)
	return card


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
	var room := minf(_stage.size.y, 400.0)
	var frame := FrameCatalog.find(_hero_frame.frame_id)
	var side := minf(room * 0.86, 310.0)
	var centre := _stage.size * 0.5
	if frame.has("hole"):
		var hole: Vector3 = frame["hole"]
		side = room * 2.0 * hole.z / 1.08
		centre += (Vector2(hole.x, hole.y) - Vector2(0.5, 0.5)) * room
	_hero_badge.size = Vector2(side, side)
	_hero_badge.position = centre - _hero_badge.size * 0.5


## Levels, stars, points and chains.
func _build_stats() -> Control:
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	var row := HBoxContainer.new()
	var box := PopupStyle.soft_box()
	box.content_margin_top = 10
	box.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", box)
	card.add_child(row)
	for caption: String in ["LEVELS", "STARS", "POINTS", "CHAINS"]:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", -6)
		row.add_child(column)
		var value := Label.new()
		value.add_theme_font_override("font", GameTheme.font(900))
		value.add_theme_font_size_override("font_size", 36)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(value)
		_stat_labels.append(value)
		var label := Label.new()
		label.theme_type_variation = &"OverlineLabel"
		label.add_theme_font_size_override("font_size", 18)
		label.add_theme_color_override("font_color", Palette.TEXT_TERTIARY)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.text = caption
		column.add_child(label)
	return card


## The best medals; the whole card opens Achievements.
func _build_achievements_card() -> Control:
	_achievements_button.name = "AchievementsButton"
	_achievements_button.custom_minimum_size = Vector2(0, 186)
	PopupStyle.style_secondary(_achievements_button)
	_achievements_button.pressed.connect(achievements_requested.emit)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 28
	column.offset_right = -28
	column.offset_top = 10
	column.offset_bottom = -12
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_achievements_button.add_child(column)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	var label := Label.new()
	label.theme_type_variation = &"HeadingLabel"
	label.add_theme_font_size_override("font_size", 28)
	label.text = "Achievements"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	_achievements_count.theme_type_variation = &"OverlineLabel"
	_achievements_count.add_theme_color_override("font_color", Palette.GOLD)
	row.add_child(_achievements_count)
	_medals.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_medals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_medals)
	return _achievements_button


## A half-width button: what it is, and the current choice below.
func _build_choice(button: Button, node_name: String, caption: String, value: Label) -> Control:
	button.name = node_name
	button.custom_minimum_size = Vector2(0, 96)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PopupStyle.style_secondary(button)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 24
	column.offset_right = -20
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", -4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(column)
	var label := Label.new()
	label.theme_type_variation = &"OverlineLabel"
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Palette.TEXT_TERTIARY)
	label.text = caption
	column.add_child(label)
	value.theme_type_variation = &"HeadingLabel"
	value.add_theme_font_size_override("font_size", 27)
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(value)
	return button


func _build_account() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_facebook_button.name = "FacebookButton"
	_facebook_button.custom_minimum_size = Vector2(0, 88)
	_facebook_button.text = "Continue with Facebook"
	_facebook_button.icon = FACEBOOK_ICON
	_facebook_button.add_theme_constant_override("icon_max_width", 40)
	_facebook_button.add_theme_constant_override("h_separation", 16)
	_facebook_button.add_theme_font_size_override("font_size", 28)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_facebook_button.add_theme_color_override(state, Color.WHITE)
	var blue := StyleBoxFlat.new()
	blue.bg_color = FACEBOOK_BLUE
	blue.set_corner_radius_all(24)
	blue.content_margin_left = 32
	blue.content_margin_right = 32
	var blue_pressed := blue.duplicate() as StyleBoxFlat
	blue_pressed.bg_color = FACEBOOK_BLUE.darkened(0.2)
	for state: String in ["normal", "hover", "focus"]:
		_facebook_button.add_theme_stylebox_override(state, blue)
	_facebook_button.add_theme_stylebox_override("pressed", blue_pressed)
	_facebook_button.pressed.connect(_on_facebook_pressed)
	box.add_child(_facebook_button)
	_account_note.name = "AccountNote"
	_account_note.theme_type_variation = &"CaptionLabel"
	_account_note.add_theme_color_override("font_color", Palette.TEXT_TERTIARY)
	_account_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_account_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_account_note.text = "Save your progress and play with friends."
	box.add_child(_account_note)
	return box


func get_country_button() -> Button:
	return _country_button


func get_country_picker() -> CountryPicker:
	return _picker


func get_hero_flag() -> FlagBadge:
	return _hero_flag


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
	var level := _points / ProgressStore.POINTS_PER_LEVEL
	AvatarCatalog.apply_to(_hero_badge, AvatarCatalog.resolve(_profile.avatar_id, level))
	_hero_flag.country = _profile.country
	var country_name := CountryCatalog.name_of(_profile.country)
	_country_label.text = ("%s  ›" % country_name) if not country_name.is_empty() else "Choose  ›"
	_hero_frame.frame_id = FrameCatalog.resolve(_profile.frame_id, _tracker, level)
	_place_hero()
	var rank := Rank.for_points(_points)
	_rank_label.text = String(rank["name"]).to_upper()
	_next_rank_label.text = "%s points to %s" % [AchievementsScreen.with_commas(int(rank["next_points"]) - _points), rank["next_name"]] if int(rank["next_points"]) >= 0 else "Top rank"
	_rank_bar.value = Rank.progress(_points) * 100.0
	var chains := _tracker.get_stat(AchievementTracker.STAT_CHAINS_BROKEN) if _tracker != null else 0
	var stats: Array[int] = [level, _stars, _points, chains]
	for index: int in stats.size():
		_stat_labels[index].text = AchievementsScreen.with_commas(stats[index])
	for medal: Node in _medals.get_children():
		medal.queue_free()
	if _tracker != null:
		for definition: Dictionary in _tracker.showcase(MEDALS_SHOWN):
			var medal := MedalView.create(definition["id"], _tracker.is_unlocked(definition["id"]), 0)
			medal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_medals.add_child(medal)
	var total := AchievementTracker.DEFINITIONS.size()
	var unlocked := _tracker.unlocked_count() if _tracker != null else 0
	_achievements_count.text = "%d/%d  ›" % [unlocked, total]
	if _profile.linked_provider == SocialLogin.FACEBOOK:
		_facebook_button.text = "Connected to Facebook"


func _commit_name() -> void:
	if _profile == null:
		return
	if _profile.set_player_name(_name_edit.text):
		_name_edit.text = _profile.player_name
		_name_note.text = NAME_HELP
	else:
		_name_edit.text = _profile.player_name
		_name_note.text = NAME_INVALID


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
