class_name LevelData
extends Resource
## One level, hand-made or generated. The layout is a text grid so levels
## are easy to write and review:
##   ^ v < >  an arrow pointing up / down / left / right
##   #        a wall (blocks every path, never moves)
##   / \      a mirror (turns a passing arrow 90 degrees)
##   .        an empty cell
##   _        not part of the board (a shaped board's empty space)
## Black holes are listed in [member portals] (their cells are "." in the
## layout): black hole (x, y) -> white hole (z, w).
## Special arrows are listed by cell: [member winds], [member frozen]
## (x, y, clock), [member twins] (x, y, z, w), [member bombs] (x, y,
## seconds), [member heavies] (x, y, z, w), [member ghosts],
## [member magnets], [member electrics] and Burning Arrows
## ([member fires], [member fire_links] and the fire_* settings). A wind
## arrow's layout symbol is the way it points at the start.
## Spaces between characters are ignored; each line is one row.

const SYMBOLS: Dictionary[String, Arrow.Direction] = {
	"^": Arrow.Direction.UP,
	"v": Arrow.Direction.DOWN,
	"<": Arrow.Direction.LEFT,
	">": Arrow.Direction.RIGHT,
}
const EMPTY_SYMBOL := "."
const VOID_SYMBOL := "_"
const WALL_SYMBOL := "#"
const MIRROR_SYMBOLS: Dictionary[String, int] = {
	"/": PathTracer.MIRROR_SLASH,
	"\\": PathTracer.MIRROR_BACKSLASH,
}
const NO_CELL := Vector2i(-1, -1)

## Challenge twists (Phase 2 design: Vault challenges).
const TWIST_DOUBLE_LOCKS := "double_locks"
const TWIST_WALLS := "walls"
const TWIST_LONG_CHAINS := "long_chains"
const TWIST_HIDDEN_LINKS := "hidden_links"
const TWIST_BLACK_HOLES := "black_holes"
const TWIST_MIRRORS := "mirrors"
## Wind arrows: turn to face the way each leaving arrow flew.
const TWIST_WIND := "wind"
## Time Freeze: frozen for a number of moves (a clock counting down).
const TWIST_TIME_FREEZE := "time_freeze"
## Ghost arrows: solid and faded on alternate moves.
const TWIST_GHOST := "ghost"
## Magnetic arrows: pull the arrow behind them into their square.
const TWIST_MAGNETIC := "magnetic"
## Electric arrows: break every chain their path crosses.
const TWIST_ELECTRIC := "electric"
const TWIST_TWINS := "twins"
## INSANE levels only: rock arrows.
const TWIST_ROCKS := "rocks"
## Bomb arrows: free them before their countdown ends.
const TWIST_BOMBS := "bombs"
## Heavy arrows: held up by support arrows until those have left.
const TWIST_HEAVY := "heavy"
## Burning arrows: stop the fire before it spreads across the board.
const TWIST_BURNING := "burning"
## Twists that add special arrows (placed after the board is built).
const SPECIAL_ARROW_TWISTS: Array[String] = [TWIST_WIND, TWIST_TIME_FREEZE, TWIST_TWINS, TWIST_ROCKS, TWIST_BOMBS, TWIST_HEAVY, TWIST_BURNING, TWIST_GHOST, TWIST_MAGNETIC, TWIST_ELECTRIC]
const TWIST_NAMES: Dictionary[String, String] = {
	TWIST_WIND: "Wind arrows",
	TWIST_TIME_FREEZE: "Time Freeze",
	TWIST_GHOST: "Ghost arrows",
	TWIST_MAGNETIC: "Magnetic arrows",
	TWIST_ELECTRIC: "Electric arrows",
	TWIST_TWINS: "Twin arrows",
	TWIST_ROCKS: "Rock arrows",
	TWIST_BOMBS: "Bomb arrows",
	TWIST_HEAVY: "Heavy arrows",
	TWIST_BURNING: "Burning arrows",
	TWIST_BLACK_HOLES: "Black holes",
	TWIST_MIRRORS: "Mirrors",
	TWIST_DOUBLE_LOCKS: "Double locks",
	TWIST_WALLS: "Walls",
	TWIST_LONG_CHAINS: "Long chains",
	TWIST_HIDDEN_LINKS: "Hidden links",
}
const TWIST_DESCRIPTIONS: Dictionary[String, String] = {
	TWIST_WIND: "They turn to face the way each arrow flies out.",
	TWIST_TIME_FREEZE: "Every move ticks its clock down. At 0 the ice cracks.",
	TWIST_GHOST: "Solid, then faded, every move. Arrows fly through it when faded.",
	TWIST_MAGNETIC: "As it leaves, it pulls the arrow behind it into its square.",
	TWIST_ELECTRIC: "It flies through chains and breaks every chain it crosses.",
	TWIST_TWINS: "They leave together, so both ways must be clear.",
	TWIST_ROCKS: "Its stone blocks the square in front. Free arrows that need it first.",
	TWIST_BOMBS: "Free it before the countdown ends. Clear its way first.",
	TWIST_HEAVY: "Its braces hold it. Free the arrows they lead to first.",
	TWIST_BURNING: "Fire spreads along its sparks. Free burning arrows before too many catch.",
	TWIST_BLACK_HOLES: "In through the black hole, out through the white one.",
	TWIST_MIRRORS: "They turn a passing arrow sideways.",
	TWIST_DOUBLE_LOCKS: "Two chains, two keys. Free both to open the lock.",
	TWIST_WALLS: "No arrow can pass through one.",
	TWIST_LONG_CHAINS: "Free the arrows one by one, in order.",
	TWIST_HIDDEN_LINKS: "Tap a lock to see its chain. It costs a move.",
}

## Optional display name; generated levels leave it empty.
@export var title: String = ""
## First-time guidance: one short line shown above the board (optional).
@export var tip: String = ""
## How many moves the pointing hand guides on this level (0 = no hand).
@export var guided_moves: int = 0
@export_multiline var layout: String = ""
## Each entry is (x, y, z, w): the arrow at (x, y) waits for the arrow at (z, w).
@export var dependencies: Array[Vector4i] = []
## Black hole (x, y) -> white hole (z, w) pairs.
@export var portals: Array[Vector4i] = []
## Cells of wind arrows.
@export var winds: Array[Vector2i] = []
## Time Freeze arrows: (x, y, moves on the clock).
@export var frozen: Array[Vector3i] = []
## Cells of ghost, magnetic and electric arrows.
@export var ghosts: Array[Vector2i] = []
@export var magnets: Array[Vector2i] = []
@export var electrics: Array[Vector2i] = []
## Twin pairs: (x, y) and (z, w) leave together.
@export var twins: Array[Vector4i] = []
## Cells of rock arrows.
@export var rocks: Array[Vector2i] = []
## Bomb arrows: (x, y, seconds on the fuse). The countdown is set per level.
@export var bombs: Array[Vector3i] = []
## Heavy arrows' supports: (x, y, z, w) the heavy arrow at (x, y) is held up
## by the arrow at (z, w). One entry per support.
@export var heavies: Array[Vector4i] = []
## Burning Arrows: cells of the arrows on fire at the start.
@export var fires: Array[Vector2i] = []
## Fire links: (x, y, z, w) fire from the arrow at (x, y) can spread to the
## arrow at (z, w). Fire spreads along these links only, each burning arrow
## lighting its links in the order listed here.
@export var fire_links: Array[Vector4i] = []
## Seconds a burning arrow takes to light its next link (0: the default,
## FireRules.DEFAULT_DELAY).
@export var fire_delay: float = 0.0
## Most arrows allowed to burn at once; one more fails the level (0: by the
## board's size, FireRules.limit_for).
@export var fire_limit: int = 0
## How many links away from a starting fire it may reach (0: no limit).
@export var fire_depth: int = 0
## Seconds burning before a fire grows from Ignition to Burning (x) and to
## Critical (y). Zero: FireRules.DEFAULT_STAGES.
@export var fire_stages: Vector2 = Vector2.ZERO
## Off: the fires burn (and still count) but never spread.
@export var fire_spreads: bool = true
## Cell of the master arrow (releasing it clears the level), or NO_CELL.
@export var master_cell: Vector2i = NO_CELL
## Vault challenge level (harder, with twists).
@export var is_challenge: bool = false
## Twists used by this level (TWIST_* names).
@export var twists: PackedStringArray = PackedStringArray()
## The twist this level introduces for the first time, or "".
@export var new_twist: String = ""
## Name of the board's shape ("" for a plain rectangle).
@export var shape_name: String = ""
## The first level that merges two twists (shows the twist pop-up).
@export var is_first_merge: bool = false
## The first master-arrow level (shows the master pop-up).
@export var is_first_master: bool = false
## An EXTREME level (much harder than the levels around it).
@export var is_extreme: bool = false


func has_twist(twist: String) -> bool:
	return twists.has(twist)


static func symbol_for(direction: Arrow.Direction) -> String:
	return SYMBOLS.find_key(direction)


## Builds a fresh board, or returns null and appends readable messages to
## [param errors] if the level data is invalid.
func build_board(errors: PackedStringArray = PackedStringArray()) -> BoardState:
	var error_count_before := errors.size()
	var rows := _parse_rows(errors)
	if errors.size() > error_count_before:
		return null

	var board := BoardState.new(Vector2i(rows[0].length(), rows.size()))
	for y: int in rows.size():
		for x: int in rows[y].length():
			var symbol := rows[y][x]
			if SYMBOLS.has(symbol):
				board.add_arrow(Vector2i(x, y), SYMBOLS[symbol])
			elif symbol == WALL_SYMBOL:
				board.add_wall(Vector2i(x, y))
			elif MIRROR_SYMBOLS.has(symbol):
				board.add_mirror(Vector2i(x, y), MIRROR_SYMBOLS[symbol])
			elif symbol == VOID_SYMBOL:
				board.add_void(Vector2i(x, y))

	for portal: Vector4i in portals:
		if not board.add_portal(Vector2i(portal.x, portal.y), Vector2i(portal.z, portal.w)):
			errors.append("%s: black hole %s is outside the board or on a busy cell" % [_describe(), portal])

	for link: Vector4i in dependencies:
		var dependent_cell := Vector2i(link.x, link.y)
		var required_cell := Vector2i(link.z, link.w)
		var dependent := board.get_arrow_at(dependent_cell)
		var required := board.get_arrow_at(required_cell)
		if dependent == null or required == null:
			var empty_cell := dependent_cell if dependent == null else required_cell
			errors.append("%s: dependency %s refers to empty cell %s" % [_describe(), link, empty_cell])
		elif not board.add_dependency(dependent.id, required.id):
			errors.append("%s: dependency %s is a duplicate, self-link or cycle" % [_describe(), link])

	for cell: Vector2i in winds:
		var wind := board.get_arrow_at(cell)
		if wind == null or not board.set_wind(wind.id):
			errors.append("%s: wind arrow at %s is not a plain arrow" % [_describe(), cell])
	for cell: Vector2i in ghosts:
		var ghost := board.get_arrow_at(cell)
		if ghost == null or not board.set_ghost(ghost.id):
			errors.append("%s: ghost arrow at %s is invalid" % [_describe(), cell])
	for cell: Vector2i in magnets:
		var magnet := board.get_arrow_at(cell)
		if magnet == null or not board.set_magnet(magnet.id):
			errors.append("%s: magnetic arrow at %s is invalid" % [_describe(), cell])
	for cell: Vector2i in electrics:
		var electric := board.get_arrow_at(cell)
		if electric == null or not board.set_electric(electric.id):
			errors.append("%s: electric arrow at %s is invalid" % [_describe(), cell])
	for entry: Vector3i in frozen:
		var cold := board.get_arrow_at(Vector2i(entry.x, entry.y))
		if cold == null or not board.set_frozen(cold.id, entry.z):
			errors.append("%s: frozen arrow %s is invalid" % [_describe(), entry])
	for pair: Vector4i in twins:
		var first := board.get_arrow_at(Vector2i(pair.x, pair.y))
		var second := board.get_arrow_at(Vector2i(pair.z, pair.w))
		if first == null or second == null or not board.set_twins(first.id, second.id):
			errors.append("%s: twins %s are invalid" % [_describe(), pair])

	for cell: Vector2i in rocks:
		var heavy := board.get_arrow_at(cell)
		if heavy == null or not board.set_rock(heavy.id):
			errors.append("%s: rock arrow at %s is invalid" % [_describe(), cell])

	for entry: Vector3i in bombs:
		var armed := board.get_arrow_at(Vector2i(entry.x, entry.y))
		if armed == null or not board.set_bomb(armed.id, entry.z):
			errors.append("%s: bomb arrow %s is invalid" % [_describe(), entry])

	for link: Vector4i in heavies:
		var heavy := board.get_arrow_at(Vector2i(link.x, link.y))
		var support := board.get_arrow_at(Vector2i(link.z, link.w))
		if heavy == null or support == null or not board.add_support(heavy.id, support.id):
			errors.append("%s: heavy arrow support %s is invalid" % [_describe(), link])

	_build_fire(board, errors)

	board.chains_block = not has_twist(TWIST_HIDDEN_LINKS)
	if master_cell != NO_CELL:
		var master := board.get_arrow_at(master_cell)
		if master == null:
			errors.append("%s: master arrow cell %s is empty" % [_describe(), master_cell])
		else:
			board.set_master(master.id)

	if errors.size() > error_count_before:
		return null
	if board.arrow_count() == 0:
		errors.append("%s: layout has no arrows" % _describe())
		return null
	return board


## Burning Arrows: the starting fires, their links and the settings.
func _build_fire(board: BoardState, errors: PackedStringArray) -> void:
	for cell: Vector2i in fires:
		var lit := board.get_arrow_at(cell)
		if lit == null or not board.set_burning(lit.id):
			errors.append("%s: burning arrow at %s is invalid" % [_describe(), cell])
	for link: Vector4i in fire_links:
		var from := board.get_arrow_at(Vector2i(link.x, link.y))
		var to := board.get_arrow_at(Vector2i(link.z, link.w))
		if from == null or to == null or not board.add_fire_link(from.id, to.id):
			errors.append("%s: fire link %s is invalid" % [_describe(), link])
	if fires.is_empty() and fire_links.is_empty():
		return
	if fires.is_empty():
		errors.append("%s: fire links but no burning arrow" % _describe())
	var rules := board.fire_rules if board.fire_rules != null else FireRules.new()
	board.fire_rules = rules
	if fire_delay > 0.0:
		rules.delay = fire_delay
	elif fire_delay < 0.0:
		errors.append("%s: fire delay %s is negative" % [_describe(), fire_delay])
	rules.limit = fire_limit
	rules.max_depth = maxi(fire_depth, 0)
	if fire_stages != Vector2.ZERO:
		rules.stages = fire_stages
	rules.spreads = fire_spreads
	if fire_limit < 0 or (fire_limit > 0 and fire_limit < fires.size()):
		errors.append("%s: fire limit %d is below the %d starting fires" % [_describe(), fire_limit, fires.size()])


func _parse_rows(errors: PackedStringArray) -> PackedStringArray:
	var rows := PackedStringArray()
	for line: String in layout.split("\n"):
		var row := line.replace(" ", "").replace("\t", "").strip_edges()
		if not row.is_empty():
			rows.append(row)
	if rows.is_empty():
		errors.append("%s: layout is empty" % _describe())
		return rows
	var width := rows[0].length()
	for y: int in rows.size():
		if rows[y].length() != width:
			errors.append("%s: row %d has %d cells, expected %d" % [_describe(), y, rows[y].length(), width])
		for x: int in rows[y].length():
			var symbol := rows[y][x]
			if symbol != EMPTY_SYMBOL and symbol != WALL_SYMBOL and symbol != VOID_SYMBOL and not SYMBOLS.has(symbol) and not MIRROR_SYMBOLS.has(symbol):
				errors.append("%s: unknown symbol '%s' at (%d, %d)" % [_describe(), symbol, x, y])
	return rows


func _describe() -> String:
	if not resource_path.is_empty():
		return "Level '%s'" % resource_path
	if not title.is_empty():
		return "Level '%s'" % title
	return "Generated level"
