class_name Tiers
extends RefCounted
## The leaderboard's tiers: each week a player is in a group of 100 of their
## own tier, ranked by points. Where they finish decides next week's tier; a
## week without points is one tier down.

const BRONZE := 0
const SILVER := 1
const GOLD := 2
const AMETHYST := 3
const DIAMOND := 4
const LEGEND := 5
const COUNT := 6
const GROUP := 100

const IDS: Array[String] = ["bronze", "silver", "gold", "amethyst", "diamond", "legend"]
const NAMES: Array[String] = ["Bronze", "Silver", "Gold", "Amethyst", "Diamond", "Legend"]
## The last place that moves up, and the last that stays.
const UP: Array[int] = [70, 50, 35, 20, 10, 0]
const STAY: Array[int] = [100, 70, 50, 35, 20, 15]
## The tier's name as [light, dark].
const INKS: Array[Array] = [
	[Color("8A4A1E"), Color("F0A873")],
	[Color("4C5A70"), Color("D5DEEC")],
	[Color("9C6B1C"), Color("F5CB6A")],
	[Color("6B2FB3"), Color("C79BFF")],
	[Color("1F6F96"), Color("8FDBFF")],
	[Color("A81E2A"), Color("FF8F86")],
]
const LIVE_SHADER := preload("res://assets/shaders/tier_live.gdshader")
const AURA_SHADER := preload("res://assets/shaders/tier_aura.gdshader")
## How far the glow and sparkles reach past the badge, as a share of its size.
const AURA_REACH := 0.25
## Amethyst, Diamond, Legend: the glow's tint, the sparkles' colour and the
## seconds between sheens.
const LIVE_LOOKS: Array[Array] = [
	[Color("B98CFF"), Color("F1E4FF"), 4.5],
	[Color("8FD8FF"), Color("EAF8FF"), 3.4],
	[Color("FFB040"), Color("FFF0C0"), 2.8],
]
static var _live: Dictionary[String, ShaderMaterial] = {}
const ART := "res://assets/tiers/%s.webp"
const SMALL_ART := "res://assets/tiers/%s_small.webp"


static func valid(tier: int) -> int:
	return clampi(tier, BRONZE, LEGEND)


## Next week's tier after finishing at [param rank] (0: no points).
static func after(tier: int, rank: int) -> int:
	if rank <= 0 or rank > STAY[tier]:
		return valid(tier - 1)
	return valid(tier + 1) if rank <= UP[tier] else tier


## The big moments: reaching these tiers is a show.
static func is_grand(tier: int) -> bool:
	return tier >= DIAMOND


static func badge(tier: int) -> Texture2D:
	return load(ART % IDS[valid(tier)])


## For rows, tabs and banners.
## The high tiers' badges feel alive where they rest: Amethyst lightly,
## Diamond a bit brighter, Legend the most. A sheen crosses the badge
## (tier_live.gdshader), a soft glow breathes behind it and, from Diamond,
## sparkles twinkle round it; Legend's glow flickers like fire and embers
## drift up (tier_aura.gdshader). Gives [param art] the effect for
## [param tier] and returns it. All in shaders: nothing runs on the CPU.
static func shine(art: TextureRect, tier: int) -> TextureRect:
	tier = valid(tier)
	if tier < AMETHYST:
		return art
	art.material = _live_material(tier, "badge")
	for layer: String in ["back", "front"]:
		var aura := ColorRect.new()
		aura.name = "Aura" + layer.capitalize()
		aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
		aura.material = _live_material(tier, layer)
		aura.anchor_left = -AURA_REACH
		aura.anchor_top = -AURA_REACH
		aura.anchor_right = 1.0 + AURA_REACH
		aura.anchor_bottom = 1.0 + AURA_REACH
		aura.show_behind_parent = layer == "back"
		art.add_child(aura)
	return art


static func _live_material(tier: int, layer: String) -> ShaderMaterial:
	var key := "%d/%s" % [tier, layer]
	if not _live.has(key):
		var look: Array = LIVE_LOOKS[tier - AMETHYST]
		var material := ShaderMaterial.new()
		material.shader = LIVE_SHADER if layer == "badge" else AURA_SHADER
		material.set_shader_parameter("strength", float(tier - AMETHYST + 1))
		material.set_shader_parameter("tint", look[0])
		if layer == "badge":
			material.set_shader_parameter("period", look[2])
		else:
			material.set_shader_parameter("front", layer == "front")
			material.set_shader_parameter("spark_color", look[1])
		_live[key] = material
	return _live[key]


static func small_badge(tier: int) -> Texture2D:
	return load(SMALL_ART % IDS[valid(tier)])


## "100 players · top 35 move up".
static func group_text(tier: int) -> String:
	if tier == LEGEND:
		return "%d players · top %d stay" % [GROUP, STAY[tier]]
	return "%d players · top %d move up" % [GROUP, UP[tier]]


## "Top 35 move up · 36 to 50 stay".
static func rule_text(tier: int) -> String:
	if tier == LEGEND:
		return "Top %d stay · the highest tier" % STAY[tier]
	if tier == BRONZE:
		return "Top %d move up · the rest stay" % UP[tier]
	return "Top %d move up · %d to %d stay" % [UP[tier], UP[tier] + 1, STAY[tier]]


## What to aim for this week.
static func goal_text(tier: int, back: bool = false) -> String:
	if tier == LEGEND:
		return "Finish in the top %d to stay in Legend" % STAY[tier]
	return "Finish in the top %d to %s %s" % [UP[tier], "return to" if back else "reach", NAMES[tier + 1]]


## 1st, 2nd, 3rd, 4th, 11th, 21st.
static func place_text(rank: int) -> String:
	if rank % 100 in [11, 12, 13]:
		return "%sth" % LeaderboardSource.commas(rank)
	return LeaderboardSource.commas(rank) + ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][rank % 10]
