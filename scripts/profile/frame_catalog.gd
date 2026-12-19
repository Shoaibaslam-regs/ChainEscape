class_name FrameCatalog
extends RefCounted
## Premium animated frames around the player's badge (profile, home and,
## later, the leaderboard). Each frame is one painting brought to life by
## AnimatedFrame. "hole" is the round opening in the painting where the
## badge sits: centre x, centre y and radius, in 0..1 picture space.
## "achievement": the achievement that earns it (AchievementTracker);
## "level": the level to clear to open it (the everyday frames, 20).
## "shop": the Shop item that gives it (the Sovereign Crown).
## "vault": found in a Vault chest (the three square crest frames, Emerald
## Crest, Royal Crown and Mystic Crest: VaultTrack.CREST_CHANCE a chest).

const NONE := "none"

## The Mythic Shop frame, played by SovereignFrame (AnimatedFrame wears it).
const SOVEREIGN := "sovereign_crown"

const FRAMES: Array[Dictionary] = [
	{"id": NONE, "name": "No frame"},
	{"id": "neon_glow", "name": "Neon Glow", "level": 20, "texture": "res://assets/frames/frame_2_neon_glow.png", "hole": Vector3(0.498, 0.518, 0.32)},
	{"id": "galaxy", "name": "Galaxy Stars", "level": 20, "texture": "res://assets/frames/frame_3_galaxy_stars.png", "hole": Vector3(0.5, 0.52, 0.325)},
	{"id": "nature_emerald", "name": "Emerald Crest", "premium": true, "vault": true, "texture": "res://assets/frames/5_nature_emerald.png", "hole": Vector3(0.5, 0.566, 0.334)},
	{"id": "golden_royal", "name": "Royal Crown", "premium": true, "vault": true, "texture": "res://assets/frames/1_golden_royal.png", "hole": Vector3(0.5, 0.566, 0.334)},
	{"id": "mystic_magic", "name": "Mystic Crest", "premium": true, "vault": true, "texture": "res://assets/frames/3_mystic_magic.png", "hole": Vector3(0.5, 0.566, 0.334)},
	{"id": "bronze_warrior", "name": "Bronze Warrior", "premium": true, "vault": true, "texture": "res://assets/frames/1_bronze_warrior.png", "hole": Vector3(0.5, 0.566, 0.334)},
	{"id": "golden_champion", "name": "Golden Champion", "premium": true, "vault": true, "texture": "res://assets/frames/3_golden_champion.png", "hole": Vector3(0.5, 0.566, 0.334)},
	{"id": "ruby_crown", "name": "Crimsonite Crown", "premium": true, "achievement": "ruby_keeper", "texture": "res://assets/frames/ruby_crown.png", "hole": Vector3(0.5, 0.566, 0.334)},
	{"id": "sapphire_star", "name": "Marblite Star", "premium": true, "achievement": "frost_lord", "texture": "res://assets/frames/sapphire_star.png", "hole": Vector3(0.5, 0.566, 0.334)},
	{"id": SOVEREIGN, "name": "Sovereign Crown", "premium": true, "shop": ShopStore.SOVEREIGN_CROWN, "texture": "res://assets/frames/sovereign/frame.png", "hole": Vector3(0.5, 0.5443, 0.259)},
]

## For testing only: true opens every frame. On only in the tester's
## build (BuildKind): frames are earned (by achievement or level).
static var unlock_all := BuildKind.is_unlocked()


static func find(id: String) -> Dictionary:
	for frame: Dictionary in FRAMES:
		if frame["id"] == id:
			return frame
	return FRAMES[0]


## A theme frame is earned by its achievement (Ruby Crown: Ruby Keeper;
## Sapphire Star: Frost Lord); the everyday frames
## open after level 20; the crest frames once found in a Vault chest
## ([param vault_prizes]). "No frame" is always allowed.
static func is_unlocked(id: String, tracker: AchievementTracker = null, highest_level: int = 0, vault_prizes: PackedStringArray = PackedStringArray()) -> bool:
	var frame := find(id)
	if frame["id"] != id:
		return false
	# Shop frames are only ever the player's (testing flags don't open them).
	if frame.has("shop"):
		return ShopStore.player_has(String(frame["shop"]))
	if unlock_all or (not frame.has("achievement") and not frame.has("level") and not frame.has("vault")):
		return true
	if frame.has("vault"):
		return vault_prizes.has(id)
	if frame.has("level"):
		return highest_level >= int(frame["level"])
	return tracker != null and tracker.is_unlocked(String(frame["achievement"]))


## The frame to show: the chosen one if it is unlocked, else none.
static func resolve(id: String, tracker: AchievementTracker = null, highest_level: int = 0, vault_prizes: PackedStringArray = PackedStringArray()) -> String:
	# A frame no longer in the game (e.g. Black Crystal, removed) is no frame.
	if find(id)["id"] != id:
		return NONE
	return id if is_unlocked(id, tracker, highest_level, vault_prizes) else NONE


## What opens [param id], for a locked tile: "Clear level 20" or
## "Earn Crimsonite Keeper".
static func unlock_hint(id: String) -> String:
	var frame := find(id)
	if frame.has("level"):
		return "Clear level %d" % int(frame["level"])
	if frame.has("shop"):
		return "In the Shop, or a %d-day streak" % ShopStore.CROWN_STREAK
	if frame.has("vault"):
		return "Find in a Vault chest"
	var earn := achievement_for(id)
	return "Earn %s" % earn["title"] if not earn.is_empty() else ""


## The achievement that earns [param id] ({} for none).
static func achievement_for(id: String) -> Dictionary:
	var wanted := String(find(id).get("achievement", ""))
	for definition: Dictionary in AchievementTracker.DEFINITIONS:
		if definition["id"] == wanted:
			return definition
	return {}
