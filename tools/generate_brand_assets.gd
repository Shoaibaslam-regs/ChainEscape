extends SceneTree
## Regenerates brand raster assets from the SVG sources in assets/brand.
##   godot --headless --path . --script res://tools/generate_brand_assets.gd
##
## boot_splash.png: the system boot image. It must match the first frame of
## SplashScreen: its ivory stage alone (the board rises in from nothing).
## Keep these numbers in sync with SplashScreen._stage_texture().

const OUTPUT_SIZE := Vector2i(720, 1280)
## The radial gradient's centre and reach, in 0..1 of the screen (as the
## splash's stretched gradient texture).
const STAGE_CENTER := Vector2(0.5, 0.45)
const STAGE_REACH := 0.65


func _initialize() -> void:
	var error := _write_boot_splash("res://assets/brand/boot_splash.png")
	quit(0 if error == OK else 1)


func _write_boot_splash(path: String) -> Error:
	var image := Image.create_empty(OUTPUT_SIZE.x, OUTPUT_SIZE.y, false, Image.FORMAT_RGBA8)
	for y: int in OUTPUT_SIZE.y:
		for x: int in OUTPUT_SIZE.x:
			var uv := (Vector2(x, y) + Vector2(0.5, 0.5)) / Vector2(OUTPUT_SIZE)
			var weight := clampf(uv.distance_to(STAGE_CENTER) / STAGE_REACH, 0.0, 1.0)
			image.set_pixel(x, y, SplashScreen.STAGE_LIGHT.lerp(SplashScreen.STAGE_EDGE, weight))

	var error := image.save_png(ProjectSettings.globalize_path(path))
	print("Wrote ", path, " (", error_string(error), ")")
	return error
