class_name LagLog
extends Node
## Tester builds only: when user://lag_log exists, writes "LAG|..." lines to
## the log: each tap, every frame slower than SLOW_MS (with the time since the
## last tap), each screen opening and each server call, so a delay felt on
## the phone can be traced to its cause.

const FLAG := "user://lag_log"
const SLOW_MS := 34

static var _current: LagLog
var _tap_usec: int = 0
var _last_usec: int = 0


static func wanted() -> bool:
	return BuildKind.is_unlocked() and FileAccess.file_exists(FLAG)


static func note(text: String) -> void:
	if _current != null:
		print("LAG|%s|%s" % [_current._since_tap(), text])


func _enter_tree() -> void:
	_current = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_usec = Time.get_ticks_usec()


func _exit_tree() -> void:
	if _current == self:
		_current = null


func _input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.is_pressed():
		_tap_usec = Time.get_ticks_usec()
		print("LAG|tap")


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last_usec) / 1000
	_last_usec = now
	if ms > SLOW_MS:
		print("LAG|%s|slow frame %d ms: process %d ms, draw calls %d, objects %d, nodes %d" % [_since_tap(), ms,
			int(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])


func _since_tap() -> String:
	if _tap_usec == 0:
		return "-"
	return "+%dms" % ((Time.get_ticks_usec() - _tap_usec) / 1000)
