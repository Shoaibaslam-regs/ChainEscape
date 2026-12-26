class_name ClothBanner
extends Control
## A cloth banner hanging from a gold bar: what is put on its [member face]
## is printed on the cloth. Touching it pokes it, dragging pulls it about;
## it waves and comes to rest straight (ClothNet, worked out on another
## thread). At rest nothing is worked out; the picture is painted once, or
## again and again while [member live] (a moving frame or plate on it).

## A tap (not a drag) on the cloth.
signal tapped

const SHADER := preload("res://assets/shaders/cloth_banner.gdshader")
const K := DesignKit.K
## The picture is painted a little larger, to stay sharp on big phones.
const SHARP := 1.5
const MESH := Vector2i(18, 40)
const MOST_STEPS := 6
## The frames' own effects step 24 to 30 times a second.
const REPAINT_SECONDS := 0.03
const NOTCH := 18.0
const DRAG_FROM := 5.0
const SCALES := "res://assets/tiers/scales.webp"
## Cut-diamond facets: [corners, white (or deep blue) and how much], on a
## cloth 134.4 x 284.2.
const FACET_CLOTH := Vector2(134.4, 284.2)
const FACETS: Array[Array] = [
	[[Vector2(5.4, 3.4), Vector2(67.2, 3.4), Vector2(36.3, 48.3)], 0.38],
	[[Vector2(67.2, 3.4), Vector2(129, 3.4), Vector2(98.1, 48.3)], 0.17],
	[[Vector2(2, 8.5), Vector2(36.3, 48.3), Vector2(2, 113.7)], 0.19],
	[[Vector2(132.4, 8.5), Vector2(132.4, 113.7), Vector2(98.1, 48.3)], -0.08],
	[[Vector2(2, 113.7), Vector2(36.3, 48.3), Vector2(48.4, 176.2)], 0.10],
	[[Vector2(132.4, 113.7), Vector2(98.1, 48.3), Vector2(86, 176.2)], 0.22],
	[[Vector2(2, 113.7), Vector2(48.4, 176.2), Vector2(2, 227.4)], -0.08],
	[[Vector2(132.4, 113.7), Vector2(132.4, 227.4), Vector2(86, 176.2)], 0.12],
	[[Vector2(48.4, 176.2), Vector2(86, 176.2), Vector2(67.2, 250)], 0.21],
	[[Vector2(2, 227.4), Vector2(48.4, 176.2), Vector2(67.2, 250), Vector2(2, 275.7)], 0.12],
	[[Vector2(132.4, 227.4), Vector2(86, 176.2), Vector2(67.2, 250), Vector2(132.4, 275.7)], -0.08],
]
## The padlock hanging from the tip swings a little behind the cloth.
const LOCK_PULL := 90.0
const LOCK_CALM := 6.0
const LINK_LIGHT := Color("E8B04C")
const LINK_DARK := Color("C98A1E")

## Reduce motion: the cloth stays still.
static var calm := false
## How a new look comes in: "dye" (flows down, a light on its front) or
## "roll" (a new cloth unrolls from the bar over the old one).
static var change_style := "roll"
static var _meshes: Dictionary[Vector2i, ArrayMesh] = {}

## The face has something moving on it (not for reduced motion).
var live := false:
	set(value):
		live = value
		if live and AnimatedFrame.animate and not calm:
			_repaint.start()
		else:
			_repaint.stop()

## Put the banner's words and pictures here (design pixels x K).
var face := Control.new()

var _cloth := Vector2.ZERO
## Held here: what is drawn must stay in memory.
var _scales: Texture2D
var _net: ClothNet
var _window := SubViewport.new()
var _sheet := Control.new()
var _chains := Control.new()
var _paint := ShaderMaterial.new()
var _job := -1
var _repaint := Timer.new()
## The chains as they hang in this picture (the net itself may already be
## moving on, on its thread).
var _chain_lines: Array[Array] = []
var _spare := 0.0
var _pressed_at := Vector2.INF
var _lock: TextureRect
var _lock_turn := 0.0
var _lock_speed := 0.0
var _dragging := false
## The cloth's look; while it changes (see [method change_look]), the old
## one under it, how far the new one has come in (0 to 1) and where the
## light crossing it is (-1: none).
var _look: Array = []
var _old_look: Array = []
var _mix := 1.0
var _sweep := -1.0
var _change: Tween
var _rolling := false
## Drawn over the face's words and pictures: the roll and its shadow.
var _roll_layer: Control


## [param cloth]: width and height in design pixels; [param look]:
## [top colour, bottom colour, edge, stitches, words, soft words, and for
## some {"middle": [[where, colour]...], "stitch": how much, "pattern":
## "facets" or "scales", "strength"}].
func _init(cloth: Vector2, look: Array, one_chain: bool = false) -> void:
	_cloth = cloth
	_net = ClothNet.new(cloth, one_chain)
	_note_chains()
	custom_minimum_size = cloth * K
	size = cloth * K
	mouse_filter = Control.MOUSE_FILTER_STOP
	_window.name = "ClothPicture"
	_window.transparent_bg = true
	_window.disable_3d = true
	_window.gui_disable_input = true
	_window.size = Vector2i((cloth * K * SHARP).ceil())
	_window.size_2d_override = Vector2i((cloth * K).ceil())
	_window.size_2d_override_stretch = true
	_window.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_window)
	face.name = "Face"
	face.size = cloth * K
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.theme = GameTheme.get_theme()
	_look = look
	face.draw.connect(_draw_cloth)
	_window.add_child(face)
	_chains.name = "Chains"
	_chains.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chains.draw.connect(_draw_chains)
	add_child(_chains)
	_sheet.name = "Sheet"
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.shader = SHADER
	_paint.set_shader_parameter("unit", K)
	_paint.set_shader_parameter("cloth_size", cloth)
	_paint.set_shader_parameter("points", _net.pos)
	_sheet.material = _paint
	_sheet.draw.connect(func() -> void: _sheet.draw_mesh(_mesh(), _window.get_texture()))
	add_child(_sheet)
	# The shader moves the mesh far from where it was drawn.
	RenderingServer.canvas_item_set_custom_rect(_sheet.get_canvas_item(), true, Rect2(-cloth * K, cloth * K * 3.0))
	_repaint.wait_time = REPAINT_SECONDS
	_repaint.timeout.connect(func() -> void:
		if is_visible_in_tree():
			_window.render_target_update_mode = SubViewport.UPDATE_ONCE)
	add_child(_repaint)
	set_process(false)


func _exit_tree() -> void:
	_finish_job()


func get_look() -> Array:
	return _look


## Paints the face again (its words or pictures changed).
func refresh() -> void:
	face.queue_redraw()
	_window.render_target_update_mode = SubViewport.UPDATE_ONCE


func is_repainting() -> bool:
	return not _repaint.is_stopped()


func get_net() -> ClothNet:
	_finish_job()
	return _net


## Hangs a small padlock from the cloth's tip ([param width] design pixels).
func hang_lock(texture: Texture2D, width: float) -> void:
	_lock = DesignKit.picture(texture)
	_lock.name = "Padlock"
	_lock.size = Vector2(width, width * texture.get_height() / texture.get_width()) * K
	_lock.pivot_offset = Vector2(_lock.size.x * 0.5, 0.0)
	var ring := Control.new()
	ring.name = "Ring"
	ring.show_behind_parent = true
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.position = _lock.pivot_offset
	ring.draw.connect(func() -> void:
		var radius := width * 0.1 * K
		ring.draw_circle(Vector2(0, radius * 0.5), radius, Color("3B2405"), true, -1.0, true)
		ring.draw_arc(Vector2(0, radius * 0.5), radius, 0.0, TAU, 24, Color("F2C254"), 1.3 * K, true))
	_lock.add_child(ring)
	add_child(_lock)
	_swing_lock(0.0)


func get_lock() -> TextureRect:
	return _lock


func _swing_lock(delta: float) -> void:
	var tip := _net.spot_at(Vector2(0.5, (_cloth.y - NOTCH - 3.0) / _cloth.y))
	var above := _net.spot_at(Vector2(0.5, 0.7))
	_lock.position = tip * K - _lock.pivot_offset
	var wanted := clampf((tip - above).angle() - PI * 0.5, -1.0, 1.0)
	if delta <= 0.0 or not _net.awake:
		_lock_turn = wanted
		_lock_speed = 0.0
	else:
		_lock_speed += ((wanted - _lock_turn) * LOCK_PULL - _lock_speed * LOCK_CALM) * delta
		_lock_turn += _lock_speed * delta
	_lock.rotation = _lock_turn


func _note_chains() -> void:
	_chain_lines.clear()
	for index: int in _net.ring_count():
		_chain_lines.append(_net.ring_line(index))


## A breath of wind, e.g. when the screen opens.
func gust(side: float, strength: float = 1.0) -> void:
	if calm:
		return
	_finish_job()
	_net.gust(side, strength)
	_wake()


func poke(at: Vector2) -> void:
	if calm:
		return
	_finish_job()
	_net.poke(at)
	_wake()


# --- Touch --------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = (event as InputEventMouseButton).position / K
		if (event as InputEventMouseButton).pressed:
			_pressed_at = at
			_dragging = false
		elif _pressed_at != Vector2.INF:
			var pressed_at := _pressed_at
			_pressed_at = Vector2.INF
			if _dragging:
				_let_go()
			else:
				poke(pressed_at)
				tapped.emit()
		accept_event()
	elif event is InputEventMouseMotion and _pressed_at != Vector2.INF:
		var by: Vector2 = (event as InputEventMouseMotion).position / K - _pressed_at
		if not _dragging and by.length() > DRAG_FROM:
			_dragging = true
			if not calm:
				_finish_job()
				_net.grab(_pressed_at)
		if _dragging and not calm:
			_finish_job()
			_net.pull(_pressed_at, by)
			_wake()
		accept_event()


func _let_go() -> void:
	_dragging = false
	if not calm:
		_finish_job()
		_net.release()
		_wake()


func _notification(what: int) -> void:
	# The phone took the touch away (a call, the app put aside).
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_VISIBILITY_CHANGED:
		_pressed_at = Vector2.INF
		if _dragging:
			_let_go()


# --- Moving ---------------------------------------------------------------------

func _wake() -> void:
	if not is_processing():
		_spare = 0.0
		set_process(true)


func _process(delta: float) -> void:
	_finish_job()
	_paint.set_shader_parameter("points", _net.pos)
	_note_chains()
	_chains.queue_redraw()
	if _lock != null:
		_swing_lock(minf(delta, 0.034))
	if not _net.awake or not is_visible_in_tree():
		set_process(false)
		return
	FramePacer.wake(0.2)
	_spare += minf(delta, 0.034)
	var steps := mini(int(_spare / ClothNet.STEP), MOST_STEPS)
	if steps > 0:
		_spare -= steps * ClothNet.STEP
		_job = WorkerThreadPool.add_task(_net.advance.bind(steps), true, "Cloth banner")


## Nobody may read or push the net while a thread works on it.
func _finish_job() -> void:
	if _job != -1:
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1


# --- Looks ------------------------------------------------------------------------

## The banner's outline: round shoulders, a V cut at the bottom.
static func outline(cloth: Vector2, inset: float, notch: float) -> PackedVector2Array:
	var line := PackedVector2Array()
	var left := inset
	var right := cloth.x - inset
	var top := inset
	var bottom := cloth.y - inset * 1.3
	var corner := 8.0 - inset * 0.5
	for k: int in 6:
		var turn := PI + PI * 0.5 * k / 5.0
		line.append(Vector2(left + corner, top + corner) + Vector2.from_angle(turn) * corner)
	for k: int in 6:
		var turn := -PI * 0.5 + PI * 0.5 * k / 5.0
		line.append(Vector2(right - corner, top + corner) + Vector2.from_angle(turn) * corner)
	line.append(Vector2(right, bottom))
	line.append(Vector2(cloth.x * 0.5, bottom - notch))
	line.append(Vector2(left, bottom))
	for k: int in line.size():
		line[k] *= K
	return line


## Dyes the cloth in [param look] over [param seconds]: the new colours
## come in softly from the top while a band of light runs down the cloth
## and it sways; its words take the new colour too.
## [param refill]: gets an empty face for new words and pictures; they come in
## with the new cloth, the old ones going away under it (a new player).
func change_look(look: Array, seconds: float = 1.6, refill: Callable = Callable()) -> void:
	if _change != null:
		_change.kill()
	var old_part: Control = null
	var old_inner: Control = null
	var new_part: Control = null
	if refill.is_valid():
		old_part = _part("OldFace")
		old_inner = _part("Inner")
		old_part.add_child(old_inner)
		for node: Node in face.get_children():
			if node != _roll_layer:
				node.reparent(old_inner, false)
		face.add_child(old_part)
		new_part = _part("NewFace")
		var new_inner := _part("Inner")
		new_part.add_child(new_inner)
		face.add_child(new_part)
		refill.call(new_inner)
		new_part.size.y = 0.0
	_old_look = _look
	_look = look
	var old_words: Color = _old_look[4]
	var new_words: Color = look[4]
	var words: Array[Control] = []
	for node: Node in face.find_children("*", "Control", true, false) if not refill.is_valid() else []:
		var label := node as Label
		if label != null and label.get_theme_color("font_color").is_equal_approx(old_words):
			words.append(label)
	if calm or seconds <= 0.0:
		if old_part != null:
			old_part.queue_free()
			new_part.size.y = face.size.y
		_mix = 1.0
		_sweep = -1.0
		for label: Control in words:
			label.add_theme_color_override("font_color", new_words)
		refresh()
		return
	_rolling = change_style == "roll"
	if _rolling:
		_roll_layer = Control.new()
		_roll_layer.name = "Roll"
		_roll_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_roll_layer.size = face.size
		_roll_layer.draw.connect(_draw_roll)
		face.add_child(_roll_layer)
	gust(1.0, 0.6)
	_change = create_tween()
	_change.tween_method(func(t: float) -> void:
		_mix = t
		_sweep = _front()
		# Each word turns as the new colour flows past it.
		var front := _front()
		if _roll_layer != null:
			_roll_layer.queue_redraw()
		if new_part != null:
			# Above the roll the new face, below it the old one.
			var cut := clampf(front, 0.0, 1.0) * face.size.y
			new_part.size.y = cut
			old_part.position.y = cut
			old_part.size.y = face.size.y - cut
			old_inner.position.y = -cut
		for label: Control in words:
			var at := (label.get_global_rect().get_center().y - face.get_global_rect().position.y) / maxf(face.size.y, 1.0)
			var edge := 0.012 if _rolling else 0.08
			label.add_theme_color_override("font_color", old_words.lerp(new_words, smoothstep(-edge, edge, front - at)))
		FramePacer.wake(0.2)
		refresh(), 0.0, 1.0, seconds).set_trans(Tween.TRANS_LINEAR)
	_change.tween_callback(func() -> void:
		if old_part != null:
			old_part.queue_free()
			new_part.size.y = face.size.y
		if _roll_layer != null:
			_roll_layer.queue_free()
			_roll_layer = null
		_rolling = false
		_mix = 1.0
		_sweep = -1.0
		_old_look = []
		refresh())


## A clipping layer the size of the face.
func _part(node_name: String) -> Control:
	var part := Control.new()
	part.name = node_name
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	part.clip_contents = true
	part.size = face.size
	return part


func _draw_cloth() -> void:
	var shape := outline(_cloth, 0.9, NOTCH)
	if _mix < 1.0 and not _old_look.is_empty():
		_paint_look(shape, _old_look, 1.0)
		_paint_look(shape, _look, clampf(_front(), 0.0, 1.0), true)
	else:
		_paint_look(shape, _look, 1.0)
	if _sweep > -0.2 and _sweep < 1.2 and not _rolling:
		_draw_sweep(shape)


## Where the new colour has flowed down to (0 top, 1 bottom).
func _front() -> float:
	if _rolling:
		return lerpf(0.0, 1.06, ease(_mix, -1.8))
	return lerpf(-0.18, 1.18, ease(_mix, -1.6))


## The new cloth's rolled-up end, just below where it has unrolled to, and
## its shadow on the old cloth.
func _draw_roll() -> void:
	var shape := outline(_cloth, 0.9, NOTCH)
	var wide := _cloth.x * K
	var tall := _cloth.y * K
	var y := _front() * tall
	var thick := 16.0 * K
	var fade := clampf((1.06 - _front()) / 0.08, 0.0, 1.0)
	# The shadow it casts on the old cloth.
	for part: PackedVector2Array in Geometry2D.intersect_polygons(shape, PackedVector2Array([Vector2(0, y), Vector2(wide, y), Vector2(wide, y + thick * 2.2), Vector2(0, y + thick * 2.2)])):
		var colours := PackedColorArray()
		for point: Vector2 in part:
			colours.append(Color(0, 0, 0, 0.3 * fade * clampf(1.0 - (point.y - y) / (thick * 2.2), 0.0, 1.0)))
		_roll_layer.draw_polygon(part, colours)
	# The roll: the new cloth's colours, shaded round, a light along its top.
	var base: Color = (_look[0] as Color).lerp(_look[1], clampf(_front(), 0.0, 1.0))
	var rows := [[0.0, base.darkened(0.35)], [0.3, base.lightened(0.25)], [0.45, base.lightened(0.45)], [0.7, base], [1.0, base.darkened(0.5)]]
	var top := y - thick * 0.5
	for index: int in rows.size() - 1:
		var a: float = top + float(rows[index][0]) * thick
		var b: float = top + float(rows[index + 1][0]) * thick
		for part: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array([Vector2(-2.0 * K, a), Vector2(wide + 2.0 * K, a), Vector2(wide + 2.0 * K, b), Vector2(-2.0 * K, b)]), PackedVector2Array([Vector2(-2.0 * K, -tall), Vector2(wide + 2.0 * K, -tall), Vector2(wide + 2.0 * K, tall * 0.94), Vector2(wide * 0.5, tall * 0.94 + 0.0), Vector2(-2.0 * K, tall * 0.94)])):
			var colours := PackedColorArray()
			for point: Vector2 in part:
				var c: Color = (rows[index][1] as Color).lerp(rows[index + 1][1], clampf((point.y - a) / maxf(b - a, 0.001), 0.0, 1.0))
				colours.append(Color(c, fade))
			_roll_layer.draw_polygon(part, colours)
	# Its gold edge, like the cloth's.
	_roll_layer.draw_line(Vector2(-2.0 * K, top + thick), Vector2(wide + 2.0 * K, top + thick), Color(_look[2] as Color, fade * 0.9), 1.2 * K, true)


## A soft slanted band of light across the cloth at [member _sweep] (0 top,
## 1 bottom).
func _draw_sweep(shape: PackedVector2Array) -> void:
	var wide := _cloth.x * K
	var tall := _cloth.y * K
	var mid := _sweep * tall
	var half := tall * 0.07
	var slant := wide * 0.06
	var glow := Color(1, 1, 1, 0.42 * sin(clampf((_sweep + 0.18) / 1.36, 0.0, 1.0) * PI))
	for side: float in [-1.0, 1.0]:
		var near := mid
		var far := mid + side * half
		var quad := PackedVector2Array([Vector2(0, near + slant), Vector2(wide, near - slant), Vector2(wide, far - slant), Vector2(0, far + slant)])
		for part: PackedVector2Array in Geometry2D.intersect_polygons(shape, quad):
			var colours := PackedColorArray()
			for point: Vector2 in part:
				# How far from the band's middle line, across the slant.
				var line_y := near + slant - (point.x / wide) * slant * 2.0
				colours.append(Color(glow, glow.a * clampf(1.0 - absf(point.y - line_y) / half, 0.0, 1.0)))
			face.draw_polygon(part, colours)


## The cloth in [param look], at [param alpha]. [param fading_in]: the new
## look comes in from the top a little ahead of the bottom.
func _paint_look(shape: PackedVector2Array, look: Array, alpha: float, fading_in := false) -> void:
	var tall := _cloth.y * K
	var fade := func(colour: Color, y: float) -> Color:
		var a := alpha
		if fading_in:
			a = smoothstep(0.0, 1.0, (_front() - y / tall) / (0.004 if _rolling else 0.16) + 0.5)
		return Color(colour, colour.a * a)
	var more: Dictionary = look[6] if look.size() > 6 else {}
	var stops: Array = [[0.0, look[0]]] + Array(more.get("middle", [])) + [[1.0, look[1]]]
	# One band between every two colours.
	for index: int in stops.size() - 1:
		var from: float = stops[index][0] * _cloth.y * K
		var to: float = stops[index + 1][0] * _cloth.y * K
		var wide := _cloth.x * K
		var bands: Array[PackedVector2Array] = [shape]
		if stops.size() > 2 or fading_in:
			# Flowing in: thin strips, so the soft front stays soft.
			var cuts := maxi(ceili((to - from) / (tall / 40.0)), 1) if fading_in else 1
			bands = []
			for cut: int in cuts:
				var top := lerpf(from, to, float(cut) / cuts)
				var low := lerpf(from, to, float(cut + 1) / cuts)
				bands.append_array(Geometry2D.intersect_polygons(shape, PackedVector2Array([Vector2(0, top), Vector2(wide, top), Vector2(wide, low), Vector2(0, low)])))
		for band: PackedVector2Array in bands:
			var colours := PackedColorArray()
			for point: Vector2 in band:
				colours.append(fade.call((stops[index][1] as Color).lerp(stops[index + 1][1], clampf((point.y - from) / (to - from), 0.0, 1.0)), point.y))
			face.draw_polygon(band, colours)
	_draw_pattern(shape, String(more.get("pattern", "")), float(more.get("strength", 1.0)), alpha)
	var rim := shape.duplicate()
	rim.append(rim[0])
	face.draw_polyline(rim, Color(look[2] as Color, alpha), 1.6 * K, true)
	var stitches := outline(_cloth, 6.0, NOTCH)
	stitches.append(stitches[0])
	face.draw_polyline(stitches, Color(look[3] as Color, float(more.get("stitch", 0.5)) * alpha), 1.0 * K, true)


func _draw_pattern(shape: PackedVector2Array, pattern: String, strength: float, alpha: float = 1.0) -> void:
	if pattern == "facets":
		var grow := _cloth / FACET_CLOTH * K
		for facet: Array in FACETS:
			var corners := PackedVector2Array()
			for corner: Vector2 in facet[0]:
				corners.append(corner * grow)
			var much: float = facet[1]
			face.draw_colored_polygon(corners, Color(1, 1, 1, much * strength * alpha) if much > 0.0 else Color(Color("0B4A78"), -much * alpha))
	elif pattern == "scales":
		if _scales == null:
			_scales = load(SCALES) as Texture2D
		var uvs := PackedVector2Array()
		for point: Vector2 in shape:
			uvs.append(Vector2(point.x / (_cloth.x * K), point.y / (_cloth.x * K) * _scales.get_width() / _scales.get_height()))
		face.draw_polygon(shape, PackedColorArray([Color(strength, strength, strength, alpha)]), uvs, _scales)


func _draw_chains() -> void:
	for line: Array in _chain_lines:
		draw_links(_chains, line[0] * K, (line[1] + Vector2(0, 4)) * K, 2)


## [param count] chain links from [param from] to [param to].
static func draw_links(canvas: CanvasItem, from: Vector2, to: Vector2, count: int) -> void:
	var along := (to - from) / count
	var turn := along.angle() - PI * 0.5
	var long := along.length() * 0.5 + 1.4 * K
	var wide := 2.6 * K
	for k: int in count:
		var middle := from + along * (k + 0.5)
		var loop := PackedVector2Array()
		for step: int in 17:
			# Half a step on, so no point sits where the link's two ends meet.
			var angle := TAU * (step + 0.5) / 16.0
			loop.append(middle + Vector2(cos(angle) * wide, sin(angle) * wide + signf(sin(angle)) * maxf(long - wide, 0.0)).rotated(turn))
		canvas.draw_polyline(loop, LINK_LIGHT if k % 2 == 0 else LINK_DARK, 1.9 * K, true)


## A flat sheet of triangles; the shader bends it.
static func _mesh() -> ArrayMesh:
	if not _meshes.has(MESH):
		var corners := PackedVector2Array()
		var uvs := PackedVector2Array()
		var order := PackedInt32Array()
		for r: int in MESH.y + 1:
			for c: int in MESH.x + 1:
				uvs.append(Vector2(float(c) / MESH.x, float(r) / MESH.y))
				corners.append(uvs[-1] * 100.0)
				if c < MESH.x and r < MESH.y:
					var i := r * (MESH.x + 1) + c
					order.append_array([i, i + 1, i + MESH.x + 1, i + 1, i + MESH.x + 2, i + MESH.x + 1])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = corners
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = order
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_meshes[MESH] = mesh
	return _meshes[MESH]
