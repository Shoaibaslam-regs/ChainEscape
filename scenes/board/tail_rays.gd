class_name TailRays
extends Node2D
## Snowflake arrows: a fan of icy light beams streaming back from the tail
## while the arrow is released, flickering as it flies (a looping tween on
## the whole fan, so nothing redraws each frame). Sits behind the arrow.

const BEAMS: Array[Vector3] = [
	# angle off straight back (radians), length and width (shares of half).
	Vector3(0.0, 1.55, 0.17), Vector3(-0.3, 1.2, 0.13), Vector3(0.3, 1.2, 0.13),
	Vector3(-0.6, 0.85, 0.1), Vector3(0.6, 0.85, 0.1),
	Vector3(-0.15, 1.0, 0.06), Vector3(0.15, 1.0, 0.06),
]
const BEAM_COLOR := Color(0.36, 0.78, 1.0)
const CORE_COLOR := Color(0.92, 0.99, 1.0)

## The arrow's half size, which sizes the fan.
var half: float = 0.0:
	set(value):
		if not is_equal_approx(value, half):
			half = value
			queue_redraw()
var _breath: Tween


func _init() -> void:
	show_behind_parent = true


## Flickers fast while the arrow flies ([param moving] false holds it still).
func flicker(moving: bool) -> void:
	if _breath != null and _breath.is_valid():
		_breath.kill()
	scale = Vector2.ONE
	if not moving:
		return
	_breath = create_tween().set_loops()
	_breath.tween_property(self, "scale", Vector2(1.25, 1.1), 0.08).set_trans(Tween.TRANS_SINE)
	_breath.tween_property(self, "scale", Vector2(0.9, 0.95), 0.1).set_trans(Tween.TRANS_SINE)


func _draw() -> void:
	if half <= 0.0:
		return
	# The fan points back along -x from this node (the arrow's tail).
	for beam: Vector3 in BEAMS:
		var direction := Vector2.LEFT.rotated(beam.x)
		var side := direction.orthogonal() * half * beam.z
		var tip := direction * half * beam.y
		draw_polygon(PackedVector2Array([side, -side, tip]), PackedColorArray([Color(BEAM_COLOR, 0.8), Color(BEAM_COLOR, 0.8), Color(BEAM_COLOR, 0.0)]))
		var core := side * 0.35
		draw_polygon(PackedVector2Array([core, -core, tip * 0.8]), PackedColorArray([Color(CORE_COLOR, 0.9), Color(CORE_COLOR, 0.9), Color(CORE_COLOR, 0.0)]))
	# A cold glow where the beams leave the tail, and a glint in it.
	draw_texture_rect(ArrowView._halo(), Rect2(-Vector2.ONE * half * 0.45, Vector2.ONE * half * 0.9), false, Color(BEAM_COLOR, 0.9))
	Sparkle.draw(self, Vector2.ZERO, half * 0.34, Color(CORE_COLOR, 0.9))
