class_name CrashLogger
extends Logger
## Catches the game's script and engine errors (push_error, failed calls,
## null access...) and hands them to Analytics, which sends each as a
## non-fatal Crashlytics report with its GDScript backtrace. Errors can come
## from any thread: they are queued here and sent on the main thread.
##
## Each place (file:line) is reported once per session, and at most
## MAX_PER_SESSION in all, so a broken loop cannot flood the reports.

const MAX_PER_SESSION := 25
## Frames kept from a backtrace (newest first).
const MAX_FRAMES := 12

var _mutex := Mutex.new()
var _seen: Dictionary[String, bool] = {}
var _pending: Array[Array] = []
var _flush_queued := false
## Errors raised while sending one are not sent again.
var sending := false


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING or sending:
		return
	var message := rationale if not rationale.is_empty() else code
	var frames := PackedStringArray()
	for backtrace: ScriptBacktrace in script_backtraces:
		if backtrace == null or backtrace.is_empty():
			continue
		for index: int in mini(backtrace.get_frame_count(), MAX_FRAMES):
			frames.append("%s|%s|%d" % [backtrace.get_frame_function(index), backtrace.get_frame_file(index), backtrace.get_frame_line(index)])
		break
	# Engine (C++) errors without a script backtrace: where in the engine.
	if frames.is_empty():
		frames.append("%s|%s|%d" % [function, file, line])
	var key := frames[0]
	_mutex.lock()
	var take := not _seen.has(key) and _seen.size() < MAX_PER_SESSION
	if take:
		_seen[key] = true
		_pending.append([message, frames])
	var queue := take and not _flush_queued
	if queue:
		_flush_queued = true
	_mutex.unlock()
	if queue:
		Analytics.flush_errors.call_deferred()


## The errors caught since the last call: [message, frames] each.
func take_pending() -> Array[Array]:
	_mutex.lock()
	var taken := _pending.duplicate()
	_pending.clear()
	_flush_queued = false
	_mutex.unlock()
	return taken


## How many different errors were caught this session.
func count() -> int:
	_mutex.lock()
	var seen := _seen.size()
	_mutex.unlock()
	return seen
