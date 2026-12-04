class_name SettingsPanel
extends Control
## Settings overlay, opened from Home or from Pause. Saves each change
## immediately. Resetting progress asks for confirmation first.

signal closed
signal settings_changed
signal reset_confirmed
## TEST (debug builds only): show the "New arrow skin" pop-up for a theme.
signal test_skin_popup_requested(theme_id: String)

var _settings: SettingsStore
var _points: int = 0
var _swatches: Array[ThemeSwatch] = []

@onready var _sound_toggle: CheckButton = %SoundToggle
@onready var _vibration_toggle: CheckButton = %VibrationToggle
@onready var _music_toggle: CheckButton = %MusicToggle
@onready var _motion_toggle: CheckButton = %MotionToggle
@onready var _reset_button: Button = %ResetButton
@onready var _confirm_card: Control = %ConfirmCard
@onready var _version_label: Label = %VersionLabel
@onready var _theme_row: GridContainer = %ThemeRow
@onready var _theme_caption: Label = %ThemeCaption


## Credits for what the game uses from others (all free for any use; see
## docs/audio_previews/MUSIC_SOURCES.md). Everything else is made for the game.
const CREDITS := "Music: \"November Snow\" by cynicmusic · Whoosh: Swishes Sound Pack · both CC0, OpenGameArt · Font: Cairo (OFL) · Flags: flag-icons (MIT)"


func _add_credits() -> void:
	# Shares the version line's block (one quiet footer, no extra row).
	_version_label.text += "\n" + CREDITS
	_version_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_version_label.add_theme_font_size_override("font_size", 16)
	_version_label.add_theme_constant_override("line_spacing", -2)


func get_credits_text() -> String:
	return CREDITS


func _ready() -> void:
	%BackButton.pressed.connect(close)
	_sound_toggle.toggled.connect(_on_toggle.bind("sound_enabled"))
	_vibration_toggle.toggled.connect(_on_toggle.bind("vibration_enabled"))
	_music_toggle.toggled.connect(_on_toggle.bind("music_enabled"))
	_motion_toggle.toggled.connect(_on_toggle.bind("reduced_motion"))
	%LightModeToggle.toggled.connect(_on_toggle.bind("light_mode"))
	# One compact card: five switches, no line under the last.
	var slim := (get_theme_stylebox("panel", &"CardPanel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	slim.content_margin_top = 8
	slim.content_margin_bottom = 8
	(find_child("GameCard") as PanelContainer).add_theme_stylebox_override("panel", slim)
	var roomy := slim.duplicate() as StyleBoxFlat
	roomy.content_margin_top = 14
	roomy.content_margin_bottom = 14
	(find_child("ThemeCard") as PanelContainer).add_theme_stylebox_override("panel", roomy)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		(%LightModeToggle as CheckButton).add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_reset_button.pressed.connect(_show_confirm.bind(true))
	%CancelResetButton.pressed.connect(_show_confirm.bind(false))
	%ConfirmResetButton.pressed.connect(_on_reset_confirmed)
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	_version_label.text = "Chain Escape · version %s" % version
	_add_credits()
	for theme: Dictionary in ArrowTheme.THEMES:
		var swatch := ThemeSwatch.new()
		swatch.theme_id = theme["id"]
		swatch.caption = theme["name"]
		swatch.points = theme["points"]
		swatch.colors = ArrowTheme.colors_of(theme)
		if theme.has("icon"):
			swatch.icon_texture = load(theme["icon"])
		swatch.tooltip_text = theme["name"]
		swatch.pressed.connect(_on_theme_pressed.bind(theme["id"]))
		_theme_row.add_child(swatch)
		_swatches.append(swatch)
	_build_caption_line()
	add_child(_preview)
	_preview.use_requested.connect(func(id: String) -> void:
		_preview.close()
		_on_theme_pressed(id))


## [param points] decides which arrow themes are unlocked.
func open(settings: SettingsStore, points: int = 0) -> void:
	_settings = settings
	_points = points
	_refresh_themes()
	_sound_toggle.set_pressed_no_signal(settings.sound_enabled)
	_vibration_toggle.set_pressed_no_signal(settings.vibration_enabled)
	_music_toggle.set_pressed_no_signal(settings.music_enabled)
	_motion_toggle.set_pressed_no_signal(settings.reduced_motion)
	(%LightModeToggle as CheckButton).set_pressed_no_signal(settings.light_mode)
	_show_confirm(false)
	show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)


func close() -> void:
	hide()
	closed.emit()


func get_toggle(setting_name: String) -> CheckButton:
	match setting_name:
		"sound_enabled":
			return _sound_toggle
		"vibration_enabled":
			return _vibration_toggle
		"music_enabled":
			return _music_toggle
		"reduced_motion":
			return _motion_toggle
	return null


func get_theme_caption() -> String:
	return _theme_caption.text


## Taps a theme swatch (tests use this like a player's tap).
func choose_theme(id: String) -> void:
	_on_theme_pressed(id)


func _refresh_themes() -> void:
	var current := ArrowTheme.resolve(_settings.arrow_theme, _points)
	for swatch: ThemeSwatch in _swatches:
		swatch.is_locked = not ArrowTheme.is_unlocked(swatch.theme_id, _points)
		swatch.is_selected = swatch.theme_id == current["id"]
	_focus_gem(current["id"])
	_show_caption(current)


func _show_caption(theme: Dictionary) -> void:
	if ArrowTheme.is_unlocked(theme["id"], _points):
		_theme_caption.text = theme["name"]
	else:
		var needed: int = theme["points"]
		_theme_caption.text = "%s · %s points" % [theme["name"], SkinUnlockPanel._thousands(needed)]


func _on_theme_pressed(id: String) -> void:
	if _settings == null:
		return
	_focus_gem(id)
	for swatch: ThemeSwatch in _swatches:
		if swatch.theme_id == id:
			swatch.pop()
	if not ArrowTheme.is_unlocked(id, _points):
		_show_caption(ArrowTheme.find(id))
		return
	_settings.arrow_theme = id
	_settings.save_settings()
	_refresh_themes()
	settings_changed.emit()


## Highlights the gem last tapped, locked or not (PREVIEW shows it).
func _focus_gem(id: String) -> void:
	_focused_theme = id
	for swatch: ThemeSwatch in _swatches:
		swatch.is_focused = swatch.theme_id == id


func _on_toggle(pressed: bool, setting_name: String) -> void:
	if _settings == null:
		return
	_settings.set(setting_name, pressed)
	_settings.save_settings()
	settings_changed.emit()


## The question takes the place of the rows below, so it always fits.
func _show_confirm(asking: bool) -> void:
	_confirm_card.visible = asking
	for row: Control in [_reset_button, find_child("PrivacyNote") as Control, _version_label]:
		row.visible = not asking


func _on_reset_confirmed() -> void:
	_show_confirm(false)
	reset_confirmed.emit()


## TEST, debug builds only (never in a release build): each tap shows the
## "New arrow skin" pop-up for the next earnable theme.
var _test_skin_index: int = 0
## The gem last tapped (PREVIEW shows it).
var _focused_theme: String = ArrowTheme.DEFAULT_ID
var _preview := ThemePreviewPanel.new()


## The line under the gems: the tapped gem's name and points, and PREVIEW.
## Debug builds also get the skin pop-up test button, beside the heading.
func _build_caption_line() -> void:
	var caption := %ThemeCaption as Label
	var parent := caption.get_parent()
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	parent.add_child(line)
	parent.move_child(line, caption.get_index())
	caption.reparent(line)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.size_flags_vertical = Control.SIZE_FILL
	var preview := _slim_button("PreviewThemeButton", "PREVIEW")
	preview.pressed.connect(preview_theme)
	line.add_child(preview)
	if OS.is_debug_build():
		var test := _slim_button("TestSkinPopupButton", "TEST POP-UP")
		test.pressed.connect(func() -> void:
			var earnable := ArrowTheme.THEMES.filter(func(theme: Dictionary) -> bool: return theme.has("icon"))
			var theme: Dictionary = earnable[_test_skin_index % earnable.size()]
			_test_skin_index += 1
			test_skin_popup_requested.emit(theme["id"]))
		var heading := find_child("ThemeHeading") as Label
		var row := HBoxContainer.new()
		heading.add_sibling(row)
		heading.reparent(row)
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		test.add_theme_font_size_override("font_size", 17)
		row.add_child(test)


func _slim_button(button_name: String, text: String) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.add_theme_font_size_override("font_size", 23)
	var slim := StyleBoxFlat.new()
	slim.bg_color = Palette.SOFT_BUTTON
	slim.set_corner_radius_all(GameTheme.BUTTON_RADIUS)
	slim.border_color = Color(Palette.GOLD, 0.6)
	slim.set_border_width_all(2)
	slim.content_margin_left = 18
	slim.content_margin_right = 18
	slim.content_margin_top = 6
	slim.content_margin_bottom = 6
	for state: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, slim)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return button


## PREVIEW: the gem last tapped (or the current theme) on a sample board.
func preview_theme() -> void:
	var theme := ArrowTheme.find(_focused_theme)
	var current := ArrowTheme.resolve(_settings.arrow_theme, _points) if _settings != null else ArrowTheme.THEMES[0]
	_preview.open(theme, ArrowTheme.is_unlocked(theme["id"], _points), theme["id"] == current["id"], _points)


## For the theme preview's sounds.
func set_feedback(feedback: Feedback) -> void:
	_preview.set_feedback(feedback)


func get_preview_panel() -> ThemePreviewPanel:
	return _preview


## Back on Settings closes the preview first.
func handle_back() -> bool:
	if _preview.visible:
		_preview.close()
		return true
	return false


func get_test_skin_button() -> Button:
	return find_child("TestSkinPopupButton", true, false) as Button


func get_light_mode_toggle() -> CheckButton:
	return %LightModeToggle as CheckButton
