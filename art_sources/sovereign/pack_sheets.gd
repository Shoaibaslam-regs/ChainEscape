extends SceneTree
## Packs the crown's animation sheets (art_sources/sovereign/sheets, written
## by make_sheets.py) for the game: each is compressed for the phone's
## graphics chip (ASTC 4x4, with mipmaps) and saved zipped. They are mostly
## empty space, so the zipped files are about an eighth of the size the
## engine's own import takes, with the very same pixels on screen.
## Run: godot --headless --path . -s art_sources/sovereign/pack_sheets.gd

const FROM := "res://art_sources/sovereign/sheets/"
const TO := "res://assets/frames/sovereign/"


func _initialize() -> void:
	for file: String in DirAccess.get_files_at(FROM):
		if not file.ends_with(".png"):
			continue
		var image := Image.load_from_file(ProjectSettings.globalize_path(FROM + file))
		image.convert(Image.FORMAT_RGBA8)
		image.fix_alpha_edges()
		image.generate_mipmaps()
		var error := image.compress_from_channels(Image.COMPRESS_ASTC, Image.USED_CHANNELS_RGBA, Image.ASTC_FORMAT_4x4)
		assert(error == OK)
		ResourceSaver.save(image, TO + file.get_basename() + ".res", ResourceSaver.FLAG_COMPRESS)
		print(file, " -> ", FileAccess.get_file_as_bytes(TO + file.get_basename() + ".res").size() / 1024, " K")
	quit()
