class_name TierMoveShow
extends Control
## The new tier's badge arriving on the "moved up" page. Silver and Gold are
## calm: the old badge leaves, the new one pops in and shines. Amethyst is
## calm too, in its own way: violet light climbs the old badge, it turns once
## like a coin, and the crystals grow out of the new shield pair by pair.
## Diamond freezes and shatters the old badge and builds the new one from the
## ice; Legend melts it, gathers a storm of fire and opens wings of flame.
## seek() draws any moment; once
## played nothing is worked out any more.
##
## Drawn in design pixels (scaled by the page); [member cover] goes over the
## whole page for the flashes.

signal finished
## Every picture drawn: the page moves its words along.
signal moved(time: float)

const BADGE_SHADER := preload("res://assets/shaders/tier_badge.gdshader")
const FIRE_SHADER := preload("res://assets/shaders/tier_fire.gdshader")
const GLOW: Array[String] = ["E08A4A", "C6D4EC", "FFC24A", "A45CFF", "6FD0FF", "FF4A22"]
## Where the design's badge stands; everything is drawn round this point.
const C := Vector2(195, 232)
const FEATHERS: Array[Array] = [[13, 1.0, 34.0, 0.62], [11, 0.66, 28.0, 0.55], [9, 0.38, 22.0, 0.65]]
const FEATHER_STEPS := 5
## The Amethyst badge in pieces, traced on its picture (448 wide, left half;
## the right half mirrors it): the shield, and the crystals behind it, as
## [corners, way out, how far], from the lowest to the top one.
const SHIELD: Array[Vector2] = [Vector2(224, 67), Vector2(199, 76), Vector2(180, 84), Vector2(178, 88), Vector2(158, 98), Vector2(136, 93), Vector2(136, 89), Vector2(103, 80), Vector2(91, 106), Vector2(75, 141), Vector2(91, 200), Vector2(79, 269), Vector2(117, 322), Vector2(117, 345), Vector2(60, 345), Vector2(60, 448), Vector2(224, 448)]
const CRYSTALS: Array[Array] = [
	[[Vector2(42, 323), Vector2(64, 290), Vector2(89, 281), Vector2(114, 314), Vector2(80, 331)], Vector2(-0.913, 0.408), 66.0],
	[[Vector2(7, 199), Vector2(47, 182), Vector2(90, 194), Vector2(91, 200), Vector2(84, 239), Vector2(38, 230)], Vector2(-0.984, -0.179), 84.0],
	[[Vector2(30, 81), Vector2(80, 92), Vector2(91, 106), Vector2(75, 141), Vector2(84, 174), Vector2(40, 133)], Vector2(-0.774, -0.633), 78.0],
	[[Vector2(128, 70), Vector2(135, 28), Vector2(172, 54), Vector2(181, 86), Vector2(158, 98), Vector2(134, 95)], Vector2(-0.279, -0.960), 72.0],
	[[Vector2(224, 2), Vector2(250, 42), Vector2(250, 77), Vector2(224, 67), Vector2(198, 77), Vector2(198, 42)], Vector2(0, -1), 78.0],
]
## Where each crystal's point ends, and when it starts to grow.
const TIPS: Array[Vector2] = [Vector2(47, 322), Vector2(12, 199), Vector2(35, 86), Vector2(137, 33), Vector2(224, 7)]
const GROW_FROM := 1.08
const GROW_STEP := 0.13
const GROW_TIME := 0.46

static var _soft: Texture2D
static var _blade: Texture2D
static var _spark: Texture2D

var to_tier := Tiers.SILVER
var grand := false
## Staying or falling: the badge only fades in, nothing sparkles.
var cheer := true
## Up to Amethyst: the crystals grow.
var bloom := false
## The screen, in this node's pixels.
var view := Rect2(0, 0, 390, 844)
var zoom := 1.0
var t := 0.0
## The white flash, for the top of the page.
var cover := Node2D.new()

var _world := Node2D.new()
var _bg: Node2D
var _back: Node2D
var _mid: Node2D
var _front: Node2D
var _fire: ColorRect
var _old: Sprite2D
var _new: Sprite2D
var _old_small: Texture2D
var _shards: Array = []
var _cracks: Array = []
var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _order := PackedInt32Array()


static func h(i: int, k: int) -> float:
	var v := sin(i * 127.1 + k * 311.7) * 43758.5453
	return v - floorf(v)


static func sm(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


static func li(a: float, b: float, x: float) -> float:
	return clampf((x - a) / (b - a), 0.0, 1.0)


static func out3(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)


static func back_out(x: float, s: float = 1.7) -> float:
	x = clampf(x, 0.0, 1.0) - 1.0
	return 1.0 + (s + 1.0) * x * x * x + s * x * x


## From [param from] to [param to]; the badge stands at [param centre],
## [param side] wide; [param screen] is all of the screen (design pixels).
func _init(from: int, to: int, centre: Vector2, side: float, screen: Rect2) -> void:
	name = "TierMoveShow"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	to_tier = to
	cheer = to > from
	grand = cheer and Tiers.is_grand(to)
	bloom = cheer and to == Tiers.AMETHYST
	zoom = side / 240.0
	# Drawn round the design's point, moved to where the badge is.
	var shift := centre - C
	view = Rect2(screen.position - shift, screen.size)
	scale = Vector2.ONE * DesignKit.K
	position = shift * DesignKit.K
	_make_textures()
	_bg = _layer(false, _draw_bg, self)
	add_child(_world)
	if grand and to == Tiers.LEGEND:
		_fire = ColorRect.new()
		_fire.position = Vector2(view.position.x - 20.0, view.end.y - 514.0)
		_fire.size = Vector2(view.size.x + 40.0, 540.0)
		_fire.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fire.visible = false
		var flames := ShaderMaterial.new()
		flames.shader = FIRE_SHADER
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_PERLIN
		noise.frequency = 0.04
		noise.fractal_octaves = 3
		flames.set_shader_parameter("noise", ImageTexture.create_from_image(noise.get_seamless_image(128, 128)))
		_fire.material = flames
		_world.add_child(_fire)
	_back = _layer(true, _draw_back, _world)
	_old = _badge(from)
	_new = _badge(to)
	_mid = _layer(false, _draw_mid, _world)
	_front = _layer(true, _draw_front, _world)
	cover.scale = scale
	cover.position = position
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	cover.material = light
	cover.draw.connect(_draw_cover)
	if grand:
		_old_small = Tiers.small_badge(from)
		_make_shards()
		_make_cracks()
	set_process(false)


func _layer(add: bool, paint: Callable, parent: Node) -> Node2D:
	var layer := Node2D.new()
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if add:
		var light := CanvasItemMaterial.new()
		light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		layer.material = light
	layer.draw.connect(paint)
	parent.add_child(layer)
	return layer


func _badge(tier: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = Tiers.badge(tier)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var paint := ShaderMaterial.new()
	paint.shader = BADGE_SHADER
	sprite.material = paint
	_world.add_child(sprite)
	return sprite


## A soft round light, a blade of light and a four-pointed star.
static func _make_textures() -> void:
	if _soft != null:
		return
	var soft := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var star := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in 64:
		for x: int in 64:
			var p := Vector2(x - 31.5, y - 31.5) / 31.5
			soft.set_pixel(x, y, Color(1, 1, 1, pow(clampf(1.0 - p.length(), 0.0, 1.0), 2.0)))
			p = p.abs()
			var arms := 0.010 / (p.x * p.y * 6.0 + 0.006) * pow(clampf(1.0 - maxf(p.x, p.y), 0.0, 1.0), 2.2)
			star.set_pixel(x, y, Color(1, 1, 1, clampf(minf(arms, 1.0) + pow(clampf(1.0 - p.length() * 3.0, 0.0, 1.0), 2.0), 0.0, 1.0)))
	var blade := Image.create(128, 32, false, Image.FORMAT_RGBA8)
	for y: int in 32:
		for x: int in 128:
			var u := x / 127.0
			var v := absf(y - 15.5) / 15.5
			var wide := pow(sin(PI * pow(u, 0.62)), 0.8) * (1.0 - u * 0.25)
			blade.set_pixel(x, y, Color(1, 1, 1, pow(clampf(1.0 - v / maxf(wide, 0.001), 0.0, 1.0), 0.9) * sm(0.0, 0.12, u) * (1.0 - sm(0.75, 1.0, u))))
	for image: Image in [soft, star, blade]:
		image.generate_mipmaps()
	_soft = ImageTexture.create_from_image(soft)
	_spark = ImageTexture.create_from_image(star)
	_blade = ImageTexture.create_from_image(blade)


## The old badge in splinters: [middle, corners (0 to 1), number].
func _make_shards() -> void:
	var n := 7
	var picture := _old_small.get_image()
	if picture.is_compressed():
		picture.decompress()
	var side := Vector2(picture.get_size())
	var corner := func(i: int, j: int) -> Vector2:
		var e := 0.0 if i == 0 or j == 0 or i == n or j == n else 0.62
		return Vector2(i + (h(i * 13 + j, 1) - 0.5) * e, j + (h(i * 13 + j, 2) - 0.5) * e) / n
	for j: int in n:
		for i: int in n:
			var q: Array[Vector2] = [corner.call(i, j), corner.call(i + 1, j), corner.call(i + 1, j + 1), corner.call(i, j + 1)]
			var pair: Array = [[q[0], q[1], q[2]], [q[0], q[2], q[3]]] if (i + j) % 2 else [[q[0], q[1], q[3]], [q[1], q[2], q[3]]]
			for tri: Array in pair:
				var c: Vector2 = (tri[0] + tri[1] + tri[2]) / 3.0
				for p: Vector2 in [c, (c + tri[0]) * 0.5, (c + tri[1]) * 0.5, (c + tri[2]) * 0.5]:
					var at := Vector2i((p * side).clamp(Vector2.ZERO, side - Vector2.ONE))
					if picture.get_pixelv(at).a > 0.3:
						_shards.append([c, PackedVector2Array(tri), _shards.size()])
						break


func _make_cracks() -> void:
	for a: int in 9:
		var ang := TAU * (a + h(a, 5) * 0.7) / 9.0
		var p := Vector2.ZERO
		var line := PackedVector2Array([p])
		for s: int in 7:
			ang += (h(a * 9 + s, 6) - 0.5) * 1.1
			p += Vector2.from_angle(ang) * (9.0 + 8.0 * h(a * 9 + s, 7))
			if p.length() > 86.0 or p.y > 92.0:
				break
			line.append(p * zoom)
			if s in [2, 4]:
				var branch := PackedVector2Array([p * zoom])
				var q := p
				var g := ang + (0.9 if h(a + s, 8) > 0.5 else -0.9)
				for w: int in 3:
					g += h(a * 7 + w + s, 9) - 0.5
					q += Vector2.from_angle(g) * 9.0
					branch.append(q * zoom)
				_cracks.append([branch, 0.25 + s * 0.1])
		_cracks.append([line, 0.0])


# --- Time -------------------------------------------------------------------------

## When the new badge arrives.
func slam() -> float:
	if bloom:
		return 1.10
	return 0.55 if not grand else 2.75 if to_tier == Tiers.DIAMOND else 3.05


func breaks() -> float:
	return 1.5 if to_tier == Tiers.DIAMOND else 1.65


## When the words begin.
func words_at() -> float:
	return slam() + (0.95 if grand else 0.40)


func length() -> float:
	return slam() + (4.4 if grand else 2.3 if bloom else 1.9)


## How dark the page is for the show.
func dim() -> float:
	return sm(0.1, 0.7, t) * (1.0 - sm(slam() + 1.15, slam() + 2.0, t)) if grand else 0.0


## What still sparkles dies away before the end.
func rest() -> float:
	return 1.0 - sm(length() - 1.2, length(), t)


func play() -> void:
	seek(0.0)
	FramePacer.wake(length() + 0.2)
	set_process(true)


func is_playing() -> bool:
	return is_processing()


func finish() -> void:
	var was := is_processing()
	set_process(false)
	seek(length())
	if was:
		finished.emit()


func _process(delta: float) -> void:
	if t + delta >= length():
		finish()
	else:
		# A slow picture does not swallow the moment of the arrival.
		seek(t + minf(delta, 0.05))


func seek(time: float) -> void:
	t = time
	moved.emit(t)
	var over := t >= length()
	for layer: Node2D in [_bg, _back, _mid, _front, cover]:
		layer.visible = not over or layer == _back
		layer.queue_redraw()
	var S := slam()
	var old_paint := _old.material as ShaderMaterial
	var new_paint := _new.material as ShaderMaterial
	var fit := Vector2.ONE * 240.0 * zoom / _new.texture.get_width()
	_world.position = Vector2.ZERO
	if bloom:
		_seek_bloom(fit)
		return
	if not grand:
		var leaving := li(0.30, 0.62, t)
		_old.visible = leaving < 1.0
		_old.position = C
		_old.scale = fit * (1.0 - 0.18 * leaving * leaving)
		_old.modulate.a = 1.0 - leaving
		var coming := li(0.50, 1.05, t)
		_new.visible = coming > 0.0
		_new.position = C
		_new.scale = fit * (lerpf(0.72, 1.0, back_out(coming, 1.9)) if cheer else 1.0)
		_new.modulate.a = sm(0.0, 0.5, coming)
		new_paint.set_shader_parameter("shine", lerpf(-0.3, 1.8, sm(1.0, 1.75, t)) if cheer else -1.0)
		return
	var ice := to_tier == Tiers.DIAMOND
	var B := breaks()
	var c := li(0.45, B, t)
	var tremble := 3.2 * c * c
	_old.visible = t < B
	_old.position = C + Vector2(sin(t * 93.0), cos(t * 81.0)) * tremble
	_old.scale = fit * (1.0 - 0.05 * c + 0.10 * pow(c, 8.0))
	_old.rotation = sin(t * 77.0) * 0.018 * c
	old_paint.set_shader_parameter("hot", Color("BFEFFF") if ice else Color("FF5A10"))
	old_paint.set_shader_parameter("heat", sm(0.05, 0.4, c) * (0.75 if ice else 1.0))
	old_paint.set_shader_parameter("line", lerpf(1.25, -0.25, sm(0.05, 0.95, c)))
	old_paint.set_shader_parameter("white", 0.85 * pow(c, 10.0))
	var u := li(S, S + 0.42, t)
	_new.visible = t >= S
	var float_up := sm(S + 0.9, S + 1.5, t) * rest()
	var grown := lerpf(2.3, 1.0, out3(u * 1.7)) if u < 0.59 else 1.0
	grown *= 1.0 - 0.10 * sin(PI * li(S + 0.20, S + 0.50, t)) + 0.018 * sin(maxf(t - S - 0.9, 0.0) * 2.2) * float_up
	_new.scale = fit * grown
	_new.position = C + Vector2(0.0, -3.0 * sin(maxf(t - S - 0.9, 0.0) * 2.0) * float_up)
	_new.modulate.a = sm(0.0, 0.12, u)
	new_paint.set_shader_parameter("white", 1.0 - sm(S + 0.12, S + 0.55, t))
	var sweep := fmod(maxf(t - S - 0.75, 0.0), 1.9)
	new_paint.set_shader_parameter("shine", lerpf(-0.3, 1.8, sm(0.0, 0.8, sweep)) if t > S + 0.75 and not over else -1.0)
	var quake := 0.0
	for hit: Array in [[B, 9.0, 4.2], [S + 0.22, 17.0, 3.4]]:
		if t >= float(hit[0]):
			quake += float(hit[1]) * exp(-(t - float(hit[0])) * float(hit[2]))
	_world.position = Vector2(sin(t * 71.0) + sin(t * 113.0) * 0.6, cos(t * 83.0) + sin(t * 97.0) * 0.6) * quake * 0.6
	if _fire != null:
		var power := (0.55 * sm(0.4, 1.4, t) + 0.35 * exp(-pow((t - B) * 2.2, 2.0))) * (1.0 - sm(S - 0.32, S - 0.20, t))
		if t > S:
			power = 0.92 * sm(S + 0.12, S + 0.35, t) * (1.0 - sm(S + 0.7, S + 2.0, t)) + 0.30 * sm(S + 0.2, S + 1.0, t) * (1.0 - sm(S + 2.2, S + 3.4, t))
		_fire.visible = power > 0.01
		var flames := _fire.material as ShaderMaterial
		flames.set_shader_parameter("time", t)
		flames.set_shader_parameter("power", power)


## When every crystal is out; from then on it is the badge's own picture.
func _grown_at() -> float:
	return GROW_FROM + GROW_STEP * (CRYSTALS.size() - 1) + GROW_TIME


func _seek_bloom(fit: Vector2) -> void:
	var old_paint := _old.material as ShaderMaterial
	old_paint.set_shader_parameter("hot", Color("7A2CE6"))
	old_paint.set_shader_parameter("heat", sm(0.15, 0.45, t) * 0.8)
	old_paint.set_shader_parameter("line", lerpf(1.25, -0.25, sm(0.20, 0.78, t)))
	var turn := li(0.55, 0.82, t)
	_old.visible = turn < 1.0
	_old.position = C
	_old.scale = fit * Vector2(cos(turn * turn * PI * 0.5), 1.0)
	_new.visible = t >= _grown_at()
	_new.position = C
	_new.scale = fit
	(_new.material as ShaderMaterial).set_shader_parameter("shine", lerpf(-0.3, 1.8, sm(_grown_at(), _grown_at() + 0.8, t)))


## One piece of the badge's picture, [param away] from its place.
func _piece(corners: Array, mirror: bool, away: Vector2, stretch: Vector2) -> void:
	var outline := PackedVector2Array()
	for corner: Vector2 in corners:
		outline.append(Vector2(448.0 - corner.x, corner.y) if mirror else corner)
	if mirror:
		away.x = -away.x
	var at := _points.size()
	for index: int in Geometry2D.triangulate_polygon(outline):
		_order.append(at + index)
	for corner: Vector2 in outline:
		_points.append(C + (corner + away - Vector2(224, 224)) * stretch * 240.0 / 448.0 * zoom)
		_uvs.append(corner / 448.0)
		_colors.append(Color.WHITE)


## The shield turning to the front, and the crystals coming out behind it.
func _draw_bloom() -> void:
	if t < 0.82 or t >= _grown_at():
		return
	var stretch := Vector2(sin(out3(li(0.82, 1.12, t)) * PI * 0.5), 1.0)
	_clear_batch()
	for index: int in CRYSTALS.size():
		var out := out3(li(0.0, GROW_TIME, t - GROW_FROM - GROW_STEP * index))
		if out > 0.0:
			var crystal := CRYSTALS[index]
			var away: Vector2 = -(crystal[1] as Vector2) * float(crystal[2]) * (1.0 - out)
			_piece(crystal[0], false, away, stretch)
			if index < CRYSTALS.size() - 1:
				_piece(crystal[0], true, away, stretch)
	_piece(SHIELD, false, Vector2.ZERO, stretch)
	_piece(SHIELD, true, Vector2.ZERO, stretch)
	_flush(_mid, _new.texture)


## A small star on the point of every crystal as it stops.
func _draw_tips() -> void:
	var ink := Color(GLOW[to_tier]).lerp(Color.WHITE, 0.35 if Palette.is_light else 0.7)
	for index: int in TIPS.size():
		var life := li(0.0, 0.55, t - GROW_FROM - GROW_STEP * index - GROW_TIME * 0.55)
		if life <= 0.0 or life >= 1.0:
			continue
		for side: float in [-1.0, 1.0] if index < TIPS.size() - 1 else [1.0]:
			var p := (TIPS[index] - Vector2(224, 224)) * Vector2(-side, 1.0) * 240.0 / 448.0 * zoom
			_star(_front, C + p, 17.0 * sin(PI * life) * zoom, ink, sin(PI * life), life * 0.6)


# --- Paint --------------------------------------------------------------------------

func _draw_bg() -> void:
	var d := dim()
	if d <= 0.0:
		return
	var up := Color("050B1C") if to_tier == Tiers.DIAMOND else Color("0B0306")
	var low := Color("0A2340") if to_tier == Tiers.DIAMOND else Color("26060A")
	if to_tier == Tiers.LEGEND:
		# One black beat before the Legend lands.
		low = low.lerp(Color("040103"), sm(slam() - 0.34, slam() - 0.22, t) * (1.0 - sm(slam(), slam() + 0.2, t)))
	up.a = d
	low.a = d
	var all := view.grow(30.0)
	_bg.draw_polygon(PackedVector2Array([all.position, Vector2(all.end.x, all.position.y), all.end, Vector2(all.position.x, all.end.y)]), PackedColorArray([up, up, low, low]))


func _draw_cover() -> void:
	if not grand:
		return
	var a := 0.0
	if t >= breaks():
		a = 0.75 * exp(-(t - breaks()) * 9.0)
	if t >= slam() + 0.16:
		a = maxf(a, 0.95 * exp(-(t - slam() - 0.16) * 6.0))
	if a > 0.004:
		cover.draw_rect(view.grow(30.0), Color(Color("F2FCFF") if to_tier == Tiers.DIAMOND else Color("FFF0D2"), a))


func _blob(n: Node2D, p: Vector2, r: float, c: Color, a: float) -> void:
	if a > 0.003 and r > 0.1:
		n.draw_texture_rect(_soft, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(c, clampf(a, 0.0, 1.0)))


func _star(n: Node2D, p: Vector2, r: float, c: Color, a: float, rot: float = 0.0) -> void:
	if a > 0.003:
		n.draw_set_transform(p, rot)
		n.draw_texture_rect(_spark, Rect2(-r, -r, r * 2.0, r * 2.0), false, Color(c, clampf(a, 0.0, 1.0)))
		n.draw_set_transform(Vector2.ZERO)


func _ring(n: Node2D, p: Vector2, r: float, w: float, c: Color, a: float) -> void:
	if a > 0.003 and w > 0.05:
		for k: Array in [[w * 3.2, 0.16], [w * 1.7, 0.3], [w * 0.6, 0.9]]:
			n.draw_arc(p, r, 0.0, TAU, 72, Color(c, a * float(k[1])), float(k[0]), true)


func _clear_batch() -> void:
	_points.clear()
	_colors.clear()
	_uvs.clear()
	_order.clear()


func _flush(n: Node2D, texture: Texture2D = null) -> void:
	if not _order.is_empty():
		RenderingServer.canvas_item_add_triangle_array(n.get_canvas_item(), _order, _points, _colors, _uvs, PackedInt32Array(), PackedFloat32Array(), texture.get_rid() if texture != null else RID())


func _draw_back() -> void:
	var S := slam()
	var gl := Color(GLOW[to_tier])
	var k := 0.35 if Palette.is_light else 1.0
	if bloom:
		var full := exp(-pow((t - _grown_at()) * 2.6, 2.0))
		_blob(_back, C, (190.0 + 55.0 * full) * zoom, gl, (0.32 * sm(0.4, 1.3, t) + 0.28 * full) * k)
		return
	if not grand:
		var shown := sm(0.45, 1.0, t)
		var pulse := exp(-pow((t - 1.0) * 3.0, 2.0)) if cheer else 0.0
		_blob(_back, C, (190.0 + 45.0 * pulse) * zoom, gl, (0.30 * shown + 0.22 * pulse) * k)
		return
	var B := breaks()
	var c := li(0.45, B, t) * (1.0 - sm(B, B + 0.5, t))
	_blob(_back, C, 120.0 + 90.0 * c, gl, 0.55 * c)
	if t >= S:
		_blob(_back, C, 260.0 + 160.0 * exp(-(t - S) * 3.0), gl, 0.75 * exp(-(t - S) * 1.5) + 0.34 * sm(S, S + 0.6, t) * maxf(k, dim()))
	if to_tier == Tiers.DIAMOND:
		return
	var open := back_out(li(S + 0.18, S + 0.85, t), 1.5)
	var life := sm(S + 0.15, S + 0.35, t) * (1.0 - sm(S + 2.0, S + 3.0, t))
	if life > 0.0:
		_draw_wings(open, life, sin(maxf(t - S - 0.85, 0.0) * 3.4) * 0.10 * sm(S + 0.85, S + 1.1, t))


## Wings of fire: long flight feathers, a middle row, and short bright ones
## along the arm. One drawing for all of them.
func _draw_wings(open: float, life: float, flap: float) -> void:
	_clear_batch()
	var centre := C + Vector2(0, 6)
	var gold := Color("FFE7A6")
	var orange := Color("FF7A1E")
	var red := Color("C81606")
	for row: Array in FEATHERS:
		var count: int = row[0]
		for i: int in count:
			var f := i / (count - 1.0)
			var shut := 1.15 * (1.0 - open) - flap * (0.35 + 0.65 * f)
			var root := Vector2(52, 34).bezier_interpolate(Vector2(86, -2), Vector2(92, -44), Vector2(84, -78), f).rotated(shut * 0.6)
			var ang := lerpf(0.95, -1.22, pow(f, 0.95)) + shut * 1.1 + 0.025 * sin(t * 7.0 + i * 1.3)
			var long: float = (lerpf(58.0, 148.0, sin(pow(f, 1.2) * PI * 0.56)) * float(row[1]) + 12.0) * (0.45 + 0.55 * open) * (1.0 + 0.04 * sin(t * 11.0 + i * 2.1))
			var wide: float = float(row[2]) * lerpf(1.0, 0.85, f) * 0.5
			var bend := lerpf(0.55, -0.62, f)
			var alpha: float = float(row[3]) * life * (0.92 + 0.08 * sin(t * 17.0 + i))
			var p := root
			var g := ang - bend * 0.35
			for k: int in FEATHER_STEPS + 1:
				var u := k / float(FEATHER_STEPS)
				var across := Vector2.from_angle(g).orthogonal() * wide
				var c := gold.lerp(orange, minf(u * 2.4, 1.0)) if u < 0.4 else orange.lerp(red, (u - 0.4) / 0.6)
				c.a = alpha * (1.0 - 0.35 * u)
				var at := _points.size()
				# Left wing, then right.
				for side: float in [-1.0, 1.0]:
					_points.append(centre + (p - across) * Vector2(side, 1.0) * zoom)
					_points.append(centre + (p + across) * Vector2(side, 1.0) * zoom)
					_uvs.append(Vector2(u, 0.0))
					_uvs.append(Vector2(u, 1.0))
					_colors.append(c)
					_colors.append(c)
				if k > 0:
					for from: int in [at - 4, at - 2]:
						_order.append_array([from, from + 4, from + 5, from, from + 5, from + 1])
				g += bend / FEATHER_STEPS
				p += Vector2.from_angle(g) * long / FEATHER_STEPS
	_flush(_back, _blade)


func _draw_mid() -> void:
	if bloom:
		_draw_bloom()
	if not grand:
		return
	var ice := to_tier == Tiers.DIAMOND
	if ice:
		_draw_crystals()
	if t >= breaks() and t <= slam() + 0.15:
		_draw_shards(ice)


## Ice: the splinters burst, hang and are drawn together again. Fire: they
## fly, glow red and fall.
func _draw_shards(ice: bool) -> void:
	var S := slam()
	var B := breaks()
	var side := 240.0 * zoom
	var e := t - B
	_clear_batch()
	var frost := PackedColorArray()
	for shard: Array in _shards:
		var i: int = shard[2]
		var middle: Vector2 = shard[0]
		var c := (middle - Vector2(0.5, 0.5)) * side
		var dir := (c + Vector2(h(i, 11) - 0.5, h(i, 12) - 0.5) * 30.0).normalized()
		var far := 70.0 + 150.0 * h(i, 13)
		var p := Vector2.ZERO
		var rot := 0.0
		var big := 1.0
		var alpha := 1.0
		var tint := Color.WHITE
		if ice:
			var o := out3(e / 0.55)
			var g := pow(li(0.62 + 0.10 * h(i, 14), S - B + 0.02, e), 2.4)
			var away := 1.0 - g
			p = ((c + dir * far * (o + e * 0.10)) * away).rotated(g * 2.6)
			rot = (h(i, 15) - 0.5) * 7.0 * (o + e * 0.5) * away
			big = lerpf(1.0, 0.55, g) * (1.0 + 0.35 * h(i, 16) * o * away)
			alpha = 1.0 - sm(S, S + 0.1, t)
		else:
			var o := 1.0 - exp(-e * 3.6)
			p = c + dir * far * 1.9 * o + Vector2(0, 190.0 * e * e)
			rot = (h(i, 15) - 0.5) * 13.0 * o
			big = 1.0 - 0.55 * li(0.2, 1.0, e)
			tint = Color(1.9, 1.5, 1.2).lerp(Color(1.4, 0.35, 0.10), sm(0.0, 0.45, e))
			alpha = 1.0 - sm(0.45, 0.95, e)
		if alpha <= 0.01:
			continue
		var flip := cos(rot * 1.3 + i) * 0.5 + 0.5
		tint *= lerpf(0.75, 1.35, flip)
		tint.a = alpha
		var white := Color(Color("5FB8E8").lerp(Color("F2FDFF"), flip), sm(0.25, 1.0, e) * 0.82 * alpha)
		for corner: Vector2 in shard[1]:
			var q := (corner - middle) * side * big
			q.x *= lerpf(0.45, 1.0, flip)
			_order.append(_points.size())
			_points.append(C + p + q.rotated(rot))
			_uvs.append(corner)
			_colors.append(tint)
			frost.append(white)
	_flush(_mid, _old.texture)
	if ice:
		_colors = frost
		_uvs.clear()
		_flush(_mid)


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	var at := _points.size()
	_points.append_array([a, b, c, d])
	_colors.append_array([ca, cb, cc, cd])
	_order.append_array([at, at + 1, at + 2, at, at + 2, at + 3])


## Ice crystals grow in from all four edges of the screen, then melt away.
func _draw_crystals() -> void:
	var S := slam() + 0.20
	var left := 1.0 - sm(S + 1.5, S + 2.4, t)
	if t < S or left <= 0.0:
		return
	_clear_batch()
	var deep := Color("0E3A66")
	var ridges: Array[PackedVector2Array] = []
	var n := 0
	for side: int in 4:
		for i: int in 11:
			n += 1
			var f := (i + 0.15 + 0.7 * h(n, 21)) / 11.0
			var edge := absf(f - 0.5) * 2.0
			var lean := (0.5 - f) * 0.9
			var b := view.position + Vector2(view.size.x * f, view.size.y + 8.0)
			var dir := Vector2(lean, -1)
			if side == 1:
				b = view.position + Vector2(view.size.x * f, -8.0)
				dir = Vector2(lean, 1)
			elif side == 2:
				b = view.position + Vector2(-8.0, view.size.y * f)
				dir = Vector2(1, lean)
			elif side == 3:
				b = view.position + Vector2(view.size.x + 8.0, view.size.y * f)
				dir = Vector2(-1, lean)
			dir = dir.rotated((h(n, 22) - 0.5) * 0.55).normalized()
			var long := (26.0 + 100.0 * pow(edge, 1.6) + 34.0 * h(n, 23)) * (1.25 if side < 2 else 0.8)
			long *= back_out(li(0.0, 0.34, t - S - 0.22 * h(n, 24)), 2.2) * lerpf(0.8, 1.0, left)
			if long < 2.0:
				continue
			var w := 8.0 + 12.0 * h(n, 25)
			var nrm := dir.orthogonal()
			var tip := b + dir * long
			var shoulder := b + dir * long * 0.72
			var ridge := b + nrm * w * 0.15
			var peak := b + dir * long * 0.66 + nrm * w * 0.10
			var a := 0.82 * left
			var lit := 0.5 + 0.5 * nrm.dot(Vector2(-0.7, -0.7))
			var c1 := Color("E6FAFF").lerp(Color("6FC2EE"), lit)
			var c2 := Color("2A7DBB").lerp(Color("A9E2FF"), lit)
			var low := Color(c1.lerp(deep, 0.75), a * 0.55)
			var low2 := Color(c2.lerp(deep, 0.8), a * 0.55)
			_quad(b - nrm * w, shoulder - nrm * w * 0.8, peak, ridge, low, Color(c1, a), Color(c1.lerp(deep, 0.15), a * 0.9), low)
			_quad(ridge, peak, shoulder + nrm * w * 0.8, b + nrm * w, low2, Color(c2.lerp(deep, 0.1), a), Color(c2, a), low2)
			_quad(shoulder - nrm * w * 0.8, tip, peak, peak, Color(c1, a), Color(1, 1, 1, a), Color(c1, a), Color(c1, a))
			_quad(peak, tip, shoulder + nrm * w * 0.8, shoulder + nrm * w * 0.8, Color(c2.lightened(0.15), a), Color(0.9, 0.98, 1.0, a), Color(c2.darkened(0.12), a), Color(c2.darkened(0.12), a))
			ridges.append(PackedVector2Array([ridge, peak, tip]))
	_flush(_mid)
	for line: PackedVector2Array in ridges:
		_mid.draw_polyline(line, Color(1, 1, 1, 0.4 * left), 0.8, true)


func _draw_front() -> void:
	var S := slam()
	var gl := Color(GLOW[to_tier])
	if not grand:
		if bloom:
			_draw_tips()
		if bloom or not cheer:
			return
		var kk := 0.8 if Palette.is_light else 1.0
		for i: int in 12:
			var a := TAU * i / 12.0 + h(i, 31)
			var e := li(0.75 + 0.25 * h(i, 32), 1.9 + 0.5 * h(i, 33), t)
			var p := C + Vector2.from_angle(a) * zoom * (96 + 44 * out3(e)) * Vector2(1, 0.95) + Vector2(0, -10 * e)
			_star(_front, p, 5 + 5 * h(i, 34), gl.lerp(Color.WHITE, 0.0 if Palette.is_light else 0.45), sin(PI * e) * 0.95 * kk)
		return
	var ice := to_tier == Tiers.DIAMOND
	var B := breaks()
	var hot := Color("DDF8FF") if ice else Color("FFB04A")
	var deep := Color("58C4FF") if ice else Color("FF3C0C")
	# light flowing in, cracks
	var c := li(0.5, B, t)
	if t < B:
		for i: int in 46:
			var ph := fmod(h(i, 41) + t * (0.75 + 0.5 * h(i, 42)), 1.0)
			var a := TAU * h(i, 43) + ph * 1.1
			var r := lerpf(250, 30, ph * ph)
			var p := C + Vector2.from_angle(a) * r
			var v := Vector2.from_angle(a + 0.35)
			var al := sin(PI * ph) * sm(0, 0.35, c)
			_front.draw_line(p, p + v * (5 + 20 * ph), Color(hot, al * 0.75), 1.3, true)
			_blob(_front, p, 5, deep, al * 0.7)
		var off := _old.position
		for k: Array in _cracks:
			var g := li(0.15 + k[1] * 0.5, 0.75 + k[1] * 0.5, c)
			var line: PackedVector2Array = k[0]
			var n := int(ceil(g * (line.size() - 1)))
			if n < 1: continue
			var pl := PackedVector2Array()
			for j: int in n + 1: pl.append(off + line[j])
			_front.draw_polyline(pl, Color(deep, 0.35 * g), 7.0, true)
			_front.draw_polyline(pl, Color(hot, 0.75 * g), 2.6, true)
			_front.draw_polyline(pl, Color(1, 1, 1, g), 1.0, true)
		_blob(_front, C, 60 + 50 * c, hot, 0.5 * pow(c, 4))
	# the break
	if t >= B and t < B + 1.2:
		var e := t - B
		_ring(_front, C, 40 + 300 * out3(e / 0.8), 7 * (1 - e / 1.2), hot, 1.0 - sm(0.1, 0.8, e))
		_blob(_front, C, 210, hot, exp(-e * 6.0))
		for i: int in 60:
			var a := TAU * h(i, 51)
			var sp := 70 + 260 * h(i, 52)
			var o := 1.0 - exp(-e * 4.0)
			var p := C + Vector2.from_angle(a) * sp * o + Vector2(0, (30 if ice else 90) * e * e)
			_star(_front, p, 3 + 6 * h(i, 53), hot, (1.0 - sm(0.3, 1.1, e)) * (0.6 + 0.4 * sin(t * 30 + i)), a)
	if ice and t > B + 0.2 and t < S + 0.1:
		var g := sm(B + 0.5, S, t)
		_blob(_front, C, 30 + 70 * g, Color("BDF0FF"), g * 0.9)
	if not ice and t > B and t < S - 0.16:
		# fire storm
		var e := li(B, S - 0.3, t)
		var gather := pow(li(0.62, 1.0, e), 2.0)
		for i: int in 170:
			var ph := fmod(h(i, 61) + e * (0.9 + 0.5 * h(i, 62)), 1.0)
			var arm := i % 3
			var r := lerpf(215, 26, ph) * (1.0 - 0.93 * gather)
			var a := arm * TAU / 3 + ph * 4.6 + t * 6.5 + (h(i, 63) - 0.5) * 0.7
			var p := C + Vector2(cos(a), sin(a) * 0.9) * r
			var al := sin(PI * minf(ph * 1.15, 1.0)) * sm(0.0, 0.2, e)
			var tv := Vector2(-sin(a), cos(a) * 0.9)
			var ln := 10 + 24 * (1 - ph)
			_front.draw_set_transform(p, tv.angle())
			var wd := 5.0 + 9.0 * h(i, 64)
			_front.draw_texture_rect(_blade, Rect2(-ln, -wd / 2, ln * 1.5, wd), false, Color(Color("FF4A10").lerp(Color("FFD27A"), ph * h(i, 65)), al * 0.85))
		_front.draw_set_transform(Vector2.ZERO)
		_blob(_front, C, 40 + 130 * e * (1 - 0.8 * gather), Color("FF6A1C"), 0.75 * sm(0.1, 0.7, e))
		_blob(_front, C, 20 + 45 * e * (1 - 0.6 * gather), Color("FFF0C0"), sm(0.2, 0.9, e))
	# arrival
	if t >= S + 0.18:
		var e := t - S - 0.2
		for k: int in (2 if ice else 3):
			var q: float = e - k * 0.13
			if q > 0 and q < 1.1: _ring(_front, C, 60 + 420 * out3(q / 1.0), 9.0 * (1 - q / 1.1), hot if k % 2 == 0 else deep, 0.95 * (1 - sm(0.2, 1.0, q)))
		_blob(_front, C, 330, hot, 0.95 * exp(-maxf(e, 0) * 5.5))
		for i: int in 80:
			var a := TAU * h(i, 71)
			var sp := 110 + 330 * h(i, 72)
			var o := 1.0 - exp(-maxf(e, 0) * 3.4)
			var p := C + Vector2.from_angle(a) * (60 + sp * o) + Vector2(0, (40 if ice else 70) * e * e)
			var al := 1.0 - sm(0.5, 1.5, e)
			if al > 0: _star(_front, p, 3 + 7 * h(i, 73), hot.lerp(Color.WHITE, h(i, 74) * 0.6), al * (0.65 + 0.35 * sin(t * 26 + i * 3)), a)
		# what stays: diamond dust or embers
		var keep := sm(0.2, 0.8, e) * lerpf(0.10, 1.0, maxf(dim(), 0.0 if Palette.is_light else 0.25)) * rest()
		for i: int in 48:
			var sp := 0.10 + 0.16 * h(i, 81)
			var ph := fmod(h(i, 82) + t * sp, 1.0)
			var y := view.position.y + view.size.y * (ph if ice else 1.0 - ph)
			var x := view.position.x + view.size.x * h(i, 83) + 16 * sin(t * 1.3 + i)
			var al := keep * sin(PI * ph) * (0.45 + 0.55 * absf(sin(t * 2.4 + i * 2.1)))
			if ice: _star(_front, Vector2(x, y), 3 + 5 * h(i, 84), Color("CFF3FF"), al * 0.9, i)
			else:
				_blob(_front, Vector2(x, y), 6 + 5 * h(i, 84), Color("FF4A10"), al * 0.8)
				_blob(_front, Vector2(x, y), 2.4, Color("FFE2A0"), al)
		for i: int in 5:
			var pp: Vector2 = [Vector2(-52, -84), Vector2(62, -58), Vector2(0, -104), Vector2(-74, 8), Vector2(40, 46)][i]
			var tw := fmod(t * 0.62 + i * 0.37, 1.0)
			_star(_front, _new.position + pp * zoom, 20 * sin(PI * minf(tw * 2.6, 1.0)), Color.WHITE, sin(PI * minf(tw * 2.6, 1.0)) * sm(0.6, 0.9, e) * rest(), tw)
