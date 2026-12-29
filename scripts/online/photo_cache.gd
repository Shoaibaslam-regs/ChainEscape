class_name PhotoCache
extends RefCounted
## Players' own photos, shared through Firestore (free plan: no file storage,
## so each small WebP photo sits in a document as text):
##   photos/{uid}            {data: base64 WebP, updated: version, reports}
##   photos/{uid}/reports/{reporter}   {at, reason}: one report per player
## A photo reported by HIDE_AT players is hidden for everyone; one the player
## reported is hidden for them at once. Fetched photos are kept on the phone
## by version, so each is downloaded once.

const HIDE_AT := 3
## Why a photo is reported: [id, the words shown]. The ids are also in
## firebase/firestore.rules.
const REASONS: Array[Array] = [
	["nudity", "Nudity or sexual"],
	["violence", "Violence or gore"],
	["hate", "Hate or bullying"],
	["private", "Personal information"],
	["spam", "Spam or scam"],
	["other", "Something else"],
]
const FOLDER := "user://photos/"
const HIDDEN_PATH := "user://photo_hidden.cfg"
const UPLOADED_PATH := "user://photo_uploaded.cfg"

static var client: FirebaseClient
## TEST: replaces the files' places.
static var folder := FOLDER
static var hidden_path := HIDDEN_PATH
static var uploaded_path := UPLOADED_PATH

static var _memory: Dictionary[String, Texture2D] = {}
static var _waiting: Dictionary[String, Array] = {}


static func key(uid: String, version: int) -> String:
	return "%s_%d" % [uid.validate_filename(), version]


## Gives [param give] the photo of [param uid] (version [param version]), or
## null: none, hidden, reported, offline.
static func fetch(uid: String, version: int, give: Callable) -> void:
	if uid.is_empty() or version <= 0 or is_hidden(uid):
		give.call(null)
		return
	var name := key(uid, version)
	if _memory.has(name):
		give.call(_memory[name])
		return
	var file := folder + name + ".webp"
	if FileAccess.file_exists(file):
		var texture := texture_of(FileAccess.get_file_as_bytes(file))
		if texture != null:
			_memory[name] = texture
		give.call(texture)
		return
	if _waiting.has(name):
		_waiting[name].append(give)
		return
	_waiting[name] = [give]
	var texture: Texture2D = null
	if client != null and client.is_configured():
		var doc: Variant = await client.get_doc("photos/" + uid)
		if doc is Dictionary and int(doc.get("reports", 0)) < HIDE_AT and int(doc.get("updated", 0)) == version:
			var bytes := Marshalls.base64_to_raw(String(doc.get("data", "")))
			texture = texture_of(bytes)
			if texture != null:
				DirAccess.make_dir_recursive_absolute(folder)
				var out := FileAccess.open(file, FileAccess.WRITE)
				if out != null:
					out.store_buffer(bytes)
				_memory[name] = texture
	for each: Callable in _waiting[name]:
		if each.is_valid():
			each.call(texture)
	_waiting.erase(name)


static func texture_of(bytes: PackedByteArray) -> Texture2D:
	var image := ProfilePhoto.decode(bytes)
	return ImageTexture.create_from_image(image) if image != null else null


# --- The own photo going up ----------------------------------------------------------

## Sends the own photo when it changed since the last time (true: online
## copy up to date).
static func upload_own() -> bool:
	if not ProfilePhoto.exists() or client == null or not client.is_configured():
		return false
	var version := ProfilePhoto.version()
	var saved := ConfigFile.new()
	saved.load(uploaded_path)
	if int(saved.get_value("photo", "version", 0)) == version and String(saved.get_value("photo", "uid", "")) == client.uid:
		return true
	if not await client.ensure_signed_in():
		return false
	var data := Marshalls.raw_to_base64(FileAccess.get_file_as_bytes(ProfilePhoto.path))
	if not await client.set_fields("photos/" + client.uid, {"data": data, "updated": version}):
		return false
	saved.set_value("photo", "version", version)
	saved.set_value("photo", "uid", client.uid)
	saved.save(uploaded_path)
	Analytics.event("photo_upload")
	return true


# --- Reports -------------------------------------------------------------------------

static func is_hidden(uid: String) -> bool:
	var saved := ConfigFile.new()
	saved.load(hidden_path)
	return saved.has_section_key("hidden", uid.validate_filename())


static func is_reason(reason: String) -> bool:
	return REASONS.any(func(pair: Array) -> bool: return pair[0] == reason)


## Hides [param uid]'s photo here at once and counts one report online, with
## its [param reason] (once per player; Firestore refuses a second).
static func report(uid: String, reason: String = "other") -> bool:
	if not is_reason(reason):
		reason = "other"
	Analytics.event("photo_report", {"reason": reason})
	var saved := ConfigFile.new()
	saved.load(hidden_path)
	saved.set_value("hidden", uid.validate_filename(), true)
	saved.save(hidden_path)
	for name: String in _memory.keys():
		if name.begins_with(uid.validate_filename() + "_"):
			_memory.erase(name)
	if client == null or not client.is_configured() or not await client.ensure_signed_in() or uid == client.uid:
		return false
	var at := int(Time.get_unix_time_from_system())
	return await client.commit([
		{"update": {"name": client.doc_name("photos/%s/reports/%s" % [uid, client.uid]), "fields": FirebaseClient.to_fields({"at": at, "reason": reason})}, "currentDocument": {"exists": false}},
		{"transform": {"document": client.doc_name("photos/" + uid), "fieldTransforms": [{"fieldPath": "reports", "increment": FirebaseClient.to_value(1)}]}},
	])


## TEST: forgets the photos kept in memory.
static func forget() -> void:
	_memory.clear()
	_waiting.clear()
