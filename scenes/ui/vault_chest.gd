class_name VaultChest
extends Control
## The Vault chest: the purple and gold chest with its gem padlock, rendered
## in 3D (Blender; source in art_sources/vault_chest_3d/). Its layers are in
## assets/vault/chest3d/, placed in the design's 768 x 768 frame: the chest
## at 14 lid angles (the lid swings by stepping through them), and the
## padlock's body and shackle on their own so they can jiggle, click open
## and fall. The light is added in code: a warm glow breathing out of the
## open box with golden sparkles rising, an aura, the gem's glow, light
## leaking from the lid seam and an orbiting spark (no rays). Animate the
## properties; [method paint] also draws a still chest for icons.

const W := 768.0
## The lid's angle: closed (folded over the top) and open (upright, behind).
const LID_CLOSED := -1.85
const LID_OPEN := 0.0
## The mouth of the box, where the light pours out.
const MOUTH := Vector2(384.0, 453.9)
## The light breathing out of the open box: one breath every BREATH seconds,
## and the golden sparkles rising from it (each its own speed and drift).
const BREATH := 1.5
const SPARKS := 18
const SPARK_RISE := 300.0
const LIGHT_GOLD := Color(1.0, 0.72, 0.3)
const LIGHT_CORE := Color(1.0, 0.94, 0.68)
## The orbiting spark's path around the chest.
const ORBIT_CENTER := Vector2(384.0, 560.0)
const ORBIT_RADII := Vector2(246, 95)
const SEAM: Array[Vector2] = [Vector2(214.6, 423.2), Vector2(167.5, 494.1), Vector2(600.5, 494.1), Vector2(553.4, 423.2)]
## Region of the frame shown when fitted into a box: the closed chest, or
## the open one with its lid up.
const CLOSED_BOX := Rect2(160, 336, 448, 354)
const OPEN_BOX := Rect2(160, 173, 448, 517)

## The 3D layers (rendered at 1.5x the frame) and where they sit in it.
## (the opening's frames load when a chest is about to open: load_lids).
const LID_PATH := "res://assets/vault/chest3d/lid_%02d.png"
const LID_FRAMES := 14
static var _lids: Dictionary[int, Texture2D] = {}
## Lid angle (degrees) of each frame; the open lid stands at LID_OPEN_DEG.
const LID_STEP_DEG := 8.0
const LID_OPEN_DEG := 98
const CHEST_RECT := Rect2(152.67, 169.33, 615.33, 528.0)
const LOCK_TEXTURE := preload("res://assets/vault/chest3d/lock.png")
const LOCK_RECT := Rect2(324.0, 500.67, 120.0, 123.33)
const SHACKLE_TEXTURE := preload("res://assets/vault/chest3d/shackle.png")
const SHACKLE_RECT := Rect2(350.0, 455.33, 68.0, 75.33)
## The padlock's scale about its hook (the top of its shackle, where it
## hangs from the lid's hasp).
const LOCK_SCALE := 1.0
const LOCK_HOOK := Vector2(384.0, 468.0)
## Where the shackle's left leg meets the lock (it swings open about it).
const SHACKLE_PIVOT := Vector2(363.1, 521.8)
## How far the unhooked padlock falls (frame px) at lock_drop 1.
const LOCK_FALL := 340.0
## The premium chest's glints (frame space, Figma "Premium chain chest"):
## on the front chains, the gold corners and the bottom rim; each twinkles
## in turn. Their sizes are the design's.
const GLINTS: Array[Vector3] = [Vector3(262, 580, 16), Vector3(538, 580, 16), Vector3(176, 515, 18), Vector3(587, 588, 14), Vector3(308, 670, 12)]
## The flare on the lock's gem, and the gem's centre (padlock space).
const GEM_FLARE := Vector3(370, 555, 30)
const GEM := Vector2(384.0, 571.3)
const GLINT_GOLD := Color(1.0, 0.86, 0.5)
const GLINT_TEAL := Color(0.55, 1.0, 0.94)

static var _soft: Texture2D

## The animated state (all 0..1 unless noted).
var lid: float = LID_CLOSED:
	set(value):
		lid = value
		queue_redraw()
var shackle: float = 0.0:
	set(value):
		shackle = value
		queue_redraw()
## The padlock falling away (0..1, with gravity).
var lock_drop: float = 0.0:
	set(value):
		lock_drop = value
		queue_redraw()
## The shackle swinging open about its left leg (radians, negative opens).
var shackle_swing: float = 0.0:
	set(value):
		shackle_swing = value
		queue_redraw()
## The padlock's opacity (it fades as it falls away).
var lock_fade: float = 1.0:
	set(value):
		lock_fade = value
		queue_redraw()
## Radians.
var lock_turn: float = 0.0:
	set(value):
		lock_turn = value
		queue_redraw()
var rays: float = 0.0:
	set(value):
		rays = value
		queue_redraw()
var bloom: float = 0.0:
	set(value):
		bloom = value
		queue_redraw()
var aura: float = 0.0:
	set(value):
		aura = value
		queue_redraw()
var gem_glow: float = 0.32:
	set(value):
		gem_glow = value
		queue_redraw()
var leaks: float = 0.0:
	set(value):
		leaks = value
		queue_redraw()
## The spark's brightness and how far round its loop it is.
var orbit: float = 0.0:
	set(value):
		orbit = value
		queue_redraw()
var orbit_turn: float = 0.0:
	set(value):
		orbit_turn = value
		queue_redraw()
## Frame-space nudge of the whole chest (the lift and the shake).
var nudge: Vector2 = Vector2.ZERO:
	set(value):
		nudge = value
		queue_redraw()
## The premium glints twinkling over the chest (0 off: icons, still art).
var glints: float = 0.0:
	set(value):
		glints = value
		queue_redraw()
## Which part of the frame to fit into the control.
var view: Rect2 = OPEN_BOX:
	set(value):
		view = value
		queue_redraw()
## Sit the chest at the bottom of the control (not centred), so it rests
## close to what comes below it.
var align_bottom: bool = false:
	set(value):
		align_bottom = value
		queue_redraw()
## The beams sway gently while they shine.
var _time: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The idle glow and glints are drawn this often (the whole screen is
## painted again each time): smooth enough, half the work at 60 or 90 Hz.
const IDLE_REDRAWS_PER_SECOND := 30.0
var _since_redraw := 0.0


func _process(delta: float) -> void:
	if (rays > 0.01 or glints > 0.01) and is_visible_in_tree():
		_time += delta
		_since_redraw += delta
		if _since_redraw >= 1.0 / IDLE_REDRAWS_PER_SECOND - 0.002:
			_since_redraw = 0.0
			queue_redraw()


## Where frame point [param frame_point] lands in this control.
func to_local_point(frame_point: Vector2) -> Vector2:
	return _fit() * frame_point


func get_scale_factor() -> float:
	return _fit().get_scale().x


func _fit() -> Transform2D:
	var fit := fit_transform(view, size)
	if align_bottom:
		fit.origin.y = size.y - view.end.y * fit.get_scale().y
	return fit


func _draw() -> void:
	paint(self, _state(), _fit())


func _state() -> Dictionary:
	return {"lid": lid, "shackle": shackle, "lock_drop": lock_drop, "lock_turn": lock_turn, "shackle_swing": shackle_swing, "lock_fade": lock_fade, "rays": rays, "bloom": bloom, "aura": aura, "gem_glow": gem_glow, "leaks": leaks, "orbit": orbit, "orbit_turn": orbit_turn, "nudge": nudge, "time": _time, "glints": glints}


## Maps frame region [param region] into a box of [param box_size], centred.
static func fit_transform(region: Rect2, box_size: Vector2) -> Transform2D:
	var scale := minf(box_size.x / region.size.x, box_size.y / region.size.y)
	var offset := (box_size - region.size * scale) * 0.5 - region.position * scale
	return Transform2D(0.0, Vector2.ONE * scale, 0.0, offset)


## Draws the chest on [param canvas], [param xform] mapping the design's
## frame into it. [param state]: see [method _state]; missing keys mean a
## closed, quiet chest. "tint" dims it (a chest still locked away).
static func paint(canvas: CanvasItem, state: Dictionary, xform: Transform2D) -> void:
	canvas.draw_set_transform_matrix(xform)
	var tint: Color = state.get("tint", Color.WHITE)
	var nudge: Vector2 = state.get("nudge", Vector2.ZERO)
	var lid_angle: float = state.get("lid", LID_CLOSED)
	var time: float = state.get("time", 0.0)
	var aura := float(state.get("aura", 0.0))
	_soft_ellipse(canvas, ORBIT_CENTER + Vector2(0, -130), Vector2(269, 270) * 1.25, Color(0.937, 0.702, 0.31, 0.18 * 1.6 * aura))
	_soft_ellipse(canvas, ORBIT_CENTER, Vector2(240, 150) * 1.25, Color(0.604, 0.322, 0.933, 0.14 * 1.6 * aura))
	canvas.draw_texture_rect(lid_frame(lid_angle), Rect2(CHEST_RECT.position + nudge, CHEST_RECT.size), false, tint)
	# Light pouring out of the open box.
	var bloom: float = state.get("bloom", 0.0)
	if bloom > 0.0:
		_soft_ellipse(canvas, MOUTH + Vector2(0, -80) + nudge, Vector2(151, 125) * 1.5, Color(1.0, 0.773, 0.369, 0.35 * bloom))
		_soft_ellipse(canvas, MOUTH + Vector2(0, -4) + nudge, Vector2(181, 55) * 1.4, Color(1.0, 0.941, 0.627, 0.8 * bloom))
	var rays: float = state.get("rays", 0.0)
	if rays > 0.0:
		_draw_light(canvas, rays, time, nudge)
	var leaks: float = state.get("leaks", 0.0)
	if leaks > 0.0:
		_draw_seam(canvas, leaks * 0.45 * 1.6, nudge)
	_paint_lock(canvas, state, xform, nudge, tint)
	canvas.draw_set_transform_matrix(xform)
	var glints: float = state.get("glints", 0.0)
	if glints > 0.0 and tint == Color.WHITE:
		_draw_glints(canvas, glints, time, nudge)
	var orbit: float = state.get("orbit", 0.0)
	if orbit > 0.0:
		_draw_spark(canvas, orbit, float(state.get("orbit_turn", 0.0)))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


## The padlock, small, hanging from its hook: it jiggles (lock_turn) as the
## key turns, the shackle clicks up and swings open, then the whole padlock
## unhooks, tips and falls away, fading (lock_drop, lock_fade).
static func _paint_lock(canvas: CanvasItem, state: Dictionary, xform: Transform2D, nudge: Vector2, tint: Color) -> void:
	var fade := clampf(float(state.get("lock_fade", 1.0)), 0.0, 1.0)
	if fade <= 0.0:
		return
	var drop := clampf(float(state.get("lock_drop", 0.0)), 0.0, 1.0)
	var hook := LOCK_HOOK + nudge + Vector2(drop * 40.0, LOCK_FALL * drop * drop)
	var lock := xform * Transform2D(float(state.get("lock_turn", 0.0)), hook) * Transform2D(0.0, Vector2.ONE * LOCK_SCALE, 0.0, Vector2.ZERO) * Transform2D(0.0, -LOCK_HOOK)
	var color := Color(tint, tint.a * fade)
	var glow: float = state.get("gem_glow", 0.0)
	canvas.draw_set_transform_matrix(lock)
	if glow > 0.0 and tint == Color.WHITE:
		_soft_ellipse(canvas, GEM, Vector2(76, 76) * 1.3, Color(1.0, 0.773, 0.369, 0.45 * glow * fade))
		_soft_ellipse(canvas, GEM, Vector2(65, 64.5) * 1.2, Color(0.28, 0.9, 0.85, 0.5 * glow * fade))
	# The shackle: up by "shackle", swung open about its left leg.
	var lift := Vector2(0, -16.0 * float(state.get("shackle", 0.0)))
	canvas.draw_set_transform_matrix(lock * Transform2D(float(state.get("shackle_swing", 0.0)), SHACKLE_PIVOT + lift) * Transform2D(0.0, -SHACKLE_PIVOT))
	canvas.draw_texture_rect(SHACKLE_TEXTURE, SHACKLE_RECT, false, color)
	canvas.draw_set_transform_matrix(lock)
	canvas.draw_texture_rect(LOCK_TEXTURE, LOCK_RECT, false, color)
	var glints: float = state.get("glints", 0.0)
	if glints > 0.0 and tint == Color.WHITE:
		var flare := _twinkle(float(state.get("time", 0.0)), 1.3, 0.0)
		Sparkle.draw(canvas, Vector2(GEM_FLARE.x, GEM_FLARE.y), GEM_FLARE.z * 0.75 * (0.6 + 0.4 * flare), Color(GLINT_TEAL, glints * fade * (0.35 + 0.65 * flare)))


## The chest frame for lid angle [param angle] (LID_CLOSED .. LID_OPEN, a
## little past open while it overshoots).
static func lid_frame(angle: float) -> Texture2D:
	var open := (angle - LID_CLOSED) / (LID_OPEN - LID_CLOSED)
	var index := roundi(open * LID_OPEN_DEG / LID_STEP_DEG)
	index = clampi(index, 0, LID_FRAMES - 1)
	if not _lids.has(index):
		var path := LID_PATH % index
		var asked := ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		_lids[index] = (ResourceLoader.load_threaded_get(path) if asked else load(path)) as Texture2D
	return _lids[index]


## Starts loading every frame of the opening lid in the background.
static func load_lids() -> void:
	for index: int in LID_FRAMES:
		if not _lids.has(index):
			ResourceLoader.load_threaded_request(LID_PATH % index)


## Lets go of the frames in between (about 35 MB); the closed and the open
## chest are also icons, so they stay.
static func free_lids() -> void:
	for index: int in LID_FRAMES:
		if index != 0 and index != roundi(LID_OPEN_DEG / LID_STEP_DEG):
			lid_frame_forget(index)


static func lid_frame_forget(index: int) -> void:
	var path := LID_PATH % index
	if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		# Asked for but never drawn: taken so it is freed too.
		ResourceLoader.load_threaded_get(path)
	_lids.erase(index)


## The light in the open box: a warm glow that breathes (one breath every
## BREATH seconds) with a bright core at the mouth, and golden sparkles
## drifting up out of it and fading. Soft and round: no beams.
static func _draw_light(canvas: CanvasItem, strength: float, time: float, nudge: Vector2) -> void:
	var mouth := MOUTH + nudge
	var breath := 0.82 + 0.18 * sin(time * TAU / BREATH)
	_soft_ellipse(canvas, mouth + Vector2(0, -110), Vector2(250, 200), Color(LIGHT_GOLD, 0.42 * strength * breath))
	_soft_ellipse(canvas, mouth + Vector2(0, -40), Vector2(200, 110), Color(LIGHT_GOLD, 0.5 * strength * breath))
	_soft_ellipse(canvas, mouth, Vector2(190, 46), Color(LIGHT_CORE, 0.75 * strength * breath))
	for index: int in SPARKS:
		# Each spark has its own lane, speed and start (a fixed pseudo-random spread).
		var lane := fposmod(index * 0.618034, 1.0) - 0.5
		var period := 1.6 + fposmod(index * 0.37, 1.0) * 1.2
		var age := fposmod(time / period + index * 0.29, 1.0)
		var drift := sin(time * 1.3 + index) * 14.0 * age
		var point := mouth + Vector2(lane * 300.0 + drift, -age * SPARK_RISE)
		var alpha := strength * sin(age * PI) * (0.55 + 0.45 * fposmod(index * 0.53, 1.0))
		var radius := 2.5 + 2.5 * fposmod(index * 0.71, 1.0)
		_soft_ellipse(canvas, point, Vector2.ONE * radius * 4.0, Color(1.0, 0.75, 0.32, 0.5 * alpha))
		canvas.draw_circle(point, radius, Color(1.0, 0.95, 0.75, alpha))


## Each glint pops (grows and fades) in turn, so the chest catches the
## light here and there rather than blinking all at once.
static func _draw_glints(canvas: CanvasItem, strength: float, time: float, nudge: Vector2) -> void:
	for index: int in GLINTS.size():
		var glint := GLINTS[index]
		var pop := _twinkle(time, 2.6, index / float(GLINTS.size()))
		if pop > 0.02:
			Sparkle.draw(canvas, Vector2(glint.x, glint.y) + nudge, glint.z * 0.9 * pop, Color(GLINT_GOLD, strength * pop))


## 0..1 pulse: a quick pop once every [param period] seconds, [param phase]
## (0..1) of the way round.
static func _twinkle(time: float, period: float, phase: float) -> float:
	var at := fposmod(time / period + phase, 1.0)
	return sin(clampf(at / 0.22, 0.0, 1.0) * PI)


static func _draw_seam(canvas: CanvasItem, alpha: float, nudge: Vector2) -> void:
	var line := PackedVector2Array()
	for point: Vector2 in SEAM:
		line.append(point + nudge)
	var color := Color("FFE5A0")
	for pass_index: int in 3:
		var width := [14.0, 7.0, 2.5][pass_index] as float
		var a := alpha * ([0.18, 0.35, 1.0][pass_index] as float)
		canvas.draw_polyline(line, Color(color, minf(a, 1.0)), width, true)


static func _draw_spark(canvas: CanvasItem, alpha: float, turn: float) -> void:
	for step: int in 9:
		var t := turn - step * 0.018
		var angle := TAU * t
		var point := ORBIT_CENTER + Vector2(cos(angle) * ORBIT_RADII.x, sin(angle) * ORBIT_RADII.y)
		var fade := 1.0 - step / 9.0
		canvas.draw_circle(point, 3.0 + 5.0 * fade, Color(1.0, 0.85, 0.4, 0.25 * alpha * fade))
		if step == 0:
			_soft_ellipse(canvas, point, Vector2(34, 34), Color(1.0, 0.9, 0.5, 0.6 * alpha))
			canvas.draw_circle(point, 5.0, Color(1.0, 0.98, 0.85, alpha))


## A white radial glow (transparent at the edge); tint it with modulate.
static func soft_texture() -> Texture2D:
	if _soft == null:
		_soft_ellipse(null, Vector2.ZERO, Vector2.ZERO, Color(0, 0, 0, 0))
	return _soft


## A soft-edged glowing ellipse (a radial gradient), [param radii] its reach.
static func _soft_ellipse(canvas: CanvasItem, center: Vector2, radii: Vector2, color: Color) -> void:
	if _soft == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(1, 1, 1, 0))
		gradient.add_point(0.45, Color(1, 1, 1, 0.45))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(0.5, 0.0)
		texture.width = 128
		texture.height = 128
		_soft = texture
	if canvas == null or color.a <= 0.0:
		return
	canvas.draw_texture_rect(_soft, Rect2(center - radii, radii * 2.0), false, color)
