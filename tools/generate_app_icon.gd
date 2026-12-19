extends SceneTree
## Renders the launcher icons from MiniBoardEmblem's final pose, so the icon
## is exactly the splash's last frame. Needs a window (not --headless):
##   godot --path . --script res://tools/generate_app_icon.gd
##
## icon_192.png                  the whole board (legacy launchers)
## adaptive_background_432.png   the board's cream
## adaptive_foreground_432.png   the pieces, inside Android's safe circle
## adaptive_monochrome_432.png   the pieces as one white shape (themed icons)

const OUT_DIR := "res://assets/brand/app_icon/"
const RENDER := 1024
## Foreground: the board's 512 units drawn this share of the layer, so the
## gold arrow's tip stays inside the 66/108 safe circle.
const FOREGROUND_SHARE := 0.6


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var errors := 0
	var board := await _render(true, 512.0 / (512.0 + 16.0))
	errors += _save(board, 192, "icon_192.png")
	errors += _save(board, 512, "icon_512.png")
	var pieces := await _render(false, FOREGROUND_SHARE)
	errors += _save(pieces, 432, "adaptive_foreground_432.png")
	var white := pieces.duplicate() as Image
	for y: int in white.get_height():
		for x: int in white.get_width():
			white.set_pixel(x, y, Color(1, 1, 1, white.get_pixel(x, y).a))
	errors += _save(white, 432, "adaptive_monochrome_432.png")
	var cream := Image.create_empty(432, 432, false, Image.FORMAT_RGBA8)
	cream.fill(MiniBoardEmblem.PANEL_COLOR)
	errors += _save(cream, 432, "adaptive_background_432.png")
	quit(1 if errors > 0 else 0)


## The emblem's final pose on a transparent square, the board [param share]
## of its width, centred (a little high with the panel, for its shadow).
func _render(with_panel: bool, share: float) -> Image:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(RENDER, RENDER)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var emblem := MiniBoardEmblem.new()
	emblem.show_panel = with_panel
	var side := RENDER * share
	emblem.size = Vector2(side, side)
	emblem.position = Vector2((RENDER - side) * 0.5, 0.0 if with_panel else (RENDER - side) * 0.5)
	viewport.add_child(emblem)
	emblem.show_final()
	for frame: int in 6:
		await process_frame
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	return image


func _save(image: Image, side: int, file: String) -> int:
	var copy := image.duplicate() as Image
	copy.resize(side, side, Image.INTERPOLATE_LANCZOS)
	var error := copy.save_png(ProjectSettings.globalize_path(OUT_DIR + file))
	print("Wrote ", file, " (", error_string(error), ")")
	return 0 if error == OK else 1
