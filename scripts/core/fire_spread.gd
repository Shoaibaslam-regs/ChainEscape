class_name FireSpread
extends RefCounted
## Burning Arrows: the fire's rules, kept apart from how it looks (BoardView
## shows it, GameScreen ends the level). Pure logic, run by advance().
##
## Fire spreads only along the links set in the level (never to whatever
## stands nearby): every [member FireRules.delay] seconds a burning arrow
## sets its next linked arrow alight, in the order the links are listed,
## skipping any that are already burning or have left. A newly lit arrow
## burns and spreads in turn (its own timer starts when it catches; one
## already burning never restarts). An arrow that leaves the board is put
## out: it stops spreading and its pending spread is cancelled.
##
## Reaching [member limit] burning arrows is critical (a warning); one more
## catching fire fails the level. Only arrows still on the board count.
## Everything is deterministic: the same taps at the same times always give
## the same fire.

## Events returned by advance(), as {"kind": ..., ...}:
## "spark" {from, to, seconds}: fire leaves [from] for [to], landing in
##   [seconds] (the travelling embers).
## "ignite" {from, to}: [to] caught fire.
## "critical" {count, limit}: the board reached its limit.
## "failed" {arrow, count, limit}: one too many: the level is lost.
const SPARK := "spark"
const IGNITE := "ignite"
const CRITICAL := "critical"
const FAILED := "failed"

## Seconds the embers take to travel to the next arrow (they set off this
## long before it catches).
const SPARK_LEAD := 1.1

enum Stage { NONE, IGNITION, BURNING, CRITICAL }

var rules: FireRules
## Most arrows allowed to burn at once.
var limit: int = 0

## Burning arrows in the order they caught (ids), and for each: seconds to
## its next spread, seconds burning, links from a starting fire, the index
## of its next link to try, and the arrow its embers are flying to (-1).
var _order: Array[int] = []
var _timer: Dictionary[int, float] = {}
var _age: Dictionary[int, float] = {}
var _depth: Dictionary[int, int] = {}
var _cursor: Dictionary[int, int] = {}
var _spark_to: Dictionary[int, int] = {}
## Each arrow's fire links (ids, in order), copied at the start.
var _links: Dictionary[int, Array] = {}
var _critical: bool = false
var _critical_pending: bool = false
var _failed: bool = false
var _stopped: bool = false


func _init(board: BoardState) -> void:
	rules = board.fire_rules.duplicate_rules() if board.fire_rules != null else FireRules.new()
	limit = rules.limit_on(board.arrow_count())
	for arrow: Arrow in board.get_arrows():
		if not arrow.fire_links.is_empty():
			_links[arrow.id] = arrow.fire_links.duplicate()
	var starting: Array[int] = []
	for arrow: Arrow in board.get_arrows():
		if arrow.burning:
			starting.append(arrow.id)
	starting.sort()
	for id: int in starting:
		_light(id, 0)
	if _order.size() >= limit and not _order.is_empty():
		_critical = true
		_critical_pending = true


## True if the board has any fire at all (now or to come).
func has_fire() -> bool:
	return not _order.is_empty()


## Runs the fire on for [param delta] seconds. Arrows lit during this step
## only start their own clocks on the next one, so a big step can never
## chain through several arrows at once.
func advance(delta: float, board: BoardState) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if _stopped or _failed:
		return events
	if _critical_pending:
		_critical_pending = false
		events.append({"kind": CRITICAL, "count": _order.size(), "limit": limit})
	for id: int in _order.duplicate():
		if not _timer.has(id):
			continue
		_age[id] += delta
		var target := _next_target(id, board)
		if target < 0:
			_spark_to.erase(id)
			continue
		var before: float = _timer[id]
		var left := before - delta
		_timer[id] = left
		if left <= SPARK_LEAD and _spark_to.get(id, -1) != target:
			_spark_to[id] = target
			events.append({"kind": SPARK, "from": id, "to": target, "seconds": maxf(left, 0.0)})
		if left > 0.0:
			continue
		_cursor[id] += 1
		_spark_to.erase(id)
		_timer[id] = rules.delay
		_light(target, _depth[id] + 1)
		events.append({"kind": IGNITE, "from": id, "to": target})
		if _order.size() > limit:
			_failed = true
			events.append({"kind": FAILED, "arrow": target, "count": _order.size(), "limit": limit})
			return events
		if _order.size() == limit and not _critical:
			_critical = true
			events.append({"kind": CRITICAL, "count": _order.size(), "limit": limit})
	return events


## The arrow [param id] left the board: its fire is out, and its pending
## spread is cancelled. Returns whether it was burning.
func extinguish(id: int) -> bool:
	if not _timer.has(id):
		return false
	_order.erase(id)
	_timer.erase(id)
	_age.erase(id)
	_depth.erase(id)
	_cursor.erase(id)
	_spark_to.erase(id)
	if _order.size() < limit:
		_critical = false
		_critical_pending = false
	return true


## The level is over (cleared or lost): nothing spreads any more.
func stop() -> void:
	_stopped = true


func is_stopped() -> bool:
	return _stopped


func is_burning(id: int) -> bool:
	return _timer.has(id)


func burning_count() -> int:
	return _order.size()


func burning_ids() -> Array[int]:
	return _order.duplicate()


func is_critical() -> bool:
	return _critical


func has_failed() -> bool:
	return _failed


## How fierce [param id]'s fire looks: by how long it has burned, and
## Critical for every fire while the board is at its limit.
func stage_of(id: int) -> Stage:
	if not _timer.has(id):
		return Stage.NONE
	if _critical or _failed:
		return Stage.CRITICAL
	var age: float = _age[id]
	if age >= rules.stages.y:
		return Stage.CRITICAL
	if age >= rules.stages.x:
		return Stage.BURNING
	return Stage.IGNITION


## Seconds until [param id] sets its next arrow alight (-1: it won't).
func time_to_spread(id: int, board: BoardState) -> float:
	if _stopped or not _timer.has(id) or _next_target(id, board) < 0:
		return -1.0
	return maxf(_timer[id], 0.0)


## The arrow [param id] will set alight next (-1: none).
func next_target(id: int, board: BoardState) -> int:
	return _next_target(id, board) if _timer.has(id) else -1


func depth_of(id: int) -> int:
	return _depth.get(id, -1)


func _light(id: int, depth: int) -> void:
	if _timer.has(id):
		return
	_order.append(id)
	_timer[id] = rules.delay
	_age[id] = 0.0
	_depth[id] = depth
	_cursor[id] = 0


## Its next link still worth spreading to (on the board, not burning),
## moving past the rest. -1 if none, or if it may not spread.
func _next_target(id: int, board: BoardState) -> int:
	if not rules.spreads or not _links.has(id):
		return -1
	if rules.max_depth > 0 and _depth[id] >= rules.max_depth:
		return -1
	var links: Array = _links[id]
	while _cursor[id] < links.size():
		var target: int = links[_cursor[id]]
		if board.get_arrow(target) != null and not _timer.has(target):
			return target
		_cursor[id] += 1
	return -1
