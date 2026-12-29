class_name ProfilePhoto
extends RefCounted
## The player's own picture as their avatar: picked from the phone, cut to a
## square around its middle, made small (SIZE px) and saved compressed, at
## most MAX_SHARE of the picked file's size (and MAX_BYTES). Other players
## see it through PhotoCache (Firestore).

const PATH := "user://profile_photo.webp"
const SIZE := 256
## Very busy pictures may be saved smaller to stay within MAX_SHARE.
const MIN_SIZE := 96
## The saved photo is at most this share of the picked file.
const MAX_SHARE := 0.10
## Small enough to sit in a Firestore document as text.
const MAX_BYTES := 30000
const QUALITIES: Array[float] = [0.82, 0.7, 0.58, 0.45, 0.32]

## Cached texture (cleared when the photo changes).
static var _texture: Texture2D
## TEST: replaces the save path.
static var path := PATH
## Where the player's yes to the photo rules is kept.
const TERMS_PATH := "user://photo_terms.cfg"
## TEST: replaces the place of the yes.
static var terms_path := TERMS_PATH
## The rules shown once, before the first photo is picked.
const RULES: Array[String] = [
	"Other players will see your photo.",
	"No nudity, violence, hate or rude gestures.",
	"No phone numbers, addresses or ID cards.",
	"Only your own picture: not someone else's.",
	"Reported photos are hidden.",
]


## Has the player agreed to the photo rules?
static func has_agreed() -> bool:
	var saved := ConfigFile.new()
	return saved.load(terms_path) == OK and bool(saved.get_value("photo", "agreed", false))


static func agree() -> void:
	var saved := ConfigFile.new()
	saved.set_value("photo", "agreed", true)
	saved.set_value("photo", "at", int(Time.get_unix_time_from_system()))
	saved.save(terms_path)


static func exists() -> bool:
	return FileAccess.file_exists(path)


static func texture() -> Texture2D:
	if _texture == null and exists():
		var image := Image.new()
		if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
			_texture = ImageTexture.create_from_image(image)
	return _texture


## Changes with every new photo (when it was saved, in seconds).
static func version() -> int:
	return int(FileAccess.get_modified_time(path)) if exists() else 0


static func remove() -> void:
	if exists():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_texture = null


## Can this phone show its own photo picker?
static func can_pick() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)


## Opens the phone's picker; [param done] gets the result of [method save_from_file]
## ({"ok", "original", "saved"}), or nothing when the player cancels.
static func pick(done: Callable) -> void:
	var filters := PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Pictures"])
	DisplayServer.file_dialog_show("Choose a photo", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, filters,
		func(status: bool, paths: PackedStringArray, _filter: int) -> void:
			if status and not paths.is_empty():
				done.call(save_from_file(paths[0])))


static func save_from_file(file: String) -> Dictionary:
	return save_from_bytes(FileAccess.get_file_as_bytes(file))


## Decodes [param bytes] (PNG, JPEG or WebP), cuts the middle square, makes it
## SIZE px and saves it compressed: {"ok", "original", "saved"} (bytes).
static func save_from_bytes(bytes: PackedByteArray) -> Dictionary:
	var result := {"ok": false, "original": bytes.size(), "saved": 0}
	var image := decode(bytes)
	if image == null:
		return result
	var data := compress(square(image), bytes.size())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return result
	file.store_buffer(data)
	file.close()
	_texture = null
	result["ok"] = true
	result["saved"] = data.size()
	return result


static func decode(bytes: PackedByteArray) -> Image:
	if bytes.size() < 12:
		return null
	var image := Image.new()
	var err := ERR_FILE_UNRECOGNIZED
	if bytes[0] == 0x89 and bytes[1] == 0x50:
		err = image.load_png_from_buffer(bytes)
	elif bytes[0] == 0xFF and bytes[1] == 0xD8:
		err = image.load_jpg_from_buffer(bytes)
	elif bytes.slice(0, 4).get_string_from_ascii() == "RIFF" and bytes.slice(8, 12).get_string_from_ascii() == "WEBP":
		err = image.load_webp_from_buffer(bytes)
	return image if err == OK and not image.is_empty() else null


## The middle square, SIZE px.
static func square(image: Image) -> Image:
	var side := mini(image.get_width(), image.get_height())
	var cut := image.get_region(Rect2i((image.get_width() - side) / 2, (image.get_height() - side) / 2, side, side))
	cut.convert(Image.FORMAT_RGB8)
	cut.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	return cut


## Lossy WebP at most MAX_SHARE of [param original] bytes: the quality goes
## down first, then the size (never below MIN_SIZE px).
static func compress(image: Image, original: int) -> PackedByteArray:
	var data := PackedByteArray()
	var picture := image
	while true:
		for quality: float in QUALITIES:
			data = picture.save_webp_to_buffer(true, quality)
			if data.size() <= mini(int(original * MAX_SHARE), MAX_BYTES):
				return data
		var side := roundi(picture.get_width() * 0.8)
		if side < MIN_SIZE:
			return data
		picture = picture.duplicate() as Image
		picture.resize(side, side, Image.INTERPOLATE_LANCZOS)
	return data
