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
## Arrows are drawn this much smaller than their cell, so the board breathes.
## Taps still use the whole cell.
const ARROW_SCALE := 0.8
## The master arrow is drawn this much larger than a normal arrow.
const MASTER_SCALE := 1.22
## Each theme's own arrow, pointing right, in units of half a cell (see
## ArrowTheme "style"). Rock arrows are the same shape chipped in stone; the
## master arrow has its own (see MASTER_ART).
const STYLE_SHAPES: Dictionary[String, Array] = {
	# Gold: the bold classic arrow.
	"classic": [Vector2(-0.6, -0.2), Vector2(0.05, -0.2), Vector2(0.05, -0.5), Vector2(0.66, 0.0), Vector2(0.05, 0.5), Vector2(0.05, 0.2), Vector2(-0.6, 0.2)],
	# Emerald: a slender spear, a long diamond head over a flared guard.
	"spear": [Vector2(0.68, 0.0), Vector2(0.22, -0.27), Vector2(0.06, -0.44), Vector2(-0.04, -0.15), Vector2(-0.5, -0.1), Vector2(-0.64, -0.17), Vector2(-0.58, 0.0), Vector2(-0.64, 0.17), Vector2(-0.5, 0.1), Vector2(-0.04, 0.15), Vector2(0.06, 0.44), Vector2(0.22, 0.27)],
	# Sapphire: a notched kite blade, leaded like stained glass.
	"stained": [Vector2(0.7, 0.0), Vector2(0.28, -0.28), Vector2(0.16, -0.47), Vector2(-0.06, -0.26), Vector2(-0.62, -0.09), Vector2(-0.62, 0.09), Vector2(-0.06, 0.26), Vector2(0.16, 0.47), Vector2(0.28, 0.28)],
	# Black: the black diamond rocket (painted), a wide nose and swept fins.
	"rocket": [Vector2(0.678, 0), Vector2(0.24, 0.29), Vector2(0.103, 0.123), Vector2(-0.045, 0.135), Vector2(-0.565, 0.263), Vector2(-0.645, 0.24), Vector2(-0.507, 0.105), Vector2(-0.645, 0.116), Vector2(-0.645, -0.116), Vector2(-0.507, -0.105), Vector2(-0.645, -0.24), Vector2(-0.565, -0.263), Vector2(-0.045, -0.135), Vector2(0.103, -0.123), Vector2(0.24, -0.29)],
	# The painted arrows' outlines (Ruby, Snowflake).
	"ruby_art": [Vector2(0.68, 0.0), Vector2(0.1, -0.36), Vector2(-0.12, -0.18), Vector2(-0.62, -0.12), Vector2(-0.62, 0.12), Vector2(-0.12, 0.18), Vector2(0.1, 0.36)],
	"glacier_art": [Vector2(0.7, 0.0), Vector2(-0.2, -0.46), Vector2(-0.1, -0.12), Vector2(-0.62, -0.1), Vector2(-0.62, 0.1), Vector2(-0.1, 0.12), Vector2(-0.2, 0.46)],
}
## Themes drawn from their own painted arrow (pointing up in the picture);
## their outline (for rock, shadows and animations) is the shape
## of the same name above.
const SKIN_ART: Dictionary[String, Texture2D] = {
	"ruby_art": preload("res://assets/arrow_skins/ruby_arrow.png"),
	"glacier_art": preload("res://assets/arrow_skins/glacier_arrow.png"),
	"rocket": preload("res://assets/arrow_skins/rocket_arrow.svg"),
}
## Painted arrows with a second picture for when they're locked (a tint can't
## brighten a black arrow). The two crossfade as it unlocks.
const LOCKED_ART: Dictionary[String, Texture2D] = {
	"rocket": preload("res://assets/arrow_skins/rocket_arrow_locked.svg"),
}
## The master arrow is the same royal piece in every theme (painted by
## art_sources/master/make_master.py), duller while locked.
const MASTER_ART := preload("res://assets/arrow_skins/master_arrow.svg")
const MASTER_ART_LOCKED := preload("res://assets/arrow_skins/master_arrow_locked.svg")
const MASTER_SHAPE: Array[Vector2] = [Vector2(0.673, 0.000), Vector2(-0.020, 0.397), Vector2(0.094, 0.162), Vector2(0.013, 0.108), Vector2(-0.128, 0.114), Vector2(-0.202, 0.074), Vector2(-0.370, 0.209), Vector2(-0.552, 0.209), Vector2(-0.673, 0.182), Vector2(-0.673, 0.000), Vector2(-0.673, -0.182), Vector2(-0.552, -0.209), Vector2(-0.370, -0.209), Vector2(-0.202, -0.074), Vector2(-0.128, -0.114), Vector2(0.013, -0.108), Vector2(0.094, -0.162), Vector2(-0.020, -0.397)]
## Its diamond heart (half cells along the arrow) and its halo.
const MASTER_HEART := 0.36
const MASTER_GLOW := Color("B46BFF")
## Some designs are drawn smaller than the cell's usual arrow (they read as
## bigger: wide blades, glowing pictures).
const STYLE_SCALE: Dictionary[String, float] = {
	"stained": 0.82, "rocket": 0.9, "ruby_art": 0.72, "glacier_art": 0.72,
}
## The painted arrow's length, in half cells (a touch longer than the
## drawn shapes: the picture has a soft glow around it).
const ART_LENGTH := 1.9
## The outline shapes (about 1.4 long) scaled up to match the picture.
const ART_OUTLINE := ART_LENGTH / 1.4
## The polished-metal look: a soft shadow below (in cells, screen-down),
## a dark rim and a shine along the top of the shaft.
const SHADOW_DROP_CELLS := 0.05
const SHADOW_ALPHA := 0.35
## Badges sit where their chain meets the arrow: this far from the cell
## centre, in cells, matching ChainLayer.END_INSET_CELLS.
const BADGE_DISTANCE_CELLS := ChainLayer.END_INSET_CELLS
## Used when no chain direction is known.
const DEFAULT_LOCK_DIRECTION := Vector2(0.7071, -0.7071)
const DEFAULT_KEY_DIRECTION := Vector2(-0.7071, 0.7071)

static var _badge_font: Font

var arrow_id: int = -1
## Light / mid / dark stops for a free arrow's metal (the arrow theme).
var metal: PackedColorArray = ArrowTheme.colors_of(ArrowTheme.THEMES[0]):
	set(value):
		if value.size() == 3 and value != metal:
			metal = value
			queue_redraw()
## The theme's skin: "metal", or "ice" (see-through frosted ice, Snowflake).
var skin: String = "metal":
	set(value):
		if value != skin:
			skin = value
			queue_redraw()
## The theme's edge colour; transparent = the dark stop darkened.
var rim: Color = Color.TRANSPARENT:
	set(value):
		if value != rim:
			rim = value
			queue_redraw()
## The theme's twist-arrow trail / landing colour and landing burst points.
var entrance_accent: Color = Palette.GOLD
var entrance_burst: int = 0
## The theme's arrow design (see STYLE_SHAPES).
var style: String = "classic":
	set(value):
		if value != style and STYLE_SHAPES.has(value):
			style = value
			queue_redraw()
## The theme's living animation (see ArrowTheme): "shine", "twinkle",
## "starlight", "facets", "rim_spark" or "frost".
var idle_effect: String = "shine"
## 0..1 while the living animation plays (-1 = none).
var _idle: float = -1.0:
	set(value):
		_idle = value
		queue_redraw()
var _idle_tween: Tween
const IDLE_SECONDS := 0.9
## Locked arrows' metal (the theme's): light / mid / dark.
var lock_metal: PackedColorArray = PackedColorArray([Palette.STEEL_LIGHT, Palette.STEEL, Palette.STEEL_DARK]):
	set(value):
		if value.size() == 3 and value != lock_metal:
			lock_metal = value
			queue_redraw()
## Rock arrows are carved stone (light / mid / dark), whatever the theme.
const ROCK_STONE: Array[Color] = [Color("D2CBBC"), Color("8F887B"), Color("4A453D")]
const ROCK_EDGE := Color("2B2722")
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

## The master arrow: larger, a royal jewelled piece with a soft halo (whatever
## the theme). Releasing it clears the level.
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
const ROCK_COLOR := Color("8A8F9C")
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
## A rock arrow: a stone rides on its tail (it drops a stone as it leaves).
var is_rock: bool = false:
	set(value):
		if value == is_rock:
			return
		is_rock = value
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
## 0..1 while the special look (spin ring, ice, twin jewel, master diamond)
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
## Snowflake twist arrival: the lightning bolt (0..1 brightness), its path
## and branches (screen space, relative to the arrow) and its height.
var _bolt: float = 0.0:
	set(value):
		_bolt = value
		queue_redraw()
var _bolt_points := PackedVector2Array()
var _bolt_branches: Array[PackedVector2Array] = []
var _bolt_height: float = 400.0
var _land_tween: Tween
## The theme's padlock and chain metals (ArrowTheme padlock_of / chain_of);
## [] is the classic gold padlock on a steel shackle.
var padlock_metal := PackedColorArray():
	set(value):
		padlock_metal = value
		queue_redraw()
var chain_metal := PackedColorArray():
	set(value):
		chain_metal = value
		queue_redraw()
## A rocket's exhaust flicker (seconds since it fired).
var _flame_time: float = 0.0
## The tail trail's look: "" (the twist arrows' glowing line), "ember" or
## "frost" (a released arrow's trail, see exit_trail).
var _trail_kind: String = ""
## The theme's trail behind a released arrow ("", "ember", "frost").
var exit_trail: String = ""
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


func _init() -> void:
	# Only a flying rocket needs per-frame updates.
	set_process(false)


func setup(arrow: Arrow) -> void:
	arrow_id = arrow.id
	direction = arrow.direction
	rotation = Vector2(Arrow.direction_to_vector(direction)).angle()
	_target_rotation = rotation
	if _badge_font == null:
		_badge_font = GameTheme.font(900)


func _draw() -> void:
	var half: float = cell_size * 0.5 * ARROW_SCALE * (MASTER_SCALE if is_master else float(STYLE_SCALE.get(style, 1.0)))
	var offset := Vector2(_bump * cell_size, 0.0)
	if _trail.size() > 1:
		_draw_trail()
	if _bolt > 0.0 and _bolt_points.size() > 1:
		_draw_bolt()
	if is_exiting and style == "rocket":
		_draw_flame(offset, half)
	var body := _draw_metal_body(offset, half)
	if _idle >= 0.0:
		_draw_idle(body, offset, half)
	if _shimmer > 0.0:
		draw_colored_polygon(body, Color(1, 1, 1, 0.32 * sin(PI * _shimmer)))
	_draw_overlays(offset, half)


## Everything drawn over the arrow's body: activation burst,
## spinner ring, jewel, rock, ice and badges.
func _draw_overlays(offset: Vector2, half: float) -> void:
	if _activation > 0.0:
		_draw_activation()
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


## The arrow's body: a soft shadow below, the metal lit from the top of the
## screen, a rim and a shine along the shaft. The Snowflake theme makes free
## arrows see-through frosted ice; the master arrow gets a double gold rim
## and a diamond. Returns its outline (the twins' shimmer reuses it).
func _draw_metal_body(offset: Vector2, half: float) -> PackedVector2Array:
	# How icy it looks (locked arrows stay steel, so the ice fades with warmth).
	var stone := is_rock and not is_master
	if is_master or (SKIN_ART.has(style) and not stone):
		return _draw_art_body(offset, half)
	var frost := _warmth * (1.0 - _wrong) * (1.0 - _flash) if skin == "ice" and not stone else 0.0
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for point: Vector2 in (_rock_shape() if stone else _shape()):
		var local := offset + point * half
		points.append(local)
		# Light comes from the top of the screen, whatever the rotation.
		var height := clampf(local.rotated(rotation).y / (half * 1.1) * 0.5 + 0.5, 0.0, 1.0)
		colors.append(Color(_metal_color(height), 1.0 - 0.3 * frost))
	if not is_exiting:
		var down := Vector2(0, cell_size * SHADOW_DROP_CELLS).rotated(-rotation)
		var shadow := PackedVector2Array()
		for point: Vector2 in points:
			shadow.append(point + down)
		draw_colored_polygon(shadow, Color(0, 0, 0, SHADOW_ALPHA * (1.0 - 0.5 * frost)))
	var closed := points.duplicate()
	closed.append(points[0])
	var rim_width := maxf(cell_size * 0.035, 1.5)
	if stone:
		draw_polyline(closed, ROCK_EDGE, rim_width * 1.2, true)
	else:
		# Frost edge: white on the dark board, icy blue on the light one.
		var frost_edge := Color("3F86B0") if Palette.is_light else Color(1, 1, 1, 0.9)
		draw_polyline(closed, _rim_color().lerp(frost_edge, frost), rim_width, true)
	draw_polygon(points, colors)
	if stone:
		_draw_stone_details(offset, half)
	else:
		_draw_style_details(offset, half, frost)
	if frost > 0.0:
		_draw_frost(offset, half, frost)
	return points


func _stops() -> Array:
	return ROCK_STONE if is_rock else Array(metal)


## Can it play its living animation now (free, settled, not leaving)?
func can_idle() -> bool:
	return not is_exiting and not is_locked and _wrong <= 0.0 and _idle < 0.0 and is_equal_approx(special_reveal, 1.0) and is_equal_approx(modulate.a, 1.0) and _trail.is_empty()


## Plays the theme's living animation once.
func play_idle() -> void:
	_kill(_idle_tween)
	_idle = 0.0
	_idle_tween = create_tween()
	_idle_tween.tween_property(self, "_idle", 1.0, IDLE_SECONDS)
	_idle_tween.tween_callback(func() -> void: _idle = -1.0)


## Stops the living animation (the arrow is pressed, leaves or is reset).
func stop_idle() -> void:
	if _idle < 0.0:
		return
	_kill(_idle_tween)
	_idle = -1.0


func is_idling() -> bool:
	return _idle >= 0.0


## The theme's living animation, drawn over the body.
func _draw_idle(body: PackedVector2Array, offset: Vector2, half: float) -> void:
	var t := _idle
	var peak := sin(PI * t)
	if is_master:
		_draw_rim_spark(body, t, Palette.GOLD_LIGHT)
		_draw_glint(offset + Vector2(MASTER_HEART, 0.0) * half, half * 0.6 * peak, peak)
		return
	match idle_effect:
		"shine":
			_draw_shine_band(body, offset, half, t, 0.5)
		"twinkle":
			draw_colored_polygon(body, Color(1, 1, 1, 0.16 * peak))
			_draw_glint(offset + Vector2(0.3, -0.18) * half, half * 0.42 * peak, peak)
		"starlight":
			for index: int in 3:
				var local := clampf((t - index * 0.22) / 0.45, 0.0, 1.0)
				var star := sin(PI * local)
				_draw_glint(offset + Vector2(-0.4 + index * 0.4, -0.08 + 0.08 * (index % 2)) * half, half * 0.3 * star, star)
		"facets":
			# Ruby: its facets catch the light one after another (no pulse).
			var facets: Array[PackedVector2Array] = [
				PackedVector2Array([Vector2(0.62, 0.0), Vector2(0.3, -0.13), Vector2(0.3, 0.06)]),
				PackedVector2Array([Vector2(0.3, -0.13), Vector2(0.03, -0.32), Vector2(0.12, 0.0)]),
				PackedVector2Array([Vector2(0.3, 0.06), Vector2(0.12, 0.0), Vector2(0.03, 0.32)]),
			]
			for index: int in facets.size():
				var lit := sin(PI * clampf((t - index * 0.2) / 0.45, 0.0, 1.0))
				var facet := PackedVector2Array()
				for point: Vector2 in facets[index]:
					facet.append(offset + point * half)
				draw_colored_polygon(facet, Color(1, 0.92, 0.94, 0.5 * lit))
			_draw_glint(offset + Vector2(0.5, -0.05) * half, half * 0.3 * peak, peak)
		"rim_spark":
			_draw_rim_spark(body, t, rim if rim.a > 0.0 else Palette.GOLD_LIGHT)
		"frost":
			_draw_shine_band(body, offset, half, t, 0.35)
			_draw_glint(offset + Vector2(0.2, -0.15) * half, half * 0.36 * peak, peak)
			var down := Vector2(0, 1).rotated(-rotation)
			for index: int in 3:
				var start := offset + Vector2(-0.35 + index * 0.3, 0.1 * index) * half
				var fall := start + down * half * (0.2 + 0.9 * t) + Vector2(sin(t * 6.0 + index), 0).rotated(-rotation) * half * 0.06
				Stamp.draw_disc(self, fall, half * (0.05 - 0.01 * index), Color(1, 1, 1, 0.85 * peak))


## A slanted band of light sweeping from tail to head, kept inside the body.
func _draw_shine_band(body: PackedVector2Array, offset: Vector2, half: float, t: float, strength: float) -> void:
	var x := offset.x + lerpf(-0.95, 0.95, t) * half
	var band := PackedVector2Array([Vector2(x - 0.04 * half, -half), Vector2(x + 0.16 * half, -half), Vector2(x + 0.04 * half, half), Vector2(x - 0.16 * half, half)])
	for piece: PackedVector2Array in Geometry2D.intersect_polygons(body, band):
		draw_colored_polygon(piece, Color(1, 1, 1, strength * sin(PI * t)))


## A bright spark racing once around the arrow's edge, with a short tail.
func _draw_rim_spark(body: PackedVector2Array, t: float, color: Color) -> void:
	var perimeter := 0.0
	for index: int in body.size():
		perimeter += body[index].distance_to(body[(index + 1) % body.size()])
	var fade := sin(PI * t)
	for step: int in 5:
		var at := _point_on_outline(body, fposmod(t - step * 0.025, 1.0) * perimeter)
		Stamp.draw_disc(self, at, cell_size * (0.05 - step * 0.008), Color(color, fade * (1.0 - step * 0.18)))
	_draw_glint(_point_on_outline(body, t * perimeter), cell_size * 0.12 * fade, fade, color.lerp(Color.WHITE, 0.5))


static func _point_on_outline(points: PackedVector2Array, distance: float) -> Vector2:
	for index: int in points.size():
		var a := points[index]
		var b := points[(index + 1) % points.size()]
		var length := a.distance_to(b)
		if distance <= length:
			return a.lerp(b, distance / maxf(length, 0.001))
		distance -= length
	return points[0]


## A rock arrow's outline: the arrow's shape with chiselled, uneven edges
## (each edge broken into chips; the same rock always has the same chips).
func _rock_shape() -> Array[Vector2]:
	var chipped: Array[Vector2] = []
	var chip_seed := float(arrow_id) * 1.7
	var shape := _shape()
	for index: int in shape.size():
		var a: Vector2 = shape[index]
		var b: Vector2 = shape[(index + 1) % shape.size()]
		var normal := (b - a).orthogonal().normalized()
		chipped.append(a)
		var chips := 3 if a.distance_to(b) > 0.4 else 1
		for chip: int in range(1, chips + 1):
			var t := float(chip) / (chips + 1)
			var dent := sin(chip_seed + index * 3.1 + chip * 1.9) * 0.045
			chipped.append(a.lerp(b, t) + normal * dent)
	return chipped


## Carved stone: a few dark cracks, pale and dark specks, a dull lit edge.
func _draw_stone_details(offset: Vector2, half: float) -> void:
	var crack := Color(ROCK_EDGE, 0.75)
	var width := maxf(half * 0.04, 1.0)
	var chip_seed := float(arrow_id)
	draw_polyline(PackedVector2Array([offset + Vector2(-0.45, -0.17) * half, offset + Vector2(-0.3, -0.04 + 0.04 * sin(chip_seed)) * half, offset + Vector2(-0.18, 0.06) * half]), crack, width, true)
	draw_polyline(PackedVector2Array([offset + Vector2(0.12, 0.3) * half, offset + Vector2(0.22, 0.12) * half, offset + Vector2(0.36, 0.08 + 0.05 * cos(chip_seed)) * half]), crack, width, true)
	for speck: Vector3 in [Vector3(-0.5, 0.1, 0.035), Vector3(-0.08, -0.1, 0.03), Vector3(0.05, 0.14, 0.04), Vector3(0.3, -0.12, 0.03), Vector3(0.45, 0.05, 0.025)]:
		var light := int(speck.x * 10.0 + chip_seed) % 2 == 0
		Stamp.draw_disc(self, offset + Vector2(speck.x, speck.y) * half, half * speck.z, Color(1, 1, 1, 0.35) if light else Color(0, 0, 0, 0.3))
	draw_line(offset + Vector2(-0.5, -0.13) * half, offset + Vector2(-0.05, -0.13) * half, Color(1, 1, 1, 0.22), maxf(half * 0.05, 1.0), true)


## A painted arrow (Ruby, Black, Snowflake): the picture turned to point the
## arrow's way, with a soft shadow; locked it takes on the lock metal's
## shade, a wrong move turns it red. Returns its outline.
func _draw_art_body(offset: Vector2, half: float) -> PackedVector2Array:
	var art: Texture2D = MASTER_ART if is_master else SKIN_ART[style]
	var locked_art: Texture2D = MASTER_ART_LOCKED if is_master else LOCKED_ART.get(style)
	var length := half * ART_LENGTH
	var width := length * art.get_width() / float(art.get_height())
	# In the picture the arrow points up; turned a quarter it points along +x.
	var box := Rect2(Vector2(-width * 0.5, -length * 0.5), Vector2(width, length))
	if is_master:
		# A soft royal halo, brightest once it is free.
		var glow := (0.18 + 0.5 * _warmth) * special_reveal * (1.0 - _wrong)
		draw_texture_rect(_halo(), Rect2(offset - Vector2.ONE * half * 1.35, Vector2.ONE * half * 2.7), false, Color(MASTER_GLOW, glow))
	if not is_exiting:
		var down := Vector2(0, cell_size * SHADOW_DROP_CELLS).rotated(-rotation)
		draw_set_transform(offset + down, PI * 0.5)
		draw_texture_rect(art, box, false, Color(0, 0, 0, SHADOW_ALPHA * 0.8))
	var locked_tint := Color(lock_metal[0]).darkened(0.25)
	var tint := locked_tint.lerp(Color.WHITE, _warmth).lerp(Color(1.0, 0.45, 0.4), _wrong).lerp(Palette.CORAL, _flash)
	draw_set_transform(offset, PI * 0.5)
	if locked_art != null:
		tint = Color.WHITE.lerp(Color(1.0, 0.45, 0.4), _wrong).lerp(Palette.CORAL, _flash)
	draw_texture_rect(art, box, false, tint)
	if locked_art != null and _warmth < 1.0:
		draw_texture_rect(locked_art, box, false, Color(tint, 1.0 - _warmth))
	draw_set_transform(Vector2.ZERO)
	if is_master and special_reveal < 1.0:
		# Level start: its diamond flashes as it comes alive.
		var flash := sin(PI * special_reveal)
		_draw_glint(offset + Vector2(MASTER_HEART, 0.0) * half, half * 0.8 * flash, flash)
	var points := PackedVector2Array()
	for point: Vector2 in _shape():
		points.append(offset + point * half * ART_OUTLINE)
	return points


static var _halo_texture: GradientTexture2D


## A soft round glow, white in the middle (tint it).
static func _halo() -> Texture2D:
	if _halo_texture == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.15), Color(1, 1, 1, 0)])
		_halo_texture = GradientTexture2D.new()
		_halo_texture.gradient = gradient
		_halo_texture.fill = GradientTexture2D.FILL_RADIAL
		_halo_texture.fill_from = Vector2(0.5, 0.5)
		_halo_texture.fill_to = Vector2(0.5, 0.0)
	return _halo_texture


## This arrow's outline (its theme's design).
func _shape() -> Array:
	if is_master:
		return MASTER_SHAPE
	return STYLE_SHAPES.get(style, STYLE_SHAPES["classic"])


## The theme's details over the body. Gold trims fade to the lock metal
## while the arrow is locked, like the rest of it.
func _draw_style_details(offset: Vector2, half: float, frost: float) -> void:
	var warm := _warmth * (1.0 - _wrong)
	var trim := Palette.GOLD.lerp(_metal_color(0.3), 1.0 - warm)
	var trim_dark := Palette.GOLD_DARK.lerp(_metal_color(0.9), 1.0 - warm)
	var width := maxf(half * 0.045, 1.0)
	var light := Color(1, 1, 1, 0.45 + 0.3 * frost)
	match style:
		"classic":
			# The original gold arrow: a shine along the shaft.
			draw_line(offset + Vector2(-0.48, -0.1) * half, offset + Vector2(0.0, -0.1) * half, light, maxf(half * 0.06, 1.0), true)
		"spear":
			# A bright ridge down the head, a gold guard with an emerald stone,
			# a gold ring at the butt.
			draw_line(offset + Vector2(0.6, 0.0) * half, offset + Vector2(0.1, 0.0) * half, light, width, true)
			_draw_diamond_shape(offset + Vector2(0.02, 0.0) * half, half * 0.13, half * 0.22, trim, trim_dark)
			_draw_diamond_shape(offset + Vector2(0.02, 0.0) * half, half * 0.06, half * 0.1, Color("7DF0B0").lerp(_metal_color(0.3), 1.0 - warm), Color(0, 0, 0, 0))
			draw_line(offset + Vector2(-0.5, -0.12) * half, offset + Vector2(-0.5, 0.12) * half, trim, width * 1.6, true)
		"stained":
			# Gold leading: a spine and two curved ribs, panes of violet and
			# teal glass between them, two small violet gems.
			var panes: Array[PackedVector2Array] = [
				PackedVector2Array([Vector2(0.6, 0.0), Vector2(0.3, -0.26), Vector2(0.1, -0.12)]),
				PackedVector2Array([Vector2(0.1, 0.12), Vector2(0.3, 0.26), Vector2(0.6, 0.0)]),
				PackedVector2Array([Vector2(-0.06, -0.22), Vector2(-0.52, -0.06), Vector2(-0.1, -0.05)]),
				PackedVector2Array([Vector2(-0.1, 0.05), Vector2(-0.52, 0.06), Vector2(-0.06, 0.22)]),
			]
			for index: int in panes.size():
				var pane := PackedVector2Array()
				for point: Vector2 in panes[index]:
					pane.append(offset + point * half)
				draw_colored_polygon(pane, Color(Color("8B6CFF") if index % 2 == 0 else Color("37D3E8"), 0.35 * warm))
			draw_line(offset + Vector2(0.62, 0.0) * half, offset + Vector2(-0.56, 0.0) * half, trim, width, true)
			for side: float in [-1.0, 1.0]:
				draw_polyline(PackedVector2Array([offset + Vector2(0.4, 0.2 * side) * half, offset + Vector2(0.08, 0.1 * side) * half, offset + Vector2(-0.3, 0.13 * side) * half]), trim, width * 0.8, true)
			for gem: Vector2 in [Vector2(0.18, 0.0), Vector2(-0.28, 0.0)]:
				_draw_diamond_shape(offset + gem * half, half * 0.06, half * 0.09, Color("C79BFF").lerp(_metal_color(0.3), 1.0 - warm), trim_dark)


## A small diamond (a gem or a guard): [param w] / [param h] half sizes.
func _draw_diamond_shape(center: Vector2, w: float, h: float, fill: Color, edge: Color) -> void:
	var points := PackedVector2Array([center + Vector2(w, 0), center + Vector2(0, h), center + Vector2(-w, 0), center + Vector2(0, -h)])
	draw_colored_polygon(points, fill)
	if edge.a > 0.0:
		var closed := points.duplicate()
		closed.append(points[0])
		draw_polyline(closed, edge, maxf(w * 0.25, 1.0), true)
	draw_line(center + Vector2(-w * 0.3, -h * 0.4), center + Vector2(w * 0.2, -h * 0.55), Color(1, 1, 1, 0.6 * fill.a), maxf(w * 0.18, 1.0), true)


## Fire from a rocket's tail while it flies off: a flickering flame,
## orange outside and yellow-white inside, with sparks streaming behind.
func _draw_flame(offset: Vector2, half: float) -> void:
	var tail := offset + Vector2(-0.84, 0.0) * half
	var flicker := 1.0 + 0.1 * sin(_flame_time * 47.0) + 0.07 * sin(_flame_time * 83.0)
	var length := half * (0.9 + 0.8 * minf(_flame_time * 5.0, 1.0)) * flicker
	# A violet heat haze, the orange flame, a white-gold core.
	_draw_jet(tail, length * 1.2, half * 0.25, Color(0.62, 0.25, 1.0, 0.5), Color(0.75, 0.15, 0.6, 0.0))
	_draw_jet(tail, length, half * 0.17, Color(1.0, 0.62, 0.12, 0.95), Color(1.0, 0.2, 0.05, 0.0))
	_draw_jet(tail, length * 0.6, half * 0.09, Color(1.0, 0.98, 0.85, 1.0), Color(1.0, 0.8, 0.3, 0.1))
	for index: int in 8:
		var age := fmod(_flame_time * 3.0 + index * 0.137, 1.0)
		var spark := tail + Vector2(-length * (0.3 + 1.1 * age), sin(index * 2.7 + _flame_time * 9.0) * half * 0.26 * age)
		var tint := Color(1.0, 0.8 - 0.35 * age, 0.3) if index % 3 > 0 else Color(0.8, 0.55, 1.0)
		Stamp.draw_disc(self, spark, half * 0.05 * (1.0 - age) + 0.6, Color(tint, 1.0 - age))


## One smooth flame tongue: swells just behind the nozzle, then tapers away.
func _draw_jet(tail: Vector2, length: float, width: float, hot: Color, cool: Color) -> void:
	const STEPS := 9
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for side: int in [1, -1]:
		for index: int in STEPS:
			var t := float(index if side > 0 else STEPS - 1 - index) / STEPS
			var swell := (0.75 + 0.9 * t) * pow(1.0 - t, 0.8)
			points.append(tail + Vector2(-length * t, width * swell * side))
			colors.append(hot.lerp(cool, t))
		if side > 0:
			points.append(tail + Vector2(-length, 0.0))
			colors.append(cool)
	draw_polygon(points, colors)


func _process(delta: float) -> void:
	_flame_time += delta
	if is_exiting and not _trail_kind.is_empty():
		_trail.push_front(position)
		if _trail.size() > TRAIL_LENGTH + 3:
			_trail.pop_back()
	queue_redraw()


func _rim_color() -> Color:
	var plain := _metal_color(1.0).darkened(0.55)
	if rim.a > 0.0:
		plain = plain.lerp(rim, _warmth * (1.0 - _wrong))
	# A wrong move: a deep red edge around the red metal.
	return plain.lerp(Color("7A1510"), _wrong)


## Snowflake: facet lines like cut ice, frost specks and a glint.
func _draw_frost(offset: Vector2, half: float, frost: float) -> void:
	var line := Color(1, 1, 1, 0.45 * frost)
	var width := maxf(half * 0.035, 1.0)
	var facets: Array[Vector2] = [
		Vector2(-0.55, 0.0), Vector2(0.05, 0.0),
		Vector2(0.05, -0.45), Vector2(0.28, 0.0),
		Vector2(0.28, 0.0), Vector2(0.05, 0.45),
		Vector2(0.28, 0.0), Vector2(0.6, 0.0),
		Vector2(-0.3, -0.18), Vector2(-0.12, 0.0),
		Vector2(-0.12, 0.0), Vector2(-0.3, 0.18),
	]
	for index: int in range(0, facets.size(), 2):
		draw_line(offset + facets[index] * half, offset + facets[index + 1] * half, line, width, true)
	for speck: Vector3 in [Vector3(-0.42, 0.1, 0.05), Vector3(-0.05, -0.12, 0.04), Vector3(0.18, 0.22, 0.045), Vector3(0.38, -0.12, 0.035)]:
		Stamp.draw_disc(self, offset + Vector2(speck.x, speck.y) * half, half * speck.z, Color(1, 1, 1, 0.8 * frost))
	_draw_glint(offset + Vector2(0.15, -0.2) * half, half * 0.16, frost)


## As it leaves: rockets fire their engine, Ruby and Snowflake arrows stream
## a trail from the tail (both animate each frame while flying).
func _fire_rocket() -> void:
	_trail.clear()
	_trail_kind = exit_trail
	if style == "rocket" or not exit_trail.is_empty():
		_flame_time = 0.0
		set_process(true)


## A glint of light (Sparkle: a soft halo and tapering rays, not a "+").
func _draw_glint(at: Vector2, reach: float, alpha: float, color: Color = Color.WHITE) -> void:
	if reach <= 0.0 or alpha <= 0.0:
		return
	Sparkle.draw(self, at, reach, Color(color, 0.9 * alpha))


## The golden energy trail behind a twist arrow travelling in.
func _draw_trail() -> void:
	if not _trail_kind.is_empty():
		_draw_tail_trail()
		return
	var previous := Vector2.ZERO
	for index: int in range(1, _trail.size()):
		var fade := 1.0 - float(index) / _trail.size()
		var local := (_trail[index] - position).rotated(-rotation)
		draw_line(previous, local, Color(entrance_accent, 0.3 * fade), cell_size * 0.26 * fade + 1.0, true)
		draw_line(previous, local, Color(entrance_accent.lightened(0.6), 0.75 * fade), cell_size * 0.08 * fade + 1.0, true)
		previous = local


## The trail streaming from a released arrow's tail as it flies off, per
## theme: glowing red embers (Ruby), an icy streak shedding frost crystals
## (Snowflake).
func _draw_tail_trail() -> void:
	# Sized to the arrow itself (styles draw smaller than the cell).
	var half := cell_size * 0.5 * ARROW_SCALE * float(STYLE_SCALE.get(style, 1.0))
	var tail := Vector2(-0.6 * half, 0.0)
	var points: Array[Vector2] = [tail]
	for index: int in range(1, _trail.size()):
		points.append((_trail[index] - position).rotated(-rotation) + tail)
	var length := 0.0
	for index: int in range(1, points.size()):
		length += points[index - 1].distance_to(points[index])
	if length < 1.0:
		return
	# A soft streak: round glows every few pixels, shrinking and fading
	# toward the end, a bright thin core, and the theme's particles.
	var step := maxf(half * 0.12, 1.5)
	var walked := 0.0
	var spark := 0
	for index: int in range(1, points.size()):
		var a := points[index - 1]
		var b := points[index]
		var segment := a.distance_to(b)
		var t := 0.0
		while t < segment:
			var at := a.lerp(b, t / segment)
			var fade := 1.0 - (walked + t) / length
			match _trail_kind:
				"ember":
					Stamp.draw_disc(self, at, half * 0.22 * fade + 0.6, Color(1.0, 0.22, 0.12, 0.22 * fade))
					Stamp.draw_disc(self, at, half * 0.07 * fade + 0.4, Color(1.0, 0.75, 0.4, 0.7 * fade))
				"frost":
					Stamp.draw_disc(self, at, half * 0.2 * fade + 0.6, Color(0.55, 0.85, 1.0, 0.2 * fade))
					Stamp.draw_disc(self, at, half * 0.06 * fade + 0.4, Color(1, 1, 1, 0.75 * fade))
			t += step
		walked += segment
		# Particles shed along the way, drifting off the streak.
		var fade_here := 1.0 - walked / length
		var drift := Vector2(0, sin(index * 2.3 + _flame_time * 6.0) * half * 0.3 * (1.0 - fade_here))
		match _trail_kind:
			"ember":
				Stamp.draw_disc(self, b + drift, half * 0.06 * fade_here + 0.5, Color(1.0, 0.55 + 0.35 * fade_here, 0.2, 0.95 * fade_here))
			"frost":
				if spark % 2 == 0:
					Sparkle.draw(self, b + drift, half * 0.32 * fade_here, Color(0.88, 0.97, 1.0, fade_here))
		spark += 1


## Landing: a ring in the theme's colour bursts out and a glow fades; some
## themes add points of light (a ruby's gem star, a snowflake).
func _draw_activation() -> void:
	var spread := 1.0 - _activation
	Stamp.draw_disc(self, Vector2.ZERO, cell_size * 0.45, Color(entrance_accent, 0.25 * _activation))
	draw_arc(Vector2.ZERO, cell_size * (0.35 + 0.45 * spread), 0.0, TAU, 40, Color(entrance_accent.lightened(0.45), 0.9 * _activation), maxf(cell_size * 0.05 * _activation, 1.0), true)
	if entrance_burst > 0:
		draw_set_transform(Vector2.ZERO, -rotation)
		for index: int in entrance_burst:
			var direction := Vector2.from_angle(TAU * index / entrance_burst - PI * 0.5)
			draw_line(direction * cell_size * (0.2 + 0.3 * spread), direction * cell_size * (0.45 + 0.4 * spread), Color(entrance_accent.lightened(0.6), _activation), maxf(cell_size * 0.04 * _activation, 1.0), true)
		draw_set_transform(Vector2.ZERO)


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


## The rock: a rough grey stone riding on the arrow's tail.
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
	Stamp.draw_disc(self, center + Vector2(-size * 0.25, -size * 0.45), size * 0.18, Color(1, 1, 1, 0.85))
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
		Stamp.draw_disc(self, badge_center, badge_radius, Palette.OBSIDIAN)
		draw_arc(badge_center, badge_radius, 0.0, TAU, 24, ICE_COLOR, maxf(cell_size * 0.02, 1.0), true)
		var font_size := int(cell_size * 0.24 * (1.0 + 0.5 * _ice_tick))
		var text := str(thaw_left)
		var text_size := _badge_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
		draw_string(_badge_font, badge_center + Vector2(-text_size.x * 0.5, text_size.y * 0.32), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, ICE_COLOR)


## Level start: the arrow flies in from [param start] to its cell and fades in.
## [param kind] is the theme's entrance: "fly" / "slide" (glide in from
## [param start]), "drop" (fall from [param start] and bounce), "snowfall"
## (drift down swaying), "sprout" (grow in place with a small twist),
## "crystallize" (a bright flash shrinking into place).
func play_arrival(start: Vector2, delay: float, duration: float, kind: String = "fly") -> void:
	_kill(_motion_tween)
	_arrival_target = position
	var target := position
	position = start
	modulate.a = 0.0
	_motion_tween = create_tween().set_parallel()
	match kind:
		"drop":
			_motion_tween.tween_property(self, "position", target, duration * 1.3).set_delay(delay) \
				.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			_motion_tween.tween_property(self, "modulate:a", 1.0, duration * 0.3).set_delay(delay)
		"snowfall":
			var sway := cell_size * 0.3
			_motion_tween.tween_method(func(t: float) -> void:
				var eased := 1.0 - pow(1.0 - t, 2.0)
				position = start.lerp(target, eased) + Vector2(sin(t * 9.0 + target.x * 0.05) * sway * (1.0 - t), 0.0), 0.0, 1.0, duration * 1.5).set_delay(delay)
			_motion_tween.tween_property(self, "modulate:a", 1.0, duration * 0.8).set_delay(delay)
		"sprout":
			scale = Vector2.ONE * 0.05
			rotation = _target_rotation - 0.7
			_motion_tween.tween_property(self, "scale", Vector2.ONE, duration).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_motion_tween.tween_property(self, "rotation", _target_rotation, duration).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_motion_tween.tween_property(self, "modulate:a", 1.0, duration * 0.3).set_delay(delay)
		"crystallize":
			scale = Vector2.ONE * 1.7
			modulate = Color(2.2, 1.5, 1.5, 0.0)
			_motion_tween.tween_property(self, "scale", Vector2.ONE, duration * 0.8).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_motion_tween.tween_property(self, "modulate", Color.WHITE, duration * 0.8).set_delay(delay)
		_:
			_motion_tween.tween_property(self, "position", target, duration).set_delay(delay) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_motion_tween.tween_property(self, "modulate:a", 1.0, duration * 0.4).set_delay(delay)


## Level start for a twist arrow (spinner, frozen, twin, master): it
## travels onto the board along a curve from [param start] through
## [param bend], glowing gold with an energy trail; lands in its cell with a
## bounce and a golden burst; settles into its real colours; then its twist
## look comes alive (ring, ice, jewels). Ends exactly where it lives.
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


## Level start for a twist arrow on a Snowflake level: lightning strikes
## its cell from above (three flickers, a new jagged path each time); on the
## first flash it appears in a bright burst and its twist comes alive.
## [param height]: how far above the arrow the bolt starts (pixels).
func play_lightning_arrival(delay: float, height: float, special_seconds: float) -> void:
	_kill(_motion_tween)
	_arrival_target = position
	modulate = Color(1, 1, 1, 0)
	special_reveal = 0.0
	_bolt_height = height
	_motion_tween = create_tween()
	_motion_tween.tween_interval(delay)
	for flash: Vector2 in [Vector2(1.0, 0.06), Vector2(0.3, 0.04), Vector2(0.9, 0.05), Vector2(0.55, 0.08)]:
		_motion_tween.tween_callback(func() -> void:
			_new_bolt()
			_bolt = flash.x
			queue_redraw())
		_motion_tween.tween_interval(flash.y)
	_motion_tween.tween_callback(func() -> void:
		_bolt = 0.0
		queue_redraw())
	_motion_tween.tween_property(self, "_bolt", 0.0, 0.01)
	# The first flash lands the arrow: a bright burst, then its twist.
	_kill(_land_tween)
	_land_tween = create_tween()
	var land := _land_tween
	land.tween_interval(delay + 0.01)
	land.tween_callback(func() -> void:
		# (Not over-bright: that would bleach the bolt's colours.)
		modulate = Color.WHITE
		_activation = 1.0
		scale = Vector2.ONE * 1.25
		play_special_intro(0.15, special_seconds))
	land.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	land.parallel().tween_property(self, "_activation", 0.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## The lightning bolt's length in seconds (all flickers).
static func lightning_seconds() -> float:
	return 0.38


## A fresh jagged bolt from [member _bolt_height] above down to the arrow,
## with one or two short branches (screen space, relative to the arrow).
func _new_bolt() -> void:
	_bolt_points.clear()
	_bolt_branches.clear()
	# Many small jags (calmer near both ends), like real lightning.
	var steps := 18
	for index: int in steps + 1:
		var t := float(index) / steps
		var calm := sin(PI * t)
		var jag := 0.0 if index == 0 or index == steps else randf_range(-1.0, 1.0) * cell_size * 0.2 * (0.35 + 0.65 * calm)
		_bolt_points.append(Vector2(jag, -_bolt_height * (1.0 - t)))
	for branch: int in randi_range(1, 2):
		var from := _bolt_points[randi_range(4, steps - 5)]
		var side := -1.0 if randf() < 0.5 else 1.0
		var points := PackedVector2Array([from])
		for step: int in 4:
			from += Vector2(side * cell_size * randf_range(0.12, 0.3), cell_size * randf_range(0.18, 0.32))
			points.append(from)
		_bolt_branches.append(points)


## A thin bolt like a real storm's: violet at the sky, hot pink where it
## strikes, around a fine near-white core; branches fade toward their tips.
func _draw_bolt() -> void:
	draw_set_transform(Vector2.ZERO, -rotation)
	# The light board needs deeper colours to show the bolt.
	var light := Palette.is_light
	var sky := Color("6A1FE0") if light else Color("8A4DFF")
	var strike := Color("F01E9C") if light else Color("FF5CC8")
	var halo := PackedColorArray()
	var glow := PackedColorArray()
	var core := PackedColorArray()
	var count := _bolt_points.size()
	for index: int in count:
		var t := float(index) / (count - 1)
		var tint := sky.lerp(strike, t)
		# Fainter at the top, so the bolt seems to come out of the sky.
		var strength := _bolt * (0.5 + 0.5 * t)
		halo.append(Color(tint, 0.22 * strength))
		glow.append(Color(tint, 0.9 * strength))
		core.append(Color(tint.lerp(Color.WHITE, 0.85), strength))
	draw_polyline_colors(_bolt_points, halo, maxf(cell_size * 0.13, 3.0), true)
	draw_polyline_colors(_bolt_points, glow, maxf(cell_size * 0.05, 2.0), true)
	draw_polyline_colors(_bolt_points, core, maxf(cell_size * 0.016, 1.0), true)
	for branch: PackedVector2Array in _bolt_branches:
		var tint := sky.lerp(strike, clampf(1.0 + branch[0].y / maxf(_bolt_height, 1.0), 0.0, 1.0))
		var fading := PackedColorArray()
		for index: int in branch.size():
			fading.append(Color(tint, 0.85 * _bolt * (1.0 - float(index) / (branch.size() - 1))))
		draw_polyline_colors(branch, fading, maxf(cell_size * 0.028, 1.2), true)
	Stamp.draw_disc(self, Vector2.ZERO, cell_size * 0.28, Color(strike, 0.28 * _bolt))
	Sparkle.draw(self, Vector2.ZERO, cell_size * 0.65, Color(strike.lerp(Color.WHITE, 0.55), _bolt))
	draw_set_transform(Vector2.ZERO)


func _travel(start: Vector2, bend: Vector2, target: Vector2, t: float) -> void:
	position = start.lerp(bend, t).lerp(bend.lerp(target, t), t)
	_trail.push_front(position)
	if _trail.size() > TRAIL_LENGTH:
		_trail.pop_back()
	queue_redraw()


func has_special_look() -> bool:
	return is_spinner or twin_pair >= 0 or thaw_left > 0 or is_master or is_rock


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


## Level start: the ring draws round, the ice freezes over, the twin jewel
## and the master's diamond shine in; a spinner also does one full turn.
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
	_kill(_land_tween)
	if _motion_tween != null and _motion_tween.is_valid() and not is_exiting:
		_motion_tween.kill()
		position = _arrival_target
		modulate = Color.WHITE
		scale = Vector2.ONE
		if not is_spinner:
			rotation = _target_rotation
		_trail.clear()
		_trail_kind = ""
		_bolt = 0.0
		_activation = 0.0


## Slides the arrow [param distance_cells] cells forward while fading out,
## then frees itself.
func play_exit(distance_cells: float, delay: float = 0.0) -> void:
	stop_idle()
	is_exiting = true
	_fire_rocket()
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
	stop_idle()
	if is_exiting:
		return
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE * (0.88 if pressed else 1.0), 0.08).set_trans(Tween.TRANS_SINE)


func play_blocked() -> void:
	stop_idle()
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
	var stops := _stops()
	var gold := _three_stop(stops[0], stops[1], stops[2], height)
	# Locked: the theme's lock metal; a locked rock stays stone, just darker.
	var steel := _three_stop(lock_metal[0], lock_metal[1], lock_metal[2], height) if not (is_rock and not is_master) else _three_stop(ROCK_STONE[0], ROCK_STONE[1], ROCK_STONE[2], height).darkened(0.3)
	var red := _three_stop(WRONG_METAL[0], WRONG_METAL[1], WRONG_METAL[2], height)
	return steel.lerp(gold, _warmth).lerp(red, _wrong).lerp(Palette.CORAL, _flash)


## A small dark disc with a white cross on a red (already tried) arrow, so
## it reads without relying on colour (colour-blind players).
## A wrong move shows as red metal with a deep red edge (no mark on top).
func has_wrong_mark() -> bool:
	return _wrong > 0.01


## The key badge: a teal metal ring with a dark rim and a lit top edge.
func _draw_key_ring(center: Vector2) -> void:
	var alpha := badge_alpha
	var ring := cell_size * 0.068
	var width := cell_size * 0.038
	# Painted once (Stamp): 2 triangles instead of about 300.
	Stamp.draw_badge(self, Stamp.key_badge(), center, cell_size * 0.01, alpha)


func _draw_padlock(center: Vector2) -> void:
	var alpha := badge_alpha * (1.0 - _unlock_progress)
	if alpha <= 0.0:
		return
	var grow := 1.0 + 0.4 * _unlock_progress + 0.35 * _badge_pop
	var unit := cell_size * 0.01 * grow
	if _unlock_progress <= 0.0:
		# Closed: the padlock painted once (Stamp), 2 triangles instead of
		# about 500. Only the opening animation is drawn shape by shape.
		Stamp.draw_badge(self, Stamp.padlock_badge(padlock_metal, chain_metal), center, unit, alpha)
		_draw_double_mark(center, unit, alpha)
		return
	# A small gold padlock (like the logo's) on a dark disc, with a shadow.
	Stamp.draw_disc(self, center + Vector2(0, unit * 2.0), unit * 17.0, Color(0, 0, 0, 0.3 * alpha))
	Stamp.draw_disc(self, center, unit * 17.0, Color(Palette.OBSIDIAN, alpha))
	var body_metal := padlock_metal if padlock_metal.size() >= 4 else Stamp.DEFAULT_PADLOCK
	var shackle_metal := chain_metal if chain_metal.size() >= 3 else Stamp.DEFAULT_CHAIN
	draw_arc(center, unit * 17.0, 0.0, TAU, 28, Color(body_metal[1], 0.4 * alpha), maxf(unit * 1.2, 1.0), true)
	# Steel shackle; it lifts and swings open as the lock releases.
	var shackle_center := center + Vector2(unit * 1.5 * _unlock_progress, -unit * (2.5 + 5.0 * _unlock_progress))
	draw_arc(shackle_center, unit * 5.0, PI, TAU, 12, Color(shackle_metal[2], alpha), unit * 3.4, true)
	draw_arc(shackle_center, unit * 5.0, PI, TAU, 12, Color(shackle_metal[1], alpha), unit * 2.2, true)
	# Body in the theme's metal: dark rim, metal, a lit top band, a keyhole.
	var body := Rect2(center + Vector2(-unit * 7.5, -unit * 2.0), Vector2(unit * 15.0, unit * 11.0))
	draw_rect(body.grow(unit * 1.0), Color(body_metal[3], alpha))
	draw_rect(body, Color(body_metal[0], alpha))
	draw_rect(Rect2(body.position, Vector2(body.size.x, unit * 3.5)), Color(body_metal[1], 0.85 * alpha))
	draw_rect(Rect2(body.position + Vector2(0, body.size.y - unit * 2.5), Vector2(body.size.x, unit * 2.5)), Color(body_metal[2], 0.8 * alpha))
	Stamp.draw_disc(self, center + Vector2(0, unit * 3.0), unit * 1.8, Color(body_metal[3], alpha))
	draw_rect(Rect2(center + Vector2(-unit * 0.8, unit * 3.5), Vector2(unit * 1.6, unit * 3.5)), Color(body_metal[3], alpha))
	_draw_double_mark(center, unit, alpha)


## "×2" beside a padlock waiting on two keys (it fades when one chain breaks).
func _draw_double_mark(center: Vector2, unit: float, alpha: float) -> void:
	if int(unit * 16.0) < 1:
		return
	if lock_count >= 2 or _badge_pop > 0.0:
		var fading := 1.0 if lock_count >= 2 else _badge_pop
		draw_string(_badge_font, center + Vector2(unit * 13.0, -unit * (9.0 + 8.0 * (1.0 - fading))), "×2", HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(unit * 16.0), Color(Palette.GOLD, alpha * fading))


## Flies the arrow along a bending path (mirrors, black holes) and off the
## board. [param points]: {"pos": local position, "kind", "dir"} from the
## arrow's cell to just past the edge (see PathTracer waypoint kinds).
func play_exit_path(points: Array[Dictionary]) -> void:
	stop_idle()
	is_exiting = true
	_fire_rocket()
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


static func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
