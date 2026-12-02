class_name BrokenKeyFx
extends Control
## Out of moves: the last key (the moves are keys) flies from the key row
## to the middle of the screen, strains while a crack spreads across its
## shaft, then snaps in two: head and blade spin apart and fall while gold
## shards burst from the break. Signals let the screen add sound and a
## short shake. Cheap on phones: the halves are drawn once and only moved.
## Takes no touches.

signal arrived
signal snapped
signal finished

const KEY_LENGTH := 300.0
const FLY_SECONDS := 0.38
const STRAIN_SECONDS := 0.32
const SNAP_AT := FLY_SECONDS + STRAIN_SECONDS
const FALL_SECONDS := 0.65
const HOLD_SECONDS := 0.15
const SHARD_COUNT := 14
const SHARD_GRAVITY := 1400.0
## The key is tilted as it hangs in the middle.
const TILT := -0.22

var _head := KeyShape.new()
var _blade := KeyShape.new()
var _tween: Tween
## Each: [position, velocity, spin, angle, life].
var _shards: Array[Array] = []
var _flash: float = 0.0:
	set(value):
		_flash = value
		queue_redraw()
var _break_point: Vector2 = Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.part = KeyShape.Part.HEAD
	_blade.part = KeyShape.Part.BLADE
	for half: KeyShape in [_head, _blade]:
		half.length = KEY_LENGTH
		add_child(half)
	hide()
	set_process(false)


## Total length of the moment (seconds) before the card should rise.
static func duration() -> float:
	return SNAP_AT + FALL_SECONDS + HOLD_SECONDS


## [param from]: where the last key sat in the key row (local coordinates).
func play(from: Vector2) -> void:
	stop()
	show()
	var center := size * 0.5
	_break_point = center
	_shards.clear()
	_flash = 0.0
	for half: KeyShape in [_head, _blade]:
		half.position = from
		half.rotation = TILT - 0.35
		half.scale = Vector2.ONE * 0.12
		half.modulate = Color(1, 1, 1, 0)
		half.crack = 0.0
	# Whole until it snaps: the head draws the full key, the blade waits.
	_head.part = KeyShape.Part.WHOLE
	_blade.visible = false
	_tween = create_tween().set_parallel()
	# The key leaves the row and swoops to the middle, growing.
	for half: KeyShape in [_head, _blade]:
		_tween.tween_property(half, "modulate:a", 1.0, 0.08)
		_tween.tween_property(half, "position", center, FLY_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_property(half, "scale", Vector2.ONE, FLY_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_property(half, "rotation", TILT, FLY_SECONDS)
	_tween.tween_callback(arrived.emit).set_delay(FLY_SECONDS)
	# It strains: trembles while the crack spreads (drawn on the head half,
	# which carries the crack line across the break).
	_tween.tween_method(_strain.bind(center), 0.0, 1.0, STRAIN_SECONDS).set_delay(FLY_SECONDS)
	# Snap: the halves spin apart and fall; shards burst; a flash.
	_tween.tween_callback(_snap).set_delay(SNAP_AT)
	var along := Vector2.from_angle(TILT)
	_tween.tween_property(_head, "position", center - along * 90.0 + Vector2(0, 340), FALL_SECONDS).set_delay(SNAP_AT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(_head, "rotation", TILT - 1.3, FALL_SECONDS).set_delay(SNAP_AT).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_blade, "position", center + along * 110.0 + Vector2(0, 380), FALL_SECONDS).set_delay(SNAP_AT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(_blade, "rotation", TILT + 1.6, FALL_SECONDS).set_delay(SNAP_AT).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for half: KeyShape in [_head, _blade]:
		_tween.tween_property(half, "modulate:a", 0.0, FALL_SECONDS * 0.6).set_delay(SNAP_AT + FALL_SECONDS * 0.4)
	_tween.tween_callback(finished.emit).set_delay(duration())


## Hides everything (the attempt restarted, or +1 move).
func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_shards.clear()
	set_process(false)
	hide()


func get_halves() -> Array[KeyShape]:
	return [_head, _blade]


func _strain(amount: float, center: Vector2) -> void:
	var tremble := Vector2(sin(amount * 90.0), cos(amount * 70.0)) * 4.0 * amount
	for half: KeyShape in [_head, _blade]:
		half.position = center + tremble
	_head.crack = amount


func _snap() -> void:
	_head.part = KeyShape.Part.HEAD
	_head.crack = 0.0
	_blade.visible = true
	_break_point = _head.position
	snapped.emit()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for index: int in SHARD_COUNT:
		var angle := rng.randf_range(-PI, 0.0)
		_shards.append([_break_point, Vector2.from_angle(angle) * rng.randf_range(220.0, 620.0), rng.randf_range(-12.0, 12.0), rng.randf_range(0.0, TAU), rng.randf_range(0.5, 0.9)])
	_flash = 1.0
	create_tween().tween_property(self, "_flash", 0.0, 0.35)
	set_process(true)


func _process(delta: float) -> void:
	for shard: Array in _shards:
		shard[1] = (shard[1] as Vector2) + Vector2(0, SHARD_GRAVITY * delta)
		shard[0] = (shard[0] as Vector2) + (shard[1] as Vector2) * delta
		shard[3] = float(shard[3]) + float(shard[2]) * delta
		shard[4] = float(shard[4]) - delta
	_shards = _shards.filter(func(shard: Array) -> bool: return float(shard[4]) > 0.0)
	if _shards.is_empty() and _flash <= 0.0:
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if _flash > 0.0:
		draw_circle(_break_point, KEY_LENGTH * 0.25 * (1.5 - _flash * 0.5), Color(Palette.GOLD_LIGHT, 0.35 * _flash))
		draw_arc(_break_point, KEY_LENGTH * (0.15 + 0.4 * (1.0 - _flash)), 0.0, TAU, 40, Color(1, 1, 1, 0.7 * _flash), 6.0 * _flash + 1.0, true)
	for shard: Array in _shards:
		var fade := clampf(float(shard[4]) / 0.3, 0.0, 1.0)
		draw_set_transform(shard[0], shard[3])
		draw_colored_polygon(PackedVector2Array([Vector2(-7, -4), Vector2(8, -2), Vector2(2, 6)]), Color(Palette.GOLD_LIGHT, fade))
	draw_set_transform(Vector2.ZERO)
