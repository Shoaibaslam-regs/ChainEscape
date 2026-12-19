class_name ChainLayer
extends Node2D
## Draws the chains between locked arrows and the keys they wait for, as
## polished metal links alternating face-on and side-on like a real chain.
##
## Each chain is its own child node, so breaking one chain removes just that
## node; the others keep their cached drawing. (Redrawing every link of every
## chain after each release stalled phones for ~0.1 s on big boards.)

## Distance between link centres, in cells.
const LINK_SPACING_CELLS := 0.13
## Chains stop this far (in cells) from each arrow's centre so they never
## cover the arrow itself.
const END_INSET_CELLS := 0.34

var cell_size: float = 64.0:
	set(value):
		if is_equal_approx(value, cell_size):
			return
		cell_size = value
		for chain: ChainSegment in _chains.values():
			chain.cell_size = value

## Each entry is [lock_point, key_point] in this node's coordinates.
## The theme's chain metal (ArrowTheme.chain_of); [] is classic steel.
var metal := PackedColorArray():
	set(value):
		metal = value
		for chain: ChainSegment in _chains.values():
			chain.metal = value
## Shiny skins' glint (off for reduced motion).
var shimmer: bool = true:
	set(value):
		shimmer = value
		for chain: ChainSegment in _chains.values():
			chain.shimmer = value
var _segments: Array[PackedVector2Array] = []
## One drawn chain per segment, keyed by its end points.
var _chains: Dictionary[String, ChainSegment] = {}


## [param forge_new]: chains that appear forge out of their locks (hidden
## links revealed). [param fade_removed]: chains that go fade away (hidden
## again); otherwise they vanish at once (a broken chain has its own effect).
func set_segments(segments: Array[PackedVector2Array], forge_new: bool = false, fade_removed: bool = false) -> void:
	_segments = segments
	var wanted: Dictionary[String, PackedVector2Array] = {}
	for segment: PackedVector2Array in segments:
		wanted[_key(segment)] = segment
	for key: String in _chains.keys():
		if not wanted.has(key):
			if fade_removed:
				_chains[key].play_fade_out()
			else:
				_chains[key].queue_free()
			_chains.erase(key)
	for key: String in wanted:
		if not _chains.has(key):
			var chain := ChainSegment.new()
			chain.shimmer = shimmer
			chain.setup(wanted[key], cell_size)
			chain.metal = metal
			add_child(chain)
			_chains[key] = chain
			if forge_new:
				chain.play_forge()


## Level start: every chain forges link by link from its lock, one chain
## after another. Returns when the last one finishes (seconds from now).
func play_forge(delay: float, seconds_per_chain: float, stagger: float) -> float:
	var at := delay
	var keys := _chains.keys()
	keys.sort()
	for key: String in keys:
		var chain := _chains[key]
		chain.reveal = 0.0
		var tween := chain.create_tween()
		tween.tween_property(chain, "reveal", 1.0, seconds_per_chain).set_delay(at)
		at += stagger
	return at - stagger + seconds_per_chain if not keys.is_empty() else delay


## The chain from [param lock_point] to [param key_point] blocked an arrow.
func flash_chain(lock_point: Vector2, key_point: Vector2) -> void:
	var chain: ChainSegment = _chains.get(_key(PackedVector2Array([lock_point, key_point])))
	if chain != null:
		chain.play_blocking()


## Ends any forging at once.
func finish_forge() -> void:
	for chain: ChainSegment in _chains.values():
		chain.reveal = 1.0


func clear() -> void:
	set_segments([])


func get_segment_count() -> int:
	return _segments.size()


static func _key(segment: PackedVector2Array) -> String:
	return "%.1f,%.1f>%.1f,%.1f" % [segment[0].x, segment[0].y, segment[1].x, segment[1].y]


## Link centres along a chain from [param from] to [param to] (arrow centres).
static func link_positions(from: Vector2, to: Vector2, cell: float) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var direction := from.direction_to(to)
	var start := from + direction * cell * END_INSET_CELLS
	var end := to - direction * cell * END_INSET_CELLS
	var length := start.distance_to(end)
	var count := maxi(int(length / (cell * LINK_SPACING_CELLS)), 1)
	for index: int in count + 1:
		points.append(start.lerp(end, float(index) / count))
	return points


## A whole chain between two arrow centres in [param metal]'s style;
## [param reveal] 0..1: forged so far, from the lock ([param from]).
static func draw_chain(canvas: CanvasItem, from: Vector2, to: Vector2, cell: float, metal: PackedColorArray, reveal: float = 1.0) -> void:
	var style := ChainSkin.style_of(metal)
	if PremiumChain.has(style):
		PremiumChain.draw_chain(canvas, style, from, to, cell, reveal)
		return
	var angle := from.angle_to_point(to)
	var points := link_positions(from, to, cell)
	# While forging, links appear one by one; the newest one swells in.
	var shown := points.size() * reveal
	for index: int in mini(ceili(shown), points.size()):
		var grow := clampf(shown - index, 0.0, 1.0)
		draw_link(canvas, points[index], angle, index % 2 == 1, cell * (0.6 + 0.4 * grow), grow, metal)


## One polished metal link (a soft shadow on the board, a dark rim, the
## steel link, a lit top edge and a shaded bottom edge), drawn as two stamps
## painted once (see Stamp): a few triangles instead of about 200.
static func draw_link(canvas: CanvasItem, center: Vector2, angle: float, side_on: bool, cell: float, alpha: float = 1.0, metal: PackedColorArray = PackedColorArray()) -> void:
	var sheet := Stamp.link_sheet(metal)
	var half := Stamp.link_region(side_on, false).size * 0.5 * (cell / Stamp.LINK_CELL)
	var box := Rect2(-half, half * 2.0)
	canvas.draw_set_transform(center + Vector2(0, cell * 0.03), angle)
	canvas.draw_texture_rect_region(sheet, box, Stamp.link_region(side_on, true), Color(0, 0, 0, 0.3 * alpha))
	canvas.draw_set_transform(center, angle)
	canvas.draw_texture_rect_region(sheet, box, Stamp.link_region(side_on, false), Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO)
