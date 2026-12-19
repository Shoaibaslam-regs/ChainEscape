class_name FlagBadge
extends Control
## The player's country as a small round medallion, in the game's gold
## badge style: the flag cut into a circle, a gold rim with a dark edge, and
## a soft shine across the top. Hidden when no country is chosen.

const CIRCLE := preload("res://assets/shaders/avatar_circle.gdshader")

## True loads the flag in the background (a long list); set it before
## [member country].
var load_in_background := false
var country: String = CountryCatalog.NONE:
	set(value):
		country = value
		var path := CountryCatalog.flag_path(value)
		if load_in_background and not path.is_empty():
			_flag.texture = null
			visible = true
			SoftLoader.fetch(path, self, func(picture: Texture2D) -> void:
				if country == value:
					_flag.texture = picture)
		else:
			_flag.texture = load(path) if not path.is_empty() else null
			visible = _flag.texture != null
		queue_redraw()

var _flag := TextureRect.new()
## One circle effect shared by every badge (the country list shows 248).
static var _shared_circle: ShaderMaterial


static func _circle() -> ShaderMaterial:
	if _shared_circle == null:
		_shared_circle = ShaderMaterial.new()
		_shared_circle.shader = CIRCLE
		_shared_circle.set_shader_parameter("zoom", 1.0)
		_shared_circle.set_shader_parameter("focus", Vector2(0.5, 0.5))
	return _shared_circle


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_flag.stretch_mode = TextureRect.STRETCH_SCALE
	_flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flag.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_flag.material = _circle()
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
	# Stamps, not smooth circles: a list shows many badges at once.
	Stamp.draw_disc(self, center + Vector2(0, radius * 0.06), radius, Color(0, 0, 0, 0.18))
	Stamp.draw_disc(self, center, radius, Palette.GOLD_DARK)
	Stamp.draw_disc(self, center, radius * 0.94, Palette.GOLD)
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
