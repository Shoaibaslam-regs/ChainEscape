extends TestSuite
## Splash intro, shared theme and brand assets.

const SPLASH_SCENE := "res://scenes/screens/splash_screen.tscn"
## The gold padlock's layers (LockIcon).
const BRAND_TEXTURES: Array[String] = [
	"res://assets/brand/escape/lock_body.svg",
	"res://assets/brand/escape/shackle_closed.svg",
]

var _splash: SplashScreen
var _finished_count: int = 0


func _open_splash() -> void:
	_splash = (load(SPLASH_SCENE) as PackedScene).instantiate() as SplashScreen
	_finished_count = 0
	_splash.finished.connect(func() -> void: _finished_count += 1)
	tree.root.add_child(_splash)
	await wait_frames(1)


func _close_splash() -> void:
	_splash.queue_free()
	await wait_frames(1)


func test_splash_plays_through_and_finishes_once() -> void:
	await _open_splash()
	check(not _splash.is_finished(), "still playing right after opening")
	await wait_seconds(SplashScreen.FINISH_TIME + 0.4)
	check(_splash.is_finished(), "finished on its own")
	check_eq(_finished_count, 1, "finished emitted exactly once")
	await _close_splash()


func test_splash_skip_is_immediate_and_idempotent() -> void:
	await _open_splash()
	_splash.skip()
	_splash.skip()
	check_eq(_finished_count, 1, "skip emits finished once")
	await wait_seconds(SplashScreen.FINISH_TIME + 0.2)
	check_eq(_finished_count, 1, "timeline does not emit again after skip")
	await _close_splash()


func test_tap_skips_splash() -> void:
	await _open_splash()
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	_splash._gui_input(tap)
	check_eq(_finished_count, 1, "tap skips")
	await _close_splash()


func test_main_opens_on_splash_then_title() -> void:
	var path := temp_save_path("splash_flow")
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate() as Main
	main.save_path = path
	main.settings_path = temp_save_path("splash_flow_settings")
	main.achievements_path = temp_save_path("splash_flow_achievements")
	main.daily_path = temp_save_path("splash_flow_daily")
	main.hints_path = temp_save_path("splash_flow_hints")
	main.profile_path = temp_save_path("splash_flow_profile")
	main.level_cache_dir = ""
	tree.root.add_child(main)
	await wait_frames(1)
	check(main.get_current_screen() is SplashScreen, "cold start shows the splash")
	await wait_seconds(SplashScreen.FINISH_TIME + 0.4)
	check(main.get_current_screen() is HomeScreen, "Home follows when the splash ends")
	main.queue_free()
	await wait_frames(1)
	remove_file(path)
	remove_file("user://test_splash_flow_settings.cfg")
	for suffix: String in ["achievements", "daily", "hints", "profile"]:
		remove_file("user://test_splash_flow_%s.cfg" % suffix)


func test_theme_uses_cairo_and_defines_styles() -> void:
	var theme := GameTheme.get_theme()
	check(theme == GameTheme.get_theme(), "theme is built once and shared")
	var default_font := theme.default_font as FontVariation
	check(default_font != null and default_font.base_font is FontFile, "default font is a Cairo variation")
	if default_font != null and default_font.base_font is FontFile:
		check_eq((default_font.base_font as FontFile).get_font_name(), "Cairo", "font family")
	for type_name: StringName in [&"DisplayLabel", &"TitleLabel", &"HeadingLabel", &"CaptionLabel", &"OverlineLabel", &"PrimaryButton"]:
		check(theme.get_type_variation_base(type_name) != &"", "%s is a type variation" % type_name)
	check(theme.has_stylebox("normal", "PrimaryButton"), "primary button style")


func test_splash_tells_the_mini_board_escape_with_sounds() -> void:
	await _open_splash()
	var feedback := Feedback.new()
	tree.root.add_child(feedback)
	await wait_frames(1)
	var heard: Array[Feedback.Sound] = []
	_splash.play(false, feedback)
	await wait_frames(3)
	var emblem := _splash.get_emblem()
	check(emblem.get_chain().reveal < 0.1, "no chain yet")
	check(emblem.get_lock_arrow().badge_alpha < 0.1, "no padlock yet")
	check(emblem.get_gold_arrow().scale.x < 0.1, "no gold arrow yet")
	for step: int in 70:
		await wait_seconds(0.04)
		if heard.is_empty() or heard.back() != feedback.last_sound:
			heard.append(feedback.last_sound)
	check(is_equal_approx(emblem.get_chain().reveal, 1.0), "the chain forged")
	check(is_equal_approx(emblem.get_lock_arrow().badge_alpha, 1.0), "the padlock clicked shut")
	check(emblem.get_gold_arrow().position.distance_to(MiniBoardEmblem.GOLD_REST) < 0.5, "the gold arrow escaped to its icon pose")
	check(emblem.get_gold_arrow().rim == MiniBoardEmblem.GOLD_RIM, "the gold arrow has a gold edge, not brown")
	for sound: Feedback.Sound in [Feedback.Sound.BUTTON, Feedback.Sound.CHAIN_SLIDE, Feedback.Sound.LOCK_SNAP, Feedback.Sound.SPLASH_RISE, Feedback.Sound.EXIT, Feedback.Sound.TITLE_CHIME]:
		check(heard.has(sound), "splash plays %s" % Feedback.Sound.keys()[sound])
	feedback.queue_free()
	await _close_splash()


func test_reduced_motion_splash_is_still_and_short() -> void:
	await _open_splash()
	_splash.play(true)
	await wait_seconds(SplashScreen.REDUCED_MOTION_HOLD_SECONDS + 0.2)
	check_eq(_finished_count, 1, "finishes after a short hold")
	await _close_splash()


func test_brand_textures_are_sharp_and_boot_image_exists() -> void:
	for path: String in BRAND_TEXTURES:
		var texture: Texture2D = load(path)
		check(texture != null, "%s loads" % path)
		if texture != null:
			check(texture.get_width() >= 500, "%s imported at high resolution (%d px)" % [path, texture.get_width()])
	var boot: Texture2D = load(ProjectSettings.get_setting("application/boot_splash/image"))
	check(boot != null and boot.get_size() == Vector2(720, 1280), "boot splash image is a 720x1280 frame")
	if boot != null:
		var corner := boot.get_image().get_pixel(0, 0)
		check(corner.is_equal_approx(SplashScreen.STAGE_EDGE) or corner.r > 0.9, "boot image is the splash's cream stage")
	for icon: String in ["icon_192", "adaptive_foreground_432", "adaptive_background_432", "adaptive_monochrome_432"]:
		check(load("res://assets/brand/app_icon/%s.png" % icon) != null, "%s launcher icon exists" % icon)


func test_boot_plays_the_splash_first_then_main_opens_home() -> void:
	var boot := (load("res://scenes/main/boot.tscn") as PackedScene).instantiate() as Boot
	var paths := PackedStringArray()
	for suffix: String in ["", "_settings", "_ach", "_daily", "_hints", "_profile"]:
		paths.append(temp_save_path("boot" + suffix))
	boot.settings_path = paths[1]
	boot.configure_main = func(main: Node) -> void:
		var properties := ["save_path", "settings_path", "achievements_path", "daily_path", "hints_path", "profile_path"]
		for index: int in properties.size():
			main.set(properties[index], paths[index])
		main.set("level_cache_dir", "")
	tree.root.add_child(boot)
	await wait_frames(1)
	# The opening shows until the splash is loaded (at once here: earlier
	# tests already loaded it).
	check(boot.get_lead() != null or boot.get_splash() != null, "something shows on the first frame")
	for i: int in 600:
		if boot.get_splash() != null:
			break
		await wait_frames(1)
	var splash := boot.get_splash() as SplashScreen
	check(splash != null and splash.visible, "the real splash takes over once loaded")
	check(boot.get_lead() == null, "replacing the opening")
	check(boot.get_main() == null, "with the rest of the game still loading behind it")
	splash.skip()
	await wait_seconds(1.0)
	var main := boot.get_main() as Main
	check(main != null and main.get_current_screen() is HomeScreen, "when it ends, Main opens Home")
	check(boot.get_splash() == null, "and the splash is gone")
	boot.queue_free()
	await wait_frames(2)
	for path: String in paths:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_splash_lead_matches_the_real_splash() -> void:
	check(is_equal_approx(SplashLead.FINISH_TIME, SplashScreen.FINISH_TIME), "the opening's gold bar fills at the splash's pace")
	check(SplashLead.LOADER_GOLD.is_equal_approx(Palette.GOLD), "in the same gold")
	check(SplashLead.HOLD_AT < MiniBoardEmblem.ARROWS_IN, "the opening stops before the first arrow drops in")
	check(is_equal_approx(SplashLead.BOARD_SECONDS, MiniBoardEmblem.BOARD_SECONDS), "the board rises at the same pace")
	var lead := SplashLead.new()
	tree.root.add_child(lead)
	lead.play()
	await wait_seconds(0.5)
	check(is_equal_approx(lead.elapsed(), SplashLead.HOLD_AT), "the opening holds just before the arrows if the splash is slow to load")
	lead.queue_free()
	for path: String in ["res://scenes/screens/splash_lead.gd", "res://scenes/main/boot.gd"]:
		var used := _game_classes_named_in(path)
		check(used == ["SplashLead"] or used.is_empty(), "%s names no other game class (naming one compiles it before the first frame): %s" % [path.get_file(), used])


## Game classes [param path]'s code (not its comments) names, besides its own.
func _game_classes_named_in(path: String) -> Array[String]:
	var code := ""
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		var stripped := line.strip_edges()
		if not stripped.begins_with("#") and not stripped.begins_with("class_name"):
			code += line + "\n"
	var used: Array[String] = []
	var regex := RegEx.create_from_string("\\b([A-Z][A-Za-z0-9]+)\\b")
	var names := {}
	for match: RegExMatch in regex.search_all(code):
		names[match.get_string(1)] = true
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if names.has(entry["class"]) and not path == entry.path:
			used.append(entry["class"])
	return used
