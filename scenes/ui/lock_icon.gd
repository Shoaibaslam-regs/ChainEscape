class_name LockIcon
extends Control
## The home logo's gold padlock, upright, closed or hanging open.

const BODY := preload("res://assets/brand/escape/lock_body.svg")
const SHACKLE := preload("res://assets/brand/escape/shackle_closed.svg")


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
		var leg := UnlockSeal.SHACKLE_PIVOT - pivot
		swing = Transform2D(UnlockSeal.SHACKLE_OPEN_ANGLE, leg + UnlockSeal.LOCK_UP * UnlockSeal.SHACKLE_LIFT) * Transform2D(0.0, -leg)
	item.draw_set_transform_matrix(lock * swing)
	item.draw_texture(SHACKLE, -pivot)
	item.draw_set_transform_matrix(lock)
	item.draw_texture(BODY, -pivot)
	item.draw_set_transform_matrix(Transform2D.IDENTITY)
