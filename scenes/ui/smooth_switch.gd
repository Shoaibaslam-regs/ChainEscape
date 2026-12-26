class_name SmoothSwitch
extends Control
## The on/off switch drawn on a CheckButton row: the knob slides and the
## track's colour blends over SECONDS when the button changes, where the old
## pair of pictures jumped. It follows the button itself (a tap, or
## set_pressed_no_signal), and snaps when not on screen or with Reduce motion.

const SECONDS := 0.2
const ON_COLOR := Color("E8B04A")
const OFF_LIGHT := Color("D9D3C6")
const OFF_DARK := Color("343D58")
## The design's switch: 52 x 30, knob radius 12, 3 from the edge.
const DESIGN_SIZE := Vector2(52, 30)

## Reduce motion: no slide.
var calm := false
var _button: CheckButton
var _margin_right := 0.0
## 0 off .. 1 on, as drawn.
var _at := 0.0
var _on := false
var _tween: Tween


## Puts the switch on [param button]'s right edge (inside [param margin_right])
## at [param switch_size], in place of its icons.
func attach(button: CheckButton, switch_size: Vector2, margin_right: float) -> void:
	_button = button
	_margin_right = margin_right
	name = "Switch"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = switch_size
	button.add_child(self)
	_on = button.button_pressed
	_at = 1.0 if _on else 0.0
	button.resized.connect(_place)
	# A change of state redraws the button (set_pressed_no_signal too).
	button.draw.connect(_follow)
	_place()


## Shows the button's state at once (values set as a page opens).
func snap() -> void:
	if _tween != null:
		_tween.kill()
	_on = _button.button_pressed
	_set_at(1.0 if _on else 0.0)


func is_on() -> bool:
	return _on


## Where the knob is drawn (0 off .. 1 on); tests.
func get_amount() -> float:
	return _at


func _place() -> void:
	position = Vector2(_button.size.x - _margin_right - size.x, (_button.size.y - size.y) * 0.5)


func _follow() -> void:
	if _button.button_pressed == _on:
		return
	_on = _button.button_pressed
	if _tween != null:
		_tween.kill()
	var target := 1.0 if _on else 0.0
	if calm or not is_visible_in_tree():
		_set_at(target)
		return
	FramePacer.wake(SECONDS + 0.1)
	_tween = create_tween()
	_tween.tween_method(_set_at, _at, target, SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_at(value: float) -> void:
	_at = value
	queue_redraw()


func _draw() -> void:
	var k := size.y / DESIGN_SIZE.y
	var off := OFF_LIGHT if Palette.is_light else OFF_DARK
	var track := StyleBoxFlat.new()
	track.bg_color = off.lerp(ON_COLOR, _at)
	track.set_corner_radius_all(roundi(size.y * 0.5))
	track.anti_aliasing = true
	draw_style_box(track, Rect2(Vector2.ZERO, size))
	var radius := 12.0 * k
	var inset := 3.0 * k + radius
	var x := lerpf(inset, size.x - inset, _at)
	draw_circle(Vector2(x, size.y * 0.5), radius, Color.WHITE, true, -1.0, true)
