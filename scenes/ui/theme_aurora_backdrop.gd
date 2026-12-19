class_name ThemeAuroraBackdrop
extends Control
## The "New theme unlocked" card's inside, in the theme's own colours (not the
## treasure chest's gold treasury): a deep sky, aurora curtains rippling
## across it, a glow where the gem sits and soft rays rising from it once
## the gem is free ([member rays]). Fades in over the game ([member
## strength]) instead of popping. One shader: crisp at any size.

const SHADER_CODE := "shader_type canvas_item;
uniform vec4 top_color : source_color;
uniform vec4 bottom_color : source_color;
uniform vec4 light : source_color;
uniform vec4 mid : source_color;
uniform vec4 deep : source_color;
uniform float glow_alpha = 0.35;
uniform float aurora_alpha = 0.3;
uniform float ray_alpha = 0.12;
uniform float time = 0.0;
uniform float aspect = 2.0;
uniform vec2 focus = vec2(0.5, 0.3);
uniform float rays = 0.0;
uniform float strength = 1.0;
uniform float vignette = 0.5;
// 1 in light mode: colour is laid on (mixed) instead of added as light.
uniform float tinted = 0.0;
// Cut corners (px) so it fits inside a CutCard.
uniform vec2 px_size = vec2(100.0, 100.0);
uniform float corner = 0.0;
vec3 lay(vec3 base, vec3 tint, float amount, float on) {
	return mix(base + tint * amount, mix(base, tint, clamp(amount, 0.0, 1.0)), on);
}
void fragment() {
	vec2 uv = UV;
	vec2 p = vec2(uv.x, uv.y * aspect);
	vec3 color = mix(top_color.rgb, bottom_color.rgb, smoothstep(0.0, 1.0, uv.y));
	// Aurora: three curtains, each a wavy band with fine vertical streaks.
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float y0 = 0.16 + 0.17 * fi + 0.035 * sin(uv.x * 2.6 + time * 0.25 + fi * 1.7);
		float wave = 0.045 * sin(uv.x * 6.0 - time * 0.45 + fi * 2.3);
		float d = (uv.y - y0 - wave) / (0.05 + 0.02 * fi);
		float band = exp(-d * d) * (0.55 + 0.45 * sin(uv.x * 38.0 + time * 0.8 + fi * 4.0) * sin(uv.x * 11.0 - time * 0.3));
		// Curtains hang down: a soft tail below each band.
		float tail = exp(-max(d, 0.0) * 0.35) * step(0.0, d) * 0.35;
		vec3 tint = mix(mid.rgb, light.rgb, 0.5 + 0.5 * sin(uv.x * 3.0 + fi + time * 0.2));
		color = lay(color, mix(tint, deep.rgb, tinted * 0.3), aurora_alpha * (band + tail * band) * (1.0 - 0.25 * fi), tinted);
	}
	// The glow round the gem.
	vec2 g = p - vec2(focus.x, focus.y * aspect);
	float r = length(g);
	color = lay(color, mid.rgb, glow_alpha * exp(-r * r / 0.07), tinted);
	color = lay(color, mix(light.rgb, mid.rgb, tinted), glow_alpha * 0.6 * exp(-r * r / 0.012), tinted);
	// Rays rising from the gem once it is free, turning slowly.
	float angle = atan(g.y, g.x);
	float beams = pow(0.5 + 0.5 * sin(angle * 12.0 + time * 0.35), 5.0) + 0.5 * pow(0.5 + 0.5 * sin(angle * 7.0 - time * 0.22 + 1.0), 8.0);
	color = lay(color, mix(light.rgb, mid.rgb, tinted), ray_alpha * rays * beams * smoothstep(1.4, 0.05, r), tinted);
	vec2 c = (uv - vec2(0.5, 0.42)) * vec2(1.0, 1.1);
	color *= 1.0 - vignette * smoothstep(0.35, 0.95, length(c));
	vec2 q = abs(UV * px_size - px_size * 0.5) - px_size * 0.5;
	float d = max(max(q.x, q.y), (q.x + q.y + corner) * 0.7071);
	COLOR = vec4(color, strength * clamp(0.5 - d, 0.0, 1.0));
}"

const DARK := {"top": Color("040814"), "bottom": Color("080D1A"), "glow": 0.42, "aurora": 0.32, "ray": 0.16, "vignette": 0.35}
const LIGHT := {"top": Color("FBFCFF"), "bottom": Color("EEF2F8"), "glow": 0.3, "aurora": 0.32, "ray": 0.18, "vignette": 0.04}
const REDRAW_INTERVAL := 1.0 / 30.0

static var _shader: Shader

## 0..1: how far it has faded in.
var strength: float = 0.0:
	set(value):
		strength = value
		_param("strength", value)
## 0..1: the rays round the gem.
var rays: float = 0.0:
	set(value):
		rays = value
		_param("rays", value)
## How much of each corner is cut off (px).
var corner_cut: float = 0.0:
	set(value):
		corner_cut = value
		_param("corner", value)
## Where the gem is (local px).
var focus_point := Vector2(-1, -1):
	set(value):
		focus_point = value
		_place()
## False (Reduced Motion): the sky holds still.
var animated: bool = true
var _surface := ColorRect.new()
var _time: float = 0.0
var _since_redraw: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	var material := ShaderMaterial.new()
	material.shader = _shader
	_surface.material = material
	_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_surface)
	resized.connect(_place)
	visibility_changed.connect(func() -> void: set_process(visible))


## The theme's light / mid / dark colours (ArrowTheme.colors_of).
func set_colors(colors: PackedColorArray) -> void:
	var look: Dictionary = LIGHT if Palette.is_light else DARK
	_param("top_color", look["top"])
	_param("bottom_color", look["bottom"])
	_param("light", colors[0])
	_param("mid", colors[1])
	_param("deep", colors[2])
	_param("glow_alpha", look["glow"])
	_param("aurora_alpha", look["aurora"])
	_param("ray_alpha", look["ray"])
	_param("vignette", look["vignette"])
	_param("tinted", 1.0 if Palette.is_light else 0.0)


func _place() -> void:
	_surface.position = Vector2.ZERO
	_surface.size = size
	if size.x <= 0.0 or size.y <= 0.0:
		return
	_param("aspect", size.y / size.x)
	_param("px_size", size)
	_param("focus", focus_point / size if focus_point.x >= 0.0 else Vector2(0.5, 0.3))


func _process(delta: float) -> void:
	if not animated:
		return
	_time += delta
	_since_redraw += delta
	if _since_redraw < REDRAW_INTERVAL:
		return
	_since_redraw = 0.0
	_param("time", _time)


func _param(name: StringName, value: Variant) -> void:
	(_surface.material as ShaderMaterial).set_shader_parameter(name, value)
