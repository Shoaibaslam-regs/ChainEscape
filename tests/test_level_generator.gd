extends TestSuite
## Generated levels and the endless LevelSequence.

const CATALOG_PATH := "res://levels/level_catalog.tres"
## Generated levels checked in depth. Covers the whole difficulty ramp and
## well past it.
const CHECKED_LEVEL_COUNT := 150

var _sequence: LevelSequence


func _get_sequence() -> LevelSequence:
	if _sequence == null:
		_sequence = LevelSequence.new(load(CATALOG_PATH))
	return _sequence


func test_sequence_starts_with_handmade_levels() -> void:
	var sequence := _get_sequence()
	var catalog: LevelCatalog = load(CATALOG_PATH)
	check(sequence.handmade_count() > 0, "has hand-made levels")
	check(sequence.get_level(1) == catalog.get_level(0), "level 1 is the first hand-made level")
	check(sequence.get_level(sequence.handmade_count()) == catalog.get_level(catalog.count() - 1), "last hand-made level")
	check(not sequence.is_generated(sequence.handmade_count()), "hand-made range")
	check(sequence.is_generated(sequence.handmade_count() + 1), "generated range starts right after")
	check(sequence.get_level(0) == null and sequence.get_level(-5) == null, "numbers below 1 have no level")


func test_generation_is_deterministic() -> void:
	var sequence := _get_sequence()
	var level_number := sequence.handmade_count() + 17
	var first := sequence.get_level(level_number)
	var second := sequence.get_level(level_number)
	check(first != null and second != null, "level generated")
	if first != null and second != null:
		check_eq(second.layout, first.layout, "same layout every time")
		check_eq(second.dependencies, first.dependencies, "same dependencies every time")


func test_different_levels_differ() -> void:
	var sequence := _get_sequence()
	var start := sequence.handmade_count() + 1
	var layouts: Dictionary[String, bool] = {}
	for level_number: int in range(start, start + 30):
		layouts[sequence.get_level(level_number).layout] = true
	check_eq(layouts.size(), 30, "30 consecutive generated levels are all distinct")


func test_generated_levels_are_valid_solvable_and_challenging() -> void:
	var sequence := _get_sequence()
	var start := sequence.handmade_count() + 1
	for level_number: int in range(start, start + CHECKED_LEVEL_COUNT):
		var label := "level %d" % level_number
		var level := sequence.get_level(level_number)
		check(level != null, "%s generated" % label)
		if level == null:
			continue
		var errors := PackedStringArray()
		var board := level.build_board(errors)
		check(board != null, "%s builds: %s" % [label, errors])
		if board == null:
			continue
		check(board.size.x >= LevelGenerator.MIN_COLUMNS and board.size.x <= LevelGenerator.MAX_COLUMNS + LevelGenerator.EXTRA_COLUMNS, "%s width in range" % label)
		check(board.size.y > board.size.x and board.size.y <= LevelGenerator.MAX_ROWS + LevelGenerator.EXTRA_ROWS, "%s is portrait and fits" % label)
		var free_count := 0
		for arrow: Arrow in board.get_arrows():
			if board.can_exit(arrow.id):
				free_count += 1
		check(free_count > 0, "%s has a first move" % label)
		check(float(free_count) / board.arrow_count() <= 0.5, "%s: at most half the arrows free at start (%d/%d)" % [label, free_count, board.arrow_count()])
		check(BoardSolver.count_solution_rounds(board) >= 3, "%s needs at least 3 rounds" % label)


func test_generated_dependencies_are_short_and_meaningful() -> void:
	var sequence := _get_sequence()
	var start := sequence.handmade_count() + 1
	var total_dependencies := 0
	for level_number: int in range(start, start + CHECKED_LEVEL_COUNT):
		var level := sequence.get_level(level_number)
		var board := level.build_board()
		var hardness := sequence.hardness_for(level_number)
		var max_keys := 2 if level.has_twist(LevelData.TWIST_DOUBLE_LOCKS) or level.master_cell != LevelData.NO_CELL or hardness >= LevelGenerator.DOUBLE_KEYS_FROM_HARDNESS else 1
		var reach := LevelGenerator.chain_reach(hardness)
		var key_counts: Dictionary[Vector2i, int] = {}
		for link: Vector4i in level.dependencies:
			var waiting := Vector2i(link.x, link.y)
			var required := Vector2i(link.z, link.w)
			var offset := required - waiting
			var allowed := maxi(reach, LevelGenerator.MASTER_KEY_REACH) if waiting == level.master_cell else reach
			check(maxi(absi(offset.x), absi(offset.y)) <= allowed, "level %d: dependency %s within reach %d" % [level_number, link, allowed])
			var waiting_arrow := board.get_arrow_at(waiting)
			# A spinner's starting direction is not the way it leaves.
			if not waiting_arrow.spinner:
				check(not board.get_exit_path(waiting_arrow.id).has(required), "level %d: dependency %s isn't already a path block" % [level_number, link])
			key_counts[waiting] = key_counts.get(waiting, 0) + 1
			check(key_counts[waiting] <= max_keys, "level %d: arrow %s waits for at most %d arrows" % [level_number, waiting, max_keys])
		total_dependencies += level.dependencies.size()
	check(total_dependencies > CHECKED_LEVEL_COUNT, "dependencies are common in generated levels (%d)" % total_dependencies)


func test_difficulty_increases_then_holds() -> void:
	var sequence := _get_sequence()
	var start := sequence.handmade_count() + 1
	var ramp_end := LevelSequence.WARMUP_END_LEVEL + LevelSequence.DIFFICULTY_RAMP_LEVELS
	check_eq(sequence.handmade_count(), 5, "levels 1-5 are the tutorial")
	check_eq(sequence.difficulty_for(start), LevelSequence.WARMUP_DIFFICULTY_START, "level 6 starts the warm-up gently")
	check_eq(sequence.difficulty_for(LevelSequence.WARMUP_END_LEVEL), LevelSequence.WARMUP_DIFFICULTY_END, "level 15 ends the warm-up")
	var warm := 0.0
	for level_number: int in range(start, LevelSequence.WARMUP_END_LEVEL + 1):
		if not sequence.is_extreme(level_number):
			check(sequence.difficulty_for(level_number) >= warm, "warm-up level %d is a step up" % level_number)
			warm = sequence.difficulty_for(level_number)
	check_eq(sequence.difficulty_for(ramp_end), 1.0, "hardest settings reached at end of ramp")
	check_eq(sequence.difficulty_for(ramp_end + 5000), 1.0, "and held there")
	var early := _average_arrows(sequence, start, 15)
	var late := _average_arrows(sequence, ramp_end, 15)
	check(late > early * 1.15, "late levels still have more arrows (%.1f vs %.1f)" % [late, early])


func test_far_levels_generate() -> void:
	var sequence := _get_sequence()
	for level_number: int in [1000, 99999, 1000000]:
		var level := sequence.get_level(level_number)
		check(level != null and BoardSolver.is_solvable(level.build_board()), "level %d playable" % level_number)


func test_next_level_is_prepared_in_the_background() -> void:
	var sequence := _get_sequence()
	sequence.prefetch(400)
	var started_at := Time.get_ticks_usec()
	while not sequence.is_cached(400) and Time.get_ticks_usec() - started_at < 5000000:
		await wait_frames(1)
	check(sequence.is_cached(400), "level 400 generated on a worker thread")
	var direct := LevelSequence.new(load("res://levels/level_catalog.tres")).get_level(400)
	check_eq(sequence.get_level(400).layout, direct.layout, "same level as generating it directly")
	sequence.finish_prefetch()


func test_generation_is_fast_enough() -> void:
	var sequence := _get_sequence()
	var start := sequence.handmade_count() + LevelSequence.DIFFICULTY_RAMP_LEVELS
	var started_at := Time.get_ticks_usec()
	for level_number: int in range(start, start + 20):
		sequence.get_level(level_number)
	var average_ms := (Time.get_ticks_usec() - started_at) / 20000.0
	print("  hardest-tier generation: %.1f ms per level (desktop)" % average_ms)
	# Generated on a worker thread while the previous level is played, so the
	# budget is "ready long before the player finishes", not "instant".
	# Includes EXTREME levels (every 3-4 levels), the slowest to build.
	# Boards are up to 9 x 15 with many chains to check.
	check(average_ms < 360.0, "hard levels generate in under 360 ms on desktop (%.1f ms)" % average_ms)
	var fresh := LevelSequence.new(load("res://levels/level_catalog.tres"))
	var big_started := Time.get_ticks_usec()
	fresh.get_level(400)
	var big_ms := (Time.get_ticks_usec() - big_started) / 1000.0
	print("  largest boards: %.0f ms (desktop)" % big_ms)
	check(big_ms < 900.0, "largest boards generate in under 900 ms on desktop (%.0f ms)" % big_ms)


func _average_arrows(sequence: LevelSequence, first_level: int, count: int) -> float:
	var total := 0
	for level_number: int in range(first_level, first_level + count):
		total += sequence.get_level(level_number).build_board().arrow_count()
	return float(total) / count


func test_challenge_pacing() -> void:
	var sequence := _get_sequence()
	var challenges: Array[int] = []
	for level_number: int in range(1, 1000):
		if sequence.is_challenge(level_number):
			challenges.append(level_number)
	check_eq(challenges[0], LevelSequence.FIRST_CHALLENGE_LEVEL, "first challenge")
	check(challenges.all(func(n: int) -> bool: return sequence.is_generated(n)), "never a hand-made level")
	for index: int in range(1, challenges.size()):
		var gap := challenges[index] - challenges[index - 1]
		check(gap >= LevelSequence.CHALLENGE_GAP_MIN and gap <= LevelSequence.CHALLENGE_GAP_MAX, "gap %d between %d and %d" % [gap, challenges[index - 1], challenges[index]])
	check(challenges.size() >= 30, "challenges keep coming (%d by level 1000)" % challenges.size())


func test_twists_are_introduced_then_mixed() -> void:
	for index: int in LevelSequence.TWIST_ORDER.size():
		check_eq(LevelSequence.twists_for_challenge(index), PackedStringArray([LevelSequence.TWIST_ORDER[index]]), "challenge %d debuts one twist" % index)
	for index: int in range(LevelSequence.COMBINE_FROM_CHALLENGE, 40):
		var twists := LevelSequence.twists_for_challenge(index)
		check(twists.size() == 2 and twists[0] != twists[1], "later challenges merge two different twists")


func test_twist_schedule() -> void:
	var sequence := _get_sequence()
	for level_number: int in range(1, LevelSequence.FIRST_CHALLENGE_LEVEL):
		check(sequence.base_twists_for_level(level_number).is_empty(), "no twists before the first debut (level %d)" % level_number)
	for index: int in LevelSequence.TWIST_ORDER.size():
		var debut := sequence.debut_level(index)
		var twist := LevelSequence.TWIST_ORDER[index]
		check_eq(sequence.base_twists_for_level(debut), PackedStringArray([twist]), "%s debuts at %d" % [twist, debut])
		for practice: int in range(1, LevelSequence.PRACTICE_LEVELS + 1):
			check_eq(sequence.base_twists_for_level(debut + practice), PackedStringArray([twist]), "%s practice at %d" % [twist, debut + practice])
	var first_merge := sequence.first_merge_level()
	check_eq(sequence.base_twists_for_level(first_merge), PackedStringArray([LevelSequence.TWIST_ORDER[0], LevelSequence.TWIST_ORDER[1]]), "first merge at %d uses the first two twists" % first_merge)
	check(sequence.get_level(first_merge).is_first_merge, "first merge flagged")
	check(sequence.get_level(50).is_first_master and not sequence.get_level(100).is_first_master, "only level 50 is the first master")


func test_random_twists_follow_the_rules() -> void:
	var sequence := _get_sequence()
	var singles := 0
	var merges := 0
	var counted := 0
	var previous := PackedStringArray()
	for level_number: int in range(LevelSequence.FIRST_CHALLENGE_LEVEL, 600):
		var twists := sequence.base_twists_for_level(level_number)
		var known: Array[String] = []
		for index: int in LevelSequence.TWIST_ORDER.size():
			if sequence.debut_level(index) <= level_number:
				known.append(LevelSequence.TWIST_ORDER[index])
		for twist: String in twists:
			check(known.has(twist), "level %d only uses introduced twists (%s)" % [level_number, twist])
		check(twists.size() <= 2, "level %d has at most two twists" % level_number)
		if twists.size() == 2:
			check(twists[0] != twists[1], "level %d merges two different twists" % level_number)
		var scheduled: Variant = sequence._scheduled_twists(level_number)
		var previous_scheduled: Variant = sequence._scheduled_twists(level_number - 1)
		if scheduled == null:
			for twist: String in twists:
				check(not previous.has(twist), "level %d does not repeat %s from the level before" % [level_number, twist])
			if level_number > sequence.debut_level(3) + LevelSequence.PRACTICE_LEVELS:
				counted += 1
				if twists.size() == 1:
					singles += 1
				elif twists.size() == 2:
					merges += 1
		previous = twists
	var single_rate := float(singles) / counted
	var merge_rate := float(merges) / counted
	check(single_rate > 0.12 and single_rate < 0.35, "single twists on roughly a quarter of ordinary levels (%.2f)" % single_rate)
	check(merge_rate > 0.07 and merge_rate < 0.25, "merges on roughly one in six (%.2f)" % merge_rate)


func test_challenge_levels_show_their_twists() -> void:
	var sequence := _get_sequence()
	var level_number := LevelSequence.FIRST_CHALLENGE_LEVEL
	for index: int in 12:
		var level := sequence.get_level(level_number)
		var label := "challenge level %d" % level_number
		check(level.is_challenge, "%s flagged" % label)
		check(not level.twists.is_empty(), "%s has twists" % label)
		check_eq(level.new_twist, LevelSequence.TWIST_ORDER[index] if index < LevelSequence.TWIST_ORDER.size() else "", "%s new twist" % label)
		var board := level.build_board()
		check(board != null and BoardSolver.is_solvable(level.build_board()), "%s solvable" % label)
		var uses := LevelGenerator.count_tile_uses(level)
		if level.has_twist(LevelData.TWIST_MIRRORS):
			check(uses.x >= LevelGenerator.MIN_TILE_USES, "%s: %d arrows bounce off mirrors" % [label, uses.x])
		if level.has_twist(LevelData.TWIST_BLACK_HOLES):
			check(uses.y >= LevelGenerator.MIN_TILE_USES, "%s: %d arrows fly through black holes" % [label, uses.y])
		if level.has_twist(LevelData.TWIST_WALLS):
			check(board.get_walls().size() >= 3, "%s has walls" % label)
			check(board.get_arrows().all(func(a: Arrow) -> bool: return not board.is_walled_in(a.id)), "%s: no arrow walled in for good" % label)
		if level.has_twist(LevelData.TWIST_DOUBLE_LOCKS):
			check(LevelGenerator.count_double_locks(level) >= LevelGenerator.MIN_DOUBLE_LOCKS, "%s has double locks" % label)
		if level.has_twist(LevelData.TWIST_LONG_CHAINS):
			check(LevelGenerator.longest_chain(level) >= LevelGenerator.MIN_LONG_CHAIN, "%s has a long chain (%d)" % [label, LevelGenerator.longest_chain(level)])
		level_number += LevelSequence.challenge_gap(index)


func test_master_arrow_every_fiftieth_level() -> void:
	var sequence := _get_sequence()
	check(not sequence.get_level(49).master_cell != LevelData.NO_CELL, "no master on level 49")
	for level_number: int in [50, 100, 150, 200, 250, 300]:
		var level := sequence.get_level(level_number)
		var label := "level %d" % level_number
		check(level.master_cell != LevelData.NO_CELL, "%s has a master arrow" % label)
		var board := level.build_board()
		var master := board.get_master_id()
		check(not board.can_exit(master), "%s: master can't leave at the start" % label)
		check(board.get_pending_requirements(master).size() >= 2, "%s: master is double-locked" % label)
		var rounds := BoardSolver.exit_rounds(level.build_board())
		check(not rounds.has(-1), "%s solvable" % label)
		var total: int = rounds.values().max()
		check(float(rounds[master]) / total >= LevelGenerator.MASTER_ROUND_MIN - 0.01, "%s: master frees mid-solve (round %d of %d)" % [label, rounds[master], total])


func test_next_special_countdown() -> void:
	var sequence := _get_sequence()
	check_eq(sequence.next_special_after(1), {"level": LevelSequence.FIRST_CHALLENGE_LEVEL, "kind": "vault"}, "first vault")
	var first := LevelSequence.FIRST_CHALLENGE_LEVEL
	check_eq(sequence.next_special_label(first - 7), "NEXT VAULT IN 7", "countdown")
	check_eq(sequence.next_special_label(first - 1), "VAULT NEXT", "vault next")
	check_eq(sequence.next_special_after(49), {"level": 50, "kind": "master"}, "master level coming up")
	check_eq(sequence.next_special_label(49), "MASTER LEVEL NEXT", "master next")
	check_eq(sequence.next_special_after(LevelSequence.FIRST_CHALLENGE_LEVEL)["level"], sequence.challenge_level(1), "after a vault, the next one")


func test_upcoming_label_for_play_button() -> void:
	var sequence := _get_sequence()
	check_eq(sequence.upcoming_label(LevelSequence.FIRST_CHALLENGE_LEVEL - 7), "VAULT IN 7", "countdown before the first vault")
	check_eq(sequence.upcoming_label(LevelSequence.FIRST_CHALLENGE_LEVEL), "VAULT CHALLENGE", "on the vault itself")
	check_eq(sequence.upcoming_label(50), "MASTER LEVEL", "on a master level")


func test_challenges_get_harder() -> void:
	var sequence := _get_sequence()
	var hardness: Array[float] = []
	for index: int in 15:
		hardness.append(sequence.hardness_for(sequence.challenge_level(index)))
	for index: int in range(1, hardness.size()):
		check(hardness[index] >= hardness[index - 1], "challenge %d at least as hard as the one before" % index)
	check(hardness[0] > 0.0 and hardness[14] == 1.0, "starts above ordinary levels and reaches the cap")
	var early := _average_challenge_stats(sequence, 0, 4)
	var late := _average_challenge_stats(sequence, 10, 4)
	check(late.x > early.x, "later challenges need more rounds (%.1f vs %.1f)" % [late.x, early.x])
	check(late.y > early.y, "later challenges have more dependencies (%.1f vs %.1f)" % [late.y, early.y])


func test_ordinary_levels_keep_getting_harder() -> void:
	var sequence := _get_sequence()
	check_eq(sequence.hardness_for(sequence.handmade_count() + 1), 0.0, "no extra hardness on the first generated level")
	check(sequence.hardness_for(LevelSequence.WARMUP_END_LEVEL) >= LevelSequence.WARMUP_HARDNESS_END - 0.001, "hard from level 15 on")
	check(sequence.hardness_for(100) >= 0.4, "clearly harder by level 100 (%.2f)" % sequence.hardness_for(100))
	var previous := 0.0
	for level_number: int in [30, 60, 100, 150, 220, 300]:
		if sequence.challenge_index(level_number) >= 0 or sequence.is_extreme(level_number):
			continue
		check(sequence.hardness_for(level_number) >= previous, "keeps rising at level %d" % level_number)
		previous = sequence.hardness_for(level_number)
	check(is_equal_approx(sequence.hardness_for(5001), LevelSequence.LATE_HARDNESS_MAX), "capped")
	for index: int in 10:
		var vault := sequence.challenge_level(index)
		var before := vault - 1
		while sequence.is_extreme(before) or sequence.challenge_index(before) >= 0:
			before -= 1
		check(sequence.hardness_for(vault) > sequence.hardness_for(before) + 0.2 or sequence.hardness_for(vault) == 1.0, "vault %d clearly harder than the ordinary level before it" % index)


func test_boards_grow_with_more_smaller_arrows() -> void:
	var sequence := _get_sequence()
	check_eq(sequence.size_for(LevelSequence.BOARD_GROWTH_START_LEVEL - 1), 0.0, "ordinary boards stay 8 x 10 at most during the warm-up")
	check_eq(sequence.size_for(1000), 1.0, "and grow to the largest size later")
	var biggest := Vector2i.ZERO
	var arrows := 0
	for level_number: int in range(400, 410):
		var board := sequence.get_level(level_number).build_board()
		biggest = Vector2i(maxi(biggest.x, board.size.x), maxi(biggest.y, board.size.y))
		arrows = maxi(arrows, board.arrow_count())
	check(biggest.x > LevelGenerator.MAX_COLUMNS and biggest.x <= LevelGenerator.MAX_COLUMNS + LevelGenerator.EXTRA_COLUMNS, "wider boards late (%d columns)" % biggest.x)
	check(biggest.y <= LevelGenerator.MAX_ROWS + LevelGenerator.EXTRA_ROWS, "never taller than the cap (%d rows)" % biggest.y)
	print("  late boards: up to %s with %d arrows" % [biggest, arrows])


## Average (rounds, dependencies) over [param count] challenges from [param first].
func _average_challenge_stats(sequence: LevelSequence, first: int, count: int) -> Vector2:
	var total := Vector2.ZERO
	for index: int in range(first, first + count):
		var level := sequence.get_level(sequence.challenge_level(index))
		total += Vector2(BoardSolver.count_solution_rounds(level.build_board()), level.dependencies.size())
	return total / count


func test_chains_reach_across_the_board() -> void:
	check_eq(LevelGenerator.chain_reach(0.0), 1, "gentle levels link neighbours only")
	check_eq(LevelGenerator.chain_reach(1.0), LevelGenerator.MAX_CHAIN_REACH, "hard levels reach far")
	var sequence := _get_sequence()
	var far_links := 0
	var links := 0
	var biggest := Vector2i.ZERO
	for level_number: int in range(400, 406):
		var level := sequence.get_level(level_number)
		var board := level.build_board()
		check(board != null and BoardSolver.is_solvable(level.build_board()), "level %d solvable" % level_number)
		biggest = Vector2i(maxi(biggest.x, board.size.x), maxi(biggest.y, board.size.y))
		for link: Vector4i in level.dependencies:
			links += 1
			if maxi(absi(link.x - link.z), absi(link.y - link.w)) >= 2:
				far_links += 1
	print("  late levels: %d chains, %d reach 2+ cells, boards up to %s" % [links, far_links, biggest])
	for level_number: int in range(400, 406):
		var level := sequence.get_level(level_number)
		var board := level.build_board()
		var arrows: Dictionary = {}
		for arrow: Arrow in board.get_arrows():
			arrows[arrow.cell] = true
		for index: int in level.dependencies.size():
			var link := level.dependencies[index]
			var others: Array[Vector4i] = level.dependencies.duplicate()
			others.remove_at(index)
			check(LevelGenerator.is_clear_link(Vector2i(link.x, link.y), Vector2i(link.z, link.w), arrows, others), "level %d: chain %s is clear (not over arrows, few crossings)" % [level_number, link])
	check(far_links * 4 >= links, "at least a quarter of late chains reach 2+ cells (%d of %d)" % [far_links, links])
	check(biggest.y >= 14, "late boards reach 14-15 rows (%d)" % biggest.y)


func test_extreme_levels_every_three_or_four() -> void:
	var sequence := _get_sequence()
	var extremes: Array[int] = []
	for level_number: int in range(1, 120):
		if sequence.is_extreme(level_number):
			extremes.append(level_number)
	check(extremes.size() > 25 and extremes[0] == LevelSequence.EXTREME_START, "extreme levels start early and keep coming")
	for index: int in range(1, extremes.size()):
		var gap := extremes[index] - extremes[index - 1]
		check(gap >= 3 and gap <= 7, "gap %d between extreme levels %d and %d" % [gap, extremes[index - 1], extremes[index]])
	for level_number: int in extremes:
		check(sequence.challenge_index(level_number) < 0 and not sequence.is_master_level(level_number), "level %d is not also a Vault or Master" % level_number)
	var level := sequence.get_level(extremes[0])
	var neighbour := sequence.get_level(extremes[0] + 1)
	check(level.is_extreme and not neighbour.is_extreme, "flagged for the label")
	var hard := BoardSolver.count_solution_rounds(level.build_board())
	var normal := BoardSolver.count_solution_rounds(neighbour.build_board())
	check(hard > normal, "an extreme level needs more steps (%d vs %d)" % [hard, normal])


func test_moves_vary_between_levels() -> void:
	var sequence := _get_sequence()
	var counts := {1: 0, 2: 0, 3: 0}
	for level_number: int in range(LevelSequence.MOVES_VARY_FROM, 400):
		var moves := sequence.moves_for(level_number)
		counts[moves] += 1
		check_eq(sequence.moves_for(level_number), moves, "level %d: same moves every time" % level_number)
		var board_size := sequence.size_for(level_number)
		if sequence.is_extreme(level_number):
			check_eq(moves, 1 if board_size < LevelSequence.MOVES_NO_ONE_FROM_SIZE else 2, "INSANE level %d: 1 wrong move (2 on big boards)" % level_number)
			continue
		if sequence.is_master_level(level_number) or board_size >= LevelSequence.MOVES_ALWAYS_THREE_FROM_SIZE:
			check_eq(moves, 3, "Master / biggest board level %d keeps 3 moves" % level_number)
		elif sequence.challenge_index(level_number) >= 0:
			check_eq(moves, 2, "Vault %d allows 2 moves" % level_number)
		if board_size >= LevelSequence.MOVES_NO_ONE_FROM_SIZE:
			check(moves >= 2, "big board at level %d never allows just 1 move" % level_number)
	check(counts[3] > counts[2] and counts[2] > counts[1] and counts[1] >= 5, "mostly 3, sometimes 2, now and then only 1 on small boards (%s)" % counts)
	for level_number: int in range(9, LevelSequence.MOVES_VARY_FROM):
		if not sequence.is_extreme(level_number):
			check_eq(sequence.moves_for(level_number), 3, "early level %d gives 3 moves" % level_number)


func test_special_arrows_appear_and_stay_solvable() -> void:
	var sequence := _get_sequence()
	for twist: String in LevelData.SPECIAL_ARROW_TWISTS:
		if not LevelSequence.TWIST_ORDER.has(twist):
			continue  # rocks: INSANE levels only (tested separately)
		var debut := sequence.debut_level(LevelSequence.TWIST_ORDER.find(twist))
		for level_number: int in [debut, debut + 1]:
			var level := sequence.get_level(level_number)
			check(level.has_twist(twist), "level %d has %s" % [level_number, twist])
			var count := level.spinners.size() if twist == LevelData.TWIST_SPINNERS else (level.frozen.size() if twist == LevelData.TWIST_FROZEN else level.twins.size())
			check(count > 0, "level %d really has %s (%d)" % [level_number, twist, count])
			check(BoardSolver.is_solvable(level.build_board()), "level %d with %s is solvable" % [level_number, twist])



func test_board_shapes_change_every_few_levels() -> void:
	var sequence := _get_sequence()
	check(sequence.shape_for(LevelSequence.SHAPES_FROM - 1).is_empty(), "no shapes before level %d" % LevelSequence.SHAPES_FROM)
	var kinds := {"rect": 0, "named": 0, "generated": 0}
	var names := {}
	var run_length := 1
	var longest_run := 0
	var previous := sequence.shape_for(LevelSequence.SHAPES_FROM)
	for level_number: int in range(LevelSequence.SHAPES_FROM, 400):
		var shape := sequence.shape_for(level_number)
		check_eq(sequence.shape_for(level_number), shape, "level %d keeps the same shape every time" % level_number)
		kinds[shape.get("kind", "rect")] += 1
		if shape.get("kind", "") == "named":
			names[shape["name"]] = true
		if level_number > LevelSequence.SHAPES_FROM:
			if shape == previous:
				run_length += 1
			else:
				longest_run = maxi(longest_run, run_length)
				run_length = 1
		previous = shape
	check(kinds["rect"] > 0 and kinds["named"] > 0 and kinds["generated"] > kinds["named"], "a mix: rectangles, named and more generated shapes (%s)" % kinds)
	check(names.size() >= 8, "many different named shapes come round (%d)" % names.size())
	check(longest_run <= LevelSequence.SHAPE_RUN_MAX * 2, "the board changes every few levels (longest same-shape stretch %d)" % longest_run)


func test_shaped_levels_are_solvable_and_keep_arrows_on_the_board() -> void:
	var sequence := _get_sequence()
	var seen := 0
	for level_number: int in range(LevelSequence.SHAPES_FROM, 120):
		var level := sequence.get_level(level_number)
		if level.shape_name.is_empty():
			continue
		seen += 1
		var board := level.build_board()
		check(not board.get_voids().is_empty(), "level %d (%s) has empty space around its shape" % [level_number, level.shape_name])
		for arrow: Arrow in board.get_arrows():
			check(not board.is_void(arrow.cell), "level %d: arrows only on the board" % level_number)
		check(BoardSolver.is_solvable(board), "level %d (%s) is solvable" % [level_number, level.shape_name])
	check(seen > 30, "plenty of shaped levels checked (%d)" % seen)


## Saved levels (LevelSequence's disk cache) are keyed by GENERATION_VERSION.
## If level output changes, phones would keep serving the old saved puzzles,
## so this fingerprint of a few generated levels must change together with
## that version: when this test fails, raise GENERATION_VERSION and put the
## new fingerprint (printed below) here.
const LEVEL_FINGERPRINT := {"version": 4, "sha256": "6e9c561caf735508978cb0c2d0599869158a321892f2834c18a8fdfa1304db7f"}


func test_saved_levels_match_the_generator() -> void:
	var sequence := LevelSequence.new(load(CATALOG_PATH))
	var parts := PackedStringArray()
	for level_number: int in [6, 30, 77, 150, 300]:
		var level := sequence.get_level(level_number)
		parts.append("%d|%s|%s|%s|%s|%s|%s" % [level_number, level.layout, level.dependencies, level.portals, level.frozen, level.spinners, level.twins])
	var fingerprint := "\n".join(parts).sha256_text()
	print("  level fingerprint: %s" % fingerprint)
	check_eq(LevelSequence.GENERATION_VERSION, LEVEL_FINGERPRINT["version"], "fingerprint recorded for this generation version")
	check_eq(fingerprint, LEVEL_FINGERPRINT["sha256"], "levels unchanged for this GENERATION_VERSION (if you changed level output on purpose, raise GENERATION_VERSION and update LEVEL_FINGERPRINT)")


func test_levels_saved_to_disk_load_back_the_same() -> void:
	var folder := "user://test_level_cache"
	_remove_folder(folder)
	var first := LevelSequence.new(load(CATALOG_PATH), folder)
	var built := first.get_level(40)
	check(first.is_saved_on_disk(40), "a built level is saved")
	var second := LevelSequence.new(load(CATALOG_PATH), folder)
	var started := Time.get_ticks_usec()
	var loaded := second.get_level(40)
	var load_ms := (Time.get_ticks_usec() - started) / 1000.0
	check(loaded != null and loaded.layout == built.layout and loaded.dependencies == built.dependencies and loaded.twists == built.twists and loaded.shape_name == built.shape_name, "and loads back exactly")
	check(load_ms < 50.0, "loading it is instant (%.1f ms)" % load_ms)
	DirAccess.make_dir_recursive_absolute(folder.path_join("v0"))
	LevelSequence.new(load(CATALOG_PATH), folder)
	check(not DirAccess.dir_exists_absolute(folder.path_join("v0")), "levels from older versions are removed")
	_remove_folder(folder)


func _remove_folder(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for sub: String in DirAccess.get_directories_at(folder):
		for file: String in DirAccess.get_files_at(folder.path_join(sub)):
			DirAccess.remove_absolute(folder.path_join(sub).path_join(file))
		DirAccess.remove_absolute(folder.path_join(sub))
	DirAccess.remove_absolute(folder)



func test_insane_levels_have_rock_traps_and_a_narrow_start() -> void:
	var sequence := _get_sequence()
	var insane := 0
	var with_rocks := 0
	var narrow := 0
	for level_number: int in range(LevelSequence.EXTREME_START, 120):
		if not sequence.is_extreme(level_number):
			continue
		insane += 1
		var level := sequence.get_level(level_number)
		check(level.has_twist(LevelData.TWIST_ROCKS), "INSANE level %d has rock arrows" % level_number)
		check(BoardSolver.is_solvable(level.build_board()), "INSANE level %d is solvable" % level_number)
		if not level.rocks.is_empty():
			with_rocks += 1
		var board := level.build_board()
		var free := board.get_arrows().filter(func(arrow: Arrow) -> bool: return board.can_exit(arrow.id)).size()
		if free <= 3:
			narrow += 1
	check(insane >= 20, "INSANE every 3-4 levels (%d by level 120)" % insane)
	check(with_rocks >= insane * 0.85, "nearly every INSANE level gets rocks (%d of %d)" % [with_rocks, insane])
	check(narrow >= insane / 2, "most INSANE levels start with 3 or fewer free arrows (%d of %d)" % [narrow, insane])
