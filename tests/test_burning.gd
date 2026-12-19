extends TestSuite
## Burning Arrows: FireSpread's rules (pure logic), the level settings, the
## generator's fire, and BoardView showing it.

const UP := Arrow.Direction.UP
const DOWN := Arrow.Direction.DOWN
const LEFT := Arrow.Direction.LEFT
const RIGHT := Arrow.Direction.RIGHT
const STEP := 0.25


## A 5 x 5 board with a row of arrows pointing down on y = 4 (all free), and
## one more on (0, 2) pointing right, blocked by (2, 2) pointing down.
## Ids: row x = 0..4 -> ids 0..4; (0,2) -> 5; (2,2) -> 6.
## The fire: [param lit] burning, [param links] pairs of ids, delay 4 s.
func _board(lit: Array[int], links: Array[Vector2i], limit: int = 0) -> BoardState:
	var board := BoardState.new(Vector2i(5, 5))
	for x: int in 5:
		board.add_arrow(Vector2i(x, 4), DOWN)
	board.add_arrow(Vector2i(0, 2), RIGHT)
	board.add_arrow(Vector2i(2, 2), DOWN)
	for id: int in lit:
		board.set_burning(id)
	for link: Vector2i in links:
		board.add_fire_link(link.x, link.y)
	if board.fire_rules == null:
		board.fire_rules = FireRules.new()
	board.fire_rules.delay = 4.0
	board.fire_rules.limit = limit
	return board


## Runs [param fire] for [param seconds] in steps; returns every event.
func _run(fire: FireSpread, board: BoardState, seconds: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var left := seconds
	while left > 0.0001:
		events.append_array(fire.advance(minf(STEP, left), board))
		left -= STEP
	return events


func _kinds(events: Array[Dictionary], kind: String) -> Array[Dictionary]:
	return events.filter(func(e: Dictionary) -> bool: return e["kind"] == kind)


# --- 1. A single burning arrow, no links ----------------------------------

func test_single_burning_arrow_with_no_links_never_spreads() -> void:
	var board := _board([0], [])
	var fire := FireSpread.new(board)
	check(fire.has_fire() and fire.is_burning(0), "it starts burning")
	var events := _run(fire, board, 60.0)
	check(_kinds(events, FireSpread.IGNITE).is_empty(), "nothing else catches")
	check_eq(fire.burning_count(), 1, "still one fire")
	check_eq(fire.time_to_spread(0, board), -1.0, "it has nowhere to spread")
	check(not fire.has_failed(), "and the level is not lost")


# --- 2. Spreading to one linked arrow --------------------------------------

func test_fire_spreads_to_its_linked_arrow_after_the_delay() -> void:
	var board := _board([0], [Vector2i(0, 3)])
	var fire := FireSpread.new(board)
	var early := _run(fire, board, 4.0 - FireSpread.SPARK_LEAD - 0.25)
	check(early.is_empty(), "nothing happens before the embers set off")
	var sparks := _kinds(_run(fire, board, 0.5), FireSpread.SPARK)
	check_eq(sparks.size(), 1, "the embers set off toward the link")
	check_eq(sparks[0]["to"], 3, "to the linked arrow (not the nearest one)")
	check(not fire.is_burning(3), "it has not caught yet")
	var lit := _kinds(_run(fire, board, 1.0), FireSpread.IGNITE)
	check_eq(lit.size(), 1, "it catches once the delay is up")
	check_eq(lit[0], {"kind": FireSpread.IGNITE, "from": 0, "to": 3}, "from the burning arrow")
	check(fire.is_burning(3) and not fire.is_burning(1), "only the linked arrow burns, never its neighbour")


# --- 3. Several linked arrows, a chain, no double catching -----------------

func test_a_chain_spreads_in_order_and_never_relights_an_arrow() -> void:
	# 0 -> 1 and 0 -> 2; 1 -> 2 (already lit by then) and 1 -> 3.
	var board := _board([0], [Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(1, 3)], 9)
	var fire := FireSpread.new(board)
	var lit: Array = []
	for event: Dictionary in _kinds(_run(fire, board, 4.0), FireSpread.IGNITE):
		lit.append(event["to"])
	check_eq(lit, [1], "at 4 s: its first link")
	for event: Dictionary in _kinds(_run(fire, board, 4.0), FireSpread.IGNITE):
		lit.append(event["to"])
	check_eq(lit, [1, 2, 3], "at 8 s: arrow 0 lights its second link; arrow 1 (its own clock from 4 s) skips 2, now burning, and lights 3")
	check_eq(fire.burning_count(), 4, "four fires")
	check_eq(fire.depth_of(3), 2, "two links from the first fire")


func test_an_already_burning_arrow_keeps_its_own_clock() -> void:
	# 0 and 1 both burn; 1 is linked from 0 too. 0's spread to 1 does
	# nothing to 1's timer.
	var board := _board([0, 1], [Vector2i(0, 1), Vector2i(1, 2)], 9)
	var fire := FireSpread.new(board)
	_run(fire, board, 2.0)
	check(is_equal_approx(fire.time_to_spread(1, board), 2.0), "arrow 1's clock runs from the start")
	var lit := _kinds(_run(fire, board, 2.0), FireSpread.IGNITE)
	check_eq(lit.size(), 1, "at 4 s only arrow 1 spreads (arrow 0's one link is already burning)")
	check_eq(lit[0]["to"], 2, "to arrow 2")
	check_eq(fire.time_to_spread(0, board), -1.0, "arrow 0 has nothing left to light")


func test_a_big_step_never_chains_through_several_arrows() -> void:
	var board := _board([0], [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)], 9)
	var fire := FireSpread.new(board)
	var events := fire.advance(4.0, board)
	check_eq(_kinds(events, FireSpread.IGNITE).size(), 1, "one step lights one arrow; the new fire waits for the next step")


# --- 4./5. Escaping a burning arrow ----------------------------------------

func test_escaping_the_first_fire_before_it_spreads_cancels_its_spread() -> void:
	var board := _board([0], [Vector2i(0, 1)])
	var fire := FireSpread.new(board)
	var sparks := _kinds(_run(fire, board, 3.5), FireSpread.SPARK)
	check_eq(sparks.size(), 1, "its embers had set off")
	check(board.try_exit(0), "the burning arrow follows the usual rules and leaves")
	check(fire.extinguish(0), "its fire goes out")
	check(not fire.extinguish(0), "only once")
	var later := _run(fire, board, 30.0)
	check(later.is_empty(), "its pending spread is cancelled: nothing ever catches")
	check_eq(fire.burning_count(), 0, "no fire left")
	check(not fire.is_burning(1), "the linked arrow never catches")


func test_escaping_a_newly_lit_arrow_stops_it_spreading() -> void:
	var board := _board([0], [Vector2i(0, 1), Vector2i(1, 2)], 9)
	var fire := FireSpread.new(board)
	_run(fire, board, 4.0)
	check(fire.is_burning(1), "arrow 1 caught")
	board.try_exit(1)
	fire.extinguish(1)
	var later := _run(fire, board, 30.0)
	check(_kinds(later, FireSpread.IGNITE).is_empty(), "the escaped arrow spreads no more")
	check(not fire.is_burning(2), "so its link never catches")
	check_eq(fire.burning_count(), 1, "only the first fire still burns")


# --- 6. Clearing normal arrows before they catch ---------------------------

func test_cleared_targets_are_skipped() -> void:
	var board := _board([0], [Vector2i(0, 1), Vector2i(0, 2)], 9)
	var fire := FireSpread.new(board)
	board.try_exit(1)
	var lit := _kinds(_run(fire, board, 4.0), FireSpread.IGNITE)
	check_eq(lit.size(), 1, "the fire moves on to the next link")
	check_eq(lit[0]["to"], 2, "the cleared arrow can't burn")
	board.try_exit(2)
	check_eq(fire.time_to_spread(0, board), -1.0, "with every link cleared, it can spread nowhere")
	check(_run(fire, board, 30.0).is_empty(), "and nothing more happens")


# --- 7./8. The limit: critical, then one more fails ------------------------

func test_reaching_the_limit_is_critical_and_one_more_fails() -> void:
	# Limit 3: 0 -> 1 -> 2 -> 3.
	var board := _board([0], [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)], 3)
	var fire := FireSpread.new(board)
	check_eq(fire.limit, 3, "the level's own limit")
	var events := _run(fire, board, 8.0)
	check_eq(fire.burning_count(), 3, "three burning")
	var critical := _kinds(events, FireSpread.CRITICAL)
	check_eq(critical.size(), 1, "reaching the limit warns once")
	check_eq(critical[0]["count"], 3, "at 3 of 3")
	check(fire.is_critical() and not fire.has_failed(), "critical, but still playing (one last chance)")
	check_eq(fire.stage_of(0), FireSpread.Stage.CRITICAL, "every fire shows the critical stage")
	var last := _run(fire, board, 4.0)
	var failed := _kinds(last, FireSpread.FAILED)
	check_eq(failed.size(), 1, "a fourth arrow catching fails the level")
	check_eq(failed[0]["arrow"], 3, "naming the arrow that caught")
	check(fire.has_failed(), "lost")
	check(_run(fire, board, 30.0).is_empty(), "and the fire stops there")


func test_putting_a_fire_out_at_the_limit_is_the_last_chance() -> void:
	var board := _board([0], [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)], 3)
	var fire := FireSpread.new(board)
	_run(fire, board, 8.0)
	check(fire.is_critical(), "at the limit")
	board.try_exit(2)
	fire.extinguish(2)
	check(not fire.is_critical(), "one put out: no longer critical")
	check_eq(fire.burning_count(), 2, "escaped arrows don't count")
	var events := _run(fire, board, 40.0)
	check(_kinds(events, FireSpread.FAILED).is_empty(), "the chain to 3 is broken: never lost")


func test_the_default_limit_follows_the_board_size() -> void:
	check_eq(FireRules.limit_for(10), 3, "easy: 10 arrows -> 3")
	check_eq(FireRules.limit_for(15), 5, "normal: 15 -> 5")
	check_eq(FireRules.limit_for(20), 6, "medium: 20 -> 6")
	check_eq(FireRules.limit_for(25), 6, "hard: 25 -> 6 (the most)")
	check_eq(FireRules.limit_for(30), 6, "expert: 30 -> 6")
	check_eq(FireRules.limit_for(52), 6, "never more than 6, however big the board")
	check_eq(FireRules.limit_for(4), 3, "never fewer than 3")
	var board := _board([0], [])
	check_eq(FireSpread.new(board).limit, 3, "7 arrows and no level limit: 3")


# --- Stages, depth, spreading off ------------------------------------------

func test_fire_grows_through_its_stages() -> void:
	var board := _board([0], [], 9)
	board.fire_rules.stages = Vector2(3.0, 6.0)
	var fire := FireSpread.new(board)
	check_eq(fire.stage_of(0), FireSpread.Stage.IGNITION, "a new fire: Ignition")
	_run(fire, board, 3.0)
	check_eq(fire.stage_of(0), FireSpread.Stage.BURNING, "then Burning")
	_run(fire, board, 3.0)
	check_eq(fire.stage_of(0), FireSpread.Stage.CRITICAL, "then Critical")
	check_eq(fire.stage_of(1), FireSpread.Stage.NONE, "an arrow not on fire has no stage")


func test_max_depth_and_spreading_off() -> void:
	var board := _board([0], [Vector2i(0, 1), Vector2i(1, 2)], 9)
	board.fire_rules.max_depth = 1
	var fire := FireSpread.new(board)
	_run(fire, board, 30.0)
	check(fire.is_burning(1) and not fire.is_burning(2), "the fire reaches one link and no further")
	var still := _board([0], [Vector2i(0, 1)], 9)
	still.fire_rules.spreads = false
	var calm := FireSpread.new(still)
	check(_run(calm, still, 30.0).is_empty(), "spreading off: it only burns")
	check(calm.is_burning(0), "but still burns (it must still be put out)")


func test_stop_cancels_everything_pending() -> void:
	var board := _board([0], [Vector2i(0, 1)])
	var fire := FireSpread.new(board)
	_run(fire, board, 3.9)
	fire.stop()
	check(_run(fire, board, 30.0).is_empty(), "a stopped fire never spreads")
	check_eq(fire.time_to_spread(0, board), -1.0, "and has nothing pending")


func test_same_taps_same_fire() -> void:
	var traces: Array = []
	for attempt: int in 2:
		var board := _board([0, 5], [Vector2i(0, 1), Vector2i(5, 6), Vector2i(1, 2), Vector2i(6, 3)], 9)
		var fire := FireSpread.new(board)
		var trace: Array = []
		for event: Dictionary in _run(fire, board, 5.0):
			trace.append(event)
		board.try_exit(1)
		fire.extinguish(1)
		for event: Dictionary in _run(fire, board, 10.0):
			trace.append(event)
		traces.append(trace)
	check(not traces[0].is_empty(), "something happened")
	check_eq(traces[0], traces[1], "deterministic: the same play gives the same fire")


# --- Board rules and copies -------------------------------------------------

func test_board_fire_links_and_copies() -> void:
	var board := _board([0], [Vector2i(0, 1)])
	check(not board.add_fire_link(0, 1), "no duplicate links")
	check(not board.add_fire_link(0, 0), "no self links")
	check(not board.add_fire_link(0, 99), "no unknown arrows")
	check(not board.set_burning(0), "already burning")
	check(board.can_exit(0), "a burning arrow follows the usual rules (it is free)")
	check(not board.can_exit(5), "...and a blocked one stays blocked")
	var copy := board.duplicate_state()
	check(copy.is_burning(0) and copy.get_arrow(0).fire_links.size() == 1 and copy.get_arrow(0).fire_links[0] == 1, "a copy keeps the fire")
	check_eq(copy.fire_rules.delay, 4.0, "and its settings")
	copy.fire_rules.delay = 9.0
	check_eq(board.fire_rules.delay, 4.0, "as its own copy")
	var master := BoardState.new(Vector2i(3, 3))
	master.set_master(master.add_arrow(Vector2i(1, 1), UP))
	check(not master.set_burning(0), "the master arrow never burns")


# --- Level data -------------------------------------------------------------

func _fire_level() -> LevelData:
	var level := LevelData.new()
	level.title = "fire"
	level.layout = """
		^ . v
		. > .
		^ . <
	"""
	level.fires = [Vector2i(0, 0)]
	level.fire_links = [Vector4i(0, 0, 1, 1), Vector4i(1, 1, 2, 2)]
	level.fire_delay = 5.0
	level.fire_limit = 2
	level.fire_depth = 3
	level.fire_stages = Vector2(2.0, 5.0)
	level.twists = PackedStringArray([LevelData.TWIST_BURNING])
	return level


func test_level_settings_build_the_fire() -> void:
	var errors := PackedStringArray()
	var board := _fire_level().build_board(errors)
	check(errors.is_empty(), "valid: %s" % ", ".join(errors))
	var lit := board.get_arrow_at(Vector2i(0, 0))
	var middle := board.get_arrow_at(Vector2i(1, 1))
	check(lit.burning and not middle.burning, "the starting fire")
	check(lit.fire_links.size() == 1 and lit.fire_links[0] == middle.id, "its explicit link")
	check(middle.fire_links.size() == 1 and middle.fire_links[0] == board.get_arrow_at(Vector2i(2, 2)).id, "and the next")
	check_eq(board.fire_rules.delay, 5.0, "delay")
	check_eq(board.fire_rules.limit, 2, "limit")
	check_eq(board.fire_rules.max_depth, 3, "depth")
	check_eq(board.fire_rules.stages, Vector2(2.0, 5.0), "stages")
	var plain := LevelData.new()
	plain.layout = "^ v"
	check(plain.build_board().fire_rules == null and not plain.build_board().has_fire(), "a level without fire has none")


func test_bad_fire_settings_are_reported() -> void:
	var level := _fire_level()
	level.fire_links.append(Vector4i(0, 0, 1, 0))
	var errors := PackedStringArray()
	check(level.build_board(errors) == null, "a link to an empty cell is refused")
	check(errors[0].contains("fire link"), "with a readable message")
	var no_fire := _fire_level()
	no_fire.fires.clear()
	errors.clear()
	check(no_fire.build_board(errors) == null and errors[0].contains("no burning arrow"), "links but no fire")
	var low := _fire_level()
	low.fires.append(Vector2i(2, 0))
	low.fire_limit = 1
	errors.clear()
	check(low.build_board(errors) == null and errors[0].contains("limit"), "a limit below the starting fires")


# --- Generator ---------------------------------------------------------------

func test_generated_fire_is_explicit_fair_and_solvable() -> void:
	var found := 0
	for seed: int in 6:
		var level := LevelGenerator.generate_from_seed("burning-%d" % seed, 0.6, PackedStringArray([LevelData.TWIST_BURNING]))
		if level.fires.is_empty():
			continue
		found += 1
		var board := level.build_board()
		check(board != null and board.has_fire(), "the fire builds")
		check_eq(level.fires.size(), 1, "one starting fire")
		check(not board.can_exit(board.get_arrow_at(level.fires[0]).id), "on an arrow blocked at the start")
		check(not level.fire_links.is_empty(), "with explicit links")
		var reach := {level.fires[0]: true}
		for link: Vector4i in level.fire_links:
			check(reach.has(Vector2i(link.x, link.y)), "every link starts from a cell the fire can reach")
			reach[Vector2i(link.z, link.w)] = true
		check(reach.size() > level.fire_limit, "letting it spread can lose the level (%d arrows, limit %d)" % [reach.size(), level.fire_limit])
		check(level.fire_delay >= LevelGenerator.FIRE_DELAY_RANGE.x and level.fire_delay <= LevelGenerator.FIRE_DELAY_RANGE.y, "the delay is in range")
		check(level.fire_limit >= 3 and level.fire_limit <= 6 and level.fire_limit <= FireRules.limit_for(board.arrow_count()), "the limit is 3 to 6 (got %d)" % level.fire_limit)
		check(BoardSolver.is_solvable(board), "solvable")
	check(found >= 4, "fire was placed on most levels (%d of 6)" % found)


func test_burning_arrows_are_the_newest_twist() -> void:
	check_eq(LevelSequence.TWIST_ORDER.find(LevelData.TWIST_BURNING), LevelSequence.TWIST_ORDER.find(LevelData.TWIST_HEAVY) + 1, "burning arrows debut right after heavy arrows")
	var levels := LevelSequence.new(LevelCatalog.new())
	var debut := levels.debut_level(LevelSequence.TWIST_ORDER.find(LevelData.TWIST_BURNING))
	for number: int in range(1, debut):
		if levels.base_twists_for_level(number).has(LevelData.TWIST_BURNING):
			check(false, "no fire before its debut (level %d)" % number)
			break
	var level := levels.get_level(debut)
	check(level.new_twist == LevelData.TWIST_BURNING, "level %d debuts burning arrows" % debut)
	check(not level.fires.is_empty(), "with a fire")
	check(LevelData.TWIST_NAMES.has(LevelData.TWIST_BURNING) and LevelData.TWIST_DESCRIPTIONS.has(LevelData.TWIST_BURNING), "named and described for its pop-up")
	check(TwistDemo.TAPS.has(LevelData.TWIST_BURNING), "and it has a demo")


# --- BoardView -----------------------------------------------------------------

var _view: BoardView


func _setup_view(board: BoardState) -> void:
	_view = BoardView.new()
	_view.size = Vector2(500, 500)
	tree.root.add_child(_view)
	_view.set_board(board)
	_view.finish_intro()
	await wait_frames(1)


func _teardown_view() -> void:
	_view.queue_free()
	await wait_frames(1)


func _fx(kind: FireFx.Kind) -> Array:
	return _view.get_children().filter(func(n: Node) -> bool: return n is FireFx and not (n as FireFx).is_done() and (n as FireFx).kind == kind)


func test_view_fire_runs_only_on_its_clock() -> void:
	await _setup_view(_board([0], [Vector2i(0, 1)]))
	check(_view.has_fire(), "the board has fire")
	check_eq(_view.get_arrow_view(0).fire_stage, FireSpread.Stage.IGNITION, "its arrow wears the fire (Ignition)")
	check_eq(_view.get_arrow_view(1).fire_stage, FireSpread.Stage.NONE, "its link does not")
	for step: int in 40:
		_view._process(STEP)
	check(not _view.is_burning(1), "no spreading while the clock is stopped (pause, intro, pop-ups)")
	_view.fire_clock_running = true
	var sparked: Array = []
	var spread: Array = []
	_view.fire_sparked.connect(func(a: Arrow, b: Arrow) -> void: sparked.append([a.id, b.id]))
	_view.fire_spread.connect(func(a: Arrow, b: Arrow) -> void: spread.append([a.id, b.id]))
	for step: int in 13:
		_view._process(STEP)
	check_eq(sparked, [[0, 1]], "the embers set off")
	check_eq(_fx(FireFx.Kind.TRAVEL).size(), 1, "and fly across the board")
	check(_view.get_arrow_view(0).fire_spreading > 0.0, "the burning arrow flares (Fire spread)")
	for step: int in 4:
		_view._process(STEP)
	check_eq(spread, [[0, 1]], "the link catches")
	check(_view.get_arrow_view(1).fire_stage != FireSpread.Stage.NONE, "and wears the fire")
	check_eq(_fx(FireFx.Kind.IGNITE).size(), 1, "with the catching burst")
	await _teardown_view()


func test_view_escape_puts_the_fire_out_and_cancels_embers() -> void:
	await _setup_view(_board([0], [Vector2i(0, 1)]))
	_view.fire_clock_running = true
	var out: Array = []
	_view.fire_extinguished.connect(func(a: Arrow) -> void: out.append(a.id))
	for step: int in 13:
		_view._process(STEP)
	var travel: Array = _fx(FireFx.Kind.TRAVEL)
	check_eq(travel.size(), 1, "embers in the air")
	var leaving := _view.get_arrow_view(0)
	_view.tap_at(_view.cell_to_local(Vector2i(0, 4)))
	check_eq(out, [0], "the burning arrow got out: its fire is out")
	check(leaving.fire_escaping, "it flies off in the escape look")
	check_eq(_fx(FireFx.Kind.EXTINGUISH).size(), 1, "the fire goes out in smoke")
	for step: int in 40:
		_view._process(STEP)
	check(not _view.is_burning(1), "its pending spread was cancelled")
	check(not is_instance_valid(travel[0]) or (travel[0] as FireFx).is_done(), "its embers fizzled")
	await _teardown_view()


func test_view_failure_locks_the_board_and_restart_resets() -> void:
	var board := _board([0], [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)], 2)
	await _setup_view(board.duplicate_state())
	_view.fire_clock_running = true
	var critical: Array = []
	var failed: Array = []
	_view.fire_critical.connect(func(count: int, limit: int) -> void: critical.append([count, limit]))
	_view.fire_failed.connect(func(a: Arrow) -> void: failed.append(a.id))
	for step: int in 17:
		_view._process(STEP)
	check_eq(critical, [[2, 2]], "the critical warning at the limit")
	check(failed.is_empty() and not _view.input_locked, "the player still has a last chance")
	for step: int in 16:
		_view._process(STEP)
	check_eq(failed, [2], "one more catching: lost")
	check(_view.has_exploded() and _view.input_locked, "no more taps")
	check(_view.get_fire().is_stopped(), "the fire stops")
	_view._process(5.0)
	check_eq(failed.size(), 1, "only once")
	# Restart: a fresh board, every fire state reset.
	_view.input_locked = false
	_view.set_board(board.duplicate_state())
	check(not _view.has_exploded(), "a new attempt is not lost")
	check_eq(_view.get_fire().burning_count(), 1, "only the starting fire burns")
	check(is_equal_approx(_view.get_fire().time_to_spread(0, _view.get_board()), 4.0), "on a full delay")
	check_eq(_view.get_arrow_view(1).fire_stage, FireSpread.Stage.NONE, "the arrows it lit are plain again")
	check(_fx(FireFx.Kind.TRAVEL).is_empty(), "no embers left in the air")
	await _teardown_view()


func test_view_clearing_the_board_stops_the_fire() -> void:
	# Two free arrows: 0 burning, linked to 1.
	var board := BoardState.new(Vector2i(3, 3))
	var lit := board.add_arrow(Vector2i(0, 0), UP)
	var other := board.add_arrow(Vector2i(2, 2), DOWN)
	board.set_burning(lit)
	board.add_fire_link(lit, other)
	board.fire_rules.delay = 2.0
	await _setup_view(board)
	_view.fire_clock_running = true
	var cleared: Array = [0]
	_view.board_cleared.connect(func() -> void: cleared[0] += 1)
	for step: int in 5:
		_view._process(STEP)
	_view.tap_at(_view.cell_to_local(Vector2i(2, 2)))
	_view.tap_at(_view.cell_to_local(Vector2i(0, 0)))
	check_eq(cleared[0], 1, "cleared")
	check(_view.get_fire().is_stopped(), "the fire is stopped for good")
	check(_fx(FireFx.Kind.TRAVEL).is_empty(), "and nothing is in the air")
	await _teardown_view()


func test_view_plain_boards_are_unchanged() -> void:
	var board := BoardState.new(Vector2i(3, 3))
	board.add_arrow(Vector2i(0, 1), RIGHT)
	board.add_arrow(Vector2i(2, 1), UP)
	await _setup_view(board)
	_view.fire_clock_running = true
	check(not _view.has_fire(), "no fire on a plain board")
	for step: int in 20:
		_view._process(STEP)
	check(_view.get_children().all(func(n: Node) -> bool: return not n is FireFx), "no fire effects")
	_view.tap_at(_view.cell_to_local(Vector2i(0, 1)))
	check_eq(_view.get_board().arrow_count(), 2, "the usual blocking rule")
	_view.tap_at(_view.cell_to_local(Vector2i(2, 1)))
	_view.tap_at(_view.cell_to_local(Vector2i(0, 1)))
	check(_view.get_board().is_cleared(), "and the usual escapes")
	await _teardown_view()
