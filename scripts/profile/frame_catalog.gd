class_name FrameCatalog
extends RefCounted
## Premium animated frames around the player's badge (profile, home and,
## later, the leaderboard). Each frame is one painting brought to life by
## AnimatedFrame. "hole" is the round opening in the painting where the
## badge sits: centre x, centre y and radius, in 0..1 picture space.
## "achievement": the achievement that earns it (AchievementTracker);
## "level": the level to clear to open it (the five everyday frames, 20).

const NONE := "none"

const FRAMES: Array[Dictionary] = [
	{"id": NONE, "name": "No frame"},
	{"id": "royal_gold", "name": "Royal Gold", "level": 20, "texture": "res://assets/frames/frame_1_royal_gold.png", "hole": Vector3(0.5, 0.52, 0.32)},
	{"id": "neon_glow", "name": "Neon Glow", "level": 20, "texture": "res://assets/frames/frame_2_neon_glow.png", "hole": Vector3(0.498, 0.518, 0.32)},
	{"id": "galaxy", "name": "Galaxy Stars", "level": 20, "texture": "res://assets/frames/frame_3_galaxy_stars.png", "hole": Vector3(0.5, 0.52, 0.325)},
	{"id": "laurel", "name": "Laurel Champion", "level": 20, "texture": "res://assets/frames/frame_4_laurel_champion.png", "hole": Vector3(0.5, 0.518, 0.325)},
	{"id": "fire_ring", "name": "Fire Ring", "level": 20, "texture": "res://assets/frames/frame_5_fire_ring.png", "hole": Vector3(0.5, 0.52, 0.325)},
	{"id": "deer", "name": "Crystal Deer", "premium": true, "achievement": "ruby_keeper", "texture": "res://assets/frames/deer_frame.png", "hole": Vector3(0.5, 0.47, 0.32)},
	{"id": "owl", "name": "Onyx Owl", "premium": true, "achievement": "night_watch", "texture": "res://assets/frames/owl_frame.png", "hole": Vector3(0.5, 0.46, 0.31)},
	{"id": "dragon", "name": "Frost Dragon", "premium": true, "achievement": "frost_lord", "texture": "res://assets/frames/dragon_frame.png", "hole": Vector3(0.49, 0.53, 0.27)},
]

## TEMPORARY, for testing: every premium frame is open. TODO before release:
## set this to false: frames are then earned by their achievement.
static var unlock_all := true


static func find(id: String) -> Dictionary:
	for frame: Dictionary in FRAMES:
		if frame["id"] == id:
			return frame
	return FRAMES[0]


## A theme frame is earned by its achievement (Crystal Deer: Ruby Keeper;
## Onyx Owl: Night Watch; Frost Dragon: Frost Lord); the everyday frames
## open after level 20. "No frame" is always allowed.
static func is_unlocked(id: String, tracker: AchievementTracker = null, highest_level: int = 0) -> bool:
	var frame := find(id)
	if frame["id"] != id:
		return false
	if unlock_all or (not frame.has("achievement") and not frame.has("level")):
		return true
	if frame.has("level"):
		return highest_level >= int(frame["level"])
	return tracker != null and tracker.is_unlocked(String(frame["achievement"]))


## The frame to show: the chosen one if it is unlocked, else none.
static func resolve(id: String, tracker: AchievementTracker = null, highest_level: int = 0) -> String:
	return id if is_unlocked(id, tracker, highest_level) else NONE


## What opens [param id], for a locked tile: "Clear level 20" or
## "Earn Night Watch".
static func unlock_hint(id: String) -> String:
	var frame := find(id)
	if frame.has("level"):
		return "Clear level %d" % int(frame["level"])
	var earn := achievement_for(id)
	return "Earn %s" % earn["title"] if not earn.is_empty() else ""


## The achievement that earns [param id] ({} for none).
static func achievement_for(id: String) -> Dictionary:
	var wanted := String(find(id).get("achievement", ""))
	for definition: Dictionary in AchievementTracker.DEFINITIONS:
		if definition["id"] == wanted:
			return definition
	return {}
