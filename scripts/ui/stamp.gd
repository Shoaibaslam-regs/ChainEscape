class_name Stamp
extends RefCounted
## Small pictures painted once (on the CPU, with smooth edges) and then drawn
## as a single textured square each: round dots, chain links, the key ring and
## the padlock badge.
##
## Why: the engine draws a smooth circle or ring as 60 to 190 triangles. A
## board holds hundreds of them (dots, links, badges), which made every
## animation frame heavy on phones. A stamp is 2 triangles and looks the same.
## Draw stamps on a node whose texture filter uses mipmaps (BoardView sets it)
## so they stay smooth when shrunk.

## Chain links are painted for a cell this many pixels wide, then scaled.
const LINK_CELL := 200.0
## Badges are painted with this many pixels per badge unit (1% of a cell).
const BADGE_UNIT := 3.0
## The disc's radius in its picture.
const DISC_RADIUS := 32.0

## The classic set: steel chain links, a gold padlock (see ArrowTheme
## chain_of / padlock_of for each theme's own).
static var DEFAULT_CHAIN := PackedColorArray([Palette.CHAIN, Palette.STEEL_LIGHT, Palette.STEEL_DARK])
static var DEFAULT_PADLOCK := PackedColorArray([Palette.GOLD, Palette.GOLD_LIGHT, Palette.GOLD_DARK, Palette.GOLD_INK])

static var _cache: Dictionary[String, ImageTexture] = {}
## Vault chain skins drawn from their prize-icon art: style -> skin id.
const SKIN_ART: Dictionary[String, String] = {
	ChainSkin.ROPE: "rope",
	ChainSkin.CRYSTAL: "crystal",
	ChainSkin.ROYAL: "royal_gold",
}


## Paints every stamp now (call while a screen is still loading).
static func warm_up() -> void:
	disc()
	for side_on: bool in [false, true]:
		link(side_on)
		link_shadow(side_on)
	link_sheet()
	key_badge()
	padlock_badge()


## A white disc; tint it with the draw colour.
static func disc() -> ImageTexture:
	if not _cache.has("disc"):
		var canvas := _Canvas.new(Vector2i.ONE * int(DISC_RADIUS * 2.0 + 4.0))
		canvas.disc(canvas.middle(), DISC_RADIUS, Color.WHITE)
		_cache["disc"] = canvas.texture()
	return _cache["disc"]


## Draws a round dot as a stamp (2 triangles instead of 64 or more).
static func draw_disc(item: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	if radius <= 0.0 or color.a <= 0.0:
		return
	var texture := disc()
	var scale := radius / DISC_RADIUS
	var half := texture.get_size() * 0.5 * scale
	item.draw_texture_rect(texture, Rect2(center - half, half * 2.0), false, color)


## One polished chain link (dark rim, metal, lit top edge, shaded bottom
## edge), lying along +x. [param side_on] links are flatter. [param metal]:
## [base, lit, shaded] (default steel); each metal is painted once.
static func link(side_on: bool, metal: PackedColorArray = PackedColorArray()) -> ImageTexture:
	if metal.size() < 3:
		metal = DEFAULT_CHAIN
	var key := ("link_side" if side_on else "link_face") + _metal_key(metal)
	if not _cache.has(key):
		var shape := _link_shape(side_on)
		var canvas := _link_canvas(shape)
		var middle := canvas.middle()
		var style := ChainSkin.style_of(metal)
		if SKIN_ART.has(style):
			# A Vault skin: the link from its prize icon.
			_cache[key] = _skin_stamp(SKIN_ART[style] + ("_link_side" if side_on else "_link"), canvas.size)
			return _cache[key]
		var x: float = shape.x
		var w: float = shape.w
		var squash: float = shape.squash
		match style:
			ChainSkin.ROPE:
				# Twisted rope: a thick cord with a dark brown edge, dark
				# grooves across it every few degrees (the twist) and a lit
				# fibre line along its top.
				var cord := w * 1.6
				canvas.ring(middle, x, cord + shape.rim, Color("2A1606", 0.95), 0.0, TAU, squash)
				canvas.ring(middle, x, cord, metal[0], 0.0, TAU, squash)
				var twists := 10
				for index: int in twists:
					var angle := TAU * index / twists
					# Each twist: a dark groove, then a lit strand beside it.
					canvas.ring(middle, x, cord * 0.95, Color(metal[2], 0.95), angle, angle + TAU / twists * 0.28, squash)
					canvas.ring(middle, x + cord * 0.12, cord * 0.35, Color(metal[1], 0.8), angle + TAU / twists * 0.4, angle + TAU / twists * 0.75, squash)
			ChainSkin.CRYSTAL:
				# Ice glass: a fine blue edge, a see-through body, a broad
				# bright highlight and a sparkle.
				canvas.ring(middle, x, w + shape.rim * 2.2, Color(metal[0], 0.22), 0.0, TAU, squash)
				canvas.ring(middle, x, w + shape.rim * 0.8, Color(metal[2], 0.9), 0.0, TAU, squash)
				canvas.ring(middle, x, w, Color(metal[0], 0.45), 0.0, TAU, squash)
				canvas.ring(middle, x + w * 0.22, w * 0.28, Color(1, 1, 1, 0.95), 0.0, TAU, squash)
				canvas.ring(middle, x, w * 0.6, Color(metal[1], 0.95), PI * 1.1, PI * 1.7, squash)
				canvas.disc(middle + Vector2(-x * 0.5, -x * squash * 0.85), w * 0.4, Color.WHITE)
			_:
				if style == ChainSkin.ROYAL:
					canvas.ring(middle, x, w + shape.rim * 2.4, Color(metal[0], 0.25), 0.0, TAU, squash)
				canvas.ring(middle, x, w + shape.rim, Color(Palette.OBSIDIAN, 0.85), 0.0, TAU, squash)
				canvas.ring(middle, x, w, metal[0], 0.0, TAU, squash)
				canvas.ring(middle, x, w * 0.45, Color(metal[1], 0.85), PI * 1.1, PI * 1.9, squash)
				canvas.ring(middle, x, w * 0.4, Color(metal[2], 0.6), PI * 0.15, PI * 0.85, squash)
				if style == ChainSkin.ROYAL:
					# Royal Gold: a big ruby set on each link (a smaller one
					# on the side-on links), gold-rimmed.
					var top := middle + Vector2(0, -x * squash)
					var gem := w * (0.95 if not side_on else 0.7)
					canvas.disc(top, gem * 1.15, metal[2])
					canvas.disc(top, gem * 0.95, Color("6A0A18"))
					canvas.disc(top, gem * 0.75, Color("E8203E"))
					canvas.disc(top + Vector2(-gem * 0.25, -gem * 0.25), gem * 0.26, Color(1, 1, 1, 0.9))
		_cache[key] = canvas.texture()
	return _cache[key]


## The link's outline in white, for its soft shadow (tint it dark).
static func link_shadow(side_on: bool) -> ImageTexture:
	var key := "shadow_side" if side_on else "shadow_face"
	if not _cache.has(key):
		var shape := _link_shape(side_on)
		var canvas := _link_canvas(shape)
		canvas.ring(canvas.middle(), shape.x, shape.w + shape.rim, Color.WHITE, 0.0, TAU, shape.squash)
		_cache[key] = canvas.texture()
	return _cache[key]


## Clear space between the sheet's pictures, so small copies don't mix.
const SHEET_GAP := 16
static var _regions: Array[Rect2] = []


## A metal's two links and their two shadows in one picture, so the phone
## draws a whole chain at once (switching pictures for every link made 600
## separate draws on a big board). Where each is: [method link_region].
static func link_sheet(metal: PackedColorArray = PackedColorArray()) -> ImageTexture:
	if metal.size() < 3:
		metal = DEFAULT_CHAIN
	var key := "link_sheet" + _metal_key(metal)
	if not _cache.has(key):
		var sheet := Image.create_empty(int(link_region(false, false).end.x) + SHEET_GAP, int(link_region(true, true).end.y) + SHEET_GAP, false, Image.FORMAT_RGBA8)
		for side_on: bool in [false, true]:
			for shadow: bool in [false, true]:
				# (A copy: the headless renderer hands out the texture's own.)
				var part := (link_shadow(side_on) if shadow else link(side_on, metal)).get_image().duplicate() as Image
				part.clear_mipmaps()
				sheet.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(link_region(side_on, shadow).position))
		sheet.fix_alpha_edges()
		sheet.generate_mipmaps()
		_cache[key] = ImageTexture.create_from_image(sheet)
	return _cache[key]


## Where a link (or its shadow) is on every [method link_sheet].
static func link_region(side_on: bool, shadow: bool) -> Rect2:
	if _regions.is_empty():
		var y := SHEET_GAP
		for side: bool in [false, true]:
			for copy: int in 2:
				var size := link_shadow(side).get_size()
				_regions.append(Rect2(Vector2(SHEET_GAP, y), size))
				y += int(size.y) + SHEET_GAP
	return _regions[(2 if side_on else 0) + (1 if shadow else 0)]


## The key badge: a teal metal ring on a dark disc with a soft shadow.
static func key_badge() -> ImageTexture:
	if not _cache.has("key"):
		var cell := BADGE_UNIT * 100.0
		var canvas := _Canvas.new(Vector2i.ONE * int(cell * 0.105 * 2.0 + cell * 0.02 * 2.0 + 6.0))
		var center := canvas.middle()
		var ring := cell * 0.068
		var width := cell * 0.038
		canvas.disc(center + Vector2(0, cell * 0.02), cell * 0.105, Color(0, 0, 0, 0.3))
		canvas.disc(center, cell * 0.105, Palette.OBSIDIAN)
		canvas.ring(center, ring, width, Palette.KEY)
		canvas.ring(center, ring, width * 0.4, Color(Palette.KEY.lightened(0.5), 0.9), PI * 1.1, PI * 1.9)
		_cache["key"] = canvas.texture()
	return _cache["key"]


## The padlock badge, closed: a small padlock on a dark disc.
## [param body_metal]: [body, lit band, shaded band, rim and keyhole]
## (default gold); [param shackle_metal]: the chain's metal (default steel).
static func padlock_badge(body_metal: PackedColorArray = PackedColorArray(), shackle_metal: PackedColorArray = PackedColorArray()) -> ImageTexture:
	if body_metal.size() < 4:
		body_metal = DEFAULT_PADLOCK
	if shackle_metal.size() < 3:
		shackle_metal = DEFAULT_CHAIN
	var key := "padlock" + _metal_key(body_metal) + _metal_key(shackle_metal)
	if not _cache.has(key):
		var unit := BADGE_UNIT
		var canvas := _Canvas.new(Vector2i.ONE * int(unit * 17.0 * 2.0 + unit * 2.0 * 2.0 + 6.0))
		var style := ChainSkin.style_of(shackle_metal)
		if PremiumChain.has(style):
			# A premium skin: its own tiny lock, no disc behind it.
			_cache[key] = _premium_lock(style, canvas.size, PremiumChain.LOCK * 100.0 * BADGE_UNIT)
			return _cache[key]
		if SKIN_ART.has(style):
			# A Vault skin: the padlock from its prize icon, on the dark disc.
			_cache[key] = _skin_stamp(SKIN_ART[style] + "_lock", canvas.size)
			return _cache[key]
		var center := canvas.middle()
		canvas.disc(center + Vector2(0, unit * 2.0), unit * 17.0, Color(0, 0, 0, 0.3))
		canvas.disc(center, unit * 17.0, Palette.OBSIDIAN)
		canvas.ring(center, unit * 17.0, maxf(unit * 1.2, 1.0), Color(body_metal[1], 0.4))
		var shackle := center + Vector2(0, -unit * 2.5)
		canvas.ring(shackle, unit * 5.0, unit * 3.4, shackle_metal[2], PI, TAU)
		canvas.ring(shackle, unit * 5.0, unit * 2.2, shackle_metal[1], PI, TAU)
		if style == ChainSkin.ROPE:
			# A rope shackle: twisted strands over it.
			for index: int in 7:
				var angle := PI + PI * (index + 0.5) / 7.0
				canvas.disc(shackle + Vector2(cos(angle), sin(angle)) * unit * 5.0, unit * 1.1, shackle_metal[0] if index % 2 == 0 else shackle_metal[2])
		var body := Rect2(center + Vector2(-unit * 7.5, -unit * 2.0), Vector2(unit * 15.0, unit * 11.0))
		canvas.rect(body.grow(unit * 1.0), body_metal[3])
		canvas.rect(body, Color(body_metal[0], 0.78) if style == ChainSkin.CRYSTAL else body_metal[0])
		canvas.rect(Rect2(body.position, Vector2(body.size.x, unit * 3.5)), Color(body_metal[1], 0.85))
		canvas.rect(Rect2(body.position + Vector2(0, body.size.y - unit * 2.5), Vector2(body.size.x, unit * 2.5)), Color(body_metal[2], 0.8))
		match style:
			ChainSkin.ROPE:
				# Wood grain and two dark iron bands.
				for row: float in [0.42, 0.62]:
					canvas.rect(Rect2(body.position + Vector2(unit * 1.0, body.size.y * row), Vector2(body.size.x - unit * 2.0, unit * 0.5)), Color(body_metal[2], 0.6))
				for column: float in [0.12, 0.82]:
					canvas.rect(Rect2(body.position + Vector2(body.size.x * column, 0), Vector2(unit * 1.4, body.size.y)), Color(body_metal[3], 0.75))
			ChainSkin.CRYSTAL:
				# A bright glint across the frosted body.
				canvas.rect(Rect2(body.position + Vector2(unit * 2.0, unit * 4.5), Vector2(unit * 2.0, unit * 4.5)), Color(1, 1, 1, 0.75))
			ChainSkin.ROYAL:
				# A gold-ringed ruby for the keyhole.
				canvas.disc(center + Vector2(0, unit * 3.4), unit * 3.0, body_metal[2])
		canvas.disc(center + Vector2(0, unit * 3.0), unit * 1.8, body_metal[3])
		canvas.rect(Rect2(center + Vector2(-unit * 0.8, unit * 3.5), Vector2(unit * 1.6, unit * 3.5)), body_metal[3])
		if style == ChainSkin.ROYAL:
			canvas.disc(center + Vector2(-unit * 0.5, unit * 2.5), unit * 0.6, Color(1, 1, 1, 0.8))
		_cache[key] = canvas.texture()
	return _cache[key]


## The padlock for a counter or a card: the badge, or a premium skin's lock
## filling the same square.
static func padlock_icon(body_metal: PackedColorArray, shackle_metal: PackedColorArray) -> ImageTexture:
	var style := ChainSkin.style_of(shackle_metal)
	if not PremiumChain.has(style):
		return padlock_badge(body_metal, shackle_metal)
	var key := "lock_icon:" + style
	if not _cache.has(key):
		_cache[key] = _premium_lock(style, Vector2i(128, 128), 46.0)
	return _cache[key]


static func _premium_lock(style: String, size: Vector2i, unit: float) -> ImageTexture:
	var image := PremiumChain.lock_image(style, size, unit)
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## A skin's picture (assets/chain_skins, drawn like its Vault prize icon)
## made into a stamp [param size] pixels big.
static func _skin_stamp(name: String, size: Vector2i) -> ImageTexture:
	var image := (load("res://assets/chain_skins/%s.svg" % name) as Texture2D).get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func _metal_key(metal: PackedColorArray) -> String:
	var key := ""
	for color: Color in metal:
		key += ":" + color.to_html(false)
	return key


## Draws a badge stamp centred on [param center]; [param unit] is 1% of the
## cell (times any pop or grow).
static func draw_badge(item: CanvasItem, texture: ImageTexture, center: Vector2, unit: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var half := texture.get_size() * 0.5 * (unit / BADGE_UNIT)
	item.draw_texture_rect(texture, Rect2(center - half, half * 2.0), false, Color(1, 1, 1, alpha))


## The link's size for a [constant LINK_CELL] cell: ring radius (x), stroke
## (w), the dark rim around it (rim) and the vertical squash.
static func _link_shape(side_on: bool) -> Dictionary:
	var radius_x := LINK_CELL * 0.1
	var radius_y := LINK_CELL * (0.03 if side_on else 0.066)
	return {
		"x": radius_x,
		"w": LINK_CELL * (0.042 if side_on else 0.036),
		# A dark rim about 2 px wide on a phone-sized cell.
		"rim": LINK_CELL * 0.025,
		"squash": radius_y / radius_x,
	}


static func _link_canvas(shape: Dictionary) -> _Canvas:
	# Room for the widest skin (thick rope, a glow halo, a ruby on top).
	var reach: float = shape.x + shape.w * 1.6 + shape.rim * 1.5 + 3.0
	return _Canvas.new(Vector2i(int(reach * 2.0), int(reach * 2.0 * shape.squash + 6.0)))


## A tiny painter: smooth discs, rings (or arcs of rings, optionally squashed
## into ellipses) and boxes, layered with normal alpha blending.
class _Canvas:
	var size: Vector2i
	var _pixels: PackedColorArray

	func _init(p_size: Vector2i) -> void:
		size = p_size
		_pixels = PackedColorArray()
		_pixels.resize(size.x * size.y)
		_pixels.fill(Color(0, 0, 0, 0))

	func middle() -> Vector2:
		return Vector2(size) * 0.5

	func disc(center: Vector2, radius: float, color: Color) -> void:
		_each(Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), color, func(point: Vector2) -> float:
			return clampf(radius - point.distance_to(center) + 0.5, 0.0, 1.0))

	## A ring of [param radius] and stroke [param width], from [param from] to
	## [param to] (radians, clockwise on screen), squashed vertically by
	## [param squash] (ellipse links).
	func ring(center: Vector2, radius: float, width: float, color: Color, from: float = 0.0, to: float = TAU, squash: float = 1.0) -> void:
		var reach := radius + width * 0.5 + 1.0
		var full := to - from >= TAU - 0.001
		_each(Rect2(center - Vector2(reach, reach * squash), Vector2(reach, reach * squash) * 2.0), color, func(point: Vector2) -> float:
			var q := point - center
			q.y /= squash
			var length := maxf(q.length(), 0.0001)
			# How fast the distance changes per screen pixel (squash stretches it).
			var gradient := Vector2(q.x / length, q.y / length / squash).length()
			var coverage := clampf(0.5 - (absf(length - radius) - width * 0.5) / gradient, 0.0, 1.0)
			if coverage <= 0.0 or full:
				return coverage
			var angle := atan2(q.y, q.x)
			while angle < from:
				angle += TAU
			while angle > from + TAU:
				angle -= TAU
			# Soft ends: distance past either end of the arc, in pixels.
			var past := 0.0
			if angle > to:
				past = minf(angle - to, from + TAU - angle) * length
			return coverage * clampf(0.5 - past, 0.0, 1.0))

	func rect(box: Rect2, color: Color) -> void:
		_each(box.grow(1.0), color, func(point: Vector2) -> float:
			var x := clampf(minf(point.x - box.position.x, box.end.x - point.x) + 0.5, 0.0, 1.0)
			var y := clampf(minf(point.y - box.position.y, box.end.y - point.y) + 0.5, 0.0, 1.0)
			return x * y)

	## Blends [param color] over every pixel in [param area] by the coverage
	## [param cover] gives for the pixel's centre.
	func _each(area: Rect2, color: Color, cover: Callable) -> void:
		var x0 := maxi(int(floorf(area.position.x)), 0)
		var y0 := maxi(int(floorf(area.position.y)), 0)
		var x1 := mini(int(ceilf(area.end.x)), size.x)
		var y1 := mini(int(ceilf(area.end.y)), size.y)
		for y: int in range(y0, y1):
			for x: int in range(x0, x1):
				var amount: float = cover.call(Vector2(x + 0.5, y + 0.5))
				if amount <= 0.0:
					continue
				var index := y * size.x + x
				var under := _pixels[index]
				var alpha := color.a * amount
				var out_alpha := alpha + under.a * (1.0 - alpha)
				var mixed := (color * alpha + under * under.a * (1.0 - alpha)) / out_alpha
				_pixels[index] = Color(mixed.r, mixed.g, mixed.b, out_alpha)

	func texture() -> ImageTexture:
		var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		for y: int in size.y:
			for x: int in size.x:
				image.set_pixel(x, y, _pixels[y * size.x + x])
		# Transparent pixels take their neighbours' colour, so the edges of
		# smaller copies don't darken.
		image.fix_alpha_edges()
		image.generate_mipmaps()
		return ImageTexture.create_from_image(image)
