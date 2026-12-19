class_name NamePlate
extends Control
## A name plate (VaultTrack KIND_PLATE prize): the polished bar behind the
## player's name on Profile (and in Customize). Art: assets/plates (from
## art_sources/plates/make_plates.py). Drawn 3-slice: the end caps keep their
## shape and only the middle stretches.
##
## The Royal Name Plate comes from the Shop's Royal Set, not the Vault; it is
## the same size and shape as the others, dressed in gold and ruby.
##
## As a Control it fills its rect with [member plate_id]'s plate; draw()
## paints one on any canvas.

const NONE := ""
## The art's end caps, in texture pixels (720 x 160 pictures).
const CAP := 150.0
## id: [name, texture, name colour]. Each also has a bare picture (no end
## ornaments) for Profile, where the flag and the pencil sit on the ends.
const PLATES: Dictionary[String, Array] = {
	"bronze_plate": ["Bronze Plate", preload("res://assets/plates/bronze_plate.png"), Color("FFF3E2")],
	"silver_plate": ["Silver Plate", preload("res://assets/plates/silver_plate.png"), Color("1E2532")],
	"gold_plate": ["Gold Plate", preload("res://assets/plates/gold_plate.png"), Color("3A2406")],
	"emerald_plate": ["Emerald Plate", preload("res://assets/plates/emerald_plate.png"), Color("F2FFF7")],
	# Id kept from when it was Obsidian (black): players who found it keep it.
	"obsidian_plate": ["Amethyst Plate", preload("res://assets/plates/obsidian_plate.png"), Color("FFF4FF")],
	"diamond_plate": ["Diamond Plate", preload("res://assets/plates/diamond_plate.png"), Color("0E3550")],
	"royal_plate": ["Royal Plate", preload("res://assets/plates/royal_plate.png"), Color("F7D98A")],
}
## Plates given by the Shop: plate id -> ShopStore item.
const SHOP_PLATES: Dictionary[String, String] = {"royal_plate": ShopStore.ROYAL_PLATE}
## The legendary plates shimmer (PlateShimmer), each its own way:
## [direction, half width, tint (alpha = strength), style (0 glass streak,
## 1 prism facets), seconds per sweep, every, start offset].
## Amethyst: a lilac streak sliding over violet glass, a soft reflection
## trailing it. Diamond: a rainbow prism band catching the facets.
const SHIMMERS: Dictionary[String, Array] = {
	"obsidian_plate": [Vector2(1.0, 0.35), 0.05, Color(0.95, 0.86, 1.0, 0.75), 0, 0.9, 3.2, 0.0],
	"diamond_plate": [Vector2(1.0, -0.3), 0.07, Color(1.0, 1.0, 1.0, 0.8), 1, 1.3, 3.0, 1.0],
	# Royal: a light sweep along the rim every 5 s (the Figma component).
	"royal_plate": [Vector2(1.0, 0.2), 0.05, Color(1.0, 0.95, 0.75, 0.7), 0, 1.1, 5.0, 0.0],
}

var plate_id: String = NONE:
	set(value):
		plate_id = value
		PlateShimmer.attach(self, plate_id, bare)
		queue_redraw()
## The bare plate (no end ornaments).
var bare: bool = false:
	set(value):
		bare = value
		PlateShimmer.attach(self, plate_id, bare)
		queue_redraw()
static var _bare_cache: Dictionary[String, Texture2D] = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	draw(self, Rect2(Vector2.ZERO, size), plate_id, bare)


static func exists(id: String) -> bool:
	return PLATES.has(id)


static func is_shop(id: String) -> bool:
	return SHOP_PLATES.has(id)


## True when the player may wear [param id]: none, found in a Vault chest
## ([param vault_prizes]) or bought.
static func is_unlocked(id: String, vault_prizes: PackedStringArray) -> bool:
	if SHOP_PLATES.has(id):
		return ShopStore.player_has(SHOP_PLATES[id])
	return id.is_empty() or vault_prizes.has(id)


static func name_of(id: String) -> String:
	return String(PLATES[id][0]) if PLATES.has(id) else "No plate"


## The name's colour on plate [param id] ([param fallback] with no plate).
static func ink_of(id: String, fallback: Color = Palette.TEXT) -> Color:
	return PLATES[id][2] if PLATES.has(id) else fallback


## Paints plate [param id] filling [param rect] on [param canvas] (nothing
## for "" or an unknown id). [param p_bare]: without the end ornaments.
static func draw(canvas: CanvasItem, rect: Rect2, id: String, p_bare: bool = false) -> void:
	if not PLATES.has(id) or rect.size.y <= 0.0:
		return
	var texture: Texture2D = bare_texture(id) if p_bare else PLATES[id][1]
	var art := texture.get_size()
	# Caps scale with the height; on a very short rect they share the width.
	var cap := minf(CAP * rect.size.y / art.y, rect.size.x * 0.5)
	var cap_src := cap * art.y / rect.size.y
	var parts: Array[Array] = [
		[Rect2(0, 0, cap_src, art.y), Rect2(rect.position, Vector2(cap, rect.size.y))],
		[Rect2(cap_src, 0, art.x - cap_src * 2.0, art.y), Rect2(rect.position + Vector2(cap, 0), Vector2(rect.size.x - cap * 2.0, rect.size.y))],
		[Rect2(art.x - cap_src, 0, cap_src, art.y), Rect2(rect.position + Vector2(rect.size.x - cap, 0), Vector2(cap, rect.size.y))],
	]
	for part: Array in parts:
		var target: Rect2 = part[1]
		if target.size.x > 0.0:
			canvas.draw_texture_rect_region(texture, target, part[0])


## Plate [param id]'s bare picture (loaded once).
static func bare_texture(id: String) -> Texture2D:
	if not _bare_cache.has(id):
		_bare_cache[id] = load("res://assets/plates/%s_bare.png" % id) as Texture2D
	return _bare_cache[id]
