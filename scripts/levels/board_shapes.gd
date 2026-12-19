class_name BoardShapes
extends RefCounted
## Board shapes: which cells of the board's rectangle belong to the board.
## The rest are "void": empty air that arrows fly across (nothing sits there).
##
## A shape is {"kind": "named" | "generated", "name": String, "seed": int}.
## Named shapes (diamond, heart, ring...) come back now and then in varied
## forms (turned, mirrored, stretched, sometimes with a hole); generated
## shapes (symmetric blobs, cut-out boards, island groups) are made from the
## seed, so no two are the same. The same shape and board size always give
## the same cells.

const NAMED: Array[String] = ["diamond", "heart", "cross", "ring", "hourglass", "circle", "star", "arrow", "islands", "octagon", "frame"]
const GENERATED: Array[String] = ["blob", "cutout", "isles"]
## Named shapes that are never turned or flipped upside down.
const UPRIGHT: Array[String] = ["heart", "star", "arrow"]
## A shape must keep at least this share of the rectangle (and this many
## cells) to leave room for a real puzzle.
const MIN_SHARE := 0.48
const MIN_CELLS := 26


## The void cells for [param shape] on a board of [param board_size].
## Empty for a plain rectangle or if the shape would leave too little room.
static func voids(shape: Dictionary, board_size: Vector2i) -> Dictionary[Vector2i, bool]:
	var result: Dictionary[Vector2i, bool] = {}
	if shape.is_empty():
		return result
	var rng := RandomNumberGenerator.new()
	rng.seed = int(shape.get("seed", 0))
	var inside := _inside_test(shape, rng)
	# Variations: turned a quarter, mirrored, stretched.
	# Shapes with a clear "up" (heart, star, arrow) are only ever mirrored.
	var upright := UPRIGHT.has(String(shape.get("name", "")))
	var turn := rng.randi_range(0, 1) == 1 and not upright
	var flip_x := rng.randf() < 0.5
	var flip_y := rng.randf() < 0.3 and not upright
	var stretch := Vector2(rng.randf_range(0.92, 1.08), rng.randf_range(0.92, 1.08))
	for y: int in board_size.y:
		for x: int in board_size.x:
			var u := ((x + 0.5) / board_size.x * 2.0 - 1.0) * stretch.x
			var v := ((y + 0.5) / board_size.y * 2.0 - 1.0) * stretch.y
			if flip_x:
				u = -u
			if flip_y:
				v = -v
			if turn:
				var held := u
				u = v
				v = held
			if not inside.call(u, v):
				result[Vector2i(x, y)] = true
	_remove_lone_cells(result, board_size)
	var kept := board_size.x * board_size.y - result.size()
	if kept < maxi(MIN_CELLS, roundi(board_size.x * board_size.y * MIN_SHARE)):
		result.clear()
	return result


## A test (u, v) -> bool for the shape, in -1..1 board coordinates.
static func _inside_test(shape: Dictionary, rng: RandomNumberGenerator) -> Callable:
	var name := String(shape.get("name", ""))
	match name:
		"diamond":
			return func(u: float, v: float) -> bool: return absf(u) + absf(v) <= 1.08
		"circle":
			return func(u: float, v: float) -> bool: return u * u + v * v <= 1.05
		"ring":
			return func(u: float, v: float) -> bool:
				var r := u * u + v * v
				return r <= 1.05 and r >= 0.16
		"cross":
			var arm := rng.randf_range(0.36, 0.46)
			return func(u: float, v: float) -> bool: return absf(u) <= arm or absf(v) <= arm
		"hourglass":
			return func(u: float, v: float) -> bool: return absf(u) <= 0.3 + 0.8 * absf(v)
		"heart":
			return func(u: float, v: float) -> bool:
				var hx := u * 1.25
				var hy := -v * 1.3 + 0.3
				var a := hx * hx + hy * hy - 1.0
				return a * a * a - hx * hx * hy * hy * hy <= 0.0
		"star":
			return func(u: float, v: float) -> bool:
				var angle := atan2(u, -v)
				var reach := lerpf(0.55, 1.05, pow(absf(cos(angle * 2.5)), 0.7))
				return sqrt(u * u + v * v) <= reach
		"arrow":
			return func(u: float, v: float) -> bool:
				if v >= -0.15:
					return absf(u) <= 0.36
				return absf(u) <= (v + 1.05) * 1.15
		"islands":
			return func(u: float, v: float) -> bool:
				return Vector2(u + 0.42, v + 0.45).length() <= 0.62 or Vector2(u - 0.42, v - 0.45).length() <= 0.62
		"octagon":
			return func(u: float, v: float) -> bool: return absf(u) + absf(v) <= 1.45
		"frame":
			var hole := Vector2(rng.randf_range(0.3, 0.42), rng.randf_range(0.25, 0.38))
			return func(u: float, v: float) -> bool: return not (absf(u) < hole.x and absf(v) < hole.y)
		"blob":
			# A balanced, left-right symmetric outline.
			var waves: Array[Vector2] = []
			for k: int in range(2, 6):
				waves.append(Vector2(k, rng.randf_range(0.0, 0.14)))
			var base := rng.randf_range(0.82, 0.92)
			return func(u: float, v: float) -> bool:
				var angle := atan2(absf(u), -v)
				var reach := base
				for wave: Vector2 in waves:
					reach += wave.y * cos(wave.x * angle)
				return sqrt(u * u + v * v) <= reach
		"cutout":
			# The full board with notches cut from its corners and sides,
			# sometimes a hole punched in the middle.
			var cuts: Array[Rect2] = []
			for corner: int in rng.randi_range(2, 4):
				var w := rng.randf_range(0.35, 0.7)
				var h := rng.randf_range(0.3, 0.6)
				var at := Vector2(-1.0 if corner % 2 == 0 else 1.0 - w, -1.0 if corner < 2 else 1.0 - h)
				cuts.append(Rect2(at, Vector2(w, h)))
			if rng.randf() < 0.5:
				cuts.append(Rect2(Vector2(-0.25, -0.2), Vector2(0.5, 0.4)))
			return func(u: float, v: float) -> bool:
				for cut: Rect2 in cuts:
					if cut.has_point(Vector2(u, v)):
						return false
				return true
		"isles":
			# Two or three round islands that touch, mirrored left to right,
			# spread from top to bottom so the shape fills the board's height
			# (never all bunched at one end, which left half the board empty).
			var spots: Array[Vector3] = []
			var count := rng.randi_range(2, 3)
			for index: int in count:
				var x := rng.randf_range(0.2, 0.5)
				var y := lerpf(-0.5, 0.5, float(index) / float(count - 1)) + rng.randf_range(-0.06, 0.06)
				spots.append(Vector3(x, y, rng.randf_range(0.5, 0.68)))
			return func(u: float, v: float) -> bool:
				for spot: Vector3 in spots:
					if Vector2(absf(u) - spot.x, v - spot.y).length() <= spot.z:
						return true
				return false
	return func(_u: float, _v: float) -> bool: return true


## A board cell with no board neighbour would be a lonely island: void it.
static func _remove_lone_cells(void_cells: Dictionary[Vector2i, bool], board_size: Vector2i) -> void:
	for y: int in board_size.y:
		for x: int in board_size.x:
			var cell := Vector2i(x, y)
			if void_cells.has(cell):
				continue
			var lonely := true
			for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var next := cell + step
				if next.x >= 0 and next.y >= 0 and next.x < board_size.x and next.y < board_size.y and not void_cells.has(next):
					lonely = false
					break
			if lonely:
				void_cells[cell] = true
