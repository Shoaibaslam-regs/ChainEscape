class_name LeaderboardStore
extends RefCounted
## What this phone remembers for the leaderboard: whether the player joined,
## the points they had when the week began (this week's points are the ones
## earned since), the week just finished that they have not seen the results
## of, and the rank they last saw on each board (for "up 36").

const DEFAULT_PATH := "user://leaderboard.cfg"
const SECTION := "leaderboard"
const FORMAT_VERSION := 1

var path: String
var joined := false

var _week := -1
## Total points when this week began, and when last told.
var _base := 0
var _total := 0
## {"week", "points"} of a finished week, {} when there is nothing to show.
var _results: Dictionary = {}
## The world place of the last finished week shown (0: none yet).
var _last_rank := 0
var _seen: Dictionary = {}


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
	file.set_value(SECTION, "seen", _seen)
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
		_seen.clear()
		_week = week
		_base = mini(_total, total)
	_total = total
	# Progress was reset.
	_base = mini(_base, total)
	if before != [_week, _base, _total]:
		save_board()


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


func results_seen(rank: int) -> void:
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
	_last_rank = 0
	_seen.clear()
	save_board()
