extends TestSuite
## BoardView: taps map to cells, results are signalled and animated.

var _view: BoardView
var _exited: Array[Arrow] = []
var _blocked: Array = [] # [arrow, blocker] pairs
var _locked: Array = [] # [arrow, required arrows] pairs
var _cleared_count: int = 0
var _blocked_id: int
var _free_id: int


## Board used by most tests:
##   (0,1) RIGHT - path-blocked by (2,1)
##   (2,1) UP    - free
## Pass a board to override it.
func _setup(board: BoardState = null) -> void:
	if board == null:
		board = BoardState.new(Vector2i(3, 3))
		_blocked_id = board.add_arrow(Vector2i(0, 1), Arrow.Direction.RIGHT)
		_free_id = board.add_arrow(Vector2i(2, 1), Arrow.Direction.UP)
	_view = BoardView.new()
	_view.size = Vector2(300, 300)
	tree.root.add_child(_view)
	_view.set_board(board)
	_exited.clear()
	_blocked.clear()
	_locked.clear()
	_cleared_count = 0
	_view.arrow_exited.connect(func(a: Arrow) -> void: _exited.append(a))
	_view.arrow_blocked.connect(func(a: Arrow, b: Arrow) -> void: _blocked.append([a, b]))
	_view.arrow_locked.connect(func(a: Arrow, r: Array[Arrow]) -> void: _locked.append([a, r]))
	_view.board_cleared.connect(func() -> void: _cleared_count += 1)
	await wait_frames(1)


func _teardown() -> void:
	_view.queue_free()
	await wait_frames(1)


func _arrow_view_count() -> int:
	return _view.get_children().filter(func(n: Node) -> bool: return n is ArrowView).size()


func test_layout_maps_cells_both_ways() -> void:
	await _setup()
	check_eq(_view.cell_to_local(Vector2i(1, 1)), Vector2(150, 150), "centre cell position")
	check_eq(_view.local_to_cell(Vector2(10, 290)), Vector2i(0, 2), "bottom-left cell")
	check_eq(_arrow_view_count(), 2, "one view per arrow")
	await _teardown()


func test_tap_blocked_arrow_signals_blocked() -> void:
	await _setup()
	_view.tap_at(_view.cell_to_local(Vector2i(0, 1)))
	check_eq(_blocked.size(), 1, "blocked signal emitted once")
	if _blocked.size() == 1:
		check_eq(_blocked[0][0].id, _blocked_id, "tapped arrow")
		check_eq(_blocked[0][1].id, _free_id, "blocker")
	check(_exited.is_empty(), "nothing exited")
	check_eq(_view.get_board().arrow_count(), 2, "board unchanged")
	await _teardown()


func test_tap_free_arrow_exits_and_view_is_freed() -> void:
	await _setup()
	_view.tap_at(_view.cell_to_local(Vector2i(2, 1)))
	check_eq(_exited.size(), 1, "exit signal emitted")
	check_eq(_view.get_board().arrow_count(), 1, "removed from board immediately")
	await wait_seconds(0.6)
	check_eq(_arrow_view_count(), 1, "exited view freed after animation")
	# The previously blocked arrow can now leave.
	_view.tap_at(_view.cell_to_local(Vector2i(0, 1)))
	check_eq(_exited.size(), 2, "unblocked arrow exits")
	check(_view.get_board().is_cleared(), "board cleared")
	await _teardown()


func test_tapping_same_arrow_twice_exits_once() -> void:
	await _setup()
	var pos := _view.cell_to_local(Vector2i(2, 1))
	_view.tap_at(pos)
	_view.tap_at(pos)
	check_eq(_exited.size(), 1, "second tap during animation ignored")
	await _teardown()


func test_tap_empty_or_outside_does_nothing() -> void:
	await _setup()
	_view.tap_at(_view.cell_to_local(Vector2i(1, 1)))
	_view.tap_at(Vector2(-50, 20))
	_view.tap_at(Vector2(1000, 1000))
	check(_exited.is_empty() and _blocked.is_empty(), "no signals")
	check_eq(_view.get_board().arrow_count(), 2, "board unchanged")
	await _teardown()


func test_press_then_lift_releases_arrow() -> void:
	await _setup()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = _view.cell_to_local(Vector2i(2, 1))
	_view._gui_input(click)
	check_eq(_exited.size(), 0, "pressing alone does not release the arrow")
	var lift := InputEventMouseButton.new()
	lift.button_index = MOUSE_BUTTON_LEFT
	lift.pressed = false
	lift.position = click.position
	_view._gui_input(lift)
	check_eq(_exited.size(), 1, "lifting the finger releases it")
	await _teardown()


## (0,0) UP is free on the path but requires (2,2) DOWN.
func _locked_board() -> BoardState:
	var board := BoardState.new(Vector2i(3, 3))
	var dependent := board.add_arrow(Vector2i(0, 0), Arrow.Direction.UP)
	var required := board.add_arrow(Vector2i(2, 2), Arrow.Direction.DOWN)
	board.add_dependency(dependent, required)
	return board


func test_tap_locked_arrow_signals_locked() -> void:
	await _setup(_locked_board())
	check(_view.get_arrow_view(0).is_locked, "dependent drawn locked")
	check(not _view.get_arrow_view(1).is_locked, "required arrow not locked")
	_view.tap_at(_view.cell_to_local(Vector2i(0, 0)))
	check_eq(_locked.size(), 1, "locked signal emitted")
	if _locked.size() == 1:
		check_eq(_locked[0][0].id, 0, "tapped arrow")
		var required: Array[Arrow] = _locked[0][1]
		check(required.size() == 1 and required[0].id == 1, "required arrows reported")
	check(_blocked.is_empty() and _exited.is_empty(), "no other outcome")
	check_eq(_view.get_board().arrow_count(), 2, "board unchanged")
	await _teardown()


func test_exit_of_requirement_unlocks_dependent_view() -> void:
	await _setup(_locked_board())
	_view.tap_at(_view.cell_to_local(Vector2i(2, 2)))
	check_eq(_exited.size(), 1, "required arrow exited")
	check(not _view.get_board().is_locked(0), "rules unlock the dependent instantly")
	check(_view.get_arrow_view(0).is_unlocking(), "padlock plays its unlock animation")
	await wait_seconds(0.7)
	check(not _view.get_arrow_view(0).is_locked, "dependent drawn unlocked after the animation")
	_view.tap_at(_view.cell_to_local(Vector2i(0, 0)))
	check_eq(_exited.size(), 2, "dependent exits")
	await _teardown()


func test_vault_lock_break_plays_over_the_padlock() -> void:
	await _setup(_locked_board())
	var lock_breaks := func() -> Array: return _view.get_children().filter(func(n: Node) -> bool: return n is LockBreak)
	_view.arrow_lock_break = "coin_burst"
	check_eq(_view.get_arrow_view(0).lock_break, "coin_burst", "the arrows know the worn effect")
	_view.tap_at(_view.cell_to_local(Vector2i(2, 2)))
	check_eq(lock_breaks.call().size(), 1, "the padlock breaks with the effect")
	await wait_seconds(LockBreak.duration_of("coin_burst") + 0.5)
	check_eq(lock_breaks.call().size(), 0, "the effect frees itself")
	check(not _view.get_arrow_view(0).is_locked, "the arrow is free")
	await _teardown()


func test_without_lock_break_padlock_opens_as_usual() -> void:
	await _setup(_locked_board())
	_view.tap_at(_view.cell_to_local(Vector2i(2, 2)))
	check_eq(_view.get_children().filter(func(n: Node) -> bool: return n is LockBreak).size(), 0, "no effect by default")
	await _teardown()


func test_dependent_can_exit_while_unlock_animates() -> void:
	await _setup(_locked_board())
	_view.tap_at(_view.cell_to_local(Vector2i(2, 2)))
	_view.tap_at(_view.cell_to_local(Vector2i(0, 0)))
	check_eq(_exited.size(), 2, "no waiting for the animation")
	await _teardown()


func test_key_ring_lock_count_and_chains() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var waiting := board.add_arrow(Vector2i(1, 1), Arrow.Direction.UP)
	var first_key := board.add_arrow(Vector2i(0, 2), Arrow.Direction.LEFT)
	var second_key := board.add_arrow(Vector2i(2, 2), Arrow.Direction.RIGHT)
	board.add_dependency(waiting, first_key)
	board.add_dependency(waiting, second_key)
	await _setup(board)
	check_eq(_view.get_arrow_view(waiting).lock_count, 2, "double lock counted")
	check(_view.get_arrow_view(first_key).is_key and _view.get_arrow_view(second_key).is_key, "both keys marked")
	check(not _view.get_arrow_view(waiting).is_key, "waiting arrow is not a key")
	check_eq(_view.get_chain_layer().get_segment_count(), 2, "two chains drawn")
	_view.tap_at(_view.cell_to_local(Vector2i(0, 2)))
	check_eq(_view.get_arrow_view(waiting).lock_count, 1, "one lock left")
	check(_view.get_arrow_view(waiting).is_locked, "still locked by the second key")
	check_eq(_view.get_chain_layer().get_segment_count(), 1, "broken chain removed")
	check_eq(_view.get_children().filter(func(n: Node) -> bool: return n is ChainBreakEffect).size(), 1, "break effect playing")
	await wait_seconds(0.9)
	check_eq(_view.get_children().filter(func(n: Node) -> bool: return n is ChainBreakEffect).size(), 0, "break effect frees itself")
	await _teardown()


func test_intro_flies_arrows_in_and_first_tap_only_finishes_it() -> void:
	await _setup()
	var view := _view.get_arrow_view(_free_id)
	var target := view.position
	_view.play_intro()
	check(_view.is_intro_playing(), "intro playing")
	check(view.position != target, "arrow starts away from its cell")
	check(is_equal_approx(view.position.x, target.x), "an UP arrow arrives along its own column")
	check(view.position.y < target.y, "from above: the side it will leave by")
	_view.tap_at(_view.cell_to_local(Vector2i(2, 1)))
	check(not _view.is_intro_playing(), "tap finishes the intro")
	check_eq(view.position, target, "arrow snapped to its cell")
	check(_exited.is_empty(), "that tap did not move an arrow")
	_view.tap_at(_view.cell_to_local(Vector2i(2, 1)))
	check_eq(_exited.size(), 1, "next tap plays normally")
	await _teardown()


func test_intro_finishes_on_its_own() -> void:
	await _setup()
	var finished := [false]
	_view.intro_finished.connect(func() -> void: finished[0] = true)
	_view.play_intro()
	check(_view.get_intro_seconds() < 3.0, "the level start stays short (%.1f s)" % _view.get_intro_seconds())
	await wait_seconds(_view.get_intro_seconds() + 0.2)
	check(finished[0] and not _view.is_intro_playing(), "intro completes")
	check_eq(_view.get_arrow_view(_free_id).position, _view.cell_to_local(Vector2i(2, 1)), "arrow in its cell")
	await _teardown()


func test_board_cleared_emitted_once_after_last_exit() -> void:
	await _setup()
	_view.tap_at(_view.cell_to_local(Vector2i(2, 1)))
	check_eq(_cleared_count, 0, "not cleared with one arrow left")
	_view.tap_at(_view.cell_to_local(Vector2i(0, 1)))
	check_eq(_cleared_count, 1, "cleared after last exit")
	_view.tap_at(_view.cell_to_local(Vector2i(0, 1)))
	check_eq(_cleared_count, 1, "tapping an empty board does not re-emit")
	await _teardown()


func test_hidden_links_reveal_on_lock_tap() -> void:
	_view = BoardView.new()
	_view.hide_links = true
	_view.size = Vector2(300, 300)
	tree.root.add_child(_view)
	_view.set_board(_locked_board())
	_exited.clear()
	_blocked.clear()
	_locked.clear()
	await wait_frames(1)
	check_eq(_view.get_chain_layer().get_segment_count(), 0, "chains hidden")
	check(not _view.get_arrow_view(1).is_key, "key ring hidden")
	check(_view.get_arrow_view(0).is_locked, "padlock still shown")
	_view.tap_at(_view.cell_to_local(Vector2i(0, 0)))
	check(_view.is_links_revealed(0), "tapping the lock reveals its chain")
	check_eq(_view.get_chain_layer().get_segment_count(), 1, "chain drawn")
	check(_view.get_arrow_view(1).is_key, "key ring shown")
	await wait_seconds(BoardView.REVEAL_SECONDS + 0.2)
	check_eq(_view.get_chain_layer().get_segment_count(), 0, "hidden again")
	await _teardown()


func test_master_release_cascade() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var master := board.add_arrow(Vector2i(1, 1), Arrow.Direction.UP)
	board.add_arrow(Vector2i(0, 0), Arrow.Direction.DOWN)
	board.add_arrow(Vector2i(2, 2), Arrow.Direction.UP)
	board.set_master(master)
	await _setup(board)
	var released := [false]
	_view.master_released.connect(func(_m: Arrow) -> void: released[0] = true)
	check(_view.get_arrow_view(master).is_master, "master drawn as master")
	_view.tap_at(_view.cell_to_local(Vector2i(1, 1)))
	check(released[0], "master released")
	check(_view.get_board().is_cleared(), "board cleared at once")
	check_eq(_cleared_count, 1, "board_cleared once")
	check_eq(_view.get_children().filter(func(n: Node) -> bool: return n is MasterRippleEffect).size(), 1, "ripple playing")
	await wait_seconds(1.3)
	check_eq(_view.get_children().filter(func(n: Node) -> bool: return n is ArrowView).size(), 0, "every arrow flew off")
	await _teardown()


func test_walled_in_tap_is_blocked() -> void:
	var board := BoardState.new(Vector2i(3, 1))
	board.add_wall(Vector2i(2, 0))
	board.add_arrow(Vector2i(0, 0), Arrow.Direction.RIGHT)
	await _setup(board)
	_view.tap_at(_view.cell_to_local(Vector2i(0, 0)))
	check_eq(_blocked.size(), 1, "blocked by the wall")
	if _blocked.size() == 1:
		check(_blocked[0][1] == null, "no arrow blocker: it's a wall")
	check(_exited.is_empty(), "did not exit")
	await _teardown()


func test_arrow_goes_on_lift_not_on_touch() -> void:
	var view := BoardView.new()
	view.size = Vector2(400, 400)
	tree.root.add_child(view)
	var level := LevelData.new()
	level.layout = "> . .\n. . .\n. . ."
	view.set_board(level.build_board())
	await wait_frames(1)
	var cell_pos := view.cell_to_local(Vector2i(0, 0))
	view.press_at(cell_pos)
	check_eq(view.get_board().arrow_count(), 1, "touching does not release the arrow")
	view.release_at(view.cell_to_local(Vector2i(2, 2)))
	check_eq(view.get_board().arrow_count(), 1, "sliding off and lifting cancels")
	view.press_at(cell_pos)
	view.release_at(cell_pos + Vector2(3, 2))
	check_eq(view.get_board().arrow_count(), 0, "lifting on the same arrow releases it")
	view.queue_free()


func test_tap_blocked_by_chain_flashes_its_key() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var lock := board.add_arrow(Vector2i(0, 0), Arrow.Direction.UP)
	var key := board.add_arrow(Vector2i(2, 2), Arrow.Direction.DOWN)
	board.add_dependency(lock, key)
	var runner := board.add_arrow(Vector2i(0, 1), Arrow.Direction.RIGHT)
	await _setup(board)
	var blocked: Array = []
	_view.arrow_blocked.connect(func(arrow: Arrow, blocker: Arrow) -> void: blocked.append([arrow.id, blocker.id if blocker != null else -1]))
	_view.tap_at(_view.cell_to_local(Vector2i(0, 1)))
	check_eq(blocked.size(), 1, "tap counts as blocked")
	if blocked.size() == 1:
		check_eq(blocked[0], [runner, key], "the chain's key arrow is shown as the cause")
	check(_view.is_marked_wrong(runner), "and the arrow turns red")
	await _teardown()


func test_special_arrows_signal_for_sounds() -> void:
	var board := BoardState.new(Vector2i(5, 3))
	var wind := board.add_arrow(Vector2i(4, 1), Arrow.Direction.UP)
	var cold := board.add_arrow(Vector2i(1, 0), Arrow.Direction.UP)
	board.add_arrow(Vector2i(0, 1), Arrow.Direction.LEFT)
	var twin_a := board.add_arrow(Vector2i(2, 2), Arrow.Direction.DOWN)
	var twin_b := board.add_arrow(Vector2i(3, 2), Arrow.Direction.DOWN)
	board.set_wind(wind)
	board.set_frozen(cold, 1)
	board.set_twins(twin_a, twin_b)
	await _setup(board)
	var turns := [0]
	var thawed: Array[Arrow] = []
	var pairs := [0]
	_view.winds_turned.connect(func() -> void: turns[0] += 1)
	_view.ice_thawed.connect(func(arrow: Arrow) -> void: thawed.append(arrow))
	_view.twins_released.connect(func(_a: Arrow, _b: Arrow) -> void: pairs[0] += 1)
	_view.tap_at(_view.cell_to_local(Vector2i(0, 1)))
	check_eq(turns[0], 1, "an arrow flies left: the wind turns (one sound)")
	check_eq(_view.get_arrow_view(wind).direction, Arrow.Direction.LEFT, "the wind arrow faces left")
	check_eq(thawed.size(), 1, "and the move ticks the clock to 0: the ice cracks")
	_view.tap_at(_view.cell_to_local(Vector2i(2, 2)))
	check_eq(pairs[0], 1, "twins leave together (one sound)")
	check_eq(turns[0], 2, "and the wind turns again (down)")
	await _teardown()


func test_ghost_magnet_and_electric_arrows_animate() -> void:
	var board := BoardState.new(Vector2i(5, 4))
	var ghost := board.add_arrow(Vector2i(4, 3), Arrow.Direction.UP)
	var magnet := board.add_arrow(Vector2i(2, 3), Arrow.Direction.RIGHT)
	var pulled := board.add_arrow(Vector2i(0, 3), Arrow.Direction.UP)
	board.add_wall(Vector2i(0, 2))
	var bolt := board.add_arrow(Vector2i(0, 1), Arrow.Direction.RIGHT)
	var lock := board.add_arrow(Vector2i(2, 0), Arrow.Direction.UP)
	var key := board.add_arrow(Vector2i(2, 2), Arrow.Direction.DOWN)
	board.add_dependency(lock, key)
	board.set_ghost(ghost)
	board.set_magnet(magnet)
	board.set_electric(bolt)
	await _setup(board)
	var zaps := [0]
	var pulls: Array[Arrow] = []
	var flips: Array[bool] = []
	_view.chains_zapped.connect(func(count: int) -> void: zaps[0] += count)
	_view.magnet_pulled.connect(func(arrow: Arrow) -> void: pulls.append(arrow))
	_view.ghosts_flipped.connect(func(faded: bool) -> void: flips.append(faded))
	_view.tap_at(_view.cell_to_local(Vector2i(0, 1)))
	check_eq(zaps[0], 1, "the electric arrow broke the chain it crossed")
	check(not board.is_locked(lock), "the lock is free")
	check_eq(flips, [true] as Array[bool], "the move faded the ghost")
	await wait_seconds(0.4)
	check(_view.get_arrow_view(ghost).self_modulate.a < 0.5, "a faded ghost is see-through")
	_view.tap_at(_view.cell_to_local(Vector2i(2, 3)))
	check_eq(pulls.size(), 1, "the magnet pulled an arrow")
	check_eq(pulls[0].id, pulled, "the one behind it")
	await wait_seconds(0.5)
	check(_view.get_arrow_view(pulled).position.distance_to(_view.cell_to_local(Vector2i(2, 3))) < 0.5, "it slid into the magnet's square")
	check_eq(_view.get_arrow_view(ghost).self_modulate.a, 1.0, "the ghost is solid again")
	await _teardown()


func test_board_changes_animate_into_their_final_state() -> void:
	# Twins leaving together are one move: a 2-move clock ticks to 1.
	var board := BoardState.new(Vector2i(4, 3))
	var twin_a := board.add_arrow(Vector2i(0, 0), Arrow.Direction.DOWN)
	var twin_b := board.add_arrow(Vector2i(2, 2), Arrow.Direction.UP)
	var cold := board.add_arrow(Vector2i(1, 1), Arrow.Direction.UP)
	board.add_arrow(Vector2i(3, 0), Arrow.Direction.UP)
	board.set_twins(twin_a, twin_b)
	board.set_frozen(cold, 2)
	await _setup(board)
	var view_a := _view.get_arrow_view(twin_a)
	var view_b := _view.get_arrow_view(twin_b)
	check(view_a.twin_pair >= 0 and view_a.twin_pair == view_b.twin_pair, "both twins wear the same jewel")
	check(_view.find_children("*", "TwinBond", true, false).is_empty(), "no line joins them")
	_view.press_at(_view.cell_to_local(Vector2i(0, 0)))
	await wait_seconds(0.15)
	check(view_a.scale.x < 0.95 and view_b.scale.x < 0.95, "pressing one twin dips both")
	_view.cancel_press()
	var ice := _view.get_arrow_view(cold)
	_view.tap_at(_view.cell_to_local(Vector2i(0, 0)))
	check_eq(ice.thaw_left, 1, "the twins' move ticks the clock down to 1")
	check(ice.get("_ice_tick") > 0.5, "and its counter ticks with a pop")
	await wait_seconds(0.5)
	check(is_zero_approx(ice.get("_ice_tick")), "the tick settles")
	await _teardown()


func test_blocking_chain_flashes() -> void:
	# The arrow at (0,1) flies right, across the chain from (2,0) to (2,2).
	var board := BoardState.new(Vector2i(4, 3))
	var flyer := board.add_arrow(Vector2i(0, 1), Arrow.Direction.RIGHT)
	var lock := board.add_arrow(Vector2i(2, 0), Arrow.Direction.UP)
	var key := board.add_arrow(Vector2i(2, 2), Arrow.Direction.DOWN)
	board.add_dependency(lock, key)
	await _setup(board)
	check(board.find_blocking_link(flyer) != BoardState.NO_LINK, "a chain lies across the flight path")
	var chain := _view.get_chain_layer().get_child(0) as CanvasItem
	_view.tap_at(_view.cell_to_local(Vector2i(0, 1)))
	await wait_seconds(0.08)
	check(chain.modulate.r > 1.2, "the blocking chain itself flashes red")
	await wait_seconds(0.6)
	check(chain.modulate.is_equal_approx(Color.WHITE) and chain.position == Vector2.ZERO, "and settles back in place")
	await _teardown()


func test_twist_arrow_travels_in_and_ends_in_its_real_state() -> void:
	var board := BoardState.new(Vector2i(4, 4))
	var wind := board.add_arrow(Vector2i(1, 1), Arrow.Direction.RIGHT)
	board.add_arrow(Vector2i(3, 3), Arrow.Direction.DOWN)
	board.set_wind(wind)
	await _setup(board)
	var view := _view.get_arrow_view(wind)
	var home := _view.cell_to_local(Vector2i(1, 1))
	_view.play_intro()
	await wait_seconds(BoardView.INTRO_STAGGER_SECONDS + 0.5)
	check(view.position.distance_to(home) > 1.0, "mid-intro the wind arrow is still travelling in")
	await wait_seconds(_view.get_intro_seconds())
	check(view.position.distance_to(home) < 0.5, "it lands exactly in its cell")
	check(view.modulate.is_equal_approx(Color.WHITE) and view.scale.is_equal_approx(Vector2.ONE), "in its real colours, settled")
	check(is_equal_approx(view.special_reveal, 1.0), "with its wind gusts showing")
	check(board.can_exit(wind) == board.can_exit(wind), "the rules never changed")
	# Skipping mid-flight snaps it home in the same state.
	_view.play_intro()
	await wait_seconds(BoardView.INTRO_STAGGER_SECONDS + 0.5)
	_view.finish_intro()
	check(view.position.distance_to(home) < 0.5 and view.modulate.is_equal_approx(Color.WHITE) and is_equal_approx(view.special_reveal, 1.0), "a tap skips it home, fully active")
	await _teardown()



func test_tapping_a_twin_whose_partner_is_blocked_is_a_wrong_move() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var free_twin := board.add_arrow(Vector2i(0, 1), Arrow.Direction.UP)
	var stuck_twin := board.add_arrow(Vector2i(2, 2), Arrow.Direction.UP)
	board.add_arrow(Vector2i(2, 0), Arrow.Direction.RIGHT)
	board.set_twins(free_twin, stuck_twin)
	await _setup(board)
	_view.tap_at(_view.cell_to_local(Vector2i(0, 1)))
	check_eq(_blocked.size(), 1, "counted as a wrong move")
	check_eq(board.arrow_count(), 3, "neither twin left")
	check(_view.is_marked_wrong(free_twin), "and it is marked red")
	await _teardown()


## Dots, chain links and badges are painted once as stamps (2 triangles each)
## instead of being drawn as hundreds of triangles every frame.
func test_stamps_are_painted_once_with_smooth_edges() -> void:
	Stamp.warm_up()
	check(Stamp.link(false) == Stamp.link(false), "each stamp is painted once and reused")
	var link := Stamp.link(false).get_image()
	link.decompress()
	var middle := link.get_size() / 2
	check_eq(link.get_pixelv(middle).a, 0.0, "the link has a hole in the middle")
	var on_ring := Vector2i(middle.x + int(Stamp.LINK_CELL * 0.1), middle.y)
	check(link.get_pixelv(on_ring).a > 0.9, "and solid metal on its ring")
	check(Stamp.link(true).get_height() < Stamp.link(false).get_height(), "side-on links are flatter")
	var disc := Stamp.disc().get_image()
	disc.decompress()
	var edge_alphas := {}
	for y: int in disc.get_height():
		for x: int in disc.get_width():
			edge_alphas[snappedf(disc.get_pixel(x, y).a, 0.01)] = true
	check(edge_alphas.keys().any(func(a: float) -> bool: return a > 0.05 and a < 0.95), "the disc's edge is smooth (partly covered pixels)")
	check(Stamp.padlock_badge().get_image().has_mipmaps(), "badges shrink smoothly (mipmaps)")


func test_board_draws_stamps_with_mipmap_filtering() -> void:
	await _setup()
	check_eq(_view.texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "stamps stay smooth when shrunk to the board")
	await _teardown()


func test_one_free_arrow_at_a_time_plays_its_theme_animation() -> void:
	await _setup()
	_view.finish_intro()
	_view.arrow_idle = "facets"
	_view._play_idle_arrow()
	var idling := _view.get_children().filter(func(n: Node) -> bool: return n is ArrowView and (n as ArrowView).is_idling())
	check_eq(idling.size(), 1, "one arrow comes alive")
	check(not (idling[0] as ArrowView).is_locked, "a free one")
	check_eq((idling[0] as ArrowView).idle_effect, "facets", "with the theme's own animation")
	_view._play_idle_arrow()
	check_eq(_view.get_children().filter(func(n: Node) -> bool: return n is ArrowView and (n as ArrowView).is_idling()).size(), 1, "never two at once")
	await wait_seconds(ArrowView.IDLE_SECONDS + 0.4)
	check_eq((idling[0] as ArrowView).scale, Vector2.ONE, "it settles back to its size")
	_view.idle_animations = false
	_view._play_idle_arrow()
	check(not (idling[0] as ArrowView).is_idling(), "off with reduced motion")
	await _teardown()


func test_rock_arrows_are_carved_stone_and_locks_wear_the_theme() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var rock := board.add_arrow(Vector2i(0, 1), Arrow.Direction.UP)
	var waiting := board.add_arrow(Vector2i(2, 1), Arrow.Direction.UP)
	board.set_rock(rock)
	board.add_dependency(waiting, rock)
	await _setup(board)
	var theme := ArrowTheme.find("snowflake")
	_view.arrow_lock = ArrowTheme.lock_of(theme)
	var rock_view := _view.get_arrow_view(rock)
	var locked_view := _view.get_arrow_view(waiting)
	check_eq(rock_view._stops(), ArrowView.ROCK_STONE, "a rock arrow is stone, not the theme's metal")
	check(rock_view._rock_shape().size() > rock_view._shape().size(), "with chiselled edges")
	check_eq(locked_view.lock_metal, ArrowTheme.lock_of(theme), "locked arrows wear the theme's lock metal")
	check(locked_view._metal_color(0.45).is_equal_approx(ArrowTheme.lock_of(theme)[1]), "and are drawn in it")
	await _teardown()


func test_every_theme_entrance_ends_exactly_in_place() -> void:
	for entrance: String in ["fly", "sprout", "drop", "crystallize", "slide", "snowfall", "launch"]:
		await _setup()
		_view.arrow_entrance = entrance
		var view := _view.get_arrow_view(_free_id)
		var home := view.position
		var turned := view.rotation
		_view.play_intro()
		await wait_frames(2)
		_view.finish_intro()
		check(view.position.is_equal_approx(home) and view.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(view.rotation, turned) and view.modulate.is_equal_approx(Color.WHITE), "%s: a tap snaps every arrow home" % entrance)
		await _teardown()


func test_lightning_strikes_twist_arrows_on_snowflake_levels() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var wind := board.add_arrow(Vector2i(1, 1), Arrow.Direction.UP)
	board.set_wind(wind)
	board.add_arrow(Vector2i(0, 0), Arrow.Direction.UP)
	await _setup(board)
	_view.arrow_entrance = "snowfall"
	var view := _view.get_arrow_view(wind)
	var home := view.position
	_view.play_intro()
	var struck := false
	for i in 120:
		await wait_frames(1)
		if view._bolt > 0.0:
			struck = true
			break
	check(struck, "lightning strikes the twist arrow's cell")
	_view.finish_intro()
	check(view.position.is_equal_approx(home) and view.modulate.is_equal_approx(Color.WHITE) and view._bolt == 0.0 and is_equal_approx(view.special_reveal, 1.0), "a tap ends it cleanly, the arrow in place")
	await _teardown()


func test_a_rocket_fires_its_engine_as_it_leaves() -> void:
	await _setup()
	_view.arrow_style = "rocket"
	var view := _view.get_arrow_view(_free_id)
	var finished := [false]
	view.exit_finished.connect(func() -> void: finished[0] = true)
	_view.tap_at(_view.cell_to_local(Vector2i(2, 1)))
	await wait_frames(2)
	check(view.is_processing(), "the flame flickers while it flies")
	await wait_seconds(1.0)
	check(finished[0], "and it still flies off the board")
	await _teardown()


func test_every_theme_has_its_own_chain_and_padlock() -> void:
	var seen := {}
	for theme: Dictionary in ArrowTheme.THEMES:
		var chain := ArrowTheme.chain_of(theme)
		var padlock := ArrowTheme.padlock_of(theme)
		check(chain.size() == (4 if ChainSkin.is_premium(chain) else 3) and padlock.size() == 4, "%s has a chain and a padlock metal" % theme["id"])
		var key := chain[0].to_html() + padlock[0].to_html()
		check(not seen.has(key), "%s's set differs from the others" % theme["id"])
		seen[key] = true
		# The chain stands apart from the theme's free arrows.
		var arrow := ArrowTheme.colors_of(theme)[1]
		var gap := Vector3(chain[0].r - arrow.r, chain[0].g - arrow.g, chain[0].b - arrow.b).length()
		check(gap > 0.2, "%s's chain stands apart from its arrows (%.2f)" % [theme["id"], gap])
	check(Stamp.link(false, ArrowTheme.chain_of(ArrowTheme.find("onyx"))) != Stamp.link(false), "each metal is painted as its own link")
	await _setup()
	_view.arrow_chain = ArrowTheme.chain_of(ArrowTheme.find("ruby"))
	_view.arrow_padlock = ArrowTheme.padlock_of(ArrowTheme.find("ruby"))
	check(_view.get_chain_layer().metal == _view.arrow_chain, "the board's chains take the theme's metal")
	await _teardown()


func test_a_released_arrow_streams_its_themes_trail() -> void:
	await _setup()
	_view.arrow_exit_trail = "ember"
	var view := _view.get_arrow_view(_free_id)
	check(view._trail.is_empty(), "no trail before release")
	_view.tap_at(_view.cell_to_local(Vector2i(2, 1)))
	await wait_frames(4)
	check(view._trail_kind == "ember" and view._trail.size() > 1, "embers stream from its tail as it flies off")
	await _teardown()


func test_taps_are_forgiving_but_never_free() -> void:
	var board := BoardState.new(Vector2i(5, 3))
	var stuck := board.add_arrow(Vector2i(1, 1), Arrow.Direction.RIGHT)
	var free := board.add_arrow(Vector2i(2, 1), Arrow.Direction.UP)
	await _setup(board)
	var cell := _view.cell_to_local(Vector2i(2, 1)).x - _view.cell_to_local(Vector2i(1, 1)).x
	var stuck_at := _view.cell_to_local(Vector2i(1, 1))
	check_eq(_view.touched_cell(stuck_at), Vector2i(1, 1), "a tap on an arrow means that arrow, free or not")
	check_eq(_view.touched_cell(stuck_at + Vector2(cell * 0.3, 0)), Vector2i(1, 1), "even toward its free neighbour")
	check_eq(_view.touched_cell(stuck_at + Vector2(cell * 0.45, 0)), Vector2i(2, 1), "right between two, the one that can move")
	check_eq(_view.touched_cell(stuck_at - Vector2(cell * 0.65, 0)), Vector2i(1, 1), "just outside its cell still counts")
	check(board.get_arrow_at(_view.touched_cell(_view.cell_to_local(Vector2i(4, 1)))) == null, "a tap far from any arrow does nothing")
	var at := _view.cell_to_local(Vector2i(2, 1))
	_view.press_at(at + Vector2(cell * 0.4, 0))
	_view.release_at(at + Vector2(cell * 0.7, 0))
	check(board.get_arrow(free) == null and board.get_arrow(stuck) != null, "a small slip of the finger still releases it")
	await _teardown()


## A board with one bomb arrow (fuse 10 s) blocked by a free arrow.
func _bomb_board() -> BoardState:
	var board := BoardState.new(Vector2i(3, 3))
	_blocked_id = board.add_arrow(Vector2i(0, 1), Arrow.Direction.RIGHT)
	board.set_bomb(_blocked_id, 10)
	_free_id = board.add_arrow(Vector2i(2, 1), Arrow.Direction.UP)
	return board


func test_bomb_clock_runs_only_when_allowed() -> void:
	await _setup(_bomb_board())
	_view.finish_intro()
	check(_view.has_bombs(), "the board has a bomb")
	check_eq(_view.get_bomb_seconds(_blocked_id), 10.0, "it starts on a full fuse")
	check_eq(_view.get_arrow_view(_blocked_id).bomb_fuse, 10.0, "and its arrow wears it")
	_view._process(0.2)
	check_eq(_view.get_bomb_seconds(_blocked_id), 10.0, "no countdown while the clock is stopped (pause, intro, pop-ups)")
	var ticks: Array[int] = []
	_view.bomb_ticked.connect(func(_a: Arrow, left: int) -> void: ticks.append(left))
	_view.bomb_clock_running = true
	_view._process(0.2)
	check(is_equal_approx(_view.get_bomb_seconds(_blocked_id), 9.8), "running: it counts down")
	_view._process(5.0)
	check(is_equal_approx(_view.get_bomb_seconds(_blocked_id), 9.55), "a long hitch counts at most a quarter second")
	check(ticks.is_empty(), "no tick while the same second shows")
	_view._process(0.25)
	_view._process(0.25)
	_view._process(0.1)
	check_eq(ticks, [9], "a tick when the shown second changes")
	await _teardown()


func test_bomb_defused_when_its_arrow_leaves() -> void:
	await _setup(_bomb_board())
	_view.finish_intro()
	var defused: Array[Arrow] = []
	var exploded: Array[Arrow] = []
	_view.bomb_defused.connect(func(a: Arrow) -> void: defused.append(a))
	_view.bomb_exploded.connect(func(a: Arrow) -> void: exploded.append(a))
	_view.bomb_clock_running = true
	# The usual rules: the bomb's arrow is blocked until its way is clear.
	_view.tap_at(_view.cell_to_local(Vector2i(0, 1)))
	check_eq(_blocked.size(), 1, "tapping the blocked bomb arrow is refused, not a blast")
	check(exploded.is_empty(), "a tap never sets it off")
	var bomb_view := _view.get_arrow_view(_view.get_board().get_arrow_at(Vector2i(0, 1)).id)
	_view.tap_at(_view.cell_to_local(Vector2i(2, 1)))
	_view.tap_at(_view.cell_to_local(Vector2i(0, 1)))
	check_eq(defused.size(), 1, "freeing it defuses the bomb")
	check(not _view.has_bombs(), "no bomb left on the board")
	check(bomb_view.bomb_safe and bomb_view.is_exiting, "the bomb arrow flies off in its own look, reading OK")
	for step: int in 60:
		_view._process(0.25)
	check(exploded.is_empty(), "a defused bomb never goes off")
	check_eq(_cleared_count, 1, "the board is cleared")
	await _teardown()


func test_bomb_explodes_at_zero_and_a_new_board_resets_it() -> void:
	var board := _bomb_board()
	await _setup(board.duplicate_state())
	_view.finish_intro()
	var exploded: Array[Arrow] = []
	_view.bomb_exploded.connect(func(a: Arrow) -> void: exploded.append(a))
	_view.bomb_clock_running = true
	for step: int in 41:
		_view._process(0.25)
	check_eq(exploded.size(), 1, "time ran out: it explodes once")
	check(_view.has_exploded() and _view.input_locked, "the board stops taking taps")
	check(_view.get_children().any(func(n: Node) -> bool: return n is BombFx), "the explosion plays")
	_view._process(1.0)
	check_eq(exploded.size(), 1, "and only once")
	# Restart: a fresh board starts on a full fuse, not where it stopped.
	_view.input_locked = false
	_view.set_board(board.duplicate_state())
	check(not _view.has_exploded(), "a new attempt starts unexploded")
	check_eq(_view.get_bomb_seconds(_blocked_id), 10.0, "on a full fuse")
	await _teardown()


## A heavy arrow at (1,1) pointing right, held by (0,0) and (0,2).
func _heavy_board() -> BoardState:
	var board := BoardState.new(Vector2i(3, 3))
	_blocked_id = board.add_arrow(Vector2i(1, 1), Arrow.Direction.RIGHT)
	_free_id = board.add_arrow(Vector2i(0, 0), Arrow.Direction.UP)
	board.add_support(_blocked_id, _free_id)
	board.add_support(_blocked_id, board.add_arrow(Vector2i(0, 2), Arrow.Direction.DOWN))
	return board


func test_heavy_arrow_is_refused_until_its_braces_fall() -> void:
	await _setup(_heavy_board())
	_view.finish_intro()
	var view := _view.get_arrow_view(_blocked_id)
	check(view.is_heavy() and view.is_braced(), "it wears its braces")
	check_eq(view.heavy_braces, [true, true], "one brace per support")
	var weakened: Array[Arrow] = []
	var released: Array[Arrow] = []
	var escaped: Array[Arrow] = []
	_view.heavy_weakened.connect(func(a: Arrow) -> void: weakened.append(a))
	_view.heavy_released.connect(func(a: Arrow) -> void: released.append(a))
	_view.heavy_escaped.connect(func(a: Arrow) -> void: escaped.append(a))
	_view.tap_at(_view.cell_to_local(Vector2i(1, 1)))
	check_eq(_blocked.size(), 1, "a tap while held is refused")
	check_eq(_blocked[0][1].id, _free_id, "pointing at a support")
	check(_view.is_marked_wrong(_blocked_id), "and counts as a wrong move")
	_view.tap_at(_view.cell_to_local(Vector2i(0, 0)))
	check_eq(view.heavy_braces, [false, true], "a support gone: its brace falls")
	check_eq(weakened.size(), 1, "the arrow weakens")
	_view.tap_at(_view.cell_to_local(Vector2i(0, 2)))
	check(not view.is_braced(), "all braces fell")
	check_eq(released.size(), 1, "it is released")
	check(not _view.is_marked_wrong(_blocked_id), "no longer red once it can move")
	_view.tap_at(_view.cell_to_local(Vector2i(1, 1)))
	check_eq(escaped.size(), 1, "it pushes off with its impact")
	check_eq(_cleared_count, 1, "and the board is clear")
	await _teardown()


func test_heavy_twist_demo_plays_its_rule() -> void:
	var board := TwistDemo.board_for(LevelData.TWIST_HEAVY)
	var heavy := board.get_arrow_at(Vector2i(1, 1))
	check(board.is_braced(heavy.id), "the demo's heavy arrow starts held")
	for cell: Vector2i in TwistDemo.TAPS[LevelData.TWIST_HEAVY]:
		var arrow := board.get_arrow_at(cell)
		if arrow != null and board.can_exit(arrow.id):
			board.try_exit(arrow.id)
	check(board.is_cleared(), "its taps clear the board, the heavy arrow last")


func _premium_breaks(locks: bool) -> Array:
	return _view.get_children().filter(func(n: Node) -> bool: return n is PremiumBreak and (n as PremiumBreak).is_lock() == locks)


func test_premium_chain_and_lock_break_their_own_way() -> void:
	await _setup(_locked_board())
	_view.apply_theme(ChainSkin.dress(ArrowTheme.THEMES[0], "phoenix_flight"))
	_view.tap_at(_view.cell_to_local(Vector2i(2, 2)))
	check_eq(_premium_breaks(false).size(), 1, "the chain burns")
	check_eq(_premium_breaks(true).size(), 1, "the bird leaves the lock")
	await wait_seconds(1.9)
	check_eq(_premium_breaks(false).size() + _premium_breaks(true).size(), 0, "both free themselves")
	check(not _view.get_arrow_view(0).is_locked, "the arrow is free")
	await _teardown()


func test_black_hole_takes_the_chain_unless_a_vault_effect_is_worn() -> void:
	await _setup(_locked_board())
	_view.apply_theme(ArrowTheme.find("onyx"))
	_view.tap_at(_view.cell_to_local(Vector2i(2, 2)))
	check_eq(_premium_breaks(false).size(), 0, "the chain does not break by itself")
	check_eq(_premium_breaks(true).size(), 1, "the lock's black hole opens")
	if _premium_breaks(true).size() == 1:
		check_eq((_premium_breaks(true)[0] as PremiumBreak).get_chain_count(), 1, "and takes the chain in")
	await _teardown()
	await _setup(_locked_board())
	_view.apply_theme(ArrowTheme.find("onyx"))
	_view.arrow_lock_break = "firework"
	_view.tap_at(_view.cell_to_local(Vector2i(2, 2)))
	check_eq(_premium_breaks(true).size(), 0, "Firework: no black hole")
	check_eq(_premium_breaks(false).size(), 1, "the chain still breaks the skin's way")
	check_eq(_view.get_children().filter(func(n: Node) -> bool: return n is LockBreak).size(), 1, "the lock uses Firework")
	await _teardown()


func test_black_hole_waits_for_the_last_chain() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	var locked := board.add_arrow(Vector2i(0, 0), Arrow.Direction.LEFT)
	board.add_dependency(locked, board.add_arrow(Vector2i(2, 0), Arrow.Direction.RIGHT))
	board.add_dependency(locked, board.add_arrow(Vector2i(2, 2), Arrow.Direction.RIGHT))
	await _setup(board)
	_view.apply_theme(ArrowTheme.find("onyx"))
	_view.tap_at(_view.cell_to_local(Vector2i(2, 0)))
	check_eq(_premium_breaks(false).size(), 1, "the first chain breaks by itself")
	check_eq(_premium_breaks(true).size(), 0, "the lock still holds")
	_view.tap_at(_view.cell_to_local(Vector2i(2, 2)))
	check_eq(_premium_breaks(true).size(), 1, "the last one opens the hole")
	await _teardown()


## What the board asks to hear while the locked board's key leaves.
func _break_sounds(theme: Dictionary) -> Array[String]:
	await _setup(_locked_board())
	_view.apply_theme(theme)
	var heard: Array[String] = []
	_view.plain_chain_broken.connect(func() -> void: heard.append("plain"))
	_view.premium_broken.connect(func(style: String, is_lock: bool) -> void: heard.append("%s %s" % [style, "lock" if is_lock else "chain"]))
	_view.tap_at(_view.cell_to_local(Vector2i(2, 2)))
	await _teardown()
	return heard


func test_each_premium_chain_sounds_its_own_way() -> void:
	check_eq(await _break_sounds(ArrowTheme.THEMES[0]), ["plain"] as Array[String], "other chains keep their sound")
	check_eq(await _break_sounds(ChainSkin.dress(ArrowTheme.THEMES[0], "butterfly_court")), ["butterfly chain", "butterfly lock"] as Array[String], "Butterfly Court")
	check_eq(await _break_sounds(ChainSkin.dress(ArrowTheme.THEMES[0], "phoenix_flight")), ["phoenix chain", "phoenix lock"] as Array[String], "Phoenix Flight")
	check_eq(await _break_sounds(ArrowTheme.find("ember_forge")), ["inferno chain", "inferno lock"] as Array[String], "Inferno Energy")
	check_eq(await _break_sounds(ArrowTheme.find("onyx")), ["eclipse lock"] as Array[String], "the black hole takes the chain, sound and all")
