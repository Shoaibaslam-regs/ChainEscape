class_name LeaderboardStore
extends RefCounted
## What this phone remembers for the leaderboard: whether the player joined,
## the points they had when the week began (this week's points are the ones
## earned since), the week just finished that they have not seen the results
## of, their tier and its news of the last week, and the rank they last saw on each board (for "up 36").

const DEFAULT_PATH := "user://leaderboard.cfg"
const SECTION := "leaderboard"
const FORMAT_VERSION := 1

var path: String
var joined := false
## The player's tier this week (see Tiers).
var tier := Tiers.BRONZE
## (tier, points) -> the place in the tier's group of 100. The demo players
## decide at once; online there is none (an empty Callable): the finished
## week waits (get_pending_settle) until FirebaseLeaderboard reads the place.
var referee: Callable = DemoLeaderboard.group_rank

var _week := -1
## Total points when this week began, and when last told.
var _base := 0
var _total := 0
## {"week", "points"} of a finished week, {} when there is nothing to show.
var _results: Dictionary = {}
## The points of the last finished week shown, for its board.
var _last_points := 0
## What the last week did to the tier: {"week", "from", "to", "rank",
## "points"} (rank 0: no points), {} when there is nothing to tell.
var _tier_news: Dictionary = {}
## The world place of the last finished week shown (0: none yet).
var _last_rank := 0
var _seen: Dictionary = {}


## Pays a week's prize: told the diamonds a top-10 finish won.
var on_prize: Callable
## Online: the tier group joined this week ({"week", "group"}).
var _group: Dictionary = {}
## Online: a finished week whose tier move waits for its place:
## {"week", "earned", "from", "missed", "group"}, {} when none.
var _pending: Dictionary = {}


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path


func load_board() -> void:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	joined = file.get_value(SECTION, "joined", false) == true
	_week = _whole(file.get_value(SECTION, "week", -1), -1)
	_base = _whole(file.get_value(SECTION, "base", 0))
	_total = _whole(file.get_value(SECTION, "total", 0))
	var results: Variant = file.get_value(SECTION, "results", {})
	if results is Dictionary and results.get("week") is int and results.get("points") is int:
		_results = results
	_last_rank = _whole(file.get_value(SECTION, "last_rank", 0))
	tier = Tiers.valid(_whole(file.get_value(SECTION, "tier", Tiers.BRONZE)))
	var news: Variant = file.get_value(SECTION, "tier_news", {})
	if news is Dictionary and ["week", "from", "to", "rank", "points"].all(func(key: String) -> bool: return news.get(key) is int):
		_tier_news = news
	var group: Variant = file.get_value(SECTION, "group", {})
	if group is Dictionary and group.get("week") is int and group.get("group") is String:
		_group = group
	var pending: Variant = file.get_value(SECTION, "pending", {})
	if pending is Dictionary and ["week", "earned", "from", "missed"].all(func(key: String) -> bool: return pending.get(key) is int) and pending.get("group") is String:
		_pending = pending
	var seen: Variant = file.get_value(SECTION, "seen", {})
	if seen is Dictionary:
		for key: Variant in seen:
			if key is String and seen[key] is int:
				_seen[key] = seen[key]


static func _whole(value: Variant, fallback: int = 0) -> int:
	return value if value is int else fallback


func save_board() -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, "version", FORMAT_VERSION)
	file.set_value(SECTION, "joined", joined)
	file.set_value(SECTION, "week", _week)
	file.set_value(SECTION, "base", _base)
	file.set_value(SECTION, "total", _total)
	file.set_value(SECTION, "results", _results)
	file.set_value(SECTION, "last_rank", _last_rank)
	file.set_value(SECTION, "tier", tier)
	file.set_value(SECTION, "tier_news", _tier_news)
	file.set_value(SECTION, "seen", _seen)
	file.set_value(SECTION, "group", _group)
	file.set_value(SECTION, "pending", _pending)
	if file.save(path) != OK:
		push_warning("LeaderboardStore: could not save %s" % path)


## Tells the player's total points: a new week starts counting from what
## they had, and the finished one waits with its results.
func note_points(total: int, unix: int) -> void:
	var week := LeaderboardWeek.index_of(unix)
	var before := [_week, _base, _total]
	if _week < 0:
		# The first week counts everything earned so far.
		_week = week
		_base = 0
	elif week > _week:
		var earned := maxi(_total - _base, 0)
		_results = {"week": _week, "points": earned} if joined and earned > 0 else {}
		if joined:
			_settle_tier(week, earned)
		_seen.clear()
		_week = week
		_base = mini(_total, total)
	_total = total
	# Progress was reset.
	_base = mini(_base, total)
	if before != [_week, _base, _total]:
		save_board()


## The finished week moves the tier; every further week away from the game is
## one more without points.
func _settle_tier(week: int, earned: int) -> void:
	if not referee.is_valid():
		# Online: the place comes later (finish_settle).
		_pending = {"week": _week, "earned": earned, "from": tier, "missed": week - _week - 1, "group": group_of(_week)}
		return
	_apply_settle(_week, earned, tier, week - _week - 1, int(referee.call(tier, earned)) if earned > 0 else 0, group_of(_week))


func has_pending_settle() -> bool:
	return not _pending.is_empty()


func get_pending_settle() -> Dictionary:
	return _pending


## The waiting week's place in its group is known: the tier moves.
func finish_settle(rank: int) -> void:
	if _pending.is_empty():
		return
	var pending := _pending
	_pending = {}
	_apply_settle(int(pending["week"]), int(pending["earned"]), Tiers.valid(int(pending["from"])), int(pending["missed"]), rank if int(pending["earned"]) > 0 else 0, String(pending.get("group", "")))
	save_board()


## The tier group joined in [param week] ("" when none yet).
func group_of(week: int) -> String:
	return String(_group["group"]) if int(_group.get("week", -1)) == week else ""


func set_group(week: int, group: String) -> void:
	_group = {"week": week, "group": group}
	save_board()


## [param group]: the finished week's group (its first three show on the news).
func _apply_settle(finished: int, earned: int, from: int, missed: int, rank: int, group: String = "") -> void:
	var told := {"week": finished, "from": from, "to": Tiers.after(from, rank), "rank": rank, "points": earned, "group": group}
	var week := finished + missed + 1
	if missed > 0:
		from = int(told["to"])
		var to := Tiers.valid(from - missed)
		if to != from:
			told = {"week": week - 1, "from": from, "to": to, "rank": 0, "points": 0}
	tier = int(told["to"])
	# Bronze without points: nothing happened.
	_tier_news = told if int(told["rank"]) > 0 or int(told["from"]) != tier else {}
	_pay_prize()


func week_points() -> int:
	return maxi(_total - _base, 0)


func join() -> void:
	joined = true
	save_board()


func get_results() -> Dictionary:
	return _results


## Places climbed against the week before ([param rank] now), 0 unknown.
func climbed_since_last_week(rank: int) -> int:
	return _last_rank - rank if _last_rank > 0 and rank > 0 else 0


func get_last_week_points() -> int:
	return int(_results.get("points", _last_points))


func get_tier_news() -> Dictionary:
	return _tier_news


## The online ranking (and the test screen) tells what a week did.
func tell_tier_news(week: int, from: int, to: int, rank: int, points: int) -> void:
	tier = Tiers.valid(to)
	_tier_news = {"week": week, "from": Tiers.valid(from), "to": tier, "rank": rank, "points": points}
	_pay_prize()
	save_board()


## A top-10 finish in the tier just left: its diamonds, paid at once and
## kept on the news to show.
func _pay_prize() -> void:
	if _tier_news.is_empty():
		return
	var won := ShopStore.tier_diamonds(int(_tier_news["from"]), int(_tier_news["rank"]))
	_tier_news["diamonds"] = won
	Analytics.event("tier_result", {"from": Tiers.NAMES[int(_tier_news["from"])], "to": Tiers.NAMES[int(_tier_news["to"])], "rank": int(_tier_news["rank"]), "diamonds": won})
	Analytics.set_property("tier", Tiers.NAMES[int(_tier_news["to"])])
	if won > 0 and on_prize.is_valid():
		on_prize.call(won)


func tier_news_seen() -> void:
	_tier_news = {}
	save_board()


func results_seen(rank: int) -> void:
	_last_points = get_last_week_points()
	_results = {}
	_last_rank = rank
	save_board()


## Places climbed on [param board] since it was last looked at.
func climbed(board: String, rank: int) -> int:
	return int(_seen.get(board, rank)) - rank


## The place last seen on [param board] (0: never).
func last_seen(board: String) -> int:
	return int(_seen.get(board, 0))


func saw_rank(board: String, rank: int) -> void:
	if _seen.get(board) != rank:
		_seen[board] = rank
		save_board()


func reset() -> void:
	joined = false
	_week = -1
	_base = 0
	_total = 0
	_results = {}
	_last_points = 0
	_tier_news = {}
	tier = Tiers.BRONZE
	_last_rank = 0
	_seen.clear()
	_group = {}
	_pending = {}
	save_board()
