class_name ProgressStore
extends RefCounted
## Local, offline save of the player's progress through the endless level
## sequence. Levels unlock strictly in order, so the only thing to remember
## is the highest level completed.
##
## Stored as a small ConfigFile in user://. A missing or unreadable file
## simply means "no progress yet".

const DEFAULT_PATH := "user://progress.cfg"
const SECTION := "progress"
const KEY_VERSION := "version"
const KEY_HIGHEST_COMPLETED := "highest_completed_level"
## Version 1 stored a list of completed level ids ("level_01", ...).
const LEGACY_KEY_COMPLETED_IDS := "completed_levels"
const LEGACY_ID_PREFIX := "level_"
## Bump when the format changes, and migrate older versions in load_progress.
const FORMAT_VERSION := 2
## Points for clearing a level for the first time (replays add nothing).
## Total points will also be the score for the future online ranking.
const POINTS_PER_LEVEL := 5
const KEY_STARS := "stars"
## Twists whose explanation the player has seen.
const KEY_SEEN_TWISTS := "seen_twists"
## Before this was saved, each twist was explained only on its debut level;
## these were the debut levels then. A save without the list counts a twist
## as seen if the player passed its old debut. (The special arrows are not
## here: nobody has seen them yet.)
const LEGACY_TWIST_DEBUTS: Dictionary[String, int] = {
	LevelData.TWIST_DOUBLE_LOCKS: 27,
	LevelData.TWIST_WALLS: 49,
	LevelData.TWIST_LONG_CHAINS: 72,
	LevelData.TWIST_HIDDEN_LINKS: 96,
	LevelData.TWIST_BLACK_HOLES: 121,
	LevelData.TWIST_MIRRORS: 147,
}
const MAX_STARS := 3
## Vault chests: the prizes found (ids, in order) and chests that held points.
const KEY_VAULT_PRIZES := "vault_prizes"
const KEY_VAULT_POINT_CHESTS := "vault_point_chests"
const KEY_VAULT_HINT_CHESTS := "vault_hint_chests"
## Vault prizes won but not yet seen where they are used (the gift badges).
const KEY_VAULT_NEW := "vault_new"
const KEY_SHOP_NEW := "shop_new"
## Prizes a gift badge leads to: on the Profile path (Customize, or the
## title on Profile itself) and in Settings (the TRAIL, CHAINS, LOCKS tabs).
## Board backgrounds, hints and points have nowhere to be seen.
const NEW_ON_PROFILE: Array[String] = [VaultTrack.KIND_TITLE, VaultTrack.KIND_FRAME, VaultTrack.KIND_PLATE]
const NEW_IN_SETTINGS: Array[String] = [VaultTrack.KIND_TRAIL, VaultTrack.KIND_SKIN, VaultTrack.KIND_BREAK, VaultTrack.KIND_THEME]

var path: String

var _highest_completed_level: int = 0
## Best stars earned per level number.
var _stars: Dictionary[int, int] = {}
var _seen_twists: Dictionary[String, bool] = {}
var _vault_prizes := PackedStringArray()
var _vault_point_chests: int = 0
## Chests of free hints opened (the hints themselves go to the HintStore).
var _vault_hint_chests: int = 0
var _vault_new := PackedStringArray()
## Bought in the Shop and not yet seen: item id -> its kind (VaultTrack KIND_*).
var _shop_new: Dictionary = {}


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path


func load_progress() -> void:
	_highest_completed_level = 0
	_stars.clear()
	_seen_twists.clear()
	_vault_prizes = PackedStringArray()
	_vault_point_chests = 0
	_vault_hint_chests = 0
	_vault_new = PackedStringArray()
	if not FileAccess.file_exists(path):
		return
	var file := ConfigFile.new()
	var result := file.load(path)
	if result != OK:
		push_warning("ProgressStore: could not read %s (%s); starting fresh." % [path, error_string(result)])
		return
	var version: Variant = file.get_value(SECTION, KEY_VERSION, 1)
	if version is int and version >= 2:
		_highest_completed_level = _read_highest_completed(file)
		_read_stars(file)
		_read_seen_twists(file)
		_read_vault(file)
	else:
		_highest_completed_level = _migrate_from_completed_ids(file)
		save_progress()


func save_progress() -> bool:
	var file := ConfigFile.new()
	file.set_value(SECTION, KEY_VERSION, FORMAT_VERSION)
	file.set_value(SECTION, KEY_HIGHEST_COMPLETED, _highest_completed_level)
	var stars: Dictionary = {}
	for level: int in _stars:
		stars[level] = _stars[level]
	file.set_value(SECTION, KEY_STARS, stars)
	file.set_value(SECTION, KEY_SEEN_TWISTS, PackedStringArray(_seen_twists.keys()))
	file.set_value(SECTION, KEY_VAULT_PRIZES, _vault_prizes)
	file.set_value(SECTION, KEY_VAULT_POINT_CHESTS, _vault_point_chests)
	file.set_value(SECTION, KEY_VAULT_HINT_CHESTS, _vault_hint_chests)
	file.set_value(SECTION, KEY_VAULT_NEW, _vault_new)
	file.set_value(SECTION, KEY_SHOP_NEW, _shop_new)
	var result := file.save(path)
	if result != OK:
		push_warning("ProgressStore: could not save %s (%s)." % [path, error_string(result)])
		return false
	return true


func get_highest_completed_level() -> int:
	return _highest_completed_level


## The level "Play" should open: the one after the highest completed.
## Stars for a clear with [param wrong_taps] wrong moves: 3, 2, then 1.
static func stars_for(wrong_taps: int) -> int:
	return clampi(MAX_STARS - wrong_taps, 1, MAX_STARS)


## Keeps the best stars for the level. Returns true if it was a new best.
func record_stars(level_number: int, stars: int) -> bool:
	stars = clampi(stars, 1, MAX_STARS)
	if stars <= _stars.get(level_number, 0):
		return false
	_stars[level_number] = stars
	save_progress()
	return true


func get_stars(level_number: int) -> int:
	return _stars.get(level_number, 0)


func total_stars() -> int:
	var total := 0
	for stars: int in _stars.values():
		total += stars
	return total


## 5 per level cleared, plus the bonus points found in Vault chests.
func get_points() -> int:
	return _highest_completed_level * POINTS_PER_LEVEL + VaultTrack.bonus_points(_vault_prizes, _vault_point_chests)


## Vault challenges cleared (= Vault chests earned).
func get_vaults_cleared() -> int:
	return VaultTrack.vaults_up_to(_highest_completed_level)


func get_chests_opened() -> int:
	return _vault_prizes.size() + _vault_point_chests + _vault_hint_chests


## Chests earned but not opened yet.
func get_chests_to_open() -> int:
	return maxi(get_vaults_cleared() - get_chests_opened(), 0)


## The Vault prizes found so far (ids, in the order found).
func get_vault_prizes() -> PackedStringArray:
	return _vault_prizes


func owns_vault_prize(id: String) -> bool:
	return VaultTrack.unlock_all or _vault_prizes.has(id)


## Opens the next chest: a random prize (VaultTrack.pick with [param roll],
## 0..1; random if negative), saved at once. {} if no chest is waiting.
func open_vault_chest(roll: float = -1.0) -> Dictionary:
	if get_chests_to_open() <= 0:
		return {}
	var entry := VaultTrack.pick(_vault_prizes, randf() if roll < 0.0 else roll)
	# Hints (older saves) and coins-and-diamonds chests: counted, not kept.
	if entry["kind"] == VaultTrack.KIND_HINTS or entry["kind"] == VaultTrack.KIND_WALLET:
		_vault_hint_chests += 1
	elif entry["kind"] == VaultTrack.KIND_POINTS:
		_vault_point_chests += 1
	else:
		_vault_prizes.append(String(entry["id"]))
		if String(entry["kind"]) in NEW_ON_PROFILE or String(entry["kind"]) in NEW_IN_SETTINGS:
			_vault_new.append(String(entry["id"]))
	save_progress()
	return entry


## Whether prize [param id] was won (or bought) and not yet seen (a gift
## badge on it).
func is_new_prize(id: String) -> bool:
	return _vault_new.has(id) or _shop_new.has(id)


## Item [param id] of [param kind] was just bought in the Shop: new, its
## gift badges show the way to it (saved at once).
func mark_bought_new(id: String, kind: String) -> void:
	if id.is_empty() or _shop_new.get(id, "") == kind:
		return
	_shop_new[id] = kind
	save_progress()


## How many new prizes there are of [param kinds] (VaultTrack KIND_*).
func new_prize_count(kinds: Array) -> int:
	var count := 0
	for id: String in _vault_new:
		if String(VaultTrack.prize(id).get("kind", "")) in kinds:
			count += 1
	for id: String in _shop_new:
		if String(_shop_new[id]) in kinds:
			count += 1
	return count


## Prize [param id] has been seen: its gift badges go (saved at once).
func mark_prize_seen(id: String) -> void:
	if _vault_new.has(id):
		_vault_new.remove_at(_vault_new.find(id))
		save_progress()
	if _shop_new.has(id):
		_shop_new.erase(id)
		save_progress()


## Every new prize of [param kind] has been seen (titles: Profile shows them).
func mark_kind_seen(kind: String) -> void:
	var kept := PackedStringArray()
	for id: String in _vault_new:
		if String(VaultTrack.prize(id).get("kind", "")) != kind:
			kept.append(id)
	var shop_kept := {}
	for id: String in _shop_new:
		if String(_shop_new[id]) != kind:
			shop_kept[id] = _shop_new[id]
	if kept.size() != _vault_new.size() or shop_kept.size() != _shop_new.size():
		_vault_new = kept
		_shop_new = shop_kept
		save_progress()


func get_next_level_number() -> int:
	return _highest_completed_level + 1


func is_unlocked(level_number: int) -> bool:
	return level_number >= 1 and level_number <= get_next_level_number()


## Records a completed level and saves if it raises the player's progress.
## Replaying an earlier level changes nothing.
func record_level_completed(level_number: int) -> void:
	if level_number <= _highest_completed_level:
		return
	_highest_completed_level = level_number
	save_progress()


## Forgets all progress (Settings > Reset progress) and saves.
func has_seen_twist(twist: String) -> bool:
	return _seen_twists.has(twist)


## The twists the player has met, in LevelSequence.TWIST_ORDER.
func get_known_twists() -> Array[String]:
	var known: Array[String] = []
	for twist: String in LevelSequence.TWIST_ORDER:
		if _seen_twists.has(twist):
			known.append(twist)
	return known


## Remembers that these twists have been explained (saves if anything is new).
func mark_twists_seen(twists: PackedStringArray) -> void:
	var changed := false
	for twist: String in twists:
		if not _seen_twists.has(twist):
			_seen_twists[twist] = true
			changed = true
	if changed:
		save_progress()


func _read_seen_twists(file: ConfigFile) -> void:
	if file.has_section_key(SECTION, KEY_SEEN_TWISTS):
		var saved: Variant = file.get_value(SECTION, KEY_SEEN_TWISTS)
		if saved is PackedStringArray or saved is Array:
			for twist: Variant in saved:
				if twist is String:
					_seen_twists[twist] = true
		return
	for twist: String in LEGACY_TWIST_DEBUTS:
		if _highest_completed_level >= LEGACY_TWIST_DEBUTS[twist]:
			_seen_twists[twist] = true


func reset() -> void:
	_highest_completed_level = 0
	_stars.clear()
	_seen_twists.clear()
	_vault_prizes = PackedStringArray()
	_vault_point_chests = 0
	_vault_hint_chests = 0
	_vault_new = PackedStringArray()
	_shop_new = {}
	save_progress()


func _read_vault(file: ConfigFile) -> void:
	var saved: Variant = file.get_value(SECTION, KEY_VAULT_PRIZES, PackedStringArray())
	if saved is PackedStringArray or saved is Array:
		for id: Variant in saved:
			if id is String and not VaultTrack.prize(id).is_empty() and not _vault_prizes.has(id):
				_vault_prizes.append(id)
	var points: Variant = file.get_value(SECTION, KEY_VAULT_POINT_CHESTS, 0)
	if points is int and points > 0:
		_vault_point_chests = points
	var hints: Variant = file.get_value(SECTION, KEY_VAULT_HINT_CHESTS, 0)
	if hints is int and hints > 0:
		_vault_hint_chests = hints
	var unseen: Variant = file.get_value(SECTION, KEY_VAULT_NEW, PackedStringArray())
	if unseen is PackedStringArray or unseen is Array:
		for id: Variant in unseen:
			if id is String and _vault_prizes.has(id) and not _vault_new.has(id):
				_vault_new.append(id)
	var bought: Variant = file.get_value(SECTION, KEY_SHOP_NEW, {})
	if bought is Dictionary:
		for id: Variant in bought:
			if id is String and bought[id] is String:
				_shop_new[id] = bought[id]


func _read_stars(file: ConfigFile) -> void:
	var saved: Variant = file.get_value(SECTION, KEY_STARS, {})
	if not saved is Dictionary:
		return
	for level: Variant in saved:
		var value: Variant = saved[level]
		if level is int and level > 0 and value is int:
			_stars[level] = clampi(value, 1, MAX_STARS)


func _read_highest_completed(file: ConfigFile) -> int:
	var value: Variant = file.get_value(SECTION, KEY_HIGHEST_COMPLETED, 0)
	if not value is int or value < 0:
		push_warning("ProgressStore: invalid progress value in %s; starting fresh." % path)
		return 0
	return value


## Version 1 saves listed ids "level_01", "level_02", ... Progress is the
## longest unbroken run from level 1, matching the in-order unlock rule.
func _migrate_from_completed_ids(file: ConfigFile) -> int:
	var completed: Variant = file.get_value(SECTION, LEGACY_KEY_COMPLETED_IDS, PackedStringArray())
	if not completed is PackedStringArray:
		push_warning("ProgressStore: unexpected data in %s; starting fresh." % path)
		return 0
	var completed_numbers: Dictionary[int, bool] = {}
	for level_id: String in completed:
		var number_text := level_id.trim_prefix(LEGACY_ID_PREFIX)
		if level_id.begins_with(LEGACY_ID_PREFIX) and number_text.is_valid_int():
			completed_numbers[number_text.to_int()] = true
	var highest := 0
	while completed_numbers.has(highest + 1):
		highest += 1
	return highest
