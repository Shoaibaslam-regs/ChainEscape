class_name PadlockIcon
extends Control
## The brand's gold padlock (from the splash art), fitted to this control.
## [member shackle_lift] raises the shackle (1 = open, 0 = shut).

const BODY := preload("res://assets/brand/escape/lock_body.svg")
const SHACKLE := preload("res://assets/brand/escape/shackle_closed.svg")
## The padlock's box inside the 1024 art frame.
const LOCK_RECT := Rect2(207, 582, 281, 387)
const LIFT_DESIGN := 48.0

var shackle_lift: float = 0.0:
	set(value):
		shackle_lift = value
		_layout()
## Draw only part of the lock, so something can pass through the shackle:
## put a SHACKLE copy behind it and a BODY copy in front.
enum Parts { ALL, SHACKLE, BODY }
var parts: Parts = Parts.ALL:
	set(value):
		parts = value
		_shackle.visible = value != Parts.BODY
		_body.visible = value != Parts.SHACKLE

var _shackle := TextureRect.new()
var _body := TextureRect.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for layer: TextureRect in [_shackle, _body]:
		layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		layer.stretch_mode = TextureRect.STRETCH_SCALE
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	_shackle.texture = SHACKLE
	_body.texture = BODY


func _ready() -> void:
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var scale_by := minf(size.x / LOCK_RECT.size.x, size.y / LOCK_RECT.size.y)
	if scale_by <= 0.0:
		return
	var origin := size * 0.5 - LOCK_RECT.get_center() * scale_by
	for layer: TextureRect in [_shackle, _body]:
		layer.size = Vector2.ONE * 1024.0 * scale_by
		layer.position = origin
	_shackle.position += UnlockSeal.LOCK_UP * LIFT_DESIGN * scale_by * shackle_lift
