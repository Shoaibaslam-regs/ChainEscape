class_name TrailShow
extends Control
## An arrow in full flight, held in place, its exit trail streaming off behind
## it (TrailFx; Black's rocket burns its engine): Settings' TRAIL tab and the
## Shop preview.

## The trail streams this many path points a second, as in play.
const RATE := 60.0
const POINTS := 13

var kind: String = "":
	set(value):
		kind = value
		_dress()
## Half the arrow's length, in pixels.
var half: float = 40.0:
	set(value):
		half = value
		_dress()
## Where the arrow stands, across and down (0..1).
var at := Vector2(0.78, 0.5):
	set(value):
		at = value
		_dress()
## How long the trail is, in arrow halves.
var reach: float = 6.0
var moving := true
var time: float = 0.35:
	set(value):
		time = value
		queue_redraw()
var _view := ArrowView.new()
var _theme: Dictionary = ArrowTheme.THEMES[0]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_view)
	resized.connect(_dress)


func show_theme(theme: Dictionary) -> void:
	_theme = theme
	_dress()


func _dress() -> void:
	_view.metal = ArrowTheme.colors_of(_theme)
	_view.skin = ArrowTheme.skin_of(_theme)
	_view.rim = ArrowTheme.rim_of(_theme)
	_view.style = ArrowTheme.style_of(_theme)
	_view.position = size * at
	# Every style draws at its own scale; all end up as long as asked.
	_view.cell_size = 100.0
	_view.cell_size = 100.0 * half / maxf(_view.get_half(), 1.0)
	_view.set("_thrust", 1.0 if _burns() else 0.0)
	_view.set_process(_burns())
	_view.queue_redraw()
	queue_redraw()


## The rocket's own trail is its engine.
func _burns() -> bool:
	return kind.is_empty() and ArrowTheme.style_of(_theme) == "rocket"


func _process(delta: float) -> void:
	if moving and _shown():
		time += delta


## On screen: inside a BoardStage's window, that is the stage itself being
## shown (a closed preview's trail asked for a new picture every frame, and
## the whole screen was painted again for it).
func _shown() -> bool:
	var window := get_viewport()
	if window is SubViewport and window.get_parent() is CanvasItem:
		return (window.get_parent() as CanvasItem).is_visible_in_tree()
	return is_visible_in_tree()


func _draw() -> void:
	if kind.is_empty():
		return
	var tail := _view.position - Vector2(half * 0.6, 0)
	var points: Array[Vector2] = []
	for step: int in POINTS:
		points.append(tail - Vector2(half * reach * step / (POINTS - 1.0), 0))
	TrailFx.draw(self, kind, points, half * reach, half, time, int(time * RATE))
