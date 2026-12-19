extends TestSuite
## Rules of BoardState: placement, exit paths, blocking, removal.

const UP := Arrow.Direction.UP
const DOWN := Arrow.Direction.DOWN
const LEFT := Arrow.Direction.LEFT
const RIGHT := Arrow.Direction.RIGHT


func test_direction_vectors() -> void:
	check_eq(Arrow.direction_to_vector(UP), Vector2i(0, -1), "UP")
	check_eq(Arrow.direction_to_vector(DOWN), Vector2i(0, 1), "DOWN")
	check_eq(Arrow.direction_to_vector(LEFT), Vector2i(-1, 0), "LEFT")
	check_eq(Arrow.direction_to_vector(RIGHT), Vector2i(1, 0), "RIGHT")


func test_add_arrow_assigns_sequential_ids() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	check_eq(board.add_arrow(Vector2i(0, 0), UP), 0, "first id")
	check_eq(board.add_arrow(Vector2i(1, 0), UP), 1, "second id")
	check_eq(board.arrow_count(), 2, "count")
	check_eq(board.get_arrow_at(Vector2i(1, 0)).id, 1, "lookup by cell")


func test_add_arrow_rejects_outside_and_occupied_cells() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	board.add_arrow(Vector2i(1, 1), UP)
	check_eq(board.add_arrow(Vector2i(1, 1), DOWN), -1, "occupied cell rejected")
	check_eq(board.add_arrow(Vector2i(3, 0), DOWN), -1, "x out of range rejected")
	check_eq(board.add_arrow(Vector2i(0, -1), DOWN), -1, "negative y rejected")
	check_eq(board.arrow_count(), 1, "only the valid arrow was added")


func test_exit_path_runs_to_edge() -> void:
	var board := BoardState.new(Vector2i(4, 3))
	var id := board.add_arrow(Vector2i(1, 1), RIGHT)
	var expected: Array[Vector2i] = [Vector2i(2, 1), Vector2i(3, 1)]
	check_eq(board.get_exit_path(id), expected, "path to right edge")
	var edge := board.add_arrow(Vector2i(0, 0), UP)
	check(board.get_exit_path(edge).is_empty(), "edge arrow has empty path")


func test_clear_path_can_exit() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var id := board.add_arrow(Vector2i(1, 1), LEFT)
	board.add_arrow(Vector2i(2, 1), UP) # behind it
	board.add_arrow(Vector2i(1, 0), LEFT) # beside its path
	check(board.can_exit(id), "arrows behind or beside do not block")


func test_nearest_blocker_is_reported() -> void:
	var board := BoardState.new(Vector2i(5, 1))
	var id := board.add_arrow(Vector2i(0, 0), RIGHT)
	var near := board.add_arrow(Vector2i(2, 0), UP)
	board.add_arrow(Vector2i(4, 0), UP)
	check(not board.can_exit(id), "blocked arrow cannot exit")
	check_eq(board.find_blocker(id).id, near, "nearest blocker")


func test_blocked_exit_leaves_board_unchanged() -> void:
	var board := BoardState.new(Vector2i(3, 1))
	var id := board.add_arrow(Vector2i(0, 0), RIGHT)
	board.add_arrow(Vector2i(2, 0), UP)
	check(not board.try_exit(id), "try_exit fails")
	check_eq(board.arrow_count(), 2, "nothing removed")
	check(board.get_arrow(id) != null, "arrow still present")


func test_exit_removes_arrow_and_unblocks_others() -> void:
	var board := BoardState.new(Vector2i(3, 1))
	var back := board.add_arrow(Vector2i(0, 0), RIGHT)
	var front := board.add_arrow(Vector2i(2, 0), UP)
	check(board.try_exit(front), "front arrow exits")
	check(board.get_arrow(front) == null, "front removed by id")
	check(board.get_arrow_at(Vector2i(2, 0)) == null, "front cell freed")
	check(board.can_exit(back), "back arrow is now free")
	check(board.try_exit(back), "back arrow exits")
	check(board.is_cleared(), "board cleared")


func test_facing_arrows_deadlock() -> void:
	var board := BoardState.new(Vector2i(2, 1))
	var a := board.add_arrow(Vector2i(0, 0), RIGHT)
	var b := board.add_arrow(Vector2i(1, 0), LEFT)
	check(not board.can_exit(a) and not board.can_exit(b), "arrows facing each other block each other")


func test_unknown_id_is_safe() -> void:
	var board := BoardState.new(Vector2i(2, 2))
	check(board.get_arrow(42) == null, "get_arrow")
	check(not board.can_exit(42), "can_exit")
	check(not board.try_exit(42), "try_exit")
	check(board.get_exit_path(42).is_empty(), "get_exit_path")
	check(board.find_blocker(42) == null, "find_blocker")


func test_dependency_locks_an_otherwise_free_arrow() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var dependent := board.add_arrow(Vector2i(0, 0), UP)
	var required := board.add_arrow(Vector2i(2, 2), DOWN)
	check(board.add_dependency(dependent, required), "dependency added")
	check(board.find_blocker(dependent) == null, "path is clear")
	check(board.is_locked(dependent), "but arrow is locked")
	check(not board.can_exit(dependent), "locked arrow cannot exit")
	check(not board.try_exit(dependent), "try_exit fails")
	check_eq(board.arrow_count(), 2, "nothing removed")
	var pending := board.get_pending_requirements(dependent)
	check(pending.size() == 1 and pending[0].id == required, "pending lists the required arrow")


func test_removing_requirement_unlocks_dependent() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var dependent := board.add_arrow(Vector2i(0, 0), UP)
	var required := board.add_arrow(Vector2i(2, 2), DOWN)
	board.add_dependency(dependent, required)
	check(board.try_exit(required), "required arrow exits")
	check(not board.is_locked(dependent), "dependent unlocked")
	check(board.get_pending_requirements(dependent).is_empty(), "nothing pending")
	check(board.try_exit(dependent), "dependent exits")
	check(board.is_cleared(), "board cleared")


func test_all_requirements_must_leave() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var dependent := board.add_arrow(Vector2i(1, 1), UP)
	var first := board.add_arrow(Vector2i(0, 2), LEFT)
	var second := board.add_arrow(Vector2i(2, 2), RIGHT)
	board.add_dependency(dependent, first)
	board.add_dependency(dependent, second)
	board.try_exit(first)
	check(board.is_locked(dependent), "still locked with one requirement left")
	board.try_exit(second)
	check(board.can_exit(dependent), "free once both have left")


func test_dependency_chain_resolves_in_order() -> void:
	var board := BoardState.new(Vector2i(3, 1))
	var a := board.add_arrow(Vector2i(0, 0), UP)
	var b := board.add_arrow(Vector2i(1, 0), UP)
	var c := board.add_arrow(Vector2i(2, 0), UP)
	board.add_dependency(a, b)
	board.add_dependency(b, c)
	check(not board.try_exit(a), "a waits for b")
	check(not board.try_exit(b), "b waits for c")
	check(board.try_exit(c), "c exits")
	check(not board.try_exit(a), "a still waits for b")
	check(board.try_exit(b), "b exits")
	check(board.try_exit(a), "a exits")


func test_locked_and_path_blocked_both_prevent_exit() -> void:
	var board := BoardState.new(Vector2i(3, 1))
	var a := board.add_arrow(Vector2i(0, 0), RIGHT)
	var blocker := board.add_arrow(Vector2i(1, 0), UP)
	var required := board.add_arrow(Vector2i(2, 0), UP)
	board.add_dependency(a, required)
	board.try_exit(required)
	check(not board.is_locked(a), "unlocked")
	check(not board.can_exit(a), "but still blocked by path")
	board.try_exit(blocker)
	check(board.can_exit(a), "free once unlocked and clear")


func test_invalid_dependencies_are_rejected() -> void:
	var board := BoardState.new(Vector2i(3, 1))
	var a := board.add_arrow(Vector2i(0, 0), UP)
	var b := board.add_arrow(Vector2i(1, 0), UP)
	var c := board.add_arrow(Vector2i(2, 0), UP)
	check(not board.add_dependency(a, a), "self dependency")
	check(not board.add_dependency(a, 99), "unknown required id")
	check(not board.add_dependency(99, a), "unknown dependent id")
	check(board.add_dependency(a, b), "valid a <- b")
	check(not board.add_dependency(a, b), "duplicate")
	check(not board.add_dependency(b, a), "direct cycle")
	check(board.add_dependency(b, c), "valid b <- c")
	check(not board.add_dependency(c, a), "transitive cycle")
	check_eq(board.get_arrow(a).requires, [b] as Array[int], "a's requirements unchanged")
	check_eq(board.get_arrow(c).requires, [] as Array[int], "c has no requirements")


func test_solver_counts_rounds() -> void:
	check_eq(BoardSolver.count_solution_rounds(BoardState.new(Vector2i(2, 2))), 0, "empty board needs no rounds")
	var board := BoardState.new(Vector2i(4, 1))
	board.add_arrow(Vector2i(0, 0), RIGHT)
	board.add_arrow(Vector2i(1, 0), RIGHT)
	board.add_arrow(Vector2i(2, 0), RIGHT)
	check_eq(BoardSolver.count_solution_rounds(board), 3, "a line of arrows leaves one per round")
	check(board.is_cleared(), "solver clears the board it is given")


func test_solver_respects_dependencies() -> void:
	var board := BoardState.new(Vector2i(2, 1))
	var waiting := board.add_arrow(Vector2i(0, 0), UP)
	var required := board.add_arrow(Vector2i(1, 0), UP)
	board.add_dependency(waiting, required)
	check_eq(BoardSolver.count_solution_rounds(board), 2, "dependency adds a round")


func test_solver_detects_deadlock() -> void:
	var board := BoardState.new(Vector2i(3, 1))
	board.add_arrow(Vector2i(0, 0), RIGHT)
	board.add_arrow(Vector2i(1, 0), LEFT)
	board.add_arrow(Vector2i(2, 0), UP)
	check_eq(BoardSolver.count_solution_rounds(board), -1, "facing arrows can never leave")
	check(not BoardSolver.is_solvable(board), "is_solvable agrees")


func test_walls_block_paths_forever() -> void:
	var board := BoardState.new(Vector2i(3, 1))
	check(board.add_wall(Vector2i(1, 0)), "wall placed")
	check_eq(board.add_arrow(Vector2i(1, 0), UP), -1, "no arrow on a wall")
	check(not board.add_wall(Vector2i(1, 0)), "no double wall")
	var walled := board.add_arrow(Vector2i(0, 0), RIGHT)
	var free := board.add_arrow(Vector2i(2, 0), UP)
	check(board.is_walled_in(walled), "wall in the path")
	check(not board.can_exit(walled), "walled-in arrow can't exit")
	check(board.can_exit(free), "others unaffected")
	check(not BoardSolver.is_solvable(board), "a walled-in arrow makes the board unsolvable")


func test_master_release_clears_board() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var master := board.add_arrow(Vector2i(1, 1), UP)
	var key := board.add_arrow(Vector2i(0, 0), LEFT)
	board.add_arrow(Vector2i(2, 2), RIGHT)
	board.add_arrow(Vector2i(0, 2), LEFT)
	check(board.set_master(master), "master set")
	check(not board.set_master(99), "unknown id rejected")
	board.add_dependency(master, key)
	check(not board.can_exit(master), "master waits for its key")
	check(board.try_exit(key), "key leaves")
	check(board.try_exit(master), "master leaves")
	check(board.is_cleared(), "every arrow escaped with the master")


func test_solver_rounds_with_master() -> void:
	var board := BoardState.new(Vector2i(4, 1))
	var a := board.add_arrow(Vector2i(0, 0), UP)
	var master := board.add_arrow(Vector2i(1, 0), UP)
	var c := board.add_arrow(Vector2i(2, 0), UP)
	board.add_dependency(master, a)
	board.add_dependency(c, master)
	board.set_master(master)
	var rounds := BoardSolver.exit_rounds(board)
	check_eq(rounds[a], 1, "key first")
	check_eq(rounds[master], 2, "master second")
	check_eq(rounds[c], 2, "everything else leaves with the master")


func test_mirror_turns_the_path() -> void:
	var board := BoardState.new(Vector2i(4, 4))
	var id := board.add_arrow(Vector2i(0, 2), Arrow.Direction.RIGHT)
	check(board.add_mirror(Vector2i(2, 2), PathTracer.MIRROR_SLASH), "mirror placed")
	check_eq(board.get_exit_path(id), [Vector2i(1, 2), Vector2i(2, 2), Vector2i(2, 1), Vector2i(2, 0)] as Array[Vector2i], "'/' turns a right-moving arrow up")
	var blocker := board.add_arrow(Vector2i(2, 0), Arrow.Direction.UP)
	check(not board.can_exit(id), "an arrow after the bounce blocks it")
	board.try_exit(blocker)
	check(board.can_exit(id), "free once that arrow leaves")
	check_eq(PathTracer.reflect(Arrow.Direction.DOWN, PathTracer.MIRROR_BACKSLASH), Arrow.Direction.RIGHT, "'\\' turns down into right")
	check(not board.add_arrow(Vector2i(2, 2), Arrow.Direction.UP) >= 0, "no arrow on a mirror")


func test_black_hole_sends_arrow_out_of_white_hole() -> void:
	var board := BoardState.new(Vector2i(5, 5))
	var id := board.add_arrow(Vector2i(0, 0), Arrow.Direction.RIGHT)
	check(board.add_portal(Vector2i(2, 0), Vector2i(2, 3)), "portal placed")
	check_eq(board.get_exit_path(id), [Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3)] as Array[Vector2i], "in the black hole, out of the white hole, same direction")
	var kinds := board.get_exit_waypoints(id).map(func(p: Dictionary) -> String: return p["kind"])
	check(kinds.has(PathTracer.ENTER) and kinds.has(PathTracer.EMERGE), "waypoints mark the jump")
	var far := board.add_arrow(Vector2i(4, 3), Arrow.Direction.DOWN)
	check_eq(board.find_blocker(id), board.get_arrow(far), "blocked on the far side of the white hole")
	var crossing := board.add_arrow(Vector2i(2, 4), Arrow.Direction.UP)
	check_eq(board.get_exit_path(crossing)[0], Vector2i(2, 3), "white holes are ordinary cells to fly across")


func test_endless_loop_counts_as_stuck() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	# Four mirrors around the middle send the arrow round and round.
	# right -> "\" -> down -> "/" -> left -> "\" -> up -> "/" -> right ...
	board.add_mirror(Vector2i(0, 0), PathTracer.MIRROR_SLASH)
	board.add_mirror(Vector2i(2, 0), PathTracer.MIRROR_BACKSLASH)
	board.add_mirror(Vector2i(2, 2), PathTracer.MIRROR_SLASH)
	board.add_mirror(Vector2i(0, 2), PathTracer.MIRROR_BACKSLASH)
	var id := board.add_arrow(Vector2i(1, 0), Arrow.Direction.RIGHT)
	check(board.is_walled_in(id), "an arrow that can never reach the edge is stuck")
	check(not board.can_exit(id), "and cannot exit")


func test_chain_blocks_flight_until_its_key_leaves() -> void:
	# Lock (0,0) waits for key (2,2): the chain runs diagonally across (1,1).
	var board := BoardState.new(Vector2i(3, 3))
	var lock := board.add_arrow(Vector2i(0, 0), Arrow.Direction.UP)
	var key := board.add_arrow(Vector2i(2, 2), Arrow.Direction.DOWN)
	board.add_dependency(lock, key)
	# This arrow flies right through (1,1), across the chain.
	var runner := board.add_arrow(Vector2i(0, 1), Arrow.Direction.RIGHT)
	check_eq(board.find_blocking_chain(runner), board.get_arrow(key), "the chain blocks it; its key is the one to free")
	check(not board.can_exit(runner), "cannot fly through a chain")
	check(board.can_exit(key), "the key arrow itself is not blocked by its own chain")
	board.try_exit(key)
	check(board.find_blocking_chain(runner) == null and board.can_exit(runner), "chain broken: the way is open")
	check(board.can_exit(lock), "and the lock is open too")


func test_hidden_chains_do_not_block() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var lock := board.add_arrow(Vector2i(0, 0), Arrow.Direction.UP)
	var key := board.add_arrow(Vector2i(2, 2), Arrow.Direction.DOWN)
	board.add_dependency(lock, key)
	var runner := board.add_arrow(Vector2i(0, 1), Arrow.Direction.RIGHT)
	board.chains_block = false
	check(board.can_exit(runner), "invisible chains (hidden links) never block")


func test_wind_arrow_faces_the_way_each_arrow_flew() -> void:
	var board := BoardState.new(Vector2i(4, 3))
	var wind := board.add_arrow(Vector2i(1, 1), Arrow.Direction.UP)
	board.add_wall(Vector2i(1, 0))
	var lefty := board.add_arrow(Vector2i(2, 2), Arrow.Direction.LEFT)
	var downer := board.add_arrow(Vector2i(3, 0), Arrow.Direction.DOWN)
	check(board.set_wind(wind), "wind arrow set")
	check(not board.can_exit(wind), "walled in pointing up")
	check(board.try_exit(downer), "an arrow flies down")
	check_eq(board.get_arrow(wind).direction, Arrow.Direction.DOWN, "the wind turns it down")
	check(board.try_exit(lefty), "an arrow flies left")
	check_eq(board.get_arrow(wind).direction, Arrow.Direction.LEFT, "the wind turns it left")
	check(board.can_exit(wind), "free along its new way")


func test_time_freeze_clock_ticks_every_move() -> void:
	var board := BoardState.new(Vector2i(5, 3))
	var cold := board.add_arrow(Vector2i(2, 1), Arrow.Direction.UP)
	var first := board.add_arrow(Vector2i(4, 1), Arrow.Direction.RIGHT)
	var second := board.add_arrow(Vector2i(0, 2), Arrow.Direction.DOWN)
	check(board.set_frozen(cold, 2), "a two-move clock")
	check(not board.can_exit(cold), "frozen arrows can't leave")
	board.try_exit(first)
	check_eq(board.thaw_remaining(cold), 1, "any move anywhere ticks it down")
	check(not board.can_exit(cold), "still frozen")
	board.try_exit(second)
	check_eq(board.thaw_remaining(cold), 0, "at 0 the ice cracks")
	check(board.can_exit(cold), "and it can go")


func test_ghost_flips_every_move() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var ghost := board.add_arrow(Vector2i(1, 1), Arrow.Direction.UP)
	var runner := board.add_arrow(Vector2i(0, 1), Arrow.Direction.RIGHT)
	var other := board.add_arrow(Vector2i(2, 2), Arrow.Direction.DOWN)
	var spare := board.add_arrow(Vector2i(0, 2), Arrow.Direction.DOWN)
	check(board.set_ghost(ghost), "ghost set")
	check(not board.is_faded(ghost) and board.can_exit(ghost), "solid at the start: it can leave")
	check(not board.can_exit(runner), "and it blocks")
	board.try_exit(other)
	check(board.is_faded(ghost), "one move: faded")
	check(not board.can_exit(ghost), "a faded ghost can't be tapped")
	check(board.can_exit(runner), "arrows fly through it")
	board.try_exit(spare)
	check(not board.is_faded(ghost), "solid again after the next move")
	check(not board.can_exit(runner), "and it blocks again")


func test_magnet_pulls_the_arrow_behind_it() -> void:
	var board := BoardState.new(Vector2i(4, 3))
	var magnet := board.add_arrow(Vector2i(2, 1), Arrow.Direction.RIGHT)
	var behind := board.add_arrow(Vector2i(0, 1), Arrow.Direction.UP)
	board.add_wall(Vector2i(0, 0))
	check(board.set_magnet(magnet), "magnet set")
	check(not board.can_exit(behind), "walled in")
	check_eq(board.magnet_target(magnet), board.get_arrow(behind), "the nearest arrow straight behind it")
	check(board.try_exit(magnet), "the magnet leaves")
	check_eq(board.get_arrow(behind).cell, Vector2i(2, 1), "and pulls it into the square it left")
	check_eq(board.get_arrow_at(Vector2i(2, 1)), board.get_arrow(behind), "the board knows where it is")
	check(board.get_arrow_at(Vector2i(0, 1)) == null, "its old square is empty")
	check_eq(board.last_pulls().size(), 1, "the pull is reported for the animation")
	check(board.can_exit(behind), "free along its new column")


func test_magnet_stops_at_tiles() -> void:
	var board := BoardState.new(Vector2i(4, 1))
	var magnet := board.add_arrow(Vector2i(3, 0), Arrow.Direction.RIGHT)
	board.add_wall(Vector2i(2, 0))
	board.add_arrow(Vector2i(0, 0), Arrow.Direction.UP)
	board.set_magnet(magnet)
	check(board.magnet_target(magnet) == null, "a wall between: nothing to pull")


func test_electric_arrow_breaks_chains_it_crosses() -> void:
	var board := BoardState.new(Vector2i(4, 3))
	var bolt := board.add_arrow(Vector2i(0, 1), Arrow.Direction.RIGHT)
	var lock := board.add_arrow(Vector2i(2, 0), Arrow.Direction.UP)
	var key := board.add_arrow(Vector2i(2, 2), Arrow.Direction.DOWN)
	board.add_dependency(lock, key)
	check(not board.can_exit(bolt), "a plain arrow is stopped by the chain")
	check(board.set_electric(bolt), "electric set")
	check(board.can_exit(bolt), "an electric arrow flies through chains")
	board.try_exit(bolt)
	check(not board.is_locked(lock), "the chain it crossed broke")
	check_eq(board.last_cuts(), [Vector2i(lock, key)] as Array[Vector2i], "reported for the animation")
	check(board.get_arrow(key) != null, "the key arrow stays")


func test_twins_leave_together_and_need_both_paths() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var left := board.add_arrow(Vector2i(0, 1), Arrow.Direction.UP)
	var right := board.add_arrow(Vector2i(2, 1), Arrow.Direction.UP)
	var blocker := board.add_arrow(Vector2i(2, 0), Arrow.Direction.RIGHT)
	check(board.set_twins(left, right), "paired")
	check(not board.can_exit(left), "the twin's path is blocked, so neither can go")
	board.try_exit(blocker)
	check(board.can_exit(left), "both paths clear")
	check(board.try_exit(left), "release one")
	check(board.is_cleared(), "both left together")


func test_twins_ignore_each_other_as_obstacles() -> void:
	var board := BoardState.new(Vector2i(3, 1))
	var back := board.add_arrow(Vector2i(0, 0), Arrow.Direction.RIGHT)
	var front := board.add_arrow(Vector2i(1, 0), Arrow.Direction.RIGHT)
	board.set_twins(back, front)
	check(board.can_exit(back), "the twin in front doesn't block (they leave together)")


func test_solver_handles_special_arrows() -> void:
	var board := BoardState.new(Vector2i(4, 1))
	# The wind arrow points left into an arrow; once that one has gone up
	# the wind turns it up, so it can go.
	var wind := board.add_arrow(Vector2i(1, 0), Arrow.Direction.LEFT)
	board.add_arrow(Vector2i(0, 0), Arrow.Direction.UP)
	board.add_arrow(Vector2i(3, 0), Arrow.Direction.UP)
	board.set_wind(wind)
	check(BoardSolver.is_solvable(board.duplicate_state()), "solvable")
	var order := BoardSolver.solve_sequence(board)
	check_eq(order.size(), 3, "three releases")
	check_eq(board.arrow_count(), 3, "solving does not change the board")


func test_arrows_fly_across_gaps_in_a_shape() -> void:
	# A 4 x 1 board with a gap: the arrow beyond the gap still blocks.
	var board := BoardState.new(Vector2i(4, 1))
	var arrow := board.add_arrow(Vector2i(0, 0), Arrow.Direction.RIGHT)
	board.add_void(Vector2i(1, 0))
	board.add_void(Vector2i(2, 0))
	var beyond := board.add_arrow(Vector2i(3, 0), Arrow.Direction.UP)
	check(not board.can_exit(arrow), "the arrow across the gap is in front of it")
	board.try_exit(beyond)
	check(board.can_exit(arrow), "free once that one has left")
	check_eq(board.add_arrow(Vector2i(1, 0), Arrow.Direction.UP), -1, "nothing can be placed in the gap")


func test_rock_drops_a_stone_in_front_of_it() -> void:
	# The rock at (0,1) flies right; its stone lands on (1,1), which the
	# arrow at (1,2) needs to fly up through.
	var board := BoardState.new(Vector2i(4, 3))
	var rock := board.add_arrow(Vector2i(0, 1), Arrow.Direction.RIGHT)
	var needs := board.add_arrow(Vector2i(1, 2), Arrow.Direction.UP)
	check(board.set_rock(rock), "a rock arrow")
	check_eq(board.rock_stone_cell(rock), Vector2i(1, 1), "its stone would land just in front of it")
	var early := board.duplicate_state()
	early.try_exit(rock)
	check(early.is_wall(Vector2i(1, 1)), "leaving drops the stone there for good")
	check(not BoardSolver.is_solvable(early), "released too early, it seals the other arrow in")
	check(BoardSolver.is_solvable(board.duplicate_state()), "but in the right order the board is solvable")
	check_eq(HintFinder.best_arrow(board), needs, "and the hint points at the arrow that must go first")


func test_heavy_arrow_waits_for_every_support() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var heavy := board.add_arrow(Vector2i(1, 1), Arrow.Direction.RIGHT)
	var top := board.add_arrow(Vector2i(0, 0), Arrow.Direction.UP)
	var bottom := board.add_arrow(Vector2i(0, 2), Arrow.Direction.DOWN)
	check(board.can_exit(heavy), "a plain arrow with a clear way can go")
	check(board.add_support(heavy, top), "a support is added")
	check(board.add_support(heavy, bottom), "a second support is added")
	check(not board.add_support(heavy, top), "no duplicate supports")
	check(not board.add_support(heavy, heavy), "it can't support itself")
	check(board.is_heavy(heavy) and board.is_braced(heavy), "it is heavy and held")
	check(not board.can_exit(heavy), "held: it can't move even with a clear way")
	check(not board.try_exit(heavy), "and a release is refused")
	board.try_exit(top)
	check_eq(board.get_pending_supports(heavy).size(), 1, "one support left")
	check(not board.can_exit(heavy), "still held by the other")
	board.try_exit(bottom)
	check(not board.is_braced(heavy), "all supports gone")
	check(board.can_exit(heavy), "now it can move")
	check(board.try_exit(heavy) and board.is_cleared(), "and it leaves")


func test_heavy_arrow_still_needs_a_clear_way() -> void:
	var board := BoardState.new(Vector2i(3, 1))
	var heavy := board.add_arrow(Vector2i(0, 0), Arrow.Direction.RIGHT)
	var support := board.add_arrow(Vector2i(2, 0), Arrow.Direction.UP)
	var blocker := board.add_arrow(Vector2i(1, 0), Arrow.Direction.UP)
	board.add_support(heavy, support)
	board.try_exit(support)
	check(not board.is_braced(heavy), "free of its support")
	check(not board.can_exit(heavy), "but the arrow in front still blocks it")
	board.try_exit(blocker)
	check(board.can_exit(heavy), "normal escape rules: clear way, it goes")


func test_heavy_supports_reject_cycles_and_the_master() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var heavy := board.add_arrow(Vector2i(1, 1), Arrow.Direction.RIGHT)
	var key := board.add_arrow(Vector2i(0, 0), Arrow.Direction.UP)
	# The would-be support waits for the heavy arrow itself (a chain).
	board.add_dependency(key, heavy)
	check(not board.add_support(heavy, key), "a support that waits on the heavy arrow would never let it go")
	var other := board.add_arrow(Vector2i(2, 2), Arrow.Direction.DOWN)
	board.add_support(heavy, other)
	check(not board.add_dependency(other, heavy), "nor can a support be chained to wait for it afterwards")
	var master := board.add_arrow(Vector2i(0, 2), Arrow.Direction.DOWN)
	board.set_master(master)
	check(not board.add_support(master, other), "the master arrow is never heavy")


func test_heavy_supports_come_from_the_level_data() -> void:
	var level := LevelData.new()
	level.layout = ">.^\n...\n..v"
	level.heavies = [Vector4i(0, 0, 2, 0), Vector4i(0, 0, 2, 2)]
	var board := level.build_board()
	check(board != null, "a level with heavy supports builds")
	var heavy := board.get_arrow_at(Vector2i(0, 0))
	check_eq(heavy.supports.size(), 2, "both supports listed")
	check(board.is_braced(heavy.id), "held at the start")
	var bad := LevelData.new()
	bad.layout = ">.."
	bad.heavies = [Vector4i(0, 0, 2, 0)]
	var errors := PackedStringArray()
	check(bad.build_board(errors) == null and not errors.is_empty(), "a support on an empty cell is an error")
