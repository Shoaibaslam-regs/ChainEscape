class_name AnimatedFrame
extends Control
## A premium frame brought to life: one painting (FrameCatalog) plus
##   frame_warp.gdshader  nudges soft regions (a head, a tail, a body),
##   an eyelid layer      the owl blinks,
##   a glow layer         gems and eyes pulse, sparkles drift (added light).
## Dragon: its own painted eye glows ice-blue (no blink), its head lifts and
## turns a little, it breathes, its tail curl sways, light moves inside its
## two crystals and they flash now and then, snow falls.
## Deer: breathes, turns its head now and then, flicks an ear, glints rise
## from its antlers, light moves inside the ruby heart, the gems flash.
## Royal Gold: crown gems twinkle, a gold glint circles the ring. Neon Glow:
## the light pulses and flickers like a sign. Galaxy Stars: stars twinkle,
## the moon glows. Laurel Champion: the leaves sway, the medal shines. Fire
## Ring: the flames flicker and embers rise.
## Owl (black crystal): blinks both eyes, bobs and tilts its head, ruffles
## its wing feathers now and then with air streaming off them, breathes; gold
## eyes glow, light crosses the crown's faceted crystal, gold glints drift.
## Every glint is a real-looking Sparkle (no "+" marks).
## Only animates while on screen. Takes no touches.

const WARP := preload("res://assets/shaders/frame_warp.gdshader")
## The dragon ring's metal (white): it never moves while the dragon does.
const DRAGON_STILL := preload("res://assets/frames/dragon_frame_still.png")
const SPARKLE_EVERY := 0.32
## Each frame's sparkle colour: snow on ice, rose on ruby, gold on onyx...
const SPARKLE_TINTS: Dictionary[String, Color] = {
	"dragon": Color(0.92, 0.98, 1.0), "deer": Color(1.0, 0.75, 0.82), "owl": Color(1.0, 0.86, 0.45),
	"fire_ring": Color(1.0, 0.55, 0.15), "galaxy": Color(1.0, 0.95, 0.7),
}
## The special frames' glass shimmer, each its own: [direction, half width,
## colour (alpha = strength), second-band gap, seconds per sweep, every].
## Frost Dragon: a wide icy sweep creeping down. Crystal Deer: a rose double
## glint, diagonal the other way. Onyx Owl: a quick gold flash left to right.
const SHIMMERS: Dictionary[String, Array] = {
	"dragon": [Vector2(0.15, 1.0), 0.12, Color(0.75, 0.97, 1.0, 0.5), 0.0, 1.4, 3.6],
	"deer": [Vector2(-0.7, 0.7), 0.035, Color(1.0, 0.7, 0.78, 0.6), 0.12, 0.8, 3.0],
	"owl": [Vector2(1.0, 0.0), 0.05, Color(1.0, 0.82, 0.38, 0.65), 0.0, 0.55, 2.8],
}
const SPARKLE_LIFE := 1.3

## Off (a still picture) for reduced motion.
static var animate := true

var frame_id: String = FrameCatalog.NONE:
	set(value):
		frame_id = value
		_load()

var _picture := TextureRect.new()
var _lids := Control.new()
var _glow := Control.new()
var _material := ShaderMaterial.new()
var _time: float = 0.0
var _rng := RandomNumberGenerator.new()
## Each: [position (0..1), velocity (0..1 per second), age, size].
var _sparkles: Array[Array] = []
var _next_sparkle: float = 0.0
## Dragon blink: seconds to the next, and 0..1 while closing/opening.
var _next_blink: float = 2.0
## Dragon head shake: seconds to the next, seconds into it (-1 = none), and
## the crest's lagging offset (follow-through).
const SHAKE_SECONDS := 0.6
var _next_shake: float = 3.0
var _shake_time: float = -1.0
var _crest: Vector2 = Vector2.ZERO
var _blink: float = 0.0
var _double_blink: bool = false
var _lid_color: Color = Color("2F5FB8")
## The eyes that blink: [centre (0..1), tilt, half width, half height].
var _eyes: Array[Array] = []
## Owl: the next feather ruffle and its 0..1 progress.
var _next_ruffle: float = 2.0
var _ruffle: float = -1.0
## Neon: a brief flicker (0..1 dim) now and then.
var _flicker: float = 0.0
var _next_flicker: float = 2.0
## Fixed twinkle spots (0..1) for Royal Gold and Galaxy.
const ROYAL_GEMS: Array[Vector2] = [Vector2(0.5, 0.07), Vector2(0.07, 0.48), Vector2(0.93, 0.48), Vector2(0.14, 0.76), Vector2(0.86, 0.76)]
const GALAXY_STARS: Array[Vector2] = [Vector2(0.27, 0.17), Vector2(0.72, 0.13), Vector2(0.9, 0.38), Vector2(0.88, 0.72), Vector2(0.12, 0.62), Vector2(0.16, 0.3), Vector2(0.6, 0.93)]
## Deer: the next head turn / ear flick, and their 0..1 progress.
var _next_look: float = 2.5
var _look: float = -1.0
var _look_side: float = 1.0
var _next_ear: float = 1.5
var _ear: float = -1.0
var _head_offset: Vector2 = Vector2.ZERO
## Dragon: snowflakes, each [position (0..1), fall speed, sway phase, size].
var _snow: Array[Array] = []
## Gems that hold moving light and flash now and then: [centre, radius, colour].
const DRAGON_GEMS: Array[Array] = [[Vector2(0.1, 0.49), 0.034, Color(0.7, 0.95, 1.0)], [Vector2(0.49, 0.865), 0.04, Color(0.7, 0.95, 1.0)]]
const DEER_GEMS: Array[Array] = [[Vector2(0.585, 0.79), 0.07, Color(1.0, 0.35, 0.45)], [Vector2(0.04, 0.5), 0.022, Color(1.0, 0.75, 0.8)], [Vector2(0.96, 0.5), 0.022, Color(1.0, 0.75, 0.8)], [Vector2(0.5, 0.08), 0.03, Color(1.0, 0.92, 0.95)]]
## The owl's crown crystal: centre and half size (0..1).
const OWL_CROWN := Vector2(0.5, 0.118)
const OWL_CROWN_HALF := Vector2(0.032, 0.045)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_rng.randomize()
	_material.shader = WARP
	_picture.material = _material
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	_lids.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lids.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_lids.draw.connect(_draw_lids)
	add_child(_lids)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = additive
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	for layer: Control in [_picture, _lids, _glow]:
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visibility_changed.connect(_update_processing)


func _ready() -> void:
	_update_processing()


## Sizes and places this frame so its opening sits over [param content]
## (this frame should be [param content]'s child): the badge fits the hole.
func fit_around(content: Control, margin: float = 1.08) -> void:
	var refit := func() -> void:
		var frame := FrameCatalog.find(frame_id)
		if not frame.has("hole"):
			return
		var hole: Vector3 = frame["hole"]
		var side := minf(content.size.x, content.size.y) * margin / (2.0 * hole.z)
		size = Vector2.ONE * side
		position = content.size * 0.5 - Vector2(hole.x, hole.y) * side
	if not content.resized.is_connected(refit):
		content.resized.connect(refit)
	refit.call()
	set_meta("refit", refit)


func refit() -> void:
	if has_meta("refit"):
		(get_meta("refit") as Callable).call()


func is_animating() -> bool:
	return is_processing()


func _load() -> void:
	var frame := FrameCatalog.find(frame_id)
	_picture.texture = load(frame["texture"]) if frame.has("texture") else null
	_sparkles.clear()
	_snow.clear()
	for index: int in 6:
		_material.set_shader_parameter("region_%d" % index, Vector3.ZERO)
		_material.set_shader_parameter("offset_%d" % index, Vector2.ZERO)
	_material.set_shader_parameter("use_still", false)
	# Only the three special frames shimmer, each its own way.
	_material.set_shader_parameter("shimmer", -10.0)
	if SHIMMERS.has(frame_id):
		var look: Array = SHIMMERS[frame_id]
		_material.set_shader_parameter("shimmer_dir", look[0])
		_material.set_shader_parameter("shimmer_width", look[1])
		_material.set_shader_parameter("shimmer_color", look[2])
		_material.set_shader_parameter("shimmer_gap", look[3])
	if frame_id == "dragon":
		# Head, its spiky crest, the feather manes on both sides, the tail
		# curl and its lower loop. The ring's metal never moves (still mask).
		_material.set_shader_parameter("region_0", Vector3(0.29, 0.26, 0.09))
		_material.set_shader_parameter("region_1", Vector3(0.36, 0.11, 0.1))
		_material.set_shader_parameter("region_2", Vector3(0.88, 0.4, 0.15))
		_material.set_shader_parameter("region_3", Vector3(0.06, 0.35, 0.12))
		_material.set_shader_parameter("region_4", Vector3(0.14, 0.78, 0.12))
		_material.set_shader_parameter("region_5", Vector3(0.12, 0.9, 0.09))
		_material.set_shader_parameter("still_mask", DRAGON_STILL)
		_material.set_shader_parameter("use_still", true)
		# No blink: the eye only glows.
		_eyes = []
	elif frame_id == "deer":
		_material.set_shader_parameter("region_0", Vector3(0.38, 0.6, 0.12))
		_material.set_shader_parameter("region_1", Vector3(0.355, 0.645, 0.03))
		_material.set_shader_parameter("region_2", Vector3(0.39, 0.8, 0.08))
		_eyes = []
	elif frame_id == "owl":
		_material.set_shader_parameter("region_0", Vector3(0.5, 0.82, 0.075))
		_material.set_shader_parameter("region_1", Vector3(0.2, 0.76, 0.17))
		_material.set_shader_parameter("region_2", Vector3(0.8, 0.76, 0.17))
		_material.set_shader_parameter("region_3", Vector3(0.5, 0.9, 0.06))
		# The silver feathers around the eyes.
		_lid_color = _sample(Vector2(0.47, 0.805), Color("B8BCC8"))
		_eyes = [[Vector2(0.476, 0.828), 0.35, 0.012, 0.0065], [Vector2(0.52, 0.832), -0.35, 0.012, 0.0065]]
	elif frame_id == "laurel":
		_material.set_shader_parameter("region_0", Vector3(0.17, 0.55, 0.16))
		_material.set_shader_parameter("region_1", Vector3(0.83, 0.55, 0.16))
		_eyes = []
	elif frame_id == "fire_ring":
		for index: int in 4:
			var at := Vector2(0.5, 0.52) + Vector2.from_angle(TAU * index / 4.0 + 0.4) * 0.42
			_material.set_shader_parameter("region_%d" % index, Vector3(at.x, at.y, 0.14))
		_eyes = []
	else:
		_eyes = []
	refit()
	_update_processing()
	_lids.queue_redraw()
	_glow.queue_redraw()


## The painting's colour at [param uv] (averaged), for the eyelid.
func _sample(uv: Vector2, fallback: Color) -> Color:
	var texture := _picture.texture
	if texture == null:
		return fallback
	var image := texture.get_image()
	if image == null:
		return fallback
	if image.is_compressed():
		image.decompress()
	var total := Color(0, 0, 0, 0)
	var count := 0
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			var at := Vector2i(uv * Vector2(image.get_size())) + Vector2i(dx, dy)
			if at.x >= 0 and at.y >= 0 and at.x < image.get_width() and at.y < image.get_height():
				total += image.get_pixelv(at)
				count += 1
	return Color(total / maxf(count, 1), 1.0)


func _update_processing() -> void:
	set_process(animate and is_visible_in_tree() and _picture.texture != null)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE:
		_update_processing()


func _process(delta: float) -> void:
	_time += delta
	match frame_id:
		"dragon":
			_step_dragon(delta)
		"deer":
			_step_deer(delta)
		"owl":
			_step_owl(delta)
		"laurel":
			# The leaves sway gently, each side in turn.
			_material.set_shader_parameter("offset_0", Vector2(sin(_time * 1.4) * 0.004, cos(_time * 1.4) * 0.002))
			_material.set_shader_parameter("offset_1", Vector2(-sin(_time * 1.4 + 0.8) * 0.004, cos(_time * 1.4 + 0.8) * 0.002))
		"fire_ring":
			# Flames lick outward and back, each side on its own beat.
			for index: int in 4:
				var lick := sin(_time * (7.0 + index * 1.3) + index) * 0.5 + sin(_time * 11.0 + index * 2.0) * 0.3
				var out := Vector2.from_angle(TAU * index / 4.0 + 0.4)
				_material.set_shader_parameter("offset_%d" % index, out * lick * 0.006)
			_spawn_sparkles(delta, func() -> Vector2:
				return Vector2(0.5, 0.52) + Vector2.from_angle(_rng.randf_range(0.0, TAU)) * 0.44, Vector2(_rng.randf_range(-0.02, 0.02), -0.08))
		"neon_glow":
			_next_flicker -= delta
			if _next_flicker <= 0.0:
				_flicker = 1.0
				_next_flicker = _rng.randf_range(2.0, 5.0)
			_flicker = maxf(_flicker - delta * 6.0, 0.0)
		"galaxy":
			_spawn_sparkles(delta, func() -> Vector2:
				return Vector2(0.5, 0.52) + Vector2.from_angle(_rng.randf_range(0.0, TAU)) * _rng.randf_range(0.36, 0.44), Vector2(0, -0.01))
	_step_sparkles(delta)
	# The special frames' own shimmer.
	if SHIMMERS.has(frame_id):
		var look: Array = SHIMMERS[frame_id]
		var cycle := fmod(_time, float(look[5]))
		var reach := absf((look[0] as Vector2).x) + absf((look[0] as Vector2).y)
		var start := minf(0.0, (look[0] as Vector2).x) + minf(0.0, (look[0] as Vector2).y) - 0.2
		_material.set_shader_parameter("shimmer", lerpf(start, start + reach + 0.4 + float(look[3]), cycle / float(look[4])) if cycle < float(look[4]) else -10.0)
	_lids.queue_redraw()
	_glow.queue_redraw()


func _step_dragon(delta: float) -> void:
	# Now and then the head shakes (a quick fading side-to-side, like
	# shaking off snow) and a puff of snow flies off.
	_next_shake -= delta
	if _next_shake <= 0.0:
		_shake_time = 0.0
		_next_shake = _rng.randf_range(4.5, 7.5)
		for flake: int in 6:
			_snow.append([Vector2(0.29 + _rng.randf_range(-0.04, 0.04), 0.24 + _rng.randf_range(-0.03, 0.02)), _rng.randf_range(0.05, 0.12), _rng.randf_range(0.0, TAU), _rng.randf_range(0.005, 0.01)])
	var shake := 0.0
	if _shake_time >= 0.0:
		_shake_time += delta
		var fade := 1.0 - _shake_time / SHAKE_SECONDS
		if fade <= 0.0:
			_shake_time = -1.0
		else:
			shake = sin(_shake_time * 30.0) * fade * fade
	# The head also lifts and turns slowly, as if watching.
	_head_offset = Vector2(sin(_time * 0.9) * 0.004 + shake * 0.007, sin(_time * 1.6) * 0.005 - 0.002 - absf(shake) * 0.002)
	_material.set_shader_parameter("offset_0", _head_offset)
	# The crest follows the head a beat later and swings further (it has
	# weight), then settles; a light wind keeps it moving.
	_crest = _crest.lerp(_head_offset * 1.6, minf(delta * 7.0, 1.0))
	var wind := sin(_time * 1.3)
	_material.set_shader_parameter("offset_1", _crest + Vector2(wind * 0.003, absf(wind) * -0.002))
	# The feather manes ripple in the wind, each side its own time, and
	# flare on a head shake.
	_material.set_shader_parameter("offset_2", Vector2(sin(_time * 1.1 + 0.6) * 0.006 + _crest.x * 0.5, sin(_time * 1.7) * 0.003))
	_material.set_shader_parameter("offset_3", Vector2(sin(_time * 1.2 + 2.0) * -0.006 + _crest.x * 0.5, sin(_time * 1.5 + 1.0) * 0.003))
	# The tail swishes: the curl swings, and the swing travels on to the
	# loop below a moment later, a bit wider.
	var swish := sin(_time * 1.5) + 0.35 * sin(_time * 3.4)
	var later := sin(_time * 1.5 - 0.9) + 0.35 * sin(_time * 3.4 - 1.6)
	_material.set_shader_parameter("offset_4", Vector2(swish * 0.008, swish * -0.003))
	_material.set_shader_parameter("offset_5", Vector2(later * 0.011, later * 0.004))
	_step_snow(delta)


## Snow drifting down over the frame, swaying as it falls.
func _step_snow(delta: float) -> void:
	if _snow.size() < 26 and _rng.randf() < delta * 9.0:
		_snow.append([Vector2(_rng.randf_range(0.02, 0.98), -0.03), _rng.randf_range(0.07, 0.15), _rng.randf_range(0.0, TAU), _rng.randf_range(0.006, 0.013)])
	for flake: Array in _snow:
		var at := flake[0] as Vector2
		at.y += float(flake[1]) * delta
		at.x += sin(_time * 1.6 + float(flake[2])) * 0.012 * delta
		flake[0] = at
	_snow = _snow.filter(func(flake: Array) -> bool: return (flake[0] as Vector2).y < 1.03)


## Blinks every few seconds, sometimes twice.
func _step_blink(delta: float) -> void:
	_next_blink -= delta
	if _blink > 0.0:
		_blink += delta / 0.2
		if _blink >= 1.0:
			_blink = 0.0
			if _double_blink:
				_double_blink = false
				_next_blink = 0.12
	elif _next_blink <= 0.0:
		_blink = 0.001
		if _next_blink > -1.0 and _rng.randf() < 0.3:
			_double_blink = true
		_next_blink = _rng.randf_range(2.4, 4.6)


func _step_owl(delta: float) -> void:
	# The head bobs slowly and now and then tilts to one side, curious.
	_next_look -= delta
	if _look >= 0.0:
		_look += delta / 1.8
		if _look >= 1.0:
			_look = -1.0
	elif _next_look <= 0.0:
		_look = 0.0
		_look_side = -1.0 if _rng.randf() < 0.5 else 1.0
		_next_look = _rng.randf_range(3.0, 5.5)
	var tilt := sin(PI * clampf(_look * 1.2, 0.0, 1.0)) * _look_side if _look >= 0.0 else 0.0
	_head_offset = Vector2(tilt * 0.006, sin(_time * 1.7) * 0.0025 - absf(tilt) * 0.0015)
	_material.set_shader_parameter("offset_0", _head_offset)
	# Feathers: the wings sway gently, and every few seconds ruffle in a
	# quick shiver that settles.
	_next_ruffle -= delta
	if _ruffle >= 0.0:
		_ruffle += delta / 0.7
		if _ruffle >= 1.0:
			_ruffle = -1.0
	elif _next_ruffle <= 0.0:
		_ruffle = 0.0
		_next_ruffle = _rng.randf_range(2.5, 4.5)
	var shiver := sin(_ruffle * TAU * 3.0) * (1.0 - _ruffle) * 0.008 if _ruffle >= 0.0 else 0.0
	var sway := sin(_time * 1.3) * 0.003
	_material.set_shader_parameter("offset_1", Vector2(shiver * 0.4, -sway - shiver))
	_material.set_shader_parameter("offset_2", Vector2(-shiver * 0.4, -sway + shiver))
	# Breathing: the chest rises and falls.
	_material.set_shader_parameter("offset_3", Vector2(0.0, sin(_time * 2.0) * 0.002))
	_step_blink(delta)
	_spawn_sparkles(delta, func() -> Vector2:
		var angle := _rng.randf_range(0.0, TAU)
		return Vector2(0.5, 0.46) + Vector2.from_angle(angle) * _rng.randf_range(0.36, 0.44), Vector2(0, -0.03))


func _step_deer(delta: float) -> void:
	# Breathing: the chest rises and falls.
	_material.set_shader_parameter("offset_2", Vector2(0.0, sin(_time * 2.0) * 0.003))
	# Now and then it turns its head to one side, holds, and turns back.
	_next_look -= delta
	if _look >= 0.0:
		_look += delta / 2.2
		if _look >= 1.0:
			_look = -1.0
	elif _next_look <= 0.0:
		_look = 0.0
		_look_side = -1.0 if _rng.randf() < 0.5 else 1.0
		_next_look = _rng.randf_range(3.5, 6.0)
	var turn := 0.0
	if _look >= 0.0:
		turn = sin(PI * clampf(_look * 1.25, 0.0, 1.0)) * _look_side
	_head_offset = Vector2(turn * 0.007 + sin(_time * 1.1) * 0.0015, -absf(turn) * 0.002 + sin(_time * 2.0) * 0.0015)
	_material.set_shader_parameter("offset_0", _head_offset)
	# A quick ear flick.
	_next_ear -= delta
	if _ear >= 0.0:
		_ear += delta / 0.28
		if _ear >= 1.0:
			_ear = -1.0
	elif _next_ear <= 0.0:
		_ear = 0.0
		_next_ear = _rng.randf_range(2.0, 4.5)
	var flick := sin(PI * _ear) if _ear >= 0.0 else 0.0
	_material.set_shader_parameter("offset_1", Vector2(-0.004, -0.006) * flick)
	# Sparkles rise from the antlers.
	_spawn_sparkles(delta, func() -> Vector2:
		var tips: Array[Vector2] = [Vector2(0.365, 0.49), Vector2(0.275, 0.51), Vector2(0.465, 0.555), Vector2(0.25, 0.556), Vector2(0.48, 0.567)]
		return tips[_rng.randi_range(0, tips.size() - 1)] + _head_offset, Vector2(_rng.randf_range(-0.01, 0.01), -0.05))


func _spawn_sparkles(delta: float, where: Callable, drift: Vector2) -> void:
	_next_sparkle -= delta
	if _next_sparkle <= 0.0:
		_next_sparkle = SPARKLE_EVERY * _rng.randf_range(0.6, 1.4)
		_sparkles.append([where.call(), drift, 0.0, _rng.randf_range(0.012, 0.022)])


func _step_sparkles(delta: float) -> void:
	for sparkle: Array in _sparkles:
		sparkle[0] = (sparkle[0] as Vector2) + (sparkle[1] as Vector2) * delta
		sparkle[2] = float(sparkle[2]) + delta / SPARKLE_LIFE
	_sparkles = _sparkles.filter(func(sparkle: Array) -> bool: return float(sparkle[2]) < 1.0)


## Eyelids sweeping down over each eye and up again (the eyes themselves
## are the painting's own, as on the owl): the top of the eye's oval, with a
## lower edge that bulges further down as it closes.
func _draw_lids() -> void:
	_draw_lid_shapes()
	# Snow and air use normal blending (added light vanishes on the light
	# background, where they mostly fall).
	if frame_id == "dragon":
		_draw_snow()
	elif frame_id == "owl":
		_draw_air()


## Snowflakes: a soft icy halo and a white centre, visible on light and dark.
func _draw_snow() -> void:
	for flake: Array in _snow:
		var at := (flake[0] as Vector2) * size
		var radius := size.x * float(flake[3])
		Stamp.draw_disc(_lids, at, radius * 1.5, Color(0.75, 0.9, 1.0, 0.12))
		Stamp.draw_disc(_lids, at, radius * 1.1, Color(1, 1, 1, 0.95))
		Stamp.draw_disc(_lids, at, radius * 0.55, Color(0.82, 0.93, 1.0, 0.6))


func _draw_lid_shapes() -> void:
	if _eyes.is_empty() or _blink <= 0.0:
		return
	var close := sin(PI * _blink)
	for eye: Array in _eyes:
		var at := ((eye[0] as Vector2) + _head_offset) * size
		var reach_x := size.x * float(eye[2])
		var reach_y := size.x * float(eye[3])
		var lid := PackedVector2Array()
		for index: int in 13:
			var t := PI * index / 12.0
			lid.append(Vector2(-cos(t) * reach_x, -reach_y * 1.2 - sin(t) * reach_y * 0.6))
		# The lower edge back (its end points are the arc's own, so skip them).
		for index: int in range(11, 0, -1):
			var t := PI * index / 12.0
			lid.append(Vector2(-cos(t) * reach_x, -reach_y * 1.2 + sin(t) * reach_y * 2.4 * close))
		_lids.draw_set_transform(at, float(eye[1]))
		_lids.draw_colored_polygon(lid, _lid_color)
		var edge := PackedVector2Array()
		for index: int in 13:
			var t := PI * index / 12.0
			edge.append(Vector2(-cos(t) * reach_x, -reach_y * 1.2 + sin(t) * reach_y * 2.4 * close))
		_lids.draw_polyline(edge, _lid_color.darkened(0.4), maxf(size.x * 0.003, 1.0), true)
	_lids.draw_set_transform(Vector2.ZERO)


## Added light: eye and gem glows, the deer's heart, drifting sparkles.
func _draw_glow() -> void:
	match frame_id:
		"dragon":
			var eye := (Vector2(0.317, 0.252) + _head_offset) * size
			# The painting's own eye glows ice-blue: a soft breathing halo and
			# a bright core (no blink).
			var pulse := 0.5 + 0.5 * sin(_time * 2.4)
			Stamp.draw_disc(_glow, eye, size.x * (0.016 + 0.004 * pulse), Color(0.3, 0.7, 1.0, 0.12 + 0.08 * pulse))
			Stamp.draw_disc(_glow, eye, size.x * 0.007, Color(0.55, 0.88, 1.0, 0.3 + 0.12 * pulse))
			_draw_gems(DRAGON_GEMS)
		"owl":
			var open := 1.0 - (sin(PI * _blink) if _blink > 0.0 else 0.0)
			for eye: Array in _eyes:
				Stamp.draw_disc(_glow, ((eye[0] as Vector2) + _head_offset) * size, size.x * 0.012, Color(1.0, 0.72, 0.2, (0.45 + 0.2 * sin(_time * 3.0)) * open))
			_draw_owl_crown()
		"royal_gold":
			for index: int in ROYAL_GEMS.size():
				var twinkle := maxf(sin(_time * 1.6 + index * 1.7), 0.0)
				_star(ROYAL_GEMS[index] * size, size.x * 0.04 * twinkle, Color(1, 1, 1, twinkle))
			var around := Vector2(0.5, 0.52) + Vector2.from_angle(_time * 0.9) * 0.39
			Stamp.draw_disc(_glow, around * size, size.x * 0.035, Color(1.0, 0.85, 0.4, 0.35))
			_star(around * size, size.x * 0.045, Color(1.0, 0.95, 0.75, 0.9))
		"neon_glow":
			var glow := (0.55 + 0.25 * sin(_time * 2.4)) * (1.0 - 0.8 * _flicker)
			var centre := Vector2(0.498, 0.518) * size
			_glow.draw_arc(centre, size.x * 0.385, PI, TAU, 48, Color(0.2, 0.9, 1.0, 0.35 * glow), size.x * 0.035, true)
			_glow.draw_arc(centre, size.x * 0.385, 0.0, PI, 48, Color(1.0, 0.25, 0.85, 0.35 * glow), size.x * 0.035, true)
		"galaxy":
			for index: int in GALAXY_STARS.size():
				var twinkle := maxf(sin(_time * 2.0 + index * 2.3), 0.0)
				_star(GALAXY_STARS[index] * size, size.x * 0.035 * twinkle, Color(1.0, 0.95, 0.7, twinkle))
			Stamp.draw_disc(_glow, Vector2(0.34, 0.9) * size, size.x * (0.05 + 0.01 * sin(_time * 1.5)), Color(1.0, 0.9, 0.6, 0.3))
		"laurel":
			var shine := maxf(sin(_time * 1.2), 0.0)
			_star(Vector2(0.5, 0.9) * size, size.x * 0.06 * shine, Color(1, 1, 0.85, shine))
		"deer":
			_draw_gems(DEER_GEMS)
	var tint: Color = SPARKLE_TINTS.get(frame_id, Color(0.75, 0.9, 1.0))
	for sparkle: Array in _sparkles:
		var life := float(sparkle[2])
		var fade := sin(PI * life)
		if frame_id == "fire_ring":
			Stamp.draw_disc(_glow, (sparkle[0] as Vector2) * size, size.x * float(sparkle[3]) * 0.35 * fade, Color(tint, fade))
		else:
			_star((sparkle[0] as Vector2) * size, size.x * float(sparkle[3]) * fade, Color(tint, fade))


## Real gem light: a soft steady glow, a highlight that slowly travels
## round inside the stone (refraction, never pulsing), and now and then a
## glint flashes off it, each gem on its own beat.
func _draw_gems(gems: Array[Array]) -> void:
	for index: int in gems.size():
		var gem: Array = gems[index]
		var centre := (gem[0] as Vector2) * size
		var radius := size.x * float(gem[1])
		var color: Color = gem[2]
		Stamp.draw_disc(_glow, centre, radius * 1.1, Color(color, 0.12))
		var angle := _time * 0.8 + index * 2.1
		var spot := centre + Vector2(cos(angle), sin(angle * 1.3) * 0.7) * radius * 0.45
		Stamp.draw_disc(_glow, spot, radius * 0.45, Color(color.lerp(Color.WHITE, 0.4), 0.35))
		Stamp.draw_disc(_glow, spot, radius * 0.16, Color(1, 1, 1, 0.6))
		var beat := fmod(_time + index * 1.37, 3.4)
		if beat < 0.5:
			var flash := sin(PI * beat / 0.5)
			Sparkle.draw(_glow, centre + Vector2(-0.3, -0.35) * radius, radius * 1.6, Color(color.lerp(Color.WHITE, 0.6), flash))


## The owl's crown crystal: light crossing its facets left to right, a soft
## inner glow, and a glint off its top now and then.
func _draw_owl_crown() -> void:
	var centre := OWL_CROWN * size
	var half := OWL_CROWN_HALF * size.x
	Stamp.draw_disc(_glow, centre, half.x * 1.3, Color(1.0, 0.9, 0.6, 0.12))
	var t := fmod(_time * 0.45, 1.0)
	var x := lerpf(-half.x * 1.2, half.x * 1.2, t)
	var shape := PackedVector2Array([centre + Vector2(0, -half.y), centre + Vector2(half.x, -half.y * 0.2), centre + Vector2(0, half.y), centre + Vector2(-half.x, -half.y * 0.2)])
	var band := PackedVector2Array([centre + Vector2(x - half.x * 0.2, -half.y), centre + Vector2(x + half.x * 0.15, -half.y), centre + Vector2(x - half.x * 0.05, half.y), centre + Vector2(x - half.x * 0.4, half.y)])
	for piece: PackedVector2Array in Geometry2D.intersect_polygons(shape, band):
		_glow.draw_colored_polygon(piece, Color(1, 1, 1, 0.45 * sin(PI * t)))
	var beat := fmod(_time, 3.0)
	if beat < 0.5:
		Sparkle.draw(_glow, centre + Vector2(half.x * 0.2, -half.y * 0.55), half.x * 2.4, Color(1.0, 0.95, 0.8, sin(PI * beat / 0.5)))


## Air streaming off the owl's wings: thin curved currents drifting out and
## up from each wing, strongest while the feathers ruffle.
func _draw_air() -> void:
	var gust := 0.35 + (0.65 * sin(PI * _ruffle) if _ruffle >= 0.0 else 0.0)
	for side: float in [-1.0, 1.0]:
		for index: int in 3:
			var t := fmod(_time * 0.6 + index * 0.33, 1.0)
			var start := Vector2(0.5 + side * (0.24 + 0.05 * index), 0.8 - 0.03 * index)
			var points := PackedVector2Array()
			for step: int in 7:
				var u := float(step) / 6.0
				var drift := t * 0.12
				points.append((start + Vector2(side * (drift + u * 0.13), -drift * 0.6 - u * 0.05 + sin(u * PI) * -0.02)) * size)
			var fade := sin(PI * t) * gust
			_lids.draw_polyline(points, Color(0.85, 0.66, 0.25, 0.45 * fade), maxf(size.x * 0.005, 1.0), true)


## A glint of light (Sparkle: soft halo and tapering rays, not a "+").
func _star(at: Vector2, reach: float, color: Color) -> void:
	Sparkle.draw(_glow, at, reach, color)
