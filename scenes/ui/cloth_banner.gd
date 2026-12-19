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
const LINK_LIGHT := Color("E8B04C")
const LINK_DARK := Color("C98A1E")

## Reduce motion: the cloth stays still.
static var calm := false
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
var _dragging := false


## [param cloth]: width and height in design pixels; [param look]:
## [top colour, bottom colour, edge, stitches].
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
	face.draw.connect(_draw_cloth.bind(look))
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


## Paints the face again (its words or pictures changed).
func refresh() -> void:
	face.queue_redraw()
	_window.render_target_update_mode = SubViewport.UPDATE_ONCE


func is_repainting() -> bool:
	return not _repaint.is_stopped()


func get_net() -> ClothNet:
	_finish_job()
	return _net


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


func _draw_cloth(look: Array) -> void:
	var shape := outline(_cloth, 0.9, NOTCH)
	var colours := PackedColorArray()
	for point: Vector2 in shape:
		colours.append((look[0] as Color).lerp(look[1], clampf(point.y / (_cloth.y * K), 0.0, 1.0)))
	face.draw_polygon(shape, colours)
	shape.append(shape[0])
	face.draw_polyline(shape, look[2], 1.6 * K, true)
	var stitches := outline(_cloth, 6.0, NOTCH)
	stitches.append(stitches[0])
	face.draw_polyline(stitches, Color(look[3] as Color, 0.5), 1.0 * K, true)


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
