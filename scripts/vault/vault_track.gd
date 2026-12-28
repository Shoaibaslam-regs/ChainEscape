class_name VaultTrack
extends RefCounted
## The Vault's treasure: every Vault challenge cleared earns a closed chest,
## opened later in the Vault (Home → Vault pill). Each chest holds a random
## prize the player does not own yet, picked by rarity (common prizes often,
## legendary ones rarely); once all are collected, chests hold free hints
## (HINTS_PRIZE; older saves may also have opened chests of bonus points).
## What the next chest holds is never shown, only the odds. Chests earned =
## Vaults cleared (from the highest level cleared); what has been opened and
## found is saved in ProgressStore.

const KIND_TITLE := "title"
const KIND_TRAIL := "trail"
const KIND_SKIN := "skin"
## Board backgrounds: not in the Vault for now (their art waits in
## art_sources/backgrounds); saves that found one simply drop it.
const KIND_BACKGROUND := "background"
const KIND_POINTS := "points"
const KIND_HINTS := "hints"
## Once every prize is found, a chest holds coins and diamonds.
const KIND_WALLET := "wallet"
const KIND_FRAME := "frame"
const KIND_PLATE := "plate"
const KIND_BREAK := "lock_break"
## Not a Vault prize: an arrow theme bought in the Shop (its gift badge).
const KIND_THEME := "arrow_theme"

const COMMON := "common"
const RARE := "rare"
const LEGENDARY := "legendary"
const RARITIES: Array[String] = [COMMON, RARE, LEGENDARY]
## Chance weight of each prize of a rarity.
const RARITY_WEIGHTS: Dictionary[String, int] = {COMMON: 6, RARE: 3, LEGENDARY: 1}
## The crest frames' own rarity (not in RARITIES: they have their own
## CREST_CHANCE, outside the rarity odds).
const MYTHIC := "mythic"
const RARITY_NAMES: Dictionary[String, String] = {COMMON: "Common", RARE: "Rare", LEGENDARY: "Legendary", MYTHIC: "Mythic"}
const RARITY_COLORS: Dictionary[String, Color] = {COMMON: Color("8FB8D8"), RARE: Color("B07CF0"), LEGENDARY: Color("F2B53A"), MYTHIC: Color("3FD6B0")}

const BONUS_POINTS := 20
## Hints in each chest once every prize is found.
const HINTS_PER_CHEST := 2
## TEST builds only: every Vault prize counts as found (trails, skins and
## backgrounds wearable). On only in the
## tester's build (BuildKind).
static var unlock_all := BuildKind.is_unlocked()
## "tier" (titles): 1 bronze, 2 silver, 3 gold.
const PRIZES: Array[Dictionary] = [
	{"kind": KIND_TITLE, "id": "lockpicker", "name": "Lockpicker", "tier": 1, "points": BONUS_POINTS, "rarity": COMMON},
	{"kind": KIND_TRAIL, "id": "sparks", "name": "Sparks", "points": 0, "rarity": COMMON},
	{"kind": KIND_SKIN, "id": "rope", "name": "Rope", "points": 0, "rarity": COMMON},
	{"kind": KIND_TITLE, "id": "safecracker", "name": "Safecracker", "tier": 2, "points": BONUS_POINTS, "rarity": RARE},
	{"kind": KIND_TRAIL, "id": "petals", "name": "Petals", "points": 0, "rarity": RARE},
	{"kind": KIND_SKIN, "id": "crystal", "name": "Crystal", "points": 0, "rarity": RARE},
	{"kind": KIND_TITLE, "id": "vault_lord", "name": "Vault Lord", "tier": 3, "points": BONUS_POINTS, "rarity": LEGENDARY},
	{"kind": KIND_TRAIL, "id": "lightning", "name": "Lightning", "points": 0, "rarity": LEGENDARY},
	{"kind": KIND_SKIN, "id": "royal_gold", "name": "Royal Gold", "points": 0, "rarity": LEGENDARY},
	# Name plates (NamePlate): two of each rarity, so the odds stay 60/30/10.
	{"kind": KIND_PLATE, "id": "bronze_plate", "name": "Bronze Plate", "points": 0, "rarity": COMMON},
	{"kind": KIND_PLATE, "id": "silver_plate", "name": "Silver Plate", "points": 0, "rarity": COMMON},
	{"kind": KIND_PLATE, "id": "gold_plate", "name": "Gold Plate", "points": 0, "rarity": RARE},
	{"kind": KIND_PLATE, "id": "emerald_plate", "name": "Emerald Plate", "points": 0, "rarity": RARE},
	{"kind": KIND_PLATE, "id": "obsidian_plate", "name": "Amethyst Plate", "points": 0, "rarity": LEGENDARY},
	{"kind": KIND_PLATE, "id": "diamond_plate", "name": "Diamond Plate", "points": 0, "rarity": LEGENDARY},
	# Lock break effects (LockBreak): two of each rarity too.
	{"kind": KIND_BREAK, "id": "smoke_puff", "name": "Smoke Puff", "points": 0, "rarity": COMMON},
	{"kind": KIND_BREAK, "id": "sparkle_dust", "name": "Sparkle Dust", "points": 0, "rarity": COMMON},
	{"kind": KIND_BREAK, "id": "glass_shatter", "name": "Glass Shatter", "points": 0, "rarity": RARE},
	{"kind": KIND_BREAK, "id": "ember_burst", "name": "Ember Burst", "points": 0, "rarity": RARE},
	{"kind": KIND_BREAK, "id": "coin_burst", "name": "Gold Coin Burst", "points": 0, "rarity": LEGENDARY},
	{"kind": KIND_BREAK, "id": "firework", "name": "Firework", "points": 0, "rarity": LEGENDARY},
]
## The square crest frames (FrameCatalog): each chest has a
## CREST_CHANCE chance to hold one not found yet.
const CREST_CHANCE := 0.05
const CREST_PRIZES: Array[Dictionary] = [
	{"kind": KIND_FRAME, "id": "nature_emerald", "name": "Emerald Crest", "points": 0, "rarity": MYTHIC},
	{"kind": KIND_FRAME, "id": "golden_royal", "name": "Royal Crown", "points": 0, "rarity": MYTHIC},
	{"kind": KIND_FRAME, "id": "mystic_magic", "name": "Mystic Crest", "points": 0, "rarity": MYTHIC},
	{"kind": KIND_FRAME, "id": "bronze_warrior", "name": "Bronze Warrior", "points": 0, "rarity": MYTHIC},
	{"kind": KIND_FRAME, "id": "golden_champion", "name": "Golden Champion", "points": 0, "rarity": MYTHIC},
]
## A chest once every prize is collected: free hints.
const HINTS_PRIZE := {"kind": KIND_HINTS, "id": "hints", "name": "+2 Hints", "hints": HINTS_PER_CHEST, "points": 0, "rarity": COMMON}
## A chest once every prize is collected: coins and diamonds (chests of
## hints, above, are what older saves opened).
const WALLET_COINS := 200
const WALLET_DIAMONDS := 20
const WALLET_PRIZE := {"kind": KIND_WALLET, "id": "wallet", "name": "Coins & Diamonds", "coins": WALLET_COINS, "diamonds": WALLET_DIAMONDS, "points": 0, "rarity": COMMON}
## What such a chest held before (older saves count these as +20 points).
const POINTS_PRIZE := {"kind": KIND_POINTS, "id": "points", "name": "+20 points", "points": BONUS_POINTS, "rarity": COMMON}
const KIND_LABELS: Dictionary[String, String] = {
	KIND_TITLE: "Title & badge",
	KIND_TRAIL: "Exit trail",
	KIND_SKIN: "Chain & lock skin",
	KIND_BACKGROUND: "Board background",
	KIND_POINTS: "Bonus points",
	KIND_HINTS: "Free hints",
	KIND_FRAME: "Badge frame",
	KIND_PLATE: "Name plate",
	KIND_BREAK: "Lock break effect",
	KIND_WALLET: "Coins and diamonds",
}


## Prize [param id] ({} if unknown).
static func prize(id: String) -> Dictionary:
	if id == HINTS_PRIZE["id"]:
		return HINTS_PRIZE
	if id == WALLET_PRIZE["id"]:
		return WALLET_PRIZE
	if id == POINTS_PRIZE["id"]:
		return POINTS_PRIZE
	for entry: Dictionary in PRIZES + CREST_PRIZES:
		if entry["id"] == id:
			return entry
	return {}


## Every prize a chest can hold, crest frames last (the Vault's collection).
static func collection() -> Array[Dictionary]:
	return PRIZES + CREST_PRIZES


## The crest frames not in [param owned] yet.
static func remaining_crests(owned: PackedStringArray) -> Array[Dictionary]:
	var left: Array[Dictionary] = []
	for entry: Dictionary in CREST_PRIZES:
		if not owned.has(entry["id"]):
			left.append(entry)
	return left


## The prizes not in [param owned] yet.
static func remaining(owned: PackedStringArray) -> Array[Dictionary]:
	var left: Array[Dictionary] = []
	for entry: Dictionary in PRIZES:
		if not owned.has(entry["id"]):
			left.append(entry)
	return left


## Chance (0..1) that the next chest is of each rarity, given [param owned].
static func odds(owned: PackedStringArray) -> Dictionary[String, float]:
	var weights: Dictionary[String, float] = {}
	var total := 0.0
	for rarity: String in RARITIES:
		weights[rarity] = 0.0
	for entry: Dictionary in remaining(owned):
		var weight := float(RARITY_WEIGHTS[entry["rarity"]])
		weights[entry["rarity"]] += weight
		total += weight
	if total > 0.0:
		for rarity: String in RARITIES:
			weights[rarity] /= total
	return weights


## A random prize for the next chest, by rarity, never one in [param owned]
## (free hints once all are owned). [param roll] in 0..1.
static func pick(owned: PackedStringArray, roll: float) -> Dictionary:
	# A crest frame CREST_CHANCE of the time (while any is left); the rest
	# of the roll picks as usual.
	var crests := remaining_crests(owned)
	if not crests.is_empty():
		if roll < CREST_CHANCE:
			return crests[mini(int(roll / CREST_CHANCE * crests.size()), crests.size() - 1)]
		roll = (roll - CREST_CHANCE) / (1.0 - CREST_CHANCE)
	var left := remaining(owned)
	if left.is_empty():
		return WALLET_PRIZE
	var total := 0
	for entry: Dictionary in left:
		total += RARITY_WEIGHTS[entry["rarity"]]
	var target := roll * total
	for entry: Dictionary in left:
		target -= RARITY_WEIGHTS[entry["rarity"]]
		if target < 0.0:
			return entry
	return left[left.size() - 1]


## Level number of Vault [param number] (1-based).
static func vault_level(number: int) -> int:
	var level := LevelSequence.FIRST_CHALLENGE_LEVEL
	for step: int in number - 1:
		level += LevelSequence.challenge_gap(step)
	return level


## Vaults at or below [param level_number] (cleared, if that is the highest
## level cleared).
static func vaults_up_to(level_number: int) -> int:
	var count := 0
	var level := LevelSequence.FIRST_CHALLENGE_LEVEL
	while level <= level_number:
		level += LevelSequence.challenge_gap(count)
		count += 1
	return count


## 1-based Vault number at [param level_number], or 0 if it is not a Vault.
static func vault_number_at(level_number: int) -> int:
	var count := vaults_up_to(level_number)
	return count if count > 0 and vault_level(count) == level_number else 0


## Bonus points from the prizes in [param owned] plus [param point_chests]
## chests of points.
static func bonus_points(owned: PackedStringArray, point_chests: int) -> int:
	var total := point_chests * BONUS_POINTS
	for id: String in owned:
		total += int(prize(id).get("points", 0))
	return total


## The best title in [param owned] ({} if none yet).
static func title_for(owned: PackedStringArray) -> Dictionary:
	var best: Dictionary = {}
	for id: String in owned:
		var entry := prize(id)
		if entry.get("kind") == KIND_TITLE and int(entry["tier"]) > int(best.get("tier", 0)):
			best = entry
	return best
