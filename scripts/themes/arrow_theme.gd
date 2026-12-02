class_name ArrowTheme
extends RefCounted
## Arrow colour themes, unlocked by total points (5 per level). A theme
## colours free arrows, and gives locked arrows their own metal (steel,
## bronze, copper...) that always stands apart from its free ones.

const DEFAULT_ID := "gold"

## TEMPORARY, for testing: every theme is open regardless of points.
## TODO before release: set this to false so themes unlock by points again.
static var unlock_all := true

## id, name, points needed, then the light / mid / dark stops. Optional:
## "icon" (the gem picture shown in Settings; Gold shows its own arrow),
## "rim" (edge colour, default: the dark stop darkened) and "skin"
## ("metal", or "ice": see-through frosted ice). "lock": the light / mid /
## dark stops of its locked arrows, chosen to stand apart from its free ones. "idle": how its arrows
## come alive on the board now and then (each theme moves its own way).
const THEMES: Array[Dictionary] = [
	{"id": "gold", "lock": [Color("E6EBF2"), Color("8C97AB"), Color("4E5666")], "idle": "shine", "name": "Gold", "points": 0, "colors": [Color("FFF0BF"), Color("E8B04A"), Color("9C6B1C")]},
	{"id": "emerald", "lock": [Color("F2DDB8"), Color("A9825A"), Color("54391F")], "idle": "twinkle", "name": "Emerald", "points": 500, "icon": "res://assets/icons/themes/emerald.png", "colors": [Color("DFFFE6"), Color("4CB866"), Color("1F6B34")]},
	{"id": "sapphire", "lock": [Color("F8D5C0"), Color("C27A52"), Color("66351C")], "idle": "starlight", "name": "Sapphire", "points": 1200, "icon": "res://assets/icons/themes/sapphire.png", "colors": [Color("D8E6FF"), Color("4F7FE0"), Color("1F3A80")]},
	{"id": "ruby", "lock": [Color("C6CAD2"), Color("5C626D"), Color("23262C")], "idle": "heartbeat", "name": "Ruby", "points": 5000, "icon": "res://assets/icons/themes/ruby.png", "colors": [Color("FFD9DC"), Color("E0485A"), Color("7A1626")]},
	{"id": "onyx", "lock": [Color("FFFFFF"), Color("C3C9D3"), Color("767E8C")], "idle": "rim_spark", "name": "Black", "points": 15000, "icon": "res://assets/icons/themes/onyx.png", "rim": Color("C9973A"), "colors": [Color("C9CED9"), Color("3A3F4B"), Color("101216")]},
	{"id": "snowflake", "lock": [Color("AEBCD3"), Color("44587C"), Color("17223A")], "idle": "frost", "name": "Snowflake", "points": 30000, "icon": "res://assets/icons/themes/snowflake.png", "skin": "ice", "colors": [Color("F2FCFF"), Color("A6DDF5"), Color("4C9CC6")]},
]


static func find(id: String) -> Dictionary:
	for theme: Dictionary in THEMES:
		if theme["id"] == id:
			return theme
	return THEMES[0]


static func is_unlocked(id: String, points: int) -> bool:
	if unlock_all:
		return find(id)["id"] == id
	return points >= int(find(id)["points"]) and find(id)["id"] == id


## The theme to use: the chosen one if it exists and is unlocked, else Gold
## (e.g. after Reset progress).
static func resolve(id: String, points: int) -> Dictionary:
	return find(id) if is_unlocked(id, points) else THEMES[0]


static func colors_of(theme: Dictionary) -> PackedColorArray:
	return PackedColorArray(theme["colors"])


## The next theme still locked at [param points], or {} when all are open.
static func next_locked(points: int) -> Dictionary:
	if unlock_all:
		return {}
	for theme: Dictionary in THEMES:
		if points < int(theme["points"]):
			return theme
	return {}


## "metal" or "ice".
static func skin_of(theme: Dictionary) -> String:
	return String(theme.get("skin", "metal"))


## The edge colour, or transparent for the default (the dark stop darkened).
static func rim_of(theme: Dictionary) -> Color:
	return theme.get("rim", Color.TRANSPARENT)


## The living animation its arrows play on the board.
static func idle_of(theme: Dictionary) -> String:
	return String(theme.get("idle", "shine"))


## Themes earned by going from [param before] to [param after] points (a
## level's first clear), in order. Gold (free) is never "earned".
static func newly_earned(before: int, after: int) -> Array[Dictionary]:
	var earned: Array[Dictionary] = []
	for theme: Dictionary in THEMES:
		var cost := int(theme["points"])
		if cost > 0 and cost > before and cost <= after:
			earned.append(theme)
	return earned


## The metal of this theme's locked arrows.
static func lock_of(theme: Dictionary) -> PackedColorArray:
	return PackedColorArray(theme.get("lock", THEMES[0]["lock"]))
