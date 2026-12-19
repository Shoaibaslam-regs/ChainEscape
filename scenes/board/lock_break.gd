class_name LockBreak
extends Node2D
## A Vault lock break effect (VaultTrack KIND_BREAK prize): how a padlock
## breaks when its arrow is freed, worn on every theme. BoardView spawns one
## over the padlock (the arrow then skips its own opening animation); it
## frees itself when done. With [member loop] on it repeats forever with a
## pause showing the closed padlock (the Settings card previews).
##
## paint() is stateless (the particles come from a fixed seed), so the same
## picture can be drawn anywhere (the Vault icon draws one frame of it).

const NONE := ""
## Previews only: the padlock's usual opening (it swells and fades).
const DEFAULT := "default"
## A premium chain skin's lock breaking its own way (PremiumBreak draws it).
const OWN := "own"
## id: [name, seconds].
const STYLES: Dictionary[String, Array] = {
	"smoke_puff": ["Smoke Puff", 1.0],
	"sparkle_dust": ["Sparkle Dust", 0.85],
	"glass_shatter": ["Glass Shatter", 0.75],
	"ember_burst": ["Ember Burst", 0.7],
	"coin_burst": ["Gold Coin Burst", 0.95],
	"firework": ["Firework", 1.0],
}
## Smoke Puff's frames, in order across the sheet.
const SMOKE := preload("res://assets/lock_breaks/smoke_puff.png")
const SMOKE_FRAMES := 32
const SMOKE_COLUMNS := 8
const SMOKE_CELL := 176.0
## Preview loop: the closed padlock shows this long before each break.
const LOOP_REST := 0.7

var style: String = NONE
var cell_size: float = 64.0
## The padlock's metals (ArrowTheme padlock_of / chain_of; [] = classic).
var body_metal := PackedColorArray()
var shackle_metal := PackedColorArray()
## Seconds before the break starts (BoardView matches the unlock delay).
var delay: float = 0.0
var loop: bool = false
var particle_seed: int = 7
## Particles this many times the padlock's scale (bigger on a board).
var spread: float = 1.0
var _time: float = 0.0


static func exists(id: String) -> bool:
	return STYLES.has(id)


static func name_of(id: String) -> String:
	return String(STYLES[id][0]) if STYLES.has(id) else "Theme default"


## Seconds the break takes ("default", the usual opening, in previews).
static func duration_of(id: String) -> float:
	if id == DEFAULT:
		return 0.4
	return float(STYLES[id][1]) if STYLES.has(id) else 0.0


func _length() -> float:
	if style == OWN:
		return PremiumChain.lock_seconds(ChainSkin.style_of(shackle_metal))
	return duration_of(style)


func _process(delta: float) -> void:
	if loop and not is_visible_in_tree():
		return
	_time += delta
	var length := _length()
	if loop:
		_time = fmod(_time, LOOP_REST + length + 0.25)
	elif _time > delay + length:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var length := maxf(_length(), 0.01)
	var unit := cell_size * 0.01
	if loop:
		var t := (_time - LOOP_REST) / length
		if t < 0.0:
			Stamp.draw_badge(self, Stamp.padlock_badge(body_metal, shackle_metal), Vector2.ZERO, unit, 1.0)
		elif t <= 1.0:
			paint(self, Vector2.ZERO, t, style, unit, body_metal, shackle_metal, particle_seed, spread)
		return
	var t := (_time - delay) / length
	if t < 0.0:
		# Waiting for the unlock delay: the padlock is still whole.
		Stamp.draw_badge(self, Stamp.padlock_badge(body_metal, shackle_metal), Vector2.ZERO, unit, 1.0)
	elif t <= 1.0:
		paint(self, Vector2.ZERO, t, style, unit, body_metal, shackle_metal, particle_seed, spread)


## Draws [param style] at [param t] (0..1) round [param center];
## [param unit] is 1% of a cell (the padlock badge is 17 units in radius);
## [param spread] scales the particles only.
static func paint(canvas: CanvasItem, center: Vector2, t: float, id: String, unit: float, body: PackedColorArray = PackedColorArray(), shackle: PackedColorArray = PackedColorArray(), seed: int = 7, spread: float = 1.0) -> void:
	if body.size() < 4:
		body = Stamp.DEFAULT_PADLOCK
	# Particles: [param spread] times the padlock's scale (wider on a board).
	var p := unit * spread
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := 1.0 - pow(1.0 - t, 3.0)
	# On the light board pale effects would vanish: deeper colours there.
	var light := Palette.is_light
	match id:
		OWN:
			var premium := ChainSkin.style_of(shackle)
			PremiumChain.draw_lock(canvas, premium, center, unit * 100.0, t * PremiumChain.lock_seconds(premium))
		"smoke_puff":
			# The padlock is squeezed, a gold flash bursts inside it, and
			# thick smoke billows out, opens round the freed arrow and
			# thins to wisps with a few gold glints in it (real smoke,
			# baked by art_sources/lock_breaks).
			if t < 0.07:
				Stamp.draw_badge(canvas, Stamp.padlock_badge(body, shackle), center, unit * (1.0 - 0.14 * t / 0.07), 1.0)
			elif t < 0.24:
				var k := (t - 0.07) / 0.17
				Stamp.draw_badge(canvas, Stamp.padlock_badge(body, shackle), center, unit * (0.86 + 0.3 * k), 1.0 - k)
			if t > 0.04 and t < 0.3:
				var flash := (t - 0.04) / 0.26
				var glow := p * 34.0 * (0.6 + flash * 0.6)
				canvas.draw_texture_rect(ArrowView._halo(), Rect2(center - Vector2.ONE * glow, Vector2.ONE * glow * 2.0), false, Color(Palette.GOLD_LIGHT, 0.8 * (1.0 - flash)))
			if t > 0.05:
				var frame := mini(int((t - 0.05) / 0.95 * SMOKE_FRAMES), SMOKE_FRAMES - 1)
				var from := Vector2(frame % SMOKE_COLUMNS, frame / SMOKE_COLUMNS) * SMOKE_CELL
				# On the light board the white smoke is toned down to show.
				var tint := Color.WHITE.lerp(Color(0.83, 0.82, 0.87), smoothstep(0.08, 0.3, t)) if light else Color.WHITE
				var half := p * 35.0
				# Each lock's smoke is turned a little differently.
				canvas.draw_set_transform(center, rng.randf_range(-0.35, 0.35))
				canvas.draw_texture_rect_region(SMOKE, Rect2(-half, -half, half * 2.0, half * 2.0), Rect2(from, Vector2.ONE * SMOKE_CELL), tint)
				canvas.draw_set_transform(Vector2.ZERO)
			for index: int in 8:
				var angle := rng.randf() * TAU
				var reach := p * rng.randf_range(12.0, 27.0) * out
				var at := center + Vector2.from_angle(angle) * reach - Vector2(0, p * 9.0 * t)
				var born := rng.randf_range(0.12, 0.4)
				var life := clampf((t - born) / 0.45, 0.0, 1.0)
				_sparkle(canvas, at, p * rng.randf_range(3.0, 5.0) * sin(PI * life), Palette.GOLD if light else Palette.GOLD_LIGHT, sin(PI * life))
		"sparkle_dust":
			# The padlock shrinks away into golden dust that twinkles as it
			# drifts out and settles.
			_shrinking_lock(canvas, center, t, unit, body, shackle, 0.4)
			for index: int in 28:
				var angle := rng.randf() * TAU
				var reach := p * rng.randf_range(6.0, 30.0) * out
				var at := center + Vector2.from_angle(angle) * reach + Vector2(0, p * 10.0 * t * t)
				var twinkle := 0.6 + 0.4 * sin(t * 18.0 + index)
				var size := p * rng.randf_range(3.0, 6.0) * (1.0 - t * 0.8) * twinkle
				var dust := Palette.GOLD if light else (Color.WHITE if index % 3 == 0 else Palette.GOLD_LIGHT)
				_sparkle(canvas, at, size, dust, 1.0 - t * t)
		"glass_shatter":
			# A white flash, then the padlock bursts into spinning shards
			# that fly out and fall.
			if t < 0.35:
				var flash := t / 0.35
				canvas.draw_arc(center, p * 17.0 * (1.0 + flash * 0.8), 0.0, TAU, 32, Color(1, 1, 1, 0.8 * (1.0 - flash)), p * 2.5 * (1.0 - flash) + 0.5, true)
			for index: int in 12:
				var angle := TAU * index / 12.0 + rng.randf_range(-0.2, 0.2)
				var speed := p * rng.randf_range(16.0, 30.0)
				var at := center + Vector2.from_angle(angle) * (p * 8.0 + speed * out) + Vector2(0, p * 40.0 * t * t)
				var spin := rng.randf_range(-6.0, 6.0) * t + angle
				var size := p * rng.randf_range(4.0, 7.0)
				var color := body[0] if index % 2 == 0 else Palette.OBSIDIAN.lightened(0.15)
				var shard := PackedVector2Array([Vector2(size, 0), Vector2(-size * 0.6, size * 0.55), Vector2(-size * 0.4, -size * 0.7)])
				var placed := PackedVector2Array()
				for point: Vector2 in shard:
					placed.append(at + point.rotated(spin))
				var alpha := 1.0 - t * t
				canvas.draw_colored_polygon(placed, Color(color, alpha))
				placed.append(placed[0])
				canvas.draw_polyline(placed, Color(1, 1, 1, 0.75 * alpha), maxf(p * 0.7, 1.0), true)
		"ember_burst":
			# A hot orange glow; the padlock melts away under streaking
			# embers.
			_fading_lock(canvas, center, t, unit, body, shackle, 0.3)
			if t < 0.4:
				Stamp.draw_disc(canvas, center, p * 18.0 * (0.6 + t), Color(1.0, 0.6, 0.2, 0.4 * (1.0 - t / 0.4)))
			for index: int in 16:
				var direction := Vector2.from_angle(rng.randf() * TAU)
				var reach := p * rng.randf_range(16.0, 34.0)
				var head := center + direction * reach * out + Vector2(0, p * 8.0 * t * t)
				var tail := center + direction * reach * maxf(out - 0.35, 0.0)
				var hot := Color(1.0, 0.85, 0.4).lerp(Color(0.95, 0.3, 0.1), t)
				if light:
					hot = Color(0.95, 0.5, 0.1).lerp(Color(0.8, 0.2, 0.05), t)
				canvas.draw_line(tail, head, Color(hot, 1.0 - t), p * 1.6 * (1.0 - t) + 0.5, true)
				Stamp.draw_disc(canvas, head, p * 1.6 * (1.0 - t), Color(hot.lightened(0.4), 1.0 - t))
		"coin_burst":
			# A gold flash; the padlock bursts into spinning gold coins that
			# leap up and tumble down.
			_fading_lock(canvas, center, t, unit, body, shackle, 0.2)
			if t < 0.3:
				Stamp.draw_disc(canvas, center, p * 22.0 * (0.6 + t), Color(Palette.GOLD_LIGHT, 0.6 * (1.0 - t / 0.3)))
			for index: int in 10:
				var angle := -PI * 0.5 + rng.randf_range(-1.2, 1.2)
				var speed := p * rng.randf_range(40.0, 62.0)
				var velocity := Vector2.from_angle(angle) * speed
				var at := center + velocity * t + Vector2(0, p * 95.0 * t * t)
				var turn := absf(cos(t * rng.randf_range(10.0, 16.0) + index))
				var radius := p * 5.0
				var alpha := 1.0 if t < 0.75 else (1.0 - t) / 0.25
				_coin(canvas, at, radius, turn, alpha)
			for index: int in 6:
				_sparkle(canvas, center + Vector2.from_angle(rng.randf() * TAU) * p * 26.0 * out, p * 3.0 * (1.0 - t), Color.WHITE, 1.0 - t)
		"firework":
			# A bright pop, then rays of gold, coral and teal sparks open
			# into a ring and twinkle out.
			_fading_lock(canvas, center, t, unit, body, shackle, 0.15)
			if t < 0.25:
				Stamp.draw_disc(canvas, center, p * 16.0 * (0.5 + t * 2.0), Color(Palette.GOLD_LIGHT if light else Color.WHITE, 0.8 * (1.0 - t / 0.25)))
			var colors: Array[Color] = [Palette.GOLD_LIGHT, Color("FF8A7A"), Color("6FE3D2")]
			if light:
				colors = [Palette.GOLD, Color("E8695C"), Color("1FA595")]
			for index: int in 20:
				var direction := Vector2.from_angle(TAU * index / 20.0)
				var reach := p * (30.0 if index % 2 == 0 else 22.0)
				var head := center + direction * reach * out + Vector2(0, p * 6.0 * t * t)
				var tail := center + direction * reach * maxf(out - 0.3, 0.0)
				var color := colors[index % 3]
				var fade := 1.0 - t
				canvas.draw_line(tail, head, Color(color, 0.8 * fade), p * 1.4 + 0.5, true)
				var twinkle := 1.0 if t < 0.6 else 0.5 + 0.5 * sin(t * 40.0 + index * 1.7)
				Stamp.draw_disc(canvas, head, p * 2.0 * fade * twinkle, Color(color, fade))
		DEFAULT:
			_fading_lock(canvas, center, t, unit, body, shackle, 1.0)


## The padlock swelling and fading out over the first [param part] of t.
static func _fading_lock(canvas: CanvasItem, center: Vector2, t: float, unit: float, body: PackedColorArray, shackle: PackedColorArray, part: float) -> void:
	if t >= part:
		return
	var k := t / part
	Stamp.draw_badge(canvas, Stamp.padlock_badge(body, shackle), center, unit * (1.0 + 0.3 * k), 1.0 - k)


## The padlock shrinking to nothing over the first [param part] of t.
static func _shrinking_lock(canvas: CanvasItem, center: Vector2, t: float, unit: float, body: PackedColorArray, shackle: PackedColorArray, part: float) -> void:
	if t >= part:
		return
	var k := t / part
	Stamp.draw_badge(canvas, Stamp.padlock_badge(body, shackle), center, unit * (1.0 - 0.8 * k), 1.0 - k * k)


## A four-point sparkle.
static func _sparkle(canvas: CanvasItem, at: Vector2, size: float, color: Color, alpha: float) -> void:
	if size <= 0.0 or alpha <= 0.0:
		return
	var disc := Stamp.disc()
	for stretch: Vector2 in [Vector2(1.0, 0.18), Vector2(0.18, 1.0)]:
		var half := stretch * size
		canvas.draw_texture_rect(disc, Rect2(at - half, half * 2.0), false, Color(color, alpha))
	Stamp.draw_disc(canvas, at, size * 0.3, Color(1, 1, 1, alpha))


## A gold coin turning ([param turn] 1 = face on, 0 = edge on).
static func _coin(canvas: CanvasItem, at: Vector2, radius: float, turn: float, alpha: float) -> void:
	var disc := Stamp.disc()
	var width := maxf(turn, 0.18)
	for layer: Array in [[1.0, Palette.GOLD_DARK], [0.8, Palette.GOLD], [0.45, Palette.GOLD_LIGHT]]:
		var half := Vector2(radius * width, radius) * float(layer[0])
		canvas.draw_texture_rect(disc, Rect2(at - half, half * 2.0), false, Color(layer[1] as Color, alpha))
