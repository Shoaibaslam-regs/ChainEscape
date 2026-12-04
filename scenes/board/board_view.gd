class_name BoardView
extends Control
## Renders a BoardState, turns taps into exit attempts and plays the results.
## Holds no rules of its own: all decisions come from BoardState, which is
## updated instantly; every animation here is visual only.

signal arrow_exited(arrow: Arrow)
## Special arrows, for sounds: spinners turned, a frozen arrow thawed, a twin
## pair left together.
signal spinners_turned
signal ice_thawed(arrow: Arrow)
signal twins_released(first: Arrow, second: Arrow)
signal stones_dropped(count: int)
## Stones dropping into place (cell -> 0..1), for their landing animation.
var _stone_drops: Dictionary[Vector2i, float] = {}
signal arrow_blocked(arrow: Arrow, blocker: Arrow)
signal arrow_locked(arrow: Arrow, required: Array[Arrow])
## A red (already tried, still stuck) arrow was tapped again: no move is spent.
signal arrow_retapped(arrow: Arrow)
signal board_cleared
signal intro_finished
## The first twist arrow sets off during the level start (or is struck by
## lightning). Once per start, so several never blur into noise.
signal twist_arriving
## A chain broke because [param key_arrow] left; [param lock_arrow] waited on it.
signal chain_broken(lock_arrow: Arrow, key_arrow: Arrow)
## The master arrow left and took every other arrow with it.
signal master_released(master: Arrow)

## Extra cells an exiting arrow travels past the edge while fading out.
const EXIT_OVERSHOOT_CELLS := 1.5
const GRID_DOT_COLOR := Color(Palette.GOLD, 0.16)

## Level-start fly-in: each arrow arrives along its own axis from the side it
## will later leave by, staggered outward from the board centre.
const INTRO_FLIGHT_SECONDS := 0.4
const INTRO_STAGGER_SECONDS := 0.35
const INTRO_BADGES_SECONDS := 0.15
## How far (in board widths) arrows start from their cells.
const INTRO_TRAVEL_BOARDS := 0.9
## Level start: each chain forges link by link in this long, the next one
## starting this much later (squeezed so all chains finish within the total).
const FORGE_CHAIN_SECONDS := 0.3
const FORGE_STAGGER_SECONDS := 0.06
const FORGE_TOTAL_SECONDS := 0.7
## The board's own pieces (grid dots, walls, mirrors, black holes) appear
## first, rippling out from the middle; arrows wait for them if there are any.
const TILES_SECONDS := 0.5
const TILES_SPREAD := 0.6
## Special arrows (spinners, ice, twins, master diamond) come alive last.
const SPECIALS_SECONDS := 0.5
## A rock's stone falls this long, then its dust settles.
const STONE_DROP_SECONDS := 0.28
## The twist's own arrows travel in after the others, one after another,
## from above the board along a curve (squeezed into FEATURED_TOTAL).
const FEATURED_FLIGHT := 0.55
const FEATURED_STAGGER := 0.12
const FEATURED_TOTAL := 0.5
## Twist tiles (walls, mirrors, holes) drop in from this many cells above.
const TILE_TRAVEL_CELLS := 2.4
## The tile reveal runs past 1 so every tile has time for its landing flash.
const TILE_REVEAL_END := 1.3
const TILE_FLASH := 0.3
## Chain links start breaking this long after the key begins its exit, and
## the padlock opens once the break reaches it.
const UNLOCK_DELAY_SECONDS := 0.18
## Hidden-links twist: how long a tapped lock shows its chains.
const REVEAL_SECONDS := 1.6
## Master release cascade: arrows leave nearest-first, this far apart per cell
## of distance from the master.
const CASCADE_STEP_SECONDS := 0.04
## Mirrors and black holes. Each black-hole pair has its own tint.
const MIRROR_DARK := Color("4E5666")
const MIRROR_LIGHT := Color("E6EBF2")
const HOLE_TINTS: Array[Color] = [Color("9A7BFF"), Color("45C2B1")]
const HOLE_CORE := Color("050507")
const WALL_FILL := Color("1E1B16")
const WALL_EDGE := Color(Palette.GOLD, 0.55)
const WALL_HATCH := Color(Palette.GOLD, 0.22)

## Hidden-links twist: chains and key rings are drawn only for locks the
## player has just tapped.
var hide_links: bool = false
## While true the board ignores touches (e.g. out of moves: the sad moment
## before the Out of moves card).
var input_locked: bool = false:
	set(value):
		input_locked = value
		if value:
			cancel_press()

var _board: BoardState
var _arrow_views: Dictionary[int, ArrowView] = {}
## Arrows tapped while stuck; they stay red until they can leave.
var _marked_wrong: Dictionary[int, bool] = {}
## The arrow theme's metal stops, applied to every arrow view.
var arrow_metal: PackedColorArray = ArrowTheme.colors_of(ArrowTheme.THEMES[0]):
	set(value):
		arrow_metal = value
		for view: ArrowView in _arrow_views.values():
			view.metal = value
## The theme's skin ("metal" or "ice") and edge colour (transparent = default).
var arrow_skin: String = "metal":
	set(value):
		arrow_skin = value
		for view: ArrowView in _arrow_views.values():
			view.skin = value
var arrow_rim: Color = Color.TRANSPARENT:
	set(value):
		arrow_rim = value
		for view: ArrowView in _arrow_views.values():
			view.rim = value
## The theme's locked-arrow metal (see ArrowTheme.lock_of).
var arrow_lock: PackedColorArray = ArrowTheme.lock_of(ArrowTheme.THEMES[0]):
	set(value):
		arrow_lock = value
		for view: ArrowView in _arrow_views.values():
			view.lock_metal = value
## The theme's trail behind released arrows (ArrowTheme.exit_trail_of).
var arrow_exit_trail: String = "":
	set(value):
		arrow_exit_trail = value
		for view: ArrowView in _arrow_views.values():
			view.exit_trail = value
## The theme's chain and padlock metals (ArrowTheme chain_of / padlock_of).
var arrow_chain := PackedColorArray():
	set(value):
		arrow_chain = value
		_chain_layer.metal = value
		for view: ArrowView in _arrow_views.values():
			view.chain_metal = value
var arrow_padlock := PackedColorArray():
	set(value):
		arrow_padlock = value
		for view: ArrowView in _arrow_views.values():
			view.padlock_metal = value
## The theme's level-start entrance (see ArrowTheme.entrance_of / accent_of
## / burst_of).
var arrow_entrance: String = "fly"
var arrow_entrance_accent: Color = Palette.GOLD:
	set(value):
		arrow_entrance_accent = value
		for view: ArrowView in _arrow_views.values():
			view.entrance_accent = value
var arrow_entrance_burst: int = 0:
	set(value):
		arrow_entrance_burst = value
		for view: ArrowView in _arrow_views.values():
			view.entrance_burst = value
## The theme's arrow design (see ArrowTheme.style_of).
var arrow_style: String = "classic":
	set(value):
		arrow_style = value
		for view: ArrowView in _arrow_views.values():
			view.style = value
## The theme's living animation (see ArrowTheme.idle_of).
var arrow_idle: String = "shine":
	set(value):
		arrow_idle = value
		for view: ArrowView in _arrow_views.values():
			view.idle_effect = value
## Now and then one free arrow comes alive with its theme's animation.
## Off for reduced motion.
var idle_animations: bool = true:
	set(value):
		idle_animations = value
		if not value:
			_idle_timer.stop()
const IDLE_EVERY := Vector2(1.6, 2.6)
var _idle_timer := Timer.new()
var _idle_rng := RandomNumberGenerator.new()
var _cell_size: float = 0.0
var _origin: Vector2 = Vector2.ZERO
## Added before the arrows, so chains draw underneath them and their badges:
## each chain then visibly hangs from its padlock and key ring.
var _chain_layer := ChainLayer.new()
## Twin pairs shimmer together now and then (no line joins them).
const TWIN_SHIMMER_EVERY := 2.6
var _twin_timer := Timer.new()
var _intro_tween: Tween
var _intro_playing: bool = false
## Set when play_intro() is called before the board has a size; the intro
## then starts on the first layout.
var _intro_pending: bool = false
## Lock arrow ids whose chains are currently revealed (hidden-links twist).
var _revealed_locks: Dictionary[int, bool] = {}
var _wall_style: StyleBoxFlat
## How long the level-start animation that is playing lasts.
var _intro_seconds: float = 0.0
## 0..1 while the board's pieces appear at level start (1 = all shown).
var _tile_reveal: float = 1.0:
	set(value):
		_tile_reveal = value
		queue_redraw()


func _init() -> void:
	# Stamps (dots, chain links, badges) shrink smoothly with mipmaps.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_chain_layer)
	_twin_timer.wait_time = TWIN_SHIMMER_EVERY
	_twin_timer.timeout.connect(_shimmer_twins)
	add_child(_twin_timer)
	_idle_timer.one_shot = true
	_idle_timer.timeout.connect(_play_idle_arrow)
	add_child(_idle_timer)
	_idle_rng.randomize()


func set_board(board: BoardState) -> void:
	_stop_intro()
	for view: ArrowView in _arrow_views.values():
		view.queue_free()
	_arrow_views.clear()
	_board = board
	_marked_wrong.clear()
	if _board != null:
		for arrow: Arrow in _board.get_arrows():
			var view := ArrowView.new()
			view.setup(arrow)
			view.is_master = _board.is_master(arrow.id)
			view.is_spinner = arrow.spinner
			view.twin_pair = _twin_pair_index(arrow)
			view.is_rock = arrow.rock
			view.thaw_left = _board.thaw_remaining(arrow.id)
			view.metal = arrow_metal
			view.skin = arrow_skin
			view.rim = arrow_rim
			view.idle_effect = arrow_idle
			view.lock_metal = arrow_lock
			view.chain_metal = arrow_chain
			view.exit_trail = arrow_exit_trail
			view.padlock_metal = arrow_padlock
			view.style = arrow_style
			view.entrance_accent = arrow_entrance_accent
			view.entrance_burst = arrow_entrance_burst
			add_child(view)
			_arrow_views[arrow.id] = view
	_revealed_locks.clear()
	_update_layout()
	_refresh_dependencies(false)
	if _board != null:
		_schedule_idle()
	else:
		_idle_timer.stop()
	var has_twins := _board != null and _arrow_views.values().any(func(view: ArrowView) -> bool: return view.twin_pair >= 0)
	if has_twins:
		_twin_timer.start()
	else:
		_twin_timer.stop()


func get_intro_seconds() -> float:
	return _intro_seconds


func get_board() -> BoardState:
	return _board


func get_arrow_view(id: int) -> ArrowView:
	return _arrow_views.get(id)


func get_chain_layer() -> ChainLayer:
	return _chain_layer


func is_intro_playing() -> bool:
	return _intro_playing


## Local position of a cell's centre.
func get_cell_size() -> float:
	return _cell_size


## Dresses the board in an arrow theme (ArrowTheme).
func apply_theme(theme: Dictionary) -> void:
	arrow_metal = ArrowTheme.colors_of(theme)
	arrow_skin = ArrowTheme.skin_of(theme)
	arrow_rim = ArrowTheme.rim_of(theme)
	arrow_idle = ArrowTheme.idle_of(theme)
	arrow_lock = ArrowTheme.lock_of(theme)
	arrow_chain = ArrowTheme.chain_of(theme)
	arrow_padlock = ArrowTheme.padlock_of(theme)
	arrow_style = ArrowTheme.style_of(theme)
	arrow_entrance = ArrowTheme.entrance_of(theme)
	arrow_exit_trail = ArrowTheme.exit_trail_of(theme)
	arrow_entrance_accent = ArrowTheme.accent_of(theme)
	arrow_entrance_burst = ArrowTheme.burst_of(theme)


func cell_to_local(cell: Vector2i) -> Vector2:
	return _origin + (Vector2(cell) + Vector2(0.5, 0.5)) * _cell_size


func local_to_cell(local_position: Vector2) -> Vector2i:
	if _cell_size <= 0.0:
		return Vector2i(-1, -1)
	return Vector2i(((local_position - _origin) / _cell_size).floor())


## The cell a finger at [param local_position] means (forgiving taps): the
## nearest arrow within reach, even from just outside its cell. Only a near
## tie between two arrows goes to the one that can move, so a slip costs
## nothing but arrows can't be tried out for free.
func touched_cell(local_position: Vector2) -> Vector2i:
	var here := local_to_cell(local_position)
	if _board == null or _cell_size <= 0.0:
		return here
	var near: Array[Arrow] = []
	var distances: Array[float] = []
	var nearest := INF
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			var arrow := _board.get_arrow_at(here + Vector2i(x, y))
			if arrow == null:
				continue
			var distance := cell_to_local(arrow.cell).distance_to(local_position) / _cell_size
			if distance <= TOUCH_REACH_CELLS:
				near.append(arrow)
				distances.append(distance)
				nearest = minf(nearest, distance)
	var best := here
	var best_score := INF
	for index: int in near.size():
		if distances[index] > nearest + TOUCH_TIE_CELLS:
			continue
		var score := distances[index] + (0.0 if _board.can_exit(near[index].id) else 1.0)
		if score < best_score:
			best_score = score
			best = near[index].cell
	return best


## Plays the level-start fly-in. Taps during it only finish it early.
func play_intro() -> void:
	_stop_intro()
	if _board == null or _arrow_views.is_empty():
		return
	if _cell_size <= 0.0:
		_intro_pending = true
		return
	_intro_pending = false
	_intro_playing = true
	var has_tiles := not _board.get_walls().is_empty() or not _board.get_mirrors().is_empty() or not _board.get_portals().is_empty()
	var arrivals_start := TILES_SECONDS * 0.7 if has_tiles else 0.0
	_tile_reveal = 0.0
	var center := _origin + Vector2(_board.size) * _cell_size * 0.5
	var max_distance := maxf(center.distance_to(_origin), 1.0)
	var travel := size.x * INTRO_TRAVEL_BOARDS
	# The twist's own arrows (spinner, frozen, twin, master) arrive last.
	var featured: Array[ArrowView] = []
	for view: ArrowView in _arrow_views.values():
		view.badge_alpha = 0.0
		if view.has_special_look():
			featured.append(view)
			continue
		var target := view.position
		var delay := arrivals_start + INTRO_STAGGER_SECONDS * clampf(target.distance_to(center) / max_distance, 0.0, 1.0)
		view.play_arrival(_arrival_start(target, view, travel, center), delay, INTRO_FLIGHT_SECONDS, arrow_entrance)
	var arrivals_end := arrivals_start + INTRO_STAGGER_SECONDS + INTRO_FLIGHT_SECONDS
	var featured_from := arrivals_end - 0.15
	var featured_end := _play_featured_arrivals(featured, featured_from)
	# Once the arrows have landed, the chains forge link by link from their
	# locks; each padlock snaps on as its chains finish.
	var stagger := minf(FORGE_STAGGER_SECONDS, FORGE_TOTAL_SECONDS / maxf(_chain_layer.get_segment_count(), 1.0))
	var forged := _chain_layer.play_forge(arrivals_end - 0.05, FORGE_CHAIN_SECONDS, stagger)
	_intro_tween = create_tween().set_parallel()
	_intro_tween.tween_property(self, "_tile_reveal", TILE_REVEAL_END, TILES_SECONDS * TILE_REVEAL_END)
	for view: ArrowView in _arrow_views.values():
		_intro_tween.tween_property(view, "badge_alpha", 1.0, INTRO_BADGES_SECONDS).set_delay(forged - 0.05)
	_intro_seconds = maxf(maxf(forged, arrivals_end + SPECIALS_SECONDS), featured_end) + INTRO_BADGES_SECONDS
	if not featured.is_empty():
		_intro_tween.tween_callback(twist_arriving.emit).set_delay(featured_from)
	_intro_tween.tween_interval(_intro_seconds)
	_intro_tween.chain().tween_callback(_on_intro_done)


## Where an arrow starts its level-start entrance (see ArrowView.play_arrival).
func _arrival_start(target: Vector2, view: ArrowView, travel: float, center: Vector2) -> Vector2:
	match arrow_entrance:
		"drop":
			return target + Vector2(0, -travel * 0.8)
		"snowfall":
			return target + Vector2(0, -travel * 0.55)
		"slide":
			return Vector2(target.x + (-travel if target.x < center.x else travel), target.y)
		"sprout", "crystallize":
			return target
	return target + Vector2(Arrow.direction_to_vector(view.direction)) * travel


## Sends each twist arrow onto the board from above along a curve, one
## after another, starting at [param from]. Returns when the last has come
## alive.
func _play_featured_arrivals(featured: Array[ArrowView], from: float) -> float:
	if featured.is_empty():
		return from
	featured.sort_custom(func(a: ArrowView, b: ArrowView) -> bool: return a.position.x < b.position.x)
	var step := minf(FEATURED_STAGGER, FEATURED_TOTAL / featured.size())
	var middle := size.x * 0.5
	if arrow_entrance == "snowfall":
		# Snowflake: lightning strikes each twist arrow's cell in turn.
		for index: int in featured.size():
			var view := featured[index]
			view.play_lightning_arrival(from + index * step, view.position.y + _cell_size * 2.0, SPECIALS_SECONDS)
		return from + (featured.size() - 1) * step + ArrowView.lightning_seconds() + SPECIALS_SECONDS
	for index: int in featured.size():
		var view := featured[index]
		var target := view.position
		var side := -1.0 if target.x < middle else 1.0
		# Each theme's twist arrows come in their own way: from above, from
		# below (emerald grows up), from the side (onyx).
		var start := Vector2(lerpf(target.x, middle, 0.5), _origin.y - _cell_size * 3.0)
		if arrow_entrance == "sprout":
			start.y = _origin.y + _board.size.y * _cell_size + _cell_size * 3.0
		elif arrow_entrance == "slide":
			start = Vector2(middle + side * (size.x * 0.5 + _cell_size * 2.0), target.y - _cell_size)
		var bend := Vector2(target.x + side * _cell_size * 1.6, lerpf(start.y, target.y, 0.45))
		view.play_featured_arrival(start, bend, from + index * step, FEATURED_FLIGHT, SPECIALS_SECONDS)
	return from + (featured.size() - 1) * step + FEATURED_FLIGHT + SPECIALS_SECONDS


## Snaps the fly-in to its end state.
func finish_intro() -> void:
	if not _intro_playing:
		return
	_stop_intro()
	intro_finished.emit()


## Handles a tap at a local position. Public so tests can drive it directly.
## Dependencies are checked before the path, since a locked arrow can't go
## regardless of what stands in front of it.
func tap_at(local_position: Vector2) -> void:
	if _board == null or input_locked:
		return
	if _intro_playing:
		finish_intro()
		return
	var arrow := _board.get_arrow_at(touched_cell(local_position))
	if arrow == null:
		return
	if _marked_wrong.has(arrow.id) and not _board.can_exit(arrow.id) and not arrow.spinner:
		var still_view: ArrowView = _arrow_views.get(arrow.id)
		if still_view != null:
			still_view.play_blocked()
		if hide_links:
			_reveal_links(arrow.id)
		arrow_retapped.emit(arrow)
		return
	if _board.is_frozen(arrow.id):
		# Still frozen: it cannot move yet (a wrong move, like a blocked one).
		_play_rejected(arrow, [])
		_mark_wrong(arrow.id)
		arrow_blocked.emit(arrow, null)
		return
	var pending := _board.get_pending_requirements(arrow.id)
	if not pending.is_empty():
		_play_rejected(arrow, pending)
		# A wrong move on every level. With hidden links it also reveals the
		# chains the lock waits on.
		if hide_links:
			_reveal_links(arrow.id)
		_mark_wrong(arrow.id)
		arrow_locked.emit(arrow, pending)
		return
	var blocker := _board.find_blocker(arrow.id)
	# A chain across the path blocks too: its key arrow is the one to free.
	var blocking_link := BoardState.NO_LINK
	if blocker == null:
		blocking_link = _board.find_blocking_link(arrow.id)
		if blocking_link != BoardState.NO_LINK:
			blocker = _board.get_arrow_at(Vector2i(blocking_link.z, blocking_link.w))
			_chain_layer.flash_chain(cell_to_local(Vector2i(blocking_link.x, blocking_link.y)), cell_to_local(Vector2i(blocking_link.z, blocking_link.w)))
	if blocker != null or _board.is_walled_in(arrow.id):
		var causes: Array[Arrow] = []
		if blocker != null:
			causes.append(blocker)
		_play_rejected(arrow, causes)
		_mark_wrong(arrow.id)
		if arrow.spinner:
			# Tapping a blocked spinner turns it a quarter (so it can never
			# get stuck pointing the wrong way for good).
			_board.turn_spinner(arrow.id)
			var spinner_view: ArrowView = _arrow_views.get(arrow.id)
			if spinner_view != null:
				spinner_view.turn_to(arrow.direction)
			spinners_turned.emit()
			_refresh_dependencies(false)
		arrow_blocked.emit(arrow, blocker)
		return
	# Twins leave together: if the tapped one is free but its twin cannot go
	# (blocked, locked, frozen or walled in), the tap is a wrong move too.
	var partner := _board.get_twin(arrow.id)
	if partner != null and not _board.can_exit(arrow.id):
		var partner_causes: Array[Arrow] = []
		var partner_blocker := _board.find_blocker(partner.id)
		if partner_blocker == null:
			partner_blocker = _board.find_blocking_chain(partner.id)
		if partner_blocker != null:
			partner_causes.append(partner_blocker)
		partner_causes.append_array(_board.get_pending_requirements(partner.id))
		_play_rejected(arrow, partner_causes)
		var partner_view: ArrowView = _arrow_views.get(partner.id)
		if partner_view != null:
			partner_view.play_blocked()
		_mark_wrong(arrow.id)
		arrow_blocked.emit(arrow, partner_blocker)
		return
	if _board.is_master(arrow.id):
		_release_master(arrow)
		return
	var leaving: Array[Arrow] = [arrow]
	var twin := _board.get_twin(arrow.id)
	if twin != null:
		leaving.append(twin)
	var waiting: Dictionary[Arrow, Array] = {}
	var distances: Dictionary[Arrow, float] = {}
	var waypoints: Dictionary[Arrow, Array] = {}
	for leaver: Arrow in leaving:
		waiting[leaver] = _arrows_waiting_for(leaver)
		distances[leaver] = _board.get_exit_path(leaver.id).size() + EXIT_OVERSHOOT_CELLS
		waypoints[leaver] = _board.get_exit_waypoints(leaver.id)
	if not _board.try_exit(arrow.id):
		return
	for leaver: Arrow in leaving:
		var view: ArrowView = _arrow_views.get(leaver.id)
		_arrow_views.erase(leaver.id)
		if view != null:
			var path: Array = waypoints[leaver]
			if path.size() > 2:
				var typed: Array[Dictionary] = []
				typed.assign(path)
				view.play_exit_path(_waypoint_positions(typed))
			else:
				view.play_exit(distances[leaver])
		for waiting_arrow: Arrow in waiting[leaver]:
			_spawn_chain_break(waiting_arrow, leaver)
	if twin != null:
		twins_released.emit(arrow, twin)
	_drop_stones(_board.last_stones())
	_sync_specials()
	_refresh_dependencies(true)
	for leaver: Arrow in leaving:
		arrow_exited.emit(leaver)
	if _board.is_cleared():
		board_cleared.emit()


## Arrows go when the finger lifts, not when it lands: pressing dips the
## arrow, lifting on the same cell releases it, and sliding off before
## lifting cancels (a mistaken touch costs nothing).
func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.button_index == MOUSE_BUTTON_LEFT:
		if mouse.pressed:
			press_at(mouse.position)
		else:
			release_at(mouse.position)
		accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _pressed_cell != NO_PRESS and not _still_on_press(motion.position):
		cancel_press()


const NO_PRESS := Vector2i(-99, -99)
var _pressed_cell: Vector2i = NO_PRESS
var _press_position: Vector2 = Vector2.ZERO
## Forgiving taps, in cells: how far from an arrow's centre a touch still
## counts, how close two arrows must be to call it a tie, and how far the
## finger may slip before lifting.
const TOUCH_REACH_CELLS := 0.75
const TOUCH_TIE_CELLS := 0.2
const TOUCH_SLIP_CELLS := 0.6


## Finger down: remember the cell and dip its arrow (public for tests).
func press_at(local_position: Vector2) -> void:
	if input_locked:
		return
	cancel_press()
	if _board == null:
		return
	_pressed_cell = touched_cell(local_position)
	_press_position = local_position
	var arrow := _board.get_arrow_at(_pressed_cell)
	if arrow != null and not _intro_playing:
		for pressed: Arrow in _with_twin(arrow):
			var view: ArrowView = _arrow_views.get(pressed.id)
			if view != null:
				view.set_pressed(true)


func _still_on_press(local_position: Vector2) -> bool:
	return local_position.distance_to(_press_position) <= _cell_size * TOUCH_SLIP_CELLS


## Finger up: releases the pressed arrow unless the finger slid away.
func release_at(local_position: Vector2) -> void:
	var cell := _pressed_cell
	cancel_press()
	if cell != NO_PRESS and _still_on_press(local_position):
		tap_at(_press_position)


func cancel_press() -> void:
	if _pressed_cell == NO_PRESS:
		return
	if _board != null:
		var arrow := _board.get_arrow_at(_pressed_cell)
		if arrow != null:
			for pressed: Arrow in _with_twin(arrow):
				var view: ArrowView = _arrow_views.get(pressed.id)
				if view != null:
					view.set_pressed(false)
	_pressed_cell = NO_PRESS


## The arrow, and its twin if it has one (they move as one).
func _with_twin(arrow: Arrow) -> Array[Arrow]:
	var both: Array[Arrow] = [arrow]
	var twin := _board.get_twin(arrow.id)
	if twin != null:
		both.append(twin)
	return both


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		# Layout changes move every target, so a running intro restarts.
		var restart_intro := _intro_playing or _intro_pending
		_stop_intro()
		_update_layout()
		if restart_intro:
			play_intro()


## Faint gold dots mark every cell, so the grid reads without tiles; walls
## are dark blocks with a gold edge and hatching.
func _draw() -> void:
	if _board == null or _cell_size <= 0.0:
		return
	var radius := maxf(_cell_size * 0.035, 1.5)
	for y: int in _board.size.y:
		for x: int in _board.size.x:
			var cell := Vector2i(x, y)
			if _board.is_void(cell):
				continue
			var amount := _tile_amount(cell)
			if amount <= 0.0:
				continue
			var center := cell_to_local(cell)
			if _board.is_wall(cell) and _stone_drops.has(cell):
				_draw_dropping_stone(cell, _stone_drops[cell])
			elif _board.is_wall(cell):
				# Walls drop in from above and land in their cell.
				_draw_tile_arrival(cell, amount)
				_set_tile_transform(center, Vector2.ONE, 0.0, _tile_drop(amount))
				_draw_wall(cell)
			elif _board.get_mirrors().has(cell):
				# Mirrors drop in, flipping into place as they land.
				_draw_tile_arrival(cell, amount)
				_set_tile_transform(center, Vector2(_ease_back(amount), 1.0), 0.0, _tile_drop(amount))
				_draw_mirror(cell, _board.get_mirrors()[cell])
			elif _hole_tint(cell) != Color.TRANSPARENT:
				pass
			else:
				Stamp.draw_disc(self, center, radius * _ease_back(amount), GRID_DOT_COLOR)
			draw_set_transform(Vector2.ZERO)

	var pair := 0
	for black: Vector2i in _board.get_portals():
		var tint := HOLE_TINTS[pair % HOLE_TINTS.size()]
		var white: Vector2i = _board.get_portals()[black]
		# Holes swirl open.
		var amount := _tile_amount(black)
		if amount > 0.0:
			_draw_tile_arrival(black, amount)
			_set_tile_transform(cell_to_local(black), Vector2.ONE * _ease_back(amount), (1.0 - amount) * TAU, _tile_drop(amount))
			_draw_black_hole(black, tint)
		amount = _tile_amount(white)
		if amount > 0.0:
			_draw_tile_arrival(white, amount)
			_set_tile_transform(cell_to_local(white), Vector2.ONE * _ease_back(amount), -(1.0 - amount) * TAU, _tile_drop(amount))
			_draw_white_hole(white, tint)
		draw_set_transform(Vector2.ZERO)
		pair += 1


## How far a board piece at [param cell] has appeared (0..1): the reveal
## ripples out from the middle of the board.
func _tile_amount(cell: Vector2i) -> float:
	return clampf(_tile_progress(cell), 0.0, 1.0)


## The reveal for one cell before clamping: past 1 the piece has landed
## (1 .. 1 + TILE_FLASH is its landing flash).
func _tile_progress(cell: Vector2i) -> float:
	if _tile_reveal >= TILE_REVEAL_END:
		return TILE_REVEAL_END + 1.0
	var middle := Vector2(_board.size - Vector2i.ONE) * 0.5
	var spread := Vector2(cell).distance_to(middle) / maxf(middle.length(), 1.0)
	return _tile_reveal * (1.0 + TILES_SPREAD) - spread * TILES_SPREAD


## How far above its cell a falling tile still is.
func _tile_drop(amount: float) -> Vector2:
	var eased := 1.0 - pow(1.0 - amount, 3.0)
	return Vector2(0, -(1.0 - eased) * TILE_TRAVEL_CELLS * _cell_size)


## A rock's stone: falls into [param cell] (0..1), then dust puffs out (1..2).
func _draw_dropping_stone(cell: Vector2i, progress: float) -> void:
	var center := cell_to_local(cell)
	var fall := minf(progress, 1.0)
	_set_tile_transform(center, Vector2.ONE * lerpf(1.4, 1.0, fall), 0.0, Vector2(0, -(1.0 - fall) * _cell_size * 1.2))
	_draw_wall(cell)
	draw_set_transform(Vector2.ZERO)
	if progress > 1.0:
		var dust := progress - 1.0
		for puff: int in 6:
			var direction := Vector2.from_angle(TAU * puff / 6.0 + 0.3)
			Stamp.draw_disc(self, center + direction * _cell_size * (0.35 + 0.35 * dust), _cell_size * 0.1 * (1.0 - dust), Color(ArrowView.ROCK_COLOR, 0.5 * (1.0 - dust)))


## A golden trail above a falling tile, then a gold flash where it lands.
func _draw_tile_arrival(cell: Vector2i, amount: float) -> void:
	draw_set_transform(Vector2.ZERO)
	var center := cell_to_local(cell)
	if amount < 1.0:
		var head := center + _tile_drop(amount)
		var tail := head - Vector2(0, _cell_size * (0.4 + 1.2 * (1.0 - amount)))
		draw_line(tail, head, Color(Palette.GOLD, 0.35 * (1.0 - amount)), _cell_size * 0.12, true)
		draw_line(tail.lerp(head, 0.5), head, Color(Palette.GOLD_LIGHT, 0.6 * (1.0 - amount)), _cell_size * 0.04, true)
		return
	var flash := 1.0 - (_tile_progress(cell) - 1.0) / TILE_FLASH
	if flash > 0.0 and flash <= 1.0:
		Stamp.draw_disc(self, center, _cell_size * (0.5 + 0.25 * (1.0 - flash)), Color(Palette.GOLD, 0.3 * flash))
		draw_arc(center, _cell_size * (0.35 + 0.35 * (1.0 - flash)), 0.0, TAU, 32, Color(Palette.GOLD_LIGHT, 0.8 * flash), maxf(_cell_size * 0.04 * flash, 1.0), true)


## Scales (and turns) what is drawn next around [param pivot], moved by
## [param shift].
func _set_tile_transform(pivot: Vector2, scale_by: Vector2, turn: float, shift: Vector2 = Vector2.ZERO) -> void:
	draw_set_transform(pivot - (pivot * scale_by).rotated(turn) + shift, turn, scale_by)


static func _ease_back(t: float) -> float:
	var c := 1.70158
	return 1.0 + (c + 1.0) * pow(t - 1.0, 3.0) + c * pow(t - 1.0, 2.0)


## Tint of the black/white hole at [param cell], or transparent if none.
func _hole_tint(cell: Vector2i) -> Color:
	var pair := 0
	for black: Vector2i in _board.get_portals():
		if black == cell or _board.get_portals()[black] == cell:
			return HOLE_TINTS[pair % HOLE_TINTS.size()]
		pair += 1
	return Color.TRANSPARENT


## A polished steel bar set corner to corner.
func _draw_mirror(cell: Vector2i, kind: int) -> void:
	var center := cell_to_local(cell)
	var reach := _cell_size * 0.34
	var a := center + (Vector2(-reach, reach) if kind == PathTracer.MIRROR_SLASH else Vector2(-reach, -reach))
	var b := center + (Vector2(reach, -reach) if kind == PathTracer.MIRROR_SLASH else Vector2(reach, reach))
	draw_line(a, b, MIRROR_DARK, maxf(_cell_size * 0.13, 3.0), true)
	draw_line(a, b, Color(MIRROR_LIGHT, 0.9), maxf(_cell_size * 0.05, 1.5), true)
	Stamp.draw_disc(self, a, _cell_size * 0.065, MIRROR_DARK)
	Stamp.draw_disc(self, b, _cell_size * 0.065, MIRROR_DARK)


## A dark core inside soft glowing rings, with a swirl.
func _draw_black_hole(cell: Vector2i, tint: Color) -> void:
	var center := cell_to_local(cell)
	var radius := _cell_size * 0.36
	for ring: int in 4:
		var t := float(ring) / 3.0
		Stamp.draw_disc(self, center, radius * (1.25 - 0.12 * ring), Color(tint, 0.06 + 0.06 * t))
	Stamp.draw_disc(self, center, radius * 0.78, HOLE_CORE)
	draw_arc(center, radius * 0.8, 0.0, TAU, 40, Color(tint, 0.9), maxf(_cell_size * 0.035, 1.5), true)
	for arm: int in 3:
		var start := arm * TAU / 3.0
		draw_arc(center, radius * 0.55, start, start + 1.6, 16, Color(tint, 0.45), maxf(_cell_size * 0.025, 1.0), true)


## A bright ring where swallowed arrows come back out.
func _draw_white_hole(cell: Vector2i, tint: Color) -> void:
	var center := cell_to_local(cell)
	var radius := _cell_size * 0.3
	Stamp.draw_disc(self, center, radius * 1.3, Color(tint, 0.12))
	draw_arc(center, radius, 0.0, TAU, 40, Color(Color.WHITE, 0.95), maxf(_cell_size * 0.045, 2.0), true)
	draw_arc(center, radius * 0.62, 0.0, TAU, 32, Color(tint, 0.85), maxf(_cell_size * 0.03, 1.5), true)
	Stamp.draw_disc(self, center, radius * 0.22, Color(Color.WHITE, 0.9))


func _draw_wall(cell: Vector2i) -> void:
	if _wall_style == null:
		_wall_style = StyleBoxFlat.new()
		_wall_style.bg_color = WALL_FILL
		_wall_style.border_color = WALL_EDGE
		_wall_style.anti_aliasing = true
	var inset := _cell_size * 0.08
	var rect := Rect2(cell_to_local(cell) - Vector2.ONE * (_cell_size * 0.5 - inset), Vector2.ONE * (_cell_size - inset * 2.0))
	_wall_style.set_corner_radius_all(int(_cell_size * 0.16))
	_wall_style.set_border_width_all(maxi(int(_cell_size * 0.025), 1))
	draw_style_box(_wall_style, rect)
	var width := maxf(_cell_size * 0.025, 1.0)
	var a := rect.position + rect.size * Vector2(0.28, 0.72)
	var b := rect.position + rect.size * Vector2(0.72, 0.28)
	var shift := rect.size * Vector2(0.18, 0.18)
	draw_line(a, b, WALL_HATCH, width, true)
	draw_line(a + shift, b + shift, WALL_HATCH, width, true)


func _update_layout() -> void:
	if _board == null or _board.size.x <= 0 or _board.size.y <= 0:
		_cell_size = 0.0
		_chain_layer.clear()
		queue_redraw()
		return
	var grid := Vector2(_board.size)
	_cell_size = floorf(minf(size.x / grid.x, size.y / grid.y))
	_origin = ((size - grid * _cell_size) * 0.5).floor()
	_chain_layer.cell_size = _cell_size
	for id: int in _arrow_views:
		var view := _arrow_views[id]
		view.cell_size = _cell_size
		view.position = cell_to_local(_board.get_arrow(id).cell)
	_refresh_chains()
	queue_redraw()


## Syncs lock badges, key rings and chains with the board after it changes.
## With [param animate_unlocks], arrows that just became free play their
## unlock animation instead of snapping.
func _refresh_dependencies(animate_unlocks: bool) -> void:
	if _board == null:
		_chain_layer.clear()
		return
	var key_ids: Dictionary[int, bool] = {}
	for arrow: Arrow in _board.get_arrows():
		if not _links_visible(arrow.id):
			continue
		for required: Arrow in _board.get_pending_requirements(arrow.id):
			key_ids[required.id] = true
	var lock_directions: Dictionary[int, Vector2] = {}
	var key_directions: Dictionary[int, Vector2] = {}
	for arrow: Arrow in _board.get_arrows():
		for required: Arrow in _board.get_pending_requirements(arrow.id):
			var toward_key := Vector2(required.cell - arrow.cell).normalized()
			lock_directions[arrow.id] = lock_directions.get(arrow.id, Vector2.ZERO) + toward_key
			key_directions[required.id] = key_directions.get(required.id, Vector2.ZERO) - toward_key
	for id: int in _arrow_views:
		var view := _arrow_views[id]
		var pending_count := _board.get_pending_requirements(id).size()
		view.lock_count = pending_count
		view.is_key = key_ids.has(id)
		if lock_directions.has(id):
			view.lock_badge_direction = lock_directions[id]
		if key_directions.has(id):
			view.key_badge_direction = key_directions[id]
		if pending_count > 0:
			view.is_locked = true
		elif view.is_locked and animate_unlocks and not view.is_unlocking():
			view.play_unlock(UNLOCK_DELAY_SECONDS)
		elif not view.is_unlocking():
			view.is_locked = false
	# A red arrow turns back to normal as soon as it can leave.
	for id: int in _marked_wrong.keys():
		if _board.get_arrow(id) == null or _board.can_exit(id):
			_marked_wrong.erase(id)
			var marked_view: ArrowView = _arrow_views.get(id)
			if marked_view != null:
				marked_view.is_marked_wrong = false
	_refresh_chains()


## Local positions for an exit path; the last point lies past the edge.
func _waypoint_positions(waypoints: Array[Dictionary]) -> Array[Dictionary]:
	var points: Array[Dictionary] = []
	for point: Dictionary in waypoints:
		var position_local := cell_to_local(point["cell"])
		if point["kind"] == PathTracer.EDGE:
			position_local += Vector2(Arrow.direction_to_vector(point["dir"])) * EXIT_OVERSHOOT_CELLS * _cell_size
		points.append({"pos": position_local, "kind": point["kind"], "dir": point["dir"]})
	return points


func _mark_wrong(id: int) -> void:
	_marked_wrong[id] = true
	var view: ArrowView = _arrow_views.get(id)
	if view != null:
		view.is_marked_wrong = true


func is_marked_wrong(id: int) -> bool:
	return _marked_wrong.has(id)


## Set around a refresh: how chains that appear / go should look.
var _forge_new_chains: bool = false
var _fade_removed_chains: bool = false


func _refresh_chains() -> void:
	var segments: Array[PackedVector2Array] = []
	if _board != null and _cell_size > 0.0:
		for arrow: Arrow in _board.get_arrows():
			if not _links_visible(arrow.id):
				continue
			for required: Arrow in _board.get_pending_requirements(arrow.id):
				segments.append(PackedVector2Array([cell_to_local(arrow.cell), cell_to_local(required.cell)]))
	_chain_layer.set_segments(segments, _forge_new_chains, _fade_removed_chains)


## Pairs are numbered by their lower arrow id (it picks the jewel colour).
func _twin_pair_index(arrow: Arrow) -> int:
	if arrow.twin < 0:
		return -1
	var firsts: Array[int] = []
	for other: Arrow in _board.get_arrows():
		if other.twin >= 0:
			firsts.append(mini(other.id, other.twin))
	var unique: Array[int] = []
	for id: int in firsts:
		if not unique.has(id):
			unique.append(id)
	unique.sort()
	return unique.find(mini(arrow.id, arrow.twin))


## Both twins of every pair shimmer at the same moment.
func _shimmer_twins() -> void:
	if _intro_playing:
		return
	for id: int in _arrow_views:
		if _arrow_views[id].twin_pair >= 0:
			_arrow_views[id].play_shimmer()


## A rock arrow left: its stone drops into the square in front, lands with
## a thud and a puff of dust, and stays there as a block.
func _drop_stones(stones: Array[Vector2i]) -> void:
	if stones.is_empty():
		return
	for stone: Vector2i in stones:
		_stone_drops[stone] = 0.0
		var tween := create_tween()
		tween.tween_method(func(t: float) -> void:
			_stone_drops[stone] = t
			queue_redraw(), 0.0, 1.0, STONE_DROP_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_method(func(t: float) -> void:
			_stone_drops[stone] = 1.0 + t
			queue_redraw(), 0.0, 1.0, 0.3)
		tween.tween_callback(func() -> void:
			_stone_drops.erase(stone)
			queue_redraw())
	stones_dropped.emit(stones.size())
	queue_redraw()


## Spinners turn and ice counts down after arrows leave.
func _sync_specials() -> void:
	var turned := false
	for id: int in _arrow_views:
		var arrow := _board.get_arrow(id)
		if arrow == null:
			continue
		var view := _arrow_views[id]
		if arrow.spinner and view.direction != arrow.direction:
			view.turn_to(arrow.direction)
			turned = true
		var thaw := _board.thaw_remaining(id)
		if view.thaw_left > 0 and thaw == 0:
			ice_thawed.emit(arrow)
		view.thaw_left = thaw
	if turned:
		spinners_turned.emit()


func _links_visible(lock_id: int) -> bool:
	return not hide_links or _revealed_locks.has(lock_id)


func is_links_revealed(lock_id: int) -> bool:
	return _revealed_locks.has(lock_id)


## Hidden-links twist: shows this lock's chains and keys briefly.
func _reveal_links(lock_id: int) -> void:
	_revealed_locks[lock_id] = true
	_forge_new_chains = true
	_refresh_dependencies(false)
	_forge_new_chains = false
	get_tree().create_timer(REVEAL_SECONDS).timeout.connect(func() -> void:
		if not is_instance_valid(self) or _board == null:
			return
		_revealed_locks.erase(lock_id)
		_fade_removed_chains = true
		_refresh_dependencies(false)
		_fade_removed_chains = false)


## The master arrow leaves and every other arrow escapes with it: a gold
## ripple spreads from its cell and the rest launch nearest-first.
func _release_master(master: Arrow) -> void:
	var master_point := cell_to_local(master.cell)
	var others: Array[Arrow] = []
	for other: Arrow in _board.get_arrows():
		if other.id != master.id:
			others.append(other)
	var distances: Dictionary[int, float] = {}
	for other: Arrow in others:
		distances[other.id] = _board.get_exit_path(other.id).size() + EXIT_OVERSHOOT_CELLS
	var master_distance := _board.get_exit_path(master.id).size() + EXIT_OVERSHOOT_CELLS
	if not _board.try_exit(master.id):
		return
	var ripple := MasterRippleEffect.new()
	ripple.position = master_point
	ripple.max_radius = maxf(size.x, size.y)
	ripple.line_width = maxf(_cell_size * 0.06, 2.0)
	ripple.z_index = 3
	add_child(ripple)
	var master_view: ArrowView = _arrow_views.get(master.id)
	if master_view != null:
		master_view.play_exit(master_distance)
	for other: Arrow in others:
		var view: ArrowView = _arrow_views.get(other.id)
		if view != null:
			var delay := Vector2(other.cell - master.cell).length() * CASCADE_STEP_SECONDS
			view.play_exit(distances[other.id], delay)
	_arrow_views.clear()
	_refresh_dependencies(false)
	master_released.emit(master)
	arrow_exited.emit(master)
	board_cleared.emit()


func _arrows_waiting_for(key: Arrow) -> Array[Arrow]:
	var waiting: Array[Arrow] = []
	for other: Arrow in _board.get_arrows():
		if _board.get_pending_requirements(other.id).has(key):
			waiting.append(other)
	return waiting


func _spawn_chain_break(lock_arrow: Arrow, key_arrow: Arrow) -> void:
	var effect := ChainBreakEffect.new()
	effect.z_index = 1
	effect.metal = arrow_chain
	effect.setup(cell_to_local(lock_arrow.cell), cell_to_local(key_arrow.cell), _cell_size)
	add_child(effect)
	chain_broken.emit(lock_arrow, key_arrow)


## Bumps the tapped arrow and flashes the arrows responsible.
func _play_rejected(arrow: Arrow, causes: Array[Arrow]) -> void:
	var view: ArrowView = _arrow_views.get(arrow.id)
	if view != null:
		view.play_blocked()
	for cause: Arrow in causes:
		var cause_view: ArrowView = _arrow_views.get(cause.id)
		if cause_view != null:
			cause_view.flash()


func _on_intro_done() -> void:
	_intro_playing = false
	intro_finished.emit()


func _stop_intro() -> void:
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	_intro_playing = false
	_intro_pending = false
	_chain_layer.modulate.a = 1.0
	_chain_layer.finish_forge()
	_tile_reveal = TILE_REVEAL_END
	for view: ArrowView in _arrow_views.values():
		view.finish_arrival()
		view.finish_special_intro()
		view.badge_alpha = 1.0


## One settled, free arrow plays its theme's living animation; then the next
## one is picked a moment later. Only one arrow animates at a time.
func _play_idle_arrow() -> void:
	if not idle_animations or _board == null or not is_visible_in_tree():
		return
	_schedule_idle()
	if input_locked:
		return
	var ready: Array[ArrowView] = []
	for view: ArrowView in _arrow_views.values():
		if view.is_idling():
			return
		if view.can_idle():
			ready.append(view)
	if not ready.is_empty():
		ready[_idle_rng.randi_range(0, ready.size() - 1)].play_idle()


func _schedule_idle() -> void:
	if idle_animations and is_inside_tree():
		_idle_timer.start(_idle_rng.randf_range(IDLE_EVERY.x, IDLE_EVERY.y))
