class_name ArrowProgress
extends PanelContainer
## "Arrows freed 38 / 43" with a bar, and the keys (wrong moves) left when
## given: how the level stands, on the Pause and Out of moves cards.

const ARROW := preload("res://assets/icons/stat_arrow.svg")
const KEY := preload("res://assets/icons/key_full.svg")

var _count := Label.new()
var _bar := ProgressBar.new()
var _keys_line := HBoxContainer.new()
var _keys := HBoxContainer.new()
var _tween: Tween


func _init() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	column.add_child(line)
	line.add_child(_icon(ARROW, 34))
	line.add_child(_caption("Arrows freed"))
	_count.theme_type_variation = &"HeadingLabel"
	_count.add_theme_font_size_override("font_size", 29)
	line.add_child(_count)
	_bar.custom_minimum_size = Vector2(0, 18)
	_bar.show_percentage = false
	column.add_child(_bar)
	_keys_line.add_theme_constant_override("separation", 12)
	_keys_line.hide()
	column.add_child(_keys_line)
	_keys_line.add_child(_icon(KEY, 34))
	_keys_line.add_child(_caption("Keys left"))
	_keys.add_theme_constant_override("separation", 6)
	_keys_line.add_child(_keys)


func _ready() -> void:
	add_theme_stylebox_override("panel", PopupStyle.soft_box())


## [param progress] is (arrows freed, arrows in the level); the bar fills up.
func show_progress(progress: Vector2i) -> void:
	_count.text = "%d / %d" % [progress.x, progress.y]
	_bar.value = 0.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_bar, "value", 100.0 * progress.x / maxi(progress.y, 1), 0.7).set_delay(0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Used keys are faded. [param limit] 0 (no limit on this level) hides them.
func show_keys(left: int, limit: int) -> void:
	_keys_line.visible = limit > 0
	for child: Node in _keys.get_children():
		child.queue_free()
	for index: int in maxi(limit, left) if limit > 0 else 0:
		var key := _icon(KEY, 42)
		if index >= left:
			key.material = MedalView.locked_material()
		_keys.add_child(key)


func get_count_text() -> String:
	return _count.text


static func _icon(texture: Texture2D, side: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(side, side)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return icon


static func _caption(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"CaptionLabel"
	label.add_theme_font_size_override("font_size", 27)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label
