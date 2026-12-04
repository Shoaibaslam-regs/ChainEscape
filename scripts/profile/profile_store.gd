class_name ProfileStore
extends RefCounted
## The player's name (and, later, a linked social login), saved offline in
## user://profile.cfg. Kept when progress is reset.

signal changed

const DEFAULT_PATH := "user://profile.cfg"
const SECTION := "profile"
const KEY_VERSION := "version"
const FORMAT_VERSION := 1
const DEFAULT_NAME := "Player"
const NAME_MIN := 2
const NAME_MAX := 16

var path: String
var player_name: String = DEFAULT_NAME
## The premium animated frame around the badge (FrameCatalog id).
var frame_id: String = FrameCatalog.NONE
## The player's picture (AvatarCatalog id; "" = the default portrait).
var avatar_id: String = AvatarCatalog.BADGE
## The player's country (CountryCatalog code; "" = no flag).
var country: String = CountryCatalog.NONE
## "" until a social login is connected (e.g. "facebook").
var linked_provider: String = ""


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path


## Trims, collapses spaces and keeps letters, digits, spaces and . _ - '.
## Returns "" when the result is too short to be a name.
static func clean_name(raw: String) -> String:
	var kept := ""
	for character: String in raw.strip_edges():
		var code := character.unicode_at(0)
		# Cased letters (Latin, Greek, Cyrillic...) plus Arabic script, which
		# the game font (Cairo) also draws. No emoji: the font has none.
		var is_letter := character.to_upper() != character.to_lower() or (code >= 0x0600 and code <= 0x06FF)
		var is_digit := character >= "0" and character <= "9"
		if is_letter or is_digit or character in [" ", ".", "_", "-", "'"]:
			kept += character
	while kept.contains("  "):
		kept = kept.replace("  ", " ")
	kept = kept.strip_edges().left(NAME_MAX).strip_edges()
	return kept if kept.length() >= NAME_MIN else ""


func load_profile() -> void:
	player_name = DEFAULT_NAME
	linked_provider = ""
	frame_id = FrameCatalog.NONE
	avatar_id = AvatarCatalog.BADGE
	country = CountryCatalog.NONE
	if not FileAccess.file_exists(path):
		return
	var file := ConfigFile.new()
	if file.load(path) != OK:
		push_warning("ProfileStore: could not read %s; using defaults." % path)
		return
	var saved_name: Variant = file.get_value(SECTION, "name", DEFAULT_NAME)
	var saved_provider: Variant = file.get_value(SECTION, "linked_provider", "")
	if saved_name is String and not clean_name(saved_name).is_empty():
		player_name = clean_name(saved_name)
	if saved_provider is String:
		linked_provider = saved_provider
	var saved_frame: Variant = file.get_value(SECTION, "frame", FrameCatalog.NONE)
	if saved_frame is String and FrameCatalog.find(saved_frame)["id"] == saved_frame:
		frame_id = saved_frame
	var saved_avatar: Variant = file.get_value(SECTION, "avatar", AvatarCatalog.BADGE)
	if saved_avatar is String and AvatarCatalog.exists(saved_avatar):
		avatar_id = saved_avatar
	var saved_country: Variant = file.get_value(SECTION, "country", CountryCatalog.NONE)
	if saved_country is String and CountryCatalog.exists(saved_country):
		country = saved_country


func save_profile() -> bool:
	var file := ConfigFile.new()
	file.set_value(SECTION, KEY_VERSION, FORMAT_VERSION)
	file.set_value(SECTION, "name", player_name)
	file.set_value(SECTION, "linked_provider", linked_provider)
	file.set_value(SECTION, "frame", frame_id)
	file.set_value(SECTION, "avatar", avatar_id)
	file.set_value(SECTION, "country", country)
	var result := file.save(path)
	if result != OK:
		push_warning("ProfileStore: could not save %s (%s)." % [path, error_string(result)])
	return result == OK


## Returns false (and keeps the old name) when [param raw] is not a usable name.
func set_player_name(raw: String) -> bool:
	var cleaned := clean_name(raw)
	if cleaned.is_empty():
		return false
	if cleaned != player_name:
		player_name = cleaned
		save_profile()
		changed.emit()
	return true



## Chooses the animated frame (unknown ids are ignored).
func set_frame(id: String) -> void:
	if FrameCatalog.find(id)["id"] != id or id == frame_id:
		return
	frame_id = id
	save_profile()
	changed.emit()


## Chooses the avatar ("" = the default portrait; unknown ids are ignored).
func set_avatar(id: String) -> void:
	if not AvatarCatalog.exists(id) or id == avatar_id:
		return
	avatar_id = id
	save_profile()
	changed.emit()


## Chooses the country ("" = no flag; unknown codes are ignored).
func set_country(code: String) -> void:
	if not CountryCatalog.exists(code) or code == country:
		return
	country = code
	save_profile()
	changed.emit()
