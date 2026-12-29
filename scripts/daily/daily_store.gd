class_name DailyStore
extends RefCounted
## Daily challenge results, saved offline in user://daily.cfg: the fewest
## wrong taps for each solved day, the best streak ever, and the Streak
## Freezes: how many are held (one to start, up to three) and the missed days they froze.
## The current streak is worked out from the solved and frozen days.

const DEFAULT_PATH := "user://daily.cfg"
const SECTION := "daily"
const KEY_VERSION := "version"
const FORMAT_VERSION := 1
const WEEK_LETTERS: Array[String] = ["S", "M", "T", "W", "T", "F", "S"]
## Streak Freezes a player can hold at once.
const MAX_FREEZES := 3
## Every new player starts with one Streak Freeze.
const STARTING_FREEZES := 1
## A Streak Treasure opens every this many days in a row.
const TREASURE_DAYS := 20
## A freeze is offered only to save a streak at least this long.
const FREEZE_MIN_STREAK := 7
## The states of a day in the week calendar.
const DAY_LIT := "lit"
const DAY_TODAY := "today"
const DAY_MISSED := "missed"
const DAY_UPCOMING := "upcoming"
const DAY_FROZEN := "frozen"

var path: String

var _results: Dictionary[String, int] = {}
var _best_streak: int = 0
var _freezes: int = STARTING_FREEZES
## Missed days kept by a Streak Freeze.
var _frozen: Dictionary[String, bool] = {}
## Missed days the player chose not to save ("Let my streak reset").
var _declined: Dictionary[String, bool] = {}
## Days whose Streak Treasure was opened.
var _claimed: Dictionary[String, bool] = {}
## True once the player has seen what a Streak Freeze is.
var _freeze_seen := false
## Whether the day-100 Sovereign Crown moment has been shown.
var _crown_shown := false


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path


func load_results() -> void:
	_results.clear()
	_best_streak = 0
	_freezes = STARTING_FREEZES
	_frozen.clear()
	_declined.clear()
	_claimed.clear()
	_freeze_seen = false
	_crown_shown = false
	if not FileAccess.file_exists(path):
		return
	var file := ConfigFile.new()
	var result := file.load(path)
	if result != OK:
		push_warning("DailyStore: could not read %s (%s); starting fresh." % [path, error_string(result)])
		return
	var saved: Variant = file.get_value(SECTION, "results", {})
	if saved is Dictionary:
		for key: Variant in saved:
			if key is String and DailyDate.is_valid(key) and saved[key] is int:
				_results[key] = maxi(saved[key], 0)
	var best: Variant = file.get_value(SECTION, "best_streak", 0)
	_best_streak = maxi(best, 0) if best is int else 0
	var held: Variant = file.get_value(SECTION, "freezes", STARTING_FREEZES)
	_freezes = clampi(held, 0, MAX_FREEZES) if held is int else STARTING_FREEZES
	var frozen: Variant = file.get_value(SECTION, "frozen", [])
	if frozen is Array:
		for key: Variant in frozen:
			if key is String and DailyDate.is_valid(key):
				_frozen[key] = true
	_load_days(file, "declined", _declined)
	_load_days(file, "claimed", _claimed)
	_freeze_seen = file.get_value(SECTION, "freeze_seen", false) == true
	_crown_shown = file.get_value(SECTION, "crown_shown", false) == true


func _load_days(file: ConfigFile, key: String, into: Dictionary[String, bool]) -> void:
	var days: Variant = file.get_value(SECTION, key, [])
	if days is Array:
		for day: Variant in days:
			if day is String and DailyDate.is_valid(day):
				into[day] = true


func save_results() -> bool:
	var file := ConfigFile.new()
	file.set_value(SECTION, KEY_VERSION, FORMAT_VERSION)
	var plain: Dictionary = {}
	for key: String in _results:
		plain[key] = _results[key]
	file.set_value(SECTION, "results", plain)
	file.set_value(SECTION, "best_streak", _best_streak)
	file.set_value(SECTION, "freezes", _freezes)
	file.set_value(SECTION, "frozen", _frozen.keys())
	file.set_value(SECTION, "declined", _declined.keys())
	file.set_value(SECTION, "claimed", _claimed.keys())
	file.set_value(SECTION, "freeze_seen", _freeze_seen)
	file.set_value(SECTION, "crown_shown", _crown_shown)
	var result := file.save(path)
	if result != OK:
		push_warning("DailyStore: could not save %s (%s)." % [path, error_string(result)])
		return false
	return true


## Records a solve; keeps the fewest wrong taps if the day is replayed.
func record_solve(date_key: String, wrong_taps: int) -> void:
	var first := not _results.has(date_key)
	_results[date_key] = mini(_results.get(date_key, wrong_taps), maxi(wrong_taps, 0))
	_best_streak = maxi(_best_streak, current_streak(date_key))
	save_results()
	if first:
		Analytics.event("daily_solve", {"streak": current_streak(date_key), "wrong_moves": maxi(wrong_taps, 0)})
		Analytics.set_property("daily_streak", str(current_streak(date_key)))


func is_solved(date_key: String) -> bool:
	return _results.has(date_key)


## Fewest wrong taps for the day, or -1 if not solved.
func get_wrong_taps(date_key: String) -> int:
	return _results.get(date_key, -1)


## Consecutive solved days ending today, or ending yesterday if today is not
## solved yet (the streak is still alive until midnight). A frozen day keeps
## the chain unbroken but does not add to it.
func current_streak(today_key: String) -> int:
	var day := DailyDate.to_day_number(today_key)
	if not is_solved(today_key):
		day -= 1
	return _streak_ending(day)


func _streak_ending(day: int) -> int:
	var streak := 0
	while true:
		var key := DailyDate.from_day_number(day)
		if is_solved(key):
			streak += 1
		elif not is_frozen(key):
			break
		day -= 1
	return streak


func is_frozen(date_key: String) -> bool:
	return _frozen.has(date_key)


## Streak Freezes held now (0 to MAX_FREEZES).
func freezes() -> int:
	return _freezes


## Adds a Streak Freeze; false when already holding the most.
func add_freeze() -> bool:
	if _freezes >= MAX_FREEZES:
		return false
	_freezes += 1
	save_results()
	return true


## The missed day a Streak Freeze could save today, or "": yesterday was
## missed (not solved, not frozen) and the streak before it was at least
## FREEZE_MIN_STREAK days. Only one missed day can be saved.
func freeze_day(today_key: String) -> String:
	var yesterday := DailyDate.add_days(today_key, -1)
	if is_solved(yesterday) or is_frozen(yesterday) or _declined.has(yesterday):
		return ""
	if _streak_ending(DailyDate.to_day_number(yesterday) - 1) < FREEZE_MIN_STREAK:
		return ""
	return yesterday


## The streak a freeze on [param missed_key] would keep.
func streak_before(missed_key: String) -> int:
	return _streak_ending(DailyDate.to_day_number(missed_key) - 1)


## Spends a Streak Freeze on [param missed_key]. The player is always asked
## first; this never runs on its own.
func use_freeze(missed_key: String) -> bool:
	if _freezes <= 0 or is_solved(missed_key) or is_frozen(missed_key):
		return false
	_freezes -= 1
	_frozen[missed_key] = true
	save_results()
	Analytics.event("streak_freeze_used", {"streak": streak_before(missed_key), "left": _freezes})
	return true


## The player chose to let the streak reset rather than save
## [param missed_key]; it is not offered again.
func decline_freeze(missed_key: String) -> void:
	_declined[missed_key] = true
	save_results()
	Analytics.event("streak_lost", {"streak": streak_before(missed_key)})


## True when today's solve completed a 20-day run whose treasure is still
## closed.
func treasure_ready(today_key: String) -> bool:
	return is_solved(today_key) and treasure_day(today_key) == TREASURE_DAYS and not _claimed.has(today_key)


## Opens today's Streak Treasure: one Streak Freeze (unless already holding
## the most). Returns whether a freeze was added. The caller adds the hints.
func claim_treasure(today_key: String) -> bool:
	if not treasure_ready(today_key):
		return false
	_claimed[today_key] = true
	var added := _freezes < MAX_FREEZES
	if added:
		_freezes += 1
	save_results()
	Analytics.event("daily_treasure", {"freeze": added})
	return added


## The streak at which the next treasure opens (40 after the first, ...).
func next_treasure_at(today_key: String) -> int:
	var streak := current_streak(today_key)
	return (streak / TREASURE_DAYS + 1) * TREASURE_DAYS


## Whether the "what is a Streak Freeze" card has been shown.
func freeze_seen() -> bool:
	return _freeze_seen


func mark_freeze_seen() -> void:
	_freeze_seen = true
	save_results()


## The day of the run toward the free Sovereign Crown (0 to
## ShopStore.CROWN_STREAK): the current streak, today's solve counting once
## made.
func crown_day(today_key: String) -> int:
	return mini(current_streak(today_key), ShopStore.CROWN_STREAK)


## True once a ShopStore.CROWN_STREAK-day streak has won the Sovereign Crown
## and its moment has not been shown yet.
func crown_ready() -> bool:
	return _best_streak >= ShopStore.CROWN_STREAK and not _crown_shown


func mark_crown_shown() -> void:
	_crown_shown = true
	save_results()
	Analytics.event("crown_earned", {"best_streak": _best_streak})


## The day of the current run toward the next Streak Treasure (0 to 20):
## today's solve counts once it is made; a full 20 shows until tomorrow.
func treasure_day(today_key: String) -> int:
	var streak := current_streak(today_key)
	var day := streak % TREASURE_DAYS
	if day == 0 and streak > 0 and is_solved(today_key):
		return TREASURE_DAYS
	return day


func best_streak() -> int:
	return _best_streak


## The seven days ending today: {key, letter, solved, is_today}.
func week(today_key: String) -> Array[Dictionary]:
	var days: Array[Dictionary] = []
	for offset: int in range(-6, 1):
		var key := DailyDate.add_days(today_key, offset)
		days.append({"key": key, "letter": WEEK_LETTERS[DailyDate.weekday(key)], "solved": is_solved(key), "is_today": offset == 0})
	return days


## The calendar week (Sunday to Saturday) holding today, each day as
## {key, letter, date, state} with state one of the DAY_ constants.
func calendar_week(today_key: String) -> Array[Dictionary]:
	var days: Array[Dictionary] = []
	var start := DailyDate.add_days(today_key, -DailyDate.weekday(today_key))
	for offset: int in 7:
		var key := DailyDate.add_days(start, offset)
		var state := DAY_UPCOMING
		if is_solved(key):
			state = DAY_LIT
		elif key == today_key:
			state = DAY_TODAY
		elif is_frozen(key):
			state = DAY_FROZEN
		elif key < today_key:
			state = DAY_MISSED
		days.append({"key": key, "letter": WEEK_LETTERS[offset], "date": key.get_slice("-", 2).to_int(), "state": state})
	return days


func reset() -> void:
	_results.clear()
	_best_streak = 0
	_freezes = STARTING_FREEZES
	_frozen.clear()
	_declined.clear()
	_claimed.clear()
	_freeze_seen = false
	_crown_shown = false
	save_results()
