class_name PremiumChain
extends RefCounted
## The four premium chain skins: Butterfly Court and Phoenix Flight (Shop),
## Total Eclipse (the Black theme's own) and Inferno Energy (Ember Forge's
## own). Each has its own links, its own tiny lock and its own way to break.
##
## Everything here is stateless: a chain or a lock is drawn whole, or
## [param t] seconds into its break (PremiumBreak runs the clock). Each skin's
## pictures share one sheet, so a whole chain is one batch for the phone.
## Sheets and REGIONS come from art_sources/chain_skins/premium/pack.py.

## The lock's scale, in cells (about a fifth of a cell wide). Kept tiny.
const LOCK := 0.105
## Units across one piece picture.
const PIECE := 2.6
## Per style: a link's size in cells and the distance between links in units.
const LINKS: Dictionary[String, Vector2] = {
	ChainSkin.BUTTERFLY: Vector2(0.125, 1.80),
	ChainSkin.PHOENIX: Vector2(0.135, 1.22),
	ChainSkin.ECLIPSE: Vector2(0.118, 1.42),
	ChainSkin.INFERNO: Vector2(0.168, 1.0),
}
## Each style's sheet, and its lock's [shackle, case] pictures.
const SHEETS: Dictionary[String, String] = {
	ChainSkin.BUTTERFLY: "butterfly_court",
	ChainSkin.PHOENIX: "phoenix_flight",
	ChainSkin.ECLIPSE: "total_eclipse",
	ChainSkin.INFERNO: "inferno_energy",
}
const LOCK_ART: Dictionary[String, Array] = {
	ChainSkin.BUTTERFLY: ["m_shackle", "m_case"],
	ChainSkin.PHOENIX: ["p_shackle", "p_case"],
	ChainSkin.ECLIPSE: ["e_shackle", "e_case"],
	ChainSkin.INFERNO: ["i_shackle", "i_case"],
}
const REGIONS: Dictionary[String, Dictionary] = {
	"butterfly_court": {"dot": Rect2(4, 200, 64, 64), "glow": Rect2(660, 4, 128, 128), "m_body": Rect2(528, 4, 128, 128), "m_case": Rect2(4, 4, 192, 192), "m_shackle": Rect2(200, 4, 192, 192), "m_wing": Rect2(396, 4, 128, 128), "star": Rect2(72, 200, 64, 64)},
	"phoenix_flight": {"dot": Rect2(136, 856, 64, 64), "f_00": Rect2(396, 4, 160, 160), "f_01": Rect2(560, 4, 160, 160), "f_02": Rect2(724, 4, 160, 160), "f_03": Rect2(888, 4, 160, 160), "f_04": Rect2(1052, 4, 160, 160), "f_05": Rect2(4, 200, 160, 160), "f_06": Rect2(168, 200, 160, 160), "f_07": Rect2(332, 200, 160, 160), "f_08": Rect2(496, 200, 160, 160), "f_09": Rect2(660, 200, 160, 160), "f_10": Rect2(824, 200, 160, 160), "f_11": Rect2(988, 200, 160, 160), "f_12": Rect2(4, 364, 160, 160), "f_13": Rect2(168, 364, 160, 160), "f_14": Rect2(332, 364, 160, 160), "f_15": Rect2(496, 364, 160, 160), "f_16": Rect2(660, 364, 160, 160), "f_17": Rect2(824, 364, 160, 160), "f_18": Rect2(988, 364, 160, 160), "f_19": Rect2(4, 528, 160, 160), "f_20": Rect2(168, 528, 160, 160), "f_21": Rect2(332, 528, 160, 160), "f_22": Rect2(496, 528, 160, 160), "f_23": Rect2(660, 528, 160, 160), "f_24": Rect2(824, 528, 160, 160), "f_25": Rect2(988, 528, 160, 160), "f_26": Rect2(4, 692, 160, 160), "f_27": Rect2(168, 692, 160, 160), "f_28": Rect2(332, 692, 160, 160), "f_29": Rect2(496, 692, 160, 160), "f_30": Rect2(660, 692, 160, 160), "f_31": Rect2(824, 692, 160, 160), "glow": Rect2(4, 856, 128, 128), "p_case": Rect2(4, 4, 192, 192), "p_feather": Rect2(1120, 692, 128, 128), "p_plume": Rect2(988, 692, 128, 128), "p_shackle": Rect2(200, 4, 192, 192), "star": Rect2(204, 856, 64, 64)},
	"total_eclipse": {"dot": Rect2(268, 200, 64, 64), "e_case": Rect2(4, 4, 192, 192), "e_hole": Rect2(396, 4, 192, 192), "e_joint": Rect2(4, 200, 128, 128), "e_moon": Rect2(592, 4, 128, 128), "e_shackle": Rect2(200, 4, 192, 192), "glow": Rect2(136, 200, 128, 128), "star": Rect2(336, 200, 64, 64)},
	"inferno_energy": {"dot": Rect2(532, 528, 64, 64), "glow": Rect2(400, 528, 128, 128), "i_case": Rect2(4, 4, 192, 192), "i_core": Rect2(268, 528, 128, 128), "i_heart": Rect2(592, 4, 192, 192), "i_left": Rect2(200, 4, 192, 192), "i_link0": Rect2(200, 200, 128, 128), "i_link1": Rect2(332, 200, 128, 128), "i_link2": Rect2(464, 200, 128, 128), "i_link3": Rect2(596, 200, 128, 128), "i_low0": Rect2(532, 396, 128, 128), "i_low1": Rect2(664, 396, 128, 128), "i_low2": Rect2(4, 528, 128, 128), "i_low3": Rect2(136, 528, 128, 128), "i_right": Rect2(396, 4, 192, 192), "i_shackle": Rect2(4, 200, 192, 192), "i_top0": Rect2(4, 396, 128, 128), "i_top1": Rect2(136, 396, 128, 128), "i_top2": Rect2(268, 396, 128, 128), "i_top3": Rect2(400, 396, 128, 128), "star": Rect2(600, 528, 64, 64)},
}
## The wave along a chain never takes longer than this, however long it is.
const WAVE_SECONDS := 0.34
## Seconds a chain's pieces live once the wave reached them.
const CHAIN_LIFE: Dictionary[String, float] = {
	ChainSkin.BUTTERFLY: 1.15, ChainSkin.PHOENIX: 1.25, ChainSkin.ECLIPSE: 0.95, ChainSkin.INFERNO: 1.0,
}
const LOCK_SECONDS: Dictionary[String, float] = {
	ChainSkin.BUTTERFLY: 1.58, ChainSkin.PHOENIX: 1.68, ChainSkin.INFERNO: 1.5,
}

static var _sheets: Dictionary[String, Texture2D] = {}


static func has(style: String) -> bool:
	return LINKS.has(style)


## True when the lock takes the chain inside (Total Eclipse's black hole).
static func swallows(style: String) -> bool:
	return style == ChainSkin.ECLIPSE


static func sheet(style: String) -> Texture2D:
	if not _sheets.has(style):
		_sheets[style] = load("res://assets/chain_skins/premium/%s.png" % SHEETS[style])
	return _sheets[style]


## The lock as a picture [param size] pixels wide, its scale [param unit]
## pixels, centred where the padlock's badge would be.
static func lock_image(style: String, size: Vector2i, unit: float) -> Image:
	var whole := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	# A copy: the headless renderer hands out the texture's own picture.
	var art := sheet(style).get_image().duplicate() as Image
	if art.is_compressed():
		art.decompress()
	art.clear_mipmaps()
	art.convert(Image.FORMAT_RGBA8)
	var side := roundi(PIECE * unit)
	var offsets := [-0.78, 0.22]
	for index: int in 2:
		var part := art.get_region(Rect2i(REGIONS[SHEETS[style]][LOCK_ART[style][index]]))
		part.resize(side, side, Image.INTERPOLATE_LANCZOS)
		var at := Vector2(size) * 0.5 + Vector2(0, float(offsets[index]) * unit) - Vector2.ONE * side * 0.5
		whole.blend_rect(part, Rect2i(0, 0, side, side), Vector2i(at.round()))
	return whole


## Link centres of a chain between two arrow centres, from the lock end.
static func links_of(style: String, lock_point: Vector2, key_point: Vector2, cell: float) -> Array[Vector2]:
	var way := lock_point.direction_to(key_point)
	var from := lock_point + way * cell * 0.43
	var to := key_point - way * cell * 0.34
	var shape := LINKS[style]
	var count := maxi(roundi(from.distance_to(to) / (cell * shape.x * shape.y)), 1)
	var list: Array[Vector2] = []
	for index: int in count:
		list.append(from.lerp(to, (index + 0.5) / count))
	return list


## How far the links lean. Butterflies and feathers point at the key; moons
## and iron keep their light on top, whichever way the chain runs.
static func lean_of(style: String, lock_point: Vector2, key_point: Vector2) -> float:
	var angle := lock_point.angle_to_point(key_point)
	if style in [ChainSkin.ECLIPSE, ChainSkin.INFERNO] and cos(angle) < -0.001:
		angle += PI
	return angle


# --- Whole -------------------------------------------------------------------

## The resting chain; [param reveal] 0..1: forged so far, from the lock.
static func draw_chain(c: CanvasItem, style: String, lock_point: Vector2, key_point: Vector2, cell: float, reveal: float = 1.0) -> void:
	var pen := Pen.new(c, style)
	var links := links_of(style, lock_point, key_point, cell)
	var lean := lean_of(style, lock_point, key_point)
	var shown := links.size() * reveal
	var unit := cell * LINKS[style].x
	for index: int in _order(style, links.size()):
		var grow := clampf(shown - index, 0.0, 1.0)
		if grow > 0.0:
			_link(pen, style, index, links[index], unit * (0.6 + 0.4 * grow), lean, Color(1, 1, 1, grow))


## Which links are drawn first (later ones lie on top).
static func _order(style: String, count: int) -> Array[int]:
	var order: Array[int] = []
	for index: int in count:
		order.append(index)
	if style == ChainSkin.PHOENIX:
		order.reverse()
	elif style == ChainSkin.ECLIPSE:
		# The joints run behind the moons.
		order.sort_custom(func(a: int, b: int) -> bool: return a % 2 > b % 2 if a % 2 != b % 2 else a < b)
	return order


static func _link(pen: Pen, style: String, index: int, at: Vector2, unit: float, turn: float, tint: Color) -> void:
	match style:
		ChainSkin.BUTTERFLY:
			_butterfly(pen, at, unit, turn, 0.82, tint.a)
		ChainSkin.PHOENIX:
			pen.piece("p_plume", at, unit, turn, Vector2.ONE, tint)
		ChainSkin.ECLIPSE:
			pen.piece("e_joint" if index % 2 == 1 else "e_moon", at, unit * (0.92 if index % 2 == 1 else 0.96), turn, Vector2.ONE, tint)
		ChainSkin.INFERNO:
			pen.soft(at, unit * 0.62, Color(1.0, 0.36, 0.05, 0.12 * tint.a))
			pen.piece("i_link%d" % (index % 4), at, unit, turn, Vector2.ONE, tint)


# --- Breaking ----------------------------------------------------------------

## Seconds between two links starting to break.
static func _stagger(count: int) -> float:
	return minf(0.052, WAVE_SECONDS / maxi(count, 1))


static func chain_seconds(style: String, count: int) -> float:
	return 0.06 + _stagger(count) * count + CHAIN_LIFE[style]


## A chain breaking by itself, from the key end to the lock.
static func draw_chain_break(c: CanvasItem, style: String, links: Array[Vector2], lean: float, cell: float, t: float) -> void:
	var pen := Pen.new(c, style)
	var step := _stagger(links.size())
	var last := links.size() - 1
	# Long chains throw fewer sparks per link: the phone keeps its pace.
	var busy := clampf(9.0 / links.size(), 0.4, 1.0)
	for index: int in _order(style, links.size()):
		var age := t - 0.06 - step * (last - index)
		match style:
			ChainSkin.BUTTERFLY:
				if age <= 0.0:
					_butterfly(pen, links[index], cell * 0.125, lean, 0.80 + 0.18 * cos(t * 30.0 + index))
				elif age < 1.15:
					_fly(pen, links[index], index, age, 1.15, cell, cell * 0.125, lean, roundi(8 * busy))
			ChainSkin.PHOENIX:
				_burn_plume(pen, links[index], index, age, lean, cell, busy)
			ChainSkin.ECLIPSE:
				_split_moon(pen, links[index], index, age, lean, cell)
			ChainSkin.INFERNO:
				_burst_link(pen, links[index], index, age, lean, cell, t, busy)


## A lock breaking its own way (for Total Eclipse see [method draw_hole]).
static func draw_lock_break(c: CanvasItem, style: String, hold: Vector2, cell: float, t: float) -> void:
	var pen := Pen.new(c, style)
	match style:
		ChainSkin.BUTTERFLY: _free_butterflies(pen, hold, cell, t)
		ChainSkin.PHOENIX: _raise_bird(pen, hold, cell, t)
		ChainSkin.INFERNO: _erupt(pen, hold, cell, t)


## The same for every style, with no chain (previews).
static func draw_lock(c: CanvasItem, style: String, hold: Vector2, cell: float, t: float) -> void:
	if swallows(style):
		draw_hole(c, hold, [], PackedFloat32Array(), cell, t)
	else:
		draw_lock_break(c, style, hold, cell, t)


## Seconds a lock takes to break; [param longest]: the links of the longest
## chain that goes into Total Eclipse's hole with it.
static func lock_seconds(style: String, longest: int = 0) -> float:
	return hole_seconds(longest) if swallows(style) else LOCK_SECONDS.get(style, 0.0)


# Butterfly Court: the chain wakes up and flies away.

static func _butterfly(pen: Pen, at: Vector2, unit: float, turn: float, fold: float, alpha: float = 1.0) -> void:
	var tint := Color(1, 1, 1, alpha)
	pen.piece("m_wing", at, unit, turn, Vector2(1.0, fold), tint)
	pen.piece("m_wing", at, unit, turn, Vector2(1.0, -fold), tint)
	pen.piece("m_body", at, unit, turn, Vector2.ONE, tint)


static func _flight(start: Vector2, i: int, age: float, cell: float) -> Vector2:
	var way := Vector2.from_angle(-PI * 0.5 + (_rnd(i, 1) - 0.5) * 2.0)
	var go := age * (0.55 + 0.75 * age)
	return start + way * go * cell * (1.0 + 0.35 * _rnd(i, 2)) + way.orthogonal() * sin(age * (5.0 + 2.0 * _rnd(i, 3))) * cell * 0.16 * (1.0 if i % 2 == 0 else -1.0)


static func _fly(pen: Pen, start: Vector2, i: int, age: float, life: float, cell: float, unit: float, facing: float, dust_count: int) -> void:
	var fade := 1.0 - smoothstep(life * 0.62, life, age)
	var at := _flight(start, i, age, cell)
	# Stardust falls from where it has been.
	for k: int in dust_count:
		var back := age - 0.05 - k * 0.055
		if back > 0.0:
			var dust := _flight(start, i, back, cell) + Vector2(_rnd(i * 13 + k, 5) - 0.5, _rnd(i * 13 + k, 6) - 0.2) * cell * 0.16 + Vector2(0.0, (age - back) * cell * 0.22)
			var color: Color = [Color("5AD8FF"), Color("FF8AD8"), Color("F6C343")][(i + k) % 3]
			pen.star(dust, cell * (0.032 - 0.0024 * k), Color(color, fade * (1.0 - k / 9.0)), age * 3.0 + k)
	var ahead := _flight(start, i, age + 0.03, cell) - at
	var turn := lerp_angle(facing, ahead.angle(), smoothstep(0.0, 0.22, age))
	_butterfly(pen, at, unit * (1.0 + 0.55 * smoothstep(0.0, 0.5, age)), turn, 0.72 + 0.30 * cos(age * 24.0 + _rnd(i, 7) * 1.5), fade)


static func _free_butterflies(pen: Pen, hold: Vector2, cell: float, t: float) -> void:
	var crack := 0.36
	var unit := cell * LOCK
	if t < crack + 0.22:
		var open := _ease_out((t - crack + 0.14) / 0.18)
		var burst := smoothstep(crack + 0.02, crack + 0.22, t)
		pen.soft(hold, unit * (1.6 + 1.8 * burst), Color(0.75, 0.62, 1.0, 0.75 * open * (1.0 - burst * 0.3)))
		pen.piece("m_shackle", hold + Vector2(open * 0.16, -0.78 - open * 0.42) * unit, unit, open * 0.32, Vector2.ONE, Color(1, 1, 1, 1.0 - burst))
		pen.piece("m_case", hold + Vector2(0.0, unit * 0.22), unit, 0.0, Vector2.ONE * (1.0 + 0.16 * burst), Color(1, 1, 1, 1.0 - burst))
	var age := t - crack - 0.02
	if age <= 0.0 or age >= 1.2:
		return
	pen.soft(hold, cell * 0.42 * _ease_out(age * 3.0), Color(0.86, 0.78, 1.0, 0.8 * (1.0 - smoothstep(0.0, 0.4, age))))
	for k: int in 18:
		var way := Vector2.from_angle(k * TAU / 18.0 + _rnd(k, 8)) * cell * (0.14 + 0.42 * _rnd(k, 9)) * _ease_out(age * 1.5)
		pen.star(hold + way + Vector2(0, age * age * cell * 0.35), cell * 0.032 * (1.0 - age / 1.2), Color([Color("C9B6FF"), Color("F6C343"), Color("8FE6FF")][k % 3], 1.0 - smoothstep(0.5, 1.1, age)), k + age * 4.0)
	for k: int in 3:
		_fly(pen, hold, 40 + k, age, 1.15, cell, cell * 0.085, -PI * 0.5 + (k - 1) * 0.9, 7)


# Phoenix Flight: the chain burns to feathers, a firebird rises from the lock.

static func _flame(pen: Pen, at: Vector2, size: float, age: float, i: int, strength: float) -> void:
	if strength <= 0.0:
		return
	for k: int in 5:
		var rise := fposmod(age * 2.6 + _rnd(i * 7 + k, 1), 1.0)
		var p := at + Vector2((_rnd(i * 7 + k, 2) - 0.5) * size * 1.1 * (1.0 - rise * 0.6) + sin(age * 9.0 + k) * size * 0.1, -rise * size * 1.7)
		var color := Color("FFF0A0").lerp(Color("FF7A14"), minf(rise * 2.0, 1.0)).lerp(Color("D4200C"), maxf(rise * 2.0 - 1.0, 0.0))
		pen.soft(p, size * (0.62 - 0.42 * rise), Color(color, strength * (1.0 - rise * rise)))


static func _burn_plume(pen: Pen, at: Vector2, i: int, age: float, lean: float, cell: float, busy: float) -> void:
	var unit := cell * 0.135
	var burn := smoothstep(0.0, 0.16, age)
	if burn < 1.0:
		var heat := 1.0 + burn * 1.6
		pen.piece("p_plume", at, unit * (1.0 + burn * 0.15), lean, Vector2.ONE, Color(heat, heat, heat, 1.0 - smoothstep(0.5, 1.0, burn)))
	if age <= 0.0 or age > 1.25:
		return
	_flame(pen, at, unit * 1.15, age, i, (1.0 - smoothstep(0.16, 0.50, age)) * 0.9)
	for k: int in roundi(3 * busy):
		var n := i * 5 + k
		var up := Vector2((_rnd(n, 1) - 0.5) * 0.9, -0.35 - 0.75 * _rnd(n, 2)) * cell * _ease_out(age * 1.1)
		up += Vector2(sin(age * 5.0 + n) * 0.07, age * age * 0.30) * cell
		var live := smoothstep(0.02, 0.14, age) * (1.0 - smoothstep(0.65, 1.2, age))
		var ash := 1.0 - 0.45 * smoothstep(0.55, 1.1, age)
		var spin := _rnd(n, 3) * TAU + (_rnd(n, 4) - 0.5) * 5.0 * age
		pen.piece("p_feather", at + up, unit * (0.50 + 0.20 * _rnd(n, 5)), spin, Vector2(1.0, 0.55 + 0.45 * cos(age * 8.0 + n)), Color(1.15, ash, ash, live))
	for k: int in roundi(4 * busy):
		var n := i * 11 + k + 90
		var drift := Vector2((_rnd(n, 1) - 0.5) * 0.8 + 0.06 * sin(age * 8.0 + n), -_rnd(n, 2) * 1.3 * age - 0.1) * cell
		pen.soft(at + drift, cell * 0.030, Color(Color("FF8A1E"), 1.0 - age / 1.25))
		pen.soft(at + drift, cell * 0.014, Color(Color("FFF3B8"), 1.0 - age / 1.25))


## The firebird: 32 pictures of one flight; its side in cells.
const FLIGHT := 1.24
const BIRD := 0.56


static func _raise_bird(pen: Pen, hold: Vector2, cell: float, t: float) -> void:
	var unit := cell * LOCK
	var rise := t - 0.42
	if rise < 0.26:
		var open := _ease_out((rise + 0.14) / 0.16)
		var melt := smoothstep(0.04, 0.26, rise)
		var heat := 1.0 + 0.9 * smoothstep(-0.14, 0.12, rise)
		pen.soft(hold, unit * 3.0, Color(1.0, 0.55, 0.12, 0.8 * open))
		pen.piece("p_shackle", hold + Vector2(open * 0.16, -0.78 - open * 0.42) * unit, unit, open * 0.32, Vector2.ONE, Color(1, 1, 1, 1.0 - melt))
		pen.piece("p_case", hold + Vector2(0.0, unit * 0.22), unit * (1.0 + melt * 0.2), 0.0, Vector2.ONE, Color(heat, heat, heat, 1.0 - melt))
	if rise <= 0.0:
		return
	var fade := 1.0 - smoothstep(0.92, 1.24, rise)
	var go := rise * rise * 0.95 + 0.10 * rise
	var sway := sin(rise * 3.2) * 0.10
	var at := hold + Vector2(sway, -go - 0.06) * cell
	for k: int in 14:
		var back := rise - k * 0.036
		if back > 0.0:
			var trail := hold + Vector2(sin(back * 3.2) * 0.10 + (_rnd(k, 3) - 0.5) * 0.04, -(back * back * 0.95 + 0.10 * back) + 0.06 + 0.004 * k) * cell
			pen.soft(trail, cell * (0.070 - 0.0038 * k), Color(Color("FFD65A").lerp(Color("E2340E"), k / 12.0), fade * 0.50 * (1.0 - k / 14.0)))
	pen.soft(at, cell * 0.22, Color(1.0, 0.62, 0.16, 0.55 * fade * smoothstep(0.0, 0.2, rise)))
	var frame := clampi(roundi(rise / FLIGHT * 31.0), 0, 31)
	pen.piece("f_%02d" % frame, at, cell * BIRD * (0.40 + 0.60 * _ease_out(rise * 2.4)) / PIECE, sway * 0.6, Vector2.ONE, Color(1, 1, 1, fade * smoothstep(0.0, 0.08, rise)))


# Total Eclipse: a black hole opens in the lock, takes it and its chains
# inside, and is gone. Without the hole the moons split and drift off.

const HOLE_LOCK_FROM := 0.12
const HOLE_LOCK_SECONDS := 0.66
const HOLE_LINK_FROM := 0.46
const HOLE_LINK_SECONDS := 0.50


static func _hole_shut(count: int) -> float:
	return HOLE_LINK_FROM + _stagger(count) * maxi(count - 1, 0) + HOLE_LINK_SECONDS + 0.02


static func hole_seconds(longest: int) -> float:
	return _hole_shut(longest) + 0.22


## [param chains]: the links of every chain this lock lets go, each from the
## lock end; [param leans]: how each chain's links lean.
static func draw_hole(c: CanvasItem, hold: Vector2, chains: Array, leans: PackedFloat32Array, cell: float, t: float) -> void:
	var pen := Pen.new(c, ChainSkin.ECLIPSE)
	var unit := cell * 0.118
	var lock_unit := cell * LOCK
	var seat := hold + Vector2(0.0, lock_unit * 0.22)
	var longest := 0
	for links: Array in chains:
		longest = maxi(longest, links.size())
	var close := _hole_shut(longest)
	var shut := 1.0 - smoothstep(close, close + 0.20, t)
	var open := _ease_out((t - 0.08) / 0.34) * shut
	# It swells a little with every link it takes.
	var gulp := 1.0 + 0.06 * sin(maxf(t - HOLE_LINK_FROM, 0.0) * TAU / 0.084) * open
	var full := smoothstep(0.36, 0.74, t)
	var core := cell * lerpf(0.036, 0.095, full) * open * gulp
	if open > 0.0:
		pen.soft(seat, cell * 0.50 * open, Color(0.16, 0.06, 0.34, 0.55 * open))
		pen.piece("e_hole", seat, cell * 0.26 * open * gulp * lerpf(0.66, 1.0, full), -t * 7.0)
		# Dust drawn in along the arms.
		for k: int in 26:
			var life := fposmod(t * 1.5 + _rnd(k, 1), 1.0)
			var far := cell * (0.24 + 0.38 * _rnd(k, 2)) * (1.0 - life)
			pen.star(seat + Vector2.from_angle(_rnd(k, 3) * TAU - 4.0 * life * life) * far, cell * 0.018, Color([Color("F6B73C"), Color("B98CFF"), Color("FF7EB6")][k % 3], sin(life * PI) * open), k)
	for n: int in chains.size():
		var links: Array = chains[n]
		var step := _stagger(links.size())
		for i: int in _order(ChainSkin.ECLIPSE, links.size()):
			var k := clampf((t - HOLE_LINK_FROM - step * i) / HOLE_LINK_SECONDS, 0.0, 1.0)
			if k >= 1.0:
				continue
			var pull := k * k * (1.4 - 0.4 * k)
			var way: Vector2 = links[i] - seat
			# Far links fly in straighter, so they don't sweep over the board.
			var swirl := -4.4 * minf(1.0, cell * 1.3 / maxf(way.length(), 1.0)) * pull
			var shake := Vector2(sin(t * 70.0 + i * 2.0), cos(t * 63.0 + i)) * cell * 0.008 * smoothstep(0.0, 0.2, t) * (1.0 - k)
			pen.piece("e_joint" if i % 2 == 1 else "e_moon", seat + way.rotated(swirl) * (1.0 - pull) + shake, unit * (0.92 if i % 2 == 1 else 0.96) * pow(1.0 - pull, 0.55), leans[n] + swirl - PI * 0.5 * smoothstep(0.0, 0.5, k), Vector2(1.0 + 1.1 * pull, 1.0 - 0.35 * pull))
	var eaten := clampf((t - HOLE_LOCK_FROM) / HOLE_LOCK_SECONDS, 0.0, 1.0)
	if eaten < 1.0:
		var shake := Vector2(sin(t * 88.0), cos(t * 79.0)) * cell * 0.008 * smoothstep(0.0, 0.16, t) * (1.0 - eaten)
		pen.swallowed("e_shackle", hold + Vector2(0.0, -0.78 * lock_unit) + shake, lock_unit, seat, lock_unit * 1.7, eaten)
		pen.swallowed("e_case", seat + shake, lock_unit, seat, lock_unit * 1.7, eaten)
	# The dark itself lies on top: whatever crosses its edge is hidden.
	if core > 0.4:
		pen.dot(seat, core * 1.12, Color(1.0, 0.86, 0.66, 0.85 * open))
		pen.dot(seat, core, Color.BLACK)


## A moon cracks in two and the halves float apart, weightless.
static func _split_moon(pen: Pen, at: Vector2, i: int, age: float, lean: float, cell: float) -> void:
	var id := "e_joint" if i % 2 == 1 else "e_moon"
	var unit := cell * 0.118 * (0.92 if i % 2 == 1 else 0.96)
	if age <= 0.0:
		pen.piece(id, at, unit, lean)
		return
	if age >= 0.95:
		return
	var go := _ease_out(age / 0.95)
	var fade := 1.0 - smoothstep(0.40, 0.95, age)
	pen.soft(at, unit * (0.8 + 1.4 * go), Color(0.72, 0.52, 1.0, 0.8 * (1.0 - smoothstep(0.0, 0.30, age))))
	for half: int in 2:
		var side := 1.0 if half == 1 else -1.0
		var way := Vector2.from_angle(lean + side * PI * 0.5 + (_rnd(i * 2 + half, 1) - 0.5) * 1.3)
		var spin := side * (0.6 + 1.6 * _rnd(i * 2 + half, 2)) * go
		pen.half(id, half, at + way * cell * (0.20 + 0.22 * _rnd(i * 2 + half, 3)) * go, unit * (1.0 - 0.35 * go), lean + spin, Color(1, 1, 1, fade))
	for k: int in 3:
		var way := Vector2.from_angle(_rnd(i * 7 + k, 4) * TAU) * cell * (0.10 + 0.34 * _rnd(i * 7 + k, 5)) * go
		pen.star(at + way, cell * 0.024 * (1.0 - 0.6 * go), Color([Color("F6B73C"), Color("B98CFF"), Color("FF7EB6")][k], fade), age * 3.0 + k)


# Inferno Energy: heat runs down the chain, the iron bursts, lava spits.

## A drop of lava thrown from [param start]; it cools from yellow to stone.
static func _drop(pen: Pen, start: Vector2, n: int, age: float, life: float, cell: float, push: float) -> void:
	if age <= 0.0 or age >= life:
		return
	var way := Vector2.from_angle(-PI * 0.5 + (_rnd(n, 1) - 0.5) * 2.5) * cell * push * (0.55 + 0.75 * _rnd(n, 2))
	var cool := age / life
	var size := cell * (0.013 + 0.014 * _rnd(n, 3)) * (1.0 - 0.35 * cool)
	var body := Color("FFB52A").lerp(Color("F0460E"), minf(cool * 2.2, 1.0)).lerp(Color("3A2A28"), smoothstep(0.45, 0.85, cool))
	var fade := 1.0 - smoothstep(0.82, 1.0, cool)
	var at := start + way * age + Vector2(0.0, cell * 2.3 * age * age)
	pen.soft(at, size * 3.4, Color(1.0, 0.42, 0.06, 0.60 * (1.0 - smoothstep(0.3, 0.7, cool))))
	if cool < 0.5:
		var back := maxf(age - 0.018, 0.0)
		pen.dot(start + way * back + Vector2(0.0, cell * 2.3 * back * back), size * 0.7, Color(body, fade * 0.7 * (1.0 - cool * 2.0)))
	pen.dot(at, size, Color(body, fade))
	if cool < 0.5:
		pen.dot(at - Vector2(size, size) * 0.2, size * 0.48, Color(1.0, 0.95, 0.66, 1.0 - cool * 2.0))


## A lump of iron knocked loose: it tumbles, cools and drops out of sight.
static func _scrap(pen: Pen, id: String, start: Vector2, way: Vector2, lean: float, spin: float, unit: float, age: float, life: float, cell: float) -> void:
	if age <= 0.0 or age >= life:
		return
	var cool := smoothstep(0.1, 0.6, age / life)
	var tone := lerpf(1.25, 0.50, cool)
	var at := start + way * cell * age + Vector2(0.0, cell * 2.1 * age * age)
	pen.piece(id, at, unit * (1.0 - 0.15 * age / life), lean + spin * age, Vector2.ONE, Color(tone, tone * lerpf(1.0, 0.96, cool), tone, 1.0 - smoothstep(0.65, 1.0, age / life)))


static func _smoke(pen: Pen, start: Vector2, n: int, age: float, life: float, cell: float, size: float) -> void:
	if age > 0.0 and age < life:
		var go := age / life
		pen.soft(start + Vector2((_rnd(n, 1) - 0.5) * 0.22 * go + 0.03 * sin(age * 5.0 + n), -0.36 * go - 0.02) * cell, cell * size * (0.5 + 1.1 * go), Color(0.42, 0.36, 0.36, 0.34 * sin(PI * minf(go * 1.15, 1.0))))


static func _burst_link(pen: Pen, at: Vector2, i: int, age: float, lean: float, cell: float, t: float, busy: float) -> void:
	const BANG := 0.15
	var unit := cell * 0.168
	if age < BANG:
		var hot := smoothstep(0.0, BANG, age)
		var shake := Vector2(sin(t * 95.0 + i * 2.1), cos(t * 83.0 + i)) * cell * 0.010 * hot
		pen.soft(at, unit * (0.62 + 0.45 * hot), Color(1.0, 0.36, 0.05, 0.12 + 0.65 * hot))
		var tone := 1.0 + 0.9 * hot
		pen.piece("i_link%d" % (i % 4), at + shake, unit * (1.0 + 0.16 * hot), lean, Vector2.ONE, Color(tone, tone, tone))
		return
	var out := age - BANG
	for k: int in roundi(2 * busy):
		_smoke(pen, at, i * 3 + k, out - 0.08 - 0.16 * _rnd(i * 3 + k, 2), 0.60, cell, 0.06 + 0.06 * _rnd(i * 3 + k, 3))
	var flash := 1.0 - smoothstep(0.0, 0.17, out)
	if flash > 0.0:
		var grow := _ease_out(out * 6.0)
		pen.soft(at, unit * (0.8 + grow), Color(1.0, 0.62, 0.14, 0.85 * flash))
		pen.piece("i_core", at, unit * (1.1 + 0.5 * grow), lean, Vector2.ONE, Color(1.8, 1.8, 1.8, flash))
	var tilt := (_rnd(i, 5) - 0.5) * 0.9
	_scrap(pen, "i_top%d" % (i % 4), at, Vector2(tilt, -0.95 - 0.45 * _rnd(i, 6)), lean, (_rnd(i, 7) - 0.5) * 16.0, unit, out, 0.72, cell)
	_scrap(pen, "i_low%d" % (i % 4), at, Vector2(-tilt, -0.20 + 0.25 * _rnd(i, 8)), lean, (_rnd(i, 9) - 0.5) * 14.0, unit, out, 0.58, cell)
	for k: int in roundi(4 * busy):
		_drop(pen, at, i * 9 + k, out, 0.46 + 0.22 * _rnd(i * 9 + k, 4), cell, 0.95)


## The lock swells, then goes off like a tiny volcano.
static func _erupt(pen: Pen, hold: Vector2, cell: float, t: float) -> void:
	const BLOW := 0.54
	var unit := cell * LOCK
	var since := t - BLOW
	var seat := hold + Vector2(0.0, unit * 0.22)
	var top := hold + Vector2(0.0, -0.78 * unit)
	if since < 0.0:
		var hot := smoothstep(BLOW - 0.30, BLOW, t)
		var shake := Vector2(sin(t * 97.0), cos(t * 81.0)) * cell * 0.010 * hot
		var tone := 1.0 + 0.8 * hot
		pen.soft(seat, unit * (1.15 + 1.2 * hot), Color(1.0, 0.36, 0.05, 0.6 * hot))
		pen.piece("i_shackle", top + shake, unit, 0.0, Vector2.ONE, Color(tone, tone, tone))
		pen.piece("i_case", seat + shake, unit * (1.0 + 0.14 * hot), 0.0, Vector2.ONE, Color(tone, tone, tone))
		return
	for k: int in 4:
		_smoke(pen, seat, 60 + k, since - 0.05 - 0.07 * k, 0.75, cell, 0.11)
	_scrap(pen, "i_shackle", top, Vector2(0.28, -1.75), 0.0, 5.0, unit, since, 0.92, cell)
	_scrap(pen, "i_left", seat, Vector2(-0.62, -0.62), 0.0, -5.0, unit, since, 0.80, cell)
	_scrap(pen, "i_right", seat, Vector2(0.66, -0.72), 0.0, 5.5, unit, since, 0.80, cell)
	var flash := 1.0 - smoothstep(0.02, 0.24, since)
	pen.soft(seat, unit * (1.8 + 2.0 * _ease_out(since * 5.0)), Color(1.0, 0.60, 0.12, 0.95 * flash))
	pen.piece("i_heart", seat, unit * (1.1 + 0.35 * _ease_out(since * 5.0)), since * 2.0, Vector2.ONE, Color(1.9, 1.9, 1.9, flash))
	for k: int in 20:
		_drop(pen, seat, 300 + k, since - 0.010 * (k % 8), 0.55 + 0.30 * _rnd(300 + k, 4), cell, 1.25)


# --- Tools -------------------------------------------------------------------

static func _rnd(i: int, k: int) -> float:
	return fposmod(sin(float(i) * 127.1 + float(k) * 311.7 + 4.3) * 43758.5453, 1.0)


static func _ease_out(x: float) -> float:
	x = 1.0 - clampf(x, 0.0, 1.0)
	return 1.0 - x * x * x


## Draws pieces of one skin's sheet on a canvas.
class Pen:
	var _canvas: CanvasItem
	var _sheet: Texture2D
	var _regions: Dictionary

	func _init(canvas: CanvasItem, style: String) -> void:
		_canvas = canvas
		_sheet = PremiumChain.sheet(style)
		_regions = PremiumChain.REGIONS[PremiumChain.SHEETS[style]]

	func piece(id: String, at: Vector2, unit: float, turn: float = 0.0, stretch: Vector2 = Vector2.ONE, tint: Color = Color.WHITE) -> void:
		if tint.a <= 0.003 or absf(stretch.x) < 0.01 or absf(stretch.y) < 0.01:
			return
		var side := PremiumChain.PIECE * unit
		_canvas.draw_set_transform(at, turn, stretch)
		_canvas.draw_texture_rect_region(_sheet, Rect2(-side * 0.5, -side * 0.5, side, side), _regions[id], tint)
		_canvas.draw_set_transform(Vector2.ZERO)

	## The upper (0) or lower (1) half of a piece.
	func half(id: String, which: int, at: Vector2, unit: float, turn: float, tint: Color) -> void:
		if tint.a <= 0.003:
			return
		var side := PremiumChain.PIECE * unit
		var from: Rect2 = _regions[id]
		from.size.y *= 0.5
		from.position.y += from.size.y * which
		_canvas.draw_set_transform(at, turn)
		_canvas.draw_texture_rect_region(_sheet, Rect2(-side * 0.5, side * 0.5 * (which - 1), side, side * 0.5), from, tint)
		_canvas.draw_set_transform(Vector2.ZERO)

	func soft(at: Vector2, radius: float, color: Color) -> void:
		_square("glow", at, radius, color)

	func dot(at: Vector2, radius: float, color: Color) -> void:
		_square("dot", at, radius * 1.067, color)

	func star(at: Vector2, radius: float, color: Color, turn: float = 0.0) -> void:
		if color.a < 0.01 or radius < 0.3:
			return
		_canvas.draw_set_transform(at, turn)
		_canvas.draw_texture_rect_region(_sheet, Rect2(-radius, -radius, radius * 2.0, radius * 2.0), _regions["star"], color)
		_canvas.draw_set_transform(Vector2.ZERO)

	func _square(id: String, at: Vector2, radius: float, color: Color) -> void:
		if color.a > 0.003 and radius > 0.1:
			_canvas.draw_texture_rect_region(_sheet, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), _regions[id], color)

	## A piece bent into the hole at [param hole]: the near parts go first,
	## the far parts trail behind in a spiral. [param pull] 0 = untouched.
	func swallowed(id: String, at: Vector2, unit: float, hole: Vector2, reach: float, pull: float) -> void:
		const N := 12
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		var side := PremiumChain.PIECE * unit
		var region: Rect2 = _regions[id]
		var sheet_size := _sheet.get_size()
		for y: int in N + 1:
			for x: int in N + 1:
				var uv := Vector2(x, y) / N
				var from_hole := at + (uv - Vector2(0.5, 0.5)) * side - hole
				var k := clampf(pull * 1.95 - from_hole.length() / reach * 0.90, 0.0, 1.0)
				k = k * k * (3.0 - 2.0 * k)
				points.append(hole + from_hole.rotated(-4.2 * k) * (1.0 - k))
				uvs.append((region.position + uv * region.size) / sheet_size)
				var dark := 1.0 - 0.45 * k
				colors.append(Color(dark, dark, minf(dark * 1.15, 1.0)))
				if x < N and y < N:
					var corner := y * (N + 1) + x
					indices.append_array(PackedInt32Array([corner, corner + 1, corner + N + 2, corner, corner + N + 2, corner + N + 1]))
		RenderingServer.canvas_item_add_triangle_array(_canvas.get_canvas_item(), indices, points, colors, uvs, PackedInt32Array(), PackedFloat32Array(), _sheet.get_rid())
