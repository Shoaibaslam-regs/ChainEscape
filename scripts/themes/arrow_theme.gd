class_name ArrowTheme
extends RefCounted
## Arrow colour themes, unlocked by total points (5 per level). A theme
## colours free arrows, and gives locked arrows their own metal (steel,
## bronze, copper...) that always stands apart from its free ones.

const DEFAULT_ID := "gold"

## For testing only: true opens every theme regardless of points. Keep false
## in anything players get.
static var unlock_all := false

## id, name, points needed, then the light / mid / dark stops. Optional:
## "icon" (the gem picture shown in Settings; Gold shows its own arrow),
## "entrance" (how arrows arrive at level start), "accent" and "burst" (the
## twist arrows' trail colour and landing burst points),
## "style" (the arrow's design, see ArrowView.STYLE_SHAPES), "rim" (edge colour, default: the dark stop darkened) and "skin"
## ("metal", or "ice": see-through frosted ice). "lock": the light / mid /
## dark stops of its locked arrows, chosen to stand apart from its free ones. "idle": how its arrows
## come alive on the board now and then (each theme moves its own way).
const THEMES: Array[Dictionary] = [
	{"id": "gold", "chain": [Color("B8C0CC"), Color("F2F5FA"), Color("5E6672")], "padlock": [Color("E8B04A"), Color("FBE3A0"), Color("9A6A1C"), Color("4A300A")], "entrance": "fly", "accent": Color("E8B04A"), "burst": 0, "style": "classic",  "lock": [Color("E6EBF2"), Color("8C97AB"), Color("4E5666")], "idle": "shine", "name": "Gold", "points": 0, "colors": [Color("FFF0BF"), Color("E8B04A"), Color("9C6B1C")]},
	{"id": "emerald", "chain": [Color("B08A45"), Color("F1D79A"), Color("5E4520")], "padlock": [Color("2E9E6A"), Color("8FE3B8"), Color("16583A"), Color("0B2E1F")], "entrance": "sprout", "accent": Color("63E6A0"), "burst": 0, "style": "spear", "rim": Color("D4A23E"),  "lock": [Color("F2DDB8"), Color("A9825A"), Color("54391F")], "idle": "twinkle", "name": "Emerald", "points": 500, "icon": "res://assets/icons/themes/emerald.png", "colors": [Color("DFFFE6"), Color("4CB866"), Color("1F6B34")]},
	{"id": "sapphire", "chain": [Color("C9D3E3"), Color("FFFFFF"), Color("6B7891")], "padlock": [Color("2F5FD0"), Color("8FB0FF"), Color("173273"), Color("0B1838")], "entrance": "drop", "accent": Color("6FA8FF"), "burst": 0, "style": "stained", "rim": Color("D4A23E"),  "lock": [Color("F8D5C0"), Color("C27A52"), Color("66351C")], "idle": "starlight", "name": "Sapphire", "points": 1200, "icon": "res://assets/icons/themes/sapphire.png", "colors": [Color("D8E6FF"), Color("4F7FE0"), Color("1F3A80")]},
	{"id": "ruby", "exit_trail": "ember", "chain": [Color("7A808C"), Color("C4C9D3"), Color("3A3E48")], "padlock": [Color("E0A07E"), Color("FFD9C2"), Color("9A5A44"), Color("4A2418")], "entrance": "crystallize", "accent": Color("FF4D6A"), "burst": 4, "style": "ruby_art", "rim": Color("D4A23E"),  "lock": [Color("C6CAD2"), Color("5C626D"), Color("23262C")], "idle": "facets", "name": "Ruby", "points": 5000, "icon": "res://assets/icons/themes/ruby.png", "colors": [Color("FFD9DC"), Color("E0485A"), Color("7A1626")]},
	{"id": "onyx", "chain": [Color("C9973A"), Color("F5D78A"), Color("6A4A14")], "padlock": [Color("7A64E0"), Color("C9BCFF"), Color("3A2C7A"), Color("C9973A")], "entrance": "slide", "accent": Color("E8B04A"), "burst": 0, "style": "rocket", "lock": [Color("B9A8FF"), Color("6E5BD0"), Color("3A2C7A")], "idle": "rim_spark", "name": "Black", "points": 7500, "icon": "res://assets/icons/themes/onyx.png", "rim": Color("C9973A"), "colors": [Color("C9CED9"), Color("3A3F4B"), Color("101216")]},
	{"id": "snowflake", "exit_trail": "frost", "chain": [Color("3A9AD0"), Color("E8FAFF"), Color("0F4A73")], "padlock": [Color("DDE8F0"), Color("FFFFFF"), Color("8FA6B8"), Color("2C4A60")], "entrance": "snowfall", "accent": Color("C8F2FF"), "burst": 6, "style": "glacier_art",  "lock": [Color("AEBCD3"), Color("44587C"), Color("17223A")], "idle": "frost", "name": "Snowflake", "points": 10000, "icon": "res://assets/icons/themes/snowflake.png", "skin": "ice", "colors": [Color("F2FCFF"), Color("A6DDF5"), Color("4C9CC6")]},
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
## The theme's chain metal: [base, lit edge, shaded edge]. Chosen to stand
## apart from the theme's arrows (and its locked arrows).
static func chain_of(theme: Dictionary) -> PackedColorArray:
	return PackedColorArray(theme.get("chain", Stamp.DEFAULT_CHAIN))


## The theme's padlock metal: [body, lit band, shaded band, rim and keyhole].
static func padlock_of(theme: Dictionary) -> PackedColorArray:
	return PackedColorArray(theme.get("padlock", Stamp.DEFAULT_PADLOCK))


## What streams from a released arrow's tail ("" for none).
static func exit_trail_of(theme: Dictionary) -> String:
	return String(theme.get("exit_trail", ""))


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


## The arrow design: "classic", "spear", "stained" (drawn), or
## "ruby_art", "rocket", "glacier_art" (the painted arrows).
static func style_of(theme: Dictionary) -> String:
	return String(theme.get("style", "classic"))


## How arrows arrive: "fly", "sprout", "drop", "crystallize", "slide", "snowfall".
## "exit_trail": what streams from a released arrow's tail as it flies off:
## "ember" (Ruby), "frost" (Snowflake). Black's rockets fire their engine.
static func entrance_of(theme: Dictionary) -> String:
	return String(theme.get("entrance", "fly"))


## The twist arrows' trail and landing colour.
static func accent_of(theme: Dictionary) -> Color:
	return theme.get("accent", Palette.GOLD)


## Points on the twist arrows' landing burst (0 = a plain ring).
static func burst_of(theme: Dictionary) -> int:
	return int(theme.get("burst", 0))
