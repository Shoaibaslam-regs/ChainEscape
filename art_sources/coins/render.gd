extends SceneTree
func _initialize():
	var size := 1024
	var vp := SubViewport.new()
	vp.size = Vector2i(size, size)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var rect := ColorRect.new()
	rect.size = Vector2(size, size)
	var mat := ShaderMaterial.new()
	mat.shader = load(OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "res://art_sources/coins/coin_relief.gdshader")
	mat.set_shader_parameter("px", 2.0 / size)
	rect.material = mat
	vp.add_child(rect)
	for i in 4:
		await process_frame
	RenderingServer.force_draw(false)
	await process_frame
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	# premultiplied -> straight alpha
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.a > 0.0 and c.a < 1.0:
				im.set_pixel(x, y, Color(c.r / c.a, c.g / c.a, c.b / c.a, c.a))
	im.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	im.save_png(OS.get_cmdline_user_args()[0])
	quit()
