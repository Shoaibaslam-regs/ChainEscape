class_name ChainStage
extends BoardStage
## A small board showing a chain skin: a locked arrow chained to its key. With
## [member loop] on, the key leaves, the chain and lock break, the freed arrow
## follows, and it starts again (the Shop's cards, Settings' preview).

## Seconds the whole chain rests, then how long its break is watched, and the
## pause after the freed arrow left.
const REST := 1.1
const WATCH := 2.0
const LEFT := 0.8

## Cells of the board shown; the chain runs along its [member row].
var grid := Vector2i(3, 3)
var row := 2
## The key on the left and its locked arrow on the right, instead of the
## other way round.
var key_first := false
var loop := false:
	set(value):
		loop = value
		_time = 0.0
		_step = 0
		set_process(value)
		live = value
var _time := 0.0
var _step := 0
var _lock_id := 0


func _init() -> void:
	super()
	set_process(false)


func show_theme(theme: Dictionary) -> void:
	super(theme)
	_reset()


func _key_cell() -> Vector2i:
	return Vector2i(0 if key_first else grid.x - 1, row)


func _lock_cell() -> Vector2i:
	return Vector2i(grid.x - 1 if key_first else 0, row)


func _reset() -> void:
	for child: Node in _board.get_children():
		if child is PremiumBreak or child is ChainBreakEffect or child is LockBreak:
			child.queue_free()
	var board := BoardState.new(grid)
	_lock_id = board.add_arrow(_lock_cell(), Arrow.Direction.DOWN if key_first else Arrow.Direction.UP)
	board.add_dependency(_lock_id, board.add_arrow(_key_cell(), Arrow.Direction.LEFT if key_first else Arrow.Direction.RIGHT))
	set_board(board)
	_time = 0.0
	_step = 0


func _process(delta: float) -> void:
	if _theme.is_empty() or not is_visible_in_tree():
		return
	_time += delta
	if _step == 0 and _time >= REST:
		_board.tap_at(_board.cell_to_local(_key_cell()))
		_step = 1
	elif _step == 1 and _time >= REST + WATCH:
		_board.tap_at(_board.cell_to_local(_lock_cell()))
		_step = 2
	elif _step == 2 and _time >= REST + WATCH + LEFT:
		_reset()
