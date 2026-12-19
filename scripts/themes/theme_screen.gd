class_name ThemeScreen
extends RefCounted
## The whole game screen dressed in an arrow theme (Figma "GAME SCREEN ·
## THEMES"): its scene, header, counters and board card. Themes without a look
## here keep the plain light or dark screen. A look is fixed: light and dark
## mode don't change it.

## The scene pictures, rendered by art_sources/theme_screens/realistic.
const ART := "res://assets/theme_screens/%s.png"
## Themes whose scene moves, and the shader that moves it.
const MOTION: Dictionary[String, String] = {
	"ember_forge": "res://assets/shaders/theme_ember_forge.gdshader",
	"onyx": "res://assets/shaders/theme_onyx.gdshader",
}

## title / text: level name and counters. accent: icons. button: header
## buttons. panel / line / dot: the board card. badge / ink: the hint count.
## key: the wrong-move keys, [light, mid, dark].
const LOOKS: Dictionary[String, Dictionary] = {
	"ember_forge": {"title": Color("FFE3B8"), "text": Color("FFD9A0"), "accent": Color("FF9A2E"), "button": Color("3A1A0E"), "panel": Color(Color("4E2815"), 0.84), "line": Color(Color("FF8A1F"), 0.45), "dot": Color("A8643A"), "badge": Color("FF7A2A"), "ink": Color("2A0E05"), "key": [Color("FFE08A"), Color("FF8A1F"), Color("9A3208")]},
	"moonlit": {"title": Color("F2F6FF"), "text": Color("DCE6FF"), "accent": Color("B8D4FF"), "button": Color("232C58"), "panel": Color(Color("10163A"), 0.72), "line": Color(Color("B8D4FF"), 0.35), "dot": Color("4A5A8E"), "badge": Color("B8D4FF"), "ink": Color("142A60"), "key": [Color("FFFFFF"), Color("C9D3EE"), Color("7D8CB8")]},
	"coral_reef": {"title": Color("F2FFFC"), "text": Color("DDFFF8"), "accent": Color("A8F0E3"), "button": Color("0E5A63"), "panel": Color(Color("06353D"), 0.72), "line": Color(Color("8FE3D6"), 0.4), "dot": Color("2A7A80"), "badge": Color("FF8C69"), "ink": Color("4A1508"), "key": [Color("FFE3D6"), Color("FF8C69"), Color("C9482F")]},
	"onyx": {"title": Color("F8E7B8"), "text": Color("F5D78A"), "accent": Color("EDB84C"), "button": Color("1C182C"), "panel": Color(Color("332E50"), 0.86), "line": Color(Color("EDB84C"), 0.6), "dot": Color("6A6394"), "badge": Color("EDB84C"), "ink": Color("1A1408"), "key": [Color("FFF3C4"), Color("EDB84C"), Color("8A5A14")]},
}

## Recolours the gold icons by how bright they are: dark, mid, light.
const TINT_CODE := "shader_type canvas_item;
uniform vec4 light : source_color;
uniform vec4 mid : source_color;
uniform vec4 dark : source_color;
void fragment() {
	float l = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	COLOR.rgb = l < 0.7 ? mix(dark.rgb, mid.rgb, smoothstep(0.4, 0.7, l)) : mix(mid.rgb, light.rgb, smoothstep(0.7, 0.93, l));
}"
static var _tint: Shader
static var _noise: ImageTexture


## The look of [param theme], or {} for the plain screen.
static func of(theme: Dictionary) -> Dictionary:
	return LOOKS.get(theme.get("id", ""), {})


static func scene_path(id: String) -> String:
	return ART % id


## What moves the scene of theme [param id], or null if it is a still picture.
static func motion(id: String) -> ShaderMaterial:
	if not MOTION.has(id):
		return null
	var material := ShaderMaterial.new()
	material.shader = load(MOTION[id])
	material.set_shader_parameter("noise_map", noise())
	return material


## Random dots the moving scenes read their smooth noise from.
static func noise() -> ImageTexture:
	if _noise == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 64
		var dots := PackedByteArray()
		for index: int in 64 * 64:
			dots.append(rng.randi_range(0, 255))
		_noise = ImageTexture.create_from_image(Image.create_from_data(64, 64, false, Image.FORMAT_R8, dots))
	return _noise


static func tint(light: Color, mid: Color, dark: Color) -> ShaderMaterial:
	if _tint == null:
		_tint = Shader.new()
		_tint.code = TINT_CODE
	var material := ShaderMaterial.new()
	material.shader = _tint
	material.set_shader_parameter("light", light)
	material.set_shader_parameter("mid", mid)
	material.set_shader_parameter("dark", dark)
	return material
