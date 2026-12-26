class_name CoinMoveButton
extends Button
## Out of moves: spend coins for one more move. Cream with a gold edge (the
## ad button above is the gold one), the gold coin, what it gives and what
## it costs. Spending asks first: the first tap turns it into "TAP AGAIN" (to
## spend), the second spends. Too few coins: shown faded, saying how many.

signal spend_requested

const COIN := preload("res://assets/coins/coin.png")
const INK := Color(0.165, 0.114, 0.02)
## How long the "tap again" ask waits before going back.
const CONFIRM_SECONDS := 3.0

var cost: int = ShopStore.MOVE_COINS
var _title := Label.new()
var _note := Label.new()
var _price := Label.new()
var _row := HBoxContainer.new()
var _coins := 0
var _asking := false
var _ask_timer: SceneTreeTimer


func _ready() -> void:
	name = "CoinMoveButton"
	custom_minimum_size = Vector2(0, 120)
	focus_mode = Control.FOCUS_NONE
	PopupStyle.style_secondary(self)
	var row := _row
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 34
	row.offset_right = -30
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 20)
	add_child(row)
	var icon := TextureRect.new()
	icon.texture = COIN
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.custom_minimum_size = Vector2(64, 64)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var column := VBoxContainer.new()
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", -8)
	row.add_child(column)
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", 34)
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.clip_text = true
	_title.add_theme_color_override("font_color", Palette.TEXT)
	column.add_child(_title)
	_note.theme_type_variation = &"CaptionLabel"
	_note.add_theme_font_size_override("font_size", 24)
	_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_note.clip_text = true
	_note.add_theme_color_override("font_color", Palette.TEXT_SECONDARY)
	column.add_child(_note)
	# The cost, in a small gold pill on the right.
	var pill := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.GOLD
	box.set_corner_radius_all(26)
	box.content_margin_left = 22
	box.content_margin_right = 22
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	box.anti_aliasing = true
	pill.add_theme_stylebox_override("panel", box)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pill)
	_price.theme_type_variation = &"TitleLabel"
	_price.add_theme_font_size_override("font_size", 32)
	_price.add_theme_color_override("font_color", INK)
	pill.add_child(_price)
	pressed.connect(_on_pressed)


## Shown with the player's [param coins], or hidden when [param coins] < 0.
func offer(coins: int) -> void:
	_coins = coins
	visible = coins >= 0
	_asking = false
	_paint()


func is_asking() -> bool:
	return _asking


func _paint() -> void:
	var enough := _coins >= cost
	disabled = not enough
	# (The card's opening animates this button's own modulate.)
	_row.modulate.a = 1.0 if enough else 0.45
	_price.text = str(cost)
	if _asking:
		_title.text = "TAP AGAIN"
		_note.text = "to spend %d coins" % cost
	else:
		_title.text = "GET +1 MOVE"
		var have := ShopScreen._amount(_coins)
		_note.text = "You have %s coins" % have if enough else "Not enough · you have %s" % have


func _on_pressed() -> void:
	if not _asking:
		_asking = true
		_paint()
		_ask_timer = get_tree().create_timer(CONFIRM_SECONDS)
		var timer := _ask_timer
		timer.timeout.connect(func() -> void:
			if _asking and timer == _ask_timer:
				_asking = false
				_paint())
		return
	_asking = false
	disabled = true
	spend_requested.emit()
