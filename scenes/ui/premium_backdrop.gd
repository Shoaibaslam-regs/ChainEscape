class_name PremiumBackdrop
extends Control
## The treasure chest's stage, like a royal treasury (no purple or pink):
## a clean deep navy-to-teal gradient; a fine gold diamond lattice over it,
## like a treasury wall, fading out towards the middle where the light is;
## soft rays of warm light falling from above and swaying slowly; a warm
## glow where the prize appears; a lit pedestal under the chest (a gold
## floor glow with two thin gold rings around it); crisp gold specks that
## twinkle and drift up; a soft vignette. Light mode: the same in ivory,
## pale mint and sky with deeper gold lines.
## Everything sharp is drawn in one shader (crisp at any size), the specks
## as small sharp stars. Still while [member animated] is false.

const SHADER_CODE := "shader_type canvas_item;
uniform vec4 top_color : source_color;
uniform vec4 mid_color : source_color;
uniform vec4 bottom_color : source_color;
uniform vec4 line_color : source_color;
uniform vec4 ray_color : source_color;
uniform vec4 glow_color : source_color;
uniform vec4 floor_color : source_color;
uniform float vignette = 0.45;
uniform float time = 0.0;
uniform float aspect = 2.0;
uniform vec2 floor_at = vec2(0.5, 0.75);
uniform vec2 light_at = vec2(0.5, 0.35);
uniform float floor_width = 0.34;
float soft(float d, float w) { return 1.0 - smoothstep(0.0, w, d); }
void fragment() {
	vec2 uv = UV;
	// Width units: x 0..1, y 0..aspect.
	vec2 p = vec2(uv.x, uv.y * aspect);
	vec3 color = uv.y < 0.5 ? mix(top_color.rgb, mid_color.rgb, uv.y / 0.5) : mix(mid_color.rgb, bottom_color.rgb, (uv.y - 0.5) / 0.5);
	// Warm glow where the prize appears.
	vec2 g = (p - vec2(light_at.x, light_at.y * aspect));
	color += glow_color.rgb * glow_color.a * exp(-dot(g, g) / 0.09);
	// The lattice: diamonds of fine gold lines with a dot at each crossing,
	// strongest at the edges, gone where the light is.
	vec2 q = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * (p * 9.0);
	vec2 cell = abs(fract(q) - 0.5);
	float edge = min(0.5 - cell.x, 0.5 - cell.y);
	float w = fwidth(q.x) * 1.1;
	float lines = 1.0 - smoothstep(0.0, w * 1.2, edge);
	float dots = 1.0 - smoothstep(0.05, 0.05 + w * 1.5, length(cell - 0.5));
	float far = smoothstep(0.18, 0.62, length(g * vec2(1.0, 0.8)));
	color = mix(color, line_color.rgb, line_color.a * far * max(lines * 0.55, dots));
	// Rays of light falling from above, swaying slowly.
	vec2 r = p - vec2(0.5, -0.25);
	float angle = atan(r.x, r.y);
	float beams = pow(0.5 + 0.5 * sin(angle * 9.0 + 0.35 * sin(time * 0.3)), 6.0) + 0.6 * pow(0.5 + 0.5 * sin(angle * 5.0 - time * 0.12 + 1.3), 8.0);
	float fall = smoothstep(1.9, 0.2, length(r)) * smoothstep(-0.05, 0.25, uv.y);
	color += ray_color.rgb * ray_color.a * beams * fall;
	// The pedestal: a warm floor glow and two thin gold rings round it.
	vec2 f = (p - vec2(floor_at.x, floor_at.y * aspect)) / vec2(floor_width, floor_width * 0.22);
	float ring = length(f);
	color += floor_color.rgb * floor_color.a * exp(-ring * ring * 1.2);
	float rw = fwidth(ring) * 1.3;
	color = mix(color, line_color.rgb * 1.25, min(line_color.a * 3.2, 1.0) * soft(abs(ring - 1.0), rw) * smoothstep(-0.2, 0.6, f.y + 0.6));
	color = mix(color, line_color.rgb, min(line_color.a * 1.8, 1.0) * soft(abs(ring - 1.45), rw));
	// Vignette.
	vec2 c = (uv - vec2(0.5, 0.45)) * vec2(1.0, 1.15);
	color *= 1.0 - vignette * smoothstep(0.3, 0.9, length(c));
	COLOR = vec4(color, 1.0);
}"

const DARK := {
	"top": Color("050C1C"), "mid": Color("0A2433"), "bottom": Color("05141A"),
	"line": Color(0.95, 0.76, 0.38, 0.16), "ray": Color(1.0, 0.85, 0.55, 0.07),
	"glow": Color(1.0, 0.78, 0.4, 0.26), "floor": Color(1.0, 0.72, 0.32, 0.4),
	"vignette": 0.55, "speck": Color("FFD982"), "speck_cool": Color("9FE8FF"),
}
const LIGHT := {
	"top": Color("FFFBF1"), "mid": Color("EAF6F1"), "bottom": Color("E3EEF8"),
	"line": Color(0.72, 0.52, 0.18, 0.22), "ray": Color(1.0, 0.8, 0.45, 0.06),
	"glow": Color(1.0, 0.82, 0.45, 0.14), "floor": Color(1.0, 0.74, 0.35, 0.22),
	"vignette": 0.05, "speck": Color("D49A2A"), "speck_cool": Color("3AA7C8"),
}
const SPECK_COUNT := 26
## Redraws (specks, rays) at most this often: they move slowly.
const REDRAW_INTERVAL := 1.0 / 30.0

static var _shader: Shader

var animated: bool = true:
	set(value):
		animated = value
		set_process(value and visible)
## Where the chest stands (local px), the pedestal's half width, and where
## the prize glows: the pedestal and the light sit there.
var floor_point := Vector2(-1, -1):
	set(value):
		floor_point = value
		_place()
var floor_width_px: float = 260.0:
	set(value):
		floor_width_px = value
		_place()
var light_point := Vector2(-1, -1):
	set(value):
		light_point = value
		_place()
var _surface := ColorRect.new()
var _time: float = 0.0
var _since_redraw: float = 0.0
var _specks: Array[Dictionary] = []
var _light := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	var material := ShaderMaterial.new()
	material.shader = _shader
	_surface.material = material
	_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_surface.show_behind_parent = true
	add_child(_surface)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for index: int in SPECK_COUNT:
		_specks.append({
			"x": rng.randf(), "y": rng.randf(), "speed": rng.randf_range(0.008, 0.025),
			"size": rng.randf_range(2.5, 7.0), "phase": rng.randf_range(0.0, TAU),
			"cool": index % 5 == 0, "rate": rng.randf_range(0.8, 1.8),
		})
	resized.connect(_place)
	visibility_changed.connect(func() -> void: set_process(animated and visible))


func _ready() -> void:
	_place()
	_apply_colors()


func _place() -> void:
	_surface.position = Vector2.ZERO
	_surface.size = size
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var shader := _surface.material as ShaderMaterial
	shader.set_shader_parameter("aspect", size.y / size.x)
	var floor_at := floor_point / size if floor_point.x >= 0.0 else Vector2(0.5, 0.75)
	var light_at := light_point / size if light_point.x >= 0.0 else Vector2(0.5, 0.35)
	shader.set_shader_parameter("floor_at", floor_at)
	shader.set_shader_parameter("light_at", light_at)
	shader.set_shader_parameter("floor_width", floor_width_px / size.x)


func _apply_colors() -> void:
	_light = Palette.is_light
	var look: Dictionary = LIGHT if _light else DARK
	var shader := _surface.material as ShaderMaterial
	for pair: Array in [["top_color", "top"], ["mid_color", "mid"], ["bottom_color", "bottom"], ["line_color", "line"], ["ray_color", "ray"], ["glow_color", "glow"], ["floor_color", "floor"], ["vignette", "vignette"]]:
		shader.set_shader_parameter(pair[0], look[pair[1]])
	queue_redraw()


func _process(delta: float) -> void:
	if _light != Palette.is_light:
		_apply_colors()
	_time += delta
	_since_redraw += delta
	if _since_redraw < REDRAW_INTERVAL:
		return
	_since_redraw = 0.0
	(_surface.material as ShaderMaterial).set_shader_parameter("time", _time)
	queue_redraw()


## Crisp gold specks (a few cool ones) drifting up and twinkling.
func _draw() -> void:
	var look: Dictionary = LIGHT if _light else DARK
	for speck: Dictionary in _specks:
		var y := fposmod(float(speck["y"]) - _time * float(speck["speed"]), 1.0)
		var x := float(speck["x"]) + 0.012 * sin(_time * 0.6 + float(speck["phase"]))
		var twinkle := maxf(sin(_time * float(speck["rate"]) + float(speck["phase"])), 0.0)
		var edge := clampf(minf(y, 1.0 - y) * 8.0, 0.0, 1.0)
		var alpha := (0.25 + 0.75 * twinkle) * edge
		if alpha < 0.03:
			continue
		var color: Color = look["speck_cool"] if speck["cool"] else look["speck"]
		var at := Vector2(x * size.x, y * size.y)
		var reach := float(speck["size"]) * (0.6 + 0.6 * twinkle)
		draw_circle(at, reach * 0.22, Color(color.lightened(0.5), alpha))
		if twinkle > 0.35:
			Sparkle.draw(self, at, reach * 1.6, Color(color, alpha * twinkle))
