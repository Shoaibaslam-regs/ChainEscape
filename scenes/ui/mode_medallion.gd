class_name ModeMedallion
extends Control
## The round gold-rimmed medallion behind the Daily card's icon (matching
## the Weekly card's ring), with an optional small pulsing gold dot: a new
## puzzle is waiting. Drawn behind its child icon. Takes no touches.

## Shows the "new" dot.
var has_news: bool = false:
	set(value):
		has_news = value
		set_process(value and animate)
		queue_redraw()
## Just the icon and its dot (no disc or gold rim).
var plain: bool = false:
	set(value):
		plain = value
		queue_redraw()
## Off for reduced motion (the dot stays still).
var animate: bool = true:
	set(value):
		animate = value
		set_process(has_news and value)
		queue_redraw()
var _time: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5
	if not plain:
		draw_circle(center, radius, Palette.CELL, true, -1.0, true)
		draw_arc(center, radius - 1.5, 0.0, TAU, 40, Color(Palette.GOLD, 0.75), 2.5, true)
	if has_news:
		var pulse := 0.5 + 0.5 * sin(_time * 4.0) if animate else 1.0
		var dot := center + Vector2(radius * 0.72, -radius * 0.72)
		# Stamps: this redraws every frame while the dot pulses.
		Stamp.draw_disc(self, dot, radius * (0.2 + 0.1 * pulse), Color(Palette.GOLD, 0.3 * pulse))
		Stamp.draw_disc(self, dot, radius * 0.17, Palette.GOLD if Palette.is_light else Palette.GOLD_LIGHT)
