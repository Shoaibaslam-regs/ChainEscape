class_name Arrow
extends RefCounted
## One arrow on the board: a cell position and the direction it exits in.
## Pure data — no rendering or input.

enum Direction { UP, DOWN, LEFT, RIGHT }

var id: int
var cell: Vector2i
var direction: Direction
## Ids of arrows that must leave the board before this one may exit.
## Managed by BoardState.add_dependency; never contains duplicates.
var requires: Array[int] = []
## Special arrows (set through BoardState):
## A spinner turns a quarter clockwise each time another arrow leaves.
var spinner: bool = false
## Layers of ice left (0 = not frozen). Each time another arrow flies right
## past it (through a cell beside it), one layer cracks.
var thaw: int = 0
## Id of the twin it leaves together with, or -1.
var twin: int = -1
## A rock arrow knocks a stone into the first square in front of it as it
## leaves; anything that needs that square must go first.
var rock: bool = false


func _init(p_id: int, p_cell: Vector2i, p_direction: Direction) -> void:
	id = p_id
	cell = p_cell
	direction = p_direction


## The direction a quarter turn clockwise from [param dir].
static func clockwise(dir: Direction, steps: int = 1) -> Direction:
	const ORDER: Array[Direction] = [Direction.UP, Direction.RIGHT, Direction.DOWN, Direction.LEFT]
	return ORDER[posmod(ORDER.find(dir) + steps, 4)]


## Grid step for a direction. Grid y grows downward, so UP is (0, -1).
static func direction_to_vector(dir: Direction) -> Vector2i:
	match dir:
		Direction.UP:
			return Vector2i.UP
		Direction.DOWN:
			return Vector2i.DOWN
		Direction.LEFT:
			return Vector2i.LEFT
		Direction.RIGHT:
			return Vector2i.RIGHT
	push_error("Arrow: unknown direction %d" % dir)
	return Vector2i.ZERO
