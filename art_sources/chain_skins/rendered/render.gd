extends SceneTree
## Renders the chain skins (chain.glsl) to see-through PNGs.
## godot --path . --disable-vsync -s art_sources/chain_skins/rendered/render.gd
## env: OUT=<folder>  SCALE=0.5 (quick look)  AA=3  ONLY=rope,dragon
const HERE := "res://art_sources/chain_skins/rendered/"
const COMMON := "res://art_sources/theme_screens/realistic/common.glsl"
const SKINS: Array[String] = ["rope", "crystal", "royal_gold", "galaxy", "dragon", "pearl", "reactor"]
const STRIP := 24


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var scale := float(OS.get_environment("SCALE")) if OS.has_environment("SCALE") else 1.0
	var aa := int(OS.get_environment("AA")) if OS.has_environment("AA") else 3
	var only := OS.get_environment("ONLY").split(",", false)
	for skin: int in SKINS.size():
		if not only.is_empty() and not only.has(SKINS[skin]):
			continue
		await _shot(skin, 0, Vector2i(int(1664 * scale), int(1664 * scale * 0.3)), aa)
		await _shot(skin, 1, Vector2i(int(800 * scale), int(800 * scale)), aa)
	quit()


func _shot(skin: int, part: int, size: Vector2i, aa: int) -> void:
	var started := Time.get_ticks_msec()
	var view := SubViewport.new()
	view.size = Vector2i(size.x, STRIP)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var rect := ColorRect.new()
	rect.size = view.size
	view.add_child(rect)
	root.add_child(view)
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\nrender_mode unshaded, blend_disabled;\n#define SKIN %d\n#define PART %d\nuniform float off;\nuniform float wide;\n" % [skin, part] + FileAccess.get_file_as_string(COMMON) + "\n" + FileAccess.get_file_as_string(HERE + "chain.glsl") + "\nvoid fragment() { vec4 c = vec4(0.0); vec2 px = floor(UV * vec2(wide, %d.0)) + vec2(0.0, off); for (int y = 0; y < %d * one; y++) for (int x = 0; x < %d * one; x++) { vec4 s = scene4((px + (vec2(float(x), float(y)) + 0.5) / %d.0) / wide); c += vec4(s.rgb * s.a, s.a); } COLOR = vec4(c.rgb / max(c.a, 0.001), c.a / %d.0); }" % [STRIP, aa, aa, aa, aa * aa]
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("wide", float(size.x))
	rect.material = material
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y: int in range(0, size.y, STRIP):
		material.set_shader_parameter("off", float(y))
		await process_frame
		RenderingServer.force_draw(false)
		var part_image := view.get_texture().get_image()
		part_image.convert(Image.FORMAT_RGBA8)
		out.blit_rect(part_image, Rect2i(0, 0, size.x, mini(STRIP, size.y - y)), Vector2i(0, y))
	var file := "%s_%s.png" % [SKINS[skin], "lock" if part == 1 else "chain"]
	out.save_png(OS.get_environment("OUT").path_join(file))
	printerr(file, " ", Time.get_ticks_msec() - started, " ms")
	view.queue_free()
