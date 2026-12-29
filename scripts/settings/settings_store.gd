class_name SettingsStore
extends RefCounted
## Player preferences, saved offline in user://settings.cfg.
## A missing or unreadable file means "defaults".

const DEFAULT_PATH := "user://settings.cfg"
const SECTION := "settings"
const KEY_VERSION := "version"
const FORMAT_VERSION := 1

var path: String
var sound_enabled: bool = true
## Quiet background music (separate from sound effects).
var music_enabled: bool = true
var vibration_enabled: bool = true
## The soft click on button taps (other sounds follow sound_enabled).
var button_sounds_enabled: bool = true
## Replaces the splash and level-start animations with simple fades/snaps.
var reduced_motion: bool = false
## Chosen arrow theme id (see ArrowTheme); used only while unlocked.
var arrow_theme: String = ArrowTheme.DEFAULT_ID
## Anonymous play stats and crash reports (Analytics); the player may turn
## them off in Settings.
var share_usage: bool = true
## Light mode (the default): a warm off-white (#FFFEFA) look; off = dark.
var light_mode: bool = true
## Settings shows a "Dark mode" switch: off (the default) = light.
var dark_mode: bool:
	get:
		return not light_mode
	set(value):
		light_mode = not value


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path


func load_settings() -> void:
	if not FileAccess.file_exists(path):
		return
	var file := ConfigFile.new()
	var result := file.load(path)
	if result != OK:
		push_warning("SettingsStore: could not read %s (%s); using defaults." % [path, error_string(result)])
		return
	sound_enabled = _read_bool(file, "sound_enabled", sound_enabled)
	music_enabled = _read_bool(file, "music_enabled", music_enabled)
	vibration_enabled = _read_bool(file, "vibration_enabled", vibration_enabled)
	button_sounds_enabled = _read_bool(file, "button_sounds_enabled", button_sounds_enabled)
	reduced_motion = _read_bool(file, "reduced_motion", reduced_motion)
	light_mode = _read_bool(file, "light_mode", light_mode)
	share_usage = _read_bool(file, "share_usage", share_usage)
	var theme: Variant = file.get_value(SECTION, "arrow_theme", arrow_theme)
	arrow_theme = theme if theme is String else ArrowTheme.DEFAULT_ID


func save_settings() -> bool:
	var file := ConfigFile.new()
	file.set_value(SECTION, KEY_VERSION, FORMAT_VERSION)
	file.set_value(SECTION, "sound_enabled", sound_enabled)
	file.set_value(SECTION, "music_enabled", music_enabled)
	file.set_value(SECTION, "vibration_enabled", vibration_enabled)
	file.set_value(SECTION, "button_sounds_enabled", button_sounds_enabled)
	file.set_value(SECTION, "reduced_motion", reduced_motion)
	file.set_value(SECTION, "light_mode", light_mode)
	file.set_value(SECTION, "share_usage", share_usage)
	file.set_value(SECTION, "arrow_theme", arrow_theme)
	var result := file.save(path)
	if result != OK:
		push_warning("SettingsStore: could not save %s (%s)." % [path, error_string(result)])
		return false
	return true


func _read_bool(file: ConfigFile, key: String, fallback: bool) -> bool:
	var value: Variant = file.get_value(SECTION, key, fallback)
	return value if value is bool else fallback
