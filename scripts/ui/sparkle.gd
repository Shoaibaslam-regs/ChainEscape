class_name Sparkle
extends RefCounted
## A real-looking glint of light (not a "+"): a soft halo, a bright core, a
## long horizontal ray and a shorter vertical one that taper to nothing at
## their tips, and faint diagonal flares. Cheap: stamps and a few polygons.


## Draws a glint at [param at], [param reach] pixels from core to the long
## ray's tips, in [param color] (alpha = brightness).
static func draw(item: CanvasItem, at: Vector2, reach: float, color: Color) -> void:
	if reach <= 0.5 or color.a <= 0.01:
		return
	var bright := color.lerp(Color.WHITE, 0.55)
	Stamp.draw_disc(item, at, reach * 0.6, Color(color, color.a * 0.22))
	Stamp.draw_disc(item, at, reach * 0.24, Color(bright, color.a * 0.55))
	_ray(item, at, Vector2.RIGHT, reach, reach * 0.085, Color(bright, color.a))
	_ray(item, at, Vector2.DOWN, reach * 0.72, reach * 0.075, Color(bright, color.a))
	_ray(item, at, Vector2(0.7071, 0.7071), reach * 0.34, reach * 0.045, Color(bright, color.a * 0.5))
	_ray(item, at, Vector2(0.7071, -0.7071), reach * 0.34, reach * 0.045, Color(bright, color.a * 0.5))
	Stamp.draw_disc(item, at, maxf(reach * 0.07, 0.8), Color(1, 1, 1, color.a))


## A ray through [param at] along [param direction]: widest at the centre,
## fading and narrowing to its two tips.
static func _ray(item: CanvasItem, at: Vector2, direction: Vector2, length: float, width: float, color: Color) -> void:
	var across := direction.orthogonal() * maxf(width, 0.6)
	var clear := Color(color, 0.0)
	item.draw_polygon(
		PackedVector2Array([at + direction * length, at + across, at - direction * length, at - across]),
		PackedColorArray([clear, color, clear, color]))
