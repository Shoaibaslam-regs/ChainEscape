class_name WeeklyScreen
extends Control
## The Weekly challenge hub: this week's five puzzles as padlocks on one
## chain (any order), days left, and the Weekly seal they lead to.

signal back_requested
signal puzzle_requested(index: int)

@onready var _range_label: Label = %RangeLabel
@onready var _path: WeeklyPath = %Path
@onready var _seal_slot: Control = %SealSlot
@onready var _seal_bar: ProgressBar = %SealBar
@onready var _seal_title: Label = %SealTitle
@onready var _seal_caption: Label = %SealCaption


func _ready() -> void:
	%BackButton.pressed.connect(back_requested.emit)
	_path.puzzle_requested.connect(puzzle_requested.emit)


func setup(today_key: String, store: WeeklyStore) -> void:
	var week := WeeklyChallenge.week_key(today_key)
	var days := WeeklyChallenge.days_left(today_key)
	_range_label.text = "%s · %s" % [WeeklyChallenge.range_label(week), "last day" if days == 1 else "%d days left" % days]
	var results := PackedInt32Array()
	var twists: Array[String] = []
	for index: int in WeeklyChallenge.PUZZLES:
		results.append(store.get_wrong_taps(week, index))
		var names := PackedStringArray()
		for twist: String in WeeklyChallenge.twists_for(week, index):
			names.append(twist.replace("_", " ").capitalize())
		twists.append(", ".join(names))
	_path.setup(results, twists)
	var solved := store.solved_count(week)
	var complete := store.is_week_complete(week)
	for old: Node in _seal_slot.get_children():
		old.queue_free()
	_seal_slot.add_child(MedalView.create("weekly_seal", complete, 112))
	_seal_bar.value = 100.0 * solved / WeeklyChallenge.PUZZLES
	_seal_title.text = "WEEKLY SEAL EARNED" if complete else "WEEKLY SEAL · %d/%d" % [solved, WeeklyChallenge.PUZZLES]
	var earned := store.seals()
	_seal_title.add_theme_color_override("font_color", Palette.for_mode(Palette.GOLD))
	_seal_caption.text = "Open all %d locks to earn it" % WeeklyChallenge.PUZZLES if earned == 0 else "Seals earned: %d" % earned


func get_puzzle_button(index: int) -> Button:
	return _path.get_button(index)


func handle_back() -> bool:
	back_requested.emit()
	return true
