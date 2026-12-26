class_name AvatarCatalog
extends RefCounted
## The player's picture: a plain player portrait (default) or one of 12 avatars,
## trimmed to a circle with nothing behind it. Avatars (and the
## 5 level frames) open once the player has cleared level 20.

const BADGE := ""
## The player's own picture (ProfilePhoto), open to everyone once uploaded.
const PHOTO := "photo"
const UNLOCK_LEVEL := 20
const BADGE_TEXTURE := preload("res://assets/icons/avatar_default.svg")
const CIRCLE := preload("res://assets/shaders/avatar_circle.gdshader")

const AVATARS: Array[Dictionary] = [
	{"id": "boy_red_hoodie", "texture": "res://assets/avatars/01_boy_red_hoodie.png"},
	{"id": "boy_blue_cap", "texture": "res://assets/avatars/02_boy_blue_cap_thumbsup.png"},
	{"id": "boy_glasses", "texture": "res://assets/avatars/03_boy_glasses_green.png"},
	{"id": "boy_black_hoodie", "texture": "res://assets/avatars/04_boy_black_hoodie.png"},
	{"id": "girl_pink_bow", "texture": "res://assets/avatars/05_girl_pink_bow.png"},
	{"id": "girl_bun_peace", "texture": "res://assets/avatars/06_girl_bun_peace.png"},
	{"id": "girl_flower", "texture": "res://assets/avatars/07_girl_flower_yellow.png"},
	{"id": "girl_crown", "texture": "res://assets/avatars/08_girl_princess_crown.png"},
	{"id": "boy_backpack", "texture": "res://assets/avatars/09_boy_backpack_green.png"},
	{"id": "boy_sunglasses", "texture": "res://assets/avatars/10_boy_sunglasses.png"},
	{"id": "girl_pink_cap", "texture": "res://assets/avatars/11_girl_pink_cap_wink.png"},
	{"id": "girl_ponytail", "texture": "res://assets/avatars/12_girl_ponytail_purple.png"},
]

## For testing only: true opens every avatar. On only in the tester's
## build (BuildKind): avatars open after level 20.
static var unlock_all := BuildKind.is_unlocked()


static func exists(id: String) -> bool:
	if id == PHOTO:
		return ProfilePhoto.exists()
	return id == BADGE or AVATARS.any(func(avatar: Dictionary) -> bool: return avatar["id"] == id)


## Avatars open once level [constant UNLOCK_LEVEL] is cleared.
static func is_unlocked(id: String, highest_level: int) -> bool:
	if not exists(id):
		return false
	return id == BADGE or id == PHOTO or unlock_all or highest_level >= UNLOCK_LEVEL


static func resolve(id: String, highest_level: int) -> String:
	return id if is_unlocked(id, highest_level) else BADGE


## Shows [param id] in [param rect]: the avatar in its circle, or the default portrait.
## [param soon]: loaded in the background and faded in (a list of them).
static func apply_to(rect: TextureRect, id: String, soon: bool = false) -> void:
	if id == PHOTO and ProfilePhoto.texture() != null:
		rect.texture = ProfilePhoto.texture()
		var disc := ShaderMaterial.new()
		disc.shader = CIRCLE
		rect.material = disc
		return
	for avatar: Dictionary in AVATARS:
		if avatar["id"] == id:
			if soon:
				rect.texture = null
				SoftLoader.fetch(avatar["texture"], rect, func(picture: Texture2D) -> void:
					rect.texture = picture
					SoftLoader.fade_in(rect))
			else:
				rect.texture = load(avatar["texture"])
			var circle := ShaderMaterial.new()
			circle.shader = CIRCLE
			rect.material = circle
			return
	rect.texture = BADGE_TEXTURE
	rect.material = null
