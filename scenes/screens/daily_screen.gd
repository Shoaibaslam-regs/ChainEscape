class_name DailyScreen
extends Control
## The Daily challenge hub, built to the Figma "Daily · Fresh (v2)"
## design (390 wide, placed by design pixels): the warm Streak Sunrise card
## (flame, streak, best, Streak Freezes, the run to the next 20-day
## treasure on smoky glass), the free Sovereign Crown card (Figma "Daily ·
## Free Sovereign Crown": a 100-day streak wins it; it glows on the last
## day; tapping it opens the crown in the Shop), This Week as a row of
## flames, today's puzzle
## with its reward, the gold PLAY button and the countdown chip. Dark mode
## keeps the sunrise card and turns the rest to night colours. On tall
## phones the spare height opens the gaps; short phones scale the page.

signal back_requested
signal play_requested
## The free Sovereign Crown card was tapped (the Shop's crown page opens).
signal crown_requested
## EQUIP NOW on the day-100 crown moment.
signal crown_equip_requested

## Design pixels to screen pixels (the design frame is 390 wide).
const K := 720.0 / 390.0
const DESIGN_WIDTH := 390.0
## The page's design height, from the frame's top to under the countdown.
const CONTENT_HEIGHT := 882.0
const TOP_GAP := 14.0
const BOTTOM_GAP := 12.0
const TREASURE_DAYS := DailyStore.TREASURE_DAYS
## Spare height on tall phones opens the gap above each section (design y
## where it starts) by its weight: hero, week, puzzle, PLAY, countdown.
const GAP_STARTS: Array[float] = [76.0, 326.0, 442.0, 608.0, 766.0, 842.0]
const GAP_WEIGHTS: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.2, 0.5]
const GAP_GROW_MAX := 26.0

## This week's columns: the first one's left edge, the step, the width.
const WEEK_LEFT := 16.0
const WEEK_STEP := 47.333
const DAY_WIDTH := 42.0
## The week's flames, a little smaller than the design's 42 x 56 so each
## day has room to breathe.
const DAY_FLAME := Vector2(34, 45)
const CROWN_DAYS := ShopStore.CROWN_STREAK
## The crown card's track (in the card, design pixels).
const CROWN_TRACK := Rect2(108, 64, 232, 10)

const STREAK_FLAME := preload("res://assets/daily/streak_flame.svg")
const FREEZE_ICON := preload("res://assets/daily/freeze_icon.svg")
const CHEST := preload("res://assets/daily/vault_chest.svg")
const CLOCK := preload("res://assets/daily/clock_chip.svg")
const DAY_ART := {
	DailyStore.DAY_LIT: preload("res://assets/daily/day_lit.svg"),
	DailyStore.DAY_TODAY: preload("res://assets/daily/day_today.svg"),
	DailyStore.DAY_MISSED: preload("res://assets/daily/day_missed.svg"),
	DailyStore.DAY_UPCOMING: preload("res://assets/daily/day_upcoming.svg"),
	DailyStore.DAY_FROZEN: preload("res://assets/daily/day_frozen.svg"),
}

## The design's colours: [light, dark]. The sunrise card, the reward strip,
## PLAY and the countdown chip keep theirs in both modes.
const BG := [[Color("FFFDF8"), Color("FFF7EC"), Color("FFF0DE")], [Color("0C1020"), Color("111629"), Color("161B30")]]
const SUN := [Color("FFB86B"), Color("6A4A3A")]
const INK := [Color("1E2230"), Color("FFF6E7")]
const MUTED := [Color("8A8E9C"), Color("A5B0CD")]
const SURFACE_TOP := [Color("FFFFFF"), Color("1C2340")]
const SURFACE_BOTTOM := [Color("FFFFFF"), Color("161C33")]
const SURFACE_EDGE := [Color("F3E3C6"), Color("343D58")]
const CONTROL_TOP := [Color("FFFFFF"), Color("1C2340")]
const CONTROL_BOTTOM := [Color("FFFFFF"), Color("161C33")]
const CONTROL_EDGE := [Color("F1DFBF"), Color("343D58")]
const DATE_INK := [Color("6B5A3A"), Color("D9C9A6")]
const LIT_FILL_TOP := [Color("FFEBD2"), Color("3A2A16")]
const LIT_EDGE := [Color(0, 0, 0, 0), Color("7A5A22")]
const LIT_INK := [Color("C2541A"), Color("FFB074")]
const PREVIEW_TOP := [Color("FFF8E6"), Color("242C48")]
const PREVIEW_BOTTOM := [Color("F8E4BC"), Color("1A2138")]
const PREVIEW_EDGE := [Color(0, 0, 0, 0), Color("4A5272")]
const CHIP_FILL := [Color("F6F1E7"), Color("242C48")]
const CHIP_EDGE := [Color(0, 0, 0, 0), Color("343D58")]
const CHIP_INK := [Color("5A5E6E"), Color("C4C7DA")]
const KICKER := [Color("E8702A"), Color("FFB074")]
## The reward strip: lavender by day, deep violet at night.
const REWARD_FROM := [Color("F3ECFF"), Color("2A2148")]
const REWARD_TO := [Color("FBF3FF"), Color("231C3C")]
const REWARD_EDGE := [Color("D9C8FF"), Color("5A4A8C")]
const REWARD_INK := [Color("4B2A8C"), Color("E6DAFF")]
const REWARD_SOFT := [Color("8A6FC4"), Color("B9A6EE")]
## A week day's [number, letter] colours for each state.
const DAY_INK := {
	DailyStore.DAY_LIT: [[Color("2B1D08"), Color("FFF6E7")], [Color("9C6B1C"), Color("F1CC85")]],
	DailyStore.DAY_TODAY: [[Color("E8902A"), Color("FFB547")], [Color("E8902A"), Color("FFB547")]],
	DailyStore.DAY_MISSED: [[Color("C9BCA6"), Color("5A6178")], [Color("C9BCA6"), Color("5A6178")]],
	DailyStore.DAY_UPCOMING: [[Color("C4B8A0"), Color("4A5272")], [Color("C4B8A0"), Color("4A5272")]],
	DailyStore.DAY_FROZEN: [[Color("0F3B66"), Color("8FD3FF")], [Color("2F7FC4"), Color("8FD3FF")]],
}
const PLAY_INK := Color("2B1D08")

var _canvas := Control.new()
var _sun := TextureRect.new()
var _back_button := Button.new()
var _date_pill := Panel.new()
var _date_label := Label.new()
var _hero := GradientCard.new()
var _halo := TextureRect.new()
var _flame := TextureRect.new()
var _streak_number := Label.new()
var _streak_title := Label.new()
var _best_pill := Panel.new()
var _best_label := Label.new()
var _freeze_chip := Panel.new()
var _freeze_count := Label.new()
var _freeze_words := Label.new()
## The small rule beside the chip: which streaks a freeze can save.
var _freeze_note := Label.new()
const FREEZE_NOTE_GAP := 7.0
var _chest := TextureRect.new()
var _treasure_day_label := Label.new()
var _treasure_left := Label.new()
var _bar := Control.new()
var _week_card := GradientCard.new()
var _week_range := Label.new()
var _lit_pill := Panel.new()
var _lit_label := Label.new()
var _week_lines := Control.new()
var _day_flames: Array[TextureRect] = []
var _preview := BoardView.new()
## Today's board is a still picture: painted once in its own window (at twice
## the size, to stay sharp on any phone) instead of 350 draws every frame.
var _preview_window := SubViewport.new()
var _puzzle_title := Label.new()
var _stats := HBoxContainer.new()
var _reward_day := Label.new()
var _reward_toward := Label.new()
var _play_button := Button.new()
var _play_label := Label.new()
var _shine := ShineSweep.new()
var _countdown_chip := Panel.new()
var _countdown_label := Label.new()
var _countdown_timer := Timer.new()
var _popup := DailyPopup.new()
var _crown_card := Button.new()
var _crown_glow := Panel.new()
var _crown: SovereignFrame
var _crown_kicker := Label.new()
var _crown_left := Label.new()
var _crown_line := Label.new()
var _crown_track := Control.new()
var _crown_day: int = 0
var _crown_owned := false
var _crown_badge := Panel.new()

var _date_key: String = ""
var _store: DailyStore
var _level: LevelData
var _theme: Dictionary = {}
var _hints: HintStore
var _streak: int = 0
var _solved := false
var _treasure_day: int = 0
var _week: Array[Dictionary] = []
var _today_index: int = -1
var _time: float = 0.0


func _ready() -> void:
	_build()
	resized.connect(_fit)
	_fit()
	_countdown_timer.wait_time = 1.0
	_countdown_timer.autostart = true
	_countdown_timer.timeout.connect(_update_countdown)
	add_child(_countdown_timer)
	_popup.name = "DailyPopup"
	add_child(_popup)
	_popup.changed.connect(_refresh)
	_popup.play_requested.connect(play_requested.emit)
	_popup.crown_equip_requested.connect(crown_equip_requested.emit)
	_play_entrance.call_deferred()


## [param hints] receives the Streak Treasure's hints. Today's question or
## treasure (if any) opens over the page.
func setup(date_key: String, store: DailyStore, level: LevelData, theme: Dictionary = ArrowTheme.THEMES[0], hints: HintStore = null) -> void:
	if not is_node_ready():
		await ready
	_store = store
	_level = level
	_theme = theme
	_hints = hints
	_show(date_key)
	_popup.offer(store, date_key, hints)


## Sounds for the treasure chest, and the reduced-motion setting.
func set_feedback(feedback: Feedback, reduced_motion: bool = false) -> void:
	_popup.set_feedback(feedback, reduced_motion)
	if not is_node_ready():
		await ready
	_crown.animate = not reduced_motion


func get_crown_card() -> Button:
	return _crown_card


## The crown card's words: kicker, what is left, the line under the track.
func get_crown_texts() -> PackedStringArray:
	return PackedStringArray([_crown_kicker.text, _crown_left.text, _crown_line.text])


func get_popup() -> DailyPopup:
	return _popup


## Redraws the page after a freeze was used or a treasure opened.
func _refresh() -> void:
	_show(_date_key)


func _show(date_key: String) -> void:
	var store := _store
	var level := _level
	var theme := _theme
	_date_key = date_key
	_solved = store.is_solved(date_key)
	_streak = store.current_streak(date_key)
	_date_label.text = _short_date(date_key)
	_layout_date_pill()
	_show_hero(store)
	_show_crown(store)
	_show_week(store)
	_show_puzzle(store, level, theme)
	_update_countdown()


func get_play_button() -> Button:
	return _play_button


func get_back_button() -> Button:
	return _back_button


func get_status_text() -> String:
	return _puzzle_title.text


func get_streak_text() -> String:
	return "%d-DAY STREAK" % _streak


func get_treasure_text() -> String:
	return _treasure_day_label.text


func get_freeze_note() -> Label:
	return _freeze_note


func get_freeze_text() -> String:
	return _freeze_count.text


func get_lit_text() -> String:
	return _lit_label.text


func get_reward_text() -> String:
	return _reward_day.text


## The week's days as setup gave them ({key, letter, date, state}).
func get_week() -> Array[Dictionary]:
	return _week


## The page, scaled to fit the screen.
func get_page() -> Control:
	return _canvas


func handle_back() -> bool:
	if _popup.handle_back():
		return true
	back_requested.emit()
	return true


# --- Filling in -------------------------------------------------------------

func _show_hero(store: DailyStore) -> void:
	_freeze_count.text = "%d / %d" % [store.freezes(), DailyStore.MAX_FREEZES]
	_layout_stack_chip()
	var best := store.best_streak()
	_best_label.text = "Best %d %s" % [best, "day" if best == 1 else "days"]
	_layout_pill(_best_pill, _best_label, 10, 2)
	_streak_title.reset_size()
	_streak_number.text = str(_streak)
	# Long streaks shrink the number so the words beside it keep their room.
	var number_size := 76.0
	var words_x := 160.0
	while true:
		_streak_number.add_theme_font_size_override("font_size", roundi(number_size * K))
		_streak_number.reset_size()
		words_x = maxf(160.0, 112.0 + _streak_number.size.x / K + 4.0)
		var widest := maxf(_streak_title.size.x, maxf(_best_pill.size.x, _freeze_chip.size.x + _px(FREEZE_NOTE_GAP) + _freeze_note.size.x))
		if _px(words_x) + widest <= _px(344) or number_size <= 40.0:
			break
		number_size -= 4.0
	_streak_number.position.y = _px(-6) + _px(76.0 - number_size) * 0.7
	_streak_title.position.x = _px(words_x)
	_best_pill.position.x = _px(words_x)
	_freeze_chip.position.x = _px(words_x)
	_freeze_note.position = Vector2(_freeze_chip.position.x + _freeze_chip.size.x + _px(FREEZE_NOTE_GAP), _freeze_chip.position.y + (_freeze_chip.size.y - _freeze_note.size.y) * 0.5)
	_flame.material = null if _streak > 0 else MedalView.locked_material()
	_treasure_day = store.treasure_day(_date_key)
	_treasure_day_label.text = "Day %d of %d" % [_treasure_day, TREASURE_DAYS]
	_treasure_day_label.reset_size()
	var left := TREASURE_DAYS - _treasure_day
	_treasure_left.text = "Unlocked!" if left <= 0 else "%d %s to go" % [left, "day" if left == 1 else "days"]
	_right_label(_treasure_left, 320)
	_bar.queue_redraw()


## The free crown card: the run toward CROWN_DAYS; gold and glowing on the
## last day; "Yours" once won (or bought).
func _show_crown(store: DailyStore) -> void:
	_crown_day = store.crown_day(_date_key)
	_crown_owned = ShopStore.player_has(ShopStore.SOVEREIGN_CROWN) or store.best_streak() >= CROWN_DAYS
	var last_day := not _crown_owned and not _solved and _crown_day == CROWN_DAYS - 1
	_crown_glow.visible = last_day
	_crown_badge.visible = not _crown_owned
	if _crown_owned:
		_crown_kicker.text = "MYTHIC FRAME · YOURS"
		_crown_left.text = "Owned"
		_crown_line.text = "Wear it from Customize"
	elif last_day:
		_crown_kicker.text = "LAST DAY · FREE MYTHIC FRAME"
		_crown_left.text = "Solve today!"
		_crown_line.text = "Day %d of %d · today's puzzle wins the crown" % [_crown_day, CROWN_DAYS]
	else:
		_crown_kicker.text = "FREE MYTHIC FRAME"
		var left := CROWN_DAYS - _crown_day
		_crown_left.text = "%d %s to go" % [left, "day" if left == 1 else "days"]
		_crown_line.text = "Day %d of %d · keep your streak, free forever" % [_crown_day, CROWN_DAYS]
	_crown_left.add_theme_color_override("font_color", Color("FFB074") if last_day else Color(1, 1, 1, 0.8))
	_right_label(_crown_left, 330)
	_crown_track.queue_redraw()


func _show_week(store: DailyStore) -> void:
	_week = store.calendar_week(_date_key)
	_today_index = -1
	var lit := 0
	for index: int in _week.size():
		var day: Dictionary = _week[index]
		if day["key"] == _date_key:
			_today_index = index
		if day["state"] == DailyStore.DAY_LIT:
			lit += 1
		_build_day(index, day)
	var first: String = _week[0]["key"]
	var last: String = _week[6]["key"]
	var same_month := first.get_slice("-", 1) == last.get_slice("-", 1)
	_week_range.text = "%s – %s" % [_month_day(first), str(last.get_slice("-", 2).to_int()) if same_month else _month_day(last)]
	_week_range.reset_size()
	_lit_label.text = "%d of 7 lit" % lit
	_layout_pill(_lit_pill, _lit_label, 10, 2)
	_lit_pill.position = Vector2(_px(342) - _lit_pill.size.x, _px(13))
	_week_lines.queue_redraw()


func _show_puzzle(store: DailyStore, level: LevelData, theme: Dictionary) -> void:
	var board := level.build_board() if level != null else null
	_preview.hide_links = level != null and level.has_twist(LevelData.TWIST_HIDDEN_LINKS)
	_preview.apply_theme(theme)
	_preview.set_board(board)
	_preview_window.render_target_update_mode = SubViewport.UPDATE_ONCE
	for child: Node in _stats.get_children():
		child.queue_free()
	if board != null:
		var locked := 0
		for arrow: Arrow in board.get_arrows():
			if board.is_locked(arrow.id):
				locked += 1
		var arrows := board.arrow_count()
		_add_stat("%d %s" % [arrows, "arrow" if arrows == 1 else "arrows"])
		if locked > 0:
			_add_stat("%d %s" % [locked, "lock" if locked == 1 else "locks"])
	var wrong_taps := store.get_wrong_taps(_date_key)
	if wrong_taps < 0:
		_puzzle_title.text = "One board for everyone"
	else:
		_puzzle_title.text = "Solved with %s" % ("no wrong taps" if wrong_taps == 0 else "%d wrong %s" % [wrong_taps, "tap" if wrong_taps == 1 else "taps"])
	_puzzle_title.reset_size()
	if _solved:
		_reward_day.text = "Day %d of %d is yours" % [_treasure_day, TREASURE_DAYS]
		_reward_toward.text = "come back tomorrow"
	else:
		_reward_day.text = "Solve for Day %d of %d" % [_treasure_day + 1, TREASURE_DAYS]
		_reward_toward.text = "toward your treasure"
	_reward_day.reset_size()
	_reward_toward.reset_size()
	_play_label.text = "PLAY AGAIN" if _solved else "PLAY TODAY'S PUZZLE"


func _add_stat(text: String) -> void:
	var chip := PanelContainer.new()
	var box := _flat_box(_c(CHIP_FILL), _c(CHIP_EDGE), 10)
	box.content_margin_left = _px(9)
	box.content_margin_right = _px(9)
	box.content_margin_top = _px(1)
	box.content_margin_bottom = _px(1)
	chip.add_theme_stylebox_override("panel", box)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := _text(Label.new(), 700, 11, CHIP_INK)
	label.text = text
	chip.add_child(label)
	_stats.add_child(chip)


func _update_countdown() -> void:
	var seconds := DailyDate.seconds_until_tomorrow()
	_countdown_label.text = "New puzzle in %02d:%02d:%02d" % [seconds / 3600, (seconds % 3600) / 60, seconds % 60]
	_countdown_label.reset_size()
	var width := _px(10 + 16 + 6 + 12) + _countdown_label.size.x
	var height := maxf(_px(26), _countdown_label.size.y + _px(4))
	_countdown_chip.size = Vector2(width, height)
	_countdown_chip.position.x = (_px(DESIGN_WIDTH) - width) * 0.5
	_countdown_label.position = Vector2(_px(32), (height - _countdown_label.size.y) * 0.5)
	var clock := _countdown_chip.get_child(0) as Control
	clock.position.y = (height - clock.size.y) * 0.5


# --- Building ---------------------------------------------------------------

func _build() -> void:
	var back := TextureRect.new()
	var colors: Array = BG[0] if Palette.is_light else BG[1]
	back.texture = _gradient_texture(colors[0], colors[2], true, colors[1], 0.55)
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_sun.texture = _radial_texture(Color(_c(SUN), 0.24))
	_sun.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sun.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sun)
	_canvas.name = "Page"
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.size = Vector2(_px(DESIGN_WIDTH), _px(CONTENT_HEIGHT))
	add_child(_canvas)
	_build_header()
	_build_hero()
	_build_crown()
	_build_week()
	_build_puzzle()
	_build_play()


func _build_header() -> void:
	_back_button.name = "BackButton"
	_back_button.flat = true
	_back_button.focus_mode = Control.FOCUS_NONE
	_back_button.tooltip_text = "Back"
	for state: String in ["normal", "hover", "pressed", "focus"]:
		_back_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_back_button.pressed.connect(back_requested.emit)
	_place(_back_button, 18, 18, 44, 44, _canvas)
	var face := _card(_c(CONTROL_TOP), _c(CONTROL_BOTTOM), _c(CONTROL_EDGE), 14, 1.5)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back_button.add_child(face)
	var chevron := Control.new()
	chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chevron.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chevron.draw.connect(func() -> void:
		var points := PackedVector2Array([Vector2(_px(24), _px(13)), Vector2(_px(16), _px(21)), Vector2(_px(24), _px(29))])
		chevron.draw_polyline(points, Color("E8902A"), _px(3.2), true))
	_back_button.add_child(chevron)
	var title := _text(Label.new(), 900, 30, INK)
	title.text = "Daily"
	_at(title, 76, 14, _canvas)
	_date_pill.add_theme_stylebox_override("panel", _flat_box(Color(_c(CONTROL_TOP), 0.85 if Palette.is_light else 1.0), _c(CONTROL_EDGE), 20))
	_date_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_date_pill)
	var dot := Control.new()
	dot.name = "Dot"
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.draw.connect(func() -> void: dot.draw_circle(dot.size * 0.5, _px(3.5), Color("FF8A1F")))
	_place(dot, 12, 0, 7, 7, _date_pill)
	_date_pill.add_child(_text(_date_label, 700, 12, DATE_INK))


func _layout_date_pill() -> void:
	_date_label.reset_size()
	var height := _date_label.size.y + _px(4)
	var width := _px(12 + 7 + 6 + 12) + _date_label.size.x
	_date_pill.size = Vector2(width, height)
	_date_pill.position = Vector2(_px(372) - width, _px(27))
	var dot := _date_pill.get_node("Dot") as Control
	dot.position.y = (height - dot.size.y) * 0.5
	_date_label.position = Vector2(_px(25), (height - _date_label.size.y) * 0.5)


func _build_hero() -> void:
	_hero.literal = true
	_hero.direction = Vector2(0.55, 0.835)
	_hero.setup(Color("FFC06A"), Color("F0532E"), Color.TRANSPARENT, _px(30), 0, Color("FF8A3D"), 0.5)
	_place(_hero, 16, 80, 358, 236, _canvas)
	_halo.texture = _radial_texture(Color("FFF3C4", 0.4))
	_place(_fit_art(_halo), -81, -91, 300, 300, _hero.add_mask())
	_halo.pivot_offset = _halo.size * 0.5
	_flame.texture = STREAK_FLAME
	_place(_fit_art(_flame), 18, 14, 86.4, 100.8, _hero)
	_flame.pivot_offset = _flame.size * Vector2(0.5, 1.0)
	_at(_text(_streak_number, 900, 76, Color.WHITE), 112, -6, _hero)
	_text(_streak_title, 900, 14, Color.WHITE, 1.12)
	_streak_title.text = "DAY STREAK"
	_at(_streak_title, 160, 22, _hero)
	_best_pill.add_theme_stylebox_override("panel", _flat_box(Color(1, 1, 1, 0.22), Color.TRANSPARENT, 12))
	_best_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_best_pill, 160, 48, 80, 20, _hero)
	_best_pill.add_child(_text(_best_label, 700, 11, Color.WHITE))
	var chip_box := _flat_box(Color(1, 1, 1, 0.92), Color.TRANSPARENT, 18)
	_freeze_chip.add_theme_stylebox_override("panel", chip_box)
	_freeze_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_freeze_chip.name = "FreezeChip"
	_place(_freeze_chip, 160, 78, 80, 34, _hero)
	_place(_art(FREEZE_ICON, 24, 24), 6, 5, 24, 24, _freeze_chip)
	_freeze_chip.add_child(_text(_freeze_count, 900, 13, Color("0F3B66")))
	_freeze_words.text = "FREEZES"
	_freeze_chip.add_child(_text(_freeze_words, 800, 7, Color("2F7FC4"), 0.56))
	_freeze_note.name = "FreezeNote"
	_freeze_note.text = "Saves %d+\nday streaks" % DailyStore.FREEZE_MIN_STREAK
	_hero.add_child(_text(_freeze_note, 700, 9, Color(1, 1, 1, 0.95)))
	_freeze_note.add_theme_constant_override("line_spacing", roundi(_px(-4)))
	_freeze_note.reset_size()
	_build_treasure()


func _build_treasure() -> void:
	var panel := GradientCard.new()
	panel.literal = true
	panel.vertical = true
	panel.setup(Color(1, 1, 1, 0.2), Color(1, 1, 1, 0.2), Color(1, 1, 1, 0.35), _px(22), maxf(_px(1), 2.0))
	_place(panel, 12, 130, 334, 94, _hero)
	_chest.texture = CHEST
	_place(_fit_art(_chest), 10, 17.67, 64, 58.67, panel)
	_chest.pivot_offset = _chest.size * Vector2(0.5, 1.0)
	var heading := _text(Label.new(), 800, 10, Color(1, 1, 1, 0.85), 1.0)
	heading.text = "NEXT TREASURE"
	_at(heading, 84, 12, panel)
	_at(_text(_treasure_day_label, 900, 17, Color.WHITE), 84, 26, panel)
	_at(_text(_treasure_left, 700, 11, Color(1, 1, 1, 0.9)), 0, 33, panel)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	_place(_bar, 71, 51, 260, 34, panel)


## Stacks the freeze count over its word, as the design's chip does.
func _layout_stack_chip() -> void:
	_freeze_count.reset_size()
	_freeze_words.reset_size()
	var text_h := _freeze_count.size.y - _px(3) + _freeze_words.size.y
	var height := maxf(_px(24), text_h) + _px(10)
	var width := _px(6 + 24 + 6 + 10) + maxf(_freeze_count.size.x, _freeze_words.size.x)
	_freeze_chip.size = Vector2(width, height)
	var icon := _freeze_chip.get_child(0) as Control
	icon.position.y = (height - icon.size.y) * 0.5
	var top := (height - text_h) * 0.5
	_freeze_count.position = Vector2(_px(36), top)
	_freeze_words.position = Vector2(_px(36), top + _freeze_count.size.y - _px(3))


## Figma "Sovereign Road": a royal night-blue card with a gold edge, the
## live crown on the player's avatar, and a 100-day track with the 20-day
## treasures marked on it.
func _build_crown() -> void:
	_crown_glow.name = "CrownGlow"
	var glow_box := _flat_box(Color(0, 0, 0, 0), Color.TRANSPARENT, 26)
	glow_box.shadow_color = Color("F2C766", 0.6)
	glow_box.shadow_size = roundi(_px(14))
	_crown_glow.add_theme_stylebox_override("panel", glow_box)
	_crown_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_crown_glow, 16, 332, 358, 100, _canvas)
	_crown_card.name = "CrownCard"
	_crown_card.flat = true
	_crown_card.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		_crown_card.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_crown_card.pressed.connect(crown_requested.emit)
	_place(_crown_card, 16, 332, 358, 100, _canvas)
	var face := GradientCard.new()
	face.literal = true
	face.vertical = true
	face.setup(Color("1E2A6A"), Color("0A0D26"), Color("E8B04A"), _px(26), maxf(_px(1.5), 2.0))
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_crown_card.add_child(face)
	var stars := Control.new()
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stars.draw.connect(func() -> void:
		for star: Vector3 in [Vector3(236, 9, 1.6), Vector3(300, 8, 2), Vector3(332, 70, 1.5), Vector3(262, 20, 1.2)]:
			stars.draw_circle(Vector2(_px(star.x + star.z), _px(star.y + star.z)), _px(star.z), Color(1, 1, 1, 0.55), true, -1.0, true))
	face.add_child(stars)
	var halo := TextureRect.new()
	halo.texture = _radial_texture(Color("F2C766", 0.45))
	_place(_fit_art(halo), -6, -8, 116, 116, face.add_mask())
	_crown = SovereignFrame.new()
	_crown.name = "Crown"
	_crown.shows_avatar = false
	_crown.load_in_background = true
	_place(_crown, 6, 4, 92, 92, face)
	var badge := _crown_badge
	badge.name = "CrownLockBadge"
	badge.add_theme_stylebox_override("panel", _flat_box(Color("140E16", 0.9), Color("F2C766"), 11))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(badge, 74, 70, 22, 22, face)
	var lock := LockIcon.new()
	_place(lock, 3, 2, 16, 16, badge)
	_at(_text(_crown_kicker, 800, 10, Color("F2C766"), 1.0), 108, 12, face)
	_at(_text(Label.new(), 900, 17, Color.WHITE), 108, 26, face).text = "Sovereign Crown"
	_at(_text(_crown_left, 700, 11, Color(1, 1, 1, 0.8)), 0, 33, face)
	_at(_text(_crown_line, 600, 10, Color(1, 1, 1, 0.65)), 108, 78, face)
	_crown_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crown_track.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_crown_track.draw.connect(_draw_crown_track)
	face.add_child(_crown_track)


func _build_week() -> void:
	_add_surface(_week_card, 16, 448, 358, 150)
	var heading := _text(Label.new(), 800, 15, INK)
	heading.text = "This week"
	_at(heading, 18, 10, _week_card)
	_at(_text(_week_range, 600, 11, MUTED), 100, 14, _week_card)
	_lit_pill.add_theme_stylebox_override("panel", _flat_box(_c(LIT_FILL_TOP), _c(LIT_EDGE), 12))
	_lit_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_week_card.add_child(_lit_pill)
	_lit_pill.add_child(_text(_lit_label, 800, 11, LIT_INK))
	_week_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_week_lines.draw.connect(_draw_week_lines)
	_week_lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_week_card.add_child(_week_lines)


## One day: letter on top, its flame, the date under it.
func _build_day(index: int, day: Dictionary) -> void:
	var node_name := "Day%d" % index
	var old := _week_card.get_node_or_null(node_name)
	if old != null:
		_week_card.remove_child(old)
		old.queue_free()
	var state: String = day["state"]
	var column := Control.new()
	column.name = node_name
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(column, WEEK_LEFT + WEEK_STEP * index, 46, DAY_WIDTH, 94, _week_card)
	var flame := _art(DAY_ART[state], DAY_FLAME.x, DAY_FLAME.y)
	_place(flame, (DAY_WIDTH - DAY_FLAME.x) * 0.5, 71 - 2 - DAY_FLAME.y, DAY_FLAME.x, DAY_FLAME.y, column)
	flame.pivot_offset = flame.size * Vector2(0.5, 1.0)
	flame.set_meta("state", state)
	if _day_flames.size() <= index:
		_day_flames.resize(index + 1)
	_day_flames[index] = flame
	var inks: Array = DAY_INK[state]
	var letter := _text(Label.new(), 800, 9, inks[1], 0.54)
	letter.text = "TODAY" if day["key"] == _date_key else String(day["letter"])
	_at(letter, 0, 0, column)
	_center_label(letter, 0.0, DAY_WIDTH)
	var date := _text(Label.new(), 900, 17, inks[0])
	date.text = str(day["date"])
	_at(date, 0, 68, column)
	_center_label(date, 0.0, DAY_WIDTH)
	_week_card.move_child(column, _week_lines.get_index() + 1)


func _build_puzzle() -> void:
	var card := GradientCard.new()
	_add_surface(card, 16, 614, 358, 136)
	var frame := GradientCard.new()
	frame.literal = true
	frame.vertical = true
	frame.setup(_c(PREVIEW_TOP), _c(PREVIEW_BOTTOM), _c(PREVIEW_EDGE), _px(20), maxf(_px(1), 2.0))
	_place(frame, 12, 12, 112, 112, card)
	_preview.name = "Preview"
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.idle_animations = false
	_preview_window.disable_3d = true
	_preview_window.gui_disable_input = true
	_preview_window.transparent_bg = true
	_preview_window.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var side := ceili(_px(86))
	_preview_window.size = Vector2i(side, side) * 2
	_preview_window.size_2d_override = Vector2i(side, side)
	_preview_window.size_2d_override_stretch = true
	_preview.size = Vector2(side, side)
	_preview_window.add_child(_preview)
	var picture := TextureRect.new()
	picture.name = "PreviewPicture"
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.texture = _preview_window.get_texture()
	_place(picture, 13, 13, 86, 86, frame)
	picture.add_child(_preview_window)
	var kicker := _text(Label.new(), 800, 10, KICKER, 1.0)
	kicker.text = "TODAY'S PUZZLE"
	_at(kicker, 138, 12, card)
	_at(_text(_puzzle_title, 900, 15, INK), 138, 26, card)
	_stats.add_theme_constant_override("separation", roundi(_px(6)))
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_stats, 138, 54, 206, 22, card)
	var reward := GradientCard.new()
	reward.literal = true
	reward.setup(_c(REWARD_FROM), _c(REWARD_TO), _c(REWARD_EDGE), _px(14), maxf(_px(1), 2.0))
	reward.name = "TodayReward"
	_place(reward, 138, 86, 206, 38, card)
	_place(_art(CHEST, 32, 29.333), 8, 4.33, 32, 29.333, reward)
	_at(_text(_reward_day, 900, 12, REWARD_INK), 46, 2, reward)
	_at(_text(_reward_toward, 600, 10, REWARD_SOFT), 46, 18, reward)


func _build_play() -> void:
	_play_button.name = "PlayButton"
	_play_button.flat = true
	_play_button.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		_play_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_play_button.pressed.connect(play_requested.emit)
	_place(_play_button, 16, 772, 358, 58, _canvas)
	var face := GradientCard.new()
	face.literal = true
	face.vertical = true
	face.setup(Color("FFD978"), Color("E8A93A"), Color("B9822E"), _px(18), maxf(_px(1), 2.0))
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_play_button.add_child(face)
	face.add_child(_shine)
	_text(_play_label, 900, 20, PLAY_INK, 0.8)
	_play_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_play_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_play_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_play_button.add_child(_play_label)
	_play_button.button_down.connect(func() -> void: _play_button.position.y += _px(3))
	_play_button.button_up.connect(func() -> void: _play_button.position.y -= _px(3))
	_countdown_chip.add_theme_stylebox_override("panel", _flat_box(Color("232A45"), Color("F2C7664D"), 14))
	_countdown_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_countdown_chip.name = "CountdownChip"
	_place(_countdown_chip, 111.5, 846, 167, 26, _canvas)
	_place(_art(CLOCK, 16, 16), 10, 5, 16, 16, _countdown_chip)
	_countdown_chip.add_child(_text(_countdown_label, 700, 12, Color("E9DDBF")))


# --- Drawing ----------------------------------------------------------------

## The treasure bar: a sunken track, the glowing fill, today's marker.
func _draw_bar() -> void:
	var track := Rect2(_px(13), _px(11), _px(236), _px(10))
	_round_rect(_bar, track, Color("7A2A1047"), _px(5))
	var part := clampf(float(_treasure_day) / TREASURE_DAYS, 0.0, 1.0)
	if part > 0.0:
		var fill := Rect2(track.position, Vector2(maxf(track.size.x * part, track.size.y), track.size.y))
		_horizontal_rect(_bar, fill, Color("FFF6C9"), Color("FFFFFF"), _px(5))
	if _solved or _treasure_day >= TREASURE_DAYS:
		return
	var pulse := 0.5 + 0.5 * sin(_time * TAU / 1.4)
	var center := Vector2(track.position.x + track.size.x * part + _px(9), track.get_center().y)
	_bar.draw_circle(center, _px(7) + _px(5) * pulse, Color(1, 1, 1, 0.12 * (1.0 - pulse)))
	_bar.draw_circle(center, _px(7), Color(1, 1, 1, 0.35))
	_bar.draw_arc(center, _px(6), 0.0, TAU, 28, Color.WHITE, _px(2), true)


## The crown card's 100-day track: the gold run so far, a purple mark at
## each 20-day treasure (gold once passed), the crown's gold dot at 100,
## today's pulsing marker, and the chevron saying the card opens.
func _draw_crown_track() -> void:
	var item := _crown_track
	var track := Rect2(_px(CROWN_TRACK.position.x), _px(CROWN_TRACK.position.y), _px(CROWN_TRACK.size.x), _px(CROWN_TRACK.size.y))
	_round_rect(item, track, Color(1, 1, 1, 0.12), _px(5))
	var part := 1.0 if _crown_owned else clampf(float(_crown_day) / CROWN_DAYS, 0.0, 1.0)
	if part > 0.0:
		# At least a little wider than tall (a round cap with no middle would
		# not triangulate).
		_horizontal_rect(item, Rect2(track.position, Vector2(maxf(track.size.x * part, track.size.y * 1.3), track.size.y)), Color("FFE29A"), Color("E8B04A"), _px(5))
	for step: int in range(1, CROWN_DAYS / TREASURE_DAYS):
		var at := Vector2(track.position.x + track.size.x * step * TREASURE_DAYS / CROWN_DAYS, track.get_center().y)
		var passed := part * CROWN_DAYS >= step * TREASURE_DAYS
		item.draw_circle(at, _px(4.5), Color("F1D9FF", 0.9) if not passed else Color("FFF1B8"), true, -1.0, true)
		item.draw_circle(at, _px(3.5), Color("9B4FE0") if not passed else Color("E8B04A"), true, -1.0, true)
	var end := Vector2(track.end.x - _px(1), track.get_center().y)
	item.draw_circle(end, _px(7.5), Color("9C6B1C"), true, -1.0, true)
	item.draw_circle(end, _px(6.5), Color("F2C766"), true, -1.0, true)
	item.draw_circle(end + Vector2(-_px(2), -_px(2)), _px(2.5), Color("FFF1B8"), true, -1.0, true)
	if not _crown_owned and not _solved:
		var pulse := 0.5 + 0.5 * sin(_time * TAU / 1.4)
		var center := Vector2(track.position.x + track.size.x * part, track.get_center().y)
		item.draw_circle(center, _px(7) + _px(5) * pulse, Color(1, 1, 1, 0.12 * (1.0 - pulse)), true, -1.0, true)
		item.draw_circle(center, _px(7), Color(1, 1, 1, 0.25), true, -1.0, true)
		item.draw_arc(center, _px(6), 0.0, TAU, 28, Color.WHITE, _px(2), true)
	var chevron := PackedVector2Array([Vector2(_px(341.5), _px(15.5)), Vector2(_px(346.5), _px(21)), Vector2(_px(341.5), _px(26.5))])
	item.draw_polyline(chevron, Color("F2C766"), _px(2), true)


## Under the days: today's highlight and the ember line where the run of
## days reaches today.
func _draw_week_lines() -> void:
	var run := _fire_run()
	if run.x < 0 or run.y <= run.x:
		return
	var from := _px(WEEK_LEFT + WEEK_STEP * run.x + DAY_WIDTH * 0.5)
	var to := _px(WEEK_LEFT + WEEK_STEP * run.y + DAY_WIDTH * 0.5)
	var line := Rect2(from, _px(108), to - from, _px(3))
	_horizontal_rect(_week_lines, line, Color("FFB547"), Color("F0532E"), _px(1.5))


func _fire_run() -> Vector2i:
	if _today_index < 0:
		return Vector2i(-1, -1)
	var keeps := [DailyStore.DAY_LIT, DailyStore.DAY_FROZEN]
	var end := _today_index if _week[_today_index]["state"] == DailyStore.DAY_LIT else _today_index - 1
	if end < 0 or not keeps.has(_week[end]["state"]):
		return Vector2i(-1, -1)
	var start := end
	while start > 0 and keeps.has(_week[start - 1]["state"]):
		start -= 1
	return Vector2i(start, _today_index)


func _process(delta: float) -> void:
	_time += delta
	_flame.scale = Vector2(1.0, 1.0 + 0.035 * sin(_time * TAU / 1.6))
	_flame.rotation = deg_to_rad(1.5) * sin(_time * TAU / 1.6 + 1.1)
	_halo.modulate.a = 0.75 + 0.25 * sin(_time * TAU / 3.0)
	var wobble := not _solved and _treasure_day == TREASURE_DAYS - 1
	_chest.rotation = deg_to_rad(4.0) * sin(_time * TAU / 0.5) * maxf(sin(_time * TAU / 2.2), 0.0) if wobble else 0.0
	for index: int in _day_flames.size():
		var flame := _day_flames[index]
		if flame == null or not is_instance_valid(flame):
			continue
		match flame.get_meta("state"):
			DailyStore.DAY_LIT:
				flame.scale = Vector2(1.0, 1.0 + 0.04 * sin(_time * TAU / 1.6 + index * 1.3))
			DailyStore.DAY_TODAY:
				flame.modulate.a = 0.8 + 0.2 * sin(_time * TAU / 1.4)
	if floori(_time * 30.0) != floori((_time - delta) * 30.0):
		_bar.queue_redraw()
		_crown_track.queue_redraw()
	if _crown_glow.visible:
		_crown_glow.modulate.a = 0.6 + 0.4 * sin(_time * TAU / 1.6)


# --- Helpers ----------------------------------------------------------------

func _fit() -> void:
	var top := _px(TOP_GAP)
	var room := size.y - top - _px(BOTTOM_GAP)
	var fit := clampf(room / _px(CONTENT_HEIGHT), 0.5, 1.0)
	fit = minf(fit, size.x / _px(DESIGN_WIDTH)) if size.x > 0.0 else fit
	_canvas.scale = Vector2(fit, fit)
	_canvas.position = Vector2((size.x - _px(DESIGN_WIDTH) * fit) * 0.5, top)
	_spread(maxf(room / K - CONTENT_HEIGHT, 0.0) if fit >= 1.0 else 0.0)
	# The design's sun glow: 320 across at (170, -120), softly blurred.
	var sun_size := _px(500) * fit
	_sun.size = Vector2(sun_size, sun_size)
	_sun.position = _canvas.position + Vector2(_px(80), _px(-210)) * fit


func _spread(extra: float) -> void:
	var total := 0.0
	for weight: float in GAP_WEIGHTS:
		total += weight
	var unit := minf(extra / (total + 0.5), GAP_GROW_MAX)
	for child: Node in _canvas.get_children():
		if not child is Control:
			continue
		var part := child as Control
		if not part.has_meta("base_y"):
			part.set_meta("base_y", part.position.y)
		var base: float = part.get_meta("base_y")
		var shift := 0.0
		for index: int in GAP_STARTS.size():
			if base >= _px(GAP_STARTS[index]):
				shift += GAP_WEIGHTS[index] * unit
		part.position.y = base + _px(shift)
	var grown := 0.0
	for weight: float in GAP_WEIGHTS:
		grown += weight * unit
	_canvas.size.y = _px(CONTENT_HEIGHT + grown)


## Cards slide up 24 px and fade in, one after another.
func _play_entrance() -> void:
	var index := 0
	for child: Node in _canvas.get_children():
		if not child is Control:
			continue
		var part := child as Control
		if part.position.y < _px(70):
			continue
		var end_y := part.position.y
		part.modulate.a = 0.0
		part.position.y = end_y + _px(24)
		var tween := part.create_tween().set_parallel()
		var delay := 0.03 * index
		tween.tween_property(part, "modulate:a", 1.0, 0.35).set_delay(delay)
		tween.tween_property(part, "position:y", end_y, 0.35).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		index += 1
	_shine.start(1.0)


## A white card (night blue in dark mode) with a hairline edge, the
## design's This Week and Today's Puzzle.
func _add_surface(card: GradientCard, x: float, y: float, w: float, h: float) -> void:
	card.literal = true
	card.vertical = true
	card.setup(_c(SURFACE_TOP), _c(SURFACE_BOTTOM), _c(SURFACE_EDGE), _px(26), maxf(_px(1), 2.0))
	_place(card, x, y, w, h, _canvas)


func _card(top: Color, bottom: Color, edge: Color, corner: float, edge_width: float) -> GradientCard:
	var card := GradientCard.new()
	card.literal = true
	card.vertical = true
	card.setup(top, bottom, edge, _px(corner), maxf(_px(edge_width), 2.0))
	return card


## Sizes [param pill] to hug [param label] with the given padding.
func _layout_pill(pill: Panel, label: Label, pad_x: float, pad_y: float) -> void:
	label.reset_size()
	pill.size = label.size + Vector2(_px(pad_x), _px(pad_y)) * 2.0
	label.position = Vector2(_px(pad_x), _px(pad_y))


static func _flat_box(fill: Color, edge: Color, corner: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(maxi(roundi(K), 2) if edge.a > 0.0 else 0)
	box.set_corner_radius_all(roundi(corner * K))
	box.anti_aliasing = true
	return box


static func _px(design: float) -> float:
	return design * K


static func _c(pair: Variant) -> Color:
	if pair is Color:
		return pair
	return pair[0] if Palette.is_light else pair[1]


func _text(label: Label, weight: int, font_size: float, color: Variant, spacing: float = 0.0) -> Label:
	label.add_theme_font_override("font", GameTheme.font(weight, roundi(spacing * K)))
	label.add_theme_font_size_override("font_size", roundi(font_size * K))
	label.add_theme_color_override("font_color", _c(color))
	label.add_theme_constant_override("line_spacing", 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _at(label: Label, x: float, y: float, parent: Control) -> Label:
	label.position = Vector2(_px(x), _px(y))
	if label.get_parent() == null:
		parent.add_child(label)
	label.reset_size()
	return label


func _right_label(label: Label, right: float) -> void:
	label.reset_size()
	label.position.x = _px(right) - label.size.x


func _center_label(label: Label, left: float, width: float) -> void:
	label.reset_size()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position.x = _px(left)
	label.size.x = _px(width)


func _place(node: Control, x: float, y: float, w: float, h: float, parent: Control) -> Control:
	if node.get_parent() == null:
		parent.add_child(node)
	node.position = Vector2(_px(x), _px(y))
	node.size = Vector2(_px(w), _px(h))
	return node


func _art(texture: Texture2D, w: float, h: float) -> TextureRect:
	var art := TextureRect.new()
	art.texture = texture
	art.custom_minimum_size = Vector2(_px(w), _px(h))
	return _fit_art(art)


func _fit_art(art: TextureRect) -> TextureRect:
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if art.stretch_mode != TextureRect.STRETCH_SCALE:
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art


static func _gradient_texture(from: Color, to: Color, vertical: bool, middle: Color = Color.TRANSPARENT, middle_at: float = 0.5) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, from)
	gradient.set_color(1, to)
	if middle.a > 0.0:
		gradient.add_point(middle_at, middle)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 4 if vertical else 256
	texture.height = 256 if vertical else 4
	texture.fill_from = Vector2(0, 0)
	texture.fill_to = Vector2(0, 1) if vertical else Vector2(1, 0)
	return texture


static func _radial_texture(color: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, color)
	gradient.set_color(1, Color(color, 0.0))
	gradient.add_point(0.45, Color(color, color.a * 0.75))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


static func _round_rect(canvas: CanvasItem, rect: Rect2, color: Color, corner: float, filled: bool = true, width: float = 1.0) -> void:
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(roundi(corner))
	box.anti_aliasing = true
	if filled:
		box.bg_color = color
	else:
		box.draw_center = false
		box.border_color = color
		box.set_border_width_all(maxi(roundi(width), 1))
	canvas.draw_style_box(box, rect)


static func _rounded_points(rect: Rect2, corner: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var r := minf(corner, minf(rect.size.x, rect.size.y) * 0.5)
	var centers := [
		[rect.position + Vector2(rect.size.x - r, r), -PI * 0.5],
		[rect.end - Vector2(r, r), 0.0],
		[Vector2(rect.position.x + r, rect.end.y - r), PI * 0.5],
		[rect.position + Vector2(r, r), PI],
	]
	for corner_data: Array in centers:
		for step: int in 6:
			var angle: float = corner_data[1] + PI * 0.5 * step / 5.0
			points.append(corner_data[0] + Vector2(cos(angle), sin(angle)) * r)
	return points


## A rounded bar filled top to bottom from [param top] to [param bottom].
static func _vertical_rect(canvas: CanvasItem, rect: Rect2, top: Color, bottom: Color, corner: float) -> void:
	var points := _rounded_points(rect, corner)
	var colors := PackedColorArray()
	for point: Vector2 in points:
		colors.append(top.lerp(bottom, clampf((point.y - rect.position.y) / rect.size.y, 0.0, 1.0)))
	canvas.draw_polygon(points, colors)


## A rounded bar filled left to right from [param left] to [param right].
static func _horizontal_rect(canvas: CanvasItem, rect: Rect2, left: Color, right: Color, corner: float) -> void:
	var points := _rounded_points(rect, corner)
	var colors := PackedColorArray()
	for point: Vector2 in points:
		colors.append(left.lerp(right, clampf((point.x - rect.position.x) / rect.size.x, 0.0, 1.0)))
	canvas.draw_polygon(points, colors)


func _month_day(key: String) -> String:
	return "%s %d" % [DailyDate.short_label(key).substr(0, 3).capitalize(), key.get_slice("-", 2).to_int()]


## "Fri · Dec 11", the date pill's text.
static func _short_date(key: String) -> String:
	var long := DailyDate.long_label(key)
	return "%s · %s %d" % [long.substr(0, 3), DailyDate.short_label(key).substr(0, 3).capitalize(), key.get_slice("-", 2).to_int()]
