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
##   wind     turns to face the way each leaving arrow flew (the tapped
##            arrow's direction), so its path changes with every move.
##   frozen   Time Freeze: a clock of [member Arrow.thaw] moves; every move
##            (a release anywhere) ticks it down; at 0 the ice cracks and it
##            follows the usual rules.
##   ghost    flips every move: solid after an even number of moves (it
##            blocks and can leave), faded after an odd number (arrows fly
##            through it and it can't be tapped).
##   magnet   as it leaves it pulls the nearest arrow straight behind it
##            (no tile between) into the square it left.
##   electric flies through chains, and every chain its path crosses
##            breaks as it leaves (those locks stop waiting on those keys).
##   twins    leave together: both must be free at once (each ignores the
##            other as an obstacle); releasing one releases both.
##   rock     as it leaves it knocks a stone (a wall, for good) into the
##            first square of its way out: arrows that need that square
##            must leave before it, or they are sealed in.
##   heavy    held up by its support arrows (listed in the level, never
##            worked out from what stands nearby): it cannot move while any
##            of them is on the board; then it follows the usual rules.
##   burning  on fire, which spreads along the level's fire links over
##            time (see FireSpread); it follows the usual rules, only the
##            clock is new.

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
## Arrows that have left so far.
var _left_count: int = 0
## Moves so far: releases (a twin pair is one move). Clocks tick and ghosts
## flip by this count.
var _moves: int = 0
var _wind_ids: Array[int] = []
var _last_stones: Array[Vector2i] = []
## The last release's side effects (for the board's animation):
## chains an electric arrow broke (lock id, key id), and arrows a magnet
## pulled (id, from x, from y).
var _last_cuts: Array[Vector2i] = []
var _last_pulls: Array[Vector3i] = []
## Chains are barriers: an arrow cannot fly through a chain that is still on
## the board (it breaks when its key arrow leaves). Off on hidden-links
## levels, where the chains cannot be seen.
var chains_block: bool = true
## Burning Arrow levels: the fire's settings (null: no fire).
var fire_rules: FireRules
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


## Makes [param id] a wind arrow (it starts pointing in its current direction).
func set_wind(id: int) -> bool:
	var arrow := get_arrow(id)
	if arrow == null or arrow.wind or is_master(id):
		return false
	arrow.wind = true
	_wind_ids.append(id)
	return true


## Makes [param id] a ghost arrow (solid at the start).
func set_ghost(id: int) -> bool:
	var arrow := get_arrow(id)
	if arrow == null or arrow.ghost or is_master(id):
		return false
	arrow.ghost = true
	return true


## Makes [param id] a magnetic arrow.
func set_magnet(id: int) -> bool:
	var arrow := get_arrow(id)
	if arrow == null or arrow.magnet or is_master(id):
		return false
	arrow.magnet = true
	return true


## Makes [param id] an electric arrow.
func set_electric(id: int) -> bool:
	var arrow := get_arrow(id)
	if arrow == null or arrow.electric or is_master(id):
		return false
	arrow.electric = true
	_block_cache.erase(id)
	return true


## True while a ghost arrow is faded (after an odd number of moves).
func is_faded(id: int) -> bool:
	var arrow := get_arrow(id)
	return arrow != null and arrow.ghost and _moves % 2 == 1


## The arrow a magnet would pull if it left now (or null): the nearest
## arrow straight behind it, with only empty squares between.
func magnet_target(id: int) -> Arrow:
	var arrow := get_arrow(id)
	if arrow == null or not arrow.magnet:
		return null
	var step := -Arrow.direction_to_vector(arrow.direction)
	var cell := arrow.cell + step
	while is_inside(cell):
		if _walls.has(cell) or _mirrors.has(cell) or _portals.has(cell) or _white_holes.has(cell) or _voids.has(cell):
			return null
		var other := get_arrow_at(cell)
		if other != null:
			return null if other.id == arrow.twin else other
		cell += step
	return null


## Chains broken in the last release, as (lock id, key id).
func last_cuts() -> Array[Vector2i]:
	return _last_cuts


## Arrows pulled by a magnet in the last release, as (id, from x, from y).
func last_pulls() -> Array[Vector3i]:
	return _last_pulls


## Freezes [param id] with a clock of [param thaw] moves.
func set_frozen(id: int, thaw: int) -> bool:
	var arrow := get_arrow(id)
	if arrow == null or thaw <= 0 or is_master(id):
		return false
	arrow.thaw = thaw
	return true


## Straps a bomb with a [param seconds] fuse to [param id] (any arrow but
## the master). It still follows the usual rules; only the clock is new.
func set_bomb(id: int, seconds: int) -> bool:
	var arrow := get_arrow(id)
	if arrow == null or seconds <= 0 or is_master(id):
		return false
	arrow.fuse = seconds
	return true


## Makes [param support_id] one of the supports holding heavy arrow
## [param heavy_id] up. Rejects unknown ids, the master arrow, self-support,
## duplicates and anything that would make a cycle (a support that, itself,
## must wait for the heavy arrow).
func add_support(heavy_id: int, support_id: int) -> bool:
	var heavy := get_arrow(heavy_id)
	if heavy == null or get_arrow(support_id) == null or heavy_id == support_id:
		return false
	if is_master(heavy_id) or heavy.supports.has(support_id) or _depends_on(support_id, heavy_id):
		return false
	heavy.supports.append(support_id)
	return true


## Supports of [param id] still on the board (empty: free of them).
func get_pending_supports(id: int) -> Array[Arrow]:
	var pending: Array[Arrow] = []
	var arrow := get_arrow(id)
	if arrow == null:
		return pending
	for support_id: int in arrow.supports:
		var support := get_arrow(support_id)
		if support != null:
			pending.append(support)
	return pending


func is_heavy(id: int) -> bool:
	var arrow := get_arrow(id)
	return arrow != null and not arrow.supports.is_empty()


## True while a heavy arrow is still held up by a support.
func is_braced(id: int) -> bool:
	return not get_pending_supports(id).is_empty()


## Sets [param id] on fire from the start (any arrow but the master).
func set_burning(id: int) -> bool:
	var arrow := get_arrow(id)
	if arrow == null or arrow.burning or is_master(id):
		return false
	arrow.burning = true
	_ensure_fire_rules()
	return true


## Fire from [param from_id] can spread to [param to_id] (an explicit link;
## fire never spreads anywhere else). Rejects unknown ids, the master arrow,
## self-links and duplicates.
func add_fire_link(from_id: int, to_id: int) -> bool:
	var from := get_arrow(from_id)
	if from == null or get_arrow(to_id) == null or from_id == to_id:
		return false
	if is_master(from_id) or is_master(to_id) or from.fire_links.has(to_id):
		return false
	from.fire_links.append(to_id)
	_ensure_fire_rules()
	return true


func is_burning(id: int) -> bool:
	var arrow := get_arrow(id)
	return arrow != null and arrow.burning


## True if any arrow starts the level on fire.
func has_fire() -> bool:
	for arrow: Arrow in _arrows_by_id.values():
		if arrow.burning:
			return true
	return false


func _ensure_fire_rules() -> void:
	if fire_rules == null:
		fire_rules = FireRules.new()


## The bomb's fuse on [param id] in seconds (0: no bomb).
func get_fuse(id: int) -> int:
	var arrow := get_arrow(id)
	return arrow.fuse if arrow != null else 0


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


func is_wind(id: int) -> bool:
	var arrow := get_arrow(id)
	return arrow != null and arrow.wind


## True while the arrow is still frozen.
func is_frozen(id: int) -> bool:
	var arrow := get_arrow(id)
	return arrow != null and arrow.thaw > 0


## Moves left on [param id]'s clock (0 when free of ice).
func thaw_remaining(id: int) -> int:
	var arrow := get_arrow(id)
	return arrow.thaw if arrow != null else 0


## The twin still on the board, or null.
func get_twin(id: int) -> Arrow:
	var arrow := get_arrow(id)
	return get_arrow(arrow.twin) if arrow != null and arrow.twin >= 0 else null


func has_specials() -> bool:
	for arrow: Arrow in _arrows_by_id.values():
		if arrow.wind or arrow.thaw > 0 or arrow.twin >= 0 or arrow.rock or not arrow.supports.is_empty() or arrow.ghost or arrow.magnet:
			return true
	return false


func _face(arrow: Arrow, direction: Arrow.Direction) -> void:
	if arrow.direction == direction:
		return
	arrow.direction = direction
	_forget_paths(arrow.id)


func _forget_paths(id: int) -> void:
	_trace_cache.erase(id)
	_path_cache.erase(id)
	_walled_cache.erase(id)
	_block_cache.erase(id)


## Moves an arrow to an empty [param cell] (a magnet's pull).
func _move(arrow: Arrow, cell: Vector2i) -> void:
	_arrow_id_by_cell.erase(arrow.cell)
	arrow.cell = cell
	_arrow_id_by_cell[cell] = arrow.id
	_forget_paths(arrow.id)
	# Its chains moved with it, so any arrow's path may meet them now.
	_chains_dirty = true
	_block_cache.clear()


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
## A twin never blocks its twin (they leave together), and a faded ghost
## blocks nobody.
func find_blocker(id: int) -> Arrow:
	var arrow := get_arrow(id)
	if arrow == null:
		return null
	get_exit_path(id)
	var faded := _moves % 2 == 1
	for cell: Vector2i in _path_cache[id]:
		var other := get_arrow_at(cell)
		if other != null and other.id != id and other.id != arrow.twin and not (faded and other.ghost):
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
	var arrow: Arrow = _arrows_by_id.get(id)
	return arrow != null and arrow.thaw <= 0 and not (arrow.ghost and _moves % 2 == 1) and not is_locked(id) and not is_braced(id) and not is_walled_in(id) \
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
## Electric arrows fly through chains (breaking them).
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
	if arrow == null or arrow.electric:
		return NO_LINK
	var crossed := crossed_links(id, true)
	return NO_LINK if crossed.is_empty() else crossed[0]


## Chains (lock cell, key cell) lying across [param id]'s flight path, in
## the order it meets them (only the first with [param first_only]). Its own
## chains and its twin's are never counted.
func crossed_links(id: int, first_only: bool = false) -> Array[Vector4i]:
	var crossed: Array[Vector4i] = []
	var arrow := get_arrow(id)
	if arrow == null:
		return crossed
	var chains := get_active_chains()
	if chains.is_empty():
		return crossed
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
			if not crossed.has(chain) and _segment_near_chain(Vector2(a), Vector2(b), Vector2(lock_cell), Vector2(key_cell)):
				crossed.append(chain)
				if first_only:
					return crossed
	return crossed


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
## twin along. Then the move's side effects: electric arrows break the
## chains they crossed, magnets pull, clocks tick, ghosts flip and wind
## arrows turn to face the way the tapped arrow flew.
## Returns whether it exited. Arrows that required it become free of
## that requirement automatically, since pending requirements are
## computed from the arrows still on the board.
func try_exit(id: int) -> bool:
	if not can_exit(id):
		return false
	_chains_dirty = true
	_last_cuts.clear()
	_last_pulls.clear()
	if is_master(id):
		_arrows_by_id.clear()
		_arrow_id_by_cell.clear()
		_moves += 1
		return true
	var mover := _arrows_by_id[id]
	var leaving: Array[Arrow] = [mover]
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
	# Electric arrows break every chain across their way (read before
	# anything leaves), and magnets find what they pull.
	var cuts: Array[Vector2i] = []
	var pulls: Dictionary[Arrow, Vector2i] = {}
	for leaver: Arrow in leaving:
		if leaver.electric:
			for chain: Vector4i in crossed_links(leaver.id):
				var lock := get_arrow_at(Vector2i(chain.x, chain.y))
				var key := get_arrow_at(Vector2i(chain.z, chain.w))
				if lock != null and key != null and not leaving.has(key):
					cuts.append(Vector2i(lock.id, key.id))
		var pulled := magnet_target(leaver.id)
		if pulled != null and not leaving.has(pulled) and not pulls.has(pulled):
			pulls[pulled] = leaver.cell
	for arrow: Arrow in leaving:
		_arrows_by_id.erase(arrow.id)
		_arrow_id_by_cell.erase(arrow.cell)
	_left_count += leaving.size()
	_moves += 1
	for cut: Vector2i in cuts:
		if remove_dependency(cut.x, cut.y):
			_last_cuts.append(cut)
	for pulled: Arrow in pulls:
		if not _arrow_id_by_cell.has(pulls[pulled]):
			_last_pulls.append(Vector3i(pulled.id, pulled.cell.x, pulled.cell.y))
			_move(pulled, pulls[pulled])
	_last_stones.clear()
	for stone: Vector2i in stones:
		if add_wall(stone):
			_last_stones.append(stone)
	for arrow: Arrow in _arrows_by_id.values():
		if arrow.thaw > 0:
			arrow.thaw -= 1
	for wind_id: int in _wind_ids:
		var wind := get_arrow(wind_id)
		if wind != null:
			_face(wind, mover.direction)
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
	copy._moves = _moves
	copy._last_stones = _last_stones.duplicate()
	copy.chains_block = chains_block
	copy.fire_rules = fire_rules.duplicate_rules() if fire_rules != null else null
	for arrow: Arrow in _arrows_by_id.values():
		var twin := Arrow.new(arrow.id, arrow.cell, arrow.direction)
		twin.requires = arrow.requires.duplicate()
		twin.wind = arrow.wind
		twin.ghost = arrow.ghost
		twin.magnet = arrow.magnet
		twin.electric = arrow.electric
		twin.thaw = arrow.thaw
		twin.twin = arrow.twin
		twin.rock = arrow.rock
		twin.fuse = arrow.fuse
		twin.supports = arrow.supports.duplicate()
		twin.burning = arrow.burning
		twin.fire_links = arrow.fire_links.duplicate()
		copy._arrows_by_id[arrow.id] = twin
		copy._arrow_id_by_cell[arrow.cell] = arrow.id
	for wind_id: int in _wind_ids:
		if copy._arrows_by_id.has(wind_id):
			copy._wind_ids.append(wind_id)
	return copy


## True if [param from_id] must wait for [param to_id] (as a key or a
## support), directly or transitively.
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
			stack.append_array(arrow.supports)
	return false
