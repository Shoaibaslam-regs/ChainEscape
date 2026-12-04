class_name WatchButton
extends Button
## The gold "watch a short ad" button: a play icon, what the player gets and
## a small line saying it is an ad. Always the player's choice.

const PLAY := preload("res://assets/icons/play_solid.svg")
const INK := Color(0.165, 0.114, 0.02)

## What it gives, e.g. "GET +1 MOVE".
@export var reward: String = ""
@export var note: String = "Watch a short ad"

var _title := Label.new()
var _note := Label.new()
var _shine: ShineSweep


func _ready() -> void:
	theme_type_variation = &"PrimaryButton"
	custom_minimum_size = Vector2(0, 132)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	add_child(row)
	var icon := TextureRect.new()
	icon.texture = PLAY
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(52, 52)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var column := VBoxContainer.new()
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", -8)
	row.add_child(column)
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", 38)
	_title.add_theme_color_override("font_color", INK)
	column.add_child(_title)
	_note.theme_type_variation = &"CaptionLabel"
	_note.add_theme_font_size_override("font_size", 25)
	_note.add_theme_color_override("font_color", Color(INK, 0.8))
	column.add_child(_note)
	_shine = PopupStyle.add_shine(self)
	pressed.connect(_show_loading)


## Ready to press again (the pop-up opened), or gone when [param available]
## is false.
func offer(available: bool) -> void:
	visible = available
	disabled = false
	_title.text = reward
	_note.text = note
	_note.show()


func get_shine() -> ShineSweep:
	return _shine


func _show_loading() -> void:
	disabled = true
	_title.text = "LOADING AD…"
	_note.hide()
