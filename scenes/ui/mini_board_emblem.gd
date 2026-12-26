class_name MiniBoardEmblem
extends Control
## The app icon, alive: a small cream board where a gold arrow escapes.
## Built from the game's own pieces (the default Gold arrow, steel chain,
## teal key ring and padlock badge), so the splash, the launcher icon
## (tools/generate_app_icon.gd) and the board all look the same.
##
## The story (play_story): the board rises, two navy arrows and a steel one
## drop in, a chain forges from the key ring, the padlock clicks shut on the
## steel arrow, then the gold arrow pops in, charges, and shoots out past the
## top-right corner before settling in its icon pose with a gold trail.
## Everything is laid out in a 512 x 512 design square scaled to the size.

## The design square's side; every position below is in these units.
## (The board itself is drawn by SplashLead, which shows it at launch.)
const DESIGN := SplashLead.DESIGN
const PANEL_RADIUS := SplashLead.PANEL_RADIUS
const PANEL_COLOR := SplashLead.PANEL_COLOR
const PANEL_EDGE := SplashLead.PANEL_EDGE
const PANEL_SHADOW := SplashLead.PANEL_SHADOW
const DOT_COLOR := SplashLead.DOT_COLOR
## Navy arrows (the other pieces on the board), drawn as game arrows.
const NAVY_METAL: Array[Color] = [Color("5A6890"), Color("2B3554"), Color("161B2E")]
## The gold arrow's edge: gold, not the default dark brown rim.
const GOLD_RIM := Color("E2B65C")
## The gold arrow's soft metal: the default Gold, a little lighter.
const GOLD_METAL: Array[Color] = [Color("FFF6D6"), Color("F2C766"), Color("C08E3A")]
## Slimmer than a board arrow: full length, 72 % of the width.
const GOLD_SHAPE := Vector2(1.0, 0.72)
const PIECE_CELL := 150.0
const GOLD_CELL := 262.0
const TOP_ARROW := Vector2(149, 149)
const KEY_ARROW := Vector2(149, 361)
const LOCK_ARROW := Vector2(375, 361)
## The gold arrow: where it appears, the far point of its escape, its rest.
const GOLD_START := Vector2(250, 250)
const GOLD_PEAK := Vector2(398, 112)
const GOLD_REST := Vector2(364, 146)
const GOLD_ANGLE := -PI / 4.0
const TRAIL_FROM := Vector2(172, 318)
const TWINKLE_AT := Vector2(448, 72)

## Story timings (seconds from play_story).
const BOARD_SECONDS := SplashLead.BOARD_SECONDS
const ARROWS_IN := 0.3
const ARROW_STEP := 0.08
const CHAIN_IN := 0.68
const CHAIN_SECONDS := 0.3
const LOCK_IN := 1.0
const GOLD_IN := 1.12
const PULL_AT := 1.3
const ESCAPE_AT := 1.45
const PEAK_SECONDS := 0.14
const SETTLE_SECONDS := 0.34
const STORY_SECONDS := ESCAPE_AT + PEAK_SECONDS + SETTLE_SECONDS
const BURST_SECONDS := 0.95
## The burst's sparks: angle off the arrow's path, how far, length, size.
const SPARKS: Array[Vector4] = [
	Vector4(0.0, 250.0, 46.0, 6.0), Vector4(-0.35, 215.0, 38.0, 5.0), Vector4(0.35, 215.0, 38.0, 5.0),
	Vector4(-0.75, 180.0, 30.0, 4.5), Vector4(0.75, 180.0, 30.0, 4.5), Vector4(-1.2, 140.0, 24.0, 4.0),
	Vector4(1.2, 140.0, 24.0, 4.0), Vector4(-1.75, 110.0, 18.0, 3.5), Vector4(1.75, 110.0, 18.0, 3.5),
	Vector4(-0.18, 290.0, 22.0, 3.0), Vector4(0.55, 260.0, 20.0, 3.0), Vector4(-0.55, 260.0, 20.0, 3.0),
]

## False draws only the pieces (the adaptive icon's foreground layer).
@export var show_panel: bool = true:
	set(value):
		show_panel = value
		queue_redraw()

var _stage := Node2D.new()
var _back := Node2D.new()
var _front := Node2D.new()
var _top: ArrowView
var _key: ArrowView
var _lock: ArrowView
var _gold: ArrowView
var _chain := ChainSegment.new()
## 0..1 animation values (redrawn when they change).
var _board: float = 1.0:
	set(value):
		_board = value
		_redraw_all()
var _impact: float = 0.0:
	set(value):
		_impact = value
		_back.queue_redraw()
var _charge: float = 0.0:
	set(value):
		_charge = value
		_back.queue_redraw()
var _trail: float = 1.0:
	set(value):
		_trail = value
		_back.queue_redraw()
var _flash: float = 0.0:
	set(value):
		_flash = value
		_back.queue_redraw()
		_front.queue_redraw()
## The escape's burst (0..1 once): sparks streak away along the arrow's
## path. No rays, no rings.
var _burst: float = 0.0:
	set(value):
		_burst = value
		_back.queue_redraw()
		_front.queue_redraw()
var _twinkle: float = 1.0:
	set(value):
		_twinkle = value
		_front.queue_redraw()
var _tween: Tween
var _feedback: Feedback
static var _glow: GradientTexture2D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gold_theme: Dictionary = ArrowTheme.THEMES[0]
	add_child(_stage)
	_back.draw.connect(_draw_back)
	_front.draw.connect(_draw_front)
	_chain.setup(PackedVector2Array([LOCK_ARROW, KEY_ARROW]), PIECE_CELL)
	_chain.metal = PackedColorArray(gold_theme["chain"])
	_chain.shimmer = false
	_stage.add_child(_chain)
	_top = _piece(TOP_ARROW, Arrow.Direction.RIGHT, PIECE_CELL)
	_key = _piece(KEY_ARROW, Arrow.Direction.UP, PIECE_CELL)
	_lock = _piece(LOCK_ARROW, Arrow.Direction.RIGHT, PIECE_CELL)
	for view: ArrowView in [_top, _key]:
		view.metal = PackedColorArray(NAVY_METAL)
		view.rim = NAVY_METAL[2]
	_key.is_key = true
	_key.key_badge_direction = Vector2.RIGHT
	_lock.is_locked = true
	_lock.lock_badge_direction = Vector2.LEFT
	_lock.lock_metal = PackedColorArray(gold_theme["lock"])
	_lock.padlock_metal = PackedColorArray(gold_theme["padlock"])
	_lock.chain_metal = PackedColorArray(gold_theme["chain"])
	_stage.add_child(_back)
	# The default Gold arrow, edged in gold.
	_gold = _piece(GOLD_REST, Arrow.Direction.RIGHT, GOLD_CELL)
	_gold.metal = PackedColorArray(GOLD_METAL)
	_gold.rim = GOLD_RIM
	_gold.rotation = GOLD_ANGLE
	_gold.scale = GOLD_SHAPE
	_stage.add_child(_front)
	resized.connect(_fit)


func _ready() -> void:
	_fit()


func _piece(at: Vector2, direction: Arrow.Direction, cell: float) -> ArrowView:
	var view := ArrowView.new()
	view.setup(Arrow.new(0, Vector2i.ZERO, direction))
	view.cell_size = cell
	view.position = at
	view.calm_motion = true
	_stage.add_child(view)
	return view


func _fit() -> void:
	_stage.scale = Vector2.ONE * (size.x / DESIGN)
	_redraw_all()


func _redraw_all() -> void:
	queue_redraw()
	_back.queue_redraw()
	_front.queue_redraw()


## Plays the whole story once, with its sounds when [param feedback] is set.
func play_story(feedback: Feedback = null) -> void:
	_kill_tween()
	_feedback = feedback
	_board = 0.0
	_impact = 0.0
	_charge = 0.0
	_trail = 0.0
	_flash = 0.0
	_burst = 0.0
	_twinkle = 0.0
	_chain.reveal = 0.0
	_key.badge_alpha = 0.0
	_lock.badge_alpha = 0.0
	_gold.position = GOLD_START
	_gold.scale = Vector2.ZERO
	_gold.modulate.a = 1.0
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "_board", 1.0, BOARD_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Three pieces drop onto the board, one after another.
	var pieces: Array[ArrowView] = [_top, _key, _lock]
	for index: int in pieces.size():
		var view := pieces[index]
		var at := ARROWS_IN + index * ARROW_STEP
		var rest := view.position
		view.modulate.a = 0.0
		_tween.tween_callback(func() -> void:
			view.position = rest
			view.play_arrival(rest + Vector2(0, -26), 0.0, 0.45, "fly")
			_play(Feedback.Sound.BUTTON)).set_delay(at)
	# The chain forges out of the key ring, then the padlock clicks shut.
	_tween.tween_property(_key, "badge_alpha", 1.0, 0.15).set_delay(CHAIN_IN)
	_tween.tween_property(_chain, "reveal", 1.0, CHAIN_SECONDS).set_delay(CHAIN_IN)
	_tween.tween_callback(_play.bind(Feedback.Sound.CHAIN_SLIDE)).set_delay(CHAIN_IN)
	_tween.tween_property(_lock, "badge_alpha", 1.0, 0.1).set_delay(LOCK_IN)
	_tween.tween_property(self, "_impact", 1.0, 0.4).set_delay(LOCK_IN)
	_tween.tween_callback(_play.bind(Feedback.Sound.LOCK_SNAP)).set_delay(LOCK_IN)
	# The gold arrow pops in, glows and pulls back, charging up.
	_tween.tween_property(_gold, "scale", GOLD_SHAPE, 0.26).set_delay(GOLD_IN).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "_charge", 1.0, 0.3).set_delay(GOLD_IN)
	_tween.tween_callback(_play.bind(Feedback.Sound.SPLASH_RISE)).set_delay(GOLD_IN)
	var back := GOLD_START - Vector2.from_angle(GOLD_ANGLE) * 16.0
	_tween.tween_property(_gold, "position", back, ESCAPE_AT - PULL_AT).set_delay(PULL_AT).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_method(func(t: float) -> void:
		_gold.rotation = GOLD_ANGLE + sin(t * TAU * 3.0) * 0.05 * t, 0.0, 1.0, ESCAPE_AT - PULL_AT).set_delay(PULL_AT)
	# Escape: it shoots past the corner in a gold flash, then settles.
	_tween.tween_callback(func() -> void:
		_gold.rotation = GOLD_ANGLE
		_play(Feedback.Sound.EXIT)).set_delay(ESCAPE_AT)
	_tween.tween_property(_gold, "position", GOLD_PEAK, PEAK_SECONDS).set_delay(ESCAPE_AT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "_trail", 1.0, PEAK_SECONDS).set_delay(ESCAPE_AT)
	_tween.tween_property(self, "_charge", 0.0, 0.2).set_delay(ESCAPE_AT)
	_tween.tween_property(self, "_flash", 1.0, 0.08).set_delay(ESCAPE_AT + PEAK_SECONDS * 0.6)
	_tween.tween_property(self, "_burst", 1.0, BURST_SECONDS).from(0.0).set_delay(ESCAPE_AT + PEAK_SECONDS * 0.6)
	_tween.tween_property(self, "_flash", 0.0, 0.7).set_delay(ESCAPE_AT + PEAK_SECONDS + 0.1).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_gold, "position", GOLD_REST, SETTLE_SECONDS).set_delay(ESCAPE_AT + PEAK_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_gold.play_shimmer).set_delay(STORY_SECONDS)
	_tween.tween_property(self, "_twinkle", 1.0, 0.3).set_delay(STORY_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Jumps [param seconds] into the story (the splash starting where
## SplashLead got to).
func fast_forward(seconds: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.custom_step(seconds)


## The icon pose, with no animation.
func show_final() -> void:
	_kill_tween()
	_board = 1.0
	_impact = 0.0
	_charge = 0.0
	_trail = 1.0
	_flash = 0.0
	_burst = 0.0
	_twinkle = 1.0
	_chain.reveal = 1.0
	for view: ArrowView in [_top, _key, _lock]:
		view.modulate.a = 1.0
	_top.position = TOP_ARROW
	_key.position = KEY_ARROW
	_lock.position = LOCK_ARROW
	_key.badge_alpha = 1.0
	_lock.badge_alpha = 1.0
	_gold.position = GOLD_REST
	_gold.rotation = GOLD_ANGLE
	_gold.scale = GOLD_SHAPE
	_gold.modulate.a = 1.0


## The escape's far point in this control's coordinates (confetti).
func escape_point() -> Vector2:
	return GOLD_PEAK * (size.x / DESIGN)


## For tests.
func get_gold_arrow() -> ArrowView:
	return _gold


func get_lock_arrow() -> ArrowView:
	return _lock


func get_chain() -> ChainSegment:
	return _chain


func _play(sound: Feedback.Sound) -> void:
	if _feedback != null and is_instance_valid(_feedback):
		_feedback.play(sound)


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func _exit_tree() -> void:
	_kill_tween()
	_feedback = null


## The cream board and its dots (grows in from 82 % while it fades in).
func _draw() -> void:
	SplashLead.draw_board(self, Vector2.ZERO, size.x / DESIGN, _board, show_panel)


## Under the gold arrow: its trail, the charge glow, the escape burst and the
## padlock's click.
func _draw_back() -> void:
	if _impact > 0.0 and _impact < 1.0:
		var at := LOCK_ARROW - Vector2(PIECE_CELL * ChainLayer.END_INSET_CELLS, 0)
		var fade := 1.0 - _impact
		for index: int in 6:
			var direction := Vector2.from_angle(index * TAU / 6.0 + 0.5)
			var reach := 30.0 + 18.0 * _impact
			_back.draw_line(at + direction * reach, at + direction * (reach + 14.0), Color(Palette.GOLD, fade), 5.0, true)
	if _burst > 0.0 and _burst < 1.0:
		_draw_burst()
	if _flash > 0.0:
		_back.draw_texture_rect(_glow_texture(), Rect2(GOLD_PEAK - Vector2.ONE * 170.0, Vector2.ONE * 340.0), false, Color(1, 1, 1, _flash))
	if _charge > 0.0:
		var glow := 130.0 * (0.9 + 0.1 * _charge)
		_back.draw_texture_rect(_glow_texture(), Rect2(_gold.position - Vector2.ONE * glow, Vector2.ONE * glow * 2.0), false, Color(1, 0.85, 0.4, 0.8 * _charge))
	if _trail > 0.0:
		var tail := _gold.position - Vector2.from_angle(GOLD_ANGLE) * GOLD_CELL * 0.2
		var from := TRAIL_FROM.lerp(tail, 1.0 - _trail)
		var points := PackedVector2Array([from, from.lerp(tail, 0.5), tail])
		_back.draw_polyline_colors(points, PackedColorArray([Color(Palette.GOLD, 0.0), Color(Palette.GOLD, 0.25), Color(Palette.GOLD, 0.45)]), 18.0, true)
		_back.draw_polyline_colors(points, PackedColorArray([Color(Palette.GOLD, 0.0), Color(Palette.GOLD, 0.45), Color(Palette.GOLD, 0.8)]), 9.0, true)
		if _flash > 0.0:
			_back.draw_line(from.lerp(tail, 0.3), tail, Color(Color("FFE48A"), 0.35 * _flash), 40.0, true)


## Gold sparks streak away from the escape point along the arrow's path
## and fade.
func _draw_burst() -> void:
	var go := 1.0 - pow(1.0 - _burst, 2.6)
	var fade := clampf((1.0 - _burst) * 1.4, 0.0, 1.0)
	for spark: Vector4 in SPARKS:
		var direction := Vector2.from_angle(GOLD_ANGLE + spark.x)
		var head := GOLD_PEAK + direction * (30.0 + spark.y * 1.5 * go)
		var tail := head - direction * spark.z * 1.6 * (1.0 - 0.6 * _burst)
		var width := spark.w * 1.5 * (1.0 - 0.5 * _burst)
		_back.draw_line(tail, head, Color(Color("E8A030"), 0.8 * fade), width * 2.4, true)
		_back.draw_line(tail.lerp(head, 0.35), head, Color(Color("FFF1C2"), fade), width, true)


## Over everything: the escape's big sparkle, and the small twinkle at rest.
func _draw_front() -> void:
	if _flash > 0.0:
		_draw_sparkle(GOLD_PEAK + Vector2(40, -54), 34.0 * _flash, Color(1, 1, 1, _flash))
	if _twinkle > 0.0:
		_draw_sparkle(TWINKLE_AT, 16.0 * _twinkle, Color(Palette.GOLD_LIGHT, _twinkle))


func _draw_sparkle(at: Vector2, radius: float, color: Color) -> void:
	# Too small to see (and too thin to triangulate).
	if radius < 1.0:
		return
	var points := PackedVector2Array()
	for index: int in 8:
		var reach := radius if index % 2 == 0 else radius * 0.22
		points.append(at + Vector2.from_angle(index * TAU / 8.0 - PI / 2.0) * reach)
	_front.draw_colored_polygon(points, color)


static func _glow_texture() -> GradientTexture2D:
	if _glow == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1.0, 0.95, 0.75, 0.9))
		gradient.set_color(1, Color(1.0, 0.85, 0.4, 0.0))
		_glow = GradientTexture2D.new()
		_glow.gradient = gradient
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	return _glow
