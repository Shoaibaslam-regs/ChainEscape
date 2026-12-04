extends TestSuite
## App entry point, screen navigation, overlays and level progression.

const MAIN_SCENE_PATH := "res://scenes/main/main.tscn"
## Completion panel appears after this delay (GameScreen.COMPLETE_DELAY_SECONDS).
const COMPLETE_WAIT := GameScreen.COMPLETE_DELAY_SECONDS + 0.15

var _paths: PackedStringArray = []


## Boots Main with throwaway save files so the player's data is untouched.
func _boot(name: String) -> Main:
	var main := (load(MAIN_SCENE_PATH) as PackedScene).instantiate() as Main
	_paths = PackedStringArray([temp_save_path(name), temp_save_path(name + "_settings"), temp_save_path(name + "_achievements"), temp_save_path(name + "_daily"), temp_save_path(name + "_weekly"), temp_save_path(name + "_hints"), temp_save_path(name + "_profile")])
	main.save_path = _paths[0]
	main.settings_path = _paths[1]
	main.achievements_path = _paths[2]
	main.daily_path = _paths[3]
	main.weekly_path = _paths[4]
	main.hints_path = _paths[5]
	main.profile_path = _paths[6]
	main.level_cache_dir = ""
	main.daily_date_override = "2026-11-24"
	tree.root.add_child(main)
	await wait_frames(1)
	return main


## Same files as the last _boot (simulates relaunching the app).
func _relaunch() -> Main:
	var main := (load(MAIN_SCENE_PATH) as PackedScene).instantiate() as Main
	main.save_path = _paths[0]
	main.settings_path = _paths[1]
	main.achievements_path = _paths[2]
	main.daily_path = _paths[3]
	main.weekly_path = _paths[4]
	main.hints_path = _paths[5]
	main.profile_path = _paths[6]
	main.level_cache_dir = ""
	main.daily_date_override = "2026-11-24"
	tree.root.add_child(main)
	await wait_frames(1)
	return main


func _open_game(main: Main) -> GameScreen:
	main.show_game()
	await wait_frames(1)
	return main.get_current_screen() as GameScreen


func _clear_level(game: GameScreen) -> bool:
	var cleared := tap_clear(game.get_board_view())
	await wait_seconds(COMPLETE_WAIT)
	return cleared


func _shutdown(main: Main, delete_files: bool = true) -> void:
	main.queue_free()
	await wait_frames(1)
	if delete_files:
		for path: String in _paths:
			remove_file(path)


func test_main_scene_is_configured() -> void:
	var configured: String = ProjectSettings.get_setting("application/run/main_scene", "")
	check_eq(configured, MAIN_SCENE_PATH, "run/main_scene")
	check(not ProjectSettings.get_setting("application/config/quit_on_go_back", true), "app handles Android back itself")


func test_splash_home_game_and_back_home() -> void:
	var main: Main = await _boot("flow_nav")
	var splash := main.get_current_screen() as SplashScreen
	check(splash != null, "starts on the splash")
	if splash != null:
		splash.skip()
		await wait_frames(1)
	var home := main.get_current_screen() as HomeScreen
	check(home != null, "splash hands over to Home")
	if home != null:
		check_eq(home.get_level_text(), "LEVEL 1  ·  VAULT IN %d" % (LevelSequence.FIRST_CHALLENGE_LEVEL - 1), "Play shows the next level and countdown")
		home.get_play_button().pressed.emit()
		await wait_frames(1)
	var game := main.get_current_screen() as GameScreen
	check(game != null, "Play opens the game")
	if game != null:
		check_eq(game.get_level_number(), 1, "new player starts at level 1")
		check(game.get_board_view().get_board() != null, "level 1 board shown")
		game.get_pause_panel().home_requested.emit()
		await wait_frames(1)
		check(main.get_current_screen() is HomeScreen, "Home from the pause menu")
	await _shutdown(main)


func test_clearing_level_shows_complete_then_next() -> void:
	var main: Main = await _boot("flow_next")
	var game: GameScreen = await _open_game(main)
	check(not game.get_complete_panel().visible, "no completion panel while playing")
	check(await _clear_level(game), "level 1 cleared via taps")
	check_eq(game.get_state(), GameScreen.State.COMPLETE, "complete state")
	check(game.get_complete_panel().visible, "completion panel shown")
	check_eq(game.get_complete_panel().get_title_text(), "LEVEL 1 CLEARED", "title")
	check(game.get_complete_panel().is_reward_shown(), "the REWARD card is shown")
	check_eq(main.get_progress().get_highest_completed_level(), 1, "completion recorded")
	check_eq(game.get_complete_panel().get_stars(), 3, "clean solve shows 3 stars")
	var seal := game.get_complete_panel().get_seal()
	check(not seal.is_unlocked() and seal.visible_link_count() == UnlockSeal.LINK_COUNT, "lock starts chained")
	await wait_seconds(CompletePanel.BURST_AT + 0.1)
	check(game.get_complete_panel().get_fx().is_bursting(), "confetti bursts as the lock breaks")
	await wait_seconds(UnlockSeal.duration() + 0.3)
	check(seal.is_unlocked() and seal.visible_link_count() == 0, "lock opened and the chain fell away")
	check_eq(main.get_feedback().last_sound, Feedback.Sound.PRAISE, "the stars chime as they land")
	await wait_seconds(1.6)
	check_eq(game.get_complete_panel().get_points_text(), "+5 POINTS", "a first clear earns 5 points, counted up")
	check_eq(main.get_progress().get_stars(1), 3, "3 stars saved for level 1")
	check_eq(game.get_complete_panel().get_upcoming_text(), "NEXT VAULT IN %d" % (LevelSequence.FIRST_CHALLENGE_LEVEL - 1), "countdown to the first vault")
	game.get_complete_panel().get_retry_button().visible = true
	game.get_complete_panel().get_retry_button().pressed.emit()
	await wait_seconds(0.3)
	check(await _clear_level(game), "level 1 cleared again")
	await wait_seconds(CompletePanel.BURST_AT + 2.5)
	check_eq(game.get_complete_panel().get_points_text(), "", "a replay earns no points, so no points pill")
	game.get_complete_panel().get_next_button().pressed.emit()
	check_eq(game.get_level_number(), 2, "Next opens level 2")
	check(not game.get_complete_panel().visible, "panel closed")
	await _shutdown(main, false)

	var relaunched: Main = await _relaunch()
	var resumed: GameScreen = await _open_game(relaunched)
	check_eq(resumed.get_level_number(), 2, "progress persisted across launches")
	await _shutdown(relaunched)


func test_retry_for_three_stars() -> void:
	var main: Main = await _boot("flow_retry")
	var game: GameScreen = await _open_game(main)
	check(await _clear_level(game), "clean clear")
	check(not game.get_complete_panel().get_retry_button().visible, "no retry link with 3 stars")
	await _shutdown(main, false)
	var again: Main = await _relaunch()
	var replay: GameScreen = await _open_game(again)
	await _start_generated_level(replay, 10)
	check(_tap_wrong(replay), "one wrong move")
	check(await _clear_level(replay), "cleared with a wrong move")
	var panel := replay.get_complete_panel()
	check_eq(panel.get_stars(), 2, "2 stars")
	check(panel.get_retry_button().visible, "retry link offered")
	panel.get_retry_button().pressed.emit()
	await wait_frames(1)
	while replay.get_achievement_panel().visible:
		replay.get_achievement_panel().get_continue_button().pressed.emit()
		await wait_frames(1)
	check_eq(replay.get_level_number(), 10, "the same level starts again")
	check_eq(replay.get_state(), GameScreen.State.PLAYING, "ready to play")
	check(await _clear_level(replay), "cleared cleanly this time")
	check_eq(again.get_progress().get_stars(10), 3, "best stars now 3")
	await _shutdown(again)


func test_level_complete_home_button() -> void:
	var main: Main = await _boot("flow_complete_home")
	var game: GameScreen = await _open_game(main)
	check(await _clear_level(game), "level cleared")
	var home_button := game.get_complete_panel().get_node("%HomeButton") as Button
	check(home_button != null and home_button.visible, "Home button on Level complete")
	home_button.pressed.emit()
	await wait_frames(1)
	# Achievements (if any) show first; otherwise the game screen is already gone.
	while is_instance_valid(game) and game.get_achievement_panel().visible:
		game.get_achievement_panel().get_continue_button().pressed.emit()
		await wait_frames(1)
	check(main.get_current_screen() is HomeScreen, "Home button returns Home")
	await _shutdown(main)


func test_first_chain_shows_achievement_before_next_level() -> void:
	var main: Main = await _boot("flow_achievement")
	var game: GameScreen = await _open_game(main)
	game.play_level(3)
	check(await _clear_level(game), "level 3 (first dependency) cleared")
	check_eq(game.get_chains_broken(), 1, "one chain broken")
	game.get_complete_panel().get_next_button().pressed.emit()
	check_eq(game.get_state(), GameScreen.State.ACHIEVEMENT, "achievement shown first")
	check_eq(game.get_achievement_panel().get_title_text(), "FIRST KEY", "First Key unlocked")
	check_eq(game.get_level_number(), 3, "still on level 3 behind the panel")
	game.get_achievement_panel().get_continue_button().pressed.emit()
	check_eq(game.get_level_number(), 4, "continue goes to the next level")
	check(not game.get_achievement_panel().visible, "panel closed")
	check(main.get_achievements().is_unlocked("first_key"), "saved")
	await _shutdown(main)


func test_sounds_for_level_start_and_arrow_release() -> void:
	var main: Main = await _boot("flow_sounds")
	var game: GameScreen = await _open_game(main)
	check_eq(main.get_feedback().last_sound, Feedback.Sound.LEVEL_START, "level start sound when a level opens")
	var view := game.get_board_view()
	view.finish_intro()
	var board := view.get_board()
	for arrow: Arrow in board.get_arrows():
		if board.can_exit(arrow.id):
			view.tap_at(view.cell_to_local(arrow.cell))
			break
	check_eq(main.get_feedback().last_sound, Feedback.Sound.EXIT, "arrow release sound on exit")
	game.restart()
	check_eq(main.get_feedback().last_sound, Feedback.Sound.LEVEL_START, "restart plays the level start sound too")
	await _shutdown(main)


func test_quick_releases_show_praise() -> void:
	var main: Main = await _boot("flow_praise")
	var game: GameScreen = await _open_game(main)
	game.get_board_view().finish_intro()
	check(tap_clear(game.get_board_view()), "level 1's three arrows released in a quick run")
	check_eq(game.get_release_streak().get_count(), 3, "streak of three")
	check(game.get_praise_popup().visible, "praise shown")
	check_eq(game.get_praise_popup().text, "Nice!", "Nice! for three quick releases")
	check(game.get_praise_popup().get_font_size() <= PraisePopup.MAX_FONT_SIZE, "a small word, not a big banner")
	check_eq(main.get_feedback().last_sound, Feedback.Sound.PRAISE, "praise sparkle played")
	game.get_praise_popup().show_praise("UNSTOPPABLE!")
	await wait_frames(2)
	var popup := game.get_praise_popup()
	var word_width := popup.get_theme_font("font").get_string_size("UNSTOPPABLE!", HORIZONTAL_ALIGNMENT_LEFT, -1, popup.get_font_size()).x
	check(word_width <= game.get_viewport_rect().size.x, "long praise words shrink to fit (%d px)" % word_width)
	await _shutdown(main)


func test_wrong_tap_breaks_streak() -> void:
	var main: Main = await _boot("flow_streak_break")
	var game: GameScreen = await _open_game(main)
	var view := game.get_board_view()
	view.finish_intro()
	var board := view.get_board()
	for arrow: Arrow in board.get_arrows():
		if board.can_exit(arrow.id):
			view.tap_at(view.cell_to_local(arrow.cell))
			break
	check_eq(game.get_release_streak().get_count(), 1, "one release")
	for arrow: Arrow in board.get_arrows():
		if not board.can_exit(arrow.id):
			view.tap_at(view.cell_to_local(arrow.cell))
			break
	check_eq(game.get_release_streak().get_count(), 0, "wrong tap resets the streak")
	await _shutdown(main)


func test_twist_debut_popup_over_board() -> void:
	var main: Main = await _boot("flow_vault")
	var game: GameScreen = await _open_game(main)
	game.play_level(LevelSequence.FIRST_CHALLENGE_LEVEL)
	check_eq(game.get_state(), GameScreen.State.INTRO, "waiting for the twist pop-up")
	check(game.get_board_view().visible, "the board is shown first")
	check(not game.get_twist_popup().visible, "pop-up waits for the arrows to land")
	game.get_board_view().finish_intro()
	var popup := game.get_twist_popup()
	check(popup.visible, "pop-up rises over the board once the arrows land")
	check_eq(popup.get_overline_text(), "NEW TWIST", "new twist")
	check_eq(popup.get_title_text(), "DOUBLE LOCKS", "named")
	var all_text := popup.get_all_text().to_lower()
	check_eq(all_text.count("double lock"), 1, "the twist's name is said once (%s)" % all_text)
	check_eq(popup.get_demos().size(), 1, "its demo is on the stage")
	await wait_seconds(1.0)
	check(is_equal_approx(popup.get_demos()[0].scale.x, 1.0), "the demo has popped in to full size")
	check(popup.get_demos()[0].is_playing(), "and plays by itself")
	popup.get_got_it_button().pressed.emit()
	check_eq(game.get_state(), GameScreen.State.PLAYING, "GOT IT starts play")
	check(await _clear_level(game), "challenge cleared")
	check_eq(game.get_complete_panel().get_seal_text(), "VAULT SEAL", "vault seal")
	check_eq(main.get_achievements().get_stat(AchievementTracker.STAT_VAULT_CHALLENGES), 1, "challenge counted")
	# Practice level: same twist, but the player is never told again. (Not an
	# INSANE one: that would explain rock arrows the first time.)
	var practice := LevelSequence.FIRST_CHALLENGE_LEVEL + 1
	while main.get_levels().is_extreme(practice):
		practice += 1
	game.play_level(practice)
	game.get_board_view().finish_intro()
	check_eq(game.get_state(), GameScreen.State.PLAYING, "no pop-up on practice levels")
	check(game.get_current_level().has_twist(LevelData.TWIST_DOUBLE_LOCKS), "practice uses the new twist")
	await wait_frames(2)
	var status_row := game.get_node("Margin/Layout/StatusRow") as Control
	check(status_row.get_global_rect().size.x <= game.get_viewport_rect().size.x, "status row fits the screen")
	await _shutdown(main)


func test_every_twist_demo_solves_itself() -> void:
	for twist: String in LevelData.TWIST_NAMES.keys() + [TwistDemo.MASTER]:
		var board := TwistDemo.board_for(twist)
		for cell: Vector2i in TwistDemo.TAPS[twist]:
			var arrow := board.get_arrow_at(cell)
			check(arrow != null, "%s: an arrow to tap at %s" % [twist, cell])
			if arrow != null:
				board.try_exit(arrow.id)
		check(board.is_cleared(), "%s: the demo frees every arrow" % twist)


func test_first_merge_level_popup() -> void:
	var main: Main = await _boot("flow_merge")
	var game: GameScreen = await _open_game(main)
	game.play_level(main.get_levels().first_merge_level())
	game.get_board_view().finish_intro()
	var popup := game.get_twist_popup()
	check(popup.visible, "pop-up on the first merge")
	check_eq(popup.get_overline_text(), "TWISTS COMBINED", "combined")
	check_eq(popup.get_entry_names(), PackedStringArray(["Double locks", "Walls"]), "both rules shown")
	main.handle_back()
	check_eq(game.get_state(), GameScreen.State.PLAYING, "back dismisses the pop-up")
	await _shutdown(main)


func test_master_level_release_completes() -> void:
	var main: Main = await _boot("flow_master")
	var game: GameScreen = await _open_game(main)
	game.play_level(50)
	check_eq(game.get_state(), GameScreen.State.INTRO, "first master level gets a pop-up")
	var view := game.get_board_view()
	view.finish_intro()
	check(game.get_twist_popup().get_entry_names().has("Master arrow"), "pop-up explains the master arrow")
	game.get_twist_popup().get_got_it_button().pressed.emit()
	var board := view.get_board()
	var master_id := board.get_master_id()
	while not board.can_exit(master_id):
		var progressed := false
		for arrow: Arrow in board.get_arrows():
			if arrow.id != master_id and board.can_exit(arrow.id):
				view.tap_at(view.cell_to_local(arrow.cell))
				progressed = true
				break
		check(progressed, "can work toward the master")
		if not progressed:
			break
	var remaining := board.arrow_count()
	check(remaining > 1, "arrows still on the board when the master is free (%d)" % remaining)
	view.tap_at(view.cell_to_local(board.get_arrow(master_id).cell))
	check(board.is_cleared(), "master release clears the board")
	check(game.was_master_released(), "release noted")
	await wait_seconds(COMPLETE_WAIT)
	check_eq(game.get_complete_panel().get_title_text(), "MASTER CLEAR", "master clear title")
	check_eq(game.get_complete_panel().get_seal_text(), "MASTER SEAL", "master seal")
	check(main.get_achievements().is_unlocked("master_escape"), "Master Escape unlocked")
	var panel := game.get_complete_panel()
	check(panel.get_global_rect().size.x <= game.get_viewport_rect().size.x + 1.0, "completion panel fits the screen with three chips")
	await _shutdown(main)


func test_home_rewards_card_and_achievements_screen() -> void:
	var main: Main = await _boot("flow_rewards")
	main.get_achievements().record_level_cleared(3, 0, true, false)
	main.get_progress().record_level_completed(27)
	main.show_home()
	await wait_frames(2)
	var home := main.get_current_screen() as HomeScreen
	check_eq(home.get_points_text(), "135 POINTS", "27 levels cleared = 135 points")
	check_eq(home.get_level_text(), "LEVEL 28  ·  VAULT IN %d" % (main.get_levels().challenge_level(1) - 28), "Play shows the countdown")
	main.get_progress().record_stars(1, 3)
	main.get_progress().record_stars(2, 2)
	main.show_home()
	await wait_frames(2)
	home = main.get_current_screen() as HomeScreen
	check_eq(home.get_stars_text(), "5", "total stars on Home")
	check_eq(home.get_rewards_text(), "2/%d" % AchievementTracker.DEFINITIONS.size(), "achievements unlocked (First Key, Chain Reaction)")
	check_eq(home.get_rank_text(), "KEYHOLDER", "135 points = Keyholder rank")
	check_eq(home.get_stats_line_text(), "135 POINTS ★ 5", "the card shows the name, then points and stars")
	check(not home.get_stats_line_text().contains("ACHIEVEMENTS"), "no achievements tracker on Home")
	check(home.is_breathing(), "hero art breathes gently")
	check(home.is_shining(), "Play button shine runs")
	# Measure at real phone proportions (the test window is square).
	var old_size := tree.root.size
	tree.root.size = Vector2i(720, 1280)
	await wait_frames(3)
	var top := (home.get_node("%SettingsButton") as Control).get_global_rect().position.y
	var bottom := home.get_weekly_button().get_global_rect().end.y
	check(top >= 24.0, "Home top on screen with margin (%d)" % top)
	check(bottom <= 1280.0 - 24.0, "Home fits a 16:9 phone (cards end at %d)" % bottom)
	check(home.find_child("Dock", true, false) == null and home.find_child("ThemesButton", true, false) == null, "no duplicate Achievements / Themes buttons")
	check(not home.get_node("%PointsLabel").text.contains("ACHIEVEMENTS"), "Home keeps only points and stars (achievements live on Profile)")
	tree.root.size = old_size
	await wait_frames(2)
	home.get_view_all_button().pressed.emit()
	await wait_frames(1)
	var profile := main.get_current_screen() as ProfileScreen
	check(profile != null, "the player card opens Profile")
	profile.get_achievements_button().pressed.emit()
	await wait_frames(1)
	var screen := main.get_current_screen() as AchievementsScreen
	check(screen != null, "Profile opens the Achievements screen")
	if screen != null:
		check_eq(screen.get_row_count(), AchievementTracker.DEFINITIONS.size(), "every achievement listed")
		await wait_frames(2)
		var blocking := screen.get_list_controls().filter(func(c: Control) -> bool: return c.mouse_filter == Control.MOUSE_FILTER_STOP)
		check(blocking.is_empty(), "nothing in the list blocks drag-scrolling (%d blocking)" % blocking.size())
		check(screen.get_scroll().vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "no scrollbar, drag to scroll")
		main.handle_back()
		await wait_frames(1)
		check(main.get_current_screen() is ProfileScreen, "back returns to Profile")
		main.handle_back()
		await wait_frames(1)
		check(main.get_current_screen() is HomeScreen, "and back again returns Home")
	await _shutdown(main)


func test_profile_name_and_facebook() -> void:
	var main: Main = await _boot("flow_profile")
	var home := main.get_current_screen() as HomeScreen
	if home == null:
		(main.get_current_screen() as SplashScreen).skip()
		await wait_frames(2)
		home = main.get_current_screen() as HomeScreen
	check_eq(home.get_player_name_text(), ProfileStore.DEFAULT_NAME, "new players are called Player")
	home.get_view_all_button().pressed.emit()
	await wait_frames(2)
	var profile := main.get_current_screen() as ProfileScreen
	var old_size := tree.root.size
	tree.root.size = Vector2i(720, 1280)
	await wait_frames(3)
	var bottom := profile.get_facebook_button().get_global_rect().end.y
	var note_end := (profile.find_child("AccountNote", true, false) as Control).get_global_rect().end.y
	check(note_end <= 1280.0, "and the note under it (ends at %d)" % note_end)
	check(bottom <= 1280.0 - 40.0, "Profile fits a 16:9 phone, Facebook included (ends at %d)" % bottom)
	tree.root.size = old_size
	await wait_frames(2)
	# Name: cleaned, too short is refused.
	var edit := profile.get_name_edit()
	edit.text = "Amir  the Great!"
	edit.focus_exited.emit()
	check_eq(main.get_profile().player_name, "Amir the Great", "the name is tidied and saved")
	edit.text = "x"
	edit.focus_exited.emit()
	check_eq(main.get_profile().player_name, "Amir the Great", "a 1-letter name is refused")
	check_eq(edit.text, "Amir the Great", "and the field goes back to the saved name")
	check_eq(profile.get_name_note(), ProfileScreen.NAME_INVALID, "with a short explanation")
	# Facebook: not set up yet, so it says so.
	profile.get_facebook_button().pressed.emit()
	await wait_frames(2)
	check_eq(profile.get_account_note(), SocialLogin.COMING_SOON, "Facebook says coming soon")
	main.handle_back()
	await wait_frames(2)
	home = main.get_current_screen() as HomeScreen
	check_eq(home.get_player_name_text(), "Amir the Great", "Home shows the new name")
	await _shutdown(main, false)
	main = await _relaunch()
	check_eq(main.get_profile().player_name, "Amir the Great", "the name survives a relaunch")
	await _shutdown(main)


func test_twist_is_explained_the_first_time_it_is_met() -> void:
	var main: Main = await _boot("flow_first_meet")
	var game: GameScreen = await _open_game(main)
	var levels := main.get_levels()
	# An ordinary level (not a debut) that uses a twist the player never saw.
	var level_number := levels.debut_level(LevelSequence.TWIST_ORDER.find(LevelData.TWIST_SPINNERS)) + LevelSequence.PRACTICE_LEVELS + 1
	while not levels.twists_for_level(level_number).has(LevelData.TWIST_SPINNERS) or levels.get_level(level_number).new_twist != "":
		level_number += 1
	game.play_level(level_number)
	game.get_board_view().finish_intro()
	await wait_frames(2)
	check(game.get_twist_popup().visible, "level %d explains spinners the first time they appear" % level_number)
	check(game.get_twist_popup().get_entry_names().has(LevelData.TWIST_NAMES[LevelData.TWIST_SPINNERS]), "with the spinner entry")
	check(main.get_progress().has_seen_twist(LevelData.TWIST_SPINNERS), "and remembers it")
	game.get_twist_popup().get_got_it_button().pressed.emit()
	game.play_level(level_number)
	game.get_board_view().finish_intro()
	await wait_frames(2)
	check(not game.get_twist_popup().visible, "not again on the next meeting")
	await _shutdown(main)


func test_daily_challenge_flow() -> void:
	var main: Main = await _boot("flow_daily")
	(main.get_current_screen() as SplashScreen).skip()
	await wait_frames(1)
	var home := main.get_current_screen() as HomeScreen
	check_eq(home.get_daily_status(), "New puzzle", "Home shows a new daily puzzle")
	home.get_daily_button().pressed.emit()
	await wait_frames(1)
	var daily := main.get_current_screen() as DailyScreen
	check(daily != null, "Daily screen opens")
	check_eq(daily.get_streak_text(), "0-DAY STREAK", "no streak yet")
	await wait_frames(2)
	var layout := daily.get_node("Margin/Layout") as Control
	check(layout.get_combined_minimum_size().y <= daily.size.y - 80.0, "Daily screen fits a 16:9 phone (needs %d of %d px)" % [layout.get_combined_minimum_size().y, daily.size.y - 80.0])
	daily.get_play_button().pressed.emit()
	await wait_frames(1)
	var game := main.get_current_screen() as GameScreen
	check(game != null and game.is_daily(), "daily game")
	check_eq(game.get_current_level().layout, DailyChallenge.level_for("2026-11-24").layout, "today's board")
	check(await _clear_level(game), "daily solved")
	check_eq(game.get_complete_panel().get_title_text(), "DAILY SOLVED", "daily completion title")
	check_eq(game.get_complete_panel().get_seal_text(), "1-DAY STREAK", "streak chip")
	check(main.get_daily().is_solved("2026-11-24"), "result saved")
	check_eq(main.get_progress().get_highest_completed_level(), 0, "campaign progress untouched")
	game.get_complete_panel().get_next_button().pressed.emit()
	while game.get_state() == GameScreen.State.ACHIEVEMENT:
		game.get_achievement_panel().get_continue_button().pressed.emit()
	await wait_frames(1)
	daily = main.get_current_screen() as DailyScreen
	check(daily != null, "Done returns to the Daily screen")
	if daily != null:
		check_eq(daily.get_streak_text(), "1-DAY STREAK", "streak shown")
		check(daily.get_status_text().begins_with("Solved"), "solved status")
	main.show_home()
	await wait_frames(1)
	check_eq((main.get_current_screen() as HomeScreen).get_daily_status(), "Solved", "Home shows solved")
	await _shutdown(main)


func test_double_tap_continue_navigates_once() -> void:
	var main: Main = await _boot("flow_double_tap")
	var game: GameScreen = await _open_game(main)
	game.play_level(3)
	check(await _clear_level(game), "cleared")
	game.get_complete_panel().get_next_button().pressed.emit()
	check_eq(game.get_state(), GameScreen.State.ACHIEVEMENT, "achievement shown")
	game.get_achievement_panel().get_continue_button().pressed.emit()
	check_eq(game.get_level_number(), 4, "continued to level 4")
	game.get_achievement_panel().get_continue_button().pressed.emit()
	check_eq(game.get_level_number(), 4, "a second tap does not skip another level")
	check_eq(game.get_state(), GameScreen.State.PLAYING, "and does not disturb the new level")
	await _shutdown(main)


## Taps a blocked (path or lock) arrow; returns false if none exists.
func _tap_wrong(game: GameScreen) -> bool:
	var view := game.get_board_view()
	var board := view.get_board()
	for arrow: Arrow in board.get_arrows():
		if not board.can_exit(arrow.id) and not board.is_locked(arrow.id) and not view.is_marked_wrong(arrow.id):
			view.tap_at(view.cell_to_local(arrow.cell))
			return true
	return false


func _start_generated_level(game: GameScreen, level_number: int) -> void:
	game.play_level(level_number)
	game.get_board_view().finish_intro()
	if game.get_twist_popup().visible:
		game.get_twist_popup().get_got_it_button().pressed.emit()


func test_three_wrong_moves_end_the_attempt() -> void:
	var main: Main = await _boot("flow_moves")
	var game: GameScreen = await _open_game(main)
	await _start_generated_level(game, 10)
	check_eq(game.get_move_budget().remaining(), 3, "three wrong moves allowed")
	check(_tap_wrong(game) and _tap_wrong(game), "two wrong taps")
	check_eq(game.get_move_budget().remaining(), 1, "one left")
	check_eq(game.get_state(), GameScreen.State.PLAYING, "still playing")
	check(_tap_wrong(game), "third wrong tap")
	check_eq(game.get_state(), GameScreen.State.OUT_OF_MOVES, "attempt over")
	await wait_seconds(BrokenKeyFx.duration() + 0.8)
	check(game.get_out_of_moves_panel().visible, "out of moves panel")
	check(game.get_out_of_moves_panel().get_watch_button().visible, "ad offered in development builds")
	var arrows := game.get_board_view().get_board().arrow_count()
	check_eq((game.get_out_of_moves_panel().get_node("%Progress") as ArrowProgress).get_count_text(), "0 / %d" % arrows, "shows how many arrows were freed")
	game.get_out_of_moves_panel().get_restart_button().pressed.emit()
	check_eq(game.get_state(), GameScreen.State.PLAYING, "restart plays again")
	check_eq(game.get_move_budget().remaining(), 3, "restart restores all moves")
	check(game.get_board_view().get_board().arrow_count() >= arrows, "board reset")
	await _shutdown(main)


func test_one_move_level() -> void:
	var main: Main = await _boot("flow_one_move")
	var game: GameScreen = await _open_game(main)
	var level := LevelSequence.MOVES_VARY_FROM
	while main.get_levels().moves_for(level) != 1:
		level += 1
	await _start_generated_level(game, level)
	check_eq(game.get_move_budget().limit, 1, "level %d allows a single wrong move" % level)
	check_eq(game.get_status_key_count(), 1, "only one key is shown")
	check(game.get_praise_popup().visible and game.get_praise_popup().text == "Only 1 move!", "the level announces it (%s)" % game.get_praise_popup().text)
	check(_tap_wrong(game), "one wrong tap")
	check_eq(game.get_state(), GameScreen.State.OUT_OF_MOVES, "and the attempt is over")
	# During the sad moment (before the card) the board takes no taps.
	var view := game.get_board_view()
	var board := view.get_board()
	var before := board.arrow_count()
	for arrow: Arrow in board.get_arrows():
		if board.can_exit(arrow.id):
			var at := view.cell_to_local(arrow.cell)
			view.press_at(at)
			view.release_at(at)
			break
	check_eq(board.arrow_count(), before, "no arrow is released behind the sad face")
	await wait_seconds(BrokenKeyFx.duration() + 0.8)
	game.get_out_of_moves_panel().get_restart_button().pressed.emit()
	await wait_frames(2)
	check(not game.get_board_view().input_locked, "a restart gives the board back")
	await _shutdown(main)


func test_watching_ad_grants_one_move() -> void:
	var main: Main = await _boot("flow_ad")
	var game: GameScreen = await _open_game(main)
	await _start_generated_level(game, 10)
	for tap: int in 3:
		_tap_wrong(game)
	check_eq(game.get_state(), GameScreen.State.OUT_OF_MOVES, "out of moves")
	await wait_seconds(BrokenKeyFx.duration() + 0.8)
	game.get_out_of_moves_panel().get_watch_button().pressed.emit()
	check(game.get_out_of_moves_panel().get_watch_button().disabled, "button waits while the ad plays")
	await wait_seconds(RewardedAds.DEBUG_AD_SECONDS + 0.2)
	check_eq(game.get_state(), GameScreen.State.PLAYING, "play resumes after the ad")
	check_eq(game.get_move_budget().remaining(), 1, "one extra move")
	check(not game.get_out_of_moves_panel().visible, "panel closed")
	_tap_wrong(game)
	check_eq(game.get_state(), GameScreen.State.OUT_OF_MOVES, "using it ends the attempt again")
	await _shutdown(main)


func test_no_move_limit_on_tutorial_and_daily() -> void:
	var main: Main = await _boot("flow_no_limit")
	var game: GameScreen = await _open_game(main)
	game.play_level(4)
	game.get_board_view().finish_intro()
	check(not game.get_move_budget().enabled, "tutorial level has no limit")
	for tap: int in 5:
		_tap_wrong(game)
	check_eq(game.get_state(), GameScreen.State.PLAYING, "still playing after five wrong taps")
	await _shutdown(main)
	main = await _boot("flow_no_limit_daily")
	main.show_daily_game()
	await wait_frames(1)
	game = main.get_current_screen() as GameScreen
	check(not game.get_move_budget().enabled, "Daily challenge has no limit")
	await _shutdown(main)


func test_hidden_links_lock_tap_is_a_wrong_move() -> void:
	var main: Main = await _boot("flow_hidden")
	var game: GameScreen = await _open_game(main)
	await _start_generated_level(game, main.get_levels().debut_level(LevelSequence.TWIST_ORDER.find(LevelData.TWIST_HIDDEN_LINKS)))
	check(game.get_current_level().has_twist(LevelData.TWIST_HIDDEN_LINKS), "hidden links level")
	var view := game.get_board_view()
	var board := view.get_board()
	var before := game.get_move_budget().remaining()
	for arrow: Arrow in board.get_arrows():
		if board.is_locked(arrow.id):
			view.tap_at(view.cell_to_local(arrow.cell))
			break
	check_eq(game.get_move_budget().remaining(), before - 1, "tapping a hidden lock costs a move")
	var tapped: Arrow = null
	for arrow: Arrow in board.get_arrows():
		if board.is_locked(arrow.id):
			tapped = arrow
			check(view.is_marked_wrong(arrow.id), "and the lock is marked red")
			check(view.is_links_revealed(arrow.id), "its chains are revealed")
			break
	view.tap_at(view.cell_to_local(tapped.cell))
	check_eq(game.get_move_budget().remaining(), before - 1, "tapping the red lock again is free, as on every level")
	await _shutdown(main)


func test_wrong_tap_is_counted() -> void:
	var main: Main = await _boot("flow_wrong")
	var game: GameScreen = await _open_game(main)
	var view := game.get_board_view()
	view.finish_intro()
	var board := view.get_board()
	for arrow: Arrow in board.get_arrows():
		if not board.can_exit(arrow.id):
			view.tap_at(view.cell_to_local(arrow.cell))
			break
	check_eq(game.get_wrong_taps(), 1, "blocked tap counted")
	await wait_seconds(GameScreen.WRONG_FLASH_SECONDS * 0.3)
	check(game.get_wrong_flash().modulate.a > 0.1, "the screen washes light red")
	await wait_seconds(GameScreen.WRONG_FLASH_SECONDS)
	check(game.get_wrong_flash().modulate.a < 0.01, "and clears again")
	var stuck_id := -1
	for arrow: Arrow in board.get_arrows():
		if view.is_marked_wrong(arrow.id):
			stuck_id = arrow.id
	check(stuck_id != -1 and view.get_arrow_view(stuck_id).is_marked_wrong, "the tried arrow turns red")
	await wait_seconds(0.3)
	check(view.get_arrow_view(stuck_id).has_wrong_mark(), "and turns red with a red edge (no mark on top)")
	view.tap_at(view.cell_to_local(board.get_arrow(stuck_id).cell))
	check_eq(game.get_wrong_taps(), 1, "tapping the red arrow again costs nothing")
	check(game.get_wrong_flash().modulate.a < 0.01, "and gives no red wash")
	check(await _clear_level(game), "cleared anyway")
	check(game.get_complete_panel().get_stars() < 3, "a wrong tap costs a star")
	await _shutdown(main)


func test_red_arrow_clears_once_it_can_leave() -> void:
	var main: Main = await _boot("flow_red")
	var game: GameScreen = await _open_game(main)
	await _start_generated_level(game, 10)
	var view := game.get_board_view()
	var board := view.get_board()
	check(_tap_wrong(game), "tap a blocked arrow")
	var red := -1
	for arrow: Arrow in board.get_arrows():
		if view.is_marked_wrong(arrow.id):
			red = arrow.id
	check(red != -1, "it is marked red")
	var guard := 0
	while board.get_arrow(red) != null and not board.can_exit(red) and guard < 200:
		guard += 1
		for arrow: Arrow in board.get_arrows():
			if arrow.id != red and board.can_exit(arrow.id) and not board.is_master(arrow.id):
				view.tap_at(view.cell_to_local(arrow.cell))
				break
	check(board.get_arrow(red) != null and board.can_exit(red), "the red arrow became free")
	check(not view.is_marked_wrong(red), "and is no longer red")
	await _shutdown(main)


func test_pause_blocks_board_and_back_button_flow() -> void:
	var main: Main = await _boot("flow_pause")
	var game: GameScreen = await _open_game(main)
	main.handle_back()
	check_eq(game.get_state(), GameScreen.State.PAUSED, "back pauses")
	check(game.get_pause_panel().visible, "pause sheet open")
	check((game.get_pause_panel().get_node("%Progress") as ArrowProgress).get_count_text().begins_with("0 / "), "pause shows the arrows freed")
	main.handle_back()
	check_eq(game.get_state(), GameScreen.State.PLAYING, "back again resumes")
	check(not game.get_pause_panel().visible, "sheet closed")
	game.pause()
	game.get_pause_panel().settings_requested.emit()
	check(main.is_settings_open(), "settings from pause")
	main.handle_back()
	check(not main.is_settings_open(), "back closes settings")
	check_eq(game.get_state(), GameScreen.State.PAUSED, "still paused under settings")
	game.get_pause_panel().get_resume_button().pressed.emit()
	check_eq(game.get_state(), GameScreen.State.PLAYING, "resume button")
	await _shutdown(main)


func test_arrow_theme_picker_unlocks_and_applies() -> void:
	var main: Main = await _boot("flow_theme")
	var game: GameScreen = await _open_game(main)
	main.open_settings()
	var panel := main.get_settings_panel()
	# Measure at real phone proportions (the test window is square).
	var old_size := tree.root.size
	tree.root.size = Vector2i(720, 1280)
	await wait_frames(3)
	var version := panel.get_node("%VersionLabel") as Control
	var back := panel.get_node("%BackButton") as Control
	var bottom := version.get_global_rect().end.y
	check(panel.get_global_rect().size.y <= 1280.5, "measured on a 720 x 1280 screen (%d)" % panel.get_global_rect().size.y)
	check(back.get_global_rect().position.y >= 32.0, "Settings top (Back) keeps its margin (%d)" % back.get_global_rect().position.y)
	check(bottom <= panel.get_global_rect().end.y + 0.5, "Settings fits a 16:9 phone (version line ends at %d of %d)" % [bottom, panel.get_global_rect().end.y])
	tree.root.size = old_size
	await wait_frames(2)
	(panel.get_node("%ResetButton") as Button).pressed.emit()
	check((panel.get_node("%ConfirmCard") as Control).visible and not version.visible, "Reset asks first, in place of the rows below")
	(panel.get_node("%CancelResetButton") as Button).pressed.emit()
	check(version.visible and not (panel.get_node("%ConfirmCard") as Control).visible, "Cancel puts them back")
	panel.choose_theme("emerald")
	check_eq(main.get_settings().arrow_theme, "gold", "locked theme cannot be chosen")
	check(panel.get_theme_caption().contains("500"), "caption shows the points needed")
	main.handle_back()
	main.get_progress().record_level_completed(100)
	main.open_settings()
	panel.choose_theme("emerald")
	check_eq(main.get_settings().arrow_theme, "emerald", "unlocked at 500 points")
	check_eq(game.get_arrow_metal(), ArrowTheme.colors_of(ArrowTheme.find("emerald")), "open game recoloured right away")
	main.handle_back()
	main.get_progress().reset()
	check_eq(main.get_arrow_theme()["id"], "gold", "after a reset, back to Gold")
	await _shutdown(main)


func test_first_levels_guide_new_players() -> void:
	var main: Main = await _boot("flow_tutorial")
	var game: GameScreen = await _open_game(main)
	check_eq(game.get_tip_text(), "Tap an arrow to send it off the board.", "level 1 tip")
	await wait_seconds(GameScreen.HAND_DELAY_SECONDS + 1.6)
	var target := game.get_hand_target()
	var board := game.get_board_view().get_board()
	check(target != -1 and board.can_exit(target), "hand points at an arrow that can leave")
	var view := game.get_board_view()
	view.tap_at(view.cell_to_local(board.get_arrow(target).cell))
	check_eq(game.get_hand_target(), -1, "hand hides after the move")
	await wait_seconds(GameScreen.HAND_DELAY_SECONDS + 0.4)
	check(game.get_hand_target() != -1, "and points at the next arrow")
	var last_child := game.get_board_view().get_child(game.get_board_view().get_child_count() - 1)
	check(last_child is TutorialHand, "hand drawn above the arrows")
	check_eq((last_child as TutorialHand).z_index, 0, "but below overlays like Pause")
	await _shutdown(main)


func test_hand_prefers_the_key_arrow() -> void:
	var levels := LevelSequence.new(load("res://levels/level_catalog.tres"))
	var board := levels.get_level(4).build_board(PackedStringArray())
	var id := GameScreen.hint_arrow(board)
	var holds_key := false
	for other: Arrow in board.get_arrows():
		if board.get_pending_requirements(other.id).has(board.get_arrow(id)):
			holds_key = true
	check(board.can_exit(id) and holds_key, "level 4 hand points at the key arrow")
	check_eq(levels.get_level(7).tip, "", "later tutorial levels have no tip")
	check_eq(levels.get_level(7).guided_moves, 0, "and no hand")


func test_music_plays_and_can_be_turned_off() -> void:
	var main: Main = await _boot("flow_music")
	main.show_home()
	await wait_frames(1)
	check(main.get_music().is_enabled() and main.get_music().is_playing(), "music on by default, from Home")
	main.open_settings()
	main.get_settings_panel().get_toggle("music_enabled").button_pressed = false
	check(not main.get_settings().music_enabled, "setting saved")
	await wait_seconds(Music.FADE_OUT_SECONDS + 0.3)
	check(not main.get_music().is_playing(), "music fades out and stops")
	var stream := load(Music.TRACK_PATH) as AudioStreamOggVorbis
	check(stream != null and stream.loop, "the track loops")
	await _shutdown(main)


func test_weekly_challenge_flow() -> void:
	var main: Main = await _boot("flow_weekly")
	main.show_home()
	await wait_frames(1)
	var home := main.get_current_screen() as HomeScreen
	check_eq(home.get_weekly_text(), "0/5", "Home shows the weekly progress")
	home.get_weekly_button().pressed.emit()
	await wait_frames(1)
	var screen := main.get_current_screen() as WeeklyScreen
	check(screen != null, "Weekly screen opens")
	for index: int in WeeklyChallenge.PUZZLES:
		check(screen.get_puzzle_button(index).size.y >= 88.0, "lock %d is easy to tap" % (index + 1))
	screen.get_puzzle_button(0).pressed.emit()
	await wait_frames(1)
	var game := main.get_current_screen() as GameScreen
	check(game != null and game.get_challenge() is WeeklyMode, "weekly puzzle 1 starts")
	check(not game.get_move_budget().enabled, "no move limit, like the Daily")
	game.get_board_view().finish_intro()
	check(await _clear_level(game), "puzzle solved")
	check_eq(game.get_complete_panel().get_title_text(), "PUZZLE 1 SOLVED", "result title")
	check(main.get_weekly().is_solved(WeeklyChallenge.week_key(main.get_today()), 0), "result saved")
	game.get_complete_panel().get_next_button().pressed.emit()
	await wait_frames(1)
	while is_instance_valid(game) and game.get_achievement_panel().visible:
		game.get_achievement_panel().get_continue_button().pressed.emit()
		await wait_frames(1)
	check(main.get_current_screen() is WeeklyScreen, "Done returns to the Weekly screen")
	main.show_home()
	await wait_frames(1)
	check_eq((main.get_current_screen() as HomeScreen).get_weekly_text(), "1/5", "Home updates to 1/5")
	await _shutdown(main)


func test_hint_shows_a_playable_arrow_and_counts_down() -> void:
	var main: Main = await _boot("flow_hints")
	var game: GameScreen = await _open_game(main)
	await _start_generated_level(game, 30)
	check(game.get_hint_button().visible, "hint button on numbered levels")
	check_eq(main.get_hints().get_hints(), HintStore.STARTER_HINTS, "starts with the starter hints")
	game.use_hint()
	var target := game.get_hint_target()
	var board := game.get_board_view().get_board()
	check(target != -1 and board.can_exit(target), "the glowing arrow can really leave")
	check_eq(main.get_hints().get_hints(), HintStore.STARTER_HINTS - 1, "one hint used")
	var view := game.get_board_view()
	view.tap_at(view.cell_to_local(board.get_arrow(target).cell))
	check_eq(game.get_hint_target(), -1, "the glow goes when the arrow leaves")
	check_eq(game.get_wrong_taps(), 0, "a hint never costs a move")
	main.get_hints().use_hint()
	check_eq(main.get_hints().get_hints(), 0, "none left")
	check_eq(game.get_hint_count_text(), "AD", "out of hints, the badge says AD (watch an ad)")
	game.use_hint()
	check_eq(game.get_hint_target(), -1, "no glow without hints")
	check(game.get_hint_offer().visible, "out of hints: the video offer opens")
	check(game.get_hint_offer().get_watch_button().visible, "with a Watch video button (test builds fake the video)")
	game.get_hint_offer().get_watch_button().pressed.emit()
	await wait_seconds(RewardedAds.DEBUG_AD_SECONDS + 0.2)
	check_eq(main.get_hints().get_hints(), 1, "a watched video gives exactly 1 hint")
	check(not game.get_hint_offer().visible, "offer closes")
	check_eq(game.get_state(), GameScreen.State.PLAYING, "play resumes")
	main.get_hints().use_hint()
	game.use_hint()
	main.handle_back()
	check(not game.get_hint_offer().visible and game.get_state() == GameScreen.State.PLAYING, "Back closes the offer and resumes")
	await _shutdown(main)


func test_no_hints_in_daily() -> void:
	var main: Main = await _boot("flow_hints_daily")
	main.show_daily_game()
	await wait_frames(1)
	var game := main.get_current_screen() as GameScreen
	check(not game.get_hint_button().visible, "Daily stays pure: no hint button")
	await _shutdown(main)


func test_settings_save_and_apply() -> void:
	var main: Main = await _boot("flow_settings")
	main.open_settings()
	var panel := main.get_settings_panel()
	panel.get_toggle("sound_enabled").button_pressed = false
	panel.get_toggle("reduced_motion").button_pressed = true
	check(not main.get_settings().sound_enabled and main.get_settings().reduced_motion, "store updated")
	var reloaded := SettingsStore.new(_paths[1])
	reloaded.load_settings()
	check(not reloaded.sound_enabled and reloaded.reduced_motion, "saved immediately")
	panel.close()
	var game: GameScreen = await _open_game(main)
	check(not game.get_board_view().is_intro_playing(), "reduced motion skips the level-start fly-in")
	await _shutdown(main)


func test_reset_progress_needs_confirmation() -> void:
	var main: Main = await _boot("flow_reset")
	main.get_progress().record_level_completed(7)
	main.get_achievements().record_level_cleared(3, 0)
	main.open_settings()
	main.get_settings_panel().reset_confirmed.emit()
	await wait_frames(1)
	check_eq(main.get_progress().get_next_level_number(), 1, "progress reset")
	check_eq(main.get_achievements().unlocked_count(), 0, "achievements reset")
	check(main.get_current_screen() is HomeScreen, "back on Home")
	check((main.get_current_screen() as HomeScreen).get_level_text().begins_with("LEVEL 1  "), "Home shows level 1")
	await _shutdown(main)


func test_play_continues_past_handmade_levels() -> void:
	var main: Main = await _boot("flow_endless")
	var last_handmade := main.get_levels().handmade_count()
	var game: GameScreen = await _open_game(main)
	game.play_level(last_handmade)
	check(await _clear_level(game), "last hand-made level cleared")
	for step: int in 3:
		_continue_past_overlays(game)
		var expected_level := last_handmade + 1 + step
		check_eq(game.get_level_number(), expected_level, "Next opens level %d" % expected_level)
		check(game.get_board_view().get_board() != null, "generated level %d shown" % expected_level)
		check(await _clear_level(game), "generated level %d cleared via taps" % expected_level)
	check_eq(main.get_progress().get_highest_completed_level(), last_handmade + 3, "generated completions recorded")
	await _shutdown(main)


func test_restart_replays_same_generated_level() -> void:
	var main: Main = await _boot("flow_restart")
	var game: GameScreen = await _open_game(main)
	var level_number := main.get_levels().handmade_count() + 5
	game.play_level(level_number)
	var view := game.get_board_view()
	view.finish_intro()
	var arrows_before := view.get_board().arrow_count()
	for arrow: Arrow in view.get_board().get_arrows():
		if view.get_board().can_exit(arrow.id):
			view.tap_at(view.cell_to_local(arrow.cell))
			break
	check_eq(view.get_board().arrow_count(), arrows_before - 1, "one arrow removed")
	game.restart()
	check_eq(game.get_level_number(), level_number, "same level after restart")
	check_eq(view.get_board().arrow_count(), arrows_before, "board fully restored")
	await _shutdown(main)


func test_missing_level_shows_error_state() -> void:
	var main: Main = await _boot("flow_missing")
	var game: GameScreen = await _open_game(main)
	game.play_level(0)
	check(game.get_board_view().get_board() == null, "no board shown")
	check_eq(game.get_status_text(), "Level 0 is not available.", "error message")
	check_eq(game.get_state(), GameScreen.State.ERROR, "error state")
	await _shutdown(main)


## Presses Next, then Continue on any achievement panels, until play resumes.
func _continue_past_overlays(game: GameScreen) -> void:
	game.get_complete_panel().get_next_button().pressed.emit()
	while game.get_state() == GameScreen.State.ACHIEVEMENT:
		game.get_achievement_panel().get_continue_button().pressed.emit()


func test_earning_an_arrow_skin_shows_the_new_skin_popup() -> void:
	var main: Main = await _boot("flow_skin")
	main.get_progress().mark_twists_seen(PackedStringArray(LevelSequence.TWIST_ORDER))
	main.get_progress().mark_twists_seen(PackedStringArray(["rocks", "hidden_links"]))
	# 99 levels = 495 points; clearing level 100 reaches 500: Emerald.
	main.get_progress().record_level_completed(99)
	var game := await _open_game(main)
	game.play_level(100)
	await wait_frames(2)
	check(await _clear_level(game), "level 100 cleared")
	var skins := game.get_skin_panel()
	check(not skins.visible, "not over the Level complete panel")
	game.get_complete_panel().get_next_button().pressed.emit()
	await wait_frames(2)
	check(skins.visible, "the new skin pop-up follows Level complete")
	check_eq(skins.get_theme_id(), "emerald", "it shows Emerald")
	await wait_seconds(SkinUnlockReveal.SNAP_AT + SkinUnlockReveal.FALL_SECONDS + 0.3)
	check(skins.get_reveal().is_revealed(), "the padlock fell away and the gem is in colour")
	skins.get_use_button().pressed.emit()
	await wait_frames(2)
	check(not skins.visible, "closed after USE IT")
	check_eq(main.get_settings().arrow_theme, "emerald", "the skin is chosen and saved")
	check_eq(game.get_arrow_metal(), ArrowTheme.colors_of(ArrowTheme.find("emerald")), "the board wears it")
	await _shutdown(main)


func test_a_replay_earns_no_skin_popup() -> void:
	var main: Main = await _boot("flow_skin_replay")
	main.get_progress().record_level_completed(100)
	var game := await _open_game(main)
	game.play_level(1)
	await wait_frames(2)
	check(await _clear_level(game), "level 1 replayed")
	game.get_complete_panel().get_next_button().pressed.emit()
	await wait_frames(2)
	check(not game.get_skin_panel().visible, "no points, no new skin")
	await _shutdown(main)


func test_debug_button_previews_the_skin_popup() -> void:
	var main: Main = await _boot("flow_skin_test")
	main.open_settings()
	await wait_frames(2)
	var button := main.get_settings_panel().get_test_skin_button()
	check(button != null, "debug builds have the test button")
	button.pressed.emit()
	await wait_frames(2)
	check(main.get_test_skin_panel().visible, "it opens the new skin pop-up")
	check_eq(main.get_test_skin_panel().get_theme_id(), "emerald", "starting with Emerald")
	main.handle_back()
	check(not main.get_test_skin_panel().visible, "back closes it")
	button.pressed.emit()
	await wait_frames(2)
	check_eq(main.get_test_skin_panel().get_theme_id(), "sapphire", "the next tap shows the next skin")
	main.get_test_skin_panel().get_use_button().pressed.emit()
	await wait_frames(2)
	check_eq(main.get_settings().arrow_theme, "sapphire", "USE IT picks it")
	check(main.is_settings_open(), "back on Settings")
	await _shutdown(main)


func test_light_mode_is_the_default_and_dark_mode_is_saved() -> void:
	var main: Main = await _boot("flow_light")
	main.open_settings()
	await wait_frames(2)
	var panel := main.get_settings_panel()
	var background := panel.find_child("ScreenBackground", true, false) as ColorRect
	check(Palette.is_light and main.get_settings().light_mode, "light by default")
	check(background.color.is_equal_approx(Color("FFFEFA")), "screens use the #FFFEFA background")
	check(GameTheme.get_theme().get_color("font_color", "Label").get_luminance() < 0.3, "with dark text")
	panel.get_light_mode_toggle().button_pressed = false
	await wait_frames(2)
	check(not Palette.is_light and not main.get_settings().light_mode, "the toggle switches to dark and saves it")
	check(background.color.is_equal_approx(Color("0B0C10")), "dark background")
	main.handle_back()
	await wait_frames(2)
	var home_background := (main.get_current_screen() as Control).find_child("ScreenBackground", true, false) as ColorRect
	check(home_background == null or home_background.color.is_equal_approx(Color("0B0C10")), "the screen behind is dark too")
	await _shutdown(main, false)
	var again: Main = await _relaunch()
	check(not Palette.is_light, "still dark after a relaunch")
	again.open_settings()
	await wait_frames(2)
	again.get_settings_panel().get_light_mode_toggle().button_pressed = true
	await wait_frames(2)
	check(Palette.is_light, "and back to light")
	check((again.get_settings_panel().find_child("ScreenBackground", true, false) as ColorRect).color.is_equal_approx(Color("FFFEFA")), "light background again")
	await _shutdown(again)


func test_customize_avatar_and_frame_shows_on_profile_and_home() -> void:
	AvatarCatalog.unlock_all = true
	FrameCatalog.unlock_all = true
	var main: Main = await _boot("flow_frame")
	main.show_profile()
	await wait_frames(2)
	(main.get_current_screen() as ProfileScreen).get_customize_button().pressed.emit()
	await wait_frames(2)
	var customize := main.get_current_screen() as CustomizeScreen
	check(customize != null, "Profile opens the Customize screen")
	customize.get_tile("girl_crown").pressed.emit()
	await wait_frames(1)
	check_eq(main.get_profile().avatar_id, "girl_crown", "an avatar is chosen and saved")
	customize.show_frames()
	await wait_frames(1)
	customize.get_tile("dragon").pressed.emit()
	await wait_frames(1)
	check_eq(main.get_profile().frame_id, "dragon", "a frame is chosen and saved")
	check_eq(customize.get_preview_frame().frame_id, "dragon", "and shown in the preview")
	main.handle_back()
	await wait_frames(2)
	var profile := main.get_current_screen() as ProfileScreen
	check(profile != null and profile.get_hero_frame().frame_id == "dragon", "back to Profile, framed")
	main.show_home()
	await wait_frames(2)
	var home := main.get_current_screen() as HomeScreen
	check(home.get_frame() != null and home.get_frame().visible and home.get_frame().frame_id == "dragon", "and the home badge")
	AvatarCatalog.unlock_all = false
	FrameCatalog.unlock_all = false
	await _shutdown(main)


func test_avatars_and_everyday_frames_open_after_level_20() -> void:
	AvatarCatalog.unlock_all = false
	FrameCatalog.unlock_all = false
	check(not AvatarCatalog.is_unlocked("boy_red_hoodie", 19), "avatars wait for level 20")
	check(AvatarCatalog.is_unlocked("boy_red_hoodie", 20), "and open after it")
	check(AvatarCatalog.is_unlocked(AvatarCatalog.BADGE, 0), "the rank badge is always there")
	check(not FrameCatalog.is_unlocked("neon_glow", null, 19) and FrameCatalog.is_unlocked("neon_glow", null, 20), "the everyday frames open after level 20 too")
	check(not FrameCatalog.is_unlocked("dragon", null, 999), "theme frames need their achievement, not levels")
	check_eq(FrameCatalog.unlock_hint("galaxy"), "Clear level 20", "a locked everyday frame says how to open it")
	check_eq(FrameCatalog.unlock_hint("owl"), "Earn Night Watch", "a locked theme frame names its achievement")
	var main: Main = await _boot("flow_locked_custom")
	main.show_customize()
	await wait_frames(2)
	var customize := main.get_current_screen() as CustomizeScreen
	customize.get_tile("boy_sunglasses").pressed.emit()
	await wait_frames(1)
	check_eq(main.get_profile().avatar_id, AvatarCatalog.BADGE, "a locked avatar is only tried on, not chosen")
	check(customize.get_preview_note().contains("Clear level 20"), "the preview says what opens it")
	await _shutdown(main)
	AvatarCatalog.unlock_all = false
	FrameCatalog.unlock_all = false


func test_previewing_an_arrow_theme_shows_it_on_a_board() -> void:
	var main: Main = await _boot("flow_theme_preview")
	main.open_settings()
	await wait_frames(2)
	var panel := main.get_settings_panel()
	panel.choose_theme("ruby")
	panel.preview_theme()
	await wait_frames(2)
	var preview := panel.get_preview_panel()
	check(preview.visible, "PREVIEW opens the theme on a board")
	check_eq(preview.get_theme_id(), "ruby", "the gem last tapped")
	check(preview.get_status_text().begins_with("Locked"), "a locked theme says so")
	check(not preview.get_use_button().visible, "and can't be used yet")
	check((preview.find_child("LockedButton", true, false) as Button).is_visible_in_tree(), "a LOCKED button stands in its place")
	var board := preview.get_board_view()
	check_eq(board.arrow_metal, ArrowTheme.colors_of(ArrowTheme.find("ruby")), "free arrows in its colours")
	check_eq(board.arrow_lock, ArrowTheme.lock_of(ArrowTheme.find("ruby")), "locked arrows in its lock metal")
	check(board.input_locked, "the sample board takes no taps")
	var feedback := main.get_feedback()
	check_eq(feedback.arrow_theme, "ruby", "it plays the previewed theme's sounds")
	check_eq(feedback.last_sound, Feedback.Sound.LEVEL_START, "starting with its entrance")
	var arrows := board.get_board().arrow_count()
	board.finish_intro()
	await wait_seconds(ThemePreviewPanel.RELEASE_DELAY + 0.2)
	check_eq(feedback.last_sound, Feedback.Sound.EXIT, "then its release")
	check_eq(board.get_board().arrow_count(), arrows - 1, "as an arrow leaves by itself")
	await wait_seconds(ThemePreviewPanel.RELEASE_EVERY * 2.0 + 0.1)
	check_eq(board.get_board().arrow_count(), arrows - ThemePreviewPanel.RELEASES.size(), "every shown release can leave")
	check(board.input_locked, "still no taps")
	main.handle_back()
	check(feedback.arrow_theme != "ruby", "closing puts the game's own sounds back")
	check(not preview.visible and main.is_settings_open(), "back closes the preview, Settings stays")
	main.get_progress().record_level_completed(100)
	main.open_settings()
	await wait_frames(2)
	panel.choose_theme("emerald")
	panel.choose_theme("gold")
	panel._focus_gem("emerald")
	panel.preview_theme()
	await wait_frames(2)
	check(preview.get_use_button().visible, "an unlocked theme can be used from the preview")
	preview.get_use_button().pressed.emit()
	await wait_frames(2)
	check(not preview.visible, "closes")
	check_eq(main.get_settings().arrow_theme, "emerald", "and the theme is chosen")
	await _shutdown(main)


func test_daily_and_weekly_cards_have_the_premium_look() -> void:
	var main: Main = await _boot("flow_mode_cards")
	main.show_home()
	await wait_frames(3)
	var home := main.get_current_screen() as HomeScreen
	check(home.get_daily_medallion().has_news, "a new daily puzzle shows the gold dot")
	check_eq(home.get_mode_shines().size(), 1, "the card gets a light sweep")
	var card := home.get_daily_button().get_parent().get_parent() as PanelContainer
	check(card != null and card == home.get_weekly_button().get_parent().get_parent(), "Daily and Weekly share one card")
	check(home.find_child("ModeDivider", true, false) != null, "with a gold divider between them")
	check(home.find_child("HeroStars", true, false) != null, "three gold stars under the logo")
	home.set_daily_status("Solved")
	check(not home.get_daily_medallion().has_news, "no dot once solved")
	await _shutdown(main)


func test_choosing_a_country_flag_shows_on_profile_and_home() -> void:
	var main: Main = await _boot("flow_country")
	main.show_profile()
	await wait_frames(2)
	var profile := main.get_current_screen() as ProfileScreen
	profile.get_country_button().pressed.emit()
	await wait_frames(2)
	var picker := profile.get_country_picker()
	check(picker.visible, "Country opens the flag list")
	check(CountryCatalog.all().size() > 200, "every country is listed")
	picker.set_search("pakis")
	await wait_frames(1)
	check(picker.get_row("pk") != null and picker.get_row("in") == null, "search narrows the list")
	picker.get_row("pk").pressed.emit()
	await wait_frames(2)
	check(not picker.visible, "choosing closes the list")
	check_eq(main.get_profile().country, "pk", "the country is saved")
	check(profile.get_hero_flag().visible and profile.get_hero_flag().get_country() == "pk", "the flag sits before the name")
	main.show_home()
	await wait_frames(2)
	var flag := (main.get_current_screen() as HomeScreen).find_child("NameFlag", true, false) as FlagBadge
	check(flag != null and flag.visible and flag.get_country() == "pk", "and on the Home card")
	await _shutdown(main)
