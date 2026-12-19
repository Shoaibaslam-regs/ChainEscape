class_name LeaderboardWeek
extends RefCounted
## The leaderboard's week: it starts on Monday at 00:00 UTC, the same moment
## for every player.

const SECONDS := 604800
## 1970-01-05, the first Monday of the clock's count.
const FIRST_MONDAY := 345600


static func now() -> int:
	return int(Time.get_unix_time_from_system())


## Which week [param unix] is in (counted from the first Monday).
static func index_of(unix: int) -> int:
	return floori(float(unix - FIRST_MONDAY) / SECONDS)


static func seconds_left(unix: int) -> int:
	return SECONDS - posmod(unix - FIRST_MONDAY, SECONDS)


## "3d 14h left", "5h 12m left", "8m left".
static func left_text(unix: int) -> String:
	var left := seconds_left(unix)
	var days := left / 86400
	var hours := left % 86400 / 3600
	var minutes := left % 3600 / 60
	if days > 0:
		return "%dd %dh left" % [days, hours]
	if hours > 0:
		return "%dh %dm left" % [hours, minutes]
	return "%dm left" % maxi(minutes, 1)


## The number people know a week by (1 to 53).
static func number(week: int) -> int:
	# The week belongs to the year its Thursday is in.
	var thursday := FIRST_MONDAY + week * SECONDS + 3 * 86400
	var year: int = Time.get_date_dict_from_unix_time(thursday)["year"]
	var new_year := int(Time.get_unix_time_from_datetime_dict({"year": year, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": 0}))
	return (thursday - new_year) / SECONDS + 1
