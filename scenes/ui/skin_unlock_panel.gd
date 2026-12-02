class_name SkinUnlockPanel
extends Control
## "New arrow skin": shown after Level complete when the level's points
## earned a theme. The gem breaks free of its padlock (SkinUnlockReveal),
## gold rays rise, and a live arrow in the new skin spins in and shows off
## its living animation. USE IT switches to the skin; LATER keeps the current
## one. Built in code, in the shared pop-up style.

signal use_requested(theme_id: String)
signal later_requested

const BACKGROUND := preload("res://scenes/ui/screen_background.tscn")
## How often the preview arrow plays its living animation.
const PREVIEW_IDLE_EVERY := 1.8

var _theme: Dictionary = {}
var _layout := VBoxContainer.new()
var _overline := Label.new()
var _reveal := SkinUnlockReveal.new()
var _title := MetalLabel.new()
var _caption := Label.new()
var _arrow_stage := Control.new()
var _arrow := ArrowView.new()
var _use_button := Button.new()
var _later_button := Button.new()
var _rays: CelebrationFx
var _shine: ShineSweep
var _idle_timer := Timer.new()
var _feedback: Feedback


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := BACKGROUND.instantiate() as Control
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 48)
	margin.add_theme_constant_override("margin_top", 60)
	margin.add_theme_constant_override("margin_bottom", 48)
	add_child(margin)
	_layout.add_theme_constant_override("separation", 14)
	_layout.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(_layout)

	_overline.theme_type_variation = &"OverlineLabel"
	_overline.add_theme_color_override("font_color", Palette.KEY)
	_overline.text = "NEW ARROW SKIN"
	_overline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layout.add_child(_overline)
	_reveal.custom_minimum_size = Vector2(0, 380)
	_layout.add_child(_reveal)
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", 64)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layout.add_child(_title)
	_caption.theme_type_variation = &"CaptionLabel"
	_caption.add_theme_font_size_override("font_size", 30)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layout.add_child(_caption)
	_arrow_stage.custom_minimum_size = Vector2(0, 220)
	_arrow_stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_arrow_stage.add_child(_arrow)
	_arrow_stage.resized.connect(func() -> void: _arrow.position = _arrow_stage.size * 0.5)
	_layout.add_child(_arrow_stage)

	_use_button.theme_type_variation = &"PrimaryButton"
	_use_button.custom_minimum_size = Vector2(0, 140)
	_use_button.text = "USE IT"
	_use_button.add_theme_font_override("font", GameTheme.font(900))
	_use_button.add_theme_font_size_override("font_size", 42)
	_use_button.pressed.connect(func() -> void: use_requested.emit(String(_theme.get("id", ""))))
	_layout.add_child(_use_button)
	_later_button.custom_minimum_size = Vector2(0, 110)
	_later_button.text = "LATER"
	_later_button.add_theme_font_size_override("font_size", 34)
	_later_button.pressed.connect(later_requested.emit)
	_layout.add_child(_later_button)
	PopupStyle.soften_buttons(_layout)

	_rays = PopupStyle.add_rays(self, background)
	_shine = PopupStyle.add_shine(_use_button)
	_reveal.snapped.connect(_on_snapped)
	_reveal.revealed.connect(_on_revealed)
	_idle_timer.wait_time = PREVIEW_IDLE_EVERY
	_idle_timer.timeout.connect(func() -> void:
		if _arrow.can_idle():
			_arrow.play_idle())
	add_child(_idle_timer)
	hide()


## Optional: plays the padlock snap and the reveal chime.
func set_feedback(feedback: Feedback) -> void:
	_feedback = feedback


func open(theme: Dictionary) -> void:
	_theme = theme
	var colors := ArrowTheme.colors_of(theme)
	_reveal.set_gem(load(String(theme["icon"])) if theme.has("icon") else null, colors[1])
	_title.text = String(theme["name"]).to_upper()
	_caption.text = "Unlocked at %s points" % _thousands(int(theme["points"]))
	_arrow.metal = colors
	_arrow.skin = ArrowTheme.skin_of(theme)
	_arrow.rim = ArrowTheme.rim_of(theme)
	_arrow.idle_effect = ArrowTheme.idle_of(theme)
	_arrow.style = ArrowTheme.style_of(theme)
	_arrow.cell_size = 200.0
	_arrow.rotation = 0.0
	_arrow.scale = Vector2.ZERO
	_arrow.position = _arrow_stage.size * 0.5
	_idle_timer.stop()
	PopupStyle.play_open(self, _layout, _layout, null, _shine)
	_rays.rays = 0.0
	_reveal.play()


func close() -> void:
	_reveal.stop()
	_idle_timer.stop()
	_arrow.stop_idle()
	PopupStyle.stop(_rays, _shine)
	hide()


func get_theme_id() -> String:
	return String(_theme.get("id", ""))


func get_reveal() -> SkinUnlockReveal:
	return _reveal


func get_use_button() -> Button:
	return _use_button


func get_later_button() -> Button:
	return _later_button


func get_preview_arrow() -> ArrowView:
	return _arrow


func _on_snapped() -> void:
	if _feedback != null:
		_feedback.play(Feedback.Sound.LOCK_SNAP)


## The gem is free: rays rise behind it, the new arrow spins in.
func _on_revealed() -> void:
	if _feedback != null:
		_feedback.play(Feedback.Sound.UNLOCK)
	_rays.focus = _reveal.get_global_rect().get_center() - _rays.get_global_rect().position
	var tween := create_tween().set_parallel()
	tween.tween_property(_rays, "rays", 1.0, 0.6)
	_arrow.rotation = -PI
	tween.tween_property(_arrow, "scale", Vector2.ONE, 0.5).set_delay(0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_arrow, "rotation", 0.0, 0.5).set_delay(0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		_arrow.play_idle()
		_idle_timer.start()).set_delay(0.8)
	_title.play_glint(0.7, 0.1)


static func _thousands(value: int) -> String:
	var text := str(value)
	var out := ""
	while text.length() > 3:
		out = "," + text.right(3) + out
		text = text.left(text.length() - 3)
	return text + out
