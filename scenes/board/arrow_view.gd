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
	"rocket": [Vector2(0.678, 0), Vector2(0.327, 0.232), Vector2(0.225, 0.121), Vector2(-0.045, 0.135), Vector2(-0.565, 0.263), Vector2(-0.645, 0.24), Vector2(-0.507, 0.105), Vector2(-0.645, 0.116), Vector2(-0.645, -0.116), Vector2(-0.507, -0.105), Vector2(-0.645, -0.24), Vector2(-0.565, -0.263), Vector2(-0.045, -0.135), Vector2(0.225, -0.121), Vector2(0.327, -0.232)],
	# The painted arrows' outlines (Ruby, Snowflake).
	# Ruby: the Royal Scepter (art_sources/ruby/make_premium.py): a pear-cut
	# ruby in a beaded gold bezel, swept claws, a jewelled cup, a wide gold
	# shaft set with a ruby baguette, and a fan of three gold feathers.
	"emerald_art": [Vector2(0.68, 0.0), Vector2(0.22, -0.27), Vector2(0.06, -0.44), Vector2(-0.04, -0.15), Vector2(-0.5, -0.1), Vector2(-0.64, -0.17), Vector2(-0.58, 0.0), Vector2(-0.64, 0.17), Vector2(-0.5, 0.1), Vector2(-0.04, 0.15), Vector2(0.06, 0.44), Vector2(0.22, 0.27)],
	# Sapphire: the classic arrow cut as a sapphire (art_sources/sapphire/make_sapphire_classic.py).
	"sapphire_art": [Vector2(0.651, 0.000), Vector2(0.093, 0.383), Vector2(0.093, 0.153), Vector2(-0.585, 0.153), Vector2(-0.651, 0.093), Vector2(-0.651, -0.093), Vector2(-0.585, -0.153), Vector2(0.093, -0.153), Vector2(0.093, -0.383)],
	"ruby_art": [Vector2(0.684, 0.0), Vector2(0.377, -0.175), Vector2(0.29, -0.22), Vector2(0.153, -0.29), Vector2(0.049, -0.279), Vector2(-0.005, -0.197), Vector2(-0.12, -0.11), Vector2(-0.148, -0.09), Vector2(-0.16, -0.077), Vector2(-0.44, -0.077), Vector2(-0.44, -0.11), Vector2(-0.49, -0.11), Vector2(-0.49, -0.05), Vector2(-0.6, -0.17), Vector2(-0.675, -0.143), Vector2(-0.59, -0.04), Vector2(-0.63, -0.039), Vector2(-0.69, 0.0), Vector2(-0.63, 0.039), Vector2(-0.59, 0.04), Vector2(-0.675, 0.143), Vector2(-0.6, 0.17), Vector2(-0.49, 0.05), Vector2(-0.49, 0.11), Vector2(-0.44, 0.11), Vector2(-0.44, 0.077), Vector2(-0.16, 0.077), Vector2(-0.148, 0.09), Vector2(-0.12, 0.11), Vector2(-0.005, 0.197), Vector2(0.049, 0.279), Vector2(0.153, 0.29), Vector2(0.29, 0.22), Vector2(0.377, 0.175)],
	# Glacier: the original arrow with its stem drawn out (art_sources/snowflake/
	# make_glacier_longer.py): the head moved forward, the tail back.
	# The Shop themes' arrows, cut from their Figma art
	# (art_sources/shop_themes/make_arrows.py).
	"ember_art": [Vector2(0.66, 0.0), Vector2(0.13, 0.364), Vector2(0.13, 0.145), Vector2(-0.515, 0.145), Vector2(-0.577, 0.088), Vector2(-0.577, -0.088), Vector2(-0.515, -0.145), Vector2(0.13, -0.145), Vector2(0.13, -0.364)],
	"moonlit_art": [Vector2(0.67, 0.0), Vector2(0.0, 0.46), Vector2(0.0, 0.245), Vector2(-0.665, 0.245), Vector2(-0.665, -0.245), Vector2(0.0, -0.245), Vector2(0.0, -0.46)],
	"coral_art": [Vector2(0.67, 0.0), Vector2(0.0, 0.46), Vector2(0.0, 0.245), Vector2(-0.665, 0.245), Vector2(-0.665, -0.245), Vector2(0.0, -0.245), Vector2(0.0, -0.46)],
	"glacier_art": [Vector2(0.802, 0.0), Vector2(-0.098, -0.46), Vector2(0.002, -0.12), Vector2(-0.722, -0.1), Vector2(-0.722, 0.1), Vector2(0.002, 0.12), Vector2(-0.098, 0.46)],
}
## Themes drawn from their own painted arrow (pointing up in the picture);
## their outline (for rock, shadows and animations) is the shape
## of the same name above.
const SKIN_ART: Dictionary[String, Texture2D] = {
	"ruby_art": preload("res://assets/arrow_skins/ruby_scepter.svg"),
	"sapphire_art": preload("res://assets/arrow_skins/sapphire_arrow.svg"),
	"emerald_art": preload("res://assets/arrow_skins/emerald_spear.svg"),
	"glacier_art": preload("res://assets/arrow_skins/glacier_arrow.png"),
	"rocket": preload("res://assets/arrow_skins/rocket_arrow.svg"),
	"ember_art": preload("res://assets/arrow_skins/ember_arrow.svg"),
	"moonlit_art": preload("res://assets/arrow_skins/moonlit_arrow.svg"),
	"coral_art": preload("res://assets/arrow_skins/coral_arrow.svg"),
}
## Painted arrows with a second picture for when they're locked (a tint can't
## brighten a black arrow). The two crossfade as it unlocks.
const LOCKED_ART: Dictionary[String, Texture2D] = {
	"rocket": preload("res://assets/arrow_skins/rocket_arrow_locked.svg"),
	"emerald_art": preload("res://assets/arrow_skins/emerald_spear_locked.svg"),
	"sapphire_art": preload("res://assets/arrow_skins/sapphire_arrow_locked.svg"),
	"ember_art": preload("res://assets/arrow_skins/ember_arrow_locked.svg"),
	"ruby_art": preload("res://assets/arrow_skins/ruby_scepter_locked.svg"),
	"moonlit_art": preload("res://assets/arrow_skins/moonlit_arrow_locked.svg"),
	"coral_art": preload("res://assets/arrow_skins/coral_arrow_locked.svg"),
}
## Dark painted arrows glow softly so they stand out from their dark board
## (a white picture, tinted: free or locked).
const ART_GLOW: Dictionary[String, Texture2D] = {
	"ember_art": preload("res://assets/arrow_skins/ember_arrow_glow.png"),
}
const GLOW_FREE := Color("FF8A1F")
const GLOW_LOCKED := Color("D9C8BE", 0.45)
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
	"stained": 0.82, "rocket": 0.9, "ruby_art": 0.82, "sapphire_art": 1.4 / 1.9, "glacier_art": 0.72,
	# The spear, painted at the size it used to be drawn (1 / ART_OUTLINE).
	"emerald_art": 1.4 / 1.9,
	"ember_art": 0.8, "moonlit_art": 1.4 / 1.9, "coral_art": 1.4 / 1.9,
}
## Painted arrows drawn longer than the usual picture length (same width):
## Glacier's picture has a longer stem (268 rows where it had 234).
const ART_STRETCH: Dictionary[String, float] = {"glacier_art": 268.0 / 234.0}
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
## "starlight", "facets", "rim_spark", "frost"; the Shop's "embers",
## "moonglow" and "bubbles".
var idle_effect: String = "shine"
## 0..1 while the living animation plays (-1 = none).
var _idle: float = -1.0:
	set(value):
		# Drawn in 30 steps a second: a soft shine looks the same, and each
		# step paints the whole screen again.
		var step := value < 0.0 or _idle < 0.0 or floori(value * IDLE_SECONDS * 30.0) != floori(_idle * IDLE_SECONDS * 30.0)
		_idle = value
		if step:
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
## Snowflake arrows: icy light beams streaming from the tail while the
## arrow is released (see TailRays).
var _tail_rays: TailRays
## False holds the tail beams still (reduced motion).
var calm_motion: bool = false:
	set(value):
		calm_motion = value
		if _tail_rays != null:
			_tail_rays.flicker(not value)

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
const ICE_COLOR := Color("A8E2FF")
## A faded ghost arrow's dashed halo (the Figma ghost page's accent).
const GHOST_COLOR := Color("8AF7E6")
const GHOST_FADED_ALPHA := 0.32
const SLIDE_SECONDS := 0.28
## The premium twist arrows (Figma twist pages; made by
## art_sources/twists/make_board_arrows.py). They point right (+x).
const TWIST_ART: Dictionary[String, Texture2D] = {
	"ghost": preload("res://assets/arrow_skins/twists/ghost.svg"),
	"electric": preload("res://assets/arrow_skins/twists/electric.svg"),
	"wind": preload("res://assets/arrow_skins/twists/wind.svg"),
	"magnet": preload("res://assets/arrow_skins/twists/magnet.svg"),
	"freeze": preload("res://assets/arrow_skins/twists/freeze.svg"),
	"bomb": preload("res://assets/arrow_skins/twists/bomb.svg"),
	"heavy": preload("res://assets/arrow_skins/twists/heavy.svg"),
}
## Where the bomb arrow's countdown display sits on its core, and its
## height (shares of the picture's length).
const BOMB_DISPLAY_AT := -0.117
const BOMB_DISPLAY_HEIGHT := 0.115
## How long a twist arrow's picture is, in halves of the arrow's length.
const TWIST_ART_LENGTH := 2.3
## Each twist's motion colours (the Figma twist pages' accents).
const TWIST_ACCENT: Dictionary[String, Color] = {
	"ghost": Color("8AF7E6"), "electric": Color("6FE3FF"), "wind": Color("BFEFFF"),
	"magnet": Color("FF5A5A"), "freeze": Color("9FE8FF"), "bomb": Color("FF4A3A"), "heavy": Color("F2B04A"),
}
const ELECTRIC_SPARK := Color("FFE45A")
const MAGNET_PULL := Color("7A9AFF")
## The twist arrows' living motion (Figma "Native motion sequence"):
## seconds on its clock, and the last event's pulse (1 -> 0).
var _twist_time: float = 0.0
var _twist_pulse: float = 0.0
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
## Turns to face the way each leaving arrow flew.
var is_wind: bool = false:
	set(value):
		if value == is_wind:
			return
		is_wind = value
		queue_redraw()
## Ghost arrow: faded (see-through, arrows fly through it) on odd moves.
var is_ghost: bool = false:
	set(value):
		is_ghost = value
		queue_redraw()
var ghost_faded: bool = false:
	set(value):
		if value == ghost_faded:
			return
		ghost_faded = value
		if not value and is_inside_tree():
			play_twist_pulse()
		var alpha := GHOST_FADED_ALPHA if value else 1.0
		_kill(_ghost_tween)
		if is_inside_tree():
			_ghost_tween = create_tween()
			_ghost_tween.tween_property(self, "self_modulate:a", alpha, 0.3).set_trans(Tween.TRANS_SINE)
		else:
			self_modulate.a = alpha
		queue_redraw()
## Magnetic arrow: pulls the arrow behind it as it leaves.
var is_magnet: bool = false:
	set(value):
		is_magnet = value
		queue_redraw()
## Electric arrow: flies through chains, breaking them.
var is_electric: bool = false:
	set(value):
		is_electric = value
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
## Moves left on a Time Freeze clock (0 = no ice). Reaching 0 plays the
## ice cracking away.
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
## A bomb arrow (Figma "BOMB ARROW"): the fuse in seconds (0 = no bomb)
## and the seconds left, set by BoardView's bomb clock.
var bomb_fuse: float = 0.0:
	set(value):
		bomb_fuse = value
		bomb_left = value
		z_index = 1 if value > 0.0 else 0
		if value > 0.0:
			set_process(true)
## Defused (freed in time): it keeps the bomb arrow's look as it flies
## off, its display reading OK in green.
var bomb_safe: bool = false:
	set(value):
		bomb_safe = value
		if value:
			play_twist_pulse()
		queue_redraw()
var bomb_left: float = 0.0:
	set(value):
		if bomb_fuse > 0.0 and ceili(value) != ceili(bomb_left):
			_bomb_pop = 1.0
		bomb_left = value
## Seconds the bomb has been waiting (its sway and flashing).
var _bomb_time: float = 0.0
## 1 -> 0 as a second ticks over (the countdown swells a little).
var _bomb_pop: float = 0.0
## A Burning Arrow (Figma "BURNING ARROW", see FireArt): its fire's stage
## (FireSpread.Stage; NONE: not on fire), set by BoardView from the fire's
## rules. Catching fire flares it up.
var fire_stage: int = FireSpread.Stage.NONE:
	set(value):
		if value == fire_stage:
			return
		if fire_stage == FireSpread.Stage.NONE and value != FireSpread.Stage.NONE:
			_fire_pop = 1.0
		fire_stage = value
		if value != FireSpread.Stage.NONE:
			set_process(true)
		queue_redraw()
## 0..1 as its embers are about to fly to the next arrow (the design's
## "Fire spread" card).
var fire_spreading: float = 0.0
## Leaving on fire: the "Successful escape" look (gold head, a flame trail).
var fire_escaping: bool = false
var _fire_time: float = 0.0
var _fire_pop: float = 0.0
## Heavy arrow (Figma "HEAVY ARROW", see HeavyArt): one flag per support,
## true while it still stands. Empty: not a heavy arrow. Setting it plays
## the change: a support gone shakes the arrow, drops its brace, cracks the
## stone and puffs dust; the last one gone releases it (sparks and a thud).
var heavy_braces: Array[bool] = []:
	set(value):
		var before := heavy_braces
		heavy_braces = value.duplicate()
		_on_heavy_changed(before)
## How far each fallen brace has dropped (0..1).
var _brace_drops: Array[float] = []
## Cracks showing (0..1); stone dust (0..1) and how far it has risen;
## release sparks (0..1); the shake when a support goes (0..1, -1: none);
## the slow weight sag while it is held (and the thud when it settles).
var _crack: float = 0.0:
	set(value):
		_crack = value
		queue_redraw()
var _dust: float = 0.0:
	set(value):
		_dust = value
		queue_redraw()
var _dust_rise: float = 0.0
var _sparks: float = 0.0:
	set(value):
		_sparks = value
		queue_redraw()
var _shake: float = -1.0:
	set(value):
		_shake = value
		queue_redraw()
var _sag: float = 0.0:
	set(value):
		_sag = value
		queue_redraw()
var _heavy_tween: Tween
var _sag_tween: Tween
const HEAVY_SHAKE_SECONDS := 0.45
const HEAVY_SAG_SECONDS := 1.3
## The heavy arrow's slow start before it accelerates away.
const HEAVY_CREEP_CELLS := 0.12
const HEAVY_CREEP_SECONDS := 0.24
const HEAVY_EXIT_SLOWER := 1.6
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
## A Vault lock break effect (LockBreak id): the board plays it over the
## padlock, so the padlock's own opening is skipped ("" = the usual one,
## LockBreak.OWN = a premium chain skin's).
var lock_break: String = ""
## A rocket's exhaust flicker (seconds since it fired).
var _flame_time: float = 0.0
## Black (rocket) level start, "launch": the main engine's power (1 at full
## burn) and the nose retro-jet braking into the cell.
var _thrust: float = 0.0
var _retro: float = 0.0
## Black twist arrows, "warp jump": 0..1 through the wormhole's opening and
## collapse; below 0 when not warping.
var _warp: float = -1.0
const WARP_SECONDS := 0.7
## The tail trail's look: "" (the twist arrows' glowing line), "ember" or
## "frost" (a released arrow's trail, see exit_trail).
var _trail_kind: String = ""
## The trail behind a released arrow ("", a theme's "ember" or "frost", or a
## Vault trail: see TrailFx).
var exit_trail: String = ""
## Path points recorded for the tail trail so far (keeps particles steady).
var _trail_pushes: int = 0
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
var _ghost_tween: Tween
var _slide_tween: Tween

var _motion_tween: Tween
var _flash_tween: Tween
var _wrong_tween: Tween
var _unlock_tween: Tween
var _arrival_target: Vector2


func _init() -> void:
	# Only a flying rocket and twist arrows need per-frame updates.
	set_process(false)


func _ready() -> void:
	if _twist_kind() != "":
		_twist_time = randf() * 10.0
		set_process(true)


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
	if _warp >= 0.0:
		_draw_warp()
	if is_exiting and style == "rocket":
		_draw_flame(offset, half)
	elif _thrust > 0.0:
		_draw_flame(offset, half, _thrust)
	if _retro > 0.0:
		_draw_retro(offset, half)
	if _tail_rays != null:
		_tail_rays.half = half
		_tail_rays.position = offset + Vector2(-0.5 * half, 0.0)
		var ray_alpha := lerpf(0.35, 1.0, _warmth) * (1.0 - _wrong)
		if not is_equal_approx(_tail_rays.modulate.a, ray_alpha):
			_tail_rays.modulate.a = ray_alpha
	var burning := is_on_fire()
	if burning:
		FireArt.draw_back(self, offset, half, _fire_look())
	var body := _draw_metal_body(offset, half)
	if burning:
		FireArt.draw_front(self, offset, half, -rotation, _fire_look())
	if _idle >= 0.0:
		_draw_idle(body, offset, half)
	if _shimmer > 0.0:
		draw_colored_polygon(body, Color(1, 1, 1, 0.32 * sin(PI * _shimmer)))
	_draw_overlays(offset, half)


## Everything drawn over the arrow's body: activation burst,
## wind gusts, ghost halo, magnet, bolt, jewel, rock, ice and badges.
func _draw_overlays(offset: Vector2, half: float) -> void:
	if is_heavy() and not is_master:
		_draw_heavy_overlays(offset)
	if _activation > 0.0:
		_draw_activation()
	if is_ghost and ghost_faded and special_reveal > 0.0:
		_draw_ghost_ring()
	if twin_pair >= 0 and special_reveal > 0.0:
		_draw_twin_jewel(offset, half)
	if _ice > 0.0 and not is_exiting and special_reveal > 0.0:
		draw_set_transform(Vector2.ZERO, -rotation)
		_draw_ice()
		draw_set_transform(Vector2.ZERO)
	if (bomb_fuse > 0.0 and not is_exiting or bomb_safe) and special_reveal > 0.0:
		_draw_bomb(offset, half)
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
	if is_heavy() and not is_master:
		return _draw_heavy_body(offset)
	if is_on_fire():
		return _draw_fire_body(offset, half)
	var stone := is_rock and not is_master
	var twist_art := _twist_art()
	if twist_art != null and not is_master and not stone:
		return _draw_twist_body(offset, half, twist_art)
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
	return not is_exiting and not is_locked and not is_heavy() and _wrong <= 0.0 and _idle < 0.0 and is_equal_approx(special_reveal, 1.0) and is_equal_approx(modulate.a, 1.0) and _trail.is_empty()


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
			# Sapphire: a band of light sweeps up the head, a star flares on
			# its lit facet, then the guard's stone twinkles.
			_draw_shine_band(body, offset, half, t, 0.4)
			var flare := sin(PI * clampf((t - 0.25) / 0.45, 0.0, 1.0))
			_draw_glint(offset + Vector2(0.4, -0.08) * half, half * 0.36 * flare, flare)
			var stone := sin(PI * clampf((t - 0.55) / 0.35, 0.0, 1.0))
			_draw_glint(offset + Vector2(0.01, 0.0) * half, half * 0.22 * stone, stone, Color(0.85, 0.93, 1.0))
		"facets":
			# Ruby: the fire inside the stone swells like a heartbeat, then its
			# facets catch the light one after another and a star glints.
			var heart := sin(PI * clampf(t / 0.5, 0.0, 1.0))
			draw_texture_rect(_halo(), Rect2(offset + Vector2(0.33, 0.0) * half - Vector2.ONE * half * 0.42, Vector2.ONE * half * 0.84), false, Color(1.0, 0.3, 0.42, 0.55 * heart))
			var facets: Array[PackedVector2Array] = [
				PackedVector2Array([Vector2(0.854, 0.0), Vector2(0.512, -0.238), Vector2(0.334, -0.119), Vector2(0.564, 0.0)]),
				PackedVector2Array([Vector2(0.564, 0.0), Vector2(0.334, -0.119), Vector2(0.126, 0.0), Vector2(0.334, 0.119)]),
				PackedVector2Array([Vector2(0.854, 0.0), Vector2(0.564, 0.0), Vector2(0.334, 0.119), Vector2(0.512, 0.238)]),
			]
			for index: int in facets.size():
				var lit := sin(PI * clampf((t - index * 0.2) / 0.45, 0.0, 1.0))
				var facet := PackedVector2Array()
				for point: Vector2 in facets[index]:
					facet.append(offset + point * half)
				draw_colored_polygon(facet, Color(1, 0.92, 0.94, 0.5 * lit))
			_draw_glint(offset + Vector2(0.69, -0.04) * half, half * 0.34 * peak, peak)
		"rim_spark":
			_draw_rim_spark(body, t, rim if rim.a > 0.0 else Palette.GOLD_LIGHT)
		"embers":
			# The molten crack flares from tail to tip and sheds embers.
			var heat := offset + Vector2(lerpf(-0.5, 0.55, t), 0.0) * half
			draw_texture_rect(_halo(), Rect2(heat - Vector2.ONE * half * 0.5, Vector2.ONE * half), false, Color(1.0, 0.5, 0.12, 0.6 * peak))
			var up := Vector2(0, -1).rotated(-rotation)
			for index: int in 4:
				var from := offset + Vector2(-0.45 + index * 0.3, 0.0) * half
				var rise := from + up * half * (0.15 + (0.7 + 0.15 * index) * t) + Vector2(sin(t * 7.0 + index * 2.0), 0).rotated(-rotation) * half * 0.07
				Stamp.draw_disc(self, rise, half * (0.055 - 0.007 * index), Color(1.0, 0.7, 0.28, 0.95 * peak))
		"moonglow":
			# Moonlight: a soft halo swells behind a slow band of silver.
			draw_texture_rect(_halo(), Rect2(offset - Vector2.ONE * half, Vector2.ONE * half * 2.0), false, Color(0.72, 0.83, 1.0, 0.3 * peak))
			_draw_shine_band(body, offset, half, t, 0.65)
			_draw_glint(offset + Vector2(0.42, -0.1) * half, half * 0.3 * peak, peak, Color(0.85, 0.92, 1.0))
		"bubbles":
			# Coral: light ripples over it and three bubbles float up.
			_draw_shine_band(body, offset, half, t, 0.3)
			var surface := Vector2(0, -1).rotated(-rotation)
			for index: int in 3:
				var bubble := offset + Vector2(-0.35 + index * 0.35, 0.0) * half + surface * half * (0.1 + (0.75 + 0.12 * index) * t) + Vector2(sin(t * 8.0 + index * 1.7), 0).rotated(-rotation) * half * 0.06
				TrailFx.draw_bubble(self, bubble, half * (0.1 - 0.02 * index), peak)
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


## Which twist arrow this is ("" for none), for its picture and motion.
func _twist_kind() -> String:
	if is_master or is_rock:
		return ""
	if bomb_fuse > 0.0 or bomb_safe:
		return "bomb"
	if is_heavy():
		return "heavy"
	if is_ghost:
		return "ghost"
	if is_electric:
		return "electric"
	if is_magnet:
		return "magnet"
	if is_wind:
		return "wind"
	if _thaw_start > 0:
		return "freeze"
	return ""


## Behind the picture: the twist's glow (brighter on an event), and the
## exit's speed lines.
func _draw_twist_aura(center: Vector2, length: float) -> void:
	var kind := _twist_kind()
	if kind == "":
		return
	var accent: Color = TWIST_ACCENT[kind]
	var still := calm_motion and not is_exiting
	var breathe := 0.0 if still else 0.5 + 0.5 * sin(_twist_time * 2.4)
	var glow := (0.16 + 0.08 * breathe + 0.35 * _twist_pulse) * special_reveal
	if kind == "ghost" and ghost_faded:
		glow *= 0.5
	var reach := length * (0.62 + 0.08 * _twist_pulse)
	draw_texture_rect(_halo(), Rect2(center - Vector2(reach, reach * 0.7), Vector2(reach * 2.0, reach * 1.4)), false, Color(accent, glow))
	if is_exiting:
		# Speed lines streaming off the tail (each twist's last state).
		var width := maxf(length * 0.025, 1.0)
		for line: int in 4:
			var y := (-0.15 + line * 0.1) * length
			var run := length * (0.18 + 0.09 * ((line * 13) % 3))
			var start := center + Vector2(-length * 0.52, y)
			draw_line(start, start - Vector2(run, 0.0), Color(accent, 0.75 - 0.12 * line), width * (1.5 - 0.3 * (line % 2)), true)


## Over the picture: each twist's living motion and its event.
func _draw_twist_motion(center: Vector2, length: float) -> void:
	var kind := _twist_kind()
	if kind == "" or special_reveal <= 0.0:
		return
	var t := _twist_time
	var idle := 0.0 if calm_motion else 1.0
	var accent: Color = TWIST_ACCENT[kind]
	var width := maxf(length * 0.02, 1.0)
	var pulse := _twist_pulse
	match kind:
		"ghost":
			# Wisps drifting round it; a ring when it turns solid again.
			for wisp: int in 3:
				var angle := t * 0.9 + wisp * TAU / 3.0
				var at := center + Vector2(cos(angle) * length * 0.42, sin(angle) * length * 0.26)
				_sparkle(at, length * (0.03 + 0.012 * sin(t * 3.0 + wisp)), Color(Color("D9FFF8"), (0.35 + 0.35 * sin(t * 2.0 + wisp)) * idle))
			if pulse > 0.0:
				draw_arc(center, length * (0.3 + 0.35 * (1.0 - pulse)), 0.0, TAU, 40, Color(accent, pulse * 0.8), width * 1.5, true)
		"electric":
			# A crackle at the fins every second or so; a burst on a break.
			var phase := fmod(t, 1.3)
			var crackle := (1.0 if phase < 0.16 else 0.0) * idle
			if crackle > 0.0 or pulse > 0.0:
				var seed := int(t * 12.0)
				for side: float in [-1.0, 1.0]:
					_draw_zigzag(center + Vector2(-length * 0.32, side * length * 0.2), center + Vector2(-length * 0.1, side * length * 0.06), seed + int(side), Color(accent, maxf(crackle, pulse)), width)
			if pulse > 0.0:
				for spark: int in 6:
					var dir := Vector2.from_angle(spark * TAU / 6.0 + 0.4)
					_draw_zigzag(center + dir * length * 0.12, center + dir * length * (0.2 + 0.35 * (1.0 - pulse)), spark * 7, Color(ELECTRIC_SPARK, pulse), width)
		"wind":
			# Gusts drifting off the tail; swirl arcs as the wind turns it.
			for gust: int in 3:
				var travel := fmod(t * 0.7 + gust / 3.0, 1.0)
				var y := (-0.18 + gust * 0.18) * length
				var tail := center + Vector2(-length * (0.5 + 0.35 * travel), y)
				var alpha := sin(PI * travel) * 0.8 * idle
				var curl := length * 0.05
				draw_polyline(PackedVector2Array([tail, tail - Vector2(length * 0.16, 0.0), tail - Vector2(length * 0.2, curl * (1 - 2 * (gust % 2)))]), Color(accent, alpha), width, true)
			if pulse > 0.0:
				var spin := (1.0 - pulse) * PI
				for arc: int in 2:
					var from := spin + arc * PI
					draw_arc(center, length * 0.42, from, from + PI * 0.55, 16, Color(accent, pulse), width * 1.6, true)
					var tip := center + Vector2.from_angle(from + PI * 0.55) * length * 0.42
					_sparkle(tip, length * 0.04 * pulse, Color(Color.WHITE, pulse))
		"magnet":
			# Field lines pulling in behind it; rings as it pulls.
			for line: int in 3:
				var squeeze := fmod(t * 0.6 + line / 3.0, 1.0)
				var radius := length * (0.34 - 0.18 * squeeze)
				var behind := center + Vector2(-length * 0.5, 0.0)
				draw_arc(behind, radius, PI * 0.6, PI * 1.4, 12, Color(Color("FF7A7A"), sin(PI * squeeze) * 0.7 * idle), width, true)
			if pulse > 0.0:
				for ring: int in 3:
					var grow := clampf((1.0 - pulse) * 1.6 - ring * 0.25, 0.0, 1.0)
					if grow > 0.0:
						draw_arc(center, length * (0.2 + 0.4 * grow), 0.0, TAU, 32, Color(MAGNET_PULL, (1.0 - grow) * 0.85), width * 1.4, true)
		"freeze":
			# Frost twinkling round the ice; shards burst as it thaws.
			if thaw_left > 0:
				for flake: int in 3:
					var at := center + Vector2([-0.42, 0.4, 0.3][flake], [-0.3, -0.28, 0.32][flake]) * length
					var shine := maxf(sin(t * 2.2 + flake * 2.1), 0.0) * idle
					_sparkle(at, length * 0.045 * (0.6 + 0.4 * shine), Color(Color("E6FBFF"), shine * 0.9))
			elif _ice > 0.0 and _ice < 1.0:
				var burst := 1.0 - _ice
				for shard: int in 6:
					var dir := Vector2.from_angle(shard * TAU / 6.0 + 0.3)
					var at := center + dir * length * (0.25 + 0.4 * burst)
					var size := length * 0.05
					draw_colored_polygon(PackedVector2Array([at + dir * size, at + dir.orthogonal() * size * 0.6, at - dir.orthogonal() * size * 0.6]), Color(Color("E6FBFF"), _ice))
		"bomb":
			# The fuse burns at the tail; warning rings near the end. Defused:
			# a green ring.
			if bomb_safe:
				if pulse > 0.0:
					draw_arc(center, length * (0.25 + 0.35 * (1.0 - pulse)), 0.0, TAU, 32, Color(BombArt.SAFE, pulse), width * 1.6, true)
				return
			# The spark at the rope's tip (Figma: 100, 82 in the 256 art, the
			# picture's centre at 130, 128): a hot glow, a white star and
			# embers that spit off it, fiercer as the time runs out.
			var fuse := center + Vector2(-30.0, -47.0) / 180.0 * length
			var heat := 1.0 if bomb_left <= BombArt.CRITICAL_SECONDS else (0.8 if bomb_left < bomb_fuse * 0.5 else 0.6)
			var flicker := (0.75 + 0.25 * sin(t * 23.0) * sin(t * 7.0 + 1.3)) * heat
			draw_texture_rect(_halo(), Rect2(fuse - Vector2.ONE * length * 0.17, Vector2.ONE * length * 0.34), false, Color(Color("FF8A2E"), flicker))
			Stamp.draw_disc(self, fuse, length * 0.045 * flicker, Color("FFF6B0"))
			_sparkle(fuse, length * 0.1 * flicker, Color.WHITE)
			_sparkle(fuse + Vector2(length * 0.04, -length * 0.035), length * 0.04 * flicker, Color("FFE08A"))
			for ember: int in 3:
				var life := fmod(t * 2.2 + ember / 3.0, 1.0)
				var drift := Vector2.from_angle(-PI * 0.5 + (ember - 1) * 0.9 + sin(t + ember) * 0.3) * length * 0.18 * life
				_sparkle(fuse + drift, length * 0.045 * (1.0 - life) * heat, Color(Color("FFE08A"), (1.0 - life) * idle))
			if bomb_left <= BombArt.CRITICAL_SECONDS:
				var ring := fmod(t * 1.6, 1.0)
				draw_arc(center, length * (0.25 + 0.3 * ring), 0.0, TAU, 32, Color(accent, (1.0 - ring) * 0.7), width * 1.4, true)


## A four-point twinkle.
func _sparkle(at: Vector2, radius: float, color: Color) -> void:
	if radius <= 0.3 or color.a <= 0.01:
		return
	var k := radius * 0.22
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -radius), at + Vector2(k, -k), at + Vector2(radius, 0), at + Vector2(k, k),
		at + Vector2(0, radius), at + Vector2(-k, k), at + Vector2(-radius, 0), at + Vector2(-k, -k)]), color)


## A small lightning zigzag from [param from] to [param to].
func _draw_zigzag(from: Vector2, to: Vector2, seed: int, color: Color, width: float) -> void:
	var points := PackedVector2Array([from])
	var side := (to - from).orthogonal().normalized() * from.distance_to(to) * 0.18
	for step: int in range(1, 4):
		var jitter := 1.0 if (seed + step) % 2 == 0 else -1.0
		points.append(from.lerp(to, step / 4.0) + side * jitter)
	points.append(to)
	draw_polyline(points, Color(Color.WHITE, color.a), width * 2.2, true)
	draw_polyline(points, color, width * 1.2, true)


## The premium picture for a twist arrow, or null for a plain one.
func _twist_art() -> Texture2D:
	if bomb_fuse > 0.0 or bomb_safe:
		return TWIST_ART["bomb"]
	if is_ghost:
		return TWIST_ART["ghost"]
	if is_electric:
		return TWIST_ART["electric"]
	if is_magnet:
		return TWIST_ART["magnet"]
	if is_wind:
		return TWIST_ART["wind"]
	if _thaw_start > 0:
		return TWIST_ART["freeze"]
	return null


## A twist arrow in its premium Figma look, with a soft shadow; locked it
## takes on the lock metal's shade, a wrong move turns it red.
func _draw_twist_body(offset: Vector2, half: float, art: Texture2D) -> PackedVector2Array:
	var length := half * TWIST_ART_LENGTH
	var width := length * art.get_height() / float(art.get_width())
	if is_ghost and not calm_motion and not is_exiting:
		# Ghosts float.
		offset += Vector2(0.0, sin(_twist_time * 2.0) * length * 0.025).rotated(-rotation)
	_draw_twist_aura(offset, length)
	var box := Rect2(offset + Vector2(-length * 0.5, -width * 0.5), Vector2(length, width))
	if not is_exiting:
		var down := Vector2(0, cell_size * SHADOW_DROP_CELLS).rotated(-rotation)
		draw_texture_rect(art, Rect2(box.position + down, box.size), false, Color(0, 0, 0, SHADOW_ALPHA * 0.8))
	var locked_tint := Color(lock_metal[0]).lerp(Color.WHITE, 0.35)
	var tint := locked_tint.lerp(Color.WHITE, _warmth).lerp(Color(1.0, 0.45, 0.4), _wrong).lerp(Palette.CORAL, _flash)
	draw_texture_rect(art, box, false, tint)
	_draw_twist_motion(offset, length)
	var points := PackedVector2Array()
	for corner: Vector2 in [Vector2(0.48, 0.0), Vector2(0.1, -0.4), Vector2(-0.48, -0.4), Vector2(-0.48, 0.4), Vector2(0.1, 0.4)]:
		points.append(offset + corner * length)
	return points


## A painted arrow (Ruby, Black, Snowflake): the picture turned to point the
## arrow's way, with a soft shadow; locked it takes on the lock metal's
## shade, a wrong move turns it red. Returns its outline.
func _draw_art_body(offset: Vector2, half: float) -> PackedVector2Array:
	var art: Texture2D = MASTER_ART if is_master else SKIN_ART[style]
	var locked_art: Texture2D = MASTER_ART_LOCKED if is_master else LOCKED_ART.get(style)
	var stretch: float = 1.0 if is_master else ART_STRETCH.get(style, 1.0)
	var length := half * ART_LENGTH * stretch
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
	if ART_GLOW.has(style) and not is_master:
		# The glow picture has a quarter of the arrow's length spare all round.
		draw_texture_rect(ART_GLOW[style], box.grow(length * 0.25), false, GLOW_LOCKED.lerp(GLOW_FREE, _warmth))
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
## [param power] (0..1) shortens and thins it (the launch's engine easing off).
func _draw_flame(offset: Vector2, half: float, power: float = 1.0) -> void:
	var tail := offset + Vector2(-0.84, 0.0) * half
	var flicker := 1.0 + 0.1 * sin(_flame_time * 47.0) + 0.07 * sin(_flame_time * 83.0)
	var length := half * (0.9 + 0.8 * minf(_flame_time * 5.0, 1.0)) * flicker * power
	var girth := lerpf(0.55, 1.0, power)
	# A violet heat haze, the orange flame, a white-gold core.
	_draw_jet(tail, length * 1.2, half * 0.25 * girth, Color(0.62, 0.25, 1.0, 0.5 * power), Color(0.75, 0.15, 0.6, 0.0))
	_draw_jet(tail, length, half * 0.17 * girth, Color(1.0, 0.62, 0.12, 0.95), Color(1.0, 0.2, 0.05, 0.0))
	_draw_jet(tail, length * 0.6, half * 0.09 * girth, Color(1.0, 0.98, 0.85, 1.0), Color(1.0, 0.8, 0.3, 0.1))
	for index: int in 8:
		var age := fmod(_flame_time * 3.0 + index * 0.137, 1.0)
		var spark := tail + Vector2(-length * (0.3 + 1.1 * age), sin(index * 2.7 + _flame_time * 9.0) * half * 0.26 * age)
		var tint := Color(1.0, 0.8 - 0.35 * age, 0.3) if index % 3 > 0 else Color(0.8, 0.55, 1.0)
		Stamp.draw_disc(self, spark, half * 0.05 * (1.0 - age) + 0.6, Color(tint, 1.0 - age))


## The launch's brake: two small ice-blue retro jets firing forward from
## either side of the nose.
func _draw_retro(offset: Vector2, half: float) -> void:
	for side: float in [-1.0, 1.0]:
		var nozzle := offset + Vector2(0.3, 0.2 * side) * half
		var length := half * 0.55 * _retro * (1.0 + 0.15 * sin(_flame_time * 61.0 + side))
		draw_set_transform(nozzle, PI + 0.35 * side)
		_draw_jet(Vector2.ZERO, length, half * 0.08, Color(0.75, 0.92, 1.0, 0.95 * _retro), Color(0.45, 0.55, 1.0, 0.0))
	draw_set_transform(Vector2.ZERO)


## The warp jump's wormhole on the arrow's cell: starlight streaks pull in,
## a violet-blue ring opens around a dark core, then collapses into the
## arrow as it drops out of hyperspace.
func _draw_warp() -> void:
	var t := _warp
	var open := smoothstep(0.0, 0.45, t)
	var close := smoothstep(0.5, 1.0, t)
	var radius := cell_size * (0.15 + 0.5 * open - 0.45 * close)
	var alpha := open * (1.0 - close)
	# Upright and round, whatever the arrow's turn and stretch (it lands
	# stretched while the ring closes).
	var squash := Vector2(1.0 / maxf(scale.x, 0.01), 1.0 / maxf(scale.y, 0.01))
	draw_set_transform_matrix(Transform2D(0.0, squash, 0.0, Vector2.ZERO) * Transform2D(-rotation, Vector2.ZERO))
	if alpha > 0.0:
		Stamp.draw_disc(self, Vector2.ZERO, radius * 1.5, Color(0.42, 0.25, 1.0, 0.18 * alpha))
		Stamp.draw_disc(self, Vector2.ZERO, radius, Color(0.03, 0.01, 0.1, 0.85 * alpha))
		var width := maxf(cell_size * 0.06, 1.5)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(0.55, 0.3, 1.0, 0.9 * alpha), width * 1.6, true)
		draw_arc(Vector2.ZERO, radius * 0.94, 0.0, TAU, 48, Color(0.45, 0.85, 1.0, 0.95 * alpha), width * 0.7, true)
		draw_arc(Vector2.ZERO, radius * 0.9, 0.0, TAU, 48, Color(1, 1, 1, 0.7 * alpha), maxf(width * 0.3, 1.0), true)
		# The ring turns: two bright arcs sweep round it.
		for index: int in 2:
			var from := t * TAU * 1.5 + PI * index
			draw_arc(Vector2.ZERO, radius * 1.08, from, from + 0.9, 16, Color(0.8, 0.95, 1.0, 0.8 * alpha), width * 0.6, true)
	# Starlight streaks rush in towards the core.
	var rush := smoothstep(0.05, 0.55, t) * (1.0 - smoothstep(0.55, 0.7, t))
	if rush > 0.0:
		var pull := smoothstep(0.05, 0.6, t)
		for index: int in 12:
			var direction := Vector2.from_angle(TAU * index / 12.0 + 0.26 * (index % 3))
			var far := cell_size * (1.9 - 1.3 * pull) * (0.85 + 0.15 * (index % 2))
			var near := far * (0.55 + 0.2 * pull)
			var tint := Color(0.7, 0.85, 1.0) if index % 3 > 0 else Color(0.8, 0.6, 1.0)
			draw_line(direction * far, direction * near, Color(tint, 0.9 * rush), maxf(cell_size * 0.025, 1.0), true)
			Stamp.draw_disc(self, direction * near, cell_size * 0.035, Color(1, 1, 1, rush))
	draw_set_transform_matrix(Transform2D.IDENTITY)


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
	_twist_time += delta
	_twist_pulse = maxf(_twist_pulse - delta * 1.8, 0.0)
	if bomb_fuse > 0.0:
		_bomb_time += delta
		_bomb_pop = maxf(_bomb_pop - delta * 5.0, 0.0)
	if fire_stage != FireSpread.Stage.NONE:
		_fire_time += delta
		_fire_pop = maxf(_fire_pop - delta * 2.2, 0.0)
	if _thrust <= 0.0 and _retro <= 0.0 and _warp < 0.0 and not _needs_frames():
		set_process(false)
	if is_exiting and not _trail_kind.is_empty():
		_trail.push_front(position)
		_trail_pushes += 1
		if _trail.size() > TRAIL_LENGTH + 3:
			_trail.pop_back()
	queue_redraw()


## Whether anything besides a launch or warp needs per-frame updates.
func _needs_frames() -> bool:
	return is_exiting or _twist_kind() != "" or bomb_fuse > 0.0 or fire_stage != FireSpread.Stage.NONE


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
	_release_tail_rays()


## Released: a plain Snowflake arrow streams icy beams from its tail as it
## flies (not the twist arrows, which have their own looks).
func _release_tail_rays() -> void:
	if style != "glacier_art" or is_master or has_special_look() or _tail_rays != null:
		return
	_tail_rays = TailRays.new()
	_tail_rays.self_modulate.a = 0.0
	add_child(_tail_rays)
	_tail_rays.flicker(not calm_motion)
	create_tween().tween_property(_tail_rays, "self_modulate:a", 1.0, 0.1)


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


## The trail streaming from a released arrow's tail as it flies off: the
## theme's (Ruby's embers, Snowflake's frost) or the player's Vault trail
## (see TrailFx).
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
	TrailFx.draw(self, _trail_kind, points, length, half, _flame_time, _trail_pushes)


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


## A faded ghost's dashed halo (solid ghosts need none: the art shows it).
func _draw_ghost_ring() -> void:
	var radius := cell_size * 0.46
	var width := maxf(cell_size * 0.03, 1.2)
	var color := Color(GHOST_COLOR, special_reveal)
	if not ghost_faded:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, color, width, true)
		return
	const DASHES := 12
	for dash: int in DASHES:
		var from := TAU * dash / DASHES
		draw_arc(Vector2.ZERO, radius, from, from + TAU / DASHES * 0.55, 6, Color(color, 1.0), width * 1.6, true)


## Half the arrow's drawn length (the unit its art is sized by).
func get_half() -> float:
	return cell_size * 0.5 * ARROW_SCALE * (MASTER_SCALE if is_master else float(STYLE_SCALE.get(style, 1.0)))


func is_on_fire() -> bool:
	return fire_stage != FireSpread.Stage.NONE and not is_master


func _fire_look() -> Dictionary:
	return {
		"stage": fire_stage,
		"time": _fire_time,
		"spreading": fire_spreading,
		"escaping": fire_escaping,
		"pop": _fire_pop,
		"alpha": special_reveal,
	}


## The Burning Arrow's own body (its heat variant), with a soft shadow; a
## wrong move turns it red. Returns its outline.
func _draw_fire_body(offset: Vector2, half: float) -> PackedVector2Array:
	if not is_exiting:
		var down := Vector2(0, cell_size * SHADOW_DROP_CELLS).rotated(-rotation)
		FireArt.draw_body(self, offset + down, half, _fire_look(), Color(0, 0, 0, SHADOW_ALPHA * 0.8))
	var tint := Color.WHITE.lerp(Color(1.0, 0.45, 0.4), _wrong).lerp(Palette.CORAL, _flash * 0.5)
	FireArt.draw_body(self, offset, half, _fire_look(), tint)
	var points := PackedVector2Array()
	for point: Vector2 in STYLE_SHAPES["classic"]:
		points.append(offset + point * half)
	return points


## Where its bomb sits, in the parent's (the board's) coordinates.
func bomb_point() -> Vector2:
	# The bomb arrow's core display (where its charge sits).
	var core := Vector2(BOMB_DISPLAY_AT * get_half() * TWIST_ART_LENGTH, 0.0)
	return position + (Vector2(_bump * cell_size, 0.0) + core).rotated(rotation)


## The bomb on the arrow's tail, in the design's three armed states: Idle
## (faint warning, a few sparks), Countdown (under half the fuse left) and
## Critical warning (the last seconds: full warning energy and sparks). It
## sways gently while it waits and flashes red, faster as time runs out.
## The seconds left show over it.
func _draw_bomb(offset: Vector2, half: float) -> void:
	var share := bomb_left / maxf(bomb_fuse, 0.001)
	var critical := bomb_left <= BombArt.CRITICAL_SECONDS
	var counting := share < 0.5 or critical
	# Flashes per second: slow at first, quick in the last seconds.
	var rate := 0.6 if not counting else (1.2 if not critical else lerpf(4.5, 2.0, bomb_left / BombArt.CRITICAL_SECONDS))
	var flash := 0.5 - 0.5 * cos(TAU * _bomb_time * rate)
	# The premium bomb arrow (its body) carries the display; the countdown
	# glows on it, upright whatever way the arrow points.
	var length := half * TWIST_ART_LENGTH
	var center := offset + Vector2(BOMB_DISPLAY_AT * length, 0.0)
	var glow := (0.9 if critical else (0.45 if counting else 0.18)) * flash * special_reveal
	if glow > 0.0:
		var reach := length * 0.55 * (1.0 + 0.2 * glow)
		draw_texture_rect(_halo(), Rect2(center - Vector2.ONE * reach, Vector2.ONE * reach * 2.0), false, Color(BombArt.READOUT_EDGE, 0.6 * glow))
	var color := BombArt.READOUT.lightened(0.25 * flash) if critical else BombArt.READOUT
	if bomb_safe:
		glow = 0.0
		color = BombArt.SAFE
	var font := GameTheme.outfit(800)
	var text := "OK" if bomb_safe else BombArt.digits(bomb_left)
	var font_size := maxi(floori(length * BOMB_DISPLAY_HEIGHT * (1.0 + 0.3 * _bomb_pop) * special_reveal), 1)
	if font_size < 4:
		return
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_set_transform(center, -rotation)
	draw_string(font, Vector2(-text_size.x * 0.5, text_size.y * 0.32), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(color, special_reveal))
	draw_set_transform(Vector2.ZERO)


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


## An ice block over a frozen arrow, with its clock (moves still to go).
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
		# A stopwatch: crown on top, rim and hour ticks round the number.
		var rim := maxf(cell_size * 0.02, 1.0)
		var crown := badge_center + Vector2(0.0, -badge_radius * 1.12)
		draw_line(badge_center + Vector2(0.0, -badge_radius), crown, ICE_COLOR, rim * 1.6, true)
		draw_line(crown + Vector2(-badge_radius * 0.3, 0.0), crown + Vector2(badge_radius * 0.3, 0.0), ICE_COLOR, rim * 2.0, true)
		Stamp.draw_disc(self, badge_center, badge_radius, Palette.OBSIDIAN)
		draw_arc(badge_center, badge_radius, 0.0, TAU, 24, ICE_COLOR, rim, true)
		for tick: int in 4:
			var along := Vector2.from_angle(tick * PI * 0.5)
			draw_line(badge_center + along * badge_radius * 0.78, badge_center + along * badge_radius * 0.95, ICE_COLOR, rim, true)
		var font_size := int(cell_size * 0.24 * (1.0 + 0.5 * _ice_tick))
		# Too small to read (a tiny preview board): the badge alone.
		if font_size < 1:
			return
		var text := str(thaw_left)
		var text_size := _badge_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
		draw_string(_badge_font, badge_center + Vector2(-text_size.x * 0.5, text_size.y * 0.32), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, ICE_COLOR)


## Level start: the arrow flies in from [param start] to its cell and fades in.
## [param kind] is the theme's entrance: "fly" / "slide" (glide in from
## [param start]), "drop" (fall from [param start] and bounce), "snowfall"
## (drift down swaying), "sprout" (grow in place with a small twist),
## "crystallize" (a bright flash shrinking into place), "ignite" (glows in
## white hot, small, and cools), "moonrise" (rises slowly from below, out of
## the dark), "surge" (rides in on a wave from the side), "launch" (Black:
## the rocket flies in nose first on its engine from [param start], overshoots
## a little and brakes back on its nose retro-jets).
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
		"ignite":
			scale = Vector2.ONE * 0.6
			modulate = Color(3.2, 2.0, 0.9, 0.0)
			_motion_tween.tween_property(self, "scale", Vector2.ONE, duration).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_motion_tween.tween_property(self, "modulate:a", 1.0, duration * 0.25).set_delay(delay)
			for channel: String in ["r", "g", "b"]:
				_motion_tween.tween_property(self, "modulate:" + channel, 1.0, duration * 1.3).set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		"moonrise":
			_motion_tween.tween_property(self, "position", target, duration * 1.5).set_delay(delay) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_motion_tween.tween_property(self, "modulate:a", 1.0, duration * 1.2).set_delay(delay)
		"launch":
			var forward := start.direction_to(target)
			var past := target + forward * cell_size * 0.22
			_thrust = 1.0
			_retro = 0.0
			_flame_time = 0.0
			set_process(true)
			_motion_tween.tween_method(func(t: float) -> void:
				if t < 0.78:
					var go := t / 0.78
					position = start.lerp(past, 1.0 - pow(1.0 - go, 3.0))
					_thrust = 1.0 - smoothstep(0.45, 1.0, go)
					_retro = smoothstep(0.7, 1.0, go)
				else:
					var back := (t - 0.78) / 0.22
					position = past.lerp(target, smoothstep(0.0, 1.0, back))
					_thrust = 0.0
					_retro = 1.0 - back, 0.0, 1.0, duration * 1.35).set_delay(delay)
			_motion_tween.tween_property(self, "modulate:a", 1.0, duration * 0.25).set_delay(delay)
			_motion_tween.chain().tween_callback(func() -> void:
				_thrust = 0.0
				_retro = 0.0)
		"surge":
			var swell := cell_size * 0.45
			_motion_tween.tween_method(func(t: float) -> void:
				var eased := 1.0 - pow(1.0 - t, 3.0)
				position = start.lerp(target, eased) + Vector2(0.0, sin(t * TAU) * swell * (1.0 - t)), 0.0, 1.0, duration * 1.4).set_delay(delay)
			_motion_tween.tween_property(self, "modulate:a", 1.0, duration * 0.5).set_delay(delay)
		_:
			_motion_tween.tween_property(self, "position", target, duration).set_delay(delay) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_motion_tween.tween_property(self, "modulate:a", 1.0, duration * 0.4).set_delay(delay)


## Level start for a twist arrow (wind, frozen, twin, master): it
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


## Level start for a twist arrow on a Black level, "warp jump": a wormhole
## opens on its cell, starlight rushes in, and the arrow drops out of
## hyperspace (stretched, glowing) as the ring collapses; then its twist
## comes alive.
func play_warp_arrival(delay: float, special_seconds: float) -> void:
	_kill(_motion_tween)
	_arrival_target = position
	modulate = Color(1, 1, 1, 0)
	special_reveal = 0.0
	_warp = 0.0
	set_process(true)
	_motion_tween = create_tween()
	_motion_tween.tween_interval(delay)
	_motion_tween.tween_property(self, "_warp", 1.0, WARP_SECONDS)
	_motion_tween.tween_callback(func() -> void: _warp = -1.0)
	_kill(_land_tween)
	_land_tween = create_tween()
	var land := _land_tween
	land.tween_interval(delay + WARP_SECONDS * 0.5)
	land.tween_callback(func() -> void:
		modulate = Color(1.6, 1.5, 2.1, 1.0)
		scale = Vector2(2.4, 0.35)
		_activation = 1.0
		play_special_intro(0.1, special_seconds))
	land.tween_property(self, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	land.parallel().tween_property(self, "modulate", Color.WHITE, 0.4)
	land.parallel().tween_property(self, "_activation", 0.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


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
	return is_wind or is_ghost or is_magnet or is_electric or twin_pair >= 0 or thaw_left > 0 or is_master or is_rock or bomb_fuse > 0.0 or is_heavy() or fire_stage != FireSpread.Stage.NONE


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
## and the master's diamond shine in; a wind arrow also does one full turn.
func play_special_intro(delay: float, duration: float) -> void:
	special_reveal = 0.0
	_kill(_special_tween)
	_special_tween = create_tween()
	_special_tween.tween_property(self, "special_reveal", 1.0, duration).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if is_wind:
		_kill(_turn_tween)
		rotation = _target_rotation - TAU
		_turn_tween = create_tween()
		_turn_tween.tween_property(self, "rotation", _target_rotation, duration * 1.4).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Ends the level-start animation of the special look at once.
func finish_special_intro() -> void:
	_kill(_special_tween)
	special_reveal = 1.0
	if is_wind and not is_exiting:
		_kill(_turn_tween)
		rotation = _target_rotation


## A wind arrow turns (the short way round) to face [param new_direction].
func turn_to(new_direction: Arrow.Direction) -> void:
	if new_direction == direction or is_exiting:
		return
	var steps := 0
	while Arrow.clockwise(direction, steps) != new_direction:
		steps += 1
	if steps == 3:
		steps = -1
	direction = new_direction
	play_twist_pulse()
	_target_rotation += steps * PI * 0.5
	_kill(_turn_tween)
	_turn_tween = create_tween()
	_turn_tween.tween_property(self, "rotation", _target_rotation, TURN_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Pulled by a magnet: glides into its new square.
func slide_to(target: Vector2) -> void:
	_kill(_slide_tween)
	_slide_tween = create_tween()
	_slide_tween.tween_property(self, "position", target, SLIDE_SECONDS).set_delay(0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A twist event (a ghost turning solid, the wind turning it, a magnet's
## pull, an electric arrow breaking chains): its motion plays once.
func play_twist_pulse() -> void:
	_twist_pulse = 1.0
	set_process(true)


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
		if not is_wind:
			rotation = _target_rotation
		_trail.clear()
		_trail_kind = ""
		_bolt = 0.0
		_activation = 0.0
		_thrust = 0.0
		_retro = 0.0
		_warp = -1.0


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
	if is_heavy():
		_play_heavy_exit(target, duration, delay)
		return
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
	queue_redraw()


func is_unlocking() -> bool:
	return _unlock_tween != null and _unlock_tween.is_valid()


## Where the padlock sits, from the arrow's centre (unrotated).
func get_padlock_offset() -> Vector2:
	return _badge_position(lock_badge_direction, DEFAULT_LOCK_DIRECTION)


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
	if alpha <= 0.0 or (_unlock_progress > 0.0 and not lock_break.is_empty()):
		return
	# A premium lock breaks its own way from the first moment.
	if lock_break == LockBreak.OWN and is_unlocking():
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


# --- Heavy arrow -------------------------------------------------------------

func is_heavy() -> bool:
	return not heavy_braces.is_empty()


## True while a support still holds it.
func is_braced() -> bool:
	return heavy_braces.has(true)


func _on_heavy_changed(before: Array[bool]) -> void:
	if heavy_braces.is_empty():
		_kill(_sag_tween)
		return
	var count := heavy_braces.size()
	var fallen := heavy_braces.count(false)
	if before.size() != count:
		# New board: show it as it is, no animation.
		_brace_drops.clear()
		for standing: bool in heavy_braces:
			_brace_drops.append(0.0 if standing else 1.0)
		_crack = _crack_for(fallen, count)
		_dust = 0.08 if is_braced() else 0.0
		_sparks = 0.0
		_shake = -1.0
		call_deferred("_start_sag")
		return
	var newly: Array[int] = []
	for index: int in count:
		if before[index] and not heavy_braces[index]:
			newly.append(index)
	if newly.is_empty():
		return
	_kill(_heavy_tween)
	_heavy_tween = create_tween().set_parallel()
	# The weakening: a shake, its brace drops away, cracks spread, dust puffs.
	_heavy_tween.tween_property(self, "_shake", 1.0, HEAVY_SHAKE_SECONDS).from(0.0)
	_heavy_tween.tween_callback(func() -> void: _shake = -1.0).set_delay(HEAVY_SHAKE_SECONDS)
	for index: int in newly:
		_heavy_tween.tween_method(func(value: float) -> void:
			if index < _brace_drops.size():
				_brace_drops[index] = value
				queue_redraw(), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_heavy_tween.tween_property(self, "_crack", _crack_for(fallen, count), 0.35).set_trans(Tween.TRANS_SINE)
	_dust_rise = 0.0
	_heavy_tween.tween_property(self, "_dust", 0.85, 0.15)
	_heavy_tween.tween_method(func(value: float) -> void:
		_dust_rise = value
		queue_redraw(), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_heavy_tween.tween_property(self, "_dust", 0.08 if is_braced() else 0.3, 0.6).set_delay(0.3)
	if not is_braced():
		# Released: the weight settles with a thud and sparks fly.
		_kill(_sag_tween)
		_heavy_tween.tween_property(self, "_sag", 2.2, 0.12).set_delay(0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_heavy_tween.tween_property(self, "_sag", 0.0, 0.4).set_delay(0.37).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_heavy_tween.tween_property(self, "_sparks", 1.0, 0.18).set_delay(0.3)
		_heavy_tween.tween_property(self, "_sparks", 0.0, 0.7).set_delay(0.5)


## How cracked it looks with [param fallen] of [param count] supports gone
## (the design's stages: 0, weakening 0.2, cracking 0.8, released 1).
static func _crack_for(fallen: int, count: int) -> float:
	if fallen >= count:
		return 1.0
	if fallen == 0:
		return 0.0
	return lerpf(0.35, 0.8, float(fallen - 1) / maxf(count - 2, 1))


## The slow weight sag while a support still holds it (not with calm motion).
func _start_sag() -> void:
	_kill(_sag_tween)
	if not is_inside_tree() or not is_braced() or calm_motion or is_exiting:
		return
	_sag_tween = create_tween().set_loops()
	_sag_tween.tween_property(self, "_sag", 1.0, HEAVY_SAG_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_sag_tween.tween_property(self, "_sag", 0.0, HEAVY_SAG_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Where the heavy arrow's pieces sit now: sagging down the screen, and
## shaking along the arrow while it weakens.
func _heavy_offset(offset: Vector2) -> Vector2:
	var down := Vector2(0, 1).rotated(-rotation)
	var moved := offset + down * _sag * 0.018 * cell_size
	if _shake >= 0.0:
		moved.x += sin(_shake * PI * 9.0) * (1.0 - _shake) * 0.05 * cell_size
	return moved


func _draw_heavy_body(offset: Vector2) -> PackedVector2Array:
	var at := _heavy_offset(offset)
	return _draw_twist_body(at, get_half(), TWIST_ART["heavy"])


func _draw_heavy_overlays(offset: Vector2) -> void:
	var at := _heavy_offset(offset)
	var down := Vector2(0, 1).rotated(-rotation)
	HeavyArt.draw_braces(self, cell_size, at, heavy_braces, _brace_drops, special_reveal, down)
	HeavyArt.draw_cracks(self, cell_size, at, _crack * special_reveal)
	if _dust > 0.0 or _sparks > 0.0:
		# Dust and sparks fall the same way whatever way the arrow points.
		draw_set_transform(Vector2.ZERO, -rotation)
		var screen := at.rotated(rotation)
		HeavyArt.draw_dust(self, cell_size, screen, _dust * special_reveal, _dust_rise)
		HeavyArt.draw_sparks(self, cell_size, screen, _sparks)
		draw_set_transform(Vector2.ZERO)


## The heavy escape: a slow creep forward, then it gathers speed and goes,
## dust and sparks kicked up behind it.
func _play_heavy_exit(target: Vector2, duration: float, delay: float) -> void:
	_kill(_sag_tween)
	_kill(_heavy_tween)
	_sag = 0.0
	var step := Vector2(Arrow.direction_to_vector(direction))
	var creep := position + step * HEAVY_CREEP_CELLS * cell_size
	var flight := duration * HEAVY_EXIT_SLOWER
	_dust_rise = 0.0
	_motion_tween = create_tween().set_parallel()
	_motion_tween.tween_property(self, "position", creep, HEAVY_CREEP_SECONDS).set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_motion_tween.tween_property(self, "_dust", 1.0, 0.12).set_delay(delay)
	_motion_tween.tween_property(self, "_sparks", 0.6, 0.12).set_delay(delay)
	_motion_tween.tween_property(self, "position", target, flight).set_delay(delay + HEAVY_CREEP_SECONDS).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	_motion_tween.tween_property(self, "modulate:a", 0.0, flight * 0.6).set_delay(delay + HEAVY_CREEP_SECONDS + flight * 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_motion_tween.chain().tween_callback(_on_exit_done)
