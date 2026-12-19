class_name SplashLead
extends Control
## The splash's first moment, drawn the instant the app starts: the ivory
## stage, the cream board rising in its story pose and the empty gold bar.
## It uses no other game script, so nothing has to compile before it shows;
## the real splash (SplashScreen, with the game's arrows) loads on a thread
## meanwhile and takes over at the same point of the story (Boot).
##
## SplashScreen and MiniBoardEmblem draw the stage, board and bar with the
## functions below, so the handoff is seamless.

## Home's ivory stage: a warm glow in the middle fading to ivory.
const STAGE_LIGHT := Color("FFF2D9")
const STAGE_EDGE := Color("FFFEFA")
## The board fills this share of the screen width (less on short screens);
## the whole group (board, stars, title, tagline) is centred a little high.
const STAGE_WIDTH := 0.46
const STAGE_MAX_HEIGHT := 0.24
const GROUP_CENTER_Y := 0.47
## While the story plays the board is this much bigger, centred on screen.
const STORY_SCALE := 1.12
const STARS_HEIGHT := 104.0
const TITLE_HEIGHT := 112.0
const TAGLINE_HEIGHT := 44.0
## The cream board, in its 512 x 512 design square.
const DESIGN := 512.0
const PANEL_RADIUS := 114.0
const PANEL_COLOR := Color("FFF4DC")
const PANEL_EDGE := Color("EBD3A0")
const PANEL_SHADOW := Color(0.79, 0.63, 0.35, 0.28)
const DOT_COLOR := Color("E8C98A")
## Palette.GOLD (not referenced, to keep this script free of dependencies).
const LOADER_GOLD := Color("E8B04A")
## Story timings: the board's rise, and the whole splash (the bar's fill).
## The lead stops just before the first arrow drops in (ARROWS_IN) and waits
## there if the real splash is still loading.
const BOARD_SECONDS := 0.45
const FINISH_TIME := 3.48
const HOLD_AT := 0.28

var _texture: GradientTexture2D = stage_texture()
var _start_msec: int = -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## Starts the board's rise (without it only the stage shows).
func play() -> void:
	_start_msec = Time.get_ticks_msec()
	set_process(true)
	queue_redraw()


## Seconds of the story shown so far (stops at HOLD_AT).
func elapsed() -> float:
	if _start_msec < 0:
		return 0.0
	return minf((Time.get_ticks_msec() - _start_msec) / 1000.0, HOLD_AT)


func _process(_delta: float) -> void:
	queue_redraw()
	if elapsed() >= HOLD_AT:
		set_process(false)


func _draw() -> void:
	draw_texture_rect(_texture, Rect2(Vector2.ZERO, size), false)
	var t := elapsed()
	if _start_msec >= 0:
		var side := board_side(size)
		var origin := story_position(size, side) + Vector2.ONE * side * 0.5 * (1.0 - STORY_SCALE)
		var board := 1.0 - pow(1.0 - clampf(t / BOARD_SECONDS, 0.0, 1.0), 3.0)
		draw_board(self, origin, side * STORY_SCALE / DESIGN, board, true)
	var loaded := -(cos(PI * clampf(t / FINISH_TIME, 0.0, 1.0)) - 1.0) * 0.5
	draw_set_transform(loader_rect(size).position)
	draw_loader(self, loader_rect(size).size, loaded)
	draw_set_transform(Vector2.ZERO)


## The board's side for a screen of [param screen] size.
static func board_side(screen: Vector2) -> float:
	return minf(screen.x * STAGE_WIDTH, screen.y * STAGE_MAX_HEIGHT)


## The board's top-left in its story pose (before scaling about its centre).
static func story_position(screen: Vector2, side: float) -> Vector2:
	return (screen - Vector2(side, side)) * 0.5 - Vector2(0, screen.y * 0.03)


## The slim gold bar near the bottom.
static func loader_rect(screen: Vector2) -> Rect2:
	var width := minf(screen.x * 0.5, 360.0)
	return Rect2((screen.x - width) * 0.5, screen.y - maxf(screen.y * 0.08, 90.0), width, 8)


## The ivory stage, shared with the boot image (tools/generate_brand_assets.gd).
static func stage_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, STAGE_LIGHT)
	gradient.set_color(1, STAGE_EDGE)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.45)
	texture.fill_to = Vector2(1.15, 0.45)
	texture.width = 256
	texture.height = 512
	return texture


## The cream board and its dots on [param item], its design square starting
## at [param origin] with [param unit] pixels per design unit. It grows in
## from 82 % while it fades in, as [param board] goes 0..1.
static func draw_board(item: CanvasItem, origin: Vector2, unit: float, board: float, show_panel: bool) -> void:
	var grow := lerpf(0.82, 1.0, board)
	var center := Vector2.ONE * DESIGN * 0.5
	item.draw_set_transform(origin + center * unit * (1.0 - grow), 0.0, Vector2.ONE * unit * grow)
	var alpha := clampf(board * 1.4, 0.0, 1.0)
	if show_panel:
		var shadow := StyleBoxFlat.new()
		shadow.bg_color = Color(PANEL_SHADOW, PANEL_SHADOW.a * alpha)
		shadow.set_corner_radius_all(int(PANEL_RADIUS))
		shadow.anti_aliasing = true
		item.draw_style_box(shadow, Rect2(0, 16, DESIGN, DESIGN))
		var panel := StyleBoxFlat.new()
		panel.bg_color = Color(PANEL_COLOR, alpha)
		panel.border_color = Color(PANEL_EDGE, alpha)
		panel.set_border_width_all(6)
		panel.set_corner_radius_all(int(PANEL_RADIUS))
		panel.anti_aliasing = true
		item.draw_style_box(panel, Rect2(0, 0, DESIGN, DESIGN))
	var dot_alpha := clampf(board * 2.0 - 0.6, 0.0, 1.0)
	for index: int in 16:
		item.draw_circle(Vector2(96 + (index % 4) * 106, 96 + (index / 4) * 106), 7.0, Color(DOT_COLOR, dot_alpha), true, -1.0, true)
	item.draw_set_transform(Vector2.ZERO)


## The gold bar on [param item] (already placed at the bar's corner), filled
## to [param loaded] (0..1).
static func draw_loader(item: CanvasItem, bar_size: Vector2, loaded: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(LOADER_GOLD, 0.2)
	box.set_corner_radius_all(4)
	box.anti_aliasing = true
	item.draw_style_box(box, Rect2(Vector2.ZERO, bar_size))
	if loaded > 0.0:
		var fill := box.duplicate() as StyleBoxFlat
		fill.bg_color = LOADER_GOLD
		item.draw_style_box(fill, Rect2(Vector2.ZERO, Vector2(maxf(bar_size.x * loaded, 8.0), bar_size.y)))
