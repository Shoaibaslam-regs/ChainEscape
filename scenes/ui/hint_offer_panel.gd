class_name HintOfferPanel
extends Control
## Out of hints: says what a hint does and offers one for watching a short
## ad, with how many are left today. Always optional ("Not now" goes straight
## back to the level); says so plainly when no ad is available.

signal watch_requested
signal closed

const BULB := preload("res://assets/icons/hint_bulb.svg")

var _card := PanelContainer.new()
var _column := VBoxContainer.new()
var _bulb := TextureRect.new()
var _title := MetalLabel.new()
var _caption := Label.new()
var _today := PanelContainer.new()
var _today_count := Label.new()
var _watch_button := WatchButton.new()
var _later_button := Button.new()
var _glow_tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	var dim := ColorRect.new()
	dim.color = Color(0.031, 0.039, 0.055, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			close())
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_card.custom_minimum_size = Vector2(624, 0)
	_card.add_theme_stylebox_override("panel", PopupStyle.card_box(Palette.GOLD))
	center.add_child(_card)
	_column.add_theme_constant_override("separation", 22)
	_card.add_child(_column)
	_bulb.texture = BULB
	_bulb.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bulb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bulb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bulb.custom_minimum_size = Vector2(0, 190)
	_column.add_child(_bulb)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -6)
	_column.add_child(words)
	_title.text = "OUT OF HINTS"
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", 54)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(_title)
	_caption.theme_type_variation = &"CaptionLabel"
	_caption.add_theme_font_size_override("font_size", 30)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_caption)
	_build_today()
	_watch_button.reward = "GET +1 HINT"
	_watch_button.pressed.connect(watch_requested.emit)
	_column.add_child(_watch_button)
	_later_button.custom_minimum_size = Vector2(0, 100)
	_later_button.text = "Not now"
	_later_button.add_theme_font_size_override("font_size", 32)
	PopupStyle.style_secondary(_later_button)
	_later_button.pressed.connect(close)
	_column.add_child(_later_button)


## "Extra hints left today  7 / 10".
func _build_today() -> void:
	var box := PopupStyle.soft_box()
	box.content_margin_top = 14
	box.content_margin_bottom = 14
	_today.add_theme_stylebox_override("panel", box)
	_column.add_child(_today)
	var row := HBoxContainer.new()
	_today.add_child(row)
	var label := Label.new()
	label.text = "Extra hints left today"
	label.theme_type_variation = &"CaptionLabel"
	label.add_theme_font_size_override("font_size", 27)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	_today_count.theme_type_variation = &"HeadingLabel"
	_today_count.add_theme_font_size_override("font_size", 29)
	row.add_child(_today_count)


## [param ads_left]: how many more hints ads can give today.
## [param ad_ready]: an ad can be shown right now.
func open(ads_left: int, ad_ready: bool) -> void:
	_today.visible = true
	_today_count.text = "%d / %d" % [ads_left, HintStore.MAX_AD_HINTS_PER_DAY]
	if ads_left <= 0:
		_show_off("More extra hints tomorrow!")
	elif not ad_ready:
		show_unavailable()
	else:
		_caption.text = "A hint lights up an arrow that can escape"
		_bulb.material = null
		_watch_button.offer(true)
		_later_button.text = "Not now"
	PopupStyle.play_open(self, _card, _column, null, _watch_button.get_shine() if _watch_button.visible else null)
	_title.play_glint(0.7, 0.3)
	_pulse_bulb()


## The ad could not be shown: say so plainly, nothing frozen.
func show_unavailable() -> void:
	_show_off("No ad available right now. Try again later.")


func close() -> void:
	if visible:
		_stop_bulb()
		PopupStyle.stop(null, _watch_button.get_shine())
		hide()
		closed.emit()


func get_watch_button() -> Button:
	return _watch_button


func get_caption_text() -> String:
	return _caption.text


## No hint to be had: the bulb goes out and only "OK" is left.
func _show_off(reason: String) -> void:
	_stop_bulb()
	_caption.text = reason
	_bulb.material = MedalView.locked_material()
	_watch_button.offer(false)
	_later_button.text = "OK"


## The lit bulb breathes softly.
func _pulse_bulb() -> void:
	_stop_bulb()
	if _bulb.material != null:
		return
	_glow_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	_glow_tween.tween_property(_bulb, "self_modulate", Color(1.14, 1.1, 1.0), 0.8)
	_glow_tween.tween_property(_bulb, "self_modulate", Color.WHITE, 0.8)


func _stop_bulb() -> void:
	if _glow_tween != null and _glow_tween.is_valid():
		_glow_tween.kill()
	_bulb.self_modulate = Color.WHITE
