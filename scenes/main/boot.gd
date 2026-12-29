class_name Boot
extends Control
## The app's first scene, built to show motion as soon as the engine starts.
## It names no other game class (naming one compiles it and everything it
## uses before the first frame), so only SplashLead draws at first: the
## stage and the board rising. The real splash, its sounds and font load on
## a thread meanwhile and take over at the same point of the story; then
## the rest of the game (Main and its screens) loads behind the splash, and
## Main opens Home when it ends. Main still plays its own splash when
## started on its own (tests).

const SPLASH_PATH := "res://scenes/screens/splash_screen.tscn"
const FEEDBACK_PATH := "res://scripts/feedback/feedback.gd"
const SETTINGS_PATH := "res://scripts/settings/settings_store.gd"
## GameTheme.FONT_PATH (the splash title's font).
const FONT_PATH := "res://assets/fonts/Cairo-Variable.ttf"
const MAIN_PATH := "res://scenes/main/main.tscn"
## The screens needed first after the splash, loaded alongside Main (Main
## asks for the rest itself; asking twice is harmless).
const FIRST_SCREENS: Array[String] = ["res://scenes/screens/home_screen.tscn", "res://scenes/screens/game_screen.tscn"]
## The logo hand-off: Android's splash ends on the logo (CHAIN ESCAPE,
## art_sources/company_splash) and stays up until this scene has drawn the
## same logo at the same place (GodotApp.splashReady in the Android project);
## then the logo fades and lifts away while the story starts.
const LOGO_PATH := "res://assets/brand/company_splash.png"
## The logo's 288 dp area in boot-image pixels (720 wide), measured on the
## A05s against Android's own splash.
const LOGO_AREA := 288.0 * 720.0 / 384.0 * 0.93
const BOOT_SIZE := Vector2(720, 1280)
const CREAM := Color("FFFEFA")
## Drawn frames before Android's splash goes (the window settles its size).
const SETTLE_SECONDS := 0.35
const LOGO_HOLD := 0.1
const LOGO_FADE := 0.32
const LOGO_RISE := 14.0
const CREAM_FADE := 0.4
## The story starts this long into the fade.
const STORY_DELAY := 0.14
## Loaded before the splash can start.
const SPLASH_NEEDS: Array[String] = [SPLASH_PATH, FEEDBACK_PATH, SETTINGS_PATH, FONT_PATH]

## Tests: called with Main before it joins the tree (e.g. temp save paths).
var configure_main: Callable
## Tests: settings file for the splash's sounds and Reduce motion.
var settings_path: String = "user://settings.cfg"

var _lead := SplashLead.new()
var _reduced_motion: bool = false
## The splash, its sound player and Main, untyped on purpose (see above).
var _splash: Control
var _feedback: Node
var _main: Node
var _intro: Control
var _logo: Texture2D
var _logo_alpha: float = 1.0
var _logo_rise: float = 0.0
var _cream_alpha: float = 1.0


func _ready() -> void:
	if OS.is_debug_build():
		print("[boot] scene ready at %d ms after engine start" % Time.get_ticks_msec())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reduced_motion = _read_reduced_motion()
	add_child(_lead)
	_add_intro()
	for path: String in SPLASH_NEEDS:
		ResourceLoader.load_threaded_request(path)
	if OS.is_debug_build():
		RenderingServer.frame_post_draw.connect(_log_first_frame, CONNECT_ONE_SHOT)


## Waits for the splash to finish loading, then starts it.
func _process(_delta: float) -> void:
	if _splash != null or is_instance_valid(_intro):
		return
	for path: String in SPLASH_NEEDS:
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	set_process(false)
	_start_splash()


func _start_splash() -> void:
	var settings: RefCounted = _resource(SETTINGS_PATH).new(settings_path)
	settings.call("load_settings")
	_feedback = _resource(FEEDBACK_PATH).new()
	add_child(_feedback)
	_feedback.call("apply_settings", settings)
	_resource(FONT_PATH)
	_splash = (_resource(SPLASH_PATH) as PackedScene).instantiate()
	add_child(_splash)
	_splash.connect("finished", _open_main, CONNECT_ONE_SHOT)
	_splash.call("play", _reduced_motion, _feedback, _lead.elapsed())
	if OS.is_debug_build():
		print("[boot] splash took over at %d ms (story %.2f s in)" % [Time.get_ticks_msec(), _lead.elapsed()])
	_lead.queue_free()
	_lead = null
	# Now the rest of the game, behind the splash.
	ResourceLoader.load_threaded_request(MAIN_PATH, "PackedScene")
	for path: String in FIRST_SCREENS:
		ResourceLoader.load_threaded_request(path, "PackedScene")


## The same logo as Android's splash, then a quick fade into the story.
func _add_intro() -> void:
	# Tests (headless) skip it: nothing to see.
	if DisplayServer.get_name() == "headless":
		if not _reduced_motion:
			_lead.play()
		return
	_logo = load(LOGO_PATH) as Texture2D
	_intro = Control.new()
	_intro.name = "LogoIntro"
	_intro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro.draw.connect(_draw_intro)
	add_child(_intro)
	await _drawn_frames(2)
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	await _drawn_frames(1)
	_release_android_splash()
	var tween := create_tween().set_parallel()
	tween.tween_method(_set_intro.bind("_logo_alpha"), 1.0, 0.0, LOGO_FADE).set_delay(LOGO_HOLD).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_method(_set_intro.bind("_cream_alpha"), 1.0, 0.0, CREAM_FADE).set_delay(LOGO_HOLD).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not _reduced_motion:
		tween.tween_method(_set_intro.bind("_logo_rise"), 0.0, LOGO_RISE, LOGO_FADE).set_delay(LOGO_HOLD).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.tween_callback(_lead.play).set_delay(LOGO_HOLD + STORY_DELAY)
	tween.chain().tween_callback(func() -> void:
		_intro.queue_free()
		_intro = null)


## Waits until [param count] frames have been drawn. Low processor mode
## draws only when something changes, so each one is asked for.
func _drawn_frames(count: int) -> void:
	for frame: int in count:
		_intro.queue_redraw()
		await RenderingServer.frame_post_draw


## Lets Android's splash go (GodotApp.splashReady in the Android project;
## without it Android lets go after a few seconds).
func _release_android_splash() -> void:
	if OS.get_name() != "Android" or not Engine.has_singleton("JavaClassWrapper"):
		return
	var app: Variant = Engine.get_singleton("JavaClassWrapper").call("wrap", "com.godot.game.GodotApp")
	if app != null:
		app.call("splashReady")


func _set_intro(value: float, property: String) -> void:
	set(property, value)
	if is_instance_valid(_intro):
		_intro.queue_redraw()


func _draw_intro() -> void:
	var screen := _intro.size
	_intro.draw_rect(Rect2(Vector2.ZERO, screen), Color(CREAM, _cream_alpha))
	# Android draws the logo's area centred, sized like the boot image (fitted).
	var fit := minf(screen.x / BOOT_SIZE.x, screen.y / BOOT_SIZE.y)
	var side := LOGO_AREA * fit
	var at := (screen - Vector2(side, side)) * 0.5 - Vector2(0, _logo_rise)
	_intro.draw_texture_rect(_logo, Rect2(at, Vector2(side, side)), false, Color(1, 1, 1, _logo_alpha))


## The splash has ended (or was tapped): Main takes over and opens Home,
## waiting for its load to finish if it hasn't yet.
func _open_main() -> void:
	var scene := ResourceLoader.load_threaded_get(MAIN_PATH) as PackedScene
	_main = scene.instantiate()
	_main.set("external_splash", true)
	if configure_main.is_valid():
		configure_main.call(_main)
	add_child(_main)
	_main.call("show_home")
	if _splash.has_method("dismiss"):
		_splash.call("dismiss")
	_splash.queue_free()
	_splash = null
	_feedback.queue_free()
	_feedback = null


## Test builds: when the first frame showed (read from the phone's log).
func _log_first_frame() -> void:
	print("[boot] first frame at %d ms after engine start" % Time.get_ticks_msec())


## A finished background load (or, if that failed, a normal load).
func _resource(path: String) -> Resource:
	var loaded := ResourceLoader.load_threaded_get(path)
	return loaded if loaded != null else load(path)


## Reduce motion, read straight from the settings file (SettingsStore's
## format) so the opening can respect it before any script loads.
func _read_reduced_motion() -> bool:
	var file := ConfigFile.new()
	if file.load(settings_path) != OK:
		return false
	var value: Variant = file.get_value("settings", "reduced_motion", false)
	return value is bool and value


## For tests.
func get_main() -> Node:
	return _main


func get_splash() -> Control:
	return _splash


func get_lead() -> SplashLead:
	return _lead
