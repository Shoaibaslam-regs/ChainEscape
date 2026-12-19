extends SceneTree
## Bakes assets/lock_breaks/smoke_puff.png from smoke.gdshader: FRAMES moments
## in a COLUMNS-wide sheet (see LockBreak), and the
## Vault's picture of it (assets/vault/prizes/smoke_puff.png): a padlock in its smoke. Run from the project root, with a
## display:  godot --path . --resolution 64x64 -s art_sources/lock_breaks/make_smoke.gd

const FRAMES := 32
const COLUMNS := 8
const CELL := 176
const FINE := 3


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i.ONE * CELL * FINE
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var rect := ColorRect.new()
	rect.size = view.size
	var paint := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = FileAccess.get_file_as_string("res://art_sources/lock_breaks/smoke.gdshader")
	paint.shader = shader
	rect.material = paint
	view.add_child(rect)
	var sheet := Image.create_empty(COLUMNS * CELL, FRAMES / COLUMNS * CELL, false, Image.FORMAT_RGBA8)
	for frame: int in FRAMES:
		paint.set_shader_parameter("t", (frame + 0.5) / FRAMES)
		for wait: int in 2:
			await process_frame
			RenderingServer.force_draw(false)
		var image := view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		# Shrunk with its colours weighed by alpha, so edges stay clean.
		image.premultiply_alpha()
		image.resize(CELL, CELL, Image.INTERPOLATE_LANCZOS)
		for y: int in CELL:
			for x: int in CELL:
				var c := image.get_pixel(x, y)
				if c.a > 0.0:
					image.set_pixel(x, y, Color(minf(c.r / c.a, 1.0), minf(c.g / c.a, 1.0), minf(c.b / c.a, 1.0), c.a))
		sheet.blit_rect(image, Rect2i(0, 0, CELL, CELL), Vector2i(frame % COLUMNS, frame / COLUMNS) * CELL)
	await _bake_prize(view, rect, paint)
	sheet.save_png("res://assets/lock_breaks/smoke_puff.png")
	quit()


func _bake_prize(view: SubViewport, rect: ColorRect, paint: ShaderMaterial) -> void:
	view.size = Vector2i.ONE * 512
	rect.size = Vector2.ONE * 690
	rect.position = Vector2.ONE * (512 - 690) * 0.5
	# Plain blending here, over nothing.
	paint.set_shader_parameter("t", 0.42)
	var lock := Control.new()
	lock.size = view.size
	lock.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	lock.draw.connect(func() -> void:
		Stamp.draw_badge(lock, Stamp.padlock_badge(), Vector2(256, 250), 5.4, 1.0))
	view.add_child(lock)
	for wait: int in 4:
		await process_frame
		RenderingServer.force_draw(false)
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	image.save_png("res://assets/vault/prizes/smoke_puff.png")
