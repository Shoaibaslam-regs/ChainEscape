class_name ArrowView
extends Node2D
## Draws one arrow with no tile behind it: polished gold with a soft glow
## when free, polished steel when locked, lit from above whatever way it
## points. Also draws its key ring and padlock badge, and plays its arrive,
## exit, blocked and unlock animations. Positioned by BoardView at the
## centre of its cell; holds no game rules.

signal exit_finished

const EXIT_SPEED_CELLS_PER_SECOND := 14.0
const MIN_EXIT_DURATION := 0.18
const UNLOCK_DURATION := 0.32
const GLOW_ALPHA := 0.17
const GLOW_SIZE_CELLS := 1.0
## Arrows are drawn this much smaller than their cell, so the board breathes.
## Taps still use the whole cell.
const ARROW_SCALE := 0.85
## The master arrow is drawn this much larger than a normal arrow.
const MASTER_SCALE := 1.22
## Arrow pointing right, in units of half a cell.
const ARROW_SHAPE: Array[Vector2] = [
	Vector2(-0.55, -0.155), Vector2(0.13, -0.155), Vector2(0.13, -0.46),
	Vector2(0.63, 0.0),
	Vector2(0.13, 0.46), Vector2(0.13, 0.155), Vector2(-0.55, 0.155),
]
## Badges sit where their chain meets the arrow: this far from the cell
## centre, in cells, matching ChainLayer.END_INSET_CELLS.
const BADGE_DISTANCE_CELLS := ChainLayer.END_INSET_CELLS
## Used when no chain direction is known.
const DEFAULT_LOCK_DIRECTION := Vector2(0.7071, -0.7071)
const DEFAULT_KEY_DIRECTION := Vector2(-0.7071, 0.7071)

static var _glow_texture: GradientTexture2D
static var _badge_font: Font

var arrow_id: int = -1
## Light / mid / dark stops for a free arrow's metal (the arrow theme).
var metal: PackedColorArray = ArrowTheme.colors_of(ArrowTheme.THEMES[0]):
	set(value):
		if value.size() == 3 and value != metal:
			metal = value
			queue_redraw()
var direction: Arrow.Direction = Arrow.Direction.RIGHT
var is_exiting: bool = false

## Waiting on at least one key. Setting it directly snaps the look; use
## play_unlock() to animate the change from locked to free.
var is_locked: bool = false:
	set(value):
		# Unchanged values must not redraw: the board re-applies these to
		# every arrow after each release, and redrawing all of them at once
		# made releases stutter on phones.
		if value == is_locked:
			return
		is_locked = value
		_warmth = 0.0 if value else 1.0
		_unlock_progress = 0.0
		queue_redraw()

## How many keys it still waits for; 2 or more shows "×2".
var lock_count: int = 0:
	set(value):
		if value == lock_count:
			return
		# One of two chains broke: the padlock pops and its "×2" fades away.
		var dropped := value > 0 and value < lock_count and is_inside_tree()
		lock_count = value
		if dropped:
			_pulse("_badge_pop")
		queue_redraw()

## Other arrows wait for this one: shows the teal key ring.
var is_key: bool = false:
	set(value):
		if value == is_key:
			return
		is_key = value
		queue_redraw()

## The master arrow: larger, with a halo and a compass ring. Releasing it
## clears the level.
var is_master: bool = false:
	set(value):
		if value == is_master:
			return
		is_master = value
		queue_redraw()

var cell_size: float = 64.0:
	set(value):
		if is_equal_approx(value, cell_size):
			return
		cell_size = value
		queue_redraw()

## Screen-space directions toward this arrow's keys / waiting arrows, so the
## padlock and key ring sit on the chain ends. Zero means "use the default".
var lock_badge_direction: Vector2 = Vector2.ZERO:
	set(value):
		if value.is_equal_approx(lock_badge_direction):
			return
		lock_badge_direction = value
		queue_redraw()
var key_badge_direction: Vector2 = Vector2.ZERO:
	set(value):
		if value.is_equal_approx(key_badge_direction):
			return
		key_badge_direction = value
		queue_redraw()

## Forward nudge along the arrow, in cells (blocked animation).
var _bump: float = 0.0:
	set(value):
		_bump = value
		queue_redraw()
## 0..1 blend toward coral (blocked feedback).
var _flash: float = 0.0:
	set(value):
		_flash = value
		queue_redraw()
## Red metal for an arrow the player already tried while it was stuck.
const WRONG_METAL: Array[Color] = [Color("FFC9BF"), Color("E0503F"), Color("7E1F16")]
## Set while the arrow is marked as a wrong move; cleared once it can go.
var is_marked_wrong: bool = false:
	set(value):
		if value == is_marked_wrong:
			return
		is_marked_wrong = value
		_kill(_wrong_tween)
		_wrong_tween = create_tween()
		_wrong_tween.tween_property(self, "_wrong", 1.0 if value else 0.0, 0.2)
## 0..1 blend toward the red "wrong move" metal.
var _wrong: float = 0.0:
	set(value):
		_wrong = value
		queue_redraw()
## 0 = steel, 1 = gold.
var _warmth: float = 1.0:
	set(value):
		_warmth = value
		queue_redraw()
## 0..1 padlock springing open.
var _unlock_progress: float = 0.0:
	set(value):
		_unlock_progress = value
		queue_redraw()
## Badges fade in after the level-start fly-in.
var badge_alpha: float = 1.0:
	set(value):
		if is_equal_approx(value, badge_alpha):
			return
		badge_alpha = value
		queue_redraw()

## Special arrows.
const SPINNER_COLOR := Color("B6F06B")
const ICE_COLOR := Color("A8E2FF")
## Twin pairs: each pair's jewel colour (pink, violet, sky, mint...).
const TWIN_COLORS: Array[Color] = [Color("FF7EB6"), Color("B98CFF"), Color("5FD4FF"), Color("7EE6A8")]
const TURN_SECONDS := 0.3
## Crack lines (in half-cell units) that appear one per release on ice.
static var ICE_CRACKS: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(-0.1, -0.85), Vector2(0.05, -0.4), Vector2(-0.12, -0.05), Vector2(0.1, 0.3)]),
	PackedVector2Array([Vector2(0.85, 0.1), Vector2(0.45, 0.0), Vector2(0.3, 0.3), Vector2(-0.05, 0.25)]),
	PackedVector2Array([Vector2(-0.85, 0.4), Vector2(-0.45, 0.35), Vector2(-0.3, 0.65), Vector2(-0.05, 0.6)]),
	PackedVector2Array([Vector2(0.4, 0.85), Vector2(0.35, 0.5), Vector2(0.6, 0.35)]),
	PackedVector2Array([Vector2(-0.7, -0.75), Vector2(-0.4, -0.45), Vector2(-0.55, -0.2)]),
]
## Turns a quarter clockwise with every arrow that leaves.
var is_spinner: bool = false:
	set(value):
		if value == is_spinner:
			return
		is_spinner = value
		queue_redraw()
## Index of its twin pair (both twins share it: same jewel colour), or -1.
var twin_pair: int = -1:
	set(value):
		if value == twin_pair:
			return
		twin_pair = value
		queue_redraw()
## 0..1 while the pair's shared shimmer plays (-1 = none).
var _shimmer: float = -1.0:
	set(value):
		_shimmer = value
		queue_redraw()
## Arrows still to leave before the ice melts (0 = no ice). Reaching 0
## plays the thaw.
var thaw_left: int = 0:
	set(value):
		if value == thaw_left:
			return
		var melting := value == 0 and thaw_left > 0
		var ticking := value > 0 and value < thaw_left and is_inside_tree()
		if thaw_left == 0 and value > 0:
			_thaw_start = value
		thaw_left = value
		if ticking:
			_pulse("_ice_tick")
		if melting and is_inside_tree():
			_play_thaw()
		else:
			_ice = 1.0 if value > 0 else 0.0
		queue_redraw()
## 1 = solid ice, 0 = melted (thaw animation).
var _ice: float = 0.0:
	set(value):
		_ice = value
		queue_redraw()
## 0..1 while the special look (spin ring, ice, twin outline, master halo)
## comes alive at level start.
var special_reveal: float = 1.0:
	set(value):
		if is_equal_approx(value, special_reveal):
			return
		special_reveal = value
		queue_redraw()
var _special_tween: Tween
## Level start for a twist's own arrow: recent positions (parent space) for
## its golden trail, and a 1 -> 0 golden activation burst on landing.
var _trail: Array[Vector2] = []
var _activation: float = 0.0:
	set(value):
		_activation = value
		queue_redraw()
const TRAIL_LENGTH := 9
## Tint while it travels in, glowing gold, before it settles into its own colours.
const TRAVEL_TINT := Color(1.35, 1.15, 0.65, 1.0)
## Level of the ice when it formed (cracks show how far it has melted).
var _thaw_start: int = 0
## 1 -> 0 short pulses: the ice countdown ticked; a double lock lost a chain.
var _ice_tick: float = 0.0:
	set(value):
		_ice_tick = value
		queue_redraw()
var _badge_pop: float = 0.0:
	set(value):
		_badge_pop = value
		queue_redraw()
var _target_rotation: float = 0.0
var _turn_tween: Tween

var _motion_tween: Tween
var _flash_tween: Tween
var _wrong_tween: Tween
var _unlock_tween: Tween
var _arrival_target: Vector2


func setup(arrow: Arrow) -> void:
	arrow_id = arrow.id
	direction = arrow.direction
	rotation = Vector2(Arrow.direction_to_vector(direction)).angle()
	_target_rotation = rotation
	if _glow_texture == null:
		_glow_texture = _make_glow_texture()
	if _badge_font == null:
		_badge_font = GameTheme.font(900)


func _draw() -> void:
	var half := cell_size * 0.5 * ARROW_SCALE * (MASTER_SCALE if is_master else 1.0)
	var offset := Vector2(_bump * cell_size, 0.0)
	if _trail.size() > 1:
		_draw_trail()
	if is_master and special_reveal > 0.0:
		_draw_master_halo()
	if _warmth > 0.0:
		var glow_size := Vector2.ONE * cell_size * GLOW_SIZE_CELLS * ARROW_SCALE * (1.5 if is_master else 1.0)
		var glow_alpha := GLOW_ALPHA * (2.2 if is_master else 1.0)
		draw_texture_rect(_glow_texture, Rect2(offset - glow_size * 0.5, glow_size), false, Color(metal[1], glow_alpha * _warmth))

	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for point: Vector2 in ARROW_SHAPE:
		var local := offset + point * half
		points.append(local)
		# Light comes from the top of the screen, whatever the rotation.
		var height := clampf(local.rotated(rotation).y / (half * 1.3) * 0.5 + 0.5, 0.0, 1.0)
		colors.append(_metal_color(height))
	draw_polygon(points, colors)
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, Color(metal[0] if _warmth > 0.5 else Palette.STEEL_LIGHT, 0.35), maxf(cell_size * 0.012, 1.0), true)

	if _shimmer > 0.0:
		draw_colored_polygon(points, Color(1, 1, 1, 0.32 * sin(PI * _shimmer)))
	if _activation > 0.0:
		_draw_activation()
	if _wrong > 0.01:
		_draw_wrong_mark(offset)
	if is_spinner and not is_exiting and special_reveal > 0.0:
		_draw_spin_ring()
	if twin_pair >= 0 and special_reveal > 0.0:
		_draw_twin_jewel(offset, half)
	if _ice > 0.0 and not is_exiting and special_reveal > 0.0:
		draw_set_transform(Vector2.ZERO, -rotation)
		_draw_ice()
		draw_set_transform(Vector2.ZERO)
	if badge_alpha <= 0.0:
		return
	draw_set_transform(Vector2.ZERO, -rotation)
	if is_key:
		_draw_key_ring(_badge_position(key_badge_direction, DEFAULT_KEY_DIRECTION))
	if is_locked:
		_draw_padlock(_badge_position(lock_badge_direction, DEFAULT_LOCK_DIRECTION))
	draw_set_transform(Vector2.ZERO)


## The golden energy trail behind a twist arrow travelling in.
func _draw_trail() -> void:
	var previous := Vector2.ZERO
	for index: int in range(1, _trail.size()):
		var fade := 1.0 - float(index) / _trail.size()
		var local := (_trail[index] - position).rotated(-rotation)
		draw_line(previous, local, Color(Palette.GOLD, 0.3 * fade), cell_size * 0.26 * fade + 1.0, true)
		draw_line(previous, local, Color(Palette.GOLD_LIGHT, 0.75 * fade), cell_size * 0.08 * fade + 1.0, true)
		previous = local


## Landing: a golden ring bursts out and a glow fades.
func _draw_activation() -> void:
	var spread := 1.0 - _activation
	draw_circle(Vector2.ZERO, cell_size * 0.45, Color(Palette.GOLD, 0.25 * _activation))
	draw_arc(Vector2.ZERO, cell_size * (0.35 + 0.45 * spread), 0.0, TAU, 40, Color(Palette.GOLD_LIGHT, 0.9 * _activation), maxf(cell_size * 0.05 * _activation, 1.0), true)


## A lime ring with an arrowhead around a spinner; it turns with the arrow.
func _draw_spin_ring() -> void:
	var radius := cell_size * 0.47
	var width := maxf(cell_size * 0.045, 1.5)
	var start := PI * 0.35
	var sweep := PI * 1.45 * special_reveal
	draw_arc(Vector2.ZERO, radius, start, start + sweep, 32, Color(Palette.OBSIDIAN, 0.6), width + 2.0, true)
	draw_arc(Vector2.ZERO, radius, start, start + sweep, 32, SPINNER_COLOR, width, true)
	var tip_angle := start + sweep
	var tip := Vector2.from_angle(tip_angle) * radius
	var along := Vector2.from_angle(tip_angle + PI * 0.5)
	var out := Vector2.from_angle(tip_angle)
	var head := cell_size * 0.09
	draw_colored_polygon(PackedVector2Array([tip + along * head * 1.3, tip - along * head * 0.3 + out * head, tip - along * head * 0.3 - out * head]), SPINNER_COLOR)


## The twin jewel: a small faceted gem set into the shaft, in the pair's
## colour (both twins of a pair wear the same one). Turns with the arrow.
func _draw_twin_jewel(offset: Vector2, half: float) -> void:
	var color: Color = TWIN_COLORS[twin_pair % TWIN_COLORS.size()]
	var center := offset + Vector2(-0.2, 0.0) * half
	var size := half * 0.3 * special_reveal * (1.0 + 0.25 * maxf(_shimmer, 0.0))
	var top := center + Vector2(0, -size)
	var right := center + Vector2(size * 0.8, 0)
	var bottom := center + Vector2(0, size)
	var left := center + Vector2(-size * 0.8, 0)
	# A gold setting around a dark rim, then the faceted stone.
	var setting := PackedVector2Array([top, right, bottom, left])
	var grown := PackedVector2Array()
	for corner: Vector2 in setting:
		grown.append(center + (corner - center) * 1.35)
	draw_colored_polygon(grown, Palette.GOLD_DARK)
	var rim := PackedVector2Array()
	for corner: Vector2 in setting:
		rim.append(center + (corner - center) * 1.18)
	draw_colored_polygon(rim, Palette.OBSIDIAN)
	draw_colored_polygon(PackedVector2Array([left, top, right, center]), color.lightened(0.35))
	draw_colored_polygon(PackedVector2Array([left, center, right, bottom]), color.darkened(0.15))
	draw_circle(center + Vector2(-size * 0.25, -size * 0.45), size * 0.18, Color(1, 1, 1, 0.85))
	# The shared shimmer: a small star flares on the jewel.
	if _shimmer > 0.0:
		var flare := sin(PI * _shimmer)
		for angle: float in [0.0, PI * 0.5]:
			var ray := Vector2.from_angle(angle) * size * 1.8 * flare
			draw_line(center - ray, center + ray, Color(1, 1, 1, 0.8 * flare), maxf(cell_size * 0.015, 1.0), true)


## An ice block over a frozen arrow, with how many arrows must still leave.
func _draw_ice() -> void:
	# Freezing over at level start: grows from the arrow outward.
	var ice := _ice * special_reveal
	var half := cell_size * (0.42 + (1.0 - _ice) * 0.12) * (0.5 + 0.5 * special_reveal)
	var rect := Rect2(-Vector2(half, half), Vector2(half, half) * 2.0)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(ICE_COLOR, 0.42 * ice)
	box.border_color = Color(1, 1, 1, 0.75 * ice)
	box.set_border_width_all(int(maxf(cell_size * 0.025, 1.5)))
	box.set_corner_radius_all(int(cell_size * 0.12))
	box.anti_aliasing = true
	draw_style_box(box, rect)
	# Frost streaks.
	var streak := Color(1, 1, 1, 0.55 * ice)
	var line := maxf(cell_size * 0.02, 1.0)
	draw_line(rect.position + Vector2(half * 0.3, half * 0.5), rect.position + Vector2(half * 0.75, half * 0.2), streak, line, true)
	draw_line(rect.position + Vector2(half * 0.3, half * 0.85), rect.position + Vector2(half * 1.05, half * 0.35), streak, line, true)
	# One more crack for every arrow that has left since it froze.
	var cracks := clampi(_thaw_start - thaw_left, 0, ICE_CRACKS.size()) if thaw_left > 0 else 0
	for index: int in cracks:
		var crack := ICE_CRACKS[index]
		var fresh := _ice_tick if index == cracks - 1 else 0.0
		var crack_color := Color(1, 1, 1, (0.7 + 0.3 * fresh) * ice)
		var crack_width := maxf(cell_size * (0.022 + 0.02 * fresh), 1.0)
		for step: int in range(1, crack.size()):
			draw_line(crack[step - 1] * half, crack[step] * half, crack_color, crack_width, true)
	if _ice >= 1.0 and thaw_left > 0 and special_reveal > 0.85:
		var badge_center := rect.position + Vector2(half * 2.0, 0.0) + Vector2(-cell_size * 0.06, cell_size * 0.06)
		var badge_radius := cell_size * 0.17 * (1.0 + 0.5 * _ice_tick)
		draw_circle(badge_center, badge_radius, Palette.OBSIDIAN)
		draw_arc(badge_center, badge_radius, 0.0, TAU, 24, ICE_COLOR, maxf(cell_size * 0.02, 1.0), true)
		var font_size := int(cell_size * 0.24 * (1.0 + 0.5 * _ice_tick))
		var text := str(thaw_left)
		var text_size := _badge_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
		draw_string(_badge_font, badge_center + Vector2(-text_size.x * 0.5, text_size.y * 0.32), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, ICE_COLOR)


## Halo ring with four compass ticks around the master arrow (screen-aligned).
func _draw_master_halo() -> void:
	var radius := cell_size * 0.47 * (1.6 - 0.6 * special_reveal)
	var ring_color := Color(Palette.GOLD, 0.75 * badge_alpha * special_reveal)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, ring_color, maxf(cell_size * 0.025, 1.5), true)
	for index: int in 4:
		var direction := Vector2.from_angle(index * PI * 0.5)
		draw_line(direction * radius * 1.06, direction * radius * 1.22, ring_color, maxf(cell_size * 0.03, 1.5), true)


## Moves from [param start] to the cell centre (level-start fly-in).
func play_arrival(start: Vector2, delay: float, duration: float) -> void:
	_kill(_motion_tween)
	_arrival_target = position
	position = start
	modulate.a = 0.0
	_motion_tween = create_tween().set_parallel()
	_motion_tween.tween_property(self, "position", _arrival_target, duration).set_delay(delay) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_motion_tween.tween_property(self, "modulate:a", 1.0, duration * 0.4).set_delay(delay)


## Level start for a twist arrow (spinner, frozen, twin, master): it
## travels onto the board along a curve from [param start] through
## [param bend], glowing gold with an energy trail; lands in its cell with a
## bounce and a golden burst; settles into its real colours; then its twist
## look comes alive (ring, ice, jewel, halo). Ends exactly where it lives.
func play_featured_arrival(start: Vector2, bend: Vector2, delay: float, flight: float, special_seconds: float) -> void:
	_kill(_motion_tween)
	_arrival_target = position
	var target := position
	position = start
	modulate = Color(TRAVEL_TINT, 0.0)
	special_reveal = 0.0
	_trail.clear()
	_motion_tween = create_tween()
	_motion_tween.tween_interval(delay)
	_motion_tween.tween_property(self, "modulate:a", 1.0, 0.08)
	_motion_tween.tween_method(func(t: float) -> void: _travel(start, bend, target, t), 0.0, 1.0, flight) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion_tween.tween_callback(func() -> void:
		position = target
		_trail.clear()
		_activation = 1.0
		scale = Vector2(1.3, 0.8)
		play_special_intro(0.05, special_seconds))
	_motion_tween.tween_property(self, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_motion_tween.parallel().tween_property(self, "modulate", Color.WHITE, 0.35)
	_motion_tween.parallel().tween_property(self, "_activation", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _travel(start: Vector2, bend: Vector2, target: Vector2, t: float) -> void:
	position = start.lerp(bend, t).lerp(bend.lerp(target, t), t)
	_trail.push_front(position)
	if _trail.size() > TRAIL_LENGTH:
		_trail.pop_back()
	queue_redraw()


func has_special_look() -> bool:
	return is_spinner or twin_pair >= 0 or thaw_left > 0 or is_master


## The twins' shared shimmer: a light flash over the arrow and a star on
## its jewel (the board plays it on both twins of a pair at once).
func play_shimmer() -> void:
	if is_exiting:
		return
	_shimmer = 0.0
	var tween := create_tween()
	tween.tween_property(self, "_shimmer", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: _shimmer = -1.0)


func _pulse(property: String) -> void:
	set(property, 1.0)
	create_tween().tween_property(self, property, 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Level start: the ring draws round, the ice freezes over, the twin outline
## and master halo pulse in; a spinner also does one full turn.
func play_special_intro(delay: float, duration: float) -> void:
	special_reveal = 0.0
	_kill(_special_tween)
	_special_tween = create_tween()
	_special_tween.tween_property(self, "special_reveal", 1.0, duration).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if is_spinner:
		_kill(_turn_tween)
		rotation = _target_rotation - TAU
		_turn_tween = create_tween()
		_turn_tween.tween_property(self, "rotation", _target_rotation, duration * 1.4).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Ends the level-start animation of the special look at once.
func finish_special_intro() -> void:
	_kill(_special_tween)
	special_reveal = 1.0
	if is_spinner and not is_exiting:
		_kill(_turn_tween)
		rotation = _target_rotation


## A spinner turns (clockwise) to face [param new_direction].
func turn_to(new_direction: Arrow.Direction) -> void:
	if new_direction == direction or is_exiting:
		return
	var steps := 0
	while Arrow.clockwise(direction, steps) != new_direction:
		steps += 1
	direction = new_direction
	_target_rotation += steps * PI * 0.5
	_kill(_turn_tween)
	_turn_tween = create_tween()
	_turn_tween.tween_property(self, "rotation", _target_rotation, TURN_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _play_thaw() -> void:
	_ice = 1.0
	var tween := create_tween()
	tween.tween_property(self, "_ice", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Jumps to the end of the arrival animation.
func finish_arrival() -> void:
	if _motion_tween != null and _motion_tween.is_valid() and not is_exiting:
		_motion_tween.kill()
		position = _arrival_target
		modulate = Color.WHITE
		scale = Vector2.ONE
		_trail.clear()
		_activation = 0.0


## Slides the arrow [param distance_cells] cells forward while fading out,
## then frees itself.
func play_exit(distance_cells: float, delay: float = 0.0) -> void:
	is_exiting = true
	z_index = 2
	badge_alpha = 0.0
	_kill(_turn_tween)
	rotation = _target_rotation
	_kill(_motion_tween)
	_kill(_flash_tween)
	_kill(_unlock_tween)
	_kill(_wrong_tween)
	_flash = 0.0
	_wrong = 0.0
	_warmth = 1.0
	var target := position + Vector2(Arrow.direction_to_vector(direction)) * distance_cells * cell_size
	var duration := maxf(distance_cells / EXIT_SPEED_CELLS_PER_SECOND, MIN_EXIT_DURATION)
	_motion_tween = create_tween().set_parallel()
	_motion_tween.tween_property(self, "position", target, duration).set_delay(delay) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_motion_tween.tween_property(self, "modulate:a", 0.0, duration).set_delay(delay) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_motion_tween.chain().tween_callback(_on_exit_done)


## Short forward nudge plus a coral tint: "you can't go yet".
## Used both when the path is blocked and when the arrow is locked.
## A finger is resting on the arrow: it dips slightly.
func set_pressed(pressed: bool) -> void:
	if is_exiting:
		return
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE * (0.88 if pressed else 1.0), 0.08).set_trans(Tween.TRANS_SINE)


func play_blocked() -> void:
	if is_exiting:
		return
	_kill(_motion_tween)
	_motion_tween = create_tween()
	_motion_tween.tween_property(self, "_bump", 0.12, 0.06).set_ease(Tween.EASE_OUT)
	_motion_tween.tween_property(self, "_bump", 0.0, 0.16) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	flash()


## Briefly tints the arrow coral (also points out a blocker or a key).
func flash() -> void:
	if is_exiting:
		return
	_kill(_flash_tween)
	_flash = 1.0
	_flash_tween = create_tween()
	_flash_tween.tween_property(self, "_flash", 0.0, 0.35)


## The padlock springs open and fades while the arrow warms from steel to
## gold. Ends with is_locked = false.
func play_unlock(delay: float = 0.0) -> void:
	if is_exiting or not is_locked:
		return
	_kill(_unlock_tween)
	_unlock_tween = create_tween().set_parallel()
	_unlock_tween.tween_property(self, "_unlock_progress", 1.0, UNLOCK_DURATION).set_delay(delay) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_unlock_tween.tween_property(self, "_warmth", 1.0, UNLOCK_DURATION).set_delay(delay + 0.08)
	_unlock_tween.chain().tween_callback(func() -> void: is_locked = false)


func is_unlocking() -> bool:
	return _unlock_tween != null and _unlock_tween.is_valid()


func _badge_position(chain_direction: Vector2, fallback: Vector2) -> Vector2:
	var direction := chain_direction.normalized() if chain_direction.length() > 0.01 else fallback
	return direction * BADGE_DISTANCE_CELLS * cell_size


func _metal_color(height: float) -> Color:
	var gold := _three_stop(metal[0], metal[1], metal[2], height)
	var steel := _three_stop(Palette.STEEL_LIGHT, Palette.STEEL, Palette.STEEL_DARK, height)
	var red := _three_stop(WRONG_METAL[0], WRONG_METAL[1], WRONG_METAL[2], height)
	return steel.lerp(gold, _warmth).lerp(red, _wrong).lerp(Palette.CORAL, _flash)


## A small dark disc with a white cross on a red (already tried) arrow, so
## it reads without relying on colour (colour-blind players).
func _draw_wrong_mark(center: Vector2) -> void:
	var radius := cell_size * 0.11
	var alpha := _wrong
	draw_circle(center, radius, Color(Palette.OBSIDIAN, 0.92 * alpha), true, -1.0, true)
	draw_arc(center, radius, 0.0, TAU, 24, Color(Color.WHITE, 0.35 * alpha), maxf(cell_size * 0.012, 1.0), true)
	var arm := radius * 0.48
	var width := maxf(cell_size * 0.028, 1.5)
	draw_line(center + Vector2(-arm, -arm), center + Vector2(arm, arm), Color(Color.WHITE, alpha), width, true)
	draw_line(center + Vector2(-arm, arm), center + Vector2(arm, -arm), Color(Color.WHITE, alpha), width, true)


func has_wrong_mark() -> bool:
	return _wrong > 0.01


func _draw_key_ring(center: Vector2) -> void:
	var color := Color(1, 1, 1, badge_alpha)
	draw_circle(center, cell_size * 0.1, Palette.OBSIDIAN * color)
	draw_arc(center, cell_size * 0.068, 0.0, TAU, 24, Palette.KEY * color, cell_size * 0.036, true)


func _draw_padlock(center: Vector2) -> void:
	var alpha := badge_alpha * (1.0 - _unlock_progress)
	if alpha <= 0.0:
		return
	var grow := 1.0 + 0.4 * _unlock_progress + 0.35 * _badge_pop
	var unit := cell_size * 0.01 * grow
	draw_circle(center, unit * 17.0, Color(Palette.OBSIDIAN, alpha))
	draw_arc(center, unit * 17.0, 0.0, TAU, 28, Color(Palette.CHAIN, 0.45 * alpha), maxf(unit * 1.2, 1.0), true)
	# Shackle lifts and swings open as the lock releases.
	var shackle_center := center + Vector2(unit * 1.5 * _unlock_progress, -unit * (2.5 + 5.0 * _unlock_progress))
	draw_arc(shackle_center, unit * 5.0, PI, TAU, 12, Color(Palette.STEEL_LIGHT, alpha), unit * 2.6, true)
	draw_rect(Rect2(center + Vector2(-unit * 7.5, -unit * 2.0), Vector2(unit * 15.0, unit * 11.0)), Color(Palette.CHAIN, alpha))
	draw_rect(Rect2(center + Vector2(-unit * 7.5, -unit * 2.0), Vector2(unit * 15.0, unit * 3.0)), Color(Palette.STEEL_LIGHT, alpha * 0.8))
	if lock_count >= 2 or _badge_pop > 0.0:
		var fading := 1.0 if lock_count >= 2 else _badge_pop
		draw_string(_badge_font, center + Vector2(unit * 13.0, -unit * (9.0 + 8.0 * (1.0 - fading))), "×2", HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(unit * 16.0), Color(Palette.GOLD, alpha * fading))


## Flies the arrow along a bending path (mirrors, black holes) and off the
## board. [param points]: {"pos": local position, "kind", "dir"} from the
## arrow's cell to just past the edge (see PathTracer waypoint kinds).
func play_exit_path(points: Array[Dictionary]) -> void:
	is_exiting = true
	z_index = 2
	badge_alpha = 0.0
	_kill(_turn_tween)
	rotation = _target_rotation
	_kill(_motion_tween)
	_kill(_flash_tween)
	_kill(_unlock_tween)
	_kill(_wrong_tween)
	_flash = 0.0
	_wrong = 0.0
	_warmth = 1.0
	var tween := create_tween()
	_motion_tween = tween
	var current := position
	var angle := rotation
	for index: int in range(1, points.size()):
		var point: Dictionary = points[index]
		var target: Vector2 = point["pos"]
		var last := index == points.size() - 1
		if point["kind"] == PathTracer.EMERGE:
			# Out of the white hole: appear there and grow back.
			tween.tween_callback(func() -> void: position = target)
			tween.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(self, "modulate:a", 1.0, 0.1)
			current = target
			continue
		var duration := maxf(current.distance_to(target) / maxf(cell_size, 1.0) / EXIT_SPEED_CELLS_PER_SECOND, 0.04)
		var move := tween.tween_property(self, "position", target, duration)
		if last:
			move.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(self, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		match point["kind"]:
			PathTracer.TURN:
				var turned := angle + wrapf(Vector2(Arrow.direction_to_vector(point["dir"])).angle() - angle, -PI, PI)
				tween.tween_property(self, "rotation", turned, 0.08).set_trans(Tween.TRANS_SINE)
				angle = turned
			PathTracer.ENTER:
				# Swallowed: spin down into the black hole.
				tween.tween_property(self, "scale", Vector2.ONE * 0.12, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tween.parallel().tween_property(self, "modulate:a", 0.15, 0.14)
		current = target
	tween.tween_callback(_on_exit_done)


func _on_exit_done() -> void:
	exit_finished.emit()
	queue_free()


static func _three_stop(top: Color, middle: Color, bottom: Color, t: float) -> Color:
	return top.lerp(middle, t / 0.45) if t < 0.45 else middle.lerp(bottom, (t - 0.45) / 0.55)


static func _make_glow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	# White, tinted by the theme colour when drawn.
	gradient.set_color(0, Color(1, 1, 1, 1.0))
	gradient.set_color(1, Color(1, 1, 1, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	return texture


static func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
