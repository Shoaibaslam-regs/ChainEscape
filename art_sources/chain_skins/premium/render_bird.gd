extends SceneTree
## The firebird's flight as a run of pictures: wings unfold, beat and the bird
## turns as it climbs. env: OUT SIZE AA FRAMES=0,10,20 (default all)
const HERE := "res://art_sources/chain_skins/premium/"
const COMMON := "res://art_sources/theme_screens/realistic/common.glsl"
const COUNT := 32
const FLIGHT := 1.24
const STRIP := 16


func _initialize() -> void:
	_run()


static func pose(r: float) -> Vector4:
	var spread := smoothstep(0.0, 0.26, r)
	var beat := sin(r * 13.0 - 1.2)
	var lag := sin(r * 13.0 - 2.2)
	return Vector4(lerpf(1.35, -0.08 + beat * 0.78, spread), lerpf(0.55, 0.06 + lag * 0.26, spread), lerpf(0.75, -0.50, smoothstep(0.0, 1.1, r)), spread)


func _run() -> void:
	await process_frame
	var side := int(OS.get_environment("SIZE"))
	var aa := int(OS.get_environment("AA"))
	var view := SubViewport.new()
	view.size = Vector2i(side, STRIP)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var rect := ColorRect.new()
	rect.size = view.size
	view.add_child(rect)
	root.add_child(view)
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\nrender_mode unshaded, blend_disabled;\n#define SKIN 0\n#define PART 15\nuniform float off;\nuniform float wide;\n" + FileAccess.get_file_as_string(COMMON) + "\n" + FileAccess.get_file_as_string(HERE + "pieces.glsl") + "\nvoid fragment() { vec4 c = vec4(0.0); vec2 px = floor(UV * vec2(wide, %d.0)) + vec2(0.0, off); for (int y = 0; y < %d * one; y++) for (int x = 0; x < %d * one; x++) { vec4 s = scene4((px + (vec2(float(x), float(y)) + 0.5) / %d.0) / wide); c += vec4(s.rgb * s.a, s.a); } COLOR = vec4(c.rgb / max(c.a, 0.001), c.a / %d.0); }" % [STRIP, aa, aa, aa, aa * aa]
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("wide", float(side))
	rect.material = material
	var wanted := OS.get_environment("FRAMES").split(",", false)
	for f: int in COUNT:
		if not wanted.is_empty() and not wanted.has(str(f)):
			continue
		var started := Time.get_ticks_msec()
		material.set_shader_parameter("pose", pose(FLIGHT * f / (COUNT - 1.0)))
		var out := Image.create(side, side, false, Image.FORMAT_RGBA8)
		for y: int in range(0, side, STRIP):
			material.set_shader_parameter("off", float(y))
			await process_frame
			RenderingServer.force_draw(false)
			var part := view.get_texture().get_image()
			part.convert(Image.FORMAT_RGBA8)
			out.blit_rect(part, Rect2i(0, 0, side, mini(STRIP, side - y)), Vector2i(0, y))
		out.save_png(OS.get_environment("OUT").path_join("f_%02d.png" % f))
		printerr(f, " ", Time.get_ticks_msec() - started, " ms")
	quit()
