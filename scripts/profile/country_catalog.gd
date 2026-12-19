class_name CountryCatalog
extends RefCounted
## Country flags for the player's profile (and later the leaderboard): 249
## countries, flags from the open "flag-icons" set (MIT, see
## assets/flags/LICENSE_flag-icons.txt), stored as small round-cropped PNGs.

const NONE := ""
const LIST_PATH := "res://assets/flags/countries.json"

static var _countries: Array[Dictionary] = []


## Every country, by name: {"code": "pk", "name": "Pakistan"}.
static func all() -> Array[Dictionary]:
	if _countries.is_empty():
		var rows: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIST_PATH))
		if rows is Array:
			for row: Variant in rows:
				if row is Dictionary:
					_countries.append({"code": String(row["code"]), "name": String(row["name"])})
	return _countries


static func exists(code: String) -> bool:
	return code == NONE or all().any(func(row: Dictionary) -> bool: return row["code"] == code)


static func name_of(code: String) -> String:
	for row: Dictionary in all():
		if row["code"] == code:
			return row["name"]
	return ""


## The flag's picture, "" when there is none.
static func flag_path(code: String) -> String:
	if code == NONE:
		return ""
	var path := "res://assets/flags/%s.png" % code
	return path if ResourceLoader.exists(path) else ""


static func flag(code: String) -> Texture2D:
	var path := flag_path(code)
	return load(path) if not path.is_empty() else null


## Countries whose name contains [param text] (any case); all for "".
static func search(text: String) -> Array[Dictionary]:
	var wanted := text.strip_edges().to_lower()
	if wanted.is_empty():
		return all()
	return all().filter(func(row: Dictionary) -> bool: return String(row["name"]).to_lower().contains(wanted))
