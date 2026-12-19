class_name AnimatedFrame
extends Control
## A premium frame brought to life: one painting (FrameCatalog) plus
##   frame_warp.gdshader  a band of light shimmering over the metal,
##   a glow layer         gems pulse, sparkles drift (added light).
## Neon Glow: the light pulses and flickers like a sign. Galaxy Stars: stars
## twinkle, the moon glows.
## The square crest frames (Emerald Crest, Royal Crown, Mystic Crest): their
## four corner crystals and the crest's gem hold moving light and flash in
## turn, and a few glints drift off the crest. Only the last four (Golden
## Champion, Ruby Crown, Sapphire Star) also shimmer, each its own way: a
## spreading ring, a double glint, a falling specular sweep.
## The Sovereign Crown (Mythic, Shop) plays the artist's own sequences
## (SovereignFrame) over a dark velvet opening.
## Every glint is a real-looking Sparkle (no "+" marks).
## Only animates while on screen. Takes no touches.

const WARP := preload("res://assets/shaders/frame_warp.gdshader")
const SPARKLE_EVERY := 0.32
## Each frame's sparkle colour: gold on gold, rose on ruby, ice on sapphire...
const SPARKLE_TINTS: Dictionary[String, Color] = {
	"galaxy": Color(1.0, 0.95, 0.7), "nature_emerald": Color(0.7, 1.0, 0.8),
	"golden_royal": Color(1.0, 0.9, 0.6), "mystic_magic": Color(0.88, 0.78, 1.0),
	"bronze_warrior": Color(1.0, 0.78, 0.5), "golden_champion": Color(1.0, 0.92, 0.62),
	"ruby_crown": Color(1.0, 0.8, 0.84), "sapphire_star": Color(0.82, 0.9, 1.0),
}
## The special frames' glass shimmer, each its own: [direction, half width,
## colour (alpha = strength), second-band gap, seconds per sweep, every].
const SHIMMERS: Dictionary[String, Array] = {
	# Golden Champion: a ring of gold light spreading out from its star.
	"golden_champion": [Vector2.ZERO, 0.05, Color(1.0, 0.93, 0.65, 0.6), 0.0, 1.1, 3.2],
	# Ruby Crown: a rose double glint, corner to corner.
	"ruby_crown": [Vector2(-0.7, 0.7), 0.035, Color(1.0, 0.78, 0.82, 0.6), 0.12, 0.8, 3.0],
	# Sapphire Star: a wide icy sweep falling down, caught only by the
	# brightest metal and stones.
	"sapphire_star": [Vector2(0.15, 1.0), 0.14, Color(0.8, 0.92, 1.0, 0.7), 0.0, 1.3, 3.6],
}
## A shimmer's style (frame_warp.gdshader: 0 band, 1 ring, 2 comet round
## the frame, 3 specular band) and the point it centres on.
const SHIMMER_STYLES: Dictionary[String, Array] = {
	"golden_champion": [1, Vector2(0.5, 0.128)],
	"ruby_crown": [0, Vector2(0.5, 0.5)],
	"sapphire_star": [3, Vector2(0.5, 0.5)],
}
## The crest frames' crystals: the four corners and the crest's gem
## (measured on the pictures): [centre, radius, colour].
const CREST_CORNERS: Array[Vector2] = [Vector2(0.146, 0.209), Vector2(0.849, 0.209), Vector2(0.146, 0.914), Vector2(0.849, 0.914)]
const CREST_GEMS: Dictionary[String, Array] = {
	"golden_royal": [Vector2(0.496, 0.118), 0.03, Color(1.0, 0.3, 0.35), Color(1.0, 0.36, 0.4)],
	"nature_emerald": [Vector2(0.5, 0.125), 0.04, Color(0.35, 1.0, 0.55), Color(0.4, 1.0, 0.6)],
	"mystic_magic": [Vector2(0.497, 0.085), 0.04, Color(0.8, 0.6, 1.0), Color(0.85, 0.75, 1.0)],
	"bronze_warrior": [Vector2(0.5, 0.138), 0.026, Color(1.0, 0.62, 0.22), Color(1.0, 0.66, 0.28)],
	"golden_champion": [Vector2(0.5, 0.128), 0.024, Color(0.42, 0.66, 1.0), Color(0.45, 0.7, 1.0)],
	"ruby_crown": [Vector2(0.5, 0.128), 0.03, Color(1.0, 0.3, 0.38), Color(1.0, 0.34, 0.42)],
	"sapphire_star": [Vector2(0.5, 0.117), 0.03, Color(0.42, 0.66, 1.0), Color(0.45, 0.72, 1.0)],
}
## Frames whose corner crystals sit elsewhere than CREST_CORNERS, and how big.
const CORNERS_OF: Dictionary[String, Array] = {
	"ruby_crown": [[Vector2(0.127, 0.185), Vector2(0.874, 0.185), Vector2(0.127, 0.939), Vector2(0.874, 0.939)], 0.028],
	"sapphire_star": [[Vector2(0.129, 0.187), Vector2(0.876, 0.187), Vector2(0.129, 0.941), Vector2(0.876, 0.941)], 0.032],
}
## Where a frame's glints drift up from, when not its crest gem.
const GLINTS_FROM: Dictionary[String, Vector2] = {}
const SPARKLE_LIFE := 1.3

## Off (a still picture) for reduced motion.
static var animate := true

var frame_id: String = FrameCatalog.NONE:
	set(value):
		frame_id = value
		_load()

## True loads the painting in the background (a list of frames); set it
## before [member frame_id].
var load_in_background := false

var _picture := TextureRect.new()
## The Sovereign Crown's animations, and the velvet behind the badge.
var _crown: SovereignFrame
var _velvet: Control
var _glow := Control.new()
var _material := ShaderMaterial.new()
var _time: float = 0.0
## Glints and gems are slow: this often is smooth.
const STEP_SECONDS := 1.0 / 30.0
var _since_step := 0.0
## The scrolling list this frame is in, if any.
var _list: ScrollContainer
var _rng := RandomNumberGenerator.new()
## Each: [position (0..1), velocity (0..1 per second), age, size].
var _sparkles: Array[Array] = []
var _next_sparkle: float = 0.0
## Neon: a brief flicker (0..1 dim) now and then.
var _flicker: float = 0.0
var _next_flicker: float = 2.0
## Fixed twinkle spots (0..1) for Galaxy.
const GALAXY_STARS: Array[Vector2] = [Vector2(0.27, 0.17), Vector2(0.72, 0.13), Vector2(0.9, 0.38), Vector2(0.88, 0.72), Vector2(0.12, 0.62), Vector2(0.16, 0.3), Vector2(0.6, 0.93)]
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
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = additive
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	for layer: Control in [_picture, _glow]:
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
		_lay_velvet(content)
	if not content.resized.is_connected(refit):
		content.resized.connect(refit)
	refit.call()
	set_meta("refit", refit)


func refit() -> void:
	if has_meta("refit"):
		(get_meta("refit") as Callable).call()


func is_animating() -> bool:
	return is_processing() or (_crown != null and _crown.visible and _crown.is_processing())


## The Sovereign Crown's opening behind the badge: velvet, and a thin gold
## ring round the avatar (as in the Figma screens). It is [param content]'s
## child drawn behind it, so the badge stays on top.
func _lay_velvet(content: Control) -> void:
	var wanted := frame_id == FrameCatalog.SOVEREIGN
	if _velvet == null:
		if not wanted:
			return
		_velvet = Control.new()
		_velvet.name = "CrownVelvet"
		_velvet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_velvet.show_behind_parent = true
		_velvet.draw.connect(func() -> void:
			var box := StyleBoxFlat.new()
			box.bg_color = SovereignFrame.VELVET
			box.set_corner_radius_all(roundi(_velvet.size.x * 0.05))
			_velvet.draw_style_box(box, Rect2(Vector2.ZERO, _velvet.size))
			var middle := _velvet.size * 0.5
			var radius: float = _velvet.get_meta("ring", 0.0)
			_velvet.draw_circle(middle, radius, Color("08060A"), true, -1.0, true)
			_velvet.draw_arc(middle, radius, 0.0, TAU, 64, Color("C9973A"), maxf(radius * 0.03, 1.0), true))
		content.add_child(_velvet)
	_velvet.visible = wanted
	if not wanted:
		return
	var opening := SovereignFrame.OPENING
	_velvet.position = position + opening.position * size.x
	_velvet.size = opening.size * size.x
	_velvet.set_meta("ring", minf(content.size.x, content.size.y) * 0.5)
	_velvet.queue_redraw()


func _wear_crown(worn: bool) -> void:
	if worn and _crown == null:
		_crown = SovereignFrame.new()
		_crown.name = "Crown"
		_crown.shows_avatar = false
		_crown.load_in_background = true
		_crown.animate = animate
		_crown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_crown)
	if _crown != null:
		_crown.visible = worn
	if _velvet != null and not worn:
		_velvet.visible = false
	_picture.visible = not worn
	_glow.visible = not worn


func _load() -> void:
	var frame := FrameCatalog.find(frame_id)
	_wear_crown(frame_id == FrameCatalog.SOVEREIGN)
	_picture.texture = null
	if frame.has("texture") and load_in_background:
		var wanted := frame_id
		SoftLoader.fetch(frame["texture"], self, func(picture: Texture2D) -> void:
			if frame_id == wanted:
				_picture.texture = picture
				SoftLoader.fade_in(_picture)
				_update_processing())
	elif frame.has("texture"):
		_picture.texture = load(frame["texture"])
	_sparkles.clear()
	# Only the last four frames shimmer, each its own way (SHIMMER_STYLES).
	_material.set_shader_parameter("shimmer", -10.0)
	if SHIMMERS.has(frame_id):
		var look: Array = SHIMMERS[frame_id]
		_material.set_shader_parameter("shimmer_dir", look[0])
		_material.set_shader_parameter("shimmer_width", look[1])
		_material.set_shader_parameter("shimmer_color", look[2])
		_material.set_shader_parameter("shimmer_gap", look[3])
		var style: Array = SHIMMER_STYLES.get(frame_id, [0, Vector2(0.5, 0.5)])
		_material.set_shader_parameter("shimmer_style", style[0])
		_material.set_shader_parameter("shimmer_center", style[1])
	refit()
	_update_processing()
	_glow.queue_redraw()


func _update_processing() -> void:
	var crowned := frame_id == FrameCatalog.SOVEREIGN
	if _crown != null and _crown.animate != animate:
		_crown.animate = animate
	set_process(animate and is_visible_in_tree() and _picture.texture != null and not crowned)


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE:
		_find_list()
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE:
		_update_processing()


func _process(elapsed: float) -> void:
	_since_step += elapsed
	if _since_step < STEP_SECONDS - 0.002:
		return
	var delta := _since_step
	_since_step = 0.0
	if not _is_on_screen():
		return
	_time += delta
	match frame_id:
		"nature_emerald", "golden_royal", "mystic_magic", "bronze_warrior", "golden_champion", "ruby_crown", "sapphire_star":
			# A few glints drift up off the crest.
			var crest: Vector2 = GLINTS_FROM.get(frame_id, CREST_GEMS[frame_id][0])
			_spawn_sparkles(delta, func() -> Vector2:
				return crest + Vector2(_rng.randf_range(-0.08, 0.08), _rng.randf_range(-0.02, 0.03)), Vector2(0, -0.03))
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
		var start := minf(0.0, (look[0] as Vector2).x) + minf(0.0, (look[0] as Vector2).y) - 0.2
		var finish := start + absf((look[0] as Vector2).x) + absf((look[0] as Vector2).y) + 0.4 + float(look[3])
		match int(SHIMMER_STYLES.get(frame_id, [0])[0]):
			1:
				# The ring grows from its centre past the far corners.
				start = 0.0
				finish = 1.05
			2:
				# Once round, the tail following the head home.
				start = 0.0
				finish = 1.0 + float(look[1])
		_material.set_shader_parameter("shimmer", lerpf(start, finish, cycle / float(look[4])) if cycle < float(look[4]) else -10.0)
	_glow.queue_redraw()


## False while scrolled off the screen or out of its list.
func _is_on_screen() -> bool:
	var here := get_global_rect()
	if not get_viewport_rect().intersects(here):
		return false
	if _list == null:
		return true
	return _list.get_global_rect().intersects(here)


func _find_list() -> void:
	_list = null
	var node := get_parent()
	while node != null and _list == null:
		_list = node as ScrollContainer
		node = node.get_parent()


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


## Added light: gem glows, drifting sparkles.
func _draw_glow() -> void:
	match frame_id:
		"nature_emerald", "golden_royal", "mystic_magic", "bronze_warrior", "golden_champion", "ruby_crown", "sapphire_star":
			# The crest gem and the four corner crystals, each shining on
			# its own beat.
			var look: Array = CREST_GEMS[frame_id]
			var gems: Array[Array] = [[look[0], look[1], look[2]]]
			var corners: Array = CORNERS_OF.get(frame_id, [CREST_CORNERS, 0.026])
			for corner: Vector2 in corners[0]:
				gems.append([corner, corners[1], look[3]])
			_draw_gems(gems)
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
	var tint: Color = SPARKLE_TINTS.get(frame_id, Color(0.75, 0.9, 1.0))
	for sparkle: Array in _sparkles:
		var life := float(sparkle[2])
		var fade := sin(PI * life)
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


## A glint of light (Sparkle: soft halo and tapering rays, not a "+").
func _star(at: Vector2, reach: float, color: Color) -> void:
	Sparkle.draw(_glow, at, reach, color)
