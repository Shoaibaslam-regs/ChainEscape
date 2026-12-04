class_name ThemePreviewPanel
extends Control
## Settings → arrow theme → PREVIEW: a sample board dressed in the theme
## (free and locked arrows in its metals, chains, a rock and the master
## arrow), arriving with the level-start animation, then releasing a few
## arrows by itself and showing the theme's living animation, all with the
## theme's own sounds. A locked theme is shown too, under a padlock
## banner with the points it needs, so players see what they are earning.
## USE THIS THEME (unlocked only) or CLOSE. The board takes no taps.

signal use_requested(theme_id: String)
signal closed

const BACKGROUND := preload("res://scenes/ui/screen_background.tscn")

## Free arrows released after the entrance, one after another.
const RELEASES: Array[Vector2i] = [Vector2i(0, 0), Vector2i(2, 0), Vector2i(3, 4)]
const RELEASE_DELAY := 0.5
const RELEASE_EVERY := 0.6

var _feedback: Feedback
## The game's own theme, put back when the preview closes.
var _sound_theme: String = ""
var _release_tween: Tween
var _theme: Dictionary = {}
var _layout := VBoxContainer.new()
var _title := MetalLabel.new()
var _status_label := Label.new()
## Locked themes: a big padlock, the points needed and how close the player is.
var _lock_banner := PanelContainer.new()
var _lock_title := Label.new()
var _lock_progress := Label.new()
var _lock_bar := ProgressBar.new()
var _locked_button := Button.new()
var _board := BoardView.new()
var _use_button := Button.new()
var _close_button := Button.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := BACKGROUND.instantiate() as Control
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_bottom", 40)
	add_child(margin)
	_layout.add_theme_constant_override("separation", 14)
	margin.add_child(_layout)

	var overline := Label.new()
	overline.theme_type_variation = &"OverlineLabel"
	overline.text = "THEME PREVIEW"
	overline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layout.add_child(overline)
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", 60)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layout.add_child(_title)
	_status_label.theme_type_variation = &"CaptionLabel"
	_status_label.add_theme_font_size_override("font_size", 28)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layout.add_child(_status_label)
	_layout.add_child(_build_lock_banner())

	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.input_locked = true
	_board.twist_arriving.connect(_play.bind(Feedback.Sound.TWIST_ARRIVE))
	_board.intro_finished.connect(_play_releases)
	_layout.add_child(_board)

	_use_button.theme_type_variation = &"PrimaryButton"
	_use_button.custom_minimum_size = Vector2(0, 128)
	_use_button.text = "USE THIS THEME"
	_use_button.add_theme_font_override("font", GameTheme.font(900))
	_use_button.add_theme_font_size_override("font_size", 38)
	_use_button.pressed.connect(func() -> void: use_requested.emit(String(_theme.get("id", ""))))
	_layout.add_child(_use_button)
	# In USE's place while the theme is locked.
	_locked_button.name = "LockedButton"
	_locked_button.disabled = true
	_locked_button.custom_minimum_size = Vector2(0, 128)
	_locked_button.text = "LOCKED"
	_locked_button.add_theme_font_override("font", GameTheme.font(900))
	_locked_button.add_theme_font_size_override("font_size", 38)
	_layout.add_child(_locked_button)
	_close_button.custom_minimum_size = Vector2(0, 104)
	_close_button.text = "CLOSE"
	_close_button.pressed.connect(close)
	_layout.add_child(_close_button)
	PopupStyle.soften_buttons(_layout)
	var grey := StyleBoxFlat.new()
	grey.bg_color = Palette.CELL
	grey.set_corner_radius_all(GameTheme.BUTTON_RADIUS)
	_locked_button.add_theme_stylebox_override("disabled", grey)
	_locked_button.add_theme_color_override("font_disabled_color", Palette.TEXT_TERTIARY)
	hide()


func _build_lock_banner() -> Control:
	var box := PopupStyle.soft_box()
	box.set_border_width_all(2)
	box.border_color = Color(Palette.GOLD, 0.7)
	box.content_margin_top = 12
	box.content_margin_bottom = 16
	_lock_banner.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_lock_banner.add_child(row)
	var lock := LockIcon.new()
	lock.custom_minimum_size = Vector2(104, 112)
	row.add_child(lock)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 2)
	row.add_child(column)
	_lock_title.add_theme_font_override("font", GameTheme.font(800))
	_lock_title.add_theme_font_size_override("font_size", 31)
	column.add_child(_lock_title)
	_lock_progress.theme_type_variation = &"CaptionLabel"
	_lock_progress.add_theme_font_size_override("font_size", 25)
	column.add_child(_lock_progress)
	_lock_bar.custom_minimum_size = Vector2(0, 14)
	_lock_bar.show_percentage = false
	column.add_child(_lock_bar)
	return _lock_banner


func set_feedback(feedback: Feedback) -> void:
	_feedback = feedback


func _play(sound: Feedback.Sound, pitch: float = 1.0) -> void:
	if _feedback != null:
		_feedback.play(sound, pitch)


func _play_releases() -> void:
	_stop_releases()
	if not visible:
		return
	_release_tween = create_tween()
	_release_tween.tween_interval(RELEASE_DELAY)
	for index: int in RELEASES.size():
		_release_tween.tween_callback(_release.bind(index))
		_release_tween.tween_interval(RELEASE_EVERY)


func _release(index: int) -> void:
	_play(Feedback.Sound.EXIT, ReleaseStreak.pitch_for(index + 1))
	# Only the preview itself may tap this board.
	_board.input_locked = false
	_board.tap_at(_board.cell_to_local(RELEASES[index]))
	_board.input_locked = true


func _stop_releases() -> void:
	if _release_tween != null:
		_release_tween.kill()
		_release_tween = null


## Shows [param theme]; [param unlocked] decides the banner and USE button,
## [param current] hides USE when it is already the player's theme.
## [param points]: the player's, for a locked theme's progress.
func open(theme: Dictionary, unlocked: bool, current: bool, points: int = 0) -> void:
	_stop_releases()
	if _feedback != null:
		if not visible:
			_sound_theme = _feedback.arrow_theme
		_feedback.arrow_theme = theme["id"]
	_theme = theme
	_title.text = String(theme["name"]).to_upper()
	_status_label.visible = unlocked
	_lock_banner.visible = not unlocked
	_locked_button.visible = not unlocked
	if unlocked:
		_status_label.text = "Your current theme" if current else "Unlocked"
	else:
		var needed := int(theme["points"])
		_lock_title.text = "Locked · %s points to go" % SkinUnlockPanel._thousands(maxi(needed - points, 0))
		_lock_progress.text = "%s / %s points" % [SkinUnlockPanel._thousands(points), SkinUnlockPanel._thousands(needed)]
		_lock_bar.value = 100.0 * points / maxf(needed, 1.0)
	_use_button.visible = unlocked and not current
	_board.apply_theme(theme)
	show()
	_board.set_board(sample_board())
	_board.input_locked = true
	_play(Feedback.Sound.LEVEL_START)
	_board.play_intro()
	_title.play_glint(0.7, 0.3)


func close() -> void:
	if not visible:
		return
	_stop_releases()
	if _feedback != null:
		_feedback.arrow_theme = _sound_theme
	_board.set_board(null)
	hide()
	closed.emit()


func get_theme_id() -> String:
	return String(_theme.get("id", ""))


func get_board_view() -> BoardView:
	return _board


func get_use_button() -> Button:
	return _use_button


func get_close_button() -> Button:
	return _close_button


func get_status_text() -> String:
	return _lock_title.text if _lock_banner.visible else _status_label.text


## A small showcase board: free arrows, two locked arrows on chains (one
## waits on two keys), a rock arrow and the master arrow.
static func sample_board() -> BoardState:
	var board := BoardState.new(Vector2i(5, 5))
	board.add_arrow(Vector2i(0, 0), Arrow.Direction.UP)
	board.add_arrow(Vector2i(2, 0), Arrow.Direction.UP)
	var key := board.add_arrow(Vector2i(4, 0), Arrow.Direction.RIGHT)
	var rock := board.add_arrow(Vector2i(1, 1), Arrow.Direction.LEFT)
	board.set_rock(rock)
	var locked := board.add_arrow(Vector2i(4, 2), Arrow.Direction.DOWN)
	board.add_dependency(locked, key)
	var master := board.add_arrow(Vector2i(2, 2), Arrow.Direction.DOWN)
	board.set_master(master)
	var second_key := board.add_arrow(Vector2i(0, 4), Arrow.Direction.LEFT)
	var double := board.add_arrow(Vector2i(0, 2), Arrow.Direction.LEFT)
	board.add_dependency(double, key)
	board.add_dependency(double, second_key)
	board.add_arrow(Vector2i(3, 4), Arrow.Direction.DOWN)
	board.add_arrow(Vector2i(4, 4), Arrow.Direction.RIGHT)
	return board
