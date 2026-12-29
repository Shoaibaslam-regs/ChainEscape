class_name Analytics
extends RefCounted
## What players do, sent to Firebase Analytics (Google Analytics 4) through
## the Android bridge (android_plugins/firebase_bridge), and crash notes for
## Crashlytics. On a PC, in the editor and in tests there is no bridge: events
## are only kept in [member sent] (the last few, for the tests).
##
## Nothing personal is sent: no names, photos or e-mail; ids are the game's own
## (level numbers, product ids). The player can turn it off in Settings.
##
## Event names follow Google's (level_start, level_end, earn_virtual_currency,
## spend_virtual_currency, purchase, screen_view) where one fits, so the
## Firebase reports know them.

const BRIDGE := "FirebaseBridge"
## Google's limits: names up to 40 characters, up to 25 values per event,
## text values up to 100 characters.
const MAX_NAME := 40
const MAX_PARAMS := 25
const MAX_TEXT := 100
const KEEP := 40

static var _bridge: Object
static var _enabled := false
## Catches script errors for Crashlytics (phones only: see setup).
static var logger: CrashLogger
## The last events (newest last): {"name", "params"}. For the tests.
static var sent: Array[Dictionary] = []


## Called once at start: [param enabled] is the player's choice (Settings).
static func setup(enabled: bool) -> void:
	if _bridge == null and Engine.has_singleton(BRIDGE):
		_bridge = Engine.get_singleton(BRIDGE)
	set_enabled(enabled)
	# On a phone build, script errors become non-fatal crash reports. (Not
	# on a PC: the tests raise errors on purpose.)
	if _bridge != null:
		watch_errors()
	# Test phones are marked, so their play can be left out of the reports.
	set_property("build", "release" if not OS.is_debug_build() else ("tester" if BuildKind.is_unlocked() else "locked"))


static func set_enabled(enabled: bool) -> void:
	_enabled = enabled
	if _bridge != null:
		_bridge.call("set_enabled", enabled)


static func is_enabled() -> bool:
	return _enabled


## True on a phone build that has the bridge (Gradle builds).
static func has_bridge() -> bool:
	return _bridge != null


## One event: [param name] in snake_case, [param params] text, whole numbers,
## decimals or true/false.
static func event(name: String, params: Dictionary = {}) -> void:
	name = name.substr(0, MAX_NAME)
	var clean := {}
	for key: Variant in params:
		if clean.size() >= MAX_PARAMS:
			break
		var value: Variant = params[key]
		if value is String or value is StringName:
			value = String(value).substr(0, MAX_TEXT)
		elif not (value is int or value is float or value is bool):
			value = str(value).substr(0, MAX_TEXT)
		clean[String(key).substr(0, MAX_NAME)] = value
	sent.append({"name": name, "params": clean})
	if sent.size() > KEEP:
		sent.pop_front()
	if _enabled and _bridge != null:
		_bridge.call("log_event", name, clean)


## A fact about the player that stays until changed (build, theme...).
static func set_property(name: String, value: String) -> void:
	if _bridge != null:
		_bridge.call("set_user_property", name.substr(0, 24), value.substr(0, 36))


## The screen now shown (also named in crash reports).
static func screen(name: String) -> void:
	sent.append({"name": "screen_view", "params": {"screen_name": name}})
	if sent.size() > KEEP:
		sent.pop_front()
	if _enabled and _bridge != null:
		_bridge.call("set_screen", name)


## A note kept with the next crash report.
static func note(message: String) -> void:
	if _enabled and _bridge != null:
		_bridge.call("crash_log", message)


## A problem that did not crash the game (sent as a non-fatal report).
## [param frames]: "function|file|line" each, newest first (where it
## happened; Crashlytics groups reports by it).
static func error(message: String, frames: PackedStringArray = PackedStringArray()) -> void:
	if frames.is_empty():
		var stack := get_stack()
		for index: int in range(1, stack.size()):
			frames.append("%s|%s|%d" % [stack[index]["function"], stack[index]["source"], stack[index]["line"]])
	if _enabled and _bridge != null:
		if logger != null:
			logger.sending = true
		_bridge.call("record_error", message.substr(0, 1000), frames)
		if logger != null:
			logger.sending = false


## Starts catching script and engine errors (once).
static func watch_errors() -> void:
	if logger == null:
		logger = CrashLogger.new()
		OS.add_logger(logger)


## Sends the errors the logger caught (on the main thread).
static func flush_errors() -> void:
	if logger == null:
		return
	for entry: Array in logger.take_pending():
		error(String(entry[0]), entry[1])


## TEST builds: a Java crash, to check that crash reports arrive.
static func test_crash() -> void:
	if _bridge != null:
		_bridge.call("test_crash")


## TEST: the newest event called [param name] (empty if none).
static func last(name: String) -> Dictionary:
	for index: int in range(sent.size() - 1, -1, -1):
		if sent[index]["name"] == name:
			return sent[index]
	return {}
