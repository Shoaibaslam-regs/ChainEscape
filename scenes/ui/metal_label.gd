class_name MetalLabel
extends Label
## A label filled with polished gold (assets/shaders/metal_text.gdshader)
## with an optional moving glint. Used for the game's big titles.

const SHADER := preload("res://assets/shaders/metal_text.gdshader")

## Position of the glint band, about -0.3 (off left) to 1.3 (off right).
var glint: float = -0.3:
	set(value):
		glint = value
		if _material != null:
			_material.set_shader_parameter("glint_position", value)

## Fixed top, middle and bottom colours (any mode); empty follows the mode.
var colors: Array[Color] = []:
	set(value):
		colors = value
		queue_redraw()

var _material: ShaderMaterial


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	material = _material
	glint = glint
	resized.connect(_sync_size)
	_sync_size()


## Sweeps the glint across once.
func play_glint(duration: float = 0.6, delay: float = 0.0) -> Tween:
	glint = -0.3
	var tween := create_tween()
	tween.tween_property(self, "glint", 1.3, duration).set_delay(delay) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tween


func _sync_size() -> void:
	_material.set_shader_parameter("rect_size", size)


## Light mode: a deeper gold, so titles read on the off-white background.
## (Re-checked on every redraw; switching modes redraws every node.)
func _draw() -> void:
	if _material == null:
		return
	if colors.size() == 3:
		_material.set_shader_parameter("top_color", colors[0])
		_material.set_shader_parameter("middle_color", colors[1])
		_material.set_shader_parameter("bottom_color", colors[2])
		return
	var light := Palette.is_light
	_material.set_shader_parameter("top_color", Color("E8B04A") if light else Color("FFF0BF"))
	_material.set_shader_parameter("middle_color", Color("C68A1E") if light else Color("E8B04A"))
	_material.set_shader_parameter("bottom_color", Color("85540F") if light else Color("9C6B1C"))
