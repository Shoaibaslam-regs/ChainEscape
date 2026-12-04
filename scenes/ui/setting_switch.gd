class_name SettingSwitch
extends CheckButton
## A Settings row: a small picture, the name and a large sliding switch (the
## whole row is the touch target).

const TRACK := Vector2(96, 54)
const SLIDE_SECONDS := 0.16
const OFF_LIGHT := Color("C3C8D1")
const OFF_DARK := Color("3A4254")

var _slide: float = 0.0
var _tween: Tween


func _init() -> void:
	# The built-in switch is tiny; this one is drawn instead.
	var nothing := ImageTexture.create_from_image(Image.create_empty(int(TRACK.x), 1, false, Image.FORMAT_RGBA8))
	for state: String in ["checked", "unchecked", "checked_disabled", "unchecked_disabled"]:
		add_theme_icon_override(state, nothing)
	add_theme_constant_override("icon_max_width", 42)
	add_theme_constant_override("h_separation", 22)
	toggled.connect(_on_toggled)


func _on_toggled(on: bool) -> void:
	if _tween != null:
		_tween.kill()
	if not is_inside_tree():
		return
	_tween = create_tween()
	_tween.tween_method(_set_slide, _slide, 1.0 if on else 0.0, SLIDE_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _set_slide(value: float) -> void:
	_slide = value
	queue_redraw()


func _draw() -> void:
	if _tween == null or not _tween.is_running():
		_slide = 1.0 if button_pressed else 0.0
	var track := Rect2(Vector2(size.x - TRACK.x, (size.y - TRACK.y) * 0.5), TRACK)
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(int(TRACK.y * 0.5))
	box.bg_color = (OFF_LIGHT if Palette.is_light else OFF_DARK).lerp(Palette.GOLD, _slide)
	draw_style_box(box, track)
	var radius := TRACK.y * 0.5 - 5.0
	var knob := track.position + Vector2(lerpf(TRACK.y * 0.5, TRACK.x - TRACK.y * 0.5, _slide), TRACK.y * 0.5)
	Stamp.draw_disc(self, knob + Vector2(0, 2), radius + 1.0, Color(0, 0, 0, 0.22))
	Stamp.draw_disc(self, knob, radius, Color.WHITE)
