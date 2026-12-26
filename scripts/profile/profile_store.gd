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
## The exit trail worn on every theme (a TrailFx Vault trail id; "" = the
## theme's own). Used only while its Vault chest is open.
var trail_id: String = ""
## The chain & lock skin worn on every theme (a ChainSkin id; "" = the
## theme's own). Used only while its Vault chest is open.
var chain_skin_id: String = ""
## The name plate behind the player's name (a NamePlate id; "" = none).
## Shown only while its Vault chest is open.
var plate_id: String = ""
## How padlocks break on every theme (a LockBreak id; "" = the usual
## opening). Used only while its Vault chest is open.
var lock_break_id: String = ""
## The same choice while a premium chain skin is worn ("" = the skin's own
## break). Kept apart, so a premium skin starts with its own break and the
## usual choice comes back when it is taken off.
var premium_lock_id: String = ""
## Not saved: true while the worn chains are premium (set by Main and
## Settings), so [method lock_choice] knows which of the two is in use.
var premium_worn: bool = false
## The player's country (CountryCatalog code; "" = no flag).
var country: String = CountryCatalog.NONE
## On the leaderboard the country is kept for the whole week: the week it was
## settled for (-1: free). It frees again when that week's results come.
var country_week := -1
## Whether the player is on the leaderboard (Main tells it).
var on_leaderboard: Callable = func() -> bool: return false
## The time now (unix seconds); tests set their own.
var clock: Callable = func() -> int: return LeaderboardWeek.now()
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
	country_week = -1
	trail_id = ""
	chain_skin_id = ""
	plate_id = ""
	lock_break_id = ""
	premium_lock_id = ""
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
	var saved_trail: Variant = file.get_value(SECTION, "trail", "")
	if saved_trail is String and TrailFx.exists(saved_trail):
		trail_id = saved_trail
	var saved_skin: Variant = file.get_value(SECTION, "chain_skin", "")
	if saved_skin is String and ChainSkin.exists(saved_skin):
		chain_skin_id = saved_skin
	var saved_plate: Variant = file.get_value(SECTION, "plate", "")
	if saved_plate is String and NamePlate.exists(saved_plate):
		plate_id = saved_plate
	var saved_break: Variant = file.get_value(SECTION, "lock_break", "")
	if saved_break is String and LockBreak.exists(saved_break):
		lock_break_id = saved_break
	var saved_premium: Variant = file.get_value(SECTION, "premium_lock", "")
	if saved_premium is String and LockBreak.exists(saved_premium):
		premium_lock_id = saved_premium
	var saved_country: Variant = file.get_value(SECTION, "country", CountryCatalog.NONE)
	if saved_country is String and CountryCatalog.exists(saved_country):
		country = saved_country
	var saved_week: Variant = file.get_value(SECTION, "country_week", -1)
	if saved_week is int:
		country_week = saved_week


func save_profile() -> bool:
	var file := ConfigFile.new()
	file.set_value(SECTION, KEY_VERSION, FORMAT_VERSION)
	file.set_value(SECTION, "name", player_name)
	file.set_value(SECTION, "linked_provider", linked_provider)
	file.set_value(SECTION, "frame", frame_id)
	file.set_value(SECTION, "avatar", avatar_id)
	file.set_value(SECTION, "country", country)
	file.set_value(SECTION, "country_week", country_week)
	file.set_value(SECTION, "trail", trail_id)
	file.set_value(SECTION, "chain_skin", chain_skin_id)
	file.set_value(SECTION, "plate", plate_id)
	file.set_value(SECTION, "lock_break", lock_break_id)
	file.set_value(SECTION, "premium_lock", premium_lock_id)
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


## Chooses the exit trail ("" = the theme's own; unknown ids are ignored).
func set_trail(id: String) -> void:
	if (not id.is_empty() and not TrailFx.exists(id)) or id == trail_id:
		return
	trail_id = id
	save_profile()
	changed.emit()


## Chooses the chain & lock skin ("" = the theme's own; unknown ids are
## ignored).
func set_chain_skin(id: String) -> void:
	if (not id.is_empty() and not ChainSkin.exists(id)) or id == chain_skin_id:
		return
	chain_skin_id = id
	save_profile()
	changed.emit()


## The lock break effect for the chains worn now.
func lock_choice() -> String:
	return premium_lock_id if premium_worn else lock_break_id


## Chooses the lock break effect for the chains worn now ("" = the usual, or
## a premium skin's own; unknown ids are ignored).
func set_lock_break(id: String) -> void:
	if (not id.is_empty() and not LockBreak.exists(id)) or id == lock_choice():
		return
	if premium_worn:
		premium_lock_id = id
	else:
		lock_break_id = id
	save_profile()
	changed.emit()


## Chooses the name plate ("" = none; unknown ids are ignored).
func set_plate(id: String) -> void:
	if (not id.is_empty() and not NamePlate.exists(id)) or id == plate_id:
		return
	plate_id = id
	save_profile()
	changed.emit()


## Chooses the country ("" = no flag; unknown codes are ignored). On the
## leaderboard it is kept until the week's results (see [method country_locked]).
func set_country(code: String) -> void:
	if not CountryCatalog.exists(code) or code == country or country_locked():
		return
	country = code
	if on_leaderboard.call() and not country.is_empty():
		country_week = LeaderboardWeek.index_of(clock.call())
	save_profile()
	changed.emit()


## On the leaderboard with a country: it stays until this week's results.
func country_locked() -> bool:
	return on_leaderboard.call() and not country.is_empty() and country_week >= LeaderboardWeek.index_of(clock.call())


## Joining the leaderboard keeps the country for this week.
func lock_country() -> void:
	if country.is_empty():
		return
	country_week = LeaderboardWeek.index_of(clock.call())
	save_profile()


## How long until the country can change: "3d 14h left".
func country_unlock_text() -> String:
	return LeaderboardWeek.left_text(clock.call())
