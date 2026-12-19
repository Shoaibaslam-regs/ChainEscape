class_name ChainSegment
extends Node2D
## One chain between a locked arrow and its key, drawn link by link. Its
## drawing is cached by the engine until the chain is removed or resized.

var cell_size: float = 64.0:
	set(value):
		if is_equal_approx(value, cell_size):
			return
		cell_size = value
		queue_redraw()

## 0..1: how much of the chain is forged, from the lock end (level start).
var reveal: float = 1.0:
	set(value):
		value = clampf(value, 0.0, 1.0)
		if is_equal_approx(value, reveal):
			return
		reveal = value
		queue_redraw()

var metal := PackedColorArray():
	set(value):
		metal = value
		queue_redraw()
		_update_glint()

## Shiny skins (Crystal, Royal Gold, the premium ones) let a soft glint travel along the chain
## now and then. Off for reduced motion.
var shimmer: bool = true:
	set(value):
		shimmer = value
		_update_glint()

## Seconds the glint takes to run the chain, and the pause before the next.
const GLINT_RUN := 0.9
const GLINT_EVERY := 3.2
var _glint: Node2D
var _glint_time: float = 0.0
## One additive material for every glint (they batch together).
static var _glint_light: CanvasItemMaterial

var _from: Vector2
var _to: Vector2


## Revealed (hidden links): the chain forges out of its lock.
func play_forge(seconds: float = 0.28) -> void:
	reveal = 0.0
	create_tween().tween_property(self, "reveal", 1.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Hidden again: fades away, then frees itself.
func play_fade_out(seconds: float = 0.3) -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, seconds)
	tween.tween_callback(queue_free)


## This chain blocked an arrow's flight: it flashes red and shakes across
## its length.
func play_blocking() -> void:
	var across := (_to - _from).normalized().orthogonal() * cell_size * 0.06
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color(1.7, 0.55, 0.45), 0.06)
	for offset: Vector2 in [across, -across, across * 0.5, Vector2.ZERO]:
		tween.tween_property(self, "position", offset, 0.05)
	tween.tween_property(self, "modulate", Color.WHITE, 0.25)


func setup(segment: PackedVector2Array, p_cell_size: float) -> void:
	_from = segment[0]
	_to = segment[1]
	cell_size = p_cell_size
	# Chains don't all glint at once.
	_glint_time = fposmod(_from.x * 0.013 + _from.y * 0.029 + _to.x * 0.007, GLINT_EVERY)
	queue_redraw()


func _ready() -> void:
	# Processing only for a shiny skin's glint.
	_update_glint()


func _update_glint() -> void:
	var wanted := shimmer and ChainSkin.shines(metal)
	if wanted and _glint == null:
		_glint = Node2D.new()
		if _glint_light == null:
			_glint_light = CanvasItemMaterial.new()
			_glint_light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_glint.material = _glint_light
		_glint.draw.connect(_draw_glint.bind(_glint))
		add_child(_glint)
	elif not wanted and _glint != null:
		_glint.queue_free()
		_glint = null
	set_process(wanted)


func _process(delta: float) -> void:
	var before := _glint_time
	var was_running := before <= GLINT_RUN
	_glint_time = fmod(_glint_time + delta, GLINT_EVERY)
	# Redrawn only while the glint runs (and once more to clear it): most
	# of the time a chain costs nothing per frame.
	# 30 steps a second are smooth for it.
	if floori(before * 30.0) == floori(_glint_time * 30.0):
		return
	if _glint != null and (was_running or _glint_time <= GLINT_RUN) and is_visible_in_tree():
		_glint.queue_redraw()


## The glint: a soft light with a small four-point sparkle, running from
## the lock end to the key end.
func _draw_glint(glint: Node2D) -> void:
	# (A glint on its way out, after the skin changed, still draws once.)
	if glint != _glint or reveal < 1.0 or _glint_time > GLINT_RUN:
		return
	var t := _glint_time / GLINT_RUN
	var at := _from.lerp(_to, 0.12 + 0.76 * t)
	var fade := sin(t * PI)
	var tint := Color(metal[1].lerp(metal[0], 0.3), 0.55 * fade)
	Stamp.draw_disc(_glint, at, cell_size * 0.12, Color(tint, 0.35 * fade))
	Stamp.draw_disc(_glint, at, cell_size * 0.05, tint)
	var disc := Stamp.disc()
	for size: Vector2 in [Vector2(0.3, 0.035), Vector2(0.035, 0.3)]:
		var half := size * cell_size * 0.5
		_glint.draw_texture_rect(disc, Rect2(at - half, half * 2.0), false, Color(1, 1, 1, 0.8 * fade))


func _draw() -> void:
	if reveal <= 0.0:
		return
	ChainLayer.draw_chain(self, _from, _to, cell_size, metal, reveal)
	# While forging, a golden spark rides the growing tip.
	if reveal < 1.0:
		var points := ChainLayer.link_positions(_from, _to, cell_size)
		var tip := points[clampi(ceili(points.size() * reveal) - 1, 0, points.size() - 1)]
		Stamp.draw_disc(self, tip, cell_size * 0.13, Color(Palette.GOLD, 0.3))
		Stamp.draw_disc(self, tip, cell_size * 0.05, Color(Palette.GOLD_LIGHT, 0.9))
