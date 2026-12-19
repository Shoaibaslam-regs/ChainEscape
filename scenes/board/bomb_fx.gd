class_name BombFx
extends Node2D
## The Bomb Arrow's two endings, played where the bomb was:
## DEFUSE: the arrow got out in time. The display turns mint and says OK,
##   the fuse's spark goes out, a mint ring rings out with a few glints,
##   and the bomb lifts away and fades (design state "Defused").
## EXPLODE: time ran out. A white-hot flash, the design's golden blast
##   bursting outward, sparks flying, smoke rolling up and away.
## Frees itself when done.

enum Kind { DEFUSE, EXPLODE }

const DEFUSE_SECONDS := 1.1
const EXPLODE_SECONDS := 1.7
const SPARK_COUNT := 26
const SMOKE_COUNT := 9

var kind: Kind = Kind.DEFUSE
## The arrow's half size (BombArt's unit), and the bomb's tilt-free look.
var half: float = 30.0
var _t: float = 0.0
var _sparks: Array[Dictionary] = []
var _smoke: Array[Dictionary] = []


static func make(p_kind: Kind, at: Vector2, p_half: float) -> BombFx:
	var fx := BombFx.new()
	fx.kind = p_kind
	fx.position = at
	fx.half = p_half
	fx.z_index = 6
	return fx


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var reach := BombArt.radius(half)
	if kind == Kind.EXPLODE:
		for index: int in SPARK_COUNT:
			var angle := rng.randf() * TAU
			_sparks.append({
				"velocity": Vector2.from_angle(angle) * reach * rng.randf_range(5.0, 11.0),
				"life": rng.randf_range(0.5, 0.95),
				"size": reach * rng.randf_range(0.05, 0.11),
				"hot": rng.randf() < 0.5,
			})
		for index: int in SMOKE_COUNT:
			var angle := -PI * 0.5 + rng.randf_range(-1.6, 1.6)
			_smoke.append({
				"velocity": Vector2.from_angle(angle) * reach * rng.randf_range(1.2, 2.6),
				"start": rng.randf_range(0.05, 0.25),
				"size": reach * rng.randf_range(0.9, 1.5),
				"shade": rng.randf_range(0.2, 0.36),
			})
	else:
		for index: int in 6:
			_sparks.append({"angle": TAU * index / 6.0 + rng.randf_range(-0.2, 0.2), "size": reach * rng.randf_range(0.25, 0.4)})


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t >= (EXPLODE_SECONDS if kind == Kind.EXPLODE else DEFUSE_SECONDS):
		queue_free()


func _draw() -> void:
	if kind == Kind.EXPLODE:
		_draw_explosion()
	else:
		_draw_defuse()


func _draw_defuse() -> void:
	var reach := BombArt.radius(half)
	# Hold for a beat showing OK, then lift and fade.
	var leave := clampf((_t - 0.35) / 0.75, 0.0, 1.0)
	var eased := leave * leave
	var lift := Vector2(0.0, -reach * 1.2 * eased)
	var alpha := 1.0 - eased
	var ring := clampf(_t / 0.6, 0.0, 1.0)
	if ring < 1.0:
		var ring_radius := reach * (1.0 + 1.6 * ring)
		draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 48, Color(BombArt.SAFE, 0.8 * (1.0 - ring)), maxf(reach * 0.14 * (1.0 - ring), 1.0), true)
	BombArt.draw(self, lift, half, 0.0, {
		"shell": 0.85 * alpha, "fuse": 0.25 * alpha, "sparks": 0.0, "warning": 0.0,
		"glow": 0.8 * (1.0 - ring) + 0.2 * alpha, "glow_color": BombArt.SAFE,
		"grow": 1.0 + 0.12 * sin(PI * clampf(_t / 0.3, 0.0, 1.0)),
	})
	if alpha > 0.0:
		BombArt.draw_readout(self, lift, half, 0.0, "OK", Color(BombArt.SAFE, alpha), maxf(1.0 - _t * 4.0, 0.0), {"grow": 1.0 + 0.12 * sin(PI * clampf(_t / 0.3, 0.0, 1.0))})
	# Little mint glints popping round it.
	for glint: Dictionary in _sparks:
		var grow := clampf((_t - 0.1) / 0.5, 0.0, 1.0)
		var shine := sin(PI * grow)
		if shine > 0.01:
			var at := Vector2.from_angle(glint["angle"]) * reach * (1.2 + 0.9 * grow) + lift
			Sparkle.draw(self, at, float(glint["size"]) * shine, Color(BombArt.SAFE.lightened(0.4), shine))


func _draw_explosion() -> void:
	var reach := BombArt.radius(half)
	var soft := VaultChest.soft_texture()
	# Smoke first (behind): grey puffs rolling out and up, growing, fading.
	for puff: Dictionary in _smoke:
		var age := _t - float(puff["start"])
		if age <= 0.0:
			continue
		var life := clampf(age / (EXPLODE_SECONDS - float(puff["start"])), 0.0, 1.0)
		var at: Vector2 = puff["velocity"] * age * (1.0 - 0.35 * life) + Vector2(0.0, -reach * 0.8 * life)
		var size := float(puff["size"]) * (0.6 + 1.6 * life)
		var shade := float(puff["shade"])
		var alpha := 0.55 * sin(PI * minf(life * 1.4, 1.0)) * (1.0 - life)
		draw_texture_rect(soft, Rect2(at - Vector2.ONE * size, Vector2.ONE * size * 2.0), false, Color(shade, shade * 0.95, shade * 0.9, alpha))
	# The flash: white-hot, then orange, gone in a moment.
	var flash := clampf(1.0 - _t / 0.35, 0.0, 1.0)
	if flash > 0.0:
		var size := reach * (2.0 + 4.0 * (1.0 - flash))
		draw_texture_rect(soft, Rect2(-Vector2.ONE * size, Vector2.ONE * size * 2.0), false, Color(1.0, 0.75, 0.35, 0.9 * flash))
		draw_texture_rect(soft, Rect2(-Vector2.ONE * size * 0.45, Vector2.ONE * size * 0.9), false, Color(1.0, 1.0, 0.92, flash))
	# The design's golden blast bursting outward.
	var burst := clampf(_t / 0.55, 0.0, 1.0)
	var blast_alpha := clampf(1.0 - (_t - 0.3) / 0.6, 0.0, 1.0)
	if blast_alpha > 0.0:
		var scale := BombArt.unit(half) * BombArt.SIZE * (0.7 + 1.5 * (1.0 - pow(1.0 - burst, 3.0)))
		draw_set_transform(Vector2.ZERO, 0.25 * burst, Vector2.ONE)
		draw_texture_rect(BombArt.EXPLOSION, Rect2(-BombArt.BLAST_CENTER * scale, Vector2.ONE * BombArt.TILE * scale), false, Color(1, 1, 1, blast_alpha))
		draw_set_transform(Vector2.ZERO)
	# Sparks flying out under gravity.
	for spark: Dictionary in _sparks:
		var life := _t / float(spark["life"])
		if life >= 1.0:
			continue
		var velocity: Vector2 = spark["velocity"]
		var at := velocity * _t * (1.0 - 0.4 * life) + Vector2(0.0, reach * 6.0 * _t * _t)
		var tail := at - velocity.normalized() * float(spark["size"]) * 4.0
		var color := Color(1.0, 0.95, 0.7) if spark["hot"] else Color(1.0, 0.55, 0.18)
		draw_line(tail, at, Color(color, 1.0 - life), maxf(float(spark["size"]) * (1.0 - life), 1.0), true)
