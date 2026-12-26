class_name PlayerLook
extends Control
## A player's avatar in their frame, moving as it does on Home and Profile
## (AnimatedFrame; still for reduced motion): the leaderboard shows many at
## once. The pictures load in the background; [signal ready_to_show] tells
## when they are in.

signal ready_to_show

const CREAM := Color("FFF1D6")
const RING := Color("E8B04C")

## Pictures stay in memory while a leaderboard is open (see let_go).
static var _kept: Dictionary[String, Texture2D] = {}

var avatar_id := ""
var frame_id := FrameCatalog.NONE

var _avatar := TextureRect.new()
var _frame := AnimatedFrame.new()
var _loading := 0
var _shown := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_avatar.stretch_mode = TextureRect.STRETCH_SCALE
	_avatar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_avatar)
	_frame.name = "Frame"
	add_child(_frame)
	resized.connect(_layout)


## [param player]: whose look it is (their "id", "photo" version, "me"),
## for a player's own photo.
func dress(avatar: String, frame: String, player: Dictionary = {}) -> void:
	avatar_id = avatar
	frame_id = String(FrameCatalog.find(frame)["id"])
	_shown += 1
	_loading = 1
	_avatar.material = null
	_avatar.texture = null
	_frame.frame_id = FrameCatalog.NONE
	var picture := ""
	for entry: Dictionary in AvatarCatalog.AVATARS:
		if entry["id"] == avatar:
			picture = entry["texture"]
	if avatar == AvatarCatalog.PHOTO:
		_avatar.texture = AvatarCatalog.BADGE_TEXTURE
		if player.get("me", false) or not player.has("id"):
			_show_photo(ProfilePhoto.texture())
		else:
			_loading += 1
			var now := _shown
			PhotoCache.fetch(String(player["id"]), int(player.get("photo", 0)), func(texture: Texture2D) -> void:
				if now == _shown and is_instance_valid(self):
					_show_photo(texture)
					_one_in())
	elif picture.is_empty():
		_avatar.texture = AvatarCatalog.BADGE_TEXTURE
	else:
		_fetch(picture, func(texture: Texture2D) -> void:
			_avatar.texture = texture
			_avatar.material = _circle())
	if frame_id != FrameCatalog.NONE:
		_fetch(String(FrameCatalog.find(frame_id)["texture"]), func(_texture: Texture2D) -> void:
			# In memory now, so the frame takes it at once.
			_frame.frame_id = frame_id)
	_layout()
	_one_in()


func _show_photo(texture: Texture2D) -> void:
	if texture == null:
		return
	_avatar.texture = texture
	_avatar.material = _circle()


func get_frame() -> AnimatedFrame:
	return _frame


func is_ready_to_show() -> bool:
	return _loading <= 0


## Forgets the pictures no screen needs any more.
static func let_go() -> void:
	_kept.clear()


static var _circle_material: ShaderMaterial


static func _circle() -> ShaderMaterial:
	if _circle_material == null:
		_circle_material = ShaderMaterial.new()
		_circle_material.shader = AvatarCatalog.CIRCLE
	return _circle_material


func _fetch(path: String, give: Callable) -> void:
	if _kept.has(path):
		give.call(_kept[path])
		return
	_loading += 1
	var now := _shown
	SoftLoader.fetch(path, self, func(texture: Texture2D) -> void:
		_kept[path] = texture
		# Dressed as somebody else meanwhile?
		if now == _shown:
			give.call(texture)
			_one_in())


func _one_in() -> void:
	_loading -= 1
	if _loading <= 0:
		queue_redraw()
		ready_to_show.emit()


## The opening of the frame, where the avatar sits.
func _hole() -> Vector3:
	var frame := FrameCatalog.find(frame_id)
	return frame["hole"] if frame.has("hole") else Vector3(0.5, 0.5, 0.41)


func _layout() -> void:
	var side := minf(size.x, size.y)
	var hole := _hole()
	_frame.position = Vector2.ZERO
	_frame.size = Vector2.ONE * side
	_avatar.size = Vector2.ONE * hole.z * 2.0 * side
	_avatar.position = Vector2(hole.x, hole.y) * side - _avatar.size * 0.5
	queue_redraw()


func _draw() -> void:
	var side := minf(size.x, size.y)
	var hole := _hole()
	var middle := Vector2(hole.x, hole.y) * side
	var radius := hole.z * side
	if frame_id == FrameCatalog.SOVEREIGN:
		var opening := SovereignFrame.OPENING
		draw_rect(Rect2(opening.position * side, opening.size * side), SovereignFrame.VELVET)
		draw_arc(middle, radius, 0.0, TAU, 48, Color("C9973A"), maxf(radius * 0.03, 1.0), true)
	elif FrameCatalog.find(frame_id).has("premium"):
		# Square frames: cream behind the whole opening.
		draw_rect(Rect2(middle - Vector2.ONE * radius * 1.08, Vector2.ONE * radius * 2.16), CREAM)
	else:
		draw_circle(middle, radius, CREAM, true, -1.0, true)
		if frame_id == FrameCatalog.NONE:
			draw_arc(middle, radius * 1.02, 0.0, TAU, 48, RING, maxf(radius * 0.07, 2.0), true)
