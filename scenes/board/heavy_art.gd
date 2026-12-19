class_name HeavyArt
extends RefCounted
## The Heavy Arrow's pictures (Figma "HEAVY ARROW", assets/heavy): the stone
## arrow, its support braces, surface cracks, stone dust and release sparks.
## Every piece sits where the design puts it in its 256 x 256 tile, the tile
## being one cell centred on the arrow (pointing right, like the design).
## Pure drawing: ArrowView owns the state and the animations.

const BODY := preload("res://assets/heavy/heavy_arrow.svg")
const BRACES := preload("res://assets/heavy/support_braces.svg")
const CRACKS := preload("res://assets/heavy/surface_cracks.svg")
const DUST := preload("res://assets/heavy/stone_dust.svg")
const SPARKS := preload("res://assets/heavy/release_sparks.svg")

## Each piece's box in the tile, as shares of its side (Figma insets).
const BODY_BOX := Rect2(0.207, 0.2891, 0.586, 0.4218)
const BRACES_BOX := Rect2(0.2461, 0.4141, 0.2891, 0.3281)
const CRACKS_BOX := Rect2(0.3438, 0.4414, 0.3398, 0.1289)
const DUST_BOX := Rect2(0.2539, 0.6914, 0.3125, 0.125)
const SPARKS_BOX := Rect2(0.2227, 0.6484, 0.3398, 0.0967)
## The arrow's outline in the body picture (150 x 108), for flashes.
const OUTLINE: Array[Vector2] = [Vector2(0, 31), Vector2(88, 31), Vector2(88, 0), Vector2(150, 54), Vector2(88, 108), Vector2(88, 77), Vector2(0, 77)]
const OUTLINE_SIZE := Vector2(150, 108)
## How far a falling brace drops (cells) while it fades.
const BRACE_FALL := 0.24


static func _box(tile: float, share: Rect2, offset: Vector2) -> Rect2:
	return Rect2(offset + (share.position - Vector2(0.5, 0.5)) * tile, share.size * tile)


## The stone arrow with its shadow. Returns its outline (local points).
static func draw_body(item: CanvasItem, tile: float, offset: Vector2, tint: Color, shadow_down: Vector2) -> PackedVector2Array:
	var box := _box(tile, BODY_BOX, offset)
	if shadow_down != Vector2.ZERO:
		item.draw_texture_rect(BODY, Rect2(box.position + shadow_down, box.size), false, Color(0, 0, 0, 0.3))
	item.draw_texture_rect(BODY, box, false, tint)
	var points := PackedVector2Array()
	for point: Vector2 in OUTLINE:
		points.append(box.position + point / OUTLINE_SIZE * box.size)
	return points


## The braces: [param standing] holds one entry per support (true while it
## still stands); [param drops] how far each fallen one has dropped (0..1).
## The design's picture holds two braces side by side: one support uses the
## one nearer the head.
static func draw_braces(item: CanvasItem, tile: float, offset: Vector2, standing: Array[bool], drops: Array[float], alpha: float, screen_down: Vector2) -> void:
	var box := _box(tile, BRACES_BOX, offset)
	var count := standing.size()
	var tex_size := BRACES.get_size()
	for index: int in count:
		var half := index if count > 1 else 1
		var drop := drops[index] if index < drops.size() else 0.0
		if not standing[index] and drop >= 1.0:
			continue
		var fade := 1.0 - drop
		var part := Rect2(box.position + Vector2(box.size.x * 0.5 * half, 0), Vector2(box.size.x * 0.5, box.size.y))
		part.position += screen_down * BRACE_FALL * tile * drop
		var region := Rect2(Vector2(tex_size.x * 0.5 * half, 0), Vector2(tex_size.x * 0.5, tex_size.y))
		item.draw_texture_rect_region(BRACES, part, region, Color(1, 1, 1, alpha * fade))


static func draw_cracks(item: CanvasItem, tile: float, offset: Vector2, amount: float) -> void:
	if amount > 0.0:
		item.draw_texture_rect(CRACKS, _box(tile, CRACKS_BOX, offset), false, Color(1, 1, 1, amount))


## Stone dust under the arrow (screen space): [param rise] lifts it (0..1).
static func draw_dust(item: CanvasItem, tile: float, offset: Vector2, amount: float, rise: float) -> void:
	if amount > 0.0:
		var box := _box(tile, DUST_BOX, offset)
		box.position.y -= rise * 0.16 * tile
		item.draw_texture_rect(DUST, box, false, Color(1, 1, 1, amount))


static func draw_sparks(item: CanvasItem, tile: float, offset: Vector2, amount: float) -> void:
	if amount > 0.0:
		item.draw_texture_rect(SPARKS, _box(tile, SPARKS_BOX, offset), false, Color(1, 1, 1, amount))
