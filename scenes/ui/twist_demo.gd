class_name TwistDemo
extends PanelContainer
## A tiny live board that plays one twist by itself, over and over, so the
## rule is seen rather than read (the New twist pop-up). Takes no touches.

const MASTER := "master"
const START_DELAY := 1.0
const TAP_EVERY := 1.15
const END_PAUSE := 0.3
const FADE_SECONDS := 0.25
## The arrows each demo taps, in order (by cell).
const TAPS: Dictionary[String, Array] = {
	LevelData.TWIST_DOUBLE_LOCKS: [Vector2i(0, 0), Vector2i(2, 0), Vector2i(1, 2)],
	LevelData.TWIST_WALLS: [Vector2i(0, 1), Vector2i(1, 0), Vector2i(2, 1)],
	LevelData.TWIST_LONG_CHAINS: [Vector2i(0, 0), Vector2i(2, 0), Vector2i(2, 2), Vector2i(0, 2)],
	# The first tap on the lock only shows its chain.
	LevelData.TWIST_HIDDEN_LINKS: [Vector2i(2, 2), Vector2i(0, 0), Vector2i(2, 2)],
	LevelData.TWIST_BLACK_HOLES: [Vector2i(0, 0)],
	LevelData.TWIST_MIRRORS: [Vector2i(0, 1)],
	LevelData.TWIST_SPINNERS: [Vector2i(2, 0), Vector2i(2, 2), Vector2i(1, 1)],
	LevelData.TWIST_FROZEN: [Vector2i(0, 0), Vector2i(0, 2), Vector2i(1, 1)],
	LevelData.TWIST_TWINS: [Vector2i(2, 2), Vector2i(0, 1)],
	LevelData.TWIST_ROCKS: [Vector2i(1, 2), Vector2i(0, 1)],
	MASTER: [Vector2i(1, 1)],
}

var twist: String = ""
var _board := BoardView.new()
var _tween: Tween


func _init(p_twist: String = "", theme_of_arrows: Dictionary = ArrowTheme.THEMES[0]) -> void:
	twist = p_twist
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.clip_contents = true
	_board.idle_animations = false
	_board.apply_theme(theme_of_arrows)
	_board.hide_links = twist == LevelData.TWIST_HIDDEN_LINKS
	add_child(_board)


func _ready() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.BACKGROUND
	box.border_color = Palette.GOLD
	box.set_border_width_all(5)
	box.set_corner_radius_all(34)
	box.set_content_margin_all(12)
	add_theme_stylebox_override("panel", box)


func play() -> void:
	stop()
	_board.modulate.a = 1.0
	_board.set_board(board_for(twist))
	_tween = create_tween()
	_tween.tween_interval(START_DELAY)
	for cell: Vector2i in TAPS[twist]:
		_tween.tween_callback(func() -> void: _board.tap_at(_board.cell_to_local(cell)))
		_tween.tween_interval(TAP_EVERY)
	_tween.tween_interval(END_PAUSE)
	_tween.tween_property(_board, "modulate:a", 0.0, FADE_SECONDS)
	_tween.tween_callback(play)


func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func is_playing() -> bool:
	return _tween != null and _tween.is_valid()


static func board_for(which: String) -> BoardState:
	var board := BoardState.new(Vector2i(3, 3))
	const UP := Arrow.Direction.UP
	const DOWN := Arrow.Direction.DOWN
	const LEFT := Arrow.Direction.LEFT
	const RIGHT := Arrow.Direction.RIGHT
	match which:
		LevelData.TWIST_DOUBLE_LOCKS:
			var lock := board.add_arrow(Vector2i(1, 2), DOWN)
			board.add_dependency(lock, board.add_arrow(Vector2i(0, 0), UP))
			board.add_dependency(lock, board.add_arrow(Vector2i(2, 0), UP))
		LevelData.TWIST_WALLS:
			board.add_wall(Vector2i(1, 1))
			board.add_arrow(Vector2i(0, 1), DOWN)
			board.add_arrow(Vector2i(1, 0), LEFT)
			board.add_arrow(Vector2i(2, 1), UP)
		LevelData.TWIST_LONG_CHAINS:
			var last := board.add_arrow(Vector2i(0, 0), UP)
			for link: Array in [[Vector2i(2, 0), RIGHT], [Vector2i(2, 2), DOWN], [Vector2i(0, 2), LEFT]]:
				var next := board.add_arrow(link[0], link[1])
				board.add_dependency(next, last)
				last = next
		LevelData.TWIST_HIDDEN_LINKS:
			board.chains_block = false
			var key := board.add_arrow(Vector2i(0, 0), UP)
			board.add_dependency(board.add_arrow(Vector2i(2, 2), DOWN), key)
		LevelData.TWIST_BLACK_HOLES:
			board.add_arrow(Vector2i(0, 0), RIGHT)
			board.add_portal(Vector2i(2, 0), Vector2i(0, 2))
		LevelData.TWIST_MIRRORS:
			board.add_arrow(Vector2i(0, 1), RIGHT)
			board.add_mirror(Vector2i(2, 1), PathTracer.MIRROR_SLASH)
		LevelData.TWIST_SPINNERS:
			board.set_spinner(board.add_arrow(Vector2i(1, 1), UP))
			board.add_arrow(Vector2i(2, 0), RIGHT)
			board.add_arrow(Vector2i(2, 2), RIGHT)
			board.add_wall(Vector2i(1, 0))
		LevelData.TWIST_FROZEN:
			board.set_frozen(board.add_arrow(Vector2i(1, 1), DOWN), 2)
			board.add_arrow(Vector2i(0, 0), RIGHT)
			board.add_arrow(Vector2i(0, 2), RIGHT)
		LevelData.TWIST_TWINS:
			board.set_twins(board.add_arrow(Vector2i(0, 1), UP), board.add_arrow(Vector2i(2, 1), DOWN))
			board.add_arrow(Vector2i(2, 2), RIGHT)
		LevelData.TWIST_ROCKS:
			board.set_rock(board.add_arrow(Vector2i(0, 1), RIGHT))
			board.add_arrow(Vector2i(1, 2), UP)
		MASTER:
			board.set_master(board.add_arrow(Vector2i(1, 1), UP))
			for corner: Array in [[Vector2i(0, 0), RIGHT], [Vector2i(2, 0), DOWN], [Vector2i(2, 2), LEFT], [Vector2i(0, 2), UP]]:
				board.add_arrow(corner[0], corner[1])
	return board
