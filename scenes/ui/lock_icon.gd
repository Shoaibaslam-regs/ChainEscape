class_name LockIcon
extends Control
## The home logo's gold padlock, upright, closed or hanging open.

const BODY := preload("res://assets/brand/escape/lock_body.svg")
const SHACKLE := preload("res://assets/brand/escape/shackle_closed.svg")
## The shackle lifts out of the body along the lock's own "up" (it hangs
## tilted 12 degrees), then swings open round its left leg (points in the
## 1024 art frame).
const SHACKLE_PIVOT := Vector2(257.4, 755.0)
const LOCK_UP := Vector2(-0.2079, -0.9781)
const SHACKLE_LIFT := 26.0
const SHACKLE_OPEN_ANGLE := -0.55


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	draw_lock(self, size * 0.5, minf(size.x, size.y) * 0.62, false)


## Draws it on [param item], about 1.6 x [param radius] tall.
static func draw_lock(item: CanvasItem, center: Vector2, radius: float, open: bool) -> void:
	var pivot := SkinUnlockReveal.LOCK_CENTER
	var lock := Transform2D(0.2, Vector2.ONE * radius / 240.0, 0.0, center + Vector2(0, radius * 0.06))
	var swing := Transform2D.IDENTITY
	if open:
		var leg := SHACKLE_PIVOT - pivot
		swing = Transform2D(SHACKLE_OPEN_ANGLE, leg + LOCK_UP * SHACKLE_LIFT) * Transform2D(0.0, -leg)
	item.draw_set_transform_matrix(lock * swing)
	item.draw_texture(SHACKLE, -pivot)
	item.draw_set_transform_matrix(lock)
	item.draw_texture(BODY, -pivot)
	item.draw_set_transform_matrix(Transform2D.IDENTITY)
