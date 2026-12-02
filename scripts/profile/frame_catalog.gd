class_name FrameCatalog
extends RefCounted
## Premium animated frames around the player's badge (profile, home and,
## later, the leaderboard). Each frame is one painting brought to life by
## AnimatedFrame. "hole" is the round opening in the painting where the
## badge sits: centre x, centre y and radius, in 0..1 picture space.

const NONE := "none"

const FRAMES: Array[Dictionary] = [
	{"id": NONE, "name": "No frame"},
	{"id": "dragon", "name": "Frost Dragon", "premium": true, "texture": "res://assets/frames/dragon_frame.png", "hole": Vector3(0.49, 0.53, 0.27)},
	{"id": "deer", "name": "Crystal Deer", "premium": true, "texture": "res://assets/frames/deer_frame.png", "hole": Vector3(0.5, 0.47, 0.32)},
]

## TEMPORARY, for testing: every premium frame is open. TODO before release:
## set this to false and unlock frames through the premium purchase.
static var unlock_all := true


static func find(id: String) -> Dictionary:
	for frame: Dictionary in FRAMES:
		if frame["id"] == id:
			return frame
	return FRAMES[0]


## Premium frames need the premium purchase (not built yet).
static func is_unlocked(id: String, has_premium: bool = false) -> bool:
	var frame := find(id)
	if frame["id"] != id:
		return false
	return not frame.get("premium", false) or has_premium or unlock_all


## The frame to show: the chosen one if it is unlocked, else none.
static func resolve(id: String, has_premium: bool = false) -> String:
	return id if is_unlocked(id, has_premium) else NONE
