class_name TrailFx
extends RefCounted
## The trails a released arrow streams from its tail as it flies off: the
## themes' own (Ruby's embers, Snowflake's frost; the Shop's magma, stardust
## and bubbles) and the Vault's exit
## trails (Sparks, Petals, Lightning), which the player can wear on any
## theme (Profile → Customize → TRAIL). Drawn by ArrowView in play and by
## TrailPreview in Customize.

## The Vault's trails, in chest order.
const VAULT_TRAILS: Array[Dictionary] = [
	{"id": "sparks", "name": "Sparks"},
	{"id": "petals", "name": "Petals"},
	{"id": "lightning", "name": "Lightning"},
]


static func exists(id: String) -> bool:
	for trail: Dictionary in VAULT_TRAILS:
		if trail["id"] == id:
			return true
	return false


static func name_of(id: String) -> String:
	for trail: Dictionary in VAULT_TRAILS:
		if trail["id"] == id:
			return String(trail["name"])
	return ""


## Draws a trail of [param kind] along [param points] (points[0] at the
## arrow's tail, then back along its path), [param length] their total
## length and [param half] the arrow's half size. [param pushes] counts the
## path points ever recorded, so each particle keeps its look as it ages.
static func draw(canvas: CanvasItem, kind: String, points: Array[Vector2], length: float, half: float, time: float, pushes: int) -> void:
	# A soft streak: round glows every few pixels, shrinking and fading
	# toward the end, a bright thin core, and the trail's particles.
	var step := maxf(half * 0.12, 1.5)
	var walked := 0.0
	for index: int in range(1, points.size()):
		var a := points[index - 1]
		var b := points[index]
		var segment := a.distance_to(b)
		var t := 0.0
		while t < segment:
			_stamp(canvas, kind, a.lerp(b, t / segment), half, 1.0 - (walked + t) / length)
			t += step
		walked += segment
		# Particles shed along the way, drifting off the streak.
		var fade := 1.0 - walked / length
		var drift := Vector2(0, sin(index * 2.3 + time * 6.0) * half * 0.3 * (1.0 - fade))
		_particle(canvas, kind, b, drift, half, fade, index, pushes - index, time)
	if kind == "lightning":
		_bolt(canvas, points, half, time)


static func _stamp(canvas: CanvasItem, kind: String, at: Vector2, half: float, fade: float) -> void:
	match kind:
		"ember":
			Stamp.draw_disc(canvas, at, half * 0.22 * fade + 0.6, Color(1.0, 0.22, 0.12, 0.22 * fade))
			Stamp.draw_disc(canvas, at, half * 0.07 * fade + 0.4, Color(1.0, 0.75, 0.4, 0.7 * fade))
		"frost":
			Stamp.draw_disc(canvas, at, half * 0.2 * fade + 0.6, Color(0.55, 0.85, 1.0, 0.2 * fade))
			Stamp.draw_disc(canvas, at, half * 0.06 * fade + 0.4, Color(1, 1, 1, 0.75 * fade))
		"magma":
			Stamp.draw_disc(canvas, at, half * 0.3 * fade + 0.6, Color(1.0, 0.36, 0.08, 0.3 * fade))
			Stamp.draw_disc(canvas, at, half * 0.1 * fade + 0.5, Color(1.0, 0.82, 0.4, 0.9 * fade))
		"stardust":
			Stamp.draw_disc(canvas, at, half * 0.24 * fade + 0.6, Color(0.5, 0.62, 1.0, 0.2 * fade))
			Stamp.draw_disc(canvas, at, half * 0.05 * fade + 0.4, Color(0.92, 0.95, 1.0, 0.8 * fade))
		"bubbles":
			Stamp.draw_disc(canvas, at, half * 0.24 * fade + 0.6, Color(0.3, 0.85, 0.78, 0.2 * fade))
		"sparks":
			Stamp.draw_disc(canvas, at, half * 0.3 * fade + 0.6, Color(1.0, 0.5, 0.08, 0.3 * fade))
			Stamp.draw_disc(canvas, at, half * 0.09 * fade + 0.5, Color(1.0, 0.95, 0.65, fade))
		"petals":
			Stamp.draw_disc(canvas, at, half * 0.26 * fade + 0.6, Color(1.0, 0.45, 0.68, 0.24 * fade))
			Stamp.draw_disc(canvas, at, half * 0.07 * fade + 0.5, Color(1.0, 0.85, 0.92, 0.8 * fade))
		"lightning":
			Stamp.draw_disc(canvas, at, half * 0.34 * fade + 0.6, Color(0.4, 0.55, 1.0, 0.26 * fade))


## One particle at path point [param at] ([param seed] stays the same for
## that point as it ages).
static func _particle(canvas: CanvasItem, kind: String, at: Vector2, drift: Vector2, half: float, fade: float, index: int, seed: int, time: float) -> void:
	match kind:
		"ember":
			Stamp.draw_disc(canvas, at + drift, half * 0.06 * fade + 0.5, Color(1.0, 0.55 + 0.35 * fade, 0.2, 0.95 * fade))
		"frost":
			if index % 2 == 0:
				Sparkle.draw(canvas, at + drift, half * 0.32 * fade, Color(0.88, 0.97, 1.0, fade))
		"magma":
			# Embers drift up off the streak and cool from gold to red.
			for ember: int in 2:
				var rise := (1.0 - fade) * half * (0.7 + 0.6 * _rand(seed, ember))
				var sway := (_rand(seed, ember + 4) - 0.5) * half * 0.9
				Stamp.draw_disc(canvas, at + drift + Vector2(-rise * 0.3, sway * (1.2 - fade)), half * 0.075 * fade + 0.5, Color(1.0, 0.3 + 0.5 * fade, 0.12, 0.95 * fade))
		"stardust":
			var twinkle := 0.6 + 0.4 * sin(time * 14.0 + seed * 2.1)
			Sparkle.draw(canvas, at + drift, half * (0.2 + 0.22 * _rand(seed, 1)) * fade, Color(0.86, 0.92, 1.0, fade * twinkle))
		"bubbles":
			var float_off := (_rand(seed, 2) - 0.5) * half * 1.1 * (1.2 - fade)
			draw_bubble(canvas, at + drift + Vector2(0, float_off), half * (0.07 + 0.1 * _rand(seed, 3)), fade)
		"sparks":
			# Hot sparks thrown out sideways, falling away and flickering.
			var age := 1.0 - fade
			for spark: int in 3:
				var angle := (_rand(seed, spark) - 0.5) * 2.6 + (PI * 0.5 if spark == 0 else -PI * 0.5)
				var direction := Vector2.from_angle(angle)
				var point := at + direction * half * 1.3 * age + Vector2(-half * 0.3 * age, half * 0.5 * age * age)
				var streak := half * (0.18 + 0.25 * _rand(seed, spark + 5)) * (0.5 + fade)
				var flicker := 0.65 + 0.35 * sin(time * 40.0 + seed * 1.7 + spark)
				var color := Color(1.0, 0.75 + 0.25 * fade, 0.3 + 0.5 * fade, fade * flicker)
				canvas.draw_line(point, point - direction * streak, color, maxf(half * 0.07 * (0.5 + fade), 1.4), true)
				Stamp.draw_disc(canvas, point, half * 0.11, Color(1.0, 0.6, 0.15, 0.35 * fade * flicker))
				Stamp.draw_disc(canvas, point, half * 0.05 + 0.6, Color(1.0, 0.98, 0.85, fade * flicker))
		"petals":
			# Blossom petals drifting off to either side, turning as they go.
			var age := 1.0 - fade
			var side := 1.0 if seed % 2 == 0 else -1.0
			var point := at + Vector2(-half * 0.2 * age, side * half * (0.2 + 0.7 * age) + sin(time * 3.0 + seed) * half * 0.12 * age)
			var spin := _rand(seed, 1) * TAU + time * (1.5 + _rand(seed, 2) * 2.0) * side
			var petal_size := half * (0.2 + 0.1 * _rand(seed, 4))
			var light := _rand(seed, 6) < 0.35
			var color := Color(1.0, 0.82, 0.9) if light else Color(1.0, 0.48, 0.68)
			_draw_petal(canvas, point, petal_size, spin, Color(color, minf(fade * 2.0, 1.0)))
		"lightning":
			# Little crackles of charge leaping off the bolt.
			if _rand(seed, int(time * 20.0)) < 0.3:
				var point := at + drift + Vector2(0, (_rand(seed, 9) - 0.5) * half * 0.7)
				Sparkle.draw(canvas, point, half * 0.22 * fade, Color(0.8, 0.88, 1.0, fade))


## A petal: a rounded teardrop with a soft crease.
## A small clear bubble with a lit edge and a highlight.
static func draw_bubble(canvas: CanvasItem, center: Vector2, radius: float, alpha: float) -> void:
	if radius <= 0.5 or alpha <= 0.0:
		return
	canvas.draw_circle(center, radius, Color(0.56, 0.95, 0.9, 0.22 * alpha), true, -1.0, true)
	canvas.draw_arc(center, radius, 0.0, TAU, 20, Color(0.82, 1.0, 0.97, 0.9 * alpha), maxf(radius * 0.18, 1.0), true)
	canvas.draw_circle(center + Vector2(-0.35, -0.35) * radius, radius * 0.22, Color(1, 1, 1, 0.9 * alpha), true, -1.0, true)


static func _draw_petal(canvas: CanvasItem, center: Vector2, size: float, angle: float, color: Color) -> void:
	var outline := PackedVector2Array()
	for step: int in 10:
		var t := TAU * step / 10.0
		# Wide at the tip, narrow at the stem.
		var width := 0.55 * (0.7 + 0.3 * cos(t))
		outline.append(center + Vector2(cos(t) * size, sin(t) * size * width).rotated(angle))
	canvas.draw_colored_polygon(outline, color)
	canvas.draw_line(center - Vector2(size * 0.7, 0).rotated(angle), center + Vector2(size * 0.4, 0).rotated(angle), Color(color.darkened(0.25), color.a * 0.6), maxf(size * 0.12, 1.0), true)


## Lightning: a jagged bolt along the path, re-struck many times a second,
## with forks, over the soft blue glow.
static func _bolt(canvas: CanvasItem, points: Array[Vector2], half: float, time: float) -> void:
	var strike := int(time * 22.0)
	var zigzag := PackedVector2Array()
	var piece := maxf(half * 0.32, 3.0)
	var count := 0
	for index: int in range(1, points.size()):
		var a := points[index - 1]
		var b := points[index]
		var segment := a.distance_to(b)
		if segment <= 0.0:
			continue
		var across := (b - a).normalized().orthogonal()
		var t := 0.0
		while t < segment:
			var jitter := (_rand(count, strike) - 0.5) * half * 0.6 if count > 0 else 0.0
			zigzag.append(a.lerp(b, t / segment) + across * jitter)
			count += 1
			t += piece
	if zigzag.size() < 2:
		return
	zigzag.append(points[points.size() - 1])
	var total := zigzag.size()
	for index: int in range(1, total):
		var fade := 1.0 - float(index) / total
		var a := zigzag[index - 1]
		var b := zigzag[index]
		canvas.draw_line(a, b, Color(0.4, 0.55, 1.0, 0.55 * fade), half * 0.3 * fade + 1.2, true)
		canvas.draw_line(a, b, Color(0.95, 0.97, 1.0, fade), half * 0.1 * fade + 1.0, true)
		# Forks branching off.
		if index % 3 == 0 and _rand(index, strike + 40) < 0.6:
			var direction := (b - a).normalized().rotated((0.6 + 0.4 * _rand(index, strike + 41)) * (1.0 if _rand(index, strike + 42) < 0.5 else -1.0))
			var tip := b + direction * half * 0.45 * fade
			var bend := b.lerp(tip, 0.5) + direction.orthogonal() * half * 0.08
			canvas.draw_polyline(PackedVector2Array([b, bend, tip]), Color(0.8, 0.87, 1.0, fade), half * 0.06 * fade + 0.8, true)
	Stamp.draw_disc(canvas, zigzag[0], half * 0.16, Color(0.85, 0.9, 1.0, 0.7))


## A steady pseudo-random 0..1 for [param a], [param b].
static func _rand(a: int, b: int) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)
