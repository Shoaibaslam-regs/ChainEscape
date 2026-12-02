class_name BoardState
extends RefCounted
## Grid of arrows (and walls) and the rules for moving arrows off the board.
## An arrow can exit when:
##   1. it is not locked: every arrow it requires has already left, and
##   2. its path is clear: every cell between it and the board edge, in its
##      direction, holds neither an arrow nor a wall.
## Walls never move. Mirrors turn a path 90 degrees and black holes send it
## on from their paired white hole (see PathTracer); a path that loops
## forever counts as walled in. If a master arrow is set, its exit releases
## every remaining arrow at once (the level is complete).
##
## Special arrows:
##   spinner  turns a quarter clockwise each time an arrow leaves (and when
##            tapped while blocked), so its path changes as the board empties.
##   frozen   stuck in ice: each time another arrow flies right past it
##            (its path goes through a cell beside it) one layer cracks; it
##            can leave once all [member Arrow.thaw] layers are gone.
##   twins    leave together: both must be free at once (each ignores the
##            other as an obstacle); releasing one releases both.
##   rock     as it leaves it knocks a stone (a wall, for good) into the
##            first square of its way out: arrows that need that square
##            must leave before it, or they are sealed in.

var size: Vector2i:
	get:
		return _size

var _size: Vector2i
var _next_id: int = 0
var _arrows_by_id: Dictionary[int, Arrow] = {}
var _arrow_id_by_cell: Dictionary[Vector2i, int] = {}
var _walls: Dictionary[Vector2i, bool] = {}
## cell -> PathTracer.MIRROR_*.
var _mirrors: Dictionary = {}
## black hole cell -> white hole cell.
var _portals: Dictionary = {}
var _white_holes: Dictionary[Vector2i, bool] = {}
## Cells outside the board's shape: empty air (no arrow or piece can sit
## there; arrows fly straight across them).
var _voids: Dictionary[Vector2i, bool] = {}
var _master_id: int = -1
## Arrows that have left so far (frozen arrows thaw by this count).
var _left_count: int = 0
var _spinner_ids: Array[int] = []
var _last_stones: Array[Vector2i] = []
## Chains are barriers: an arrow cannot fly through a chain that is still on
## the board (it breaks when its key arrow leaves). Off on hidden-links
## levels, where the chains cannot be seen.
var chains_block: bool = true
## A flight path closer than this (in cells) to a chain crosses it.
const CHAIN_BLOCK_DISTANCE := 0.2
## Flight paths never change while an arrow stays (arrows only ever leave),
## so each arrow's trace is computed once. Cleared if walls, mirrors or holes
## are added.
var _trace_cache: Dictionary[int, Dictionary] = {}
var _path_cache: Dictionary[int, Array] = {}
var _walled_cache: Dictionary[int, bool] = {}
## Active chains, rebuilt only when arrows or links change.
var _chains_cache: Array[Vector4i] = []
var _chains_dirty: bool = true
var _chains_set: Dictionary[Vector4i, bool] = {}
## The chain blocking each arrow's flight (or NO_LINK), remembered: while
## no chain is added, chains only disappear, so "nothing blocks" stays true
## and a remembered chain only needs checking again once it has gone.
var _block_cache: Dictionary[int, Vector4i] = {}


func _init(p_size: Vector2i) -> void:
	if p_size.x <= 0 or p_size.y <= 0:
		push_error("BoardState: invalid size %s" % p_size)
	_size = p_size.max(Vector2i.ZERO)


## Places an arrow and returns its id, or -1 if the cell is outside the
## board or already occupied (the caller reports invalid data).
## Ids are assigned sequentially from 0.
func add_arrow(cell: Vector2i, direction: Arrow.Direction) -> int:
	if not is_inside(cell) or not _is_plain(cell):
		return -1
	var arrow := Arrow.new(_next_id, cell, direction)
	_next_id += 1
	_arrows_by_id[arrow.id] = arrow
	_arrow_id_by_cell[cell] = arrow.id
	return arrow.id


## Marks a cell as outside the board's shape. Returns false if taken.
func add_void(cell: Vector2i) -> bool:
	if not is_inside(cell) or not _is_plain(cell):
		return false
	_voids[cell] = true
	_clear_path_caches()
	return true


func is_void(cell: Vector2i) -> bool:
	return _voids.has(cell)


func get_voids() -> Dictionary[Vector2i, bool]:
	return _voids


## Places a wall. Returns false outside the board or on an occupied cell.
func add_wall(cell: Vector2i) -> bool:
	if not is_inside(cell) or not _is_plain(cell):
		return false
	_walls[cell] = true
	_clear_path_caches()
	return true


## Places a mirror (PathTracer.MIRROR_SLASH or MIRROR_BACKSLASH).
func add_mirror(cell: Vector2i, kind: int) -> bool:
	if not is_inside(cell) or not _is_plain(cell):
		return false
	_mirrors[cell] = kind
	_clear_path_caches()
	return true


## Links a black hole to the white hole it sends arrows out of.
func add_portal(black_hole: Vector2i, white_hole: Vector2i) -> bool:
	if black_hole == white_hole or not is_inside(black_hole) or not is_inside(white_hole):
		return false
	if not _is_plain(black_hole) or not _is_plain(white_hole):
		return false
	_portals[black_hole] = white_hole
	_white_holes[white_hole] = true
	_clear_path_caches()
	return true


func get_mirrors() -> Dictionary:
	return _mirrors


func get_portals() -> Dictionary:
	return _portals


## Animation waypoints for the arrow's way out (see PathTracer.trace).
func get_exit_waypoints(id: int) -> Array[Dictionary]:
	var arrow := get_arrow(id)
	if arrow == null:
		return []
	return _trace(arrow)["waypoints"]


func _trace(arrow: Arrow) -> Dictionary:
	if not _trace_cache.has(arrow.id):
		_trace_cache[arrow.id] = PathTracer.trace(arrow.cell, arrow.direction, _size, _mirrors, _portals)
	return _trace_cache[arrow.id]


func _clear_path_caches() -> void:
	_trace_cache.clear()
	_path_cache.clear()
	_walled_cache.clear()
	_block_cache.clear()


## True if nothing (arrow, wall, mirror or hole) occupies the cell.
func _is_plain(cell: Vector2i) -> bool:
	return not (_arrow_id_by_cell.has(cell) or _walls.has(cell) or _mirrors.has(cell) or _portals.has(cell) or _white_holes.has(cell) or _voids.has(cell))


func is_wall(cell: Vector2i) -> bool:
	return _walls.has(cell)


func get_walls() -> Array[Vector2i]:
	var walls: Array[Vector2i] = []
	walls.assign(_walls.keys())
	return walls


## Marks [param id] as the master arrow. Returns false for an unknown id.
func set_master(id: int) -> bool:
	if not _arrows_by_id.has(id):
		return false
	_master_id = id
	return true


## Makes [param id] a spinner (it starts pointing in its current direction).
func set_spinner(id: int) -> bool:
	var arrow := get_arrow(id)
	if arrow == null or arrow.spinner or is_master(id):
		return false
	arrow.spinner = true
	_spinner_ids.append(id)
	return true


## Freezes [param id] in [param thaw] layers of ice (fly-pasts to crack it).
func set_frozen(id: int, thaw: int) -> bool:
	var arrow := get_arrow(id)
	if arrow == null or thaw <= 0 or is_master(id):
		return false
	arrow.thaw = thaw
	return true


## Makes [param id] a rock arrow (it must have a square in front of it).
func set_rock(id: int) -> bool:
	var arrow := get_arrow(id)
	if arrow == null or arrow.rock or is_master(id) or get_exit_path(id).is_empty():
		return false
	arrow.rock = true
	return true


## Where [param id]'s stone would land if it left now (or NO_CELL).
func rock_stone_cell(id: int) -> Vector2i:
	var arrow := get_arrow(id)
	if arrow == null or not arrow.rock:
		return LevelData.NO_CELL
	var path := get_exit_path(id)
	return path[0] if not path.is_empty() and not _voids.has(path[0]) else LevelData.NO_CELL


## Stones that fell in the last release (for the board's animation).
func last_stones() -> Array[Vector2i]:
	return _last_stones


## Pairs two arrows as twins. They must not wait on each other.
func set_twins(first_id: int, second_id: int) -> bool:
	var first := get_arrow(first_id)
	var second := get_arrow(second_id)
	if first == null or second == null or first_id == second_id:
		return false
	if first.twin >= 0 or second.twin >= 0 or is_master(first_id) or is_master(second_id):
		return false
	if _depends_on(first_id, second_id) or _depends_on(second_id, first_id):
		return false
	first.twin = second_id
	second.twin = first_id
	return true


func is_spinner(id: int) -> bool:
	var arrow := get_arrow(id)
	return arrow != null and arrow.spinner


## True while the arrow is still frozen.
func is_frozen(id: int) -> bool:
	var arrow := get_arrow(id)
	return arrow != null and arrow.thaw > 0


## Layers of ice left on [param id] (0 when free of ice).
func thaw_remaining(id: int) -> int:
	var arrow := get_arrow(id)
	return arrow.thaw if arrow != null else 0


## True if [param id]'s way out passes right beside [param cell] (through
## one of its four neighbouring cells): flying past it cracks its ice.
func passes_beside(id: int, cell: Vector2i) -> bool:
	for path_cell: Vector2i in get_exit_path(id):
		if absi(path_cell.x - cell.x) + absi(path_cell.y - cell.y) == 1:
			return true
	return false


## The twin still on the board, or null.
func get_twin(id: int) -> Arrow:
	var arrow := get_arrow(id)
	return get_arrow(arrow.twin) if arrow != null and arrow.twin >= 0 else null


func left_count() -> int:
	return _left_count


func has_specials() -> bool:
	for arrow: Arrow in _arrows_by_id.values():
		if arrow.spinner or arrow.thaw > 0 or arrow.twin >= 0 or arrow.rock:
			return true
	return false


## Turns a spinner a quarter clockwise (tapping it while it is blocked).
func turn_spinner(id: int) -> bool:
	if not is_spinner(id):
		return false
	_rotate(get_arrow(id), 1)
	return true


func _rotate(arrow: Arrow, steps: int) -> void:
	arrow.direction = Arrow.clockwise(arrow.direction, steps)
	_trace_cache.erase(arrow.id)
	_path_cache.erase(arrow.id)
	_walled_cache.erase(arrow.id)
	_block_cache.erase(arrow.id)


func get_master_id() -> int:
	return _master_id


func is_master(id: int) -> bool:
	return id >= 0 and id == _master_id


## Makes [param dependent_id] wait until [param required_id] has left.
## Rejects unknown ids, self-dependencies, duplicates and anything that
## would create a dependency cycle (which could never be solved).
func add_dependency(dependent_id: int, required_id: int) -> bool:
	var dependent := get_arrow(dependent_id)
	if dependent == null or get_arrow(required_id) == null:
		return false
	if dependent_id == required_id or dependent.requires.has(required_id):
		return false
	if _depends_on(required_id, dependent_id):
		return false
	dependent.requires.append(required_id)
	_chains_dirty = true
	# A new chain can block arrows that were free of chains before.
	_block_cache.clear()
	return true


## Removes the chain making [param dependent_id] wait for [param required_id].
func remove_dependency(dependent_id: int, required_id: int) -> bool:
	var dependent := get_arrow(dependent_id)
	if dependent == null or not dependent.requires.has(required_id):
		return false
	dependent.requires.erase(required_id)
	_chains_dirty = true
	return true


func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < _size.x and cell.y < _size.y


func get_arrow(id: int) -> Arrow:
	return _arrows_by_id.get(id)


func get_arrow_at(cell: Vector2i) -> Arrow:
	if not _arrow_id_by_cell.has(cell):
		return null
	return _arrows_by_id[_arrow_id_by_cell[cell]]


func get_arrows() -> Array[Arrow]:
	var arrows: Array[Arrow] = []
	arrows.assign(_arrows_by_id.values())
	return arrows


func arrow_count() -> int:
	return _arrows_by_id.size()


func is_cleared() -> bool:
	return _arrows_by_id.is_empty()


## Cells the arrow travels through to leave the board, nearest first.
## Empty for an unknown id or an arrow already on the edge.
func get_exit_path(id: int) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var arrow := get_arrow(id)
	if arrow == null:
		return path
	if not _path_cache.has(id):
		var cells: Array[Vector2i] = []
		cells.assign(_trace(arrow)["cells"])
		_path_cache[id] = cells
	path.assign(_path_cache[id])
	return path


## The nearest arrow standing in this arrow's exit path, or null if clear.
## A twin never blocks its twin (they leave together).
func find_blocker(id: int) -> Arrow:
	var arrow := get_arrow(id)
	if arrow == null:
		return null
	get_exit_path(id)
	for cell: Vector2i in _path_cache[id]:
		var other := get_arrow_at(cell)
		if other != null and other.id != id and other.id != arrow.twin:
			return other
	return null


## Required arrows still on the board, in the order they were added.
## Empty when the arrow is free of dependencies (or unknown).
func get_pending_requirements(id: int) -> Array[Arrow]:
	var pending: Array[Arrow] = []
	var arrow := get_arrow(id)
	if arrow == null:
		return pending
	for required_id: int in arrow.requires:
		var required := get_arrow(required_id)
		if required != null:
			pending.append(required)
	return pending


func is_locked(id: int) -> bool:
	return not get_pending_requirements(id).is_empty()


## True if a wall stands in the arrow's exit path (it can never leave).
func is_walled_in(id: int) -> bool:
	var arrow := get_arrow(id)
	if arrow == null:
		return false
	if not _walled_cache.has(id):
		var walled: bool = not _trace(arrow)["escaped"]
		if not walled:
			for cell: Vector2i in _trace(arrow)["cells"]:
				if _walls.has(cell):
					walled = true
					break
		_walled_cache[id] = walled
	return _walled_cache[id]


func can_exit(id: int) -> bool:
	if not _can_leave_alone(id):
		return false
	var twin := get_twin(id)
	return twin == null or _can_leave_alone(twin.id)


func _can_leave_alone(id: int) -> bool:
	# Cheapest checks first.
	return _arrows_by_id.has(id) and not is_locked(id) and not is_frozen(id) and not is_walled_in(id) \
		and find_blocker(id) == null and find_blocking_link(id) == NO_LINK


## Chains still on the board, as (lock cell, key cell) pairs: a lock arrow's
## chain to each key arrow that has not left yet.
func get_active_chains() -> Array[Vector4i]:
	if _chains_dirty:
		_chains_cache.clear()
		_chains_set.clear()
		for arrow: Arrow in _arrows_by_id.values():
			for required_id: int in arrow.requires:
				var key := get_arrow(required_id)
				if key != null:
					var chain := Vector4i(arrow.cell.x, arrow.cell.y, key.cell.x, key.cell.y)
					_chains_cache.append(chain)
					_chains_set[chain] = true
		_chains_dirty = false
	return _chains_cache


## The key arrow of the first chain lying across this arrow's flight path
## (release it to break the chain), or null if no chain is in the way. The
## arrow's own chains never block it.
func find_blocking_chain(id: int) -> Arrow:
	var link := find_blocking_link(id)
	return null if link == NO_LINK else get_arrow_at(Vector2i(link.z, link.w))


const NO_LINK := Vector4i(-1, -1, -1, -1)


## The chain (lock cell, key cell) across this arrow's flight path, or NO_LINK.
func find_blocking_link(id: int) -> Vector4i:
	if not chains_block:
		return NO_LINK
	get_active_chains()
	if _block_cache.has(id):
		var known := _block_cache[id]
		if known == NO_LINK or _chains_set.has(known):
			return known
	var found := _find_blocking_link_now(id)
	_block_cache[id] = found
	return found


func _find_blocking_link_now(id: int) -> Vector4i:
	var arrow := get_arrow(id)
	if arrow == null:
		return NO_LINK
	var chains := get_active_chains()
	if chains.is_empty():
		return NO_LINK
	var twin := get_twin(id)
	var twin_cell := twin.cell if twin != null else LevelData.NO_CELL
	# The flight path as straight segments between neighbouring cell centres
	# (a black-hole jump is not a segment: the arrow is not on the board there).
	var points: Array[Vector2i] = [arrow.cell]
	points.append_array(get_exit_path(id))
	for index: int in range(1, points.size()):
		var a := points[index - 1]
		var b := points[index]
		if absi(a.x - b.x) + absi(a.y - b.y) != 1:
			continue
		for chain: Vector4i in chains:
			var lock_cell := Vector2i(chain.x, chain.y)
			var key_cell := Vector2i(chain.z, chain.w)
			if lock_cell == arrow.cell or key_cell == arrow.cell or lock_cell == twin_cell or key_cell == twin_cell:
				continue
			if _segment_near_chain(Vector2(a), Vector2(b), Vector2(lock_cell), Vector2(key_cell)):
				return chain
	return NO_LINK


static func _segment_near_chain(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> bool:
	var margin := CHAIN_BLOCK_DISTANCE
	if maxf(a.x, b.x) + margin < minf(c.x, d.x) or minf(a.x, b.x) - margin > maxf(c.x, d.x):
		return false
	if maxf(a.y, b.y) + margin < minf(c.y, d.y) or minf(a.y, b.y) - margin > maxf(c.y, d.y):
		return false
	var closest := Geometry2D.get_closest_points_between_segments(a, b, c, d)
	return closest[0].distance_to(closest[1]) < margin


## Removes the arrow if it is unlocked and its path is clear. Removing the
## master arrow removes every arrow (all escape with it); a twin takes its
## twin along. Spinners still on the board then turn once per arrow gone.
## Returns whether it exited. Arrows that required it become free of
## that requirement automatically, since pending requirements are
## computed from the arrows still on the board.
func try_exit(id: int) -> bool:
	if not can_exit(id):
		return false
	_chains_dirty = true
	if is_master(id):
		_arrows_by_id.clear()
		_arrow_id_by_cell.clear()
		return true
	var leaving: Array[Arrow] = [_arrows_by_id[id]]
	var twin := get_twin(id)
	if twin != null:
		leaving.append(twin)
	# Rock arrows knock a stone into the first square in front of them
	# (worked out before anything leaves; placed after).
	var stones: Array[Vector2i] = []
	for leaver: Arrow in leaving:
		var stone := rock_stone_cell(leaver.id)
		if stone != LevelData.NO_CELL:
			stones.append(stone)
	# Each leaving arrow cracks one layer of ice on every frozen arrow it flies
	# right past (paths are read before anything leaves).
	for arrow: Arrow in _arrows_by_id.values():
		if arrow.thaw <= 0 or leaving.has(arrow):
			continue
		for leaver: Arrow in leaving:
			if arrow.thaw > 0 and passes_beside(leaver.id, arrow.cell):
				arrow.thaw -= 1
	for arrow: Arrow in leaving:
		_arrows_by_id.erase(arrow.id)
		_arrow_id_by_cell.erase(arrow.cell)
	_left_count += leaving.size()
	_last_stones.clear()
	for stone: Vector2i in stones:
		if add_wall(stone):
			_last_stones.append(stone)
	for spinner_id: int in _spinner_ids:
		var spinner := get_arrow(spinner_id)
		if spinner != null:
			_rotate(spinner, leaving.size())
	return true


## An independent copy in the current state (same arrow ids), for solvers.
func duplicate_state() -> BoardState:
	var copy := BoardState.new(_size)
	copy._next_id = _next_id
	copy._walls = _walls.duplicate()
	copy._mirrors = _mirrors.duplicate()
	copy._portals = _portals.duplicate()
	copy._white_holes = _white_holes.duplicate()
	copy._voids = _voids.duplicate()
	# Flight paths depend only on arrows' cells, directions and tiles, so the
	# copy can reuse the ones already worked out.
	copy._trace_cache = _trace_cache.duplicate()
	copy._path_cache = _path_cache.duplicate()
	copy._walled_cache = _walled_cache.duplicate()
	copy._block_cache = _block_cache.duplicate()
	copy._master_id = _master_id
	copy._left_count = _left_count
	copy._last_stones = _last_stones.duplicate()
	copy.chains_block = chains_block
	for arrow: Arrow in _arrows_by_id.values():
		var twin := Arrow.new(arrow.id, arrow.cell, arrow.direction)
		twin.requires = arrow.requires.duplicate()
		twin.spinner = arrow.spinner
		twin.thaw = arrow.thaw
		twin.twin = arrow.twin
		twin.rock = arrow.rock
		copy._arrows_by_id[arrow.id] = twin
		copy._arrow_id_by_cell[arrow.cell] = arrow.id
	for spinner_id: int in _spinner_ids:
		if copy._arrows_by_id.has(spinner_id):
			copy._spinner_ids.append(spinner_id)
	return copy


## True if [param from_id] requires [param to_id], directly or transitively.
func _depends_on(from_id: int, to_id: int) -> bool:
	var stack: Array[int] = [from_id]
	var visited: Dictionary[int, bool] = {}
	while not stack.is_empty():
		var current: int = stack.pop_back()
		if current == to_id:
			return true
		if visited.has(current):
			continue
		visited[current] = true
		var arrow := get_arrow(current)
		if arrow != null:
			stack.append_array(arrow.requires)
	return false
