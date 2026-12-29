class_name GradientCard
extends ColorRect
## A rounded box filled with a left-to-right gradient and a thin border:
## the Home design's PLAY button and Daily / Weekly cards. Colours are given
## in dark mode and follow Palette.for_mode, so light mode recolours them.

const SHADER_CODE := "shader_type canvas_item;
uniform vec2 box_size = vec2(100.0);
uniform float radius = 10.0;
uniform float border = 2.0;
uniform vec4 from_color : source_color;
uniform vec4 mid_color : source_color;
uniform vec4 to_color : source_color;
uniform float mid_at = 0.5;
uniform bool vertical = false;
uniform vec2 direction = vec2(0.0);
uniform vec4 border_color : source_color;
float box_distance(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
void fragment() {
	vec2 p = UV * box_size - box_size * 0.5;
	float d = box_distance(p, box_size * 0.5, radius);
	float t = vertical ? UV.y : UV.x;
	if (length(direction) > 0.0) {
		vec2 dir = normalize(direction);
		float reach = abs(dir.x) * box_size.x * 0.5 + abs(dir.y) * box_size.y * 0.5;
		t = clamp(dot(p, dir) / max(reach, 0.0001) * 0.5 + 0.5, 0.0, 1.0);
	}
	vec4 fill = t < mid_at ? mix(from_color, mid_color, t / max(mid_at, 0.0001)) : mix(mid_color, to_color, (t - mid_at) / max(1.0 - mid_at, 0.0001));
	float edge = clamp(d + border + 0.5, 0.0, 1.0) * step(0.001, border);
	vec4 color = mix(fill, border_color, edge * border_color.a);
	color.a = mix(fill.a, 1.0, edge * border_color.a) * clamp(0.5 - d, 0.0, 1.0);
	COLOR = color;
}"

static var _shader: Shader

## Dark-mode colours: the gradient's ends (and an optional middle stop).
var from_color := Color.BLACK
var mid_color := Color.TRANSPARENT
var mid_at: float = 0.5
var to_color := Color.BLACK
var border_color := Color.TRANSPARENT
var radius: float = 30.0
var border: float = 2.0
## Top to bottom instead of left to right.
var vertical := false:
	set(value):
		vertical = value
		_update()
## A gradient along this direction (screen axes, y down) instead of the
## left-to-right or top-to-bottom one; zero keeps those.
var direction := Vector2.ZERO:
	set(value):
		direction = value
		_update()
## Use the colours exactly as given in both modes (no Palette swap): for
## art that stays the same gold, like Home's PLAY.
var literal := false:
	set(value):
		literal = value
		_update()
var _light := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = _shader
	resized.connect(_update)
	# Told when light/dark mode changes (Palette.set_light), instead of
	# checking every frame.
	add_to_group(Palette.MODE_GROUP)


func _ready() -> void:
	_update()


## Palette.set_light: follow the new mode.
func on_mode_changed() -> void:
	if _light != Palette.is_light:
		_update()


## The shapes of the masks from add_mask(), kept the same as the card.
var _mask_shapes: Array[StyleBoxFlat] = []


## A layer for art bigger than the card (a glow): cut to the round corners.
## (Clipping by the card itself leaves a square, as it is drawn by a shader.)
func add_mask() -> Panel:
	var shape := StyleBoxFlat.new()
	shape.set_corner_radius_all(roundi(radius))
	# setup() may set the corners later: the mask follows them (_update).
	_mask_shapes.append(shape)
	var mask := Panel.new()
	mask.add_theme_stylebox_override("panel", shape)
	mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(mask)
	return mask


## Sets the look (dark-mode colours) in one go.
func setup(from: Color, to: Color, edge: Color, corner: float, edge_width: float, middle: Color = Color.TRANSPARENT, middle_at: float = 0.5) -> GradientCard:
	from_color = from
	to_color = to
	border_color = edge
	radius = corner
	border = edge_width
	mid_color = middle
	mid_at = middle_at
	_update()
	return self


func _update() -> void:
	_light = Palette.is_light
	for shape: StyleBoxFlat in _mask_shapes:
		shape.set_corner_radius_all(roundi(radius))
	var shader := material as ShaderMaterial
	var middle := _mode(mid_color) if mid_color.a > 0.0 else _mode(from_color).lerp(_mode(to_color), 0.5)
	shader.set_shader_parameter("box_size", size)
	shader.set_shader_parameter("radius", minf(radius, minf(size.x, size.y) * 0.5))
	shader.set_shader_parameter("border", border)
	shader.set_shader_parameter("from_color", _mode(from_color))
	shader.set_shader_parameter("mid_color", middle)
	shader.set_shader_parameter("to_color", _mode(to_color))
	shader.set_shader_parameter("vertical", vertical)
	shader.set_shader_parameter("direction", direction)
	shader.set_shader_parameter("mid_at", mid_at if mid_color.a > 0.0 else 0.5)
	shader.set_shader_parameter("border_color", _mode(border_color))


func _mode(color: Color) -> Color:
	return color if literal else Palette.for_mode(color)
