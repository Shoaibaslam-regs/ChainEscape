extends SceneTree
## Turns the name plate pictures (art_sources/plates/svg, from
## art_sources/plates/make_plates.py) into assets/plates/*.png: drawn 2x,
## then shrunk for smooth edges.
## Run: $G --headless --path . -s tools/render_plates.gd


func _initialize() -> void:
	var source := ProjectSettings.globalize_path("res://art_sources/plates/svg/")
	var count := 0
	for file: String in DirAccess.get_files_at(source):
		if not file.ends_with(".svg"):
			continue
		var image := Image.new()
		image.load_svg_from_string(FileAccess.get_file_as_string(source + file), 2.0)
		image.resize(image.get_width() / 2, image.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		image.save_png("res://assets/plates/%s.png" % file.get_basename())
		count += 1
	print("rendered %d plates" % count)
	quit()
