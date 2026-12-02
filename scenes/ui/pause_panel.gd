class_name PausePanel
extends Control
## A centred card over the dimmed game: PAUSED, the level and arrows left,
## a gold RESUME pill with a play icon, then Restart, Settings and Home as
## cream rows with a thin gold edge.

signal resume_requested
signal restart_requested
signal settings_requested
signal home_requested

const OPEN_SECONDS := 0.22

@onready var _dim: ColorRect = %Dim
@onready var _sheet: Control = %Sheet
@onready var _caption: Label = %Caption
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
	sheet_box.content_margin_top = 22
	sheet_box.content_margin_bottom = 40
	sheet_box.content_margin_left = 40
	sheet_box.content_margin_right = 40
	_sheet.add_theme_stylebox_override("panel", sheet_box)
	_style_buttons()
	_shine = PopupStyle.add_shine(_resume_button)


## RESUME: a gold pill with a darker gold edge and a play icon. The rows:
## cream with a thin gold edge, a gold icon (Home's is dark), text after it.
func _style_buttons() -> void:
	PopupStyle.style_primary(_resume_button)
	for row: Button in [%RestartButton as Button, %SettingsButton as Button, %HomeButton as Button]:
		PopupStyle.style_secondary(row, 56.0)
		row.add_theme_constant_override("icon_max_width", 40)
		row.add_theme_constant_override("h_separation", 36)
		row.add_theme_font_size_override("font_size", 32)
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			row.add_theme_color_override(state, Palette.TEXT)
	for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		(%HomeButton as Button).add_theme_color_override(state, Palette.TEXT)

## [param title] is e.g. "Level 27" or "Daily · NOV 24".
func open(title: String, arrows_left: int) -> void:
	_caption.text = "%s · %d %s left" % [title, arrows_left, "arrow" if arrows_left == 1 else "arrows"]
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
