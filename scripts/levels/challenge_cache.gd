class_name ChallengeCache
extends RefCounted
## The Daily boards, built once and kept.

## The twists the player has met: the Daily uses only these. Boards
## are kept per set, so meeting a new twist brings it in.
var known_twists: Array[String] = LevelSequence.TWIST_ORDER.duplicate()
var _levels: Dictionary[String, LevelData] = {}
var _tasks: Dictionary[String, int] = {}
var _mutex := Mutex.new()


func daily(date_key: String) -> LevelData:
	var known := known_twists.duplicate()
	return _level("daily:%s:%s" % [date_key, ",".join(known)], func() -> LevelData: return DailyChallenge.level_for(date_key, known))


func is_ready(key: String) -> bool:
	_mutex.lock()
	var ready := _levels.has(key)
	_mutex.unlock()
	return ready


## Waits for every background build (call before quitting).
func finish() -> void:
	for key: String in _tasks.keys():
		WorkerThreadPool.wait_for_task_completion(_tasks[key])
	_tasks.clear()


func _level(key: String, build: Callable) -> LevelData:
	if _tasks.has(key):
		WorkerThreadPool.wait_for_task_completion(_tasks[key])
		_tasks.erase(key)
	if not is_ready(key):
		_store(key, build.call())
	_mutex.lock()
	var level: LevelData = _levels.get(key)
	_mutex.unlock()
	return level


func _store(key: String, level: LevelData) -> void:
	_mutex.lock()
	_levels[key] = level
	_mutex.unlock()

