class_name TrailPreview
extends Control
## A gold arrow flying across, again and again, streaming an exit trail
## (TrailFx), so a trail can be seen before it is worn (Settings → TRAIL).

## The trail (a TrailFx kind; "" = none).
var kind: String = "":
	set(value):
		kind = value
		queue_redraw()
## Seconds into the loop (advances by itself while visible).
var time: float = 0.0:
	set(value):
		time = value
		queue_redraw()
## Fly straight across (for wide, short cards) instead of climbing.
var level: bool = false:
	set(value):
		level = value
		queue_redraw()
## Each pass: the flight, then a short pause.
const FLIGHT := 0.95
const PERIOD := 1.5
## Path points recorded per second (as in play, one per frame).
const RATE := 60.0
const POINTS := 13


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if is_visible_in_tree():
		time += delta


func _draw() -> void:
	var half := clampf(size.y * (0.3 if level else 0.2), 10.0, 58.0)
	var start := Vector2(-half * 2.0, size.y * (0.5 if level else 0.64))
	var finish := Vector2(size.x + half * 2.0, size.y * (0.5 if level else 0.36))
	if level:
		# A faint dotted flight line, so the card is never blank between passes.
		var dots := int(size.x / 14.0)
		for index: int in dots:
			draw_circle(Vector2((index + 0.5) * size.x / dots, size.y * 0.5), 1.6, Color(Palette.GOLD, 0.18))
	var pass_time := fposmod(time, PERIOD)
	if pass_time > FLIGHT + 0.25:
		return
	var direction := (finish - start).normalized()
	var at := func(t: float) -> Vector2: return start.lerp(finish, clampf(t / FLIGHT, 0.0, 1.0))
	var head: Vector2 = at.call(pass_time)
	var tail := head - direction * half * 0.6
	if not kind.is_empty():
		var points: Array[Vector2] = [tail]
		var length := 0.0
		for step: int in range(1, POINTS):
			var then := pass_time - step / RATE
			if then < 0.0:
				break
			var point: Vector2 = at.call(then) - direction * half * 0.6
			length += points[points.size() - 1].distance_to(point)
			points.append(point)
		if length >= 1.0:
			TrailFx.draw(self, kind, points, length, half, time, int(time * RATE))
	if pass_time <= FLIGHT:
		_draw_arrow(head, direction.angle(), half)


## A simple gold arrow pointing along [param angle].
func _draw_arrow(center: Vector2, angle: float, half: float) -> void:
	draw_set_transform(center, angle)
	var body := PackedVector2Array([
		Vector2(-0.62, -0.11), Vector2(0.12, -0.11), Vector2(0.12, -0.32), Vector2(0.7, 0.0),
		Vector2(0.12, 0.32), Vector2(0.12, 0.11), Vector2(-0.62, 0.11)])
	var outline := PackedVector2Array()
	for point: Vector2 in body:
		outline.append(point * half)
	draw_colored_polygon(outline, Palette.GOLD)
	outline.append(outline[0])
	draw_polyline(outline, Palette.GOLD_DARK, maxf(half * 0.06, 1.0), true)
	draw_set_transform(Vector2.ZERO)
