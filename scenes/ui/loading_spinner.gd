class_name LoadingSpinner
extends Control
## A small turning arc for content that is still on its way. It keeps the
## frame pacer awake only while it shows.

const TURN_SECONDS := 0.9
var color := Color("C9A24A")
var _angle := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_angle = fmod(_angle + TAU * delta / TURN_SECONDS, TAU)
	FramePacer.wake(0.2)
	queue_redraw()


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5
	var width := maxf(2.0, r * 0.2)
	var c := size * 0.5
	draw_arc(c, r - width * 0.5, 0.0, TAU, 48, Color(color, 0.18), width, true)
	draw_arc(c, r - width * 0.5, _angle, _angle + TAU * 0.28, 24, color, width, true)
