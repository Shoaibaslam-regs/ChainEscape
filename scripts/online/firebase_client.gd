class_name FirebaseClient
extends Node
## Talks to the game's Firebase project over its web (REST) interface: an
## anonymous player account (no login screen; kept on the phone and
## refreshed by itself) and Firestore documents. Every call is awaited and
## answers null / false / -1 when the phone is offline or Firebase says no.
##
## Settings come from res://config/firebase.cfg (tools/firebase_config.py,
## made from google-services.json; not in git).

const CONFIG_PATH := "res://config/firebase.cfg"
const AUTH_PATH := "user://firebase_auth.cfg"
const AUTH_SECTION := "auth"
const SIGN_UP_URL := "https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=%s"
const REFRESH_URL := "https://securetoken.googleapis.com/v1/token?key=%s"
const FIRESTORE_URL := "https://firestore.googleapis.com/v1/"
## A token is renewed this long before it runs out.
const TOKEN_MARGIN_SECONDS := 120
const TIMEOUT_SECONDS := 12.0
## The Android packages registered in Firebase (players, tester).
const PACKAGE := "tech.esworkshop.android.chainescape"
const TESTER_PACKAGE := "tech.esworkshop.android.chainescape.debug"

var project_id := ""
var api_key := ""
var auth_path := AUTH_PATH
var uid := ""

var _id_token := ""
var _refresh_token := ""
var _expires_at := 0
var _signing_in := false


func _init() -> void:
	var file := ConfigFile.new()
	if file.load(CONFIG_PATH) == OK:
		project_id = String(file.get_value("firebase", "project_id", ""))
		api_key = String(file.get_value("firebase", "api_key", ""))


func _ready() -> void:
	_load_auth()


func is_configured() -> bool:
	return not project_id.is_empty() and not api_key.is_empty()


func is_signed_in() -> bool:
	return not uid.is_empty() and not _refresh_token.is_empty()


## Makes sure there is a fresh token: signs in the first time (an anonymous
## account), renews it after that.
func ensure_signed_in() -> bool:
	if not is_configured():
		return false
	while _signing_in:
		await get_tree().process_frame
	if not _id_token.is_empty() and Time.get_unix_time_from_system() < _expires_at - TOKEN_MARGIN_SECONDS:
		return true
	_signing_in = true
	var ok := false
	if not _refresh_token.is_empty():
		ok = await _refresh()
	if not ok:
		ok = await _sign_up()
	_signing_in = false
	return ok


# --- Firestore ------------------------------------------------------------------

## The document at [param path] ("players/abc") as plain values, or null.
func get_doc(path: String) -> Variant:
	var answer: Variant = await _firestore(HTTPClient.METHOD_GET, path, null)
	if not answer is Dictionary or not (answer as Dictionary).has("fields"):
		return null
	return from_fields(answer["fields"])


## Writes the whole document at [param path] from plain [param data].
func set_doc(path: String, data: Dictionary) -> bool:
	var answer: Variant = await _firestore(HTTPClient.METHOD_PATCH, path, {"fields": to_fields(data)})
	return answer is Dictionary and (answer as Dictionary).has("name")


## Writes only the fields in [param data] (others, like a photo's reports, stay).
func set_fields(path: String, data: Dictionary) -> bool:
	var mask := "&".join(Array(data.keys()).map(func(field: String) -> String: return "updateMask.fieldPaths=" + field))
	var answer: Variant = await _firestore(HTTPClient.METHOD_PATCH, path + "?" + mask, {"fields": to_fields(data)})
	return answer is Dictionary and (answer as Dictionary).has("name")


## Several writes at once, all or none (Firestore's commit).
func commit(writes: Array) -> bool:
	return await _firestore(HTTPClient.METHOD_POST, "documents:commit", {"writes": writes}, true) != null


## The full name of the document at [param path], as writes need it.
func doc_name(path: String) -> String:
	return _document_name(path)


## Deletes the document at [param path].
func delete_doc(path: String) -> bool:
	return await _firestore(HTTPClient.METHOD_DELETE, path, null) != null


## Deletes this phone's account (its documents first, by the caller).
func delete_account() -> bool:
	if not await ensure_signed_in():
		return false
	var answer: Array = await _call("https://identitytoolkit.googleapis.com/v1/accounts:delete?key=%s" % api_key, HTTPClient.METHOD_POST, {"idToken": _id_token}, false)
	if int(answer[0]) != 200:
		return false
	uid = ""
	_id_token = ""
	_refresh_token = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(auth_path))
	return true


## The documents a query finds under [param parent] ("" for the top, or a
## document path), each {"id", "data"}; null when it failed.
func run_query(parent: String, query: Dictionary) -> Variant:
	var answer: Variant = await _firestore(HTTPClient.METHOD_POST, _join(parent, ":runQuery"), {"structuredQuery": query})
	if not answer is Array:
		return null
	var found: Array[Dictionary] = []
	for row: Variant in answer:
		if row is Dictionary and (row as Dictionary).has("document"):
			var document: Dictionary = row["document"]
			found.append({"id": String(document["name"]).get_file(), "data": from_fields(document.get("fields", {}))})
	return found


## How many documents a query finds (it is not read: cheap); -1 when it failed.
func count(parent: String, query: Dictionary) -> int:
	var body := {"structuredAggregationQuery": {"structuredQuery": query, "aggregations": [{"alias": "n", "count": {}}]}}
	var answer: Variant = await _firestore(HTTPClient.METHOD_POST, _join(parent, ":runAggregationQuery"), body)
	if not answer is Array or (answer as Array).is_empty():
		return -1
	var result: Variant = (answer as Array)[0].get("result", {}).get("aggregateFields", {}).get("n")
	return int(from_value(result)) if result is Dictionary else -1


## Adds [param by] to a number field in one step (two phones at once both
## count); the new value, or -1.
func increment(path: String, field: String, by: int = 1) -> int:
	var body := {"writes": [{"transform": {"document": _document_name(path), "fieldTransforms": [{"fieldPath": field, "increment": to_value(by)}]}}]}
	var answer: Variant = await _firestore(HTTPClient.METHOD_POST, "documents:commit", body, true)
	if not answer is Dictionary:
		return -1
	var results: Array = answer.get("writeResults", [{}])[0].get("transformResults", [])
	return int(from_value(results[0])) if not results.is_empty() else -1


# --- Queries ----------------------------------------------------------------------

## A query on [param collection], top [param limit] by [param order] (high
## first), with equal-filters [param equal] ({field: value}) and, when set,
## only values above [param above].
static func query(collection: String, order: String, limit: int = 0, equal: Dictionary = {}, above: Variant = null) -> Dictionary:
	var filters: Array = []
	for field: String in equal:
		filters.append({"fieldFilter": {"field": {"fieldPath": field}, "op": "EQUAL", "value": to_value(equal[field])}})
	if above != null:
		filters.append({"fieldFilter": {"field": {"fieldPath": order}, "op": "GREATER_THAN", "value": to_value(above)}})
	var built := {"from": [{"collectionId": collection}]}
	if filters.size() == 1:
		built["where"] = filters[0]
	elif filters.size() > 1:
		built["where"] = {"compositeFilter": {"op": "AND", "filters": filters}}
	# Always high first, also when counting those above: one index (field,
	# order DESC) serves the list, the total and the place.
	built["orderBy"] = [{"field": {"fieldPath": order}, "direction": "DESCENDING"}]
	if limit > 0:
		built["limit"] = limit
	return built


# --- Values -----------------------------------------------------------------------

static func to_value(value: Variant) -> Dictionary:
	match typeof(value):
		TYPE_INT:
			return {"integerValue": str(value)}
		TYPE_FLOAT:
			return {"doubleValue": value}
		TYPE_BOOL:
			return {"booleanValue": value}
		TYPE_STRING, TYPE_STRING_NAME:
			return {"stringValue": String(value)}
		TYPE_NIL:
			return {"nullValue": null}
	return {"stringValue": str(value)}


static func from_value(value: Dictionary) -> Variant:
	if value.has("integerValue"):
		return int(value["integerValue"])
	if value.has("doubleValue"):
		return float(value["doubleValue"])
	if value.has("booleanValue"):
		return bool(value["booleanValue"])
	if value.has("stringValue"):
		return String(value["stringValue"])
	return null


static func to_fields(data: Dictionary) -> Dictionary:
	var fields := {}
	for key: Variant in data:
		fields[String(key)] = to_value(data[key])
	return fields


static func from_fields(fields: Dictionary) -> Dictionary:
	var data := {}
	for key: Variant in fields:
		data[String(key)] = from_value(fields[key])
	return data


# --- Inside -----------------------------------------------------------------------

func _document_name(path: String) -> String:
	return "projects/%s/databases/(default)/documents/%s" % [project_id, path]


func _join(parent: String, verb: String) -> String:
	return "documents" + verb if parent.is_empty() else "documents/" + parent + verb


## One Firestore call; [param path] under documents/ unless [param raw].
## Renews the token once if Firebase says it ran out.
func _firestore(method: int, path: String, body: Variant, raw: bool = false) -> Variant:
	if not await ensure_signed_in():
		return null
	var url := FIRESTORE_URL + "projects/%s/databases/(default)/" % project_id + (path if raw or path.begins_with("documents") else "documents/" + path)
	var answer: Array = await _call(url, method, body, true)
	if int(answer[0]) == 401:
		_id_token = ""
		if not await ensure_signed_in():
			return null
		answer = await _call(url, method, body, true)
	if int(answer[0]) < 200 or int(answer[0]) >= 300:
		if OS.is_debug_build():
			push_warning("Firebase %d on %s: %s" % [answer[0], path, str(answer[1]).left(300)])
		return null
	return answer[1]


## [status, parsed JSON] (status 0: no connection).
func _call(url: String, method: int, body: Variant, signed: bool) -> Array:
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT_SECONDS
	# The secure handshake and the reading run off the main thread, so the
	# screen does not stutter while the game talks to the server.
	http.use_threads = true
	add_child(http)
	var headers := PackedStringArray(["Content-Type: application/json", "X-Android-Package: " + (TESTER_PACKAGE if BuildKind.is_unlocked() else PACKAGE)])
	if signed and not _id_token.is_empty():
		headers.append("Authorization: Bearer " + _id_token)
	var sent := http.request(url, headers, method, "" if body == null else JSON.stringify(body))
	if sent != OK:
		http.queue_free()
		return [0, null]
	var asked := Time.get_ticks_msec()
	var reply: Array = await http.request_completed
	LagLog.note("server %s took %d ms" % [url.get_slice("?", 0).get_file(), Time.get_ticks_msec() - asked])
	http.queue_free()
	if int(reply[0]) != HTTPRequest.RESULT_SUCCESS:
		return [0, null]
	var text := (reply[3] as PackedByteArray).get_string_from_utf8()
	return [int(reply[1]), JSON.parse_string(text) if not text.is_empty() else {}]


func _sign_up() -> bool:
	var answer: Array = await _call(SIGN_UP_URL % api_key, HTTPClient.METHOD_POST, {"returnSecureToken": true}, false)
	if int(answer[0]) != 200 or not answer[1] is Dictionary:
		return false
	var data: Dictionary = answer[1]
	uid = String(data.get("localId", ""))
	_take_token(String(data.get("idToken", "")), String(data.get("refreshToken", "")), int(data.get("expiresIn", "3600")))
	return not uid.is_empty()


func _refresh() -> bool:
	var http_body := {"grant_type": "refresh_token", "refresh_token": _refresh_token}
	var answer: Array = await _call(REFRESH_URL % api_key, HTTPClient.METHOD_POST, http_body, false)
	if int(answer[0]) != 200 or not answer[1] is Dictionary:
		# A refresh token that no longer works (account deleted): start over.
		if int(answer[0]) == 400:
			_refresh_token = ""
		return false
	var data: Dictionary = answer[1]
	uid = String(data.get("user_id", uid))
	_take_token(String(data.get("id_token", "")), String(data.get("refresh_token", _refresh_token)), int(data.get("expires_in", "3600")))
	return true


func _take_token(id_token: String, refresh_token: String, seconds: int) -> void:
	_id_token = id_token
	_refresh_token = refresh_token
	_expires_at = int(Time.get_unix_time_from_system()) + seconds
	var file := ConfigFile.new()
	file.set_value(AUTH_SECTION, "uid", uid)
	file.set_value(AUTH_SECTION, "refresh_token", _refresh_token)
	file.save(auth_path)


func _load_auth() -> void:
	var file := ConfigFile.new()
	if file.load(auth_path) != OK:
		return
	uid = String(file.get_value(AUTH_SECTION, "uid", ""))
	_refresh_token = String(file.get_value(AUTH_SECTION, "refresh_token", ""))
