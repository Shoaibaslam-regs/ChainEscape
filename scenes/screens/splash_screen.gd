class_name SplashScreen
extends Control
## The splash: the app icon told as a short story on Home's ivory stage
## (MiniBoardEmblem). The board rises, arrows drop in, a chain locks the
## steel arrow, then the gold arrow escapes past the corner in a gold flash
## and confetti. The board settles into the icon pose and moves up; three
## stars pop in, the title rises and the tagline sits between two gold
## rules, while a slim gold bar fills at the bottom. Each step has its own
## sound. Tap to skip. The boot image (tools/generate_brand_assets.gd) is
## this stage's first frame: the ivory background alone.

signal finished

## The board fills this share of the screen width (less on short screens);
## the whole group (board, stars, title, tagline) is centred a little high.
## (SplashLead draws the first moment while this screen loads, and holds
## the shared stage, board and bar drawing.)
const STAGE_WIDTH := SplashLead.STAGE_WIDTH
const STAGE_MAX_HEIGHT := SplashLead.STAGE_MAX_HEIGHT
const GROUP_CENTER_Y := SplashLead.GROUP_CENTER_Y
## While the story plays the board is this much bigger, centred on screen.
const STORY_SCALE := SplashLead.STORY_SCALE
const SETTLE_AT := MiniBoardEmblem.STORY_SECONDS - 0.1
const SETTLE_SECONDS := 0.45
const STAR_SIZES: Array[float] = [70.0, 94.0, 70.0]
const STARS_HEIGHT := SplashLead.STARS_HEIGHT
const STARS_START := SETTLE_AT + 0.2
const STAR_STEP := 0.13
const TITLE_START := STARS_START + 0.3
const FINISH_TIME := TITLE_START + 1.15
const STAR_TEXTURE := preload("res://assets/icons/star_full.svg")
const REDUCED_MOTION_HOLD_SECONDS := 0.6
## Home's ivory stage (Palette's light background and spotlight): a warm
## glow in the middle fading to ivory at the edges.
const STAGE_LIGHT := SplashLead.STAGE_LIGHT
const STAGE_EDGE := SplashLead.STAGE_EDGE
const INK := Color("1F2233")
const TAGLINE_COLOR := Color("9C6B1C")

var _background := TextureRect.new()
var _emblem := MiniBoardEmblem.new()
var _title := Label.new()
var _tagline := Label.new()
var _tagline_row := HBoxContainer.new()
var _stars: Array[TextureRect] = []
## Confetti when the arrow breaks free, sparkles when the stars land.
var _fx := CelebrationFx.new()
## The slim gold bar at the bottom (0..1).
var _loader := Control.new()
var _loaded: float = 0.0:
	set(value):
		_loaded = value
		_loader.queue_redraw()
## 0 = story pose (big, centred), 1 = rest pose above the title.
var _settle: float = 1.0:
	set(value):
		_settle = value
		_place_emblem()
var _emblem_rest := Vector2.ZERO
var _tween: Tween
var _feedback: Feedback
var _is_finished: bool = false
var _played: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background.texture = _stage_texture()
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_SCALE
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_background)
	add_child(_emblem)
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fx)
	for index: int in STAR_SIZES.size():
		var star := TextureRect.new()
		star.texture = STAR_TEXTURE
		star.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.size = Vector2.ONE * STAR_SIZES[index]
		star.pivot_offset = star.size * 0.5
		add_child(star)
		_stars.append(star)
	_title.text = "CHAIN ESCAPE"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_font_override("font", GameTheme.font(900))
	_title.add_theme_font_size_override("font_size", 78)
	_title.add_theme_color_override("font_color", INK)
	add_child(_title)
	# The tagline between two gold rules.
	_tagline.text = "EVERY LOCK HAS A KEY"
	_tagline.add_theme_font_override("font", GameTheme.font(800, 7))
	_tagline.add_theme_font_size_override("font_size", 24)
	_tagline.add_theme_color_override("font_color", TAGLINE_COLOR)
	_tagline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tagline_row.add_theme_constant_override("separation", 22)
	_tagline_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tagline_row)
	for side: int in 2:
		var rule := ColorRect.new()
		rule.color = Color(Palette.GOLD, 0.8)
		rule.custom_minimum_size = Vector2(0, 2)
		rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tagline_row.add_child(rule)
		if side == 0:
			_tagline_row.add_child(_tagline)
	_loader.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loader.draw.connect(_draw_loader)
	add_child(_loader)
	resized.connect(_layout)
	_layout()
	# Starts by itself; Main calls play() again with its settings and sounds.
	_autoplay.call_deferred()


func _autoplay() -> void:
	if not _played:
		play()


## Restarts the splash (or shows the finished picture with Reduce motion),
## [param start_at] seconds in (where SplashLead got to while this loaded).
func play(reduced_motion: bool = false, feedback: Feedback = null, start_at: float = 0.0) -> void:
	_played = true
	_kill_tween()
	_is_finished = false
	_feedback = feedback
	_layout()
	_title.modulate.a = 0.0
	_tagline_row.modulate.a = 0.0
	_fx.clear()
	_loaded = 0.0
	for star: TextureRect in _stars:
		star.scale = Vector2.ZERO
	_tween = create_tween().set_parallel()
	if reduced_motion:
		_show_final()
		_tween.tween_interval(REDUCED_MOTION_HOLD_SECONDS)
		_tween.chain().tween_callback(_finish)
		return
	_settle = 0.0
	_emblem.play_story(feedback)
	# The escape: confetti flies from where the arrow breaks out.
	_tween.tween_callback(func() -> void:
		var at := _emblem.get_transform() * _emblem.escape_point()
		_fx.burst(at, 80, 1200.0)
		_fx.sparkle(at)).set_delay(MiniBoardEmblem.ESCAPE_AT + MiniBoardEmblem.PEAK_SECONDS)
	# The board settles into the icon pose and moves up.
	_tween.tween_property(self, "_settle", 1.0, SETTLE_SECONDS).set_delay(SETTLE_AT).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	var rest_y := _title.position.y
	_title.position.y = rest_y + 30.0
	_tween.tween_property(_title, "modulate:a", 1.0, 0.35).set_delay(TITLE_START)
	_tween.tween_property(_title, "position:y", rest_y, 0.45).set_delay(TITLE_START).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_tagline_row, "modulate:a", 1.0, 0.4).set_delay(TITLE_START + 0.25)
	# Three stars pop in under the board, one after another.
	for index: int in _stars.size():
		var star := _stars[index]
		var at := STARS_START + index * STAR_STEP
		_tween.tween_property(star, "scale", Vector2.ONE, 0.35).set_delay(at).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_callback(func() -> void: _fx.sparkle(star.position + star.size * 0.5)).set_delay(at + 0.1)
	# The loading bar fills across the whole splash.
	_tween.tween_property(self, "_loaded", 1.0, FINISH_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_play.bind(Feedback.Sound.TITLE_CHIME)).set_delay(TITLE_START)
	_tween.tween_callback(_finish).set_delay(FINISH_TIME)
	if start_at > 0.0:
		_tween.custom_step(start_at)
		_emblem.fast_forward(start_at)


func skip() -> void:
	_kill_tween()
	_show_final()
	_layout()
	_finish()


## Everything in its final place, with no animation.
func _show_final() -> void:
	_emblem.show_final()
	_settle = 1.0
	_title.modulate.a = 1.0
	_tagline_row.modulate.a = 1.0
	for star: TextureRect in _stars:
		star.scale = Vector2.ONE
	_loaded = 1.0


func handle_back() -> bool:
	skip()
	return true


func is_finished() -> bool:
	return _is_finished


func get_emblem() -> MiniBoardEmblem:
	return _emblem


## Stops the animation and its sounds immediately (Main calls this when it
## switches to another screen).
func dismiss() -> void:
	_kill_tween()
	_feedback = null
	_played = true
	_show_final()


func _exit_tree() -> void:
	_kill_tween()
	_feedback = null


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not _is_finished:
		accept_event()
		skip()


func _layout() -> void:
	var side := SplashLead.board_side(size)
	var title_height := SplashLead.TITLE_HEIGHT
	var tagline_height := SplashLead.TAGLINE_HEIGHT
	var gap := side * 0.1
	var group := side + gap + STARS_HEIGHT + title_height + tagline_height
	var top := size.y * GROUP_CENTER_Y - group * 0.5
	_emblem.size = Vector2(side, side)
	_emblem.pivot_offset = _emblem.size * 0.5
	_emblem_rest = Vector2((size.x - side) * 0.5, top)
	_place_emblem()
	var stars_y := top + side + gap
	var widths := 0.0
	for star_size: float in STAR_SIZES:
		widths += star_size
	var star_gap := 22.0
	var x := (size.x - widths - star_gap * (STAR_SIZES.size() - 1)) * 0.5
	for index: int in _stars.size():
		var star := _stars[index]
		# The middle star sits a little higher, like Home's.
		star.position = Vector2(x, stars_y + (STARS_HEIGHT - STAR_SIZES[index]) * (0.15 if index == 1 else 0.7))
		x += STAR_SIZES[index] + star_gap
	var title_y := stars_y + STARS_HEIGHT
	_title.size = Vector2(size.x, title_height)
	_title.position = Vector2(0, title_y)
	var margin := 48.0
	_tagline_row.size = Vector2(size.x - margin * 2.0, tagline_height)
	_tagline_row.position = Vector2(margin, title_y + title_height)
	var bar := SplashLead.loader_rect(size)
	_loader.size = bar.size
	_loader.position = bar.position


## Between the story pose (big, centred on screen) and the rest pose.
func _place_emblem() -> void:
	var story := SplashLead.story_position(size, _emblem.size.x)
	_emblem.position = story.lerp(_emblem_rest, _settle)
	_emblem.scale = Vector2.ONE * lerpf(STORY_SCALE, 1.0, _settle)


func _draw_loader() -> void:
	SplashLead.draw_loader(_loader, _loader.size, _loaded)


## The ivory stage, shared with the boot image.
static func _stage_texture() -> GradientTexture2D:
	return SplashLead.stage_texture()


func _play(sound: Feedback.Sound) -> void:
	if _feedback != null:
		_feedback.play(sound)


func _finish() -> void:
	if _is_finished:
		return
	_is_finished = true
	finished.emit()


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
