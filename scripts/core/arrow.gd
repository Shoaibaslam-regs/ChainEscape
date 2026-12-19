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
## A wind arrow turns to face the way each arrow that leaves flew.
var wind: bool = false
## Time Freeze: moves left on its clock (0 = not frozen). Every move (an
## arrow leaving anywhere) ticks it down by one; at 0 the ice cracks.
var thaw: int = 0
## A ghost arrow flips each move: solid (it blocks and can be tapped) after
## an even number of moves, faded (arrows fly through it; it can't be
## tapped) after an odd number.
var ghost: bool = false
## A magnetic arrow pulls the nearest arrow straight behind it into the
## square it leaves.
var magnet: bool = false
## An electric arrow flies through chains and breaks every chain its path
## crosses (freeing those locks from those keys).
var electric: bool = false
## Id of the twin it leaves together with, or -1.
var twin: int = -1
## A rock arrow knocks a stone into the first square in front of it as it
## leaves; anything that needs that square must go first.
var rock: bool = false
## A bomb arrow's fuse in seconds (0 = no bomb): it must leave before the
## countdown ends. Pure data; the clock itself runs in BoardView.
var fuse: int = 0
## A heavy arrow's supports: ids of the arrows holding it up (set in the
## level, see LevelData.heavies). It cannot move while any of them is still
## on the board. Never contains duplicates.
var supports: Array[int] = []
## Burning Arrows: on fire from the start of the level, and the arrows its
## fire spreads to, in order (ids, set in the level, see
## LevelData.fire_links; never worked out from what stands nearby). The fire
## itself runs in FireSpread.
var burning: bool = false
var fire_links: Array[int] = []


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
