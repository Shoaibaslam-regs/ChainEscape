class_name DemoLeaderboard
extends LeaderboardSource
## DEMO PLAYERS, until the online ranking is connected: nobody here is real.
## The same board always has the same players; the player's own points are
## real and find their true place among them.

## Flag for the screen: it says that these players are examples.
const IS_DEMO := true
const SHOWN := 100
const PLATES: Array[String] = ["", "bronze_plate", "silver_plate", "gold_plate", "emerald_plate", "obsidian_plate", "diamond_plate"]
const FRAMES: Array[String] = ["none", "neon_glow", "galaxy", "nature_emerald", "golden_royal", "mystic_magic", "bronze_warrior", "golden_champion", "ruby_crown", "sapphire_star"]
const COUNTRIES: Array[String] = ["gb", "in", "tr", "ng", "eg", "us", "br", "pk", "sa", "ae", "ke", "za", "de", "fr", "es", "id", "bd", "ma", "ca", "it", "mx", "ph", "gh", "qa", "pl"]
const NAMES: Array[String] = ["Emma W.", "Arjun", "Kemal", "Chidi", "Sara M.", "Ayesha", "Bilal", "Usman", "Omar_7", "Fatima", "Lucas", "Maya K.", "Yusuf", "Amara", "Diego", "Sofia", "Kwame", "Noor", "Elif", "Tariq", "Hana", "Mateo", "Zara", "Idris", "Lena", "Rohan", "Salma", "Jonas", "Aisha", "Karim", "Nina", "Femi", "Layla", "Marco", "Imran", "Grace", "Rami", "Clara", "Danish", "Wanjiru"]
const FIRST: Dictionary[String, Array] = {
	"global": [
		{"name": "Nadia R.", "country": "ae", "avatar": "girl_pink_bow", "frame": "sovereign_crown", "plate": "royal_plate"},
		{"name": "Leo_99", "country": "br", "avatar": "boy_blue_cap", "frame": "sapphire_star", "plate": "diamond_plate"},
		{"name": "Hamza", "country": "pk", "avatar": "boy_sunglasses", "frame": "golden_champion", "plate": "gold_plate"},
	],
	"country": [
		{"name": "Zainab", "avatar": "girl_ponytail", "frame": "sovereign_crown", "plate": "royal_plate"},
		{"name": "Hamza", "avatar": "boy_sunglasses", "frame": "golden_champion", "plate": "gold_plate"},
		{"name": "Ali K.", "avatar": "boy_red_hoodie", "frame": "ruby_crown", "plate": "diamond_plate"},
	],
}
## Points at some ranks, from the first place to the last player.
const CURVES: Dictionary[String, Array] = {
	"global/week": [[1, 1240], [2, 1185], [3, 1100], [4, 1040], [5, 1015], [6, 985], [7, 960], [8, 940], [20, 800], [100, 520], [312, 365], [1284, 240], [3000, 110], [6000, 40], [9860, 5]],
	"global/all_time": [[1, 26480], [2, 25110], [3, 23950], [8, 21000], [100, 9000], [1000, 3200], [5000, 900], [20000, 150], [48200, 5]],
	"country/week": [[1, 960], [2, 915], [3, 870], [8, 760], [24, 365], [86, 240], [300, 60], [640, 5]],
	"country/all_time": [[1, 20615], [2, 19940], [3, 18385], [8, 15320], [100, 4800], [2036, 605], [3412, 5]],
	# The 99 others of a tier's group: every tier asks for more.
	"tier/0": [[1, 520], [3, 430], [10, 280], [35, 130], [70, 60], [99, 5]],
	"tier/1": [[1, 860], [3, 720], [10, 500], [50, 210], [70, 130], [99, 15]],
	"tier/2": [[1, 1240], [3, 1100], [8, 920], [35, 390], [50, 320], [99, 40]],
	"tier/3": [[1, 1680], [3, 1520], [10, 1130], [20, 820], [35, 590], [99, 90]],
	"tier/4": [[1, 2380], [3, 2150], [10, 1560], [20, 1180], [50, 700], [99, 150]],
	"tier/5": [[1, 3460], [3, 3120], [15, 2040], [50, 1150], [99, 260]],
}


## The points of the player at [param rank] on board [param curve_key].
static func points_at(curve_key: String, rank: int) -> int:
	var curve: Array = CURVES[curve_key]
	for index: int in range(1, curve.size()):
		var from: Array = curve[index - 1]
		var to: Array = curve[index]
		if rank <= int(to[0]):
			var share := inverse_lerp(log(float(from[0])), log(float(to[0])), log(float(maxi(rank, 1))))
			return maxi(roundi(lerpf(float(from[1]), float(to[1]), share) / 5.0) * 5, 5)
	return 5


static func players_on(curve_key: String) -> int:
	var curve: Array = CURVES[curve_key]
	return int(curve[-1][0])


## Where [param points] comes in (equal points: the player first).
static func rank_for(curve_key: String, points: int) -> int:
	var low := 1
	var high := players_on(curve_key) + 1
	while low < high:
		var middle := (low + high) / 2
		if points_at(curve_key, middle) <= points:
			high = middle
		else:
			low = middle + 1
	return low


## The place of [param points] in the group of 100 of [param tier].
static func group_rank(tier: int, points: int) -> int:
	return rank_for("%s/%d" % [TIER, tier], points)


## TEST: answers as if the phone had no internet.
var offline := false


func request(scope: String, period: String, me: Dictionary) -> void:
	if offline:
		failed.emit()
		return
	loaded.emit(build(scope, period, me))


## The whole board at once (Home's rank badge needs no waiting).
func build(scope: String, period: String, me: Dictionary) -> Dictionary:
	var tier := Tiers.valid(int(me.get("tier", Tiers.BRONZE)))
	var curve := "%s/%d" % [TIER, tier] if scope == TIER else key(scope, WEEK if period == LAST_WEEK else period)
	var country := String(me.get("country", ""))
	var mine := int(me.get("points", 0))
	var total := players_on(curve) + 1
	var rank := rank_for(curve, mine) if mine > 0 else 0
	var players: Array[Dictionary] = []
	var place := 1
	var other := 1
	while place <= mini(SHOWN, total):
		var player: Dictionary
		if place == rank:
			player = me.duplicate()
			player["me"] = true
			player["move"] = 0
		else:
			player = _player(scope, period, country, other, points_at(curve, other), tier)
			other += 1
		player["rank"] = place
		players.append(player)
		place += 1
	var board := {"tier": tier, "scope": scope, "period": period, "country": country, "total": total, "players": players, "rank": rank, "percent": clampi(ceili(rank * 100.0 / total), 1, 100), "next_rank": 0, "next_points": 0, "demo": IS_DEMO}
	if rank != 1:
		# A goal within reach: the next place near the top, about 1% of the
		# places further down.
		var from := rank if rank > 0 else total
		var goal := maxi(from - maxi(from / 100, 1), 1)
		board["next_points"] = maxi(points_at(curve, goal) - mine, 5)
		board["next_rank"] = rank_for(curve, mine + int(board["next_points"]))
	return board


func last_top(news: Dictionary, me: Dictionary) -> Array:
	var tier := Tiers.valid(int(news.get("from", Tiers.BRONZE)))
	var curve := "%s/%d" % [TIER, tier]
	var three: Array = []
	for rank: int in range(1, 4):
		three.append(_player(TIER, LAST_WEEK, "", rank, points_at(curve, rank), tier))
	var own := me.duplicate()
	own["tier"] = tier
	return with_me_at(three, own, int(news.get("rank", 0)))


func _player(scope: String, period: String, country: String, rank: int, points: int, tier: int) -> Dictionary:
	var grouped := scope == TIER
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("%s/%s/%s/%d" % [scope, "" if period == WEEK else period, country if scope == COUNTRY else str(tier) if grouped else "", rank])
	var level := points / ProgressStore.POINTS_PER_LEVEL + (0 if period == ALL_TIME else dice.randi_range(20, 900))
	# Each group has its own people.
	var person := rank + 6 + tier * 11 + (5 if period == LAST_WEEK else 0) if grouped else rank - 4
	var round_number := (rank - 1 if grouped else rank - 4) / NAMES.size()
	var player := {
		"id": "demo-%s-%d" % [scope, rank],
		"name": NAMES[posmod(person, NAMES.size())] + ("" if round_number <= 0 else str(round_number * 10 + dice.randi_range(1, 9))),
		"country": country if scope == COUNTRY else COUNTRIES[(rank - 4) % COUNTRIES.size()] if rank - 4 < 5 and not grouped else COUNTRIES[dice.randi_range(0, COUNTRIES.size() - 1)],
		"avatar": String(AvatarCatalog.AVATARS[dice.randi_range(0, AvatarCatalog.AVATARS.size() - 1)]["id"]),
		"frame": FRAMES[dice.randi_range(0, FRAMES.size() - 1)],
		"plate": PLATES[dice.randi_range(0, PLATES.size() - 1)],
		"points": points,
		"tier": tier if grouped else _tier_of(rank, dice),
		"move": clampi(dice.randi_range(-4, 9), -4, 9),
		"all_points": level * ProgressStore.POINTS_PER_LEVEL,
		"level": level,
		"streak": dice.randi_range(0, 120),
		"prizes": dice.randi_range(3, 20),
		"prizes_total": VaultTrack.collection().size(),
	}
	if rank <= 3 and not grouped:
		player.merge(FIRST[scope][rank - 1], true)
		player["streak"] = [214, 96, 61][rank - 1]
		player["prizes"] = int(player["prizes_total"]) - rank
	return player


## The better the place, the higher the tier.
static func _tier_of(rank: int, dice: RandomNumberGenerator) -> int:
	if rank <= 3:
		return Tiers.LEGEND if rank == 1 else Tiers.DIAMOND
	return dice.randi_range(Tiers.AMETHYST, Tiers.DIAMOND) if rank <= 12 else dice.randi_range(Tiers.SILVER, Tiers.AMETHYST)
