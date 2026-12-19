class_name PremiumBreak
extends Node2D
## Plays a premium chain skin's own break (PremiumChain): one chain, or one
## lock. Total Eclipse's lock takes its chains inside with it, so there the
## lock's effect carries them. Purely visual; frees itself when done.

var style: String
var cell_size: float = 64.0
var _is_lock := false
var _hold: Vector2
var _chains: Array = []
var _leans := PackedFloat32Array()
var _time: float = 0.0


## The chain between two arrow centres breaks by itself.
static func of_chain(p_style: String, lock_point: Vector2, key_point: Vector2, cell: float) -> PremiumBreak:
	var effect := PremiumBreak.new()
	effect.style = p_style
	effect.cell_size = cell
	effect._add_chain(lock_point, key_point)
	return effect


## The lock at [param hold] breaks; [param chains] ([lock point, key point]
## each) go with it when the style swallows them.
static func of_lock(p_style: String, hold: Vector2, cell: float, chains: Array[PackedVector2Array] = []) -> PremiumBreak:
	var effect := PremiumBreak.new()
	effect.style = p_style
	effect.cell_size = cell
	effect._is_lock = true
	effect._hold = hold
	for chain: PackedVector2Array in chains:
		effect._add_chain(chain[0], chain[1])
	return effect


func _add_chain(lock_point: Vector2, key_point: Vector2) -> void:
	_chains.append(PremiumChain.links_of(style, lock_point, key_point, cell_size))
	_leans.append(PremiumChain.lean_of(style, lock_point, key_point))


func is_lock() -> bool:
	return _is_lock


func get_chain_count() -> int:
	return _chains.size()


func get_total_duration() -> float:
	var longest := 0
	for links: Array in _chains:
		longest = maxi(longest, links.size())
	if not _is_lock:
		return PremiumChain.chain_seconds(style, longest)
	return PremiumChain.lock_seconds(style, longest)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	_time += delta
	if _time >= get_total_duration():
		queue_free()
	queue_redraw()


func _draw() -> void:
	if not _is_lock:
		PremiumChain.draw_chain_break(self, style, _chains[0], _leans[0], cell_size, _time)
	elif PremiumChain.swallows(style):
		PremiumChain.draw_hole(self, _hold, _chains, _leans, cell_size, _time)
	else:
		PremiumChain.draw_lock_break(self, style, _hold, cell_size, _time)
