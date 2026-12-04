class_name PausePanel
extends Control
## A centred card over the dimmed game: PAUSED, the level, how it stands
## (arrows freed and keys left), a gold RESUME pill with a play icon, then
## Restart, Settings and Home as three tiles.

signal resume_requested
signal restart_requested
signal settings_requested
signal home_requested

const OPEN_SECONDS := 0.22
const RESTART_ICON := preload("res://assets/icons/restart.svg")
const SETTINGS_ICON := preload("res://assets/icons/settings.svg")
const HOME_ICON := preload("res://assets/icons/home_solid.svg")

@onready var _dim: ColorRect = %Dim
@onready var _sheet: Control = %Sheet
@onready var _title: MetalLabel = %Title
@onready var _progress: ArrowProgress = %Progress
@onready var _resume_button: Button = %ResumeButton
var _shine: ShineSweep


func _ready() -> void:
	hide()
	_resume_button.pressed.connect(resume_requested.emit)
	%RestartButton.pressed.connect(restart_requested.emit)
	%SettingsButton.pressed.connect(settings_requested.emit)
	%HomeButton.pressed.connect(home_requested.emit)
	_dim.gui_input.connect(_on_dim_input)
	var sheet_box := PopupStyle.card_box(Palette.GOLD)
	sheet_box.content_margin_top = 36
	sheet_box.content_margin_bottom = 40
	sheet_box.content_margin_left = 40
	sheet_box.content_margin_right = 40
	_sheet.add_theme_stylebox_override("panel", sheet_box)
	PopupStyle.style_primary(_resume_button)
	for tile: Array in [[%RestartButton, RESTART_ICON, "Restart"], [%SettingsButton, SETTINGS_ICON, "Settings"], [%HomeButton, HOME_ICON, "Home"]]:
		PopupStyle.style_secondary(tile[0])
		PopupStyle.add_icon_label(tile[0], tile[1], tile[2], true)
	_shine = PopupStyle.add_shine(_resume_button)


## [param title] is e.g. "Level 27" or "Daily · NOV 24". [param progress]:
## (arrows freed, arrows in the level). [param key_limit] 0: no key limit.
func open(title: String, progress: Vector2i, keys_left: int, key_limit: int) -> void:
	_title.text = title.to_upper()
	_progress.show_progress(progress)
	_progress.show_keys(keys_left, key_limit)
	# The card is only as tall as what it shows.
	_sheet.reset_size()
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	show()
	_dim.modulate.a = 0.0
	# The card springs up a little as the game dims behind it.
	_sheet.pivot_offset = _sheet.size * 0.5
	_sheet.scale = Vector2.ONE * 0.9
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_dim, "modulate:a", 1.0, OPEN_SECONDS)
	tween.tween_property(_sheet, "scale", Vector2.ONE, OPEN_SECONDS + 0.08)
	var index := 0
	for child: Node in _sheet.get_node("Content").get_children():
		var item := child as Control
		if item == null or not item.visible:
			continue
		item.modulate.a = 0.0
		tween.tween_property(item, "modulate:a", 1.0, 0.22).set_delay(0.08 + index * 0.04)
		index += 1
	_title.play_glint(0.7, 0.25)
	# The first sweep right as the card lands.
	_shine.start(0.2)


func close() -> void:
	_shine.stop()
	hide()


func get_resume_button() -> Button:
	return _resume_button


## Tapping the dimmed game behind the card resumes, like most mobile pop-ups.
func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		resume_requested.emit()
