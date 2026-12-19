class_name PlateShimmer
extends Control
## The shimmer over a legendary name plate (NamePlate.SHIMMERS: Amethyst
## and Diamond), each its own way (plate_shimmer.gdshader). Put it as the
## first child of whatever paints the plate, so it lights the plate but not
## the name drawn after it. It always covers its parent's whole rect (even
## inside a container that insets its children). Draws nothing for plates
## that don't shimmer, and stays still for reduced motion.

const SHADER := preload("res://assets/shaders/plate_shimmer.gdshader")

var plate_id: String = NamePlate.NONE:
	set(value):
		plate_id = value
		_restyle()
## The bare plate (no end ornaments), as the parent paints it.
var bare: bool = false:
	set(value):
		bare = value
		queue_redraw()

var _material := ShaderMaterial.new()
var _time: float = 0.0


func _init() -> void:
	name = "PlateShimmer"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_material.shader = SHADER
	material = _material
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visibility_changed.connect(_update_processing)


func _notification(what: int) -> void:
	# (READY too: a node with _process starts processing by itself there.)
	if what == NOTIFICATION_ENTER_TREE or what == NOTIFICATION_READY:
		_update_processing()


func is_shimmering() -> bool:
	return is_processing()


func _restyle() -> void:
	_time = 0.0
	if NamePlate.SHIMMERS.has(plate_id):
		var look: Array = NamePlate.SHIMMERS[plate_id]
		_material.set_shader_parameter("direction", look[0])
		_material.set_shader_parameter("width", look[1])
		_material.set_shader_parameter("tint", look[2])
		_material.set_shader_parameter("style", look[3])
	_material.set_shader_parameter("sweep", -10.0)
	_update_processing()
	queue_redraw()


func _update_processing() -> void:
	set_process(AnimatedFrame.animate and NamePlate.SHIMMERS.has(plate_id) and is_inside_tree() and is_visible_in_tree())


func _process(delta: float) -> void:
	_time += delta
	var look: Array = NamePlate.SHIMMERS[plate_id]
	var direction: Vector2 = look[0]
	var start := minf(0.0, direction.x) + minf(0.0, direction.y) - 0.3
	var finish := maxf(0.0, direction.x) + maxf(0.0, direction.y) + 0.3
	var cycle := fmod(_time + float(look[6]), float(look[5]))
	var sweep := lerpf(start, finish, cycle / float(look[4])) if cycle < float(look[4]) else -10.0
	_material.set_shader_parameter("sweep", sweep)
	queue_redraw()


func _draw() -> void:
	var host := get_parent() as Control
	if host == null or not NamePlate.SHIMMERS.has(plate_id):
		return
	# The parent's rect, in this node's space.
	var rect := Rect2(-position, host.size)
	_material.set_shader_parameter("plate_origin", rect.position)
	_material.set_shader_parameter("plate_size", rect.size)
	NamePlate.draw(self, rect, plate_id, bare)


## Adds a shimmer for [param id] as [param host]'s first child (or updates
## the one it has) and returns it (null: nothing to shimmer).
static func attach(host: Control, id: String, p_bare: bool = false) -> PlateShimmer:
	var shimmer := host.get_node_or_null("PlateShimmer") as PlateShimmer
	if shimmer == null and not NamePlate.SHIMMERS.has(id):
		return null
	if shimmer == null:
		shimmer = PlateShimmer.new()
		host.add_child(shimmer)
		host.move_child(shimmer, 0)
	shimmer.bare = p_bare
	shimmer.plate_id = id
	return shimmer
