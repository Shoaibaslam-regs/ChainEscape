class_name MedalView
extends TextureRect
## An achievement's own medal (assets/medals, drawn by
## art_sources/medals/make_medals.py). Faded until it is earned.

const LOCKED_CODE := "shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float grey = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 steel = mix(vec3(0.30, 0.33, 0.39), vec3(0.74, 0.77, 0.82), grey);
	COLOR = vec4(mix(steel, c.rgb, 0.28), c.a * 0.75);
}"

static var _locked_material: ShaderMaterial


static func texture_of(id: String) -> Texture2D:
	return load("res://assets/medals/%s.svg" % id) as Texture2D


## [param soon]: the picture loads in the background (a list of medals).
static func create(id: String, earned: bool, side: float, soon: bool = false) -> MedalView:
	var medal := MedalView.new()
	if soon:
		SoftLoader.fetch("res://assets/medals/%s.svg" % id, medal, func(picture: Texture2D) -> void: medal.texture = picture)
	else:
		medal.texture = texture_of(id)
	medal.custom_minimum_size = Vector2(side, side)
	if not earned:
		medal.material = locked_material()
	return medal


## The faded look of anything not earned yet.
static func locked_material() -> ShaderMaterial:
	if _locked_material == null:
		var shader := Shader.new()
		shader.code = LOCKED_CODE
		_locked_material = ShaderMaterial.new()
		_locked_material.shader = shader
	return _locked_material


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
