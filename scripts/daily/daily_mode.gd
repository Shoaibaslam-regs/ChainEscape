class_name DailyMode
extends ChallengeMode
## The Daily challenge for one date.

var date_key: String
var store: DailyStore


func _init(p_date_key: String, p_store: DailyStore) -> void:
	date_key = p_date_key
	store = p_store


func title() -> String:
	return "DAILY"


func overline() -> String:
	return "DAILY CHALLENGE · %s" % DailyDate.short_label(date_key)


func pause_title() -> String:
	return "Daily · %s" % DailyDate.short_label(date_key)


func missing_message() -> String:
	return "Today's puzzle is not available."


func record_solve(wrong_taps: int) -> void:
	if store != null:
		store.record_solve(date_key, wrong_taps)


func result_title() -> String:
	return "DAILY SOLVED"


func result_caption(wrong_taps: int) -> String:
	return "%s · %s" % [DailyDate.long_label(date_key), ChallengeMode.wrong_taps_text(wrong_taps)]


func seal_text() -> String:
	var streak := store.current_streak(date_key) if store != null else 0
	return "%d-day streak" % streak if streak > 0 else ""


## Days toward the next Streak Treasure.
func treasure_progress() -> Vector2i:
	return Vector2i(store.treasure_day(date_key), DailyStore.TREASURE_DAYS) if store != null else Vector2i.ZERO


func done_label() -> String:
	return "Back to Daily"
