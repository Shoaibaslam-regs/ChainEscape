class_name DailyScreen
extends Control
## The Daily challenge hub: the day streak with the last seven days on a
## chain, today's board in the player's own theme with their result, Play and
## a countdown to tomorrow's puzzle.

signal back_requested
signal play_requested

const STAR_FULL := preload("res://assets/icons/star_full.svg")
const MAX_STARS := 3
const COUNTDOWN_REFRESH_SECONDS := 20.0

@onready var _date_label: Label = %DateLabel
@onready var _preview: BoardView = %Preview
@onready var _status_label: Label = %StatusLabel
@onready var _play_button: Button = %PlayButton
@onready var _play_label: Label = %PlayLabel
@onready var _countdown_label: Label = %CountdownLabel
@onready var _streak_label: Label = %StreakLabel
@onready var _best_label: Label = %BestLabel
@onready var _streak_note: Label = %StreakNote
@onready var _flame: TextureRect = %Flame
@onready var _week: WeekChain = %WeekChain
@onready var _stars: HBoxContainer = %Stars

var _date_key: String = ""


func _ready() -> void:
	%BackButton.pressed.connect(back_requested.emit)
	_play_button.pressed.connect(play_requested.emit)
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var timer := Timer.new()
	timer.wait_time = COUNTDOWN_REFRESH_SECONDS
	timer.autostart = true
	timer.timeout.connect(_update_countdown)
	add_child(timer)


func setup(date_key: String, store: DailyStore, level: LevelData, theme: Dictionary = ArrowTheme.THEMES[0]) -> void:
	_date_key = date_key
	_date_label.text = DailyDate.long_label(date_key)
	var board := level.build_board() if level != null else null
	_preview.hide_links = level != null and level.has_twist(LevelData.TWIST_HIDDEN_LINKS)
	_preview.apply_theme(theme)
	_preview.set_board(board)
	_show_stats(level, board)
	var wrong_taps := store.get_wrong_taps(date_key)
	if wrong_taps < 0:
		_status_label.text = "The same board for every player today"
		_play_label.text = "PLAY TODAY'S PUZZLE"
	else:
		_status_label.text = "Solved with %s" % ("no wrong taps" if wrong_taps == 0 else "%d wrong %s" % [wrong_taps, "tap" if wrong_taps == 1 else "taps"])
		_play_label.text = "PLAY AGAIN"
	_show_stars(wrong_taps)
	var streak := store.current_streak(date_key)
	_streak_label.text = "%d-DAY STREAK" % streak
	_best_label.text = "Best: %d" % store.best_streak()
	_week.days = store.week(date_key)
	# The flame is lit while a streak is alive.
	_flame.material = null if streak > 0 else MedalView.locked_material()
	if wrong_taps >= 0:
		_streak_note.text = "Come back tomorrow to grow it"
	else:
		_streak_note.text = "Solve today to keep it alive" if streak > 0 else "Solve today to start one"
	_update_countdown()


func get_play_button() -> Button:
	return _play_button


func get_status_text() -> String:
	return _status_label.text


func get_streak_text() -> String:
	return _streak_label.text


func handle_back() -> bool:
	back_requested.emit()
	return true


func _update_countdown() -> void:
	var seconds := DailyDate.seconds_until_tomorrow()
	_countdown_label.text = "New puzzle in %d h %d min" % [seconds / 3600, (seconds % 3600) / 60]


func _show_stats(level: LevelData, board: BoardState) -> void:
	if board == null:
		return
	var locked := 0
	for arrow: Arrow in board.get_arrows():
		if board.is_locked(arrow.id):
			locked += 1
	(%ArrowCount as Label).text = str(board.arrow_count())
	(%LockCount as Label).text = str(locked)
	var names := PackedStringArray()
	for twist: String in level.twists:
		names.append(twist.replace("_", " ").to_upper())
	(%TwistLabel as Label).text = " · ".join(names)
	(%TwistLabel as Label).add_theme_color_override("font_color", Palette.for_mode(Palette.GOLD))


## The stars today's result earned (none before it is solved).
func _show_stars(wrong_taps: int) -> void:
	for child: Node in _stars.get_children():
		child.queue_free()
	_stars.visible = wrong_taps >= 0
	if wrong_taps < 0:
		return
	var earned := ProgressStore.stars_for(wrong_taps)
	for index: int in MAX_STARS:
		var star := TextureRect.new()
		star.texture = STAR_FULL
		if index >= earned:
			star.material = MedalView.locked_material()
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.custom_minimum_size = Vector2(44, 44)
		_stars.add_child(star)
