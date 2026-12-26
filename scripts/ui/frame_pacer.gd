class_name FramePacer
extends Node
## Saves the battery: the game draws at the phone's full speed (60, 90 or 120
## pictures a second) only while something is going on, and at IDLE_FPS while
## the player just looks at the screen. Every idle effect (embers, stars,
## glows, the crown) is made for 24 to 30 pictures a second, so nothing looks
## different.
##
## A touch always wakes it; what plays by itself (a level's entrance, a chest
## opening) calls [method wake] with how long it lasts.

const IDLE_FPS := 30
## Full speed goes on this long after the last touch (flings, exits, pops).
const TOUCH_SECONDS := 2.5

static var _current: FramePacer
## Off where there is no display (tests run as fast as they can).
var _paces := DisplayServer.get_name() != "headless"
var _awake_until: int = 0


func _enter_tree() -> void:
	_current = self
	# Counts and listens whatever is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	if _current == self:
		_current = null
	Engine.max_fps = 0


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask == 0:
		return
	wake(TOUCH_SECONDS)


## Full speed for at least [param seconds] from now.
static func wake(seconds: float) -> void:
	if _current == null:
		return
	_current._awake_until = maxi(_current._awake_until, Time.get_ticks_msec() + int(seconds * 1000.0))
	_current._pace()


static func is_awake() -> bool:
	return _current == null or Time.get_ticks_msec() < _current._awake_until


func _process(_delta: float) -> void:
	_pace()


func _pace() -> void:
	# Awake: no limit. A limit at the screen's own rate (90) fights its
	# timing on Android and drops to about 60 (measured on a Galaxy A05s).
	var wanted := 0 if not _paces or is_awake() else IDLE_FPS
	if Engine.max_fps != wanted:
		Engine.max_fps = wanted
