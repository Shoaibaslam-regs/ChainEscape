class_name ClothNet
extends RefCounted
## The cloth of a hanging banner: a net of points joined by threads, hung
## from a bar by one or two short chains. It falls, folds and waves, and
## some moments after the last touch it remembers its straight shape, so it
## always comes to rest straight.
##
## Lengths are design pixels from the banner's top left corner. advance()
## touches nothing but the net, so a worker thread can run it.

const COLS := 7
const ROWS := 11
const COUNT := COLS * ROWS
const STEP := 1.0 / 180.0
const GRAVITY := 1500.0
## The chains, from the bar (above the cloth) to the top hem.
const CHAIN := 11.0
const HANG := 9.0
const RING_COLUMNS: Array[int] = [1, 5]
## How fast movement dies away, the push of a touch, how soft folds are.
const AIR := 1.35
const POKE := 520.0
const POKE_REACH := 36.0
const BEND := 5e-4
## Free for a moment, then the memory of the straight shape grows.
const FREE := 0.45
const GROW := 2.2
const MEMORY := 170.0
const MEMORY_LATE := 900.0
## A pull reaches this far; downwards the chains hold.
const REACH := 95.0
const REACH_DOWN := 12.0
const GRAB_REACH := 34.0
const STILL := 2.5

var size: Vector2
var pos := PackedVector3Array()
## True while there is something to work out.
var awake := false

var _speed := PackedVector3Array()
var _before := PackedVector3Array()
var _rest := PackedVector3Array()
var _from := PackedInt32Array()
var _to := PackedInt32Array()
var _length := PackedFloat32Array()
## 2 + how soft a thread is (for this step length).
var _soft := PackedFloat32Array()
var _rings := PackedInt32Array()
var _ring_at := PackedVector3Array()
var _since := 0.0
var _poked := false
var _quiet := 0.0
var _held := PackedInt32Array()
var _held_by := PackedVector3Array()
var _held_grip := PackedFloat32Array()
var _finger := Vector2.ZERO


## [param one_chain]: the right chain is off, so it hangs from its left ring.
func _init(p_size: Vector2, one_chain: bool = false) -> void:
	size = p_size
	var gap := Vector2(size.x / (COLS - 1), size.y / (ROWS - 1))
	for r: int in ROWS:
		for c: int in COLS:
			var u := float(c) / (COLS - 1)
			var s := float(r) / (ROWS - 1)
			pos.append(Vector3(c * gap.x, r * gap.y, 3.5 * sin(u * PI * 3.0 + s * 1.4) * s))
	for column: int in RING_COLUMNS.slice(0, 1) if one_chain else RING_COLUMNS:
		_rings.append(column)
		_ring_at.append(Vector3(pos[column].x, -HANG, 0.0))
	if one_chain:
		_hang_from(pos[_rings[0]])
	_rest = pos.duplicate()
	_before = pos.duplicate()
	_speed.resize(COUNT)
	for r: int in ROWS:
		for c: int in COLS:
			var i := r * COLS + c
			if c + 1 < COLS:
				_tie(i, i + 1, gap.x, 0.0)
			if r + 1 < ROWS:
				_tie(i, i + COLS, gap.y, 0.0)
			if c + 1 < COLS and r + 1 < ROWS:
				if (r + c) % 2 == 0:
					_tie(i, i + COLS + 1, gap.length(), 4e-5)
				else:
					_tie(i + 1, i + COLS, gap.length(), 4e-5)
			if c + 2 < COLS:
				# The top hem is stiff, as if sewn round a rod.
				_tie(i, i + 2, gap.x * 2.0, 0.0 if r == 0 else BEND)
			if r + 2 < ROWS:
				_tie(i, i + COLS * 2, gap.y * 2.0, BEND)
	_tie(0, COLS - 1, size.x, 0.0)


func _tie(from: int, to: int, length: float, softness: float) -> void:
	_from.append(from)
	_to.append(to)
	_length.append(length)
	_soft.append(2.0 + softness / (STEP * STEP))


## Turns the resting shape so its weight is right under its only ring.
func _hang_from(ring: Vector3) -> void:
	var turn := -atan2(size.x * 0.5 - ring.x, size.y * 0.48)
	var pin := Vector2(ring.x, CHAIN - HANG)
	for i: int in COUNT:
		var arm := Vector2(pos[i].x - ring.x, pos[i].y).rotated(-turn)
		pos[i] = Vector3(pin.x + arm.x, pin.y + arm.y, pos[i].z)


func ring_count() -> int:
	return _rings.size()


## Where a chain is fixed to the bar, and where it holds the cloth now.
func ring_line(index: int) -> Array[Vector2]:
	var held := pos[_rings[index]]
	return [Vector2(_ring_at[index].x, _ring_at[index].y), Vector2(held.x, held.y)]


## Where a point of the cloth is now; [param at] from (0, 0) to (1, 1).
func spot_at(at: Vector2) -> Vector2:
	var place := at.clampf(0.0, 1.0) * Vector2(COLS - 1, ROWS - 1)
	var c := mini(int(place.x), COLS - 2)
	var r := mini(int(place.y), ROWS - 2)
	var i := r * COLS + c
	var spot := pos[i].lerp(pos[i + 1], place.x - c).lerp(pos[i + COLS].lerp(pos[i + COLS + 1], place.x - c), place.y - r)
	return Vector2(spot.x, spot.y)


## The furthest any point is from its place at rest.
func away() -> float:
	var most := 0.0
	for i: int in COUNT:
		most = maxf(most, pos[i].distance_to(_rest[i]))
	return most


## A finger pushes the cloth in at [param at]; waves run out from there.
func poke(at: Vector2, strength: float = 1.0) -> void:
	var side := 1.0 if at.x < size.x * 0.5 else -1.0
	for i: int in COUNT:
		var near := exp(-Vector2(pos[i].x, pos[i].y).distance_squared_to(at) / (2.0 * POKE_REACH * POKE_REACH))
		_speed[i] += Vector3(0.42 * side, -0.12, -1.15) * POKE * near * strength
	_stir(true)


## A breath of wind from one side (-1 or 1).
func gust(side: float, strength: float = 1.0) -> void:
	for i: int in COUNT:
		var s := float(i / COLS) / (ROWS - 1)
		var u := float(i % COLS) / (COLS - 1)
		_speed[i] += Vector3(side * 0.2 * s, 0.0, 0.26 * s * sin(u * 6.0 + s * 4.0)) * POKE * strength
	_stir(true)


func _stir(poked: bool) -> void:
	_since = 0.0
	_poked = poked
	_quiet = 0.0
	awake = true


## Takes hold of the cloth round [param at].
func grab(at: Vector2) -> void:
	_held.clear()
	_held_by.clear()
	_held_grip.clear()
	for i: int in COUNT:
		var by := Vector2(pos[i].x, pos[i].y) - at
		var far := by.length()
		if far < GRAB_REACH:
			_held.append(i)
			_held_by.append(Vector3(by.x, by.y, 0.0))
			_held_grip.append(0.28 * (1.0 - far / GRAB_REACH) + 0.02)
	_finger = at
	_stir(false)


## The finger moved [param by] from where it took hold at [param from].
func pull(from: Vector2, by: Vector2) -> void:
	var far := maxf(by.length(), 0.001)
	var reached := by / far * REACH * tanh(far / REACH)
	if reached.y > 0.0:
		reached.y = REACH_DOWN * tanh(reached.y / 30.0)
	_finger = from + reached
	awake = true


func release() -> void:
	_held.clear()
	_stir(false)


func advance(steps: int) -> void:
	for step: int in steps:
		if not awake:
			return
		_step()


func _step() -> void:
	var held := not _held.is_empty()
	_since = 0.0 if held else _since + STEP
	var grown := clampf((_since - FREE) / GROW, 0.0, 1.0)
	var late := maxf((grown - 0.55) / 0.45, 0.0)
	var memory := MEMORY * grown * grown + MEMORY_LATE * late * late
	var give := 2.5e-4 * late * late / (STEP * STEP)
	var keep := exp(-(AIR + sqrt(memory) * 0.5) * STEP)
	var fall := GRAVITY * STEP
	var recall := memory * STEP
	for i: int in COUNT:
		var speed := _speed[i] * keep
		speed.y += fall
		var place := pos[i]
		if recall > 0.0:
			speed += (_rest[i] - place) * recall
		_before[i] = place
		pos[i] = place + speed * STEP
	for k: int in _from.size():
		var a := _from[k]
		var b := _to[k]
		var start := pos[a]
		var end := pos[b]
		var along := end - start
		var length := along.length()
		if length > 0.00001:
			along *= (length - _length[k]) / (length * (_soft[k] + give))
			pos[a] = start + along
			pos[b] = end - along
	for k: int in _rings.size():
		var arm := pos[_rings[k]] - _ring_at[k]
		if arm.length_squared() > CHAIN * CHAIN:
			pos[_rings[k]] = _ring_at[k] + arm.normalized() * CHAIN
	for k: int in _held.size():
		var i := _held[k]
		var wanted := Vector3(_finger.x, _finger.y, 16.0) + _held_by[k]
		pos[i] = pos[i].lerp(wanted, _held_grip[k])
	# Right after letting go nothing may shoot away: it falls back, softly.
	var top := 430.0 if _since < 0.35 and not _poked and not held else 3000.0
	var fastest := 0.0
	for i: int in COUNT:
		var speed := ((pos[i] - _before[i]) / STEP).limit_length(top)
		_speed[i] = speed
		fastest = maxf(fastest, speed.length_squared())
	if held or _since < FREE + GROW or fastest > STILL * STILL:
		_quiet = 0.0
	else:
		_quiet += STEP
		awake = _quiet < 0.3
