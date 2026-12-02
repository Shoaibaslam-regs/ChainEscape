class_name FlagBadge
extends Control
## The player's country as a small round medallion, in the game's gold
## badge style: the flag cut into a circle, a gold rim with a dark edge, and
## a soft shine across the top. Hidden when no country is chosen.

const CIRCLE := preload("res://assets/shaders/avatar_circle.gdshader")

var country: String = CountryCatalog.NONE:
	set(value):
		country = value
		_flag.texture = CountryCatalog.flag(value)
		visible = _flag.texture != null
		queue_redraw()

var _flag := TextureRect.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_flag.stretch_mode = TextureRect.STRETCH_SCALE
	_flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flag.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var circle := ShaderMaterial.new()
	circle.shader = CIRCLE
	circle.set_shader_parameter("zoom", 1.0)
	circle.set_shader_parameter("focus", Vector2(0.5, 0.5))
	_flag.material = circle
	add_child(_flag)
	resized.connect(_layout)
	visible = false


func _layout() -> void:
	var inset := minf(size.x, size.y) * 0.1
	_flag.position = Vector2.ONE * inset
	_flag.size = size - Vector2.ONE * inset * 2.0
	queue_redraw()


func _draw() -> void:
	if not visible:
		return
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5
	draw_circle(center + Vector2(0, radius * 0.06), radius, Color(0, 0, 0, 0.18), true, -1.0, true)
	draw_circle(center, radius, Palette.GOLD_DARK, true, -1.0, true)
	draw_circle(center, radius * 0.94, Palette.GOLD, true, -1.0, true)
	draw_arc(center, radius * 0.86, PI * 1.15, PI * 1.85, 16, Color(Palette.GOLD_LIGHT, 0.9), radius * 0.08, true)


## The shine over the flag, drawn after it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_READY:
		var shine := Control.new()
		shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shine.draw.connect(func() -> void:
			if not visible:
				return
			var center := size * 0.5
			var radius := minf(size.x, size.y) * 0.5
			shine.draw_arc(center, radius * 0.62, PI * 1.2, PI * 1.8, 16, Color(1, 1, 1, 0.35), radius * 0.16, true))
		add_child(shine)


func get_country() -> String:
	return country
