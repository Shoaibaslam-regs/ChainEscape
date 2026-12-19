class_name ArrowTheme
extends RefCounted
## Arrow colour themes, unlocked by total points (5 per level). A theme
## colours free arrows, and gives locked arrows their own metal (steel,
## bronze, copper...) that always stands apart from its free ones.

const DEFAULT_ID := "gold"

## For testing only: true opens every theme regardless of points. On only in the
## tester's build (BuildKind).
static var unlock_all := BuildKind.is_unlocked()

## id, name, points needed, then the light / mid / dark stops. Optional:
## "icon" (the gem picture shown in Settings; Gold shows its own arrow),
## "entrance" (how arrows arrive at level start), "accent" and "burst" (the
## twist arrows' trail colour and landing burst points),
## "style" (the arrow's design, see ArrowView.STYLE_SHAPES), "rim" (edge colour, default: the dark stop darkened) and "skin"
## ("metal", or "ice": see-through frosted ice). "lock": the light / mid /
## dark stops of its locked arrows, chosen to stand apart from its free ones. "idle": how its arrows
## come alive on the board now and then (each theme moves its own way).
## Shop themes come last: "shop" is the ShopStore item that gives them (never
## points), "board" the board card behind them: [centre, edge, grid dot].
const THEMES: Array[Dictionary] = [
	{"id": "gold", "chain": [Color("B8C0CC"), Color("F2F5FA"), Color("5E6672")], "padlock": [Color("E8B04A"), Color("FBE3A0"), Color("9A6A1C"), Color("4A300A")], "entrance": "fly", "accent": Color("E8B04A"), "burst": 0, "style": "classic",  "lock": [Color("E6EBF2"), Color("8C97AB"), Color("4E5666")], "idle": "shine", "name": "Gold", "points": 0, "colors": [Color("FFF0BF"), Color("E8B04A"), Color("9C6B1C")]},
	{"id": "emerald", "chain": [Color("B08A45"), Color("F1D79A"), Color("5E4520")], "padlock": [Color("2E9E6A"), Color("8FE3B8"), Color("16583A"), Color("0B2E1F")], "entrance": "sprout", "accent": Color("63E6A0"), "burst": 0, "style": "emerald_art", "rim": Color("D4A23E"),  "lock": [Color("F2DDB8"), Color("A9825A"), Color("54391F")], "idle": "twinkle", "name": "Emerald", "points": 500, "icon": "res://assets/icons/themes/emerald_shield_gem.png", "colors": [Color("DFFFE6"), Color("4CB866"), Color("1F6B34")]},
	{"id": "sapphire", "chain": [Color("C9D3E3"), Color("FFFFFF"), Color("6B7891")], "padlock": [Color("2F5FD0"), Color("8FB0FF"), Color("173273"), Color("0B1838")], "entrance": "drop", "accent": Color("6FA8FF"), "burst": 0, "style": "sapphire_art", "rim": Color("D4A23E"),  "lock": [Color("F8D5C0"), Color("C27A52"), Color("66351C")], "idle": "starlight", "name": "Marblite", "points": 1200, "icon": "res://assets/icons/themes/sapphire_shield_gem.png", "colors": [Color("D8E6FF"), Color("4F7FE0"), Color("1F3A80")]},
	{"id": "ruby", "exit_trail": "ember", "chain": [Color("B9BEC8"), Color("F2F4F8"), Color("5A606C")], "padlock": [Color("F2C25A"), Color("FFF4CF"), Color("9A6A1C"), Color("4A2418")], "entrance": "crystallize", "accent": Color("FF4D6A"), "burst": 4, "style": "ruby_art", "rim": Color("D4A23E"),  "lock": [Color("C6CAD2"), Color("5C626D"), Color("23262C")], "idle": "facets", "name": "Crimsonite", "points": 5000, "icon": "res://assets/icons/themes/ruby_shield_gem.png", "colors": [Color("FFD9DC"), Color("E0485A"), Color("7A1626")]},
	{"id": "snowflake", "exit_trail": "frost", "chain": [Color("3A9AD0"), Color("E8FAFF"), Color("0F4A73")], "padlock": [Color("DDE8F0"), Color("FFFFFF"), Color("8FA6B8"), Color("2C4A60")], "entrance": "snowfall", "accent": Color("C8F2FF"), "burst": 6, "style": "glacier_art",  "lock": [Color("AEBCD3"), Color("44587C"), Color("17223A")], "idle": "frost", "name": "Snowflake", "points": 10000, "icon": "res://assets/icons/themes/snowflake.svg", "skin": "ice", "colors": [Color("F2FCFF"), Color("A6DDF5"), Color("4C9CC6")]},
	{"id": "ember_forge", "shop": ShopStore.THEME_EMBER, "board": [Color("4A2414"), Color("1C0F0B"), Color("6A3A22")], "exit_trail": "magma", "chain": [Color("6B5A54"), Color("FFB066"), Color("2A1B16"), Color(0.7, 0.0, 0.0, 0.0)], "padlock": [Color("FF7A2A"), Color("FFD27A"), Color("9A3208"), Color("2A0E05")], "entrance": "ignite", "accent": Color("FF7A2A"), "burst": 8, "style": "ember_art", "rim": Color("FF8A1F"), "lock": [Color("A79C98"), Color("756A67"), Color("332C2B")], "idle": "embers", "name": "Ember Forge", "points": 0, "icon": "res://assets/arrow_skins/ember_arrow.svg", "colors": [Color("FFD9A0"), Color("FF7A2A"), Color("5A1E0C")]},
	{"id": "moonlit", "shop": ShopStore.THEME_MOONLIT, "board": [Color("1E2648"), Color("0E1228"), Color("2E3760")], "exit_trail": "stardust", "chain": [Color("8FA3CF"), Color("E6EEFF"), Color("4A5A86")], "padlock": [Color("6FA8FF"), Color("B8D4FF"), Color("3A66B8"), Color("1F3A80")], "entrance": "moonrise", "accent": Color("B8D4FF"), "burst": 5, "style": "moonlit_art", "rim": Color("B8D4FF"), "lock": [Color("8D9CCB"), Color("4C5A8C"), Color("27305A")], "idle": "moonglow", "name": "Moonlit", "points": 0, "icon": "res://assets/arrow_skins/moonlit_arrow.svg", "colors": [Color("FFFFFF"), Color("C9D3EE"), Color("7D8CB8")]},
	{"id": "coral_reef", "shop": ShopStore.THEME_CORAL, "board": [Color("115C63"), Color("083238"), Color("1E727A")], "exit_trail": "bubbles", "chain": [Color("8FE3D6"), Color("E2FFFA"), Color("2E8A80")], "padlock": [Color("2BC4AA"), Color("A8F0E3"), Color("14806E"), Color("0E5E52")], "entrance": "surge", "accent": Color("8FE3D6"), "burst": 0, "style": "coral_art", "rim": Color("A8F0E3"), "lock": [Color("9CC7C4"), Color("4F8583"), Color("1F4A4D")], "idle": "bubbles", "name": "Coral Reef", "points": 0, "icon": "res://assets/arrow_skins/coral_arrow.svg", "colors": [Color("FFD3C2"), Color("FF8C69"), Color("D9523A")]},
	{"id": "onyx", "shop": ShopStore.THEME_BLACK, "chain": [Color("8A86A8"), Color("D6C8FF"), Color("2E2850"), Color(0.6, 0.0, 0.0, 0.0)], "padlock": [Color("7A64E0"), Color("C9BCFF"), Color("3A2C7A"), Color("C9973A")], "entrance": "launch", "accent": Color("E8B04A"), "burst": 0, "style": "rocket", "lock": [Color("B9A8FF"), Color("6E5BD0"), Color("3A2C7A")], "idle": "rim_spark", "name": "Astralite Cosmic", "points": 0, "icon": "res://assets/icons/themes/black_diamond_shield_gem.png", "rim": Color("C9973A"), "colors": [Color("C9CED9"), Color("3A3F4B"), Color("101216")]},
]


static func find(id: String) -> Dictionary:
	for theme: Dictionary in THEMES:
		if theme["id"] == id:
			return theme
	return THEMES[0]


static func is_unlocked(id: String, points: int) -> bool:
	# Shop themes are only ever bought (ShopStore decides, also in the
	# tester's build).
	if is_shop(find(id)):
		return ShopStore.player_has(String(find(id)["shop"]))
	if unlock_all:
		return find(id)["id"] == id
	return points >= int(find(id)["points"]) and find(id)["id"] == id


static func is_shop(theme: Dictionary) -> bool:
	return theme.has("shop")


## The theme [param item] (a ShopStore item) gives, or {}.
static func of_shop_item(item: String) -> Dictionary:
	for theme: Dictionary in THEMES:
		if theme.get("shop", "") == item:
			return theme
	return {}


## The board card's colours ([centre, edge, dot]); [] for no card.
static func board_of(theme: Dictionary) -> PackedColorArray:
	return PackedColorArray(theme.get("board", []))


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
## apart from the theme's arrows (and its locked arrows). A fourth colour is
## a premium chain style's mark (ChainSkin.MARKS): Ember Forge comes with
## Inferno Energy, Astralite Cosmic with Total Eclipse.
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
## "ruby_art", "sapphire_art", "emerald_art", "rocket", "glacier_art" (the painted arrows).
static func style_of(theme: Dictionary) -> String:
	return String(theme.get("style", "classic"))


## How arrows arrive: "fly", "sprout", "drop", "crystallize", "slide", "snowfall", "launch" (Astralite Cosmic: rockets fly in nose first; twist arrows warp-jump in).
## "exit_trail": what streams from a released arrow's tail as it flies off:
## "ember" (Crimsonite), "frost" (Snowflake). Astralite Cosmic's rockets fire their engine.
static func entrance_of(theme: Dictionary) -> String:
	return String(theme.get("entrance", "fly"))


## The twist arrows' trail and landing colour.
static func accent_of(theme: Dictionary) -> Color:
	return theme.get("accent", Palette.GOLD)


## Points on the twist arrows' landing burst (0 = a plain ring).
static func burst_of(theme: Dictionary) -> int:
	return int(theme.get("burst", 0))
