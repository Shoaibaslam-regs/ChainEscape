class_name LeaderboardSource
extends RefCounted
## Where the leaderboard's players come from. The screens only know this
## class: DemoLeaderboard answers now, and the online one (Firebase) will
## answer the same way later.
##
## A player ("me" too) is a Dictionary: id, name, country, avatar, frame,
## plate, points (on this board), all_points, level, streak, prizes,
## prizes_total.
## A board is {"scope", "period", "country", "total" (players), "players"
## (the top ones in order, each also with "rank" and "move", places climbed
## or lost; the player's own has "me": true), "rank" (the player's, 0 with
## no points yet), "percent", "next_rank" and "next_points" (0 at the top)}.

signal loaded(board: Dictionary)
signal failed

const GLOBAL := "global"
const COUNTRY := "country"
const WEEK := "week"
const ALL_TIME := "all_time"
const LAST_WEEK := "last_week"


## Asks for a board; [signal loaded] or [signal failed] answers.
func request(_scope: String, _period: String, _me: Dictionary) -> void:
	failed.emit()


static func key(scope: String, period: String) -> String:
	return "%s/%s" % [scope, period]


## 1240 -> "1,240".
static func commas(number: int) -> String:
	var digits := str(absi(number))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(-3)
	return ("-" if number < 0 else "") + digits + out


## A rank for a small badge: "#312", "#1.2K", "#48K".
static func short_rank(rank: int) -> String:
	if rank < 1000:
		return "#%d" % rank
	if rank < 10000:
		return "#%.1fK" % (floorf(rank / 100.0) / 10.0)
	return "#%dK" % (rank / 1000)
