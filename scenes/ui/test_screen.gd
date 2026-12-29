class_name TestScreen
extends Control
## TEMPORARY (debug builds only, opened from Settings > TEST SCREEN): one
## place to open every screen, pop-up, level and chest for testing.
## Levels play as a sandbox (GameScreen.test_mode): nothing is saved. Chest
## and skin tests save nothing either. Remove this file, its button in
## SettingsPanel and the TEST lines in Main when testing is done.
##
## While a screen or level it opened is showing, a small TEST MENU chip
## stays at the bottom to come straight back here.

signal closed

## The pop-ups opened over a sandbox Level 1.
const POPUPS: Array[Array] = [
	["pause", "Pause"],
	["complete", "Level complete"],
	["complete_vault", "Complete: Vault"],
	["complete_master", "Complete: Master"],
	["out_of_moves", "Out of moves"],
	["bomb", "BOOM! (bomb)"],
	["burned", "BURNED! (fire)"],
	["achievement", "Achievement unlocked"],
	["achievement_one", "Achievement: one bronze"],
	["achievement_silver", "Achievement: silver"],
	["achievement_gold", "Achievement: gold + frame"],
	["hint_offer", "Hint offer"],
	["tip", "How to play tip"],
	["master_popup", "Master arrow pop-up"],
	["praise", "Praise word"],
]
const SCREENS: Array[Array] = [
	["splash", "Splash"],
	["home", "Home"],
	["profile", "Profile"],
	["customize", "Customize"],
	["achievements", "Achievements"],
	["daily", "Daily"],
	["daily_risk", "Daily: streak at risk (freeze held)"],
	["daily_no_freeze", "Daily: streak at risk (no freeze)"],
	["daily_protected", "Daily: streak protected"],
	["daily_crown", "Daily: 100-day Crown unlocked"],
	["vault", "Vault (real chests)"],
	["settings", "Settings"],
	["ranking", "Leaderboard"],
	["ranking_join", "Leaderboard: join"],
	["ranking_results", "Leaderboard: week results"],
	["ranking_offline", "Leaderboard: no internet"],
	["ranking_tier_0", "My tier: Bronze"],
	["ranking_tier_1", "My tier: Silver"],
	["ranking_tier_2", "My tier: Gold"],
	["ranking_tier_3", "My tier: Amethyst"],
	["ranking_tier_4", "My tier: Diamond"],
	["ranking_tier_5", "My tier: Legend"],
	["ranking_up_1", "Moved up to Silver"],
	["ranking_up_2", "Moved up to Gold"],
	["ranking_up_3", "Moved up to Amethyst"],
	["ranking_up_4", "Moved up to DIAMOND"],
	["ranking_up_5", "Moved up to LEGEND"],
	["ranking_stay_2", "Stayed in Gold"],
	["ranking_down_1", "Moved down to Silver"],
	["ranking_idle_1", "No points: down to Silver"],
]
## Taps that move the list more than this are drags, not presses.
const DRAG_SLOP := 10

var _main: Main
var _scroll := ScrollContainer.new()
var _list := VBoxContainer.new()
var _chip := Button.new()
var _scroll_at_press: int = 0


func setup(main: Main) -> void:
	_main = main


func _ready() -> void:
	name = "TestScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var background := ColorRect.new()
	background.color = Palette.BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	margin.add_theme_constant_override("margin_top", 60)
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	margin.add_child(column)
	var top := HBoxContainer.new()
	column.add_child(top)
	var title := Label.new()
	title.text = "TEST SCREEN"
	title.theme_type_variation = &"HeadingLabel"
	title.add_theme_font_size_override("font_size", 40)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var close_button := _button("CLOSE", close)
	close_button.mouse_filter = Control.MOUSE_FILTER_STOP
	top.add_child(close_button)
	var note := Label.new()
	note.text = "Temporary. Levels here are a sandbox: nothing is saved."
	note.add_theme_color_override("font_color", Palette.TEXT_TERTIARY)
	note.add_theme_font_size_override("font_size", 20)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	_scroll.add_child(_list)
	_build_chip()


## Fills the list (again on every open, so it follows the current theme).
func open() -> void:
	for child: Node in _list.get_children():
		child.queue_free()
	_section("LEVELS (SANDBOX)", _level_buttons())
	_section("NEW TWIST POP-UPS", _twist_popup_buttons())
	_section("POP-UPS", _popup_buttons())
	_section("SCREENS", _screen_buttons())
	_section("CHESTS (nothing saved)", _chest_buttons())
	_section("NEW ARROW SKIN POP-UPS", _skin_buttons())
	_section("CRASH REPORTS (Crashlytics; the app closes)", _crash_buttons())
	_chip.hide()
	show()
	get_parent().move_child(self, -1)


func close() -> void:
	hide()
	_chip.hide()
	closed.emit()


# --- Sections ------------------------------------------------------------------

func _section(heading: String, buttons: Array[Button]) -> void:
	var label := Label.new()
	label.text = heading
	label.theme_type_variation = &"OverlineLabel"
	label.add_theme_color_override("font_color", Palette.GOLD)
	label.custom_minimum_size.y = 46
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_list.add_child(label)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	_list.add_child(flow)
	for button: Button in buttons:
		flow.add_child(button)


func _level_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	var levels := _main.get_levels()
	for number: int in range(1, 6):
		buttons.append(_button("Level %d" % number, _play.bind(number)))
	for index: int in LevelSequence.TWIST_ORDER.size():
		var twist: String = LevelSequence.TWIST_ORDER[index]
		var number := levels.debut_level(index)
		buttons.append(_button("%s · %d" % [LevelData.TWIST_NAMES.get(twist, twist), number], _play.bind(number)))
	buttons.append(_button("First merge · %d" % levels.first_merge_level(), _play.bind(levels.first_merge_level())))
	buttons.append(_button("First master · %d" % levels.first_master_level(), _play.bind(levels.first_master_level())))
	for number: int in range(1, 1000):
		if levels.is_extreme(number):
			buttons.append(_button("First EXTREME · %d" % number, _play.bind(number)))
			break
	buttons.append(_button("Next real level · %d" % _main.get_progress().get_next_level_number(), _play.bind(_main.get_progress().get_next_level_number())))
	return buttons


func _twist_popup_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for twist: String in LevelSequence.TWIST_ORDER:
		buttons.append(_button(LevelData.TWIST_NAMES.get(twist, twist), _popup.bind("twist:" + twist)))
	buttons.append(_button("Rock arrows", _popup.bind("twist:" + LevelData.TWIST_ROCKS)))
	return buttons


func _popup_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for entry: Array in POPUPS:
		buttons.append(_button(entry[1], _popup.bind(entry[0])))
	return buttons


func _screen_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for entry: Array in SCREENS:
		buttons.append(_button(entry[1], _screen.bind(entry[0])))
	return buttons


func _chest_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	var prizes: Array[Dictionary] = VaultTrack.collection()
	prizes.append(VaultTrack.WALLET_PRIZE)
	for entry: Dictionary in prizes:
		var label := "%s (%s)" % [entry["name"], VaultTrack.KIND_LABELS.get(entry["kind"], entry["kind"])] if VaultTrack.KIND_LABELS.has(entry["kind"]) else String(entry["name"])
		buttons.append(_button(label, func() -> void: _main._show_test_chest(String(entry["id"]))))
	return buttons


## Crashes on purpose, to check reports reach Crashlytics (they are sent at
## the next start). Also a script error, sent at once as a non-fatal report.
func _crash_buttons() -> Array[Button]:
	return [
		_button("Script error (non-fatal)", func() -> void:
			Analytics.watch_errors()
			push_error("Test script error from the Test screen")),
		_button("Java crash", Analytics.test_crash),
		_button("Engine crash (C++)", func() -> void: OS.crash("Chain Escape test engine crash (Test screen)")),
	]


func _skin_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for theme: Dictionary in ArrowTheme.THEMES:
		if theme.has("icon") and not ArrowTheme.is_shop(theme):
			buttons.append(_button(String(theme.get("name", theme["id"])), func() -> void: _main._show_test_skin_popup(String(theme["id"]))))
	return buttons


# --- Actions -------------------------------------------------------------------

## A sandbox level; the chip brings this screen back.
func _play(number: int) -> GameScreen:
	_leave()
	return _main.show_test_level(number)


## Opens [param kind] over a sandbox Level 1 (its How to play tip closed
## first, so the pop-up stands alone).
func _popup(kind: String) -> void:
	var game := _play(1)
	if game == null:
		return
	await get_tree().process_frame
	game.get_board_view().finish_intro()
	await get_tree().create_timer(0.3).timeout
	if not is_instance_valid(game):
		return
	if game.get_twist_popup().visible:
		game.get_twist_popup().get_got_it_button().pressed.emit()
		await get_tree().create_timer(0.35).timeout
	var progress := Vector2i(3, 12)
	match kind:
		"pause":
			game.pause()
		"complete":
			game.get_complete_panel().open(56, 6, 0, false, false, 3, "", 5, 1240, 48.0)
			game.get_complete_panel().set_vault_progress(56)
		"complete_vault":
			game.get_vault_cleared().open(60, 3, 3, 61.0, 9, 5)
		"complete_master":
			game.get_complete_panel().open(50, 14, 1, false, true, 2, "", 5, 1240, 95.0)
			game.get_complete_panel().set_vault_progress(50)
		"out_of_moves":
			game.get_out_of_moves_panel().open(true, progress)
		"bomb":
			game.get_out_of_moves_panel().open_exploded(progress)
		"burned":
			game.get_out_of_moves_panel().open_burned(progress)
		"achievement", "achievement_one", "achievement_silver", "achievement_gold":
			var ids: Dictionary = {"achievement": ["first_key", "locksmith"], "achievement_one": ["first_key"], "achievement_silver": ["master_locksmith"], "achievement_gold": ["ruby_keeper"]}
			var earned: Array[Dictionary] = []
			for definition: Dictionary in AchievementTracker.DEFINITIONS:
				if definition["id"] in ids[kind]:
					earned.append(definition)
			game.get_achievement_panel().open(earned, _main.get_achievements(), "Level 2")
		"hint_offer":
			game.get_hint_offer().open(3, true)
		"tip":
			game.get_twist_popup().open_tip("Tap an arrow to send it off the board.")
		"master_popup":
			var master := LevelData.new()
			master.is_first_master = true
			game.get_twist_popup().open(master)
		"praise":
			game.get_praise_popup().show_praise("PERFECT!")
		_:
			if kind.begins_with("twist:"):
				var level := LevelData.new()
				level.new_twist = kind.trim_prefix("twist:")
				level.twists = PackedStringArray([level.new_twist])
				game.get_twist_popup().open(level)


func _screen(kind: String) -> void:
	_leave()
	match kind:
		"splash":
			_main.show_splash()
		"home":
			_main.show_home()
		"profile":
			_main.show_profile()
		"customize":
			_main.show_customize()
		"achievements":
			_main.show_achievements()
		"daily":
			_main.show_daily()
		"daily_risk", "daily_no_freeze", "daily_protected", "daily_crown":
			_main.show_daily()
			var daily := _main.get_current_screen() as DailyScreen
			if daily != null:
				var page := {
					"daily_risk": DailyPopup.Page.RISK,
					"daily_no_freeze": DailyPopup.Page.NO_FREEZE,
					"daily_protected": DailyPopup.Page.PROTECTED,
					"daily_crown": DailyPopup.Page.CROWN,
				}[kind] as DailyPopup.Page
				daily.get_popup().test_open(_sample_daily(kind != "daily_no_freeze"), _main.get_today(), page)
		"vault":
			_main.show_home()
			_main.open_vault()
		"settings":
			_main.open_settings()
		_:
			_main.show_test_leaderboard(kind)


## A throwaway Daily record (its own file, the real one untouched): a 19-day
## run that ended the day before yesterday, yesterday missed.
func _sample_daily(with_freeze: bool) -> DailyStore:
	var path := "user://test_daily_sample.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var store := DailyStore.new(path)
	var today := _main.get_today()
	for back: int in range(20, 1, -1):
		store.record_solve(DailyDate.add_days(today, -back), 0)
	store._freezes = 1 if with_freeze else 0
	return store


## Hides the list and leaves the chip to come back.
func _leave() -> void:
	hide()
	_chip.show()
	get_parent().move_child(_chip, -1)


# --- Look ------------------------------------------------------------------------

func _build_chip() -> void:
	_chip.text = "TEST MENU"
	_chip.name = "TestMenuChip"
	_style(_chip, 18)
	_chip.modulate.a = 0.85
	_chip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_chip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_chip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_chip.offset_bottom = -8
	_chip.pressed.connect(open)
	_chip.hide()
	# A sibling, so it stays when this screen hides.
	_add_chip.call_deferred()


func _add_chip() -> void:
	if _chip.get_parent() == null and get_parent() != null:
		get_parent().add_child(_chip)


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	_style(button, 22)
	# Drags pass through to the list, so it scrolls; a press that moved the
	# list is a drag, not a tap.
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.button_down.connect(func() -> void: _scroll_at_press = _scroll.scroll_vertical)
	button.pressed.connect(func() -> void:
		if absi(_scroll.scroll_vertical - _scroll_at_press) <= DRAG_SLOP:
			if _main != null and _main.get_feedback() != null:
				_main.get_feedback().play(Feedback.Sound.BUTTON)
			action.call())
	return button


func _style(button: Button, font_size: int) -> void:
	button.add_theme_font_size_override("font_size", font_size)
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.SOFT_BUTTON
	box.set_corner_radius_all(GameTheme.BUTTON_RADIUS)
	box.border_color = Color(Palette.GOLD, 0.6)
	box.set_border_width_all(2)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	for state: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, box)
