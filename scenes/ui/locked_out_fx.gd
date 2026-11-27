class_name LockedOutFx
extends Control
## Out of moves: the vault takes the board back. Two heavy chains whip in
## and cross over the board, a large gold padlock drops onto the crossing
## with its shackle open, then slams shut with a shockwave.
## Signals let the screen add sound and a short shake. Takes no touches.
##
## Cheap on phones: each chain is drawn once and only moved; the shockwave
## is its own small layer, so nothing big is redrawn while things move.

signal chains_arrived
signal slammed
signal finished

## The chains use the board's own link style, at this "cell" size.
const CHAIN_CELL := 190.0
const CHAIN_ANGLE := 0.62
const CHAIN_IN_SECONDS := 0.22
const CHAIN_STAGGER := 0.05
const LOCK_DROP_AT := 0.22
const LOCK_DROP_SECONDS := 0.3
const SLAM_AT := 0.62
const WAVE_SECONDS := 0.5
const HOLD_SECONDS := 0.3
const LOCK_HEIGHT := 250.0
## The chain crossing sits this far down the lock (inside the shackle loop).
const HANG_AT := 0.27

var _chains: Array[ChainStrip] = []
var _wave_layer := Node2D.new()
## The lock hangs from the chains: its shackle is drawn behind them and its
## body in front, so the chains pass through the shackle's loop.
var _lock := PadlockIcon.new()
var _shackle_back := PadlockIcon.new()
var _wave: float = -1.0:
	set(value):
		_wave = value
		_wave_layer.queue_redraw()
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shackle_back.parts = PadlockIcon.Parts.SHACKLE
	_shackle_back.size = Vector2(LOCK_HEIGHT * 0.75, LOCK_HEIGHT)
	add_child(_shackle_back)
	for side: int in 2:
		var chain := ChainStrip.new()
		chain.rotation = CHAIN_ANGLE if side == 0 else PI - CHAIN_ANGLE
		add_child(chain)
		_chains.append(chain)
	_wave_layer.draw.connect(_draw_wave)
	add_child(_wave_layer)
	_lock.parts = PadlockIcon.Parts.BODY
	_lock.size = Vector2(LOCK_HEIGHT * 0.75, LOCK_HEIGHT)
	add_child(_lock)

	hide()


## Total length of the moment (seconds) before the card should rise.
static func duration() -> float:
	return SLAM_AT + WAVE_SECONDS * 0.5 + HOLD_SECONDS


func play() -> void:
	stop()
	show()
	var center := size * 0.5
	var reach := size.length() * 0.6
	_wave_layer.position = center
	_tween = create_tween().set_parallel()
	for side: int in _chains.size():
		var chain := _chains[side]
		chain.setup(reach * 2.0, CHAIN_CELL)
		var along := Vector2.from_angle(chain.rotation)
		chain.position = center + along * reach * 2.0 * (-1.0 if side == 0 else 1.0)
		_tween.tween_property(chain, "position", center, CHAIN_IN_SECONDS).set_delay(side * CHAIN_STAGGER) \
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(chains_arrived.emit).set_delay(0.04)
	_lock.position = Vector2(center.x - _lock.size.x * 0.5, -_lock.size.y * 1.2)
	_set_lift(1.0)
	_lock.scale = Vector2.ONE
	_lock.pivot_offset = _lock.size * 0.5
	_sync_shackle()
	_wave = -1.0
	# Hanging from the crossing: the crossing sits inside the shackle loop.
	var resting := center - Vector2(_lock.size.x * 0.5, _lock.size.y * HANG_AT)
	_tween.tween_method(_place_lock, _lock.position, resting, LOCK_DROP_SECONDS).set_delay(LOCK_DROP_AT) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# The slam: shackle shuts hard, the lock squashes, a shockwave rings out.
	_tween.tween_method(_set_lift, 1.0, 0.0, 0.06).set_delay(SLAM_AT - 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(slammed.emit).set_delay(SLAM_AT)
	_tween.tween_method(_squash_lock, Vector2.ONE, Vector2(1.12, 0.9), 0.05).set_delay(SLAM_AT)
	_tween.tween_method(_squash_lock, Vector2(1.12, 0.9), Vector2.ONE, 0.22).set_delay(SLAM_AT + 0.05).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tween.tween_method(func(value: float) -> void: _wave = value, 0.0, 1.0, WAVE_SECONDS).set_delay(SLAM_AT)
	_tween.tween_callback(finished.emit).set_delay(duration())


## Hides everything (the attempt restarted, or +1 move).
func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_wave = -1.0
	hide()


func get_padlock() -> PadlockIcon:
	return _lock


## Both halves of the lock move together, in the same step.
func _place_lock(at: Vector2) -> void:
	_lock.position = at
	_shackle_back.position = at


func _squash_lock(by: Vector2) -> void:
	_lock.scale = by
	_shackle_back.scale = by


func _set_lift(value: float) -> void:
	_lock.shackle_lift = value
	_shackle_back.shackle_lift = value


func _sync_shackle() -> void:
	_shackle_back.position = _lock.position
	_shackle_back.scale = _lock.scale
	_shackle_back.pivot_offset = _lock.pivot_offset


func _draw_wave() -> void:
	if _wave < 0.0 or _wave >= 1.0:
		return
	var radius := lerpf(LOCK_HEIGHT * 0.35, size.length() * 0.45, _wave)
	var fade := 1.0 - _wave
	_wave_layer.draw_circle(Vector2.ZERO, radius * 0.6, Color(Palette.GOLD_LIGHT, 0.12 * fade * fade))
	_wave_layer.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(Palette.GOLD_LIGHT, 0.5 * fade), lerpf(16.0, 2.0, _wave), true)
	_wave_layer.draw_arc(Vector2.ZERO, radius * 0.86, 0.0, TAU, 48, Color(Palette.GOLD, 0.7 * fade), lerpf(10.0, 1.0, _wave), true)


## One straight chain, centred on its node, drawn once (moving or turning
## the node never redraws it).
class ChainStrip extends Node2D:
	var _length: float = 0.0
	var _cell: float = 0.0

	func setup(length: float, cell: float) -> void:
		if is_equal_approx(length, _length) and is_equal_approx(cell, _cell):
			return
		_length = length
		_cell = cell
		queue_redraw()

	func _draw() -> void:
		if _length <= 0.0:
			return
		var points := ChainLayer.link_positions(Vector2(-_length * 0.5, 0), Vector2(_length * 0.5, 0), _cell)
		for index: int in points.size():
			ChainLayer.draw_link(self, points[index], 0.0, index % 2 == 1, _cell)
