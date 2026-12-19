extends Node2D
## Draws one premium chain skin on a piece of board: whole (t <= 0) or at
## [param t] seconds into its break. Nothing is remembered between frames, so it
## can move into the game as it is.
const HERE := "res://art_sources/chain_skins/premium/out/"
const BREAK := 1.7
const PIECE := 2.6 # units across one piece picture
static var art: Dictionary[String, ImageTexture] = {}
var glow: GradientTexture2D


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for file: String in DirAccess.get_files_at(HERE):
		if file.ends_with(".png") and not art.has(file.get_basename()):
			var image := Image.load_from_file(ProjectSettings.globalize_path(HERE + file))
			image.fix_alpha_edges()
			image.generate_mipmaps()
			art[file.get_basename()] = ImageTexture.create_from_image(image)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0)])
	glow = GradientTexture2D.new()
	glow.gradient = ramp
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = 128
	glow.height = 128


static func rnd(i: int, k: int) -> float:
	return fposmod(sin(float(i) * 127.1 + float(k) * 311.7 + 4.3) * 43758.5453, 1.0)


static func ease_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - x) * (1.0 - x) * (1.0 - x)


func piece(id: String, at: Vector2, unit: float, turn := 0.0, stretch := Vector2.ONE, tint := Color.WHITE) -> void:
	if tint.a <= 0.003 or absf(stretch.x) < 0.01 or absf(stretch.y) < 0.01:
		return
	draw_set_transform(at, turn, stretch)
	var side := PIECE * unit
	draw_texture_rect(art[id], Rect2(-side * 0.5, -side * 0.5, side, side), false, tint)
	draw_set_transform(Vector2.ZERO)


func soft(at: Vector2, radius: float, color: Color) -> void:
	if color.a > 0.003 and radius > 0.1:
		draw_texture_rect(glow, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)


func star(at: Vector2, radius: float, color: Color, turn := 0.0) -> void:
	if color.a < 0.01 or radius < 0.3:
		return
	var points := PackedVector2Array()
	for i: int in 8:
		points.append(at + Vector2.from_angle(turn + i * PI / 4.0) * radius * (1.0 if i % 2 == 0 else 0.30))
	draw_colored_polygon(points, color)


func arrow(at: Vector2, size: float, turn: float, locked: float, alpha := 1.0) -> void:
	var shape := PackedVector2Array()
	for p: Vector2 in [Vector2(0, -66), Vector2(54, -2), Vector2(24, -2), Vector2(24, 62), Vector2(-24, 62), Vector2(-24, -2), Vector2(-54, -2)]:
		shape.append(p * size / 140.0)
	draw_set_transform(at, turn)
	var top := Color("FFE8A6").lerp(Color("E9D8AE"), locked)
	var low := Color("C88626").lerp(Color("B4935C"), locked)
	var colors := PackedColorArray()
	for p: Vector2 in shape:
		colors.append(Color(top.lerp(low, clampf(p.y / size * 1.1 + 0.5, 0.0, 1.0)), alpha))
	draw_polygon(shape, colors)
	shape.append(shape[0])
	shape.append(shape[1])
	draw_polyline(shape, Color("7A4F14", alpha), size * 0.034, true)
	draw_set_transform(Vector2.ZERO)


## The lock in two halves: [param open] 0..1 lifts and swings the shackle.
func lock(kind: String, at: Vector2, unit: float, open := 0.0, alpha := 1.0, grow := 1.0) -> void:
	var tint := Color(1, 1, 1, alpha)
	var hook := at + Vector2(0.0, -0.78 * unit - open * 0.42 * unit)
	var swing := open * 0.32
	piece(kind + "_shackle", hook + Vector2(open * 0.16 * unit, 0.0), unit, swing, Vector2.ONE, tint)
	piece(kind + "_case", at + Vector2(0.0, unit * 0.22), unit, 0.0, Vector2.ONE * grow, tint)


func butterfly(at: Vector2, unit: float, turn: float, fold: float, alpha := 1.0) -> void:
	var tint := Color(1, 1, 1, alpha)
	piece("m_wing", at, unit, turn, Vector2(1.0, fold), tint)
	piece("m_wing", at, unit, turn, Vector2(1.0, -fold), tint)
	piece("m_body", at, unit, turn, Vector2.ONE, tint)


## The 3D firebird, [param rise] seconds after it leaves the lock (render_bird.gd).
const FLIGHT := 1.24
## Picture side in cells; the open wings span about two thirds of it.
const BIRD := 0.62
const FLIGHT_FRAMES := 32


func firebird(at: Vector2, side: float, rise: float, alpha := 1.0, lean := 0.0) -> void:
	var frame := clampi(roundi(rise / FLIGHT * (FLIGHT_FRAMES - 1)), 0, FLIGHT_FRAMES - 1)
	piece("f_%02d" % frame, at, side / PIECE, lean, Vector2.ONE, Color(1, 1, 1, alpha))


## [param a] holds the locked arrow (points up), [param b] the key arrow (points
## right), [param cell] is one board cell in pixels.
func scene(kind: String, a: Vector2, b: Vector2, cell: float, t: float, clock: float) -> void:
	var gone := maxf(t - 0.02, 0.0)
	var from := a + Vector2(cell * 0.30, 0.0)
	var to := b - Vector2(cell * 0.28, 0.0)
	var hold := a + Vector2(cell * 0.27, 0.0)
	arrow(a, cell * 0.74, 0.0, 1.0 - smoothstep(0.5, 0.9, t))
	var slide := gone * gone * cell * 22.0
	arrow(b + Vector2(slide, 0.0), cell * 0.74, PI * 0.5, 0.0, 1.0 - smoothstep(0.22, 0.36, t))
	match kind:
		"m": _butterflies(from, to, hold, cell, t, clock)
		"p": _phoenix(from, to, hold, cell, t, clock)
		"e": _eclipse(from, to, hold, cell, t, clock)
		"i": _inferno(from, to, hold, cell, t, clock)
	if t <= 0.0:
		draw_circle(to, cell * 0.085, Color("141821"), true, -1.0, true)
		draw_circle(to, cell * 0.066, Color("3ECFBE"), true, -1.0, true)
		draw_circle(to, cell * 0.034, Color("141821"), true, -1.0, true)


static func spots(from: Vector2, to: Vector2, pitch: float) -> Array[Vector2]:
	var count := maxi(int(round(from.distance_to(to) / pitch)), 2)
	var list: Array[Vector2] = []
	for i: int in count:
		list.append(from.lerp(to, (i + 0.5) / count))
	return list


# --- 1. Butterflies: the chain wakes up and flies away -----------------------
func _flight(start: Vector2, i: int, age: float, cell: float) -> Vector2:
	var way := Vector2.from_angle(-PI * 0.5 + (rnd(i, 1) - 0.5) * 2.0)
	var go := age * (0.55 + 0.75 * age)
	return start + way * go * cell * (1.0 + 0.35 * rnd(i, 2)) + way.orthogonal() * sin(age * (5.0 + 2.0 * rnd(i, 3)) + 0.0) * cell * 0.16 * (1.0 if i % 2 == 0 else -1.0)


func _fly(start: Vector2, i: int, age: float, life: float, cell: float, unit: float, clock: float, facing: float) -> void:
	var fade := 1.0 - smoothstep(life * 0.62, life, age)
	var at := _flight(start, i, age, cell)
	# Stardust falls from where it has been.
	for k: int in 9:
		var back := age - 0.05 - k * 0.055
		if back > 0.0:
			var dust := _flight(start, i, back, cell) + Vector2(rnd(i * 13 + k, 5) - 0.5, rnd(i * 13 + k, 6) - 0.2) * cell * 0.16 + Vector2(0.0, (age - back) * cell * 0.22)
			var color: Color = [Color("5AD8FF"), Color("FF8AD8"), Color("F6C343")][(i + k) % 3]
			star(dust, cell * (0.030 - 0.0024 * k), Color(color, fade * (1.0 - k / 9.0)), clock * 3.0 + k)
	var ahead := _flight(start, i, age + 0.03, cell) - at
	var turn := lerp_angle(facing, ahead.angle(), smoothstep(0.0, 0.22, age))
	butterfly(at, unit * (1.0 + 0.55 * smoothstep(0.0, 0.5, age)), turn, 0.72 + 0.30 * cos(age * 24.0 + rnd(i, 7) * 1.5), fade)


func _butterflies(from: Vector2, to: Vector2, hold: Vector2, cell: float, t: float, clock: float) -> void:
	var unit := cell * 0.125
	var links := spots(from, to, unit * 1.80)
	var last := links.size() - 1
	for i: int in links.size():
		var wake := 0.06 + 0.055 * (last - i)
		var age := t - wake
		if age <= 0.0:
			# A slow breath runs along the resting chain.
			var fold := 0.80 + 0.07 * sin(clock * 2.4 - i * 0.9) if t <= 0.0 else 0.80 + 0.18 * cos(t * 30.0 + i)
			butterfly(links[i], unit, 0.0, fold)
	var crack := 0.36
	var lock_unit := cell * 0.185
	if t < crack + 0.22:
		var open := ease_out((t - crack + 0.14) / 0.18)
		var burst := smoothstep(crack + 0.02, crack + 0.22, t)
		soft(hold, lock_unit * (1.2 + 1.6 * burst), Color(0.75, 0.62, 1.0, 0.75 * open * (1.0 - burst * 0.3)))
		lock("m", hold, lock_unit, open, 1.0 - burst, 1.0 + 0.16 * burst)
	for i: int in links.size():
		var age := t - 0.06 - 0.055 * (last - i)
		if age > 0.0 and age < 1.15:
			_fly(links[i], i, age, 1.15, cell, unit, clock, 0.0)
	var age2 := t - crack - 0.02
	if age2 > 0.0 and age2 < 1.2:
		soft(hold, cell * 0.55 * ease_out(age2 * 3.0), Color(0.86, 0.78, 1.0, 0.8 * (1.0 - smoothstep(0.0, 0.4, age2))))
		for k: int in 22:
			var way := Vector2.from_angle(k * TAU / 22.0 + rnd(k, 8)) * cell * (0.18 + 0.55 * rnd(k, 9)) * ease_out(age2 * 1.5)
			star(hold + way + Vector2(0, age2 * age2 * cell * 0.35), cell * 0.034 * (1.0 - age2 / 1.2), Color([Color("C9B6FF"), Color("F6C343"), Color("8FE6FF")][k % 3], 1.0 - smoothstep(0.5, 1.1, age2)), k + age2 * 4.0)
		for k: int in 5:
			_fly(hold, 40 + k, age2, 1.15, cell, unit * 0.78, clock, -PI * 0.5 + (k - 2) * 0.7)


# --- 2. Phoenix: the chain burns to feathers, a firebird rises from the lock --
func _flame(at: Vector2, size: float, age: float, i: int, strength: float) -> void:
	for k: int in 6:
		var rise := fposmod(age * 2.6 + rnd(i * 7 + k, 1), 1.0)
		var p := at + Vector2((rnd(i * 7 + k, 2) - 0.5) * size * 1.1 * (1.0 - rise * 0.6) + sin(age * 9.0 + k) * size * 0.1, -rise * size * 1.7)
		var color := Color("FFF0A0").lerp(Color("FF7A14"), minf(rise * 2.0, 1.0)).lerp(Color("D4200C"), maxf(rise * 2.0 - 1.0, 0.0))
		soft(p, size * (0.62 - 0.42 * rise), Color(color, strength * (1.0 - rise * rise)))


func _phoenix(from: Vector2, to: Vector2, hold: Vector2, cell: float, t: float, clock: float) -> void:
	var unit := cell * 0.135
	var links := spots(from, to, unit * 1.22)
	var last := links.size() - 1
	for i: int in range(last, -1, -1):
		var age := t - 0.06 - 0.05 * (last - i)
		var burn := smoothstep(0.0, 0.16, age)
		if burn < 1.0:
			var heat := 1.0 + 0.10 * maxf(sin(clock * 2.6 - i * 0.7), 0.0) + burn * 1.6
			piece("p_plume", links[i], unit * (1.0 + burn * 0.15), 0.0, Vector2.ONE, Color(heat, heat, heat, 1.0 - smoothstep(0.5, 1.0, burn)))
	for i: int in links.size():
		var age := t - 0.06 - 0.05 * (last - i)
		if age <= 0.0 or age > 1.25:
			continue
		_flame(links[i], unit * 1.15, age, i, (1.0 - smoothstep(0.16, 0.50, age)) * 0.9)
		for k: int in 3:
			var n := i * 5 + k
			var up := Vector2((rnd(n, 1) - 0.5) * 0.9, -0.35 - 0.75 * rnd(n, 2)) * cell * ease_out(age * 1.1)
			up += Vector2(sin(age * 5.0 + n) * 0.07, age * age * 0.30) * cell
			var live := smoothstep(0.02, 0.14, age) * (1.0 - smoothstep(0.65, 1.2, age))
			var ash := 1.0 - 0.45 * smoothstep(0.55, 1.1, age)
			var spin := rnd(n, 3) * TAU + (rnd(n, 4) - 0.5) * 5.0 * age
			piece("p_feather", links[i] + up, unit * (0.50 + 0.20 * rnd(n, 5)), spin, Vector2(1.0, 0.55 + 0.45 * cos(age * 8.0 + n)), Color(1.15, ash, ash, live))
		for k: int in 5:
			var n := i * 11 + k + 90
			var drift := Vector2((rnd(n, 1) - 0.5) * 0.8 + 0.06 * sin(age * 8.0 + n), -rnd(n, 2) * 1.3 * age - 0.1) * cell
			soft(links[i] + drift, cell * 0.030, Color("FF8A1E", (1.0 - age / 1.25)))
			soft(links[i] + drift, cell * 0.014, Color("FFF3B8", (1.0 - age / 1.25)))
	var crack := 0.42
	var lock_unit := cell * 0.185
	var rise := t - crack
	if rise < 0.26:
		var open := ease_out((rise + 0.14) / 0.16)
		var melt := smoothstep(0.04, 0.26, rise)
		var heat := 1.0 + 0.9 * smoothstep(-0.14, 0.12, rise)
		soft(hold, lock_unit * 2.6, Color(1.0, 0.55, 0.12, 0.8 * open))
		piece("p_shackle", hold + Vector2(open * 0.16, -0.78 - open * 0.42) * lock_unit, lock_unit, open * 0.32, Vector2.ONE, Color(1, 1, 1, 1.0 - melt))
		piece("p_case", hold + Vector2(0.0, lock_unit * 0.22), lock_unit * (1.0 + melt * 0.2), 0.0, Vector2.ONE, Color(heat, heat, heat, 1.0 - melt))
	if rise > 0.0:
		var fade := 1.0 - smoothstep(0.92, 1.24, rise)
		var go := rise * rise * 0.95 + 0.10 * rise
		var sway := sin(rise * 3.2) * 0.10
		var at := hold + Vector2(sway, -go - 0.06) * cell
		for k: int in 16:
			var back := rise - k * 0.032
			if back > 0.0:
				var trail := hold + Vector2(sin(back * 3.2) * 0.10 + (rnd(k, 3) - 0.5) * 0.04, -(back * back * 0.95 + 0.10 * back) + 0.06 + 0.004 * k) * cell
				soft(trail, cell * (0.075 - 0.0036 * k), Color(Color("FFD65A").lerp(Color("E2340E"), k / 12.0), fade * 0.50 * (1.0 - k / 16.0)))
		soft(at, cell * 0.24, Color(1.0, 0.62, 0.16, 0.55 * fade * smoothstep(0.0, 0.2, rise)))
		firebird(at, cell * BIRD * (0.45 + 0.55 * ease_out(rise * 2.4)), rise, fade * smoothstep(0.0, 0.08, rise), sway * 0.6)


# --- 3. Eclipse: a black hole opens in the lock, takes it and the chain inside, and is gone --
## Draws a piece bent into the hole at [param hole]: the near parts go first and
## the far parts trail behind in a spiral. [param pull] 0 = untouched, 1 = inside.
func swallowed(id: String, at: Vector2, unit: float, hole: Vector2, reach: float, pull: float) -> void:
	const N := 18
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var side := PIECE * unit
	for y: int in N + 1:
		for x: int in N + 1:
			var uv := Vector2(x, y) / N
			var from_hole := at + (uv - Vector2(0.5, 0.5)) * side - hole
			var far := from_hole.length() / reach
			var k := clampf(pull * 1.95 - far * 0.90, 0.0, 1.0)
			k = k * k * (3.0 - 2.0 * k)
			points.append(hole + from_hole.rotated(-4.2 * k) * (1.0 - k))
			uvs.append(uv)
			var dark := 1.0 - 0.45 * k
			colors.append(Color(dark, dark, minf(dark * 1.15, 1.0)))
			if x < N and y < N:
				var c := y * (N + 1) + x
				indices.append_array(PackedInt32Array([c, c + 1, c + N + 2, c, c + N + 2, c + N + 1]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors, uvs, PackedInt32Array(), PackedFloat32Array(), art[id].get_rid())


func _eclipse(from: Vector2, to: Vector2, hold: Vector2, cell: float, t: float, _clock: float) -> void:
	var unit := cell * 0.118
	var links := spots(from, to, unit * 1.42)
	var lock_unit := cell * 0.185
	var seat := hold + Vector2(0.0, lock_unit * 0.22)
	const LOCK_FROM := 0.12
	const LOCK_SECONDS := 0.66
	const LINK_FROM := 0.46
	const LINK_SECONDS := 0.50
	var close := LINK_FROM + 0.042 * (links.size() - 1) + LINK_SECONDS + 0.02
	var shut := 1.0 - smoothstep(close, close + 0.20, t)
	var open := ease_out((t - 0.08) / 0.34) * shut
	# It swells a little with every link it takes.
	var gulp := 1.0 + 0.06 * sin(maxf(t - LINK_FROM, 0.0) * TAU / 0.084) * open
	var core := cell * lerpf(0.060, 0.125, smoothstep(0.36, 0.74, t)) * open * gulp
	var wide := lerpf(0.72, 1.0, smoothstep(0.36, 0.74, t))
	if open > 0.0:
		soft(seat, cell * 0.66 * open, Color(0.16, 0.06, 0.34, 0.55 * open))
		piece("e_hole", seat, cell * 0.34 * open * gulp * wide, -t * 7.0)
	# Dust drawn in along the arms.
	if open > 0.0:
		for k: int in 34:
			var life := fposmod(t * 1.5 + rnd(k, 1), 1.0)
			var far := cell * (0.32 + 0.45 * rnd(k, 2)) * (1.0 - life)
			star(seat + Vector2.from_angle(rnd(k, 3) * TAU - 4.0 * life * life) * far, cell * 0.018, Color([Color("F6B73C"), Color("B98CFF"), Color("FF7EB6")][k % 3], sin(life * PI) * open), k)
	for pass_index: int in 2:
		for i: int in links.size():
			if (i % 2 == 1) != (pass_index == 0):
				continue
			var k := clampf((t - LINK_FROM - 0.042 * i) / LINK_SECONDS, 0.0, 1.0)
			if k >= 1.0:
				continue
			var pull := k * k * (1.4 - 0.4 * k)
			var shake := Vector2(sin(t * 70.0 + i * 2.0), cos(t * 63.0 + i)) * cell * 0.008 * smoothstep(0.0, 0.2, t) * (1.0 - k)
			var at := seat + (links[i] - seat).rotated(-4.4 * pull) * (1.0 - pull) + shake
			var along := -4.4 * pull - PI * 0.5 * smoothstep(0.0, 0.5, k)
			piece("e_joint" if i % 2 == 1 else "e_moon", at, unit * (0.92 if i % 2 == 1 else 0.96) * pow(1.0 - pull, 0.55), along, Vector2(1.0 + 1.1 * pull, 1.0 - 0.35 * pull))
	var eaten := clampf((t - LOCK_FROM) / LOCK_SECONDS, 0.0, 1.0)
	if eaten < 1.0:
		var shake := Vector2(sin(t * 88.0), cos(t * 79.0)) * cell * 0.010 * smoothstep(0.0, 0.16, t) * (1.0 - eaten)
		swallowed("e_shackle", hold + Vector2(0.0, -0.78 * lock_unit) + shake, lock_unit, seat, lock_unit * 1.7, eaten)
		swallowed("e_case", seat + shake, lock_unit, seat, lock_unit * 1.7, eaten)
	# The dark itself lies on top: whatever crosses its edge is hidden for good.
	if core > 0.4:
		draw_circle(seat, core * 1.10, Color(1.0, 0.86, 0.66, 0.85 * open), true, -1.0, true)
		draw_circle(seat, core, Color.BLACK, true, -1.0, true)


# --- 4. Inferno Energy: heat runs down the chain, the iron bursts, lava spits --
## A drop of lava thrown from [param start]; it cools from yellow to stone.
func _drop(start: Vector2, n: int, age: float, life: float, cell: float, push: float) -> void:
	if age <= 0.0 or age >= life:
		return
	var way := Vector2.from_angle(-PI * 0.5 + (rnd(n, 1) - 0.5) * 2.5) * cell * push * (0.55 + 0.75 * rnd(n, 2))
	var cool := age / life
	var size := cell * (0.013 + 0.014 * rnd(n, 3)) * (1.0 - 0.35 * cool)
	var body := Color("FFB52A").lerp(Color("F0460E"), minf(cool * 2.2, 1.0)).lerp(Color("3A2A28"), smoothstep(0.45, 0.85, cool))
	body.a = 1.0 - smoothstep(0.82, 1.0, cool)
	for k: int in 5:
		var back := maxf(age - k * 0.009, 0.0)
		var at := start + way * back + Vector2(0.0, cell * 2.3 * back * back)
		if k == 0:
			soft(at, size * 3.4, Color(1.0, 0.42, 0.06, 0.60 * (1.0 - smoothstep(0.3, 0.7, cool))))
		draw_circle(at, size * (1.0 - k * 0.2), Color(body, body.a * (1.0 - k * 0.20) * (1.0 if k == 0 else 1.0 - smoothstep(0.25, 0.5, cool))), true, -1.0, true)
		if k == 0 and cool < 0.5:
			draw_circle(at - Vector2(size, size) * 0.2, size * 0.48, Color(1.0, 0.95, 0.66, 1.0 - cool * 2.0), true, -1.0, true)


## A lump of iron knocked loose: it tumbles, cools and drops out of sight.
func _scrap(id: String, start: Vector2, way: Vector2, spin: float, unit: float, age: float, life: float, cell: float) -> void:
	if age <= 0.0 or age >= life:
		return
	var cool := smoothstep(0.1, 0.6, age / life)
	var tone := lerpf(1.25, 0.50, cool)
	var at := start + way * cell * age + Vector2(0.0, cell * 2.1 * age * age)
	piece(id, at, unit * (1.0 - 0.15 * age / life), spin * age, Vector2.ONE, Color(tone, tone * lerpf(1.0, 0.96, cool), tone, 1.0 - smoothstep(0.65, 1.0, age / life)))


func _smoke(start: Vector2, n: int, age: float, life: float, cell: float, size: float) -> void:
	if age > 0.0 and age < life:
		var go := age / life
		soft(start + Vector2((rnd(n, 1) - 0.5) * 0.22 * go + 0.03 * sin(age * 5.0 + n), -0.36 * go - 0.02) * cell, cell * size * (0.5 + 1.1 * go), Color(0.42, 0.36, 0.36, 0.34 * sin(PI * minf(go * 1.15, 1.0))))


func _inferno(from: Vector2, to: Vector2, hold: Vector2, cell: float, t: float, clock: float) -> void:
	var unit := cell * 0.168
	var links := spots(from, to, unit * 1.0)
	var last := links.size() - 1
	var bang := 0.15
	for i: int in links.size():
		var age := t - 0.04 - 0.036 * (last - i)
		if age < bang:
			var hot := smoothstep(0.0, bang, age)
			# The lava breathes while the chain rests.
			var glow_now := 0.10 + 0.10 * sin(clock * 3.0 - i * 0.8)
			var shake := Vector2(sin(t * 95.0 + i * 2.1), cos(t * 83.0 + i)) * cell * 0.010 * hot
			soft(links[i], unit * (0.62 + 0.45 * hot), Color(1.0, 0.36, 0.05, glow_now + 0.65 * hot))
			var tone := 1.0 + 0.9 * hot
			piece("i_link%d" % (i % 4), links[i] + shake, unit * (1.0 + 0.16 * hot), 0.0, Vector2.ONE, Color(tone, tone, tone))
			continue
		var out := age - bang
		for k: int in 2:
			_smoke(links[i], i * 3 + k, out - 0.08 - 0.16 * rnd(i * 3 + k, 2), 0.62, cell, 0.06 + 0.06 * rnd(i * 3 + k, 3))
		var flash := 1.0 - smoothstep(0.0, 0.17, out)
		soft(links[i], unit * (0.8 + 1.0 * ease_out(out * 6.0)), Color(1.0, 0.62, 0.14, 0.85 * flash))
		if flash > 0.0:
			piece("i_core", links[i], unit * (1.1 + 0.5 * ease_out(out * 6.0)), 0.0, Vector2.ONE, Color(1.8, 1.8, 1.8, flash))
		var lean := (rnd(i, 5) - 0.5) * 0.9
		_scrap("i_top%d" % (i % 4), links[i], Vector2(lean, -0.95 - 0.45 * rnd(i, 6)), (rnd(i, 7) - 0.5) * 16.0, unit, out, 0.72, cell)
		_scrap("i_low%d" % (i % 4), links[i], Vector2(-lean, -0.20 + 0.25 * rnd(i, 8)), (rnd(i, 9) - 0.5) * 14.0, unit, out, 0.58, cell)
		for k: int in 4:
			_drop(links[i], i * 9 + k, out, 0.46 + 0.22 * rnd(i * 9 + k, 4), cell, 0.95)
	# The lock swells, then goes off like a tiny volcano.
	var lock_unit := cell * 0.185
	var blow := 0.56
	var since := t - blow
	var seat := hold + Vector2(0.0, lock_unit * 0.22)
	var top := hold + Vector2(0.0, -0.78 * lock_unit)
	if since < 0.0:
		var hot := smoothstep(blow - 0.30, blow, t)
		var shake := Vector2(sin(t * 97.0), cos(t * 81.0)) * cell * 0.012 * hot
		var tone := 1.0 + 0.8 * hot
		soft(seat, lock_unit * (1.15 + 0.7 * hot), Color(1.0, 0.36, 0.05, 0.14 + 0.06 * sin(clock * 3.0) + 0.6 * hot))
		piece("i_shackle", top + shake, lock_unit, 0.0, Vector2.ONE, Color(tone, tone, tone))
		piece("i_case", seat + shake, lock_unit * (1.0 + 0.10 * hot), 0.0, Vector2.ONE, Color(tone, tone, tone))
		return
	for k: int in 4:
		_smoke(seat, 60 + k, since - 0.05 - 0.07 * k, 0.75, cell, 0.13)
	_scrap("i_shackle", top, Vector2(0.28, -1.75), 5.0, lock_unit, since, 0.92, cell)
	_scrap("i_left", seat, Vector2(-0.62, -0.62), -5.0, lock_unit, since, 0.80, cell)
	_scrap("i_right", seat, Vector2(0.66, -0.72), 5.5, lock_unit, since, 0.80, cell)
	var flash := 1.0 - smoothstep(0.02, 0.24, since)
	soft(seat, lock_unit * (1.4 + 1.5 * ease_out(since * 5.0)), Color(1.0, 0.60, 0.12, 0.95 * flash))
	piece("i_heart", seat, lock_unit * (1.1 + 0.35 * ease_out(since * 5.0)), since * 2.0, Vector2.ONE, Color(1.9, 1.9, 1.9, flash))
	for k: int in 26:
		_drop(seat, 300 + k, since - 0.010 * (k % 8), 0.55 + 0.30 * rnd(300 + k, 4), cell, 1.45)
