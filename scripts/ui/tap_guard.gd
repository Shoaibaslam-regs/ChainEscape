class_name TapGuard
extends Node
## Tells a tap from a drag that began on a button: pages that scroll or swipe
## ask [method is_drag] before acting on a press.

const SLOP := 18.0

var _from := Vector2.ZERO
var _travel := 0.0


func _input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.button_index == MOUSE_BUTTON_LEFT and press.pressed:
		_from = press.position
		_travel = 0.0
	var motion := event as InputEventMouseMotion
	if motion != null and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_travel = maxf(_travel, motion.position.distance_to(_from))


func is_drag() -> bool:
	return _travel > SLOP


## Runs [param on_tap] when [param button] is tapped, not dragged.
func tap(button: BaseButton, on_tap: Callable) -> void:
	button.pressed.connect(func() -> void:
		if not is_drag():
			on_tap.call())
