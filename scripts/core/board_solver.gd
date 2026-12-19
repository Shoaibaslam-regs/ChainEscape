class_name BoardSolver
extends RefCounted
## Solvability check for a board.
##
## Exact for the basic rules: removing an arrow never blocks or locks any
## other arrow, so removing every free arrow each round can never lead into
## a dead end. If this greedy approach gets stuck, no order would work.
## Time Freeze clocks, twins and electric arrows keep that property. Wind
## arrows do not (their path changes with every release), nor do ghosts
## (they block again every other move), magnets (a pull moves an arrow) or
## rocks (a stone can seal arrows in), so boards with those are solved one
## release at a time with a small search (see solve_sequence).

## Search budget for boards with special arrows.
const MAX_SEARCH_STEPS := 4000


## Clears [param board] round by round, where each round removes every arrow
## that is free at the start of that round. The board is modified, so pass
## a fresh copy. Returns the number of rounds needed (0 for an empty board),
## or -1 if some arrows can never leave.
static func count_solution_rounds(board: BoardState) -> int:
	var rounds := exit_rounds(board)
	if rounds.has(-1):
		return -1
	var highest := 0
	for value: int in rounds.values():
		highest = maxi(highest, value)
	return highest


## Clears [param board] round by round and returns, for each arrow id, the
## round (1-based) in which it left. If arrows get stuck the result has the
## key -1. A master arrow's release ends the solve: everything left leaves in
## that round. The board is modified, so pass a fresh copy.
static func exit_rounds(board: BoardState) -> Dictionary[int, int]:
	if board.has_specials():
		return _sequence_rounds(board)
	var rounds: Dictionary[int, int] = {}
	var round_number := 0
	while not board.is_cleared():
		round_number += 1
		var free_arrows: Array[Arrow] = []
		for arrow: Arrow in board.get_arrows():
			if board.can_exit(arrow.id):
				free_arrows.append(arrow)
		if free_arrows.is_empty():
			rounds[-1] = round_number
			return rounds
		for arrow: Arrow in free_arrows:
			if board.get_arrow(arrow.id) == null:
				continue
			var remaining := board.get_arrows() if board.is_master(arrow.id) else ([arrow] as Array[Arrow])
			board.try_exit(arrow.id)
			for gone: Arrow in remaining:
				rounds[gone.id] = round_number
	return rounds


static func is_solvable(board: BoardState) -> bool:
	return count_solution_rounds(board) >= 0


## Boards with special arrows: each release is its own "round". Arrows that
## never leave give the key -1.
static func _sequence_rounds(board: BoardState) -> Dictionary[int, int]:
	var rounds: Dictionary[int, int] = {}
	var order := solve_sequence(board)
	if order.is_empty() and not board.is_cleared():
		rounds[-1] = 1
		return rounds
	for step: int in order.size():
		var arrow := board.get_arrow(order[step])
		var twin := board.get_twin(order[step])
		var gone := board.get_arrows() if board.is_master(order[step]) else ([arrow] as Array[Arrow])
		if twin != null:
			gone.append(twin)
		board.try_exit(order[step])
		for leaving: Arrow in gone:
			rounds[leaving.id] = step + 1
	return rounds


## A release order that clears [param board] (ids, one per release; a twin
## release takes its twin along), or [] if none was found. The board is not
## modified. Free wind arrows and solid ghosts are tried first (the next
## move can turn or fade them); then a plain arrow for each direction (wind
## arrows turn to face it), a twin pair, magnets and rocks.
static func solve_sequence(board: BoardState) -> Array[int]:
	var budget: Array[int] = [MAX_SEARCH_STEPS]
	var order: Array[int] = []
	if _search(_copy(board), order, budget):
		return order
	return []


static func _search(board: BoardState, order: Array[int], budget: Array[int]) -> bool:
	if board.is_cleared():
		return true
	budget[0] -= 1
	if budget[0] < 0:
		return false
	var urgent: Array[int] = []
	var singles: Dictionary[Arrow.Direction, int] = {}
	var pair := -1
	var safe_rock := -1
	var magnets: Array[int] = []
	var risky_rocks: Array[int] = []
	var any_wind := false
	for arrow: Arrow in board.get_arrows():
		any_wind = any_wind or arrow.wind
		if not board.can_exit(arrow.id):
			continue
		if board.is_master(arrow.id):
			order.append(arrow.id)
			return true
		if arrow.rock:
			if _stone_is_harmless(board, arrow):
				if safe_rock < 0:
					safe_rock = arrow.id
			else:
				risky_rocks.append(arrow.id)
		elif arrow.wind or arrow.ghost:
			urgent.append(arrow.id)
		elif arrow.magnet:
			magnets.append(arrow.id)
		elif arrow.twin >= 0:
			if pair < 0:
				pair = arrow.id
		elif not singles.has(arrow.direction):
			singles[arrow.direction] = arrow.id
	var choices: Array[int] = []
	choices.append_array(urgent)
	# Which plain arrow goes only matters to wind arrows (they face it).
	if any_wind:
		choices.append_array(singles.values())
	elif not singles.is_empty():
		choices.append(singles.values()[0])
	choices.append(pair)
	choices.append(safe_rock)
	choices.append_array(magnets)
	# A rock whose stone would seal someone in is tried last (backtracking
	# shows whether it was a trap).
	choices.append_array(risky_rocks)
	for choice: int in choices:
		if choice < 0:
			continue
		var next := _copy(board)
		next.try_exit(choice)
		order.append(choice)
		if _search(next, order, budget):
			return true
		order.pop_back()
	return false


## True if [param rock]'s stone would land where no other arrow still needs
## to fly (so releasing it now can't seal anyone in).
static func _stone_is_harmless(board: BoardState, rock: Arrow) -> bool:
	var stone := board.rock_stone_cell(rock.id)
	if stone == LevelData.NO_CELL:
		return true
	for other: Arrow in board.get_arrows():
		if other.id != rock.id and other.id != rock.twin and board.get_exit_path(other.id).has(stone):
			return false
	return true


## An independent copy of [param board] in its current state.
static func _copy(board: BoardState) -> BoardState:
	return board.duplicate_state()
