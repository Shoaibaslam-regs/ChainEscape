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


func _ready() -> void:
	if OS.is_debug_build():
		print("[boot] scene ready at %d ms after engine start" % Time.get_ticks_msec())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reduced_motion = _read_reduced_motion()
	add_child(_lead)
	if not _reduced_motion:
		_lead.play()
	for path: String in SPLASH_NEEDS:
		ResourceLoader.load_threaded_request(path)
	if OS.is_debug_build():
		RenderingServer.frame_post_draw.connect(_log_first_frame, CONNECT_ONE_SHOT)


## Waits for the splash to finish loading, then starts it.
func _process(_delta: float) -> void:
	if _splash != null:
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
