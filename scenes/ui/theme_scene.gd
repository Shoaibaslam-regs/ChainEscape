class_name ThemeScene
extends TextureRect
## The scenery behind a themed game screen (see ThemeScreen). It fills the
## screen on any phone; only the worn theme's picture is kept in memory. Themes
## with a shader in ThemeScreen.MOTION move (sparks, stars).
##
## A moving scene is the heaviest thing a level draws. So only its movement is
## worked out, at half size and REDRAWS_PER_SECOND times a second, and added
## to the sharp still picture; the arrows over it can then move at the phone's
## full speed (90 or 120).

## The scene redraws this often: smooth enough, and easy on the battery.
const REDRAWS_PER_SECOND := 30.0
## The clock starts over after this long, before it loses precision.
const CLOCK_SECONDS := 1800.0

var _id: String = ""
## A soft shade in the theme's button colour behind the level name and
## counters, so they read on a busy picture.
const SHADE_PART := 0.24
const SHADE_ALPHA := 0.78
var _shade := TextureRect.new()
var _window := SubViewport.new()
var _moving := TextureRect.new()
## The whole picture at half size: what moves is soft (glows, drifting clouds),
## and a phone paints a quarter of the points.
const MOVING_SIZE := Vector2i(540, 1200)
## Adds the movement to the still picture.
var _look_up := ShaderMaterial.new()
## What moves the scene (null: a still picture).
var _look: ShaderMaterial
var _clock := 0.0
var _since_redraw := 0.0
var _calm := false


func _init() -> void:
	name = "ThemeScene"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_shade.name = "HeaderShade"
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.82), Color(1, 1, 1, 0)])
	var picture := GradientTexture2D.new()
	picture.gradient = fade
	picture.width = 4
	picture.height = 256
	picture.fill_to = Vector2(0, 1)
	_shade.texture = picture
	_shade.anchor_right = 1.0
	_shade.anchor_bottom = SHADE_PART
	add_child(_shade)
	_window.name = "MovingScene"
	_window.disable_3d = true
	_window.gui_disable_input = true
	_window.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_moving.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_moving.stretch_mode = TextureRect.STRETCH_SCALE
	_moving.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.size = MOVING_SIZE
	_moving.size = MOVING_SIZE
	_window.add_child(_moving)
	add_child(_window)
	_look_up.shader = preload("res://assets/shaders/theme_scene.gdshader")
	set_process(false)
	hide()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock = fmod(_clock + delta, CLOCK_SECONDS)
	_since_redraw += delta
	if _since_redraw < 1.0 / REDRAWS_PER_SECOND - 0.002:
		return
	_since_redraw = 0.0
	_look.set_shader_parameter("clock", _clock)
	_window.render_target_update_mode = SubViewport.UPDATE_ONCE


## Reduced motion: the picture stays, but nothing in it moves.
func set_calm(calm: bool) -> void:
	_calm = calm
	_update_motion()


func is_moving() -> bool:
	return is_processing()


func _update_motion() -> void:
	material = _look_up if _look != null and not _calm else null
	if material != null:
		_look_up.set_shader_parameter("change_map", _window.get_texture())
		_window.render_target_update_mode = SubViewport.UPDATE_ONCE
	set_process(_look != null and not _calm)


## Shows the scene of theme [param id] ("" for none).
func show_theme(id: String) -> void:
	if id == _id:
		return
	_id = id
	visible = not id.is_empty()
	var picture := load(ThemeScreen.scene_path(id)) as Texture2D if visible else null
	_look = ThemeScreen.motion(id)
	_moving.texture = picture if _look != null else null
	_moving.material = _look
	texture = picture
	if visible:
		_shade.modulate = Color(ThemeScreen.LOOKS[id]["button"], SHADE_ALPHA)
	_update_motion()


func get_theme_id() -> String:
	return _id
