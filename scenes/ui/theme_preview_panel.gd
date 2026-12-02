class_name ThemePreviewPanel
extends Control
## Settings → arrow theme → PREVIEW: a sample board dressed in the theme
## (free and locked arrows in its metals, chains, a rock and the master
## arrow), arriving with the level-start animation and then showing the
## theme's living animation. A locked theme is shown too, under a padlock
## banner with the points it needs, so players see what they are earning.
## USE THIS THEME (unlocked only) or CLOSE. The board takes no taps.

signal use_requested(theme_id: String)
signal closed

const BACKGROUND := preload("res://scenes/ui/screen_background.tscn")
const LOCK_ICON := preload("res://assets/icons/stat_lock.svg")

var _theme: Dictionary = {}
var _layout := VBoxContainer.new()
var _title := MetalLabel.new()
var _status := HBoxContainer.new()
var _status_icon := TextureRect.new()
var _status_label := Label.new()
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
	_status.alignment = BoxContainer.ALIGNMENT_CENTER
	_status.add_theme_constant_override("separation", 10)
	_status_icon.texture = LOCK_ICON
	_status_icon.custom_minimum_size = Vector2(30, 30)
	_status_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_status_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_status.add_child(_status_icon)
	_status_label.theme_type_variation = &"CaptionLabel"
	_status_label.add_theme_font_size_override("font_size", 28)
	_status.add_child(_status_label)
	_layout.add_child(_status)

	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.input_locked = true
	_layout.add_child(_board)

	_use_button.theme_type_variation = &"PrimaryButton"
	_use_button.custom_minimum_size = Vector2(0, 128)
	_use_button.text = "USE THIS THEME"
	_use_button.add_theme_font_override("font", GameTheme.font(900))
	_use_button.add_theme_font_size_override("font_size", 38)
	_use_button.pressed.connect(func() -> void: use_requested.emit(String(_theme.get("id", ""))))
	_layout.add_child(_use_button)
	_close_button.custom_minimum_size = Vector2(0, 104)
	_close_button.text = "CLOSE"
	_close_button.pressed.connect(close)
	_layout.add_child(_close_button)
	PopupStyle.soften_buttons(_layout)
	hide()


## Shows [param theme]; [param unlocked] decides the banner and USE button,
## [param current] hides USE when it is already the player's theme.
func open(theme: Dictionary, unlocked: bool, current: bool) -> void:
	_theme = theme
	_title.text = String(theme["name"]).to_upper()
	_status_icon.visible = not unlocked
	if unlocked:
		_status_label.text = "Your current theme" if current else "Unlocked"
		_status_label.remove_theme_color_override("font_color")
	else:
		_status_label.text = "Locked · unlocks at %s points" % SkinUnlockPanel._thousands(int(theme["points"]))
		_status_label.add_theme_color_override("font_color", Palette.GOLD)
	_use_button.visible = unlocked and not current
	_board.arrow_metal = ArrowTheme.colors_of(theme)
	_board.arrow_skin = ArrowTheme.skin_of(theme)
	_board.arrow_rim = ArrowTheme.rim_of(theme)
	_board.arrow_lock = ArrowTheme.lock_of(theme)
	_board.arrow_idle = ArrowTheme.idle_of(theme)
	_board.arrow_style = ArrowTheme.style_of(theme)
	_board.arrow_entrance = ArrowTheme.entrance_of(theme)
	_board.arrow_entrance_accent = ArrowTheme.accent_of(theme)
	_board.arrow_entrance_burst = ArrowTheme.burst_of(theme)
	show()
	_board.set_board(sample_board())
	_board.input_locked = true
	_board.play_intro()
	_title.play_glint(0.7, 0.3)


func close() -> void:
	if not visible:
		return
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
	return _status_label.text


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
