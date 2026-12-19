class_name FireFx
extends Node2D
## Burning Arrows' passing effects on the board, from the Figma page's VFX
## parts (see FireArt):
##   TRAVEL      fire leaves a burning arrow for its next link: a flame
##               ("Fire spread") and embers fly an arc to it ("Fire
##               spreading");
##   IGNITE      the arrow catches: a burst of flames and sparks ("Arrow
##               catching fire" / "Fire ignition");
##   EXTINGUISH  a burning arrow got out: its fire goes out in a puff of
##               smoke and a few last embers ("Fire extinguishing").
## Each frees itself when done. Positions are in the board's coordinates.

enum Kind { TRAVEL, IGNITE, EXTINGUISH }

const IGNITE_SECONDS := 0.6
const EXTINGUISH_SECONDS := 0.9
## The travelling flame's arc height, in cells.
const ARC_CELLS := 0.45

var kind: Kind = Kind.TRAVEL
var from_point: Vector2
var to_point: Vector2
var half: float = 20.0
var seconds: float = 1.0
## Id of the burning arrow it set off from (TRAVEL), so it can be called off.
var from_id: int = -1
## Id of the arrow it flies to (TRAVEL).
var to_id: int = -1
var _time: float = 0.0
var _fading: float = -1.0


static func make(p_kind: Kind, from: Vector2, to: Vector2, p_half: float, p_seconds: float = 0.0) -> FireFx:
	var fx := FireFx.new()
	fx.kind = p_kind
	fx.from_point = from
	fx.to_point = to
	fx.half = p_half
	match p_kind:
		Kind.TRAVEL:
			fx.seconds = maxf(p_seconds, 0.15)
		Kind.IGNITE:
			fx.seconds = IGNITE_SECONDS
		Kind.EXTINGUISH:
			fx.seconds = EXTINGUISH_SECONDS
	return fx


## Calls a travelling flame off (its arrow got out first): it fades fast.
func fizzle() -> void:
	if _fading < 0.0:
		_fading = 0.0


func _process(delta: float) -> void:
	_time += delta
	if _fading >= 0.0:
		_fading += delta
		if _fading >= 0.25:
			queue_free()
	elif _time >= seconds:
		queue_free()
	queue_redraw()


## Fading out (called off) or already gone.
func is_done() -> bool:
	return _fading >= 0.0 or is_queued_for_deletion()


func get_progress() -> float:
	return clampf(_time / seconds, 0.0, 1.0)


func _draw() -> void:
	var t := get_progress()
	var u := FireArt.unit(half)
	var fade := 1.0 - clampf(_fading / 0.25, 0.0, 1.0) if _fading >= 0.0 else 1.0
	match kind:
		Kind.TRAVEL:
			_draw_travel(t, u, fade)
		Kind.IGNITE:
			_draw_ignite(t, u)
		Kind.EXTINGUISH:
			_draw_extinguish(t, u)


func _arc_point(t: float) -> Vector2:
	var lift := Vector2(0.0, -ARC_CELLS * half * 2.4 * sin(PI * t))
	return from_point.lerp(to_point, t) + lift


func _draw_travel(t: float, u: float, fade: float) -> void:
	var eased := t * t * (3.0 - 2.0 * t)
	var at := _arc_point(eased)
	var soft := VaultChest.soft_texture()
	# A fading trail of embers behind the flame.
	for index: int in 6:
		var back := clampf(eased - 0.06 * (index + 1), 0.0, 1.0)
		var point := _arc_point(back)
		var r := half * (0.13 - 0.016 * index)
		draw_texture_rect(soft, Rect2(point - Vector2.ONE * r * 2.0, Vector2.ONE * r * 4.0), false, Color(FireArt.GLOW_COLOR, 0.5 * fade * (1.0 - index / 6.0)))
		draw_circle(point, maxf(r * 0.35, 1.0), Color(1.0, 0.85, 0.45, 0.9 * fade * (1.0 - index / 6.0)))
	var reach := half * 0.7
	draw_texture_rect(soft, Rect2(at - Vector2.ONE * reach, Vector2.ONE * reach * 2.0), false, Color(FireArt.GLOW_COLOR, 0.55 * fade))
	# The design's "Fire spread" flame (its centre in the tile is 219, 140),
	# leaning into the way it flies.
	var heading := (to_point - from_point).angle() * 0.25
	var size := 1.15 + 0.1 * sin(_time * 18.0)
	draw_set_transform(at, heading, Vector2.ONE * size)
	draw_texture_rect(FireArt.SPREAD, Rect2(-Vector2(219.0, 140.0) * u, Vector2.ONE * FireArt.TILE * u), false, Color(1, 1, 1, fade))
	draw_set_transform(Vector2.ZERO)


func _draw_ignite(t: float, u: float) -> void:
	var soft := VaultChest.soft_texture()
	var flash := 1.0 - t
	var reach := half * (0.6 + 1.1 * t)
	draw_texture_rect(soft, Rect2(to_point - Vector2.ONE * reach, Vector2.ONE * reach * 2.0), false, Color(1.0, 0.7, 0.3, 0.75 * flash))
	# The design's flames burst up, then settle into the arrow's own.
	var size := 0.6 + 0.7 * sin(PI * minf(t * 1.3, 1.0))
	draw_set_transform(to_point, 0.0, Vector2(size, size * 1.15))
	draw_texture_rect(FireArt.FLAMES, Rect2(-FireArt.CENTER * u, Vector2.ONE * FireArt.TILE * u), false, Color(1, 1, 1, flash))
	draw_set_transform(Vector2.ZERO)
	# A ring of sparks thrown out.
	for index: int in 10:
		var angle := TAU * index / 10.0 + 0.3
		var distance := half * (0.3 + 1.1 * t)
		var point := to_point + Vector2.from_angle(angle) * distance + Vector2(0.0, -half * 0.3 * t)
		draw_circle(point, maxf(half * 0.05 * flash, 0.8), Color(1.0, 0.82 if index % 2 == 0 else 0.6, 0.35, flash))


func _draw_extinguish(t: float, u: float) -> void:
	var fade := 1.0 - t
	# The flames shrink away into the cell...
	var size := maxf(0.9 * (1.0 - t * 1.6), 0.0)
	if size > 0.0:
		draw_set_transform(to_point, 0.0, Vector2(size, size))
		draw_texture_rect(FireArt.FLAMES, Rect2(-FireArt.CENTER * u, Vector2.ONE * FireArt.TILE * u), false, Color(1, 1, 1, fade))
		draw_set_transform(Vector2.ZERO)
	# ...the design's smoke wisps rise and spread (darkened so they show)...
	var rise := Vector2(0.0, -half * 1.2 * t)
	var grow := 1.3 + 0.9 * t
	draw_set_transform(to_point + rise, 0.0, Vector2.ONE * grow)
	var smoke_tint := Color(0.55, 0.5, 0.55, 0.9 * sin(PI * minf(t * 1.2, 1.0)))
	for offset: Vector2 in [Vector2(-8.0, 30.0), Vector2(16.0, 36.0)]:
		draw_texture_rect(FireArt.SMOKE, Rect2((-Vector2(78.0, 45.0) + offset) * u, Vector2.ONE * FireArt.TILE * u), false, smoke_tint)
	draw_set_transform(Vector2.ZERO)
	# ...and a few last embers drift up and die.
	for index: int in 5:
		var x := (index - 2) * half * 0.22
		var point := to_point + Vector2(x + sin(t * 6.0 + index) * half * 0.08, -half * (0.2 + 0.9 * t) * (0.6 + 0.1 * index))
		draw_circle(point, maxf(half * 0.04 * fade, 0.7), Color(1.0, 0.75, 0.35, fade))
