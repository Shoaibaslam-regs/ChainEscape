class_name BoardStage
extends SubViewportContainer
## A piece of real board inside a card: its arrows, chains and padlocks drawn
## by BoardView in their theme, on the theme's own ground when it has one.
##
## Drawn in its own window, so nothing of it (chains, butterflies, the
## firebird) lies over the cards and pop-ups above. A still stage is drawn only
## when something changes; [member live] keeps it moving.

## Rounds the stage's corners (the window itself is square).
const CORNER_CODE := "shader_type canvas_item;
uniform vec2 box = vec2(100.0);
uniform float radius = 0.0;
void fragment() {
	vec2 q = abs(UV * box - box * 0.5) - box * 0.5 + vec2(radius);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	COLOR.a *= clamp(0.5 - d, 0.0, 1.0);
}"
static var _shader: Shader

## The ground behind the arrows (solid, so glows keep their colours), unless
## the theme brings its own (see [member themed_ground]).
var fill := Color.WHITE:
	set(value):
		fill = value
		_paint_ground()
## Use the theme's own dark board as the ground, where it has one.
var themed_ground := false
var corner := 0.0:
	set(value):
		corner = value
		_round()
var live := false:
	set(value):
		live = value
		refresh()

var _window := SubViewport.new()
var _fill := ColorRect.new()
var _glow := TextureRect.new()
var _board := BoardView.new()
var _theme: Dictionary = {}
## Close-ups: how big a cell is and which point of the grid is in the middle.
var _zoom := 0.0
var _focus := Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window.add_child(_fill)
	_glow.texture = ArrowView._halo()
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glow.visible = false
	_window.add_child(_glow)
	_window.disable_3d = true
	_window.gui_disable_input = true
	_window.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_window)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.idle_animations = false
	_board.bare_card = true
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window.add_child(_board)
	resized.connect(func() -> void:
		_round()
		_aim()
		refresh())
	visibility_changed.connect(refresh)
	tree_entered.connect(refresh, CONNECT_DEFERRED)


func _round() -> void:
	if corner <= 0.0:
		return
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CORNER_CODE
	if material == null:
		var rounded := ShaderMaterial.new()
		rounded.shader = _shader
		material = rounded
	(material as ShaderMaterial).set_shader_parameter("box", size)
	(material as ShaderMaterial).set_shader_parameter("radius", corner)


## Draws the stage again (once, or every frame while [member live]).
## Not at all while hidden (a closed preview's live trail kept drawing).
func refresh() -> void:
	if not is_visible_in_tree():
		_window.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		_window.render_target_update_mode = SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_ONCE


## [centre, edge, grid dot] of [param theme]'s dark board, or [] for the open
## board of the other themes.
static func ground_of(theme: Dictionary) -> PackedColorArray:
	var board := ArrowTheme.board_of(theme)
	if board.size() == 3:
		return board
	var look := ThemeScreen.of(theme)
	if look.is_empty():
		return PackedColorArray()
	var panel := Color(Color(look["panel"]), 1.0)
	return PackedColorArray([panel, panel.darkened(0.6), look["dot"]])


## Dresses the board in [param theme] (see ChainSkin.dress for a chain skin).
func show_theme(theme: Dictionary) -> void:
	_theme = theme
	var dressed := theme.duplicate()
	var ground := ground_of(theme) if themed_ground else PackedColorArray()
	if ground.is_empty():
		dressed.erase("board")
	else:
		dressed["board"] = Array(ground)
	_board.apply_theme(dressed)
	_paint_ground()
	refresh()


func _paint_ground() -> void:
	var ground := ground_of(_theme) if themed_ground and not _theme.is_empty() else PackedColorArray()
	_glow.visible = not ground.is_empty()
	_fill.color = fill if ground.is_empty() else ground[1]
	if not ground.is_empty():
		_glow.self_modulate = Color(ground[0], 0.95)


func set_board(board: BoardState) -> void:
	_board.set_board(board)
	_aim()
	refresh()


## A close-up: cells [param cell] pixels wide, the grid point [param focus]
## (in cells from the top left) in the middle of the stage.
func zoom_on(cell: float, focus: Vector2) -> void:
	_zoom = cell
	_focus = focus
	_aim()
	refresh()


func _aim() -> void:
	if _zoom <= 0.0 or _board.get_board() == null:
		return
	_board.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_board.size = Vector2(_board.get_board().size) * _zoom
	_board.position = size * 0.5 - _focus * _zoom


## Draws [param node] over the board, inside the stage's window.
func add_layer(node: CanvasItem) -> void:
	_window.add_child(node)
	refresh()


func get_board_view() -> BoardView:
	return _board


func get_window_size() -> Vector2:
	return Vector2(_window.size)
