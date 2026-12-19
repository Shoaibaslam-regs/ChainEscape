class_name SkinUnlockReveal
extends Control
## The heart of the "New arrow skin" pop-up: the theme's gem sits grey behind
## a gold padlock. The padlock shakes, its shackle snaps open, and it falls
## away while the gem bursts into colour with a ring of light and sparks in
## the gem's colour. Then the gem twinkles now and then. Takes no touches.

signal snapped
signal revealed

const SHAKE_FROM := 0.3
const SNAP_AT := 0.95
const FALL_SECONDS := 0.65
const SPARK_COUNT := 18
## The home logo's padlock: its layers, its middle in their picture, and its
## size (picture pixels to a share of the gem's side).
const LOCK_BODY := preload("res://assets/brand/escape/lock_body.svg")
const LOCK_SHACKLE := preload("res://assets/brand/escape/shackle_closed.svg")
const LOCK_CENTER := Vector2(330, 760)
const LOCK_SCALE := 0.4 / 260.0
const DESATURATE := "shader_type canvas_item;
uniform float amount : hint_range(0.0, 1.0) = 1.0;
void fragment() {
	float grey = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11)) * 0.55;
	COLOR.rgb = mix(vec3(grey), COLOR.rgb, amount);
}"

var accent: Color = Palette.GOLD

var _gem := TextureRect.new()
var _overlay := Control.new()
var _material := ShaderMaterial.new()
var _tween: Tween
## 0..1 how coloured the gem is.
var _colour: float = 0.0:
	set(value):
		_colour = value
		_material.set_shader_parameter("amount", value)
var _shake: float = 0.0
var _open: float = 0.0
var _fall: float = 0.0
var _flash: float = 0.0
## Each: [position, velocity, life, size].
var _sparks: Array[Array] = []
var _twinkle_at: Vector2 = Vector2.ZERO
var _twinkle: float = -1.0
var _time: float = 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = DESATURATE
	_material.shader = shader
	_gem.material = _material
	_gem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_gem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_gem)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	resized.connect(_layout)
	set_process(false)
	_rng.randomize()


func set_gem(texture: Texture2D, p_accent: Color) -> void:
	_gem.texture = texture
	accent = p_accent


## The whole moment, from grey and locked to coloured and free.
func play() -> void:
	FramePacer.wake(6.0)
	_kill()
	_layout()
	_colour = 0.0
	_shake = 0.0
	_open = 0.0
	_fall = 0.0
	_flash = 0.0
	_sparks.clear()
	_twinkle = -1.0
	_gem.scale = Vector2.ONE * 0.9
	set_process(true)
	_tween = create_tween().set_parallel()
	_tween.tween_method(func(value: float) -> void: _shake = value, 0.0, 1.0, SNAP_AT - SHAKE_FROM).set_delay(SHAKE_FROM)
	_tween.tween_callback(_snap).set_delay(SNAP_AT)
	_tween.tween_method(func(value: float) -> void: _open = value, 0.0, 1.0, 0.12).set_delay(SNAP_AT)
	_tween.tween_method(func(value: float) -> void: _fall = value, 0.0, 1.0, FALL_SECONDS).set_delay(SNAP_AT + 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "_colour", 1.0, 0.35).set_delay(SNAP_AT + 0.05)
	_tween.tween_property(_gem, "scale", Vector2.ONE * 1.12, 0.18).set_delay(SNAP_AT + 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_gem, "scale", Vector2.ONE, 0.35).set_delay(SNAP_AT + 0.23).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(revealed.emit).set_delay(SNAP_AT + 0.1)


## Back to the start: grey and locked, still.
func reset() -> void:
	_kill()
	_layout()
	_colour = 0.0
	_shake = 0.0
	_open = 0.0
	_fall = 0.0
	_flash = 0.0
	_sparks.clear()
	_twinkle = -1.0
	_gem.scale = Vector2.ONE * 0.9
	_overlay.queue_redraw()


## Jumps to the end (coloured, padlock gone).
func finish() -> void:
	_kill()
	_colour = 1.0
	_shake = 0.0
	_open = 1.0
	_fall = 1.0
	_gem.scale = Vector2.ONE
	_overlay.queue_redraw()


func stop() -> void:
	_kill()
	_sparks.clear()
	set_process(false)


func is_revealed() -> bool:
	return _colour >= 1.0 and _fall >= 1.0


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func _layout() -> void:
	var side := minf(size.x, size.y)
	_gem.size = Vector2.ONE * side
	_gem.position = (size - _gem.size) * 0.5
	_gem.pivot_offset = _gem.size * 0.5
	_overlay.size = size


func _snap() -> void:
	snapped.emit()
	_flash = 1.0
	var center := size * 0.5
	for index: int in SPARK_COUNT:
		var angle := TAU * index / SPARK_COUNT + _rng.randf_range(-0.15, 0.15)
		_sparks.append([center, Vector2.from_angle(angle) * _rng.randf_range(260.0, 620.0), _rng.randf_range(0.55, 0.95), _rng.randf_range(10.0, 20.0)])


func _process(delta: float) -> void:
	_time += delta
	_flash = maxf(_flash - delta * 2.2, 0.0)
	for spark: Array in _sparks:
		spark[1] = (spark[1] as Vector2) * (1.0 - 2.2 * delta)
		spark[0] = (spark[0] as Vector2) + (spark[1] as Vector2) * delta
		spark[2] = float(spark[2]) - delta
	_sparks = _sparks.filter(func(spark: Array) -> bool: return float(spark[2]) > 0.0)
	# Once free, the gem twinkles now and then at a new spot.
	if is_revealed():
		if _twinkle < 0.0 and fmod(_time, 1.6) < delta:
			var side := _gem.size.x
			_twinkle_at = size * 0.5 + Vector2(_rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.25, 0.2)) * side
			_twinkle = 0.0
		if _twinkle >= 0.0:
			_twinkle += delta / 0.6
			if _twinkle >= 1.0:
				_twinkle = -1.0
	_overlay.queue_redraw()


func _draw_overlay() -> void:
	var center := size * 0.5
	var side := _gem.size.x
	if _flash > 0.0:
		_overlay.draw_circle(center, side * 0.3 * (1.6 - 0.6 * _flash), Color(accent.lightened(0.4), 0.35 * _flash))
		_overlay.draw_arc(center, side * (0.2 + 0.4 * (1.0 - _flash)), 0.0, TAU, 48, Color(1, 1, 1, 0.8 * _flash), 8.0 * _flash + 1.0, true)
	for spark: Array in _sparks:
		var fade := clampf(float(spark[2]) / 0.35, 0.0, 1.0)
		_star(spark[0], float(spark[3]), Color(accent.lightened(0.35), fade))
	if _twinkle >= 0.0:
		_star(_twinkle_at, side * 0.09 * sin(PI * _twinkle), Color(1, 1, 1, sin(PI * _twinkle)))
	if _fall < 1.0:
		_draw_padlock(center, side)


## A glint of light (Sparkle).
func _star(at: Vector2, reach: float, color: Color) -> void:
	Sparkle.draw(_overlay, at, reach, color)


## The home logo's own padlock over the gem: it shakes, snaps open (the
## shackle swings up on one leg) and falls away.
func _draw_padlock(center: Vector2, side: float) -> void:
	var tint := Color(1, 1, 1, 1.0 - _fall)
	var wobble := sin(_time * 42.0) * 0.14 * _shake * _shake
	var at := center + Vector2(side * 0.12 * _fall, side * 0.08 + side * 0.9 * _fall * _fall)
	var lock := Transform2D(wobble + 1.1 * _fall, Vector2.ONE * side * LOCK_SCALE, 0.0, at)
	var leg := LockIcon.SHACKLE_PIVOT - LOCK_CENTER
	var swing := Transform2D(LockIcon.SHACKLE_OPEN_ANGLE * _open, leg) * Transform2D(0.0, -leg)
	_overlay.draw_set_transform_matrix(lock * swing)
	_overlay.draw_texture(LOCK_SHACKLE, -LOCK_CENTER, tint)
	_overlay.draw_set_transform_matrix(lock)
	_overlay.draw_texture(LOCK_BODY, -LOCK_CENTER, tint)
	_overlay.draw_set_transform_matrix(Transform2D.IDENTITY)
