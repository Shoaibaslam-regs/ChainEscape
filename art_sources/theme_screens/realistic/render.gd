extends SceneTree
## Renders the realistic theme backgrounds (the .glsl scenes beside this file)
## strip by strip, so a heavy scene never hangs the graphics card.
## godot --path . -s art_sources/theme_screens/realistic/render.gd
## env: ONLY=lava,moon  WIDTH=1080  AA=2
const HERE := "res://art_sources/theme_screens/realistic/"
const SCENES: Array[String] = ["lava", "moon", "reef", "forest", "space", "garden", "wolf"]
const STRIP := 40

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	var width := int(OS.get_environment("WIDTH")) if OS.has_environment("WIDTH") else 1080
	var aa := int(OS.get_environment("AA")) if OS.has_environment("AA") else 2
	var only := OS.get_environment("ONLY").split(",", false)
	var height := width * 20 / 9
	var view := SubViewport.new()
	view.size = Vector2i(width, STRIP)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var rect := ColorRect.new()
	rect.size = view.size
	view.add_child(rect)
	root.add_child(view)
	for scene: String in (SCENES if only.is_empty() else Array(only)):
		printerr("start ", scene)
		var started := Time.get_ticks_msec()
		# The wolf is a sheet of 24 steps with see-through edges.
		var sprite := scene == "wolf"
		var tall := width * 4 / 6 if sprite else height
		var format := Image.FORMAT_RGBA8 if sprite else Image.FORMAT_RGB8
		view.transparent_bg = sprite
		var sample := "vec4 s = scene4(%s); c += vec4(s.rgb * s.a, s.a);" if sprite else "c += vec4(scene(%s), 1.0);"
		var shader := Shader.new()
		shader.code = "shader_type canvas_item;\nrender_mode unshaded, blend_disabled;\nuniform float off;\nuniform float wide;\n" + FileAccess.get_file_as_string(HERE + "common.glsl") + FileAccess.get_file_as_string(HERE + scene + ".glsl") + "\nvoid fragment() { vec4 c = vec4(0.0); vec2 px = floor(UV * vec2(wide, %d.0)) + vec2(0.0, off); for (int y = 0; y < %d; y++) for (int x = 0; x < %d; x++) { %s } COLOR = vec4(c.rgb / max(c.a, 0.001), c.a / %d.0); }" % [STRIP, aa, aa, sample % ("(px + (vec2(float(x), float(y)) + 0.5) / %d.0) / wide" % aa), aa * aa]
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("wide", float(width))
		rect.material = material
		var out := Image.create(width, tall, false, format)
		for y: int in range(0, tall, STRIP):
			material.set_shader_parameter("off", float(y))
			await process_frame
			# The game only draws when something changes; here every strip must.
			RenderingServer.force_draw(false)
			var part := view.get_texture().get_image()
			part.convert(format)
			out.blit_rect(part, Rect2i(0, 0, width, mini(STRIP, tall - y)), Vector2i(0, y))
		out.save_png(ProjectSettings.globalize_path(HERE + "out/%s.png" % scene))
		printerr(scene, " ", Time.get_ticks_msec() - started, " ms")
	quit()
