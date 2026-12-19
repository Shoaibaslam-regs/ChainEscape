class_name RewardRays
extends Control
## The reward showcase's light: a soft golden halo rising off the 3D prize
## stage, breathing slowly, with golden motes drifting up through it (round
## light: no rays). [member origin] (the stage's top) and [member reach]
## (how high the light goes) are in this control's coordinates; the
## showcase places them.

## Colour and strength as in the Vault preview design (F2C14E at 38 %).
## Golden motes drifting up through the halo.
const MOTES := 18
const RAY_COLOR := Color("F2C14E")
const GLINT_COLOR := Color("FFF4D2")
## Seconds for one slow breath of the halo, and for a mote to rise.
const SWAY_SECONDS := 7.0
const GLINT_SECONDS := 2.8

var origin := Vector2.ZERO:
	set(value):
		origin = value
		queue_redraw()
var reach: float = 400.0:
	set(value):
		reach = value
		queue_redraw()
## 1 for a reward found, dimmer for one still to find.
var strength: float = 1.0:
	set(value):
		strength = value
		queue_redraw()

## Half the width of the stage's mouth, where the light comes out.
var mouth: float = 80.0:
	set(value):
		mouth = value
		queue_redraw()
## True: the layer in front of the stage (the mouth's glow and motes); false: the column of light behind the reward.
var front := false

var _time: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	visibility_changed.connect(func() -> void: set_process(is_visible_in_tree()))
	set_process(is_visible_in_tree())


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## For tests: how far the animation has run.
func get_time() -> float:
	return _time


func _draw() -> void:
	if reach <= 0.0 or strength <= 0.0:
		return
	# Light pouring up out of the stage's mouth: a bright glowing core, a
	# soft column of light fading as it rises, and bright motes streaming up (no halo behind the reward,
	# never rays).
	var soft := VaultChest.soft_texture()
	var breathe := 0.85 + 0.15 * sin(_time * TAU / SWAY_SECONDS * 1.6)
	# The column: wide and bright at the stage, opening and fading upward.
	var height := reach * 0.95
	var bottom := Color(Color("FFC93C"), 0.85 * breathe * strength)
	var middle := Color(RAY_COLOR, 0.42 * breathe * strength)
	var clear := Color(RAY_COLOR, 0.0)
	var steps := 8 if not front else 0
	for side: float in [-1.0, 1.0]:
		# Each half fades to its outer edge too, so the column has no hard side.
		for step: int in steps:
			var t0 := float(step) / steps
			var t1 := float(step + 1) / steps
			var y0 := origin.y - height * t0
			var y1 := origin.y - height * t1
			var w0 := mouth * (1.0 + 0.35 * t0)
			var w1 := mouth * (1.0 + 0.35 * t1)
			var c0 := bottom.lerp(middle, minf(t0 * 2.0, 1.0)).lerp(clear, maxf(t0 * 2.0 - 1.0, 0.0))
			var c1 := bottom.lerp(middle, minf(t1 * 2.0, 1.0)).lerp(clear, maxf(t1 * 2.0 - 1.0, 0.0))
			var inner0 := Vector2(origin.x, y0)
			var inner1 := Vector2(origin.x, y1)
			var outer0 := Vector2(origin.x + side * w0, y0)
			var outer1 := Vector2(origin.x + side * w1, y1)
			draw_polygon(PackedVector2Array([inner0, outer0, outer1, inner1]), PackedColorArray([c0, Color(c0, 0.0), Color(c1, 0.0), c1]))
	if not front:
		var under := Vector2(mouth * 1.3, reach * 0.12)
		draw_texture_rect(soft, Rect2(origin - under, under * 2.0), false, Color(RAY_COLOR, 0.6 * breathe * strength))
		return
	# A short bright beam leaving the mouth, over the stage's rim.
	var lift := mouth * 0.9
	var beam_bottom := Color(Color("FFE7A0"), 0.7 * breathe * strength)
	var none := Color(beam_bottom, 0.0)
	for side: float in [-1.0, 1.0]:
		# Fading to its sides and its top: no hard edge anywhere.
		draw_polygon(PackedVector2Array([origin, origin + Vector2(side * mouth * 0.95, 0), origin + Vector2(side * mouth * 1.05, -lift), origin + Vector2(0, -lift)]), PackedColorArray([beam_bottom, none, none, none]))
	# The glowing core filling the stage's mouth.
	var core := Vector2(mouth * 1.3, mouth * 0.5)
	draw_texture_rect(soft, Rect2(origin - core, core * 2.0), false, Color(Color("FFC93C"), 0.95 * breathe * strength))
	var hot := Vector2(mouth * 1.0, mouth * 0.3)
	draw_texture_rect(soft, Rect2(origin - hot, hot * 2.0), false, Color(Color("FFFBEA"), breathe * strength))
	# Bright motes streaming up out of the mouth.
	for index: int in MOTES:
		var lane := fposmod(index * 0.618034, 1.0) - 0.5
		var period := GLINT_SECONDS * (0.7 + fposmod(index * 0.37, 1.0) * 0.6)
		var age := fposmod(_time / period + index * 0.29, 1.0)
		var spread := 1.0 + age * 0.5
		var point := origin + Vector2(lane * mouth * 1.7 * spread + sin(_time * 1.3 + index) * 6.0 * age, -age * reach * 0.95)
		var alpha := sin(age * PI) * strength
		var radius := 2.5 + 2.5 * fposmod(index * 0.71, 1.0)
		draw_texture_rect(soft, Rect2(point - Vector2.ONE * radius * 4.0, Vector2.ONE * radius * 8.0), false, Color(Color("FFB627"), 0.75 * alpha))
		draw_circle(point, radius, Color(Color("FFF6D8"), alpha))
