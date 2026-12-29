extends SceneTree
## The finished splash logo as PNGs (run after make_anim.py):
##   godot --headless --path . --script res://art_sources/company_splash/make_png.gd
## assets/brand/company_splash.png  1152 px = the splash's 288 dp icon area
##                                  (Android's splash_screen/icon, and the
##                                  logo Boot shows in its first frames)

func _initialize() -> void:
	var svg := FileAccess.get_file_as_string("res://art_sources/company_splash/logo_final.svg")
	var image := Image.new()
	image.load_svg_from_string(svg, 4.0)
	var error := image.save_png(ProjectSettings.globalize_path("res://assets/brand/company_splash.png"))
	print("company_splash.png ", image.get_size(), " ", error_string(error))
	quit(0 if error == OK else 1)
