class_name BrokenKeyIcon
extends Control
## A small broken gold key (head and blade slightly apart), shown at the
## top of the Out of moves card. Takes no touches.

var _head := KeyShape.new()
var _blade := KeyShape.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.part = KeyShape.Part.HEAD
	_blade.part = KeyShape.Part.BLADE
	add_child(_head)
	add_child(_blade)


func _ready() -> void:
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var length := minf(size.x / 1.2, size.y * 1.6)
	# The head is the heavier half: nudged right so the pair looks centred.
	var center := size * 0.5 + Vector2(length * 0.095, 0)
	_head.length = length
	_blade.length = length
	_head.position = center + Vector2(-length * 0.06, -length * 0.02)
	_head.rotation = -0.3
	_blade.position = center + Vector2(length * 0.06, length * 0.05)
	_blade.rotation = 0.25
