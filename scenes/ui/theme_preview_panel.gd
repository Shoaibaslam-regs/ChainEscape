class_name ThemePreviewPanel
extends Control
## Settings → Arrow style → PREVIEW: a sample board dressed in the theme
## (free and locked arrows in its metals, chains, a rock and the master
## arrow), arriving with the level-start animation, then releasing a few
## arrows by itself and showing the theme's living animation, all with the
## theme's own sounds. A theme with its own scenery (ThemeScreen) is shown
## over it, in its colours. A locked theme is shown too, under a padlock
## banner that says how to get it: the points it needs, or its price in the
## Shop with a BUY button (see [signal buy_requested]).
## USE THIS THEME (unlocked only) or CLOSE. The board takes no taps.
## A trail, chain skin or lock break is shown the same way, on the theme in use
## (see [method open_part]).

signal use_requested(theme_id: String)
## BUY was tapped. Nothing is bought here: whoever listens asks first.
signal buy_requested(product: String)
signal closed

const BACKGROUND := preload("res://scenes/ui/screen_background.tscn")

## Free arrows released after the entrance, one after another.
const RELEASES: Array[Vector2i] = [Vector2i(0, 0), Vector2i(2, 0), Vector2i(3, 4)]
## For chains and locks: the keys, so each chain breaks and its lock opens.
const KEY_RELEASES: Array[Vector2i] = [Vector2i(4, 0), Vector2i(0, 4), Vector2i(4, 2)]
const KEY_EVERY := 1.5
const RELEASE_DELAY := 0.5
const RELEASE_EVERY := 0.6

var _feedback: Feedback
## The game's own theme, put back when the preview closes.
var _sound_theme: String = ""
var _release_tween: Tween
var _theme: Dictionary = {}
## What USE puts on.
var _id := ""
var _releases := RELEASES
var _every := RELEASE_EVERY
var _overline := Label.new()
var _layout := VBoxContainer.new()
var _title := MetalLabel.new()
var _status_label := Label.new()
## Locked themes: a big padlock, the points needed and how close the player is.
var _lock_banner := PanelContainer.new()
var _lock_title := Label.new()
var _lock_progress := Label.new()
var _lock_bar := ProgressBar.new()
## How to get it, in plain words.
var _lock_how := Label.new()
var _lock_box: StyleBoxFlat
var _plain_background: Control
var _scene := ThemeScene.new()
## The theme's own colours (ThemeScreen.of), {} on the plain background.
var _look: Dictionary = {}
## CLOSE's own boxes, put back on the plain background.
var _plain_close: Dictionary = {}
## Reduced motion: the scenery stands still.
var calm := false
## The Shop product on show while it can be bought, or "".
var _product := ""
var _buy_button := Button.new()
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
	_plain_background = background
	_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_scene)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_bottom", 40)
	add_child(margin)
	_layout.add_theme_constant_override("separation", 14)
	margin.add_child(_layout)

	_overline.theme_type_variation = &"OverlineLabel"
	_overline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layout.add_child(_overline)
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
	_board.plain_chain_broken.connect(_play.bind(Feedback.Sound.CHAIN_BREAK))
	_board.premium_broken.connect(func(style: String, is_lock: bool) -> void:
		if _feedback != null:
			_feedback.play_break(style, is_lock))
	_layout.add_child(_board)

	_use_button.theme_type_variation = &"PrimaryButton"
	_use_button.custom_minimum_size = Vector2(0, 128)
	_use_button.text = "USE THIS THEME"
	_use_button.add_theme_font_override("font", GameTheme.font(900))
	_use_button.add_theme_font_size_override("font_size", 38)
	_use_button.pressed.connect(func() -> void: use_requested.emit(_id))
	_layout.add_child(_use_button)
	# In USE's place while a Shop item is not bought yet.
	_buy_button.name = "BuyButton"
	_buy_button.theme_type_variation = &"PrimaryButton"
	_buy_button.custom_minimum_size = Vector2(0, 128)
	_buy_button.add_theme_font_override("font", GameTheme.font(900))
	_buy_button.add_theme_font_size_override("font_size", 38)
	_buy_button.pressed.connect(func() -> void: buy_requested.emit(_product))
	_layout.add_child(_buy_button)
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
	_lock_box = box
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
	_lock_how.theme_type_variation = &"CaptionLabel"
	_lock_how.add_theme_font_size_override("font_size", 23)
	_lock_how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_lock_how)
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
	for index: int in _releases.size():
		_release_tween.tween_callback(_release.bind(index))
		_release_tween.tween_interval(_every)


func _release(index: int) -> void:
	_play(Feedback.Sound.EXIT, ReleaseStreak.pitch_for(index + 1))
	# Only the preview itself may tap this board.
	_board.input_locked = false
	_board.tap_at(_board.cell_to_local(_releases[index]))
	_board.input_locked = true


func _stop_releases() -> void:
	if _release_tween != null:
		_release_tween.kill()
		_release_tween = null


## Shows [param theme]; [param unlocked] decides the banner and USE button,
## [param current] hides USE when it is already the player's theme.
## [param points]: the player's, for a locked theme's progress.
func open(theme: Dictionary, unlocked: bool, current: bool, points: int = 0) -> void:
	FramePacer.wake(8.0)
	_id = theme["id"]
	_releases = RELEASES
	_every = RELEASE_EVERY
	_overline.text = "THEME PREVIEW"
	_use_button.text = "USE THIS THEME"
	_title.text = String(theme["name"]).to_upper()
	if unlocked:
		_status_label.text = "Your current theme" if current else "Unlocked"
	elif ArrowTheme.is_shop(theme):
		var chains := ChainSkin.theme_chains(theme)
		_say_shop(String(theme["shop"]), "Comes with its own background%s." % ("" if chains == "Theme default" else " and %s chains" % chains))
	else:
		var needed := int(theme["points"])
		_lock_title.text = "Locked · %s points to go" % SkinUnlockPanel._thousands(maxi(needed - points, 0))
		_lock_progress.text = "%s / %s points" % [SkinUnlockPanel._thousands(points), SkinUnlockPanel._thousands(needed)]
		_lock_how.text = "Every new level you clear gives %d points." % ProgressStore.POINTS_PER_LEVEL
		_lock_bar.value = 100.0 * points / maxf(needed, 1.0)
	_lock_bar.visible = not ArrowTheme.is_shop(theme)
	_product = String(theme["shop"]) if not unlocked and ArrowTheme.is_shop(theme) else ""
	_show_board(theme, unlocked, current)


## Shows one part of the look: [param look] is the theme in use wearing it,
## [param part] its tab's word ("Trail", "Chains", "Locks") and
## [param where] what a locked one needs.
func open_part(look: Dictionary, id: String, part: String, title: String, unlocked: bool, current: bool, where: String) -> void:
	FramePacer.wake(8.0)
	_id = id
	var keys := part != "Trail"
	_releases = KEY_RELEASES if keys else RELEASES
	_every = KEY_EVERY if keys else RELEASE_EVERY
	_overline.text = part.to_upper() + " PREVIEW"
	_use_button.text = "USE THIS TRAIL" if part == "Trail" else "USE THESE CHAINS" if part == "Chains" else "USE THIS EFFECT"
	_title.text = title.to_upper()
	_status_label.text = "In use" if current else "Unlocked"
	_product = ""
	if ChainSkin.is_shop(id):
		_say_shop(ChainSkin.SHOP_ITEMS[id], "Wear them with any theme.")
		if not unlocked:
			_product = ChainSkin.SHOP_ITEMS[id]
	else:
		_lock_title.text = "Locked"
		_lock_progress.text = where
		_lock_how.text = "Clear levels to open chests."
	_lock_bar.visible = false
	_show_board(look, unlocked, current)


## The banner of a Shop item: what it is sold as, and what comes with it.
func _say_shop(product: String, how: String) -> void:
	_lock_title.text = "Sold in the Shop"
	_lock_progress.text = "One payment, yours forever"
	_lock_how.text = how
	_buy_button.text = "BUY  %s" % (ShopStore.current.price_of(product) if ShopStore.current != null else String(ShopStore.PRODUCTS[product]["price"]))


## Right after a purchase: says so in the status line.
func say_bought() -> void:
	_status_label.text = "It's yours now"


## The scenery and every colour follow [param theme]; a theme without
## scenery keeps the plain screen.
func _dress(theme: Dictionary) -> void:
	_look = ThemeScreen.of(theme)
	var themed := not _look.is_empty()
	_scene.set_calm(calm)
	_scene.show_theme(String(theme["id"]) if themed else "")
	_plain_background.visible = not themed
	_board.screen_look = _look
	var light: Array[Color] = []
	if themed:
		light.assign([Color.WHITE, _look["title"], _look["accent"]])
	_title.colors = light
	for label: Label in [_status_label, _lock_title, _lock_progress, _lock_how]:
		_ink(label, "font_color", _look.get("title" if label == _lock_title else "text"))
	_ink(_overline, "font_color", _look.get("accent"))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		_ink(_close_button, state, _look.get("title"))
	_lock_box.bg_color = Color(_look["button"], 0.9) if themed else PopupStyle.soft_box().bg_color
	_lock_box.border_color = _look["line"] if themed else Color(Palette.GOLD, 0.7)
	if themed and _plain_close.is_empty():
		for state: String in ["normal", "hover", "pressed"]:
			_plain_close[state] = _close_button.get_theme_stylebox(state)
	for state: String in _plain_close:
		var box := _plain_close[state] as StyleBoxFlat
		if themed and box != null:
			box = box.duplicate() as StyleBoxFlat
			box.bg_color = Color(_look["button"], 0.9).darkened(0.12 if state == "pressed" else 0.0)
			box.border_color = _look["line"]
			box.set_border_width_all(2)
		_close_button.add_theme_stylebox_override(state, box if box != null else _plain_close[state])


## [param color] null: back to the label's own.
static func _ink(node: Control, what: String, color: Variant) -> void:
	if color == null:
		node.remove_theme_color_override(what)
	else:
		node.add_theme_color_override(what, color)


func _show_board(theme: Dictionary, unlocked: bool, current: bool) -> void:
	_stop_releases()
	if _feedback != null:
		if not visible:
			_sound_theme = _feedback.arrow_theme
		_feedback.arrow_theme = theme["id"]
	_theme = theme
	_status_label.visible = unlocked
	_lock_banner.visible = not unlocked
	_locked_button.visible = not unlocked and _product.is_empty()
	_buy_button.visible = not _product.is_empty()
	_use_button.visible = unlocked and not current
	_board.apply_theme(theme)
	_dress(theme)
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
	# Its big picture leaves memory with it.
	_scene.show_theme("")
	hide()
	closed.emit()


func get_theme_id() -> String:
	return String(_theme.get("id", ""))


func get_board_view() -> BoardView:
	return _board


func get_use_button() -> Button:
	return _use_button


func get_buy_button() -> Button:
	return _buy_button


func get_theme_scene() -> ThemeScene:
	return _scene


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
