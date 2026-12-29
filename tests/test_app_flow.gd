extends TestSuite
## App entry point, screen navigation, overlays and level progression.

const MAIN_SCENE_PATH := "res://scenes/main/main.tscn"
## Completion panel appears after this delay (GameScreen.COMPLETE_DELAY_SECONDS).
const COMPLETE_WAIT := GameScreen.COMPLETE_DELAY_SECONDS + 0.15

var _paths: PackedStringArray = []


## Boots Main with throwaway save files so the player's data is untouched.
func _boot(name: String) -> Main:
	var main := (load(MAIN_SCENE_PATH) as PackedScene).instantiate() as Main
	_paths = PackedStringArray([temp_save_path(name), temp_save_path(name + "_settings"), temp_save_path(name + "_achievements"), temp_save_path(name + "_daily"), temp_save_path(name + "_hints"), temp_save_path(name + "_profile"), temp_save_path(name + "_shop"), temp_save_path(name + "_leaderboard")])
	main.save_path = _paths[0]
	main.settings_path = _paths[1]
	main.achievements_path = _paths[2]
	main.daily_path = _paths[3]
	main.hints_path = _paths[4]
	main.profile_path = _paths[5]
	main.shop_path = _paths[6]
	main.leaderboard_path = _paths[7]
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
	main.hints_path = _paths[4]
	main.profile_path = _paths[5]
	main.shop_path = _paths[6]
	main.leaderboard_path = _paths[7]
	main.level_cache_dir = ""
	main.daily_date_override = "2026-11-24"
	tree.root.add_child(main)
	await wait_frames(1)
	return main


func _open_game(main: Main) -> GameScreen:
	main.show_game()
	await wait_frames(1)
	return main.get_current_screen() as GameScreen


## Lands the arrows and closes any level-start pop-up (How to play, a new
## twist), as a player would; play has started.
func _start_play(game: GameScreen) -> void:
	game.get_board_view().finish_intro()
	if game.get_twist_popup().visible:
		game.get_twist_popup().get_got_it_button().pressed.emit()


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
	# Boot shows the splash at once, then loads Main behind it.
	check_eq(configured, "res://scenes/main/boot.tscn", "run/main_scene")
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
		check(home.get_level_text().begins_with("LEVEL 1"), "Play shows the next level (%s)" % home.get_level_text())
		check_eq(home.get_vault_text(), "Vault in %d levels" % (LevelSequence.FIRST_CHALLENGE_LEVEL - 1), "the Vault card counts down")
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


func test_level_finish_shows_only_points_once_every_theme_is_open() -> void:
	var main: Main = await _boot("flow_all_themes")
	var game: GameScreen = await _open_game(main)
	var panel := game.get_complete_panel()
	panel.open(5, 3, 0, false, false, 3, "", 10, 600, 30.0)
	await wait_frames(2)
	check(panel.is_theme_shown(), "the next theme box shows")
	panel.close()
	panel.open(5, 3, 0, false, false, 3, "", 10, 999999, 30.0)
	await wait_frames(2)
	check(not panel.is_theme_shown(), "every theme open: no next theme box")
	check(panel.get_points_text().begins_with("+"), "the points still show")
	panel.close()
	await _shutdown(main)


func test_clearing_level_shows_complete_then_next() -> void:
	var main: Main = await _boot("flow_next")
	var game: GameScreen = await _open_game(main)
	check(not game.get_complete_panel().visible, "no completion panel while playing")
	check(await _clear_level(game), "level 1 cleared via taps")
	check_eq(game.get_state(), GameScreen.State.COMPLETE, "complete state")
	check(game.get_complete_panel().visible, "completion panel shown")
	check_eq(game.get_complete_panel().get_title_text(), "PERFECT!", "praise for three stars")
	check_eq(game.get_complete_panel().get_level_text(), "LEVEL 1", "the level")
	check(game.get_complete_panel().get_time_text().contains(":"), "the time taken is shown (%s)" % game.get_complete_panel().get_time_text())
	check_eq(main.get_progress().get_highest_completed_level(), 1, "completion recorded")
	check_eq(game.get_complete_panel().get_stars(), 3, "clean solve shows 3 stars")
	check(game.get_complete_panel().get_landed_stars() < 3, "the stars land one by one")
	await wait_seconds(CompletePanel.BURST_AT + 0.1)
	check(game.get_complete_panel().get_fx().is_bursting(), "confetti bursts as the last star lands")
	check_eq(game.get_complete_panel().get_landed_stars(), 3, "all three stars landed")
	check(main.get_feedback().last_sound in [Feedback.Sound.PRAISE, Feedback.Sound.COIN_TICK], "the stars chime as they land (then the coins start ticking)")
	await wait_seconds(CompletePanel.SETTLE_SECONDS)
	check_eq(main.get_feedback().last_sound, Feedback.Sound.COIN_LAND, "the coins tick up and end on a clink")
	check_eq(game.get_complete_panel().get_points_text(), "+5", "a first clear earns 5 points, counted up")
	check_eq(game.get_complete_panel().get_coins_text(), "+15", "and 15 coins for three stars")
	check_eq(main.get_shop().coins(), 15, "the coins are kept")
	check_eq(main.get_progress().get_stars(1), 3, "3 stars saved for level 1")
	check_eq(game.get_complete_panel().get_caption_text(), "No wrong taps  ·  Vault in %d levels" % (LevelSequence.FIRST_CHALLENGE_LEVEL - 1), "countdown to the first vault chest")
	game.get_complete_panel().get_retry_button().visible = true
	game.get_complete_panel().get_retry_button().pressed.emit()
	await wait_seconds(0.3)
	check(await _clear_level(game), "level 1 cleared again")
	await wait_seconds(CompletePanel.BURST_AT + 2.5)
	check_eq(game.get_complete_panel().get_points_text(), "", "a replay earns no points, so none are shown")
	check_eq(game.get_complete_panel().get_coins_text(), "", "and no coins")
	check_eq(main.get_shop().coins(), 15, "coins unchanged by a replay")
	game.get_complete_panel().get_next_button().pressed.emit()
	check_eq(game.get_level_number(), 2, "Next opens level 2")
	check(not game.get_complete_panel().visible, "panel closed")
	check_eq(game._level_title.modulate.a, 1.0, "the header's level title is back")
	await _shutdown(main, false)

	var relaunched: Main = await _relaunch()
	var resumed: GameScreen = await _open_game(relaunched)
	check_eq(resumed.get_level_number(), 2, "progress persisted across launches")
	await _shutdown(relaunched)


## The Level Finish and Achievements cards fit every screen shape, in every
## theme's colours, and with reduced motion nothing has to move into place.
func test_floating_cards_fit_every_screen() -> void:
	var medals: Array[Dictionary] = []
	for id: String in ["clean_hands", "ruby_keeper"]:
		medals.append_array(AchievementTracker.DEFINITIONS.filter(func(d: Dictionary) -> bool: return d["id"] == id))
	var path := temp_save_path("cards_achievements")
	var tracker := AchievementTracker.new(path)
	for shape: Vector2 in [Vector2(720, 1280), Vector2(720, 1600), Vector2(800, 1280), Vector2(960, 1280), Vector2(720, 1000)]:
		var holder := Control.new()
		holder.size = shape
		tree.root.add_child(holder)
		var finish := (load("res://scenes/ui/complete_panel.tscn") as PackedScene).instantiate() as CompletePanel
		var earned := (load("res://scenes/ui/achievement_panel.tscn") as PackedScene).instantiate() as AchievementPanel
		for panel: Control in [finish, earned]:
			panel.set("reduced_motion", true)
			holder.add_child(panel)
		for theme: Dictionary in [ArrowTheme.THEMES[0], ArrowTheme.find("onyx"), ArrowTheme.find("snowflake")]:
			finish.arrow_theme = theme
			earned.arrow_theme = theme
			finish.open(1512, 21, 1, false, false, 2, "", 5, 7560, 3723.0)
			finish.set_vault_progress(1512)
			earned.open(medals, tracker, "Level 1,513")
			await wait_frames(3)
			check_eq(finish.get_landed_stars(), 2, "reduced motion: two stars at once")
			check_eq(finish.get_points_text(), "+5", "and the points")
			for card: Control in [finish.get_card(), earned.get_card()]:
				var box := card.get_global_rect()
				check(Rect2(Vector2.ZERO, shape).encloses(box), "the card fits %s (%s)" % [shape, box])
				check(absf(box.get_center().x - shape.x * 0.5) < 1.0, "and is centred")
		holder.queue_free()
	await wait_frames(1)
	remove_file(path)


## Both "New theme unlocked" designs fit every screen shape, name the theme
## and end with everything in place.
func test_theme_unlock_cards_fit_every_screen() -> void:
	for shape: Vector2 in [Vector2(720, 1280), Vector2(720, 1600), Vector2(960, 1280), Vector2(720, 1000)]:
		var holder := Control.new()
		holder.size = shape
		tree.root.add_child(holder)
		var panel := SkinUnlockPanel.new()
		panel.reduced_motion = true
		holder.add_child(panel)
		for words: Array in [["emerald", "EMERALD"], ["sapphire", "MARBLITE"], ["ruby", "CRIMSONITE"], ["snowflake", "SNOWFLAKE"], ["onyx", "ASTRALITE COSMIC"]]:
			panel.open(ArrowTheme.find(words[0]))
			await wait_frames(2)
			check_eq(panel.get_title_text(), words[1], "the theme's name")
			check(panel.is_finished(), "reduced motion: everything in place")
			for part: Control in [panel.get_card(), panel.get_reveal(), panel.get_later_button()]:
				check(Rect2(Vector2.ZERO, shape).encloses(part.get_global_rect()), "%s fits %s" % [words[0], shape])
			check(panel.get_card().get_global_rect().encloses(panel.get_later_button().get_global_rect()), "the last button is on the card")
		holder.queue_free()
	await wait_frames(1)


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
	var home_button := game.get_complete_panel().get_home_button()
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


func test_level_time_counts_only_play() -> void:
	check_eq(CompletePanel.format_time(42.7), "0:42", "seconds")
	check_eq(CompletePanel.format_time(754.0), "12:34", "minutes")
	check_eq(CompletePanel.format_time(3723.0), "1:02:03", "hours")
	var main: Main = await _boot("flow_time")
	var game: GameScreen = await _open_game(main)
	_start_play(game)
	await wait_seconds(0.5)
	var played := game.get_play_seconds()
	check(played > 0.2, "the clock runs while playing (%.2f)" % played)
	game.pause()
	await wait_seconds(0.5)
	check(is_equal_approx(game.get_play_seconds(), played), "and stops while paused")
	game.resume()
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
	# The first twist debuts on its own fixed level, not on a Vault.
	var debut := main.get_levels().debut_level(0)
	game.play_level(debut)
	check_eq(game.get_state(), GameScreen.State.INTRO, "waiting for the twist pop-up")
	check(game.get_board_view().visible, "the board is shown first")
	check(not game.get_twist_popup().visible, "pop-up waits for the arrows to land")
	game.get_board_view().finish_intro()
	var popup := game.get_twist_popup()
	check(popup.visible, "pop-up rises over the board once the arrows land")
	check_eq(main.get_feedback().last_sound, Feedback.Sound.TWIST_NEW, "with a light \"something new\" sound")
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
	# Vault 1 comes before any twist: no pop-up, straight to play.
	game.play_level(LevelSequence.FIRST_CHALLENGE_LEVEL)
	game.get_board_view().finish_intro()
	check_eq(game.get_state(), GameScreen.State.PLAYING, "no twist pop-up on Vault 1")
	check(not popup.visible, "pop-up stays closed")
	check(await _clear_level(game), "challenge cleared")
	var cleared := game.get_vault_cleared()
	check(cleared.visible, "a Vault reached: its own finish card")
	check(not game.get_complete_panel().visible, "in place of Level Finish")
	check_eq(cleared.get_caption_text(), "You won a treasure chest!", "a chest won")
	check_eq(main.get_achievements().get_stat(AchievementTracker.STAT_VAULT_CHALLENGES), 1, "challenge counted")
	check(cleared.get_card().find_child("Results", true, false) != null, "the level's result is shown")
	check_eq(CardLook.button_text(cleared.get_open_button()), "OPEN THE CHEST", "OPEN THE CHEST")
	# OPEN THE CHEST: the Vault's treasure chest comes before anything else, closed.
	cleared.get_open_button().pressed.emit()
	check(not cleared.visible, "the card closes")
	var chest := game.get_vault_chest()
	check(chest.visible, "Vault 1 wins a treasure chest")
	check(chest.is_found_mode(), "closed: YOU GOT a chest")
	check_eq(chest.get_overline_text(), "VAULT 1 CLEARED", "named")
	check_eq(chest.get_title_text(), "YOU GOT", "and kept a surprise")
	check_eq(chest.get_collect_button().text, "OPEN", "OPEN it now")
	check_eq(chest.get_later_button().text, "SKIP", "or SKIP")
	check_eq(main.get_progress().get_chests_to_open(), 1, "it waits in the Vault")
	chest.get_later_button().pressed.emit()
	check(not chest.visible, "SKIP closes it")
	check_eq(main.get_progress().get_chests_to_open(), 1, "and keeps it in the Vault")
	while game.get_state() == GameScreen.State.ACHIEVEMENT:
		game.get_achievement_panel().get_continue_button().pressed.emit()
	check_eq(game.get_level_number(), LevelSequence.FIRST_CHALLENGE_LEVEL + 1, "and play goes on")
	game.play_level(LevelSequence.FIRST_CHALLENGE_LEVEL)
	_start_play(game)
	check(await _clear_level(game), "replayed")
	game.get_complete_panel().get_next_button().pressed.emit()
	check(not chest.visible, "a replay opens no chest")
	# Practice level: same twist, but the player is never told again. (Not an
	# INSANE one: that would explain rock arrows the first time.)
	var practice := debut + 1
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
	var lessons: Array = TwistPopup.LESSONS.values().map(func(lesson: Array) -> String: return lesson[0])
	for twist: String in LevelData.TWIST_NAMES.keys() + [TwistDemo.MASTER] + lessons:
		var board := TwistDemo.board_for(twist)
		if TwistDemo.BLOCKED_FIRST.has(twist):
			var first := board.get_arrow_at(TwistDemo.TAPS[twist][0])
			check(first != null and not board.can_exit(first.id), "%s: the first tap shows a refusal" % twist)
		for cell: Vector2i in TwistDemo.TAPS[twist]:
			var arrow := board.get_arrow_at(cell)
			check(arrow != null, "%s: an arrow to tap at %s" % [twist, cell])
			if arrow != null:
				board.try_exit(arrow.id)
		check(board.is_cleared(), "%s: the demo frees every arrow" % twist)


func test_complete_card_says_how_far_the_vault_is() -> void:
	var main: Main = await _boot("flow_vault_bar")
	var game: GameScreen = await _open_game(main)
	# An ordinary level after Vault 1 (INSANE ones have rock traps).
	var level := VaultTrack.vault_level(1) + 3
	while main.get_levels().is_extreme(level) or main.get_levels().get_level(level).twists.size() > 0:
		level += 1
	main.get_progress().record_level_completed(level - 1)
	game.play_level(level)
	_start_play(game)
	check(await _clear_level(game), "cleared")
	var left := VaultTrack.vault_level(2) - level
	check(game.get_complete_panel().get_caption_text().ends_with("Vault in %d levels" % left), "levels to the next chest")
	await _shutdown(main)


func test_all_prizes_found_chests_give_coins_and_diamonds() -> void:
	var main: Main = await _boot("flow_hint_chest")
	var progress := main.get_progress()
	var everything := VaultTrack.collection().size()
	progress.record_level_completed(VaultTrack.vault_level(everything + 1))
	for index: int in VaultTrack.CREST_PRIZES.size():
		progress.open_vault_chest(0.0)
	for index: int in VaultTrack.PRIZES.size():
		progress.open_vault_chest(0.5)
	var coins_before := main.get_shop().coins()
	var diamonds_before := main.get_shop().diamonds()
	var points_before := progress.get_points()
	main.open_vault()
	main.get_vault_sheet().open_requested.emit()
	check_eq(main.get_shop().coins(), coins_before + 200, "+200 coins")
	check_eq(main.get_shop().diamonds(), diamonds_before + 20, "+20 diamonds")
	check_eq(progress.get_points(), points_before, "no points")
	check_eq(progress.get_chests_to_open(), 0, "the chest is opened")
	await _shutdown(main)


func test_found_chest_opens_right_there() -> void:
	var main: Main = await _boot("flow_open_now")
	var game: GameScreen = await _open_game(main)
	main.get_progress().record_level_completed(VaultTrack.vault_level(1) - 1)
	game.play_level(VaultTrack.vault_level(1))
	_start_play(game)
	check(await _clear_level(game), "vault level cleared")
	await wait_seconds(CompletePanel.SETTLE_SECONDS)
	game.get_complete_panel().get_next_button().pressed.emit()
	var chest := game.get_vault_chest()
	check(chest.visible and chest.is_found_mode(), "YOU GOT a chest")
	await wait_seconds(1.2)
	chest.get_collect_button().pressed.emit()
	check(chest.visible and not chest.is_found_mode(), "OPEN plays the opening here")
	check(not chest.get_entry().is_empty(), "with a prize")
	check_eq(main.get_progress().get_chests_to_open(), 0, "the chest is opened (saved)")
	chest.get_collect_button().pressed.emit()
	check(not chest.visible, "COLLECT closes it")
	await _shutdown(main)


func test_first_merge_level_has_no_popup() -> void:
	var main: Main = await _boot("flow_merge")
	var game: GameScreen = await _open_game(main)
	# Both twists were met at their debuts: merging them needs no pop-up.
	main.get_progress().mark_twists_seen(PackedStringArray([LevelSequence.TWIST_ORDER[0], LevelSequence.TWIST_ORDER[1]]))
	game.play_level(main.get_levels().first_merge_level())
	game.get_board_view().finish_intro()
	check(not game.get_twist_popup().visible, "no pop-up when known twists merge")
	check_eq(game.get_state(), GameScreen.State.PLAYING, "play starts at once")
	await _shutdown(main)


func test_unmet_twists_still_explained() -> void:
	var main: Main = await _boot("flow_unmet")
	var game: GameScreen = await _open_game(main)
	game.play_level(main.get_levels().first_merge_level())
	game.get_board_view().finish_intro()
	var popup := game.get_twist_popup()
	check(popup.visible, "twists never met are explained")
	check_eq(popup.get_overline_text(), "NEW TWISTS", "named as new")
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
	# Level 50 is a Vault too: its own card wins, the master still counts.
	check(game.get_vault_cleared().visible, "a master level that is also a Vault shows the Vault card")
	check(main.get_achievements().is_unlocked("master_escape"), "Master Escape unlocked on the Vault")
	# Level 100: a master level only.
	check(not main.get_levels().is_challenge(100), "level 100 is no Vault")
	game.play_level(100)
	view.finish_intro()
	if game.get_twist_popup().visible:
		game.get_twist_popup().get_got_it_button().pressed.emit()
	board = view.get_board()
	master_id = board.get_master_id()
	while not board.can_exit(master_id):
		var moved := false
		for arrow: Arrow in board.get_arrows():
			if arrow.id != master_id and board.can_exit(arrow.id):
				view.tap_at(view.cell_to_local(arrow.cell))
				moved = true
				break
		if not moved:
			break
	view.tap_at(view.cell_to_local(board.get_arrow(master_id).cell))
	check(board.is_cleared(), "level 100: master release clears the board")
	await wait_seconds(COMPLETE_WAIT)
	check_eq(game.get_complete_panel().get_title_text(), "MASTER CLEAR!", "master clear title")
	check_eq(game.get_complete_panel().get_caption_text().get_slice("  ·  ", 0), "You freed the Master arrow", "and why")
	check(main.get_achievements().is_unlocked("master_escape"), "Master Escape unlocked")
	var panel := game.get_complete_panel()
	check(game.get_viewport_rect().encloses(panel.get_card().get_global_rect()), "the card fits the screen")
	await _shutdown(main)


func test_home_rewards_card_and_achievements_screen() -> void:
	var main: Main = await _boot("flow_rewards")
	main.get_achievements().record_level_cleared(3, 0, true, false)
	main.get_progress().record_level_completed(27)
	main.show_home()
	await wait_frames(2)
	var home := main.get_current_screen() as HomeScreen
	check_eq(home.get_points_text(), "135 POINTS", "27 levels cleared = 135 points (Vault 1's chest not opened yet)")
	check_eq(home.get_vault_text(), "Open your chest", "the Vault pill says a chest is waiting")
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
	var bottom := home.get_daily_button().get_global_rect().end.y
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
	if ProfileScreen.SOCIAL_LOGIN:
		var bottom := profile.get_facebook_button().get_global_rect().end.y
		var note_end := (profile.find_child("AccountNote", true, false) as Control).get_global_rect().end.y
		check(note_end <= 1280.0, "and the note under it (ends at %d)" % note_end)
		check(bottom <= 1280.0 - 40.0, "Profile fits a 16:9 phone, Facebook included (ends at %d)" % bottom)
	else:
		check(not profile.get_facebook_button().is_visible_in_tree(), "Facebook sign-in is hidden for now")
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
	check_eq(main.get_feedback().last_sound, Feedback.Sound.NOTICE, "and a soft knock")
	# Facebook: not set up yet, so it says so (when it is shown).
	if ProfileScreen.SOCIAL_LOGIN:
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
	var level_number := levels.debut_level(LevelSequence.TWIST_ORDER.find(LevelData.TWIST_WIND)) + LevelSequence.PRACTICE_LEVELS + 1
	while not levels.twists_for_level(level_number).has(LevelData.TWIST_WIND) or levels.get_level(level_number).new_twist != "":
		level_number += 1
	game.play_level(level_number)
	game.get_board_view().finish_intro()
	await wait_frames(2)
	check(game.get_twist_popup().visible, "level %d explains wind arrows the first time they appear" % level_number)
	check(game.get_twist_popup().get_entry_names().has(LevelData.TWIST_NAMES[LevelData.TWIST_WIND]), "with the wind entry")
	check(main.get_progress().has_seen_twist(LevelData.TWIST_WIND), "and remembers it")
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
	var page := daily.get_page()
	var page_bottom := page.position.y + page.size.y * page.scale.y
	check(page_bottom <= daily.size.y, "Daily page fits the screen (ends at %d of %d px)" % [page_bottom, daily.size.y])
	check_eq(daily.get_freeze_text(), "1 / 3", "one Streak Freeze to start")
	check_eq(daily.get_freeze_note().text, "Saves 7+\nday streaks", "and the streaks it can save")
	check_eq(daily.get_treasure_text(), "Day 0 of 20", "treasure run not started")
	check_eq(daily.get_reward_text(), "Solve for Day 1 of 20", "today's solve is day 1")
	check_eq(daily.get_week().size(), 7, "this week's seven days")
	daily.get_play_button().pressed.emit()
	await wait_frames(1)
	var game := main.get_current_screen() as GameScreen
	check(game != null and game.is_daily(), "daily game")
	var none: Array[String] = []
	check_eq(game.get_current_level().layout, DailyChallenge.level_for("2026-11-24", none).layout, "today's board (a new player: no twists met)")
	check(game.get_current_level().twists.is_empty(), "no twists the player has not met")
	check(await _clear_level(game), "daily solved")
	check_eq(game.get_complete_panel().get_level_text(), "DAILY SOLVED", "daily completion title")
	check(absf(game.get_complete_panel().get_goal_share() - 1.0 / DailyStore.TREASURE_DAYS) < 0.001, "the bar counts the first day toward the Streak Treasure")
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
		check_eq(daily.get_treasure_text(), "Day 1 of 20", "treasure run started")
		check_eq(daily.get_lit_text(), "1 of 7 lit", "today's flame lit")
	main.show_home()
	await wait_frames(1)
	check_eq((main.get_current_screen() as HomeScreen).get_daily_status(), "Solved", "Home shows solved")
	await _shutdown(main)


func test_shop_gift_purchases_and_back() -> void:
	var main: Main = await _boot("flow_shop")
	(main.get_current_screen() as SplashScreen).skip()
	await wait_frames(1)
	main.show_home()
	await wait_frames(1)
	check((main.get_current_screen() as HomeScreen).get_shop_gift().visible, "a gift on Home's Shop button: the free gift waits")
	check((main.get_current_screen() as HomeScreen).get_coins_gift().visible, "and on the coins capsule")
	((main.get_current_screen() as HomeScreen).find_child("WalletDiamonds", true, false) as Button).pressed.emit()
	await wait_frames(2)
	check(main.get_current_screen() is ShopScreen and (main.get_current_screen() as ShopScreen).get_tab() == ShopScreen.BUY, "the diamonds capsule opens the Shop's Buy tab (its diamond packs)")
	main.show_home()
	await wait_frames(1)
	main.show_shop()
	await wait_frames(2)
	var shop := main.get_current_screen() as ShopScreen
	var hints := main.get_hints()
	check_eq(shop.get_tab(), ShopScreen.REDEEM, "Redeem opens first")
	check_eq(shop.get_wallet_text(), PackedStringArray(["0", "10"]), "no coins, 10 welcome diamonds")
	# The 7-day check-in: OPEN shows the week, COLLECT adds day 1's coins.
	check_eq(shop.get_gift_text(), "Day 1 of 7", "day 1 waits")
	shop.get_gift_button().pressed.emit()
	check(shop.is_checkin_open() and not shop.is_popup_open(), "OPEN shows the week")
	shop.get_checkin_collect_button().pressed.emit()
	check(shop.is_checkin_waiting() and main.get_shop().coins() == 0, "an ad plays before the coins")
	await main.get_tree().create_timer(RewardedAds.DEBUG_AD_SECONDS + 0.2).timeout
	check(not shop.is_checkin_open() and not shop.is_popup_open(), "after the ad COLLECT closes it; the coins fly to the top")
	check_eq(main.get_shop().coins(), 20, "20 coins")
	check_eq(main.get_feedback().last_sound, Feedback.Sound.COIN_POP, "collecting: the airy lift, then the coins spill out with a soft scatter")
	await wait_seconds(1.4)
	check_eq(main.get_feedback().last_sound, Feedback.Sound.COIN_LAND, "and each coin clinks as it lands at the top")
	check_eq(shop.get_gift_text(), "Collected", "collected for today")
	shop.get_gift_button().pressed.emit()
	check(shop.is_checkin_open(), "OPEN still shows the week once collected")
	shop.get_checkin_collect_button().pressed.emit()
	check(not shop.is_checkin_open() and main.get_shop().coins() == 20, "nothing more today; the button only closes it")
	check_eq(shop.get_wallet_text()[0], "20", "the coins show at the top")
	# Too few coins for a hint: "Not enough coins", then GET COINS: the packs.
	shop.get_redeem_button(ShopStore.HINT_COIN).pressed.emit()
	check(shop.is_short_open(), "short of coins: the Not enough card")
	check_eq(main.get_feedback().last_sound, Feedback.Sound.NOTICE, "with a soft knock")
	check_eq(shop.get_confirm_texts()[0], "You need 80 more", "how many more")
	check(not shop.get_confirm_cancel_button().disabled, "Later can be tapped")
	shop.get_confirm_cancel_button().pressed.emit()
	check(not shop.is_confirm_open() and shop.get_tab() == ShopScreen.REDEEM, "Later stays")
	shop.get_redeem_button(ShopStore.HINT_COIN).pressed.emit()
	shop.get_confirm_buy_button().pressed.emit()
	check(not shop.is_confirm_open() and shop.get_tab() == ShopScreen.BUY, "GET COINS: the packs")
	# A coin pack, asked first.
	shop.get_buy_button(ShopStore.COINS_600).pressed.emit()
	check(shop.is_confirm_open() and not shop.is_popup_open(), "Buy asks first, never buys on one tap")
	check_eq(shop.get_confirm_texts(), PackedStringArray(["600 Coins", "$0.99"]), "naming the product and its price")
	check(not shop.get_confirm_cancel_button().disabled, "Cancel can be tapped")
	shop.get_confirm_cancel_button().pressed.emit()
	check(not shop.is_confirm_open() and main.get_shop().coins() == 20, "Cancel buys nothing")
	shop.get_buy_button(ShopStore.COINS_600).pressed.emit()
	shop.handle_back()
	check(not shop.is_confirm_open() and main.get_shop().coins() == 20, "back cancels too")
	shop.get_buy_button(ShopStore.COINS_600).pressed.emit()
	shop.get_confirm_buy_button().pressed.emit()
	check(not shop.is_confirm_open(), "BUY closes the confirmation")
	check_eq(shop.get_popup_title(), "+600 COINS", "the success card names the pack")
	await wait_seconds(0.4)
	check(not shop.get_paper().is_flying(), "a coin pack: no paper confetti")
	check_eq(main.get_feedback().last_sound, Feedback.Sound.PURCHASE, "but the purchase sound")
	shop.handle_back()
	check(not shop.is_popup_open(), "back closes the card first")
	check_eq(shop.get_wallet_text()[0], "620", "the coins follow")
	# A hint for 100 coins.
	shop.show_tab(ShopScreen.REDEEM)
	var start := hints.get_hints()
	check_eq(shop.get_price_text(ShopStore.HINT_COIN), "100", "a hint is 100 coins")
	shop.get_redeem_button(ShopStore.HINT_COIN).pressed.emit()
	check_eq(shop.get_confirm_texts(), PackedStringArray(["1 Hint", "100"]), "it asks first")
	shop.get_confirm_buy_button().pressed.emit()
	check_eq(shop.get_popup_title(), "+1 HINT", "one hint")
	await wait_seconds(0.4)
	check(shop.get_paper().is_flying(), "an item bought: the paper cannons fire")
	check(hints.get_hints() == start + 1 and main.get_shop().coins() == 520, "for 100 coins")
	shop.handle_back()
	# Remove Ads is one-time.
	shop.get_buy_button(ShopStore.REMOVE_ADS).pressed.emit()
	shop.get_confirm_buy_button().pressed.emit()
	shop.handle_back()
	check(main.get_shop().ads_removed(), "ads removed")
	check_eq(shop.get_price_text(ShopStore.REMOVE_ADS), "Owned", "then shows owned")
	shop.get_buy_button(ShopStore.REMOVE_ADS).pressed.emit()
	check(not shop.is_popup_open() and not shop.is_confirm_open(), "owned: nothing to buy")
	# Theme preview: tap a theme's art, compare with Classic, buy from the bar.
	(shop.find_child("Preview_" + ShopStore.THEME_CORAL, true, false) as Button).pressed.emit()
	check(shop.is_preview_open(), "a theme opens its preview")
	check_eq(shop.get_preview_title(), "Coral Reef", "the theme's name")
	shop.get_preview_toggle().pressed.emit()
	check(shop.is_preview_classic(), "the toggle shows what the player uses now")
	shop.get_preview_toggle().pressed.emit()
	var try_it := shop.get_preview()
	check_eq(try_it.get_count_text(), "3 of 4", "its place among the themes")
	try_it.turn(1)
	check_eq(shop.get_preview_title(), "Astralite Cosmic", "a swipe goes to the next theme")
	try_it.turn(1)
	check_eq(shop.get_preview_title(), "Ember Forge", "and round to the first")
	try_it.turn(-2)
	check_eq(shop.get_preview_title(), "Coral Reef", "and back")
	var board := try_it.get_board_view()
	var arrows := board.get_board().arrow_count()
	board.tap_at(board.cell_to_local(Vector2i(0, 0)))
	check_eq(board.get_board().arrow_count(), arrows - 1, "a tapped arrow leaves the board")
	shop.get_preview_buy_button().pressed.emit()
	shop.get_confirm_buy_button().pressed.emit()
	check_eq(shop.get_popup_title(), "CORAL REEF", "bought from the preview")
	check(main.get_shop().owns(ShopStore.THEME_CORAL), "the theme is owned")
	shop.handle_back()
	check(shop.is_preview_open(), "back closes the card, the preview stays")
	check_eq(try_it.get_count_text(), "Owned", "now marked Owned")
	check_eq(try_it.get_buy_text(), "Use it now", "and it can be put on")
	try_it.get_buy_button().pressed.emit()
	check_eq(main.get_arrow_theme()["id"], "coral_reef", "Use it now wears the theme")
	check_eq(try_it.get_buy_text(), "In use", "and says so")
	shop.handle_back()
	check(not shop.is_preview_open(), "back closes the preview")
	check_eq(shop.get_price_text(ShopStore.THEME_CORAL), "Owned", "the Shop shows it owned")
	# A chain skin: the preview breaks its chain live; bought, it can be worn.
	(shop.find_child("Preview_" + ShopStore.CHAIN_PHOENIX, true, false) as Button).pressed.emit()
	check_eq(shop.get_preview_title(), "Phoenix Flight", "a chain skin opens the preview too")
	main.get_profile().set_chain_skin("phoenix_flight")
	check_eq(main.get_chain_skin(), "", "not worn before it is bought")
	shop.get_preview_buy_button().pressed.emit()
	check(shop.is_confirm_open(), "it asks first")
	shop.get_confirm_buy_button().pressed.emit()
	check_eq(shop.get_popup_title(), "PHOENIX FLIGHT", "bought")
	check_eq(main.get_chain_skin(), "phoenix_flight", "then worn on every theme")
	check(main.get_profile().premium_worn, "with its own lock break")
	main.get_profile().set_chain_skin("")
	shop.handle_back()
	shop.handle_back()
	# The Sovereign Crown, locked: chains and a padlock, PREVIEW unlocks it
	# for a look (and locks it again), BUY sits beside it.
	(shop.find_child("CrownLockedOpen", true, false) as Button).pressed.emit()
	check(shop.is_crown_locked_open() and not shop.is_crown_previewing(), "the crown opens locked")
	check_eq(shop.get_crown_preview_button().label.text, "PREVIEW", "with PREVIEW at the bottom")
	check(shop.get_crown_buy_button().visible, "and BUY beside it")
	shop.get_crown_preview_button().pressed.emit()
	await wait_seconds(1.2)
	check(shop.is_crown_previewing(), "PREVIEW unlocks the crown")
	check_eq(shop.get_crown_preview_button().label.text, "LOCK AGAIN", "and can lock it again")
	shop.handle_back()
	check(not shop.is_crown_locked_open(), "back closes the crown page")
	# Royal Set detail: buying plays the Sovereign Crown's legendary reveal.
	(shop.find_child("Royal_" + ShopStore.ROYAL_SET, true, false) as Button).pressed.emit()
	check(shop.is_royal_detail_open(), "the Royal Set opens its detail")
	shop.get_royal_buy_button().pressed.emit()
	check(not main.get_shop().owns(ShopStore.SOVEREIGN_CROWN), "the Royal Set asks first too")
	shop.get_confirm_buy_button().pressed.emit()
	check(main.get_shop().owns(ShopStore.SOVEREIGN_CROWN), "the crown is owned")
	check(main.get_progress().is_new_prize(FrameCatalog.SOVEREIGN) and main.get_progress().is_new_prize(ShopStore.ROYAL_PLATE), "bought: the frame and plate are new (gift badges lead to them)")
	check_eq(main.get_progress().new_prize_count(ProgressStore.NEW_ON_PROFILE), 2, "two new on the Profile path")
	check(shop.is_reveal_open() and not shop.is_popup_open(), "the legendary reveal, not the card")
	var crown := shop.get_reveal_crown()
	check(shop.is_reveal_playing() and not crown.visible, "the reveal opens with the summoning")
	check(main.get_feedback().crown_reveal_played, "with its own sound, timed to the whole show")
	await wait_seconds(ShopScreen.RV_SUMMON + 0.2)
	check(crown.is_revealing(), "then the crown forms")
	await wait_frames(2)
	check(crown.get_frame_index(SovereignFrame.REVEAL) >= 0, "showing a reveal frame")
	shop.get_reveal_equip_button().pressed.emit()
	check(not shop.is_reveal_open() and shop.is_royal_detail_open(), "Equip closes the reveal")
	check_eq(main.get_profile().frame_id, FrameCatalog.SOVEREIGN, "and puts the crown on")
	shop.handle_back()
	check(not shop.is_royal_detail_open(), "back closes the detail")
	shop.handle_back()
	await wait_frames(1)
	check(main.get_current_screen() is HomeScreen, "back to Home")
	var home := main.get_current_screen() as HomeScreen
	check(not home.get_shop_gift().visible, "claimed: the Shop button's gift is gone")
	check(not home.get_coins_gift().visible, "and the coins capsule's")
	main.daily_date_override = "2026-11-25"
	home.refresh_shop_gift()
	check(home.get_shop_gift().visible, "a new day brings it back")
	main.daily_date_override = "2026-11-24"
	var worn := main.get_current_screen().find_children("*", "AnimatedFrame", true, false)
	check(worn.any(func(frame: AnimatedFrame) -> bool: return frame.frame_id == FrameCatalog.SOVEREIGN), "Home's avatar wears the crown")
	# Customize: the crown and the plate can be worn.
	main.show_customize()
	await wait_frames(1)
	var customize := main.get_current_screen() as CustomizeScreen
	customize.show_plates()
	customize.get_tile("royal_plate").pressed.emit()
	check_eq(main.get_profile().plate_id, "royal_plate", "the Royal Name Plate is worn")
	check_eq(main.get_feedback().last_sound, Feedback.Sound.EQUIP, "put on with a soft latch")
	check(customize.find_child("ThemeTab", true, false) == null and customize.find_child("PlateTab", true, false) != null, "arrow themes are only in Settings, with their preview")
	check_eq(main.get_arrow_theme()["id"], "coral_reef", "Coral Reef is on the board")
	main.show_profile()
	await wait_frames(1)
	var game := await _open_game(main)
	check(game.find_children("*", "BoardView", true, false).any(func(board: BoardView) -> bool: return board.has_board_card()), "levels use its board")
	await _shutdown(main)


func test_profile_shows_the_wallet() -> void:
	var main: Main = await _boot("flow_profile_wallet")
	(main.get_current_screen() as SplashScreen).skip()
	await wait_frames(1)
	main.get_shop().add_coins(1240)
	main.show_profile()
	await wait_frames(2)
	var profile := main.get_current_screen() as ProfileScreen
	check_eq(profile.get_wallet_text(), "1,240 %s" % AchievementsScreen.with_commas(main.get_shop().diamonds()), "MY STATS shows the coins and diamonds")
	profile.get_wallet_button().pressed.emit()
	await wait_frames(2)
	check(main.get_current_screen() is ShopScreen, "the wallet opens the Shop")
	await _shutdown(main)


func test_royal_set_sells_just_the_plate_to_a_crown_owner() -> void:
	var main: Main = await _boot("flow_royal_rest")
	(main.get_current_screen() as SplashScreen).skip()
	await wait_frames(1)
	main.show_shop()
	await wait_frames(2)
	var shop := main.get_current_screen() as ShopScreen
	check(not shop.is_royal_plate_only() and shop.get_royal_marks() == Vector2i.ZERO, "the whole set at first")
	shop.get_buy_button(ShopStore.SOVEREIGN_CROWN).pressed.emit()
	shop.get_confirm_buy_button().pressed.emit()
	shop.handle_back()
	check(shop.is_royal_plate_only(), "the frame is owned: just the plate shows")
	check_eq(shop.get_royal_marks(), Vector2i(1, 0), "the frame is marked Purchased")
	check_eq(shop.get_price_text(ShopStore.ROYAL_SET), ShopStore.ROYAL_UPGRADE_PRICE, "at the plate's price")
	shop.get_buy_button(ShopStore.ROYAL_SET).pressed.emit()
	check_eq(shop.get_confirm_texts(), PackedStringArray(["Royal Name Plate", ShopStore.ROYAL_UPGRADE_PRICE]), "it asks about the plate")
	shop.get_confirm_buy_button().pressed.emit()
	check(shop.is_popup_open() and not shop.is_reveal_open(), "the crown is not unlocked a second time")
	check_eq(shop.get_popup_title(), "NAME PLATE", "the plate is what was bought")
	shop.handle_back()
	check_eq(shop.get_royal_marks(), Vector2i(1, 1), "both are marked")
	check(not shop.is_royal_plate_only(), "the set shows whole again")
	check_eq(shop.get_price_text(ShopStore.ROYAL_SET), "Owned", "and is owned")
	await _shutdown(main)


func test_a_long_streak_gives_the_crown() -> void:
	var path := temp_save_path("streak_crown")
	var shop := ShopStore.new(path)
	var daily := StreakOf.new(ShopStore.CROWN_STREAK - 1)
	shop.daily = daily
	var before := ShopStore.current
	ShopStore.current = shop
	check(not FrameCatalog.is_unlocked(FrameCatalog.SOVEREIGN, null, 999), "99 days: not yet")
	check_eq(FrameCatalog.unlock_hint(FrameCatalog.SOVEREIGN), "In the Shop, or a 100-day streak", "it says how")
	daily.best = ShopStore.CROWN_STREAK
	check(FrameCatalog.is_unlocked(FrameCatalog.SOVEREIGN, null, 0), "100 days: the crown is free")
	check_eq(shop.price_of(ShopStore.ROYAL_SET), ShopStore.ROYAL_UPGRADE_PRICE, "and the Royal Set costs its owners' price")
	ShopStore.current = before
	remove_file(path)


class StreakOf extends DailyStore:
	var best: int
	func _init(days: int) -> void:
		best = days
	func best_streak() -> int:
		return best


func test_daily_streak_freeze_and_treasure_popups() -> void:
	var main: Main = await _boot("flow_daily_freeze")
	(main.get_current_screen() as SplashScreen).skip()
	await wait_frames(1)
	var store := main.get_daily()
	# A 19-day run ending 22 Nov; 23 Nov missed; today is 24 Nov.
	for day: int in range(4, 23):
		store.record_solve("2026-11-%02d" % day, 0)
	store.add_freeze()
	main.show_daily()
	await wait_frames(2)
	var daily := main.get_current_screen() as DailyScreen
	var popup := daily.get_popup()
	check_eq(popup.page, DailyPopup.Page.RISK, "a missed day with a freeze held asks first")
	check_eq(main.get_feedback().last_sound, Feedback.Sound.NOTICE, "with a soft knock")
	check(popup.get_texts().has("19 DAY STREAK"), "names the streak at risk")
	popup.get_primary_button().pressed.emit()
	check_eq(popup.page, DailyPopup.Page.CONFIRM, "always confirms before spending")
	check_eq(store.freezes(), 2, "nothing spent yet")
	popup.get_secondary_button().pressed.emit()
	check_eq(popup.page, DailyPopup.Page.RISK, "Cancel goes back")
	popup.get_primary_button().pressed.emit()
	popup.get_primary_button().pressed.emit()
	check_eq(popup.page, DailyPopup.Page.PROTECTED, "streak protected")
	check_eq(main.get_feedback().last_sound, Feedback.Sound.STREAK_SAVED, "with the frost and the flame kept")
	check_eq(store.freezes(), 1, "one freeze used")
	check(store.is_frozen("2026-11-23"), "the missed day is frozen")
	check_eq(daily.get_streak_text(), "19-DAY STREAK", "the page shows the kept streak")
	check(daily.handle_back(), "back closes the popup first")
	check(not popup.visible, "closed")
	store.record_solve("2026-11-24", 0)
	var hints_before := main.get_hints().get_hints()
	main.show_daily()
	await wait_frames(2)
	daily = main.get_current_screen() as DailyScreen
	popup = daily.get_popup()
	check_eq(popup.page, DailyPopup.Page.TREASURE, "20 days in a row opens the treasure")
	var chest := popup.get_chest_panel()
	check(chest.visible and chest.is_found_mode(), "the Vault's chest floats in")
	chest.get_collect_button().pressed.emit()
	check(not chest.is_found_mode(), "OPEN plays the opening")
	check_eq(chest.get_title_text(), "STREAK FREEZE", "the prize rises")
	check_eq(main.get_hints().get_hints(), hints_before + DailyPopup.TREASURE_HINTS, "3 hints added")
	check_eq(store.freezes(), 2, "and a Streak Freeze")
	chest.get_collect_button().pressed.emit()
	check_eq(popup.page, DailyPopup.Page.FREEZE, "the first freeze earned is explained")
	popup.get_primary_button().pressed.emit()
	check(not popup.visible, "Got it closes")
	main.show_daily()
	await wait_frames(2)
	check(not (main.get_current_screen() as DailyScreen).get_popup().visible, "nothing asked twice")
	await _shutdown(main)


func test_daily_free_sovereign_crown_flow() -> void:
	var main: Main = await _boot("flow_daily_crown")
	main.daily_date_override = "2026-11-24"
	await wait_frames(1)
	var store := main.get_daily()
	# 99 days in a row up to yesterday: today is the last day.
	for back: int in range(1, ShopStore.CROWN_STREAK):
		store.record_solve(DailyDate.add_days("2026-11-24", -back), 0)
	main.show_daily()
	await wait_frames(2)
	var daily := main.get_current_screen() as DailyScreen
	check(daily.get_crown_card() != null, "the Daily shows the free crown card")
	var texts := daily.get_crown_texts()
	check_eq(texts[0], "LAST DAY · FREE MYTHIC FRAME", "the last day is called out")
	check_eq(texts[1], "Solve today!", "solve today to win it")
	# Tapping the card opens the crown's page in the Shop; back returns.
	daily.get_crown_card().pressed.emit()
	await wait_frames(2)
	var shop := main.get_current_screen() as ShopScreen
	check(shop != null and shop.is_crown_locked_open(), "the card opens the Sovereign Crown page")
	shop.handle_back()
	await wait_frames(2)
	check(main.get_current_screen() is DailyScreen, "back goes straight to the Daily")
	# Day 100: the crown is won; its moment shows once (after the treasure).
	store.record_solve("2026-11-24", 0)
	store.claim_treasure("2026-11-24")
	store.mark_freeze_seen()
	main.show_daily()
	await wait_frames(2)
	daily = main.get_current_screen() as DailyScreen
	var popup := daily.get_popup()
	check_eq(popup.page, DailyPopup.Page.CROWN, "100 days in a row: the Sovereign Crown is unlocked")
	check_eq(main.get_feedback().last_sound, Feedback.Sound.CROWN_EARNED, "with its own warm swell")
	check(popup.get_texts().has("MYTHIC FRAME · UNLOCKED FREE"), "free, forever")
	popup.get_primary_button().pressed.emit()
	check(not popup.visible, "EQUIP NOW closes it")
	check_eq(main.get_profile().frame_id, FrameCatalog.SOVEREIGN, "and wears the crown")
	check_eq(daily.get_crown_texts()[0], "MYTHIC FRAME · YOURS", "the card now says it is yours")
	main.show_daily()
	await wait_frames(2)
	check(not (main.get_current_screen() as DailyScreen).get_popup().visible, "shown only once")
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
	check(game.get_state() in [GameScreen.State.INTRO, GameScreen.State.PLAYING], "and does not disturb the new level")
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


## Out of moves → Shop opens over the level; Back returns to the same
## board, and coins bought there are ready on the card.
func test_out_of_moves_shop_keeps_the_level() -> void:
	var main: Main = await _boot("flow_moves_shop")
	var game: GameScreen = await _open_game(main)
	await _start_generated_level(game, 10)
	var arrows := game.get_board_view().get_board().arrow_count()
	for tap: int in 3:
		_tap_wrong(game)
	await wait_seconds(BrokenKeyFx.duration() + 0.8)
	var panel := game.get_out_of_moves_panel()
	check(panel.get_coin_button().disabled, "no coins yet")
	panel.get_shop_button().pressed.emit()
	await wait_frames(3)
	check(main.is_shop_over_game(), "the Shop opens")
	check_eq(main.get_current_screen(), game, "over the same level")
	check_eq(main.get_shop_over_game().get_tab(), ShopScreen.BUY, "on the Buy tab (coin packs)")
	main.get_shop().add_coins(500)
	main.handle_back()
	await wait_frames(2)
	check(not main.is_shop_over_game(), "Back closes the Shop")
	check_eq(game.get_state(), GameScreen.State.OUT_OF_MOVES, "the level still waits")
	check_eq(game.get_board_view().get_board().arrow_count(), arrows, "with the same board")
	check(panel.visible and not panel.get_coin_button().disabled, "the coins are ready to use")
	await _shutdown(main)


## Out of moves: 200 coins buy one more move, after a second tap; too few
## coins leave the button faded.
func test_coins_buy_one_more_move() -> void:
	var main: Main = await _boot("flow_coin_move")
	var game: GameScreen = await _open_game(main)
	await _start_generated_level(game, 10)
	for tap: int in 3:
		_tap_wrong(game)
	await wait_seconds(BrokenKeyFx.duration() + 0.8)
	var panel := game.get_out_of_moves_panel()
	var coin := panel.get_coin_button()
	check(coin.visible and coin.disabled, "coin button shown, faded with no coins")
	check(not panel.get_restart_button().visible, "no Restart on the plain card")
	check(panel.get_shop_button().visible, "a Shop button instead")
	panel.get_restart_button().pressed.emit()
	main.get_shop().add_coins(250)
	await _start_generated_level(game, 10)
	for tap: int in 3:
		_tap_wrong(game)
	check_eq(game.get_state(), GameScreen.State.OUT_OF_MOVES, "out of moves again")
	await wait_seconds(BrokenKeyFx.duration() + 0.8)
	check(coin.visible and not coin.disabled, "enough coins: ready")
	coin.pressed.emit()
	check(coin.is_asking(), "first tap asks")
	check_eq(main.get_shop().coins(), 250, "nothing spent yet")
	coin.pressed.emit()
	check_eq(main.get_shop().coins(), 50, "200 coins spent")
	check_eq(main.get_feedback().last_sound, Feedback.Sound.COIN_SPEND, "the coins are heard leaving")
	check_eq(game.get_state(), GameScreen.State.PLAYING, "playing again")
	check_eq(game.get_move_budget().remaining(), 1, "with one more move")
	check(not panel.visible, "card closed")
	await _shutdown(main)


## The Daily: 15 coins for the day's first solve, a bonus on streak
## milestones (7 / 30 / 100 days), nothing for a replay.
func test_daily_gives_coins() -> void:
	check_eq(ShopStore.daily_coins(1), 15, "a plain day")
	check_eq(ShopStore.daily_coins(7), 45, "7 days: +30")
	check_eq(ShopStore.daily_coins(30), 115, "30 days: +100")
	check_eq(ShopStore.daily_coins(100), 415, "100 days: +400")
	check_eq(ShopStore.level_coins(1), 5, "one star")
	check_eq(ShopStore.level_coins(2), 10, "two stars")
	var main: Main = await _boot("flow_daily_coins")
	main.show_daily_game()
	await wait_frames(1)
	var game := main.get_current_screen() as GameScreen
	game.get_board_view().finish_intro()
	if game.get_twist_popup().visible:
		game.get_twist_popup().get_got_it_button().pressed.emit()
	var diamonds := main.get_shop().diamonds()
	check(await _clear_level(game), "Daily solved")
	# Achievements unlocked by the solve pay their own coins and diamonds.
	var medals := 0
	var unlocked := 0
	for definition: Dictionary in AchievementTracker.DEFINITIONS:
		if main.get_achievements().is_unlocked(definition["id"]):
			medals += ShopStore.achievement_coins(int(definition["tier"]))
			unlocked += 1
	check_eq(main.get_shop().coins() - medals, 15, "15 coins for the Daily")
	check_eq(main.get_shop().diamonds() - diamonds, ShopStore.ACHIEVEMENT_DIAMONDS * unlocked, "2 diamonds for each medal")
	await wait_seconds(CompletePanel.BURST_AT + 2.5)
	check_eq(game.get_complete_panel().get_coins_text(), "+15", "shown on the card")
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
	_start_play(game)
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
	# Level 1 opens with How to play; Back first closes that.
	game.get_board_view().finish_intro()
	main.handle_back()
	check_eq(game.get_state(), GameScreen.State.PLAYING, "back closes How to play and starts play")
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
	var version := panel.get_version_label()
	var back := panel.get_back_button()
	var bottom := version.get_global_rect().end.y
	check(panel.get_global_rect().size.y <= 1280.5, "measured on a 720 x 1280 screen (%d)" % panel.get_global_rect().size.y)
	check(back.get_global_rect().position.y >= 32.0, "Settings top (Back) keeps its margin (%d)" % back.get_global_rect().position.y)
	check(bottom <= panel.get_global_rect().end.y + 0.5, "Settings fits a 16:9 phone (version line ends at %d of %d)" % [bottom, panel.get_global_rect().end.y])
	tree.root.size = old_size
	await wait_frames(2)
	panel.get_reset_row().pressed.emit()
	check(panel.is_asking_reset() and not panel.get_reset_row().visible, "Reset asks first, in place of its row")
	panel.get_cancel_reset_button().pressed.emit()
	check(panel.get_reset_row().visible and not panel.is_asking_reset(), "Cancel puts the row back")
	panel.get_reset_row().pressed.emit()
	main.handle_back()
	check(main.is_settings_open() and not panel.is_asking_reset(), "Back takes the question away first")
	panel.get_arrow_style_row().pressed.emit()
	check(panel.is_arrow_style_open(), "Arrow style opens its page")
	var page := panel.get_arrow_style_page()
	panel.choose_theme("emerald")
	check_eq(main.get_settings().arrow_theme, "gold", "locked theme cannot be chosen")
	check_eq(page.get_shown_name(), "Emerald", "but the bar names it")
	check_eq(page.get_status(), "500 points to go", "with the points still needed")
	page.choose(ArrowStylePage.Tab.THEME, "coral_reef")
	check_eq(page.get_status(), "In the Shop", "a Shop theme says where it is")
	main.handle_back()
	check(main.is_settings_open() and not panel.is_arrow_style_open(), "Back returns to Settings")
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
	check_eq(game.get_state(), GameScreen.State.INTRO, "the tip waits in a pop-up")
	game.get_board_view().finish_intro()
	var popup := game.get_twist_popup()
	check(popup.visible and popup.get_tip() == game.get_tip_text(), "How to play shows the tip")
	check_eq(popup.get_overline_text(), "HOW TO PLAY", "as How to play")
	check_eq(popup.get_demos().size(), 1, "with its lesson playing on a little board")
	check_eq(popup.get_got_it_button().text, "LET'S PLAY", "and LET'S PLAY")
	popup.get_got_it_button().pressed.emit()
	check_eq(game.get_state(), GameScreen.State.PLAYING, "play starts when it closes")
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
	for number: int in range(1, 7):
		var tip := levels.get_level(number).tip
		check(tip.is_empty() or TwistPopup.LESSONS.has(tip), "level %d's tip has its own lesson" % number)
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


func test_the_game_screen_follows_the_theme() -> void:
	var main: Main = await _boot("flow_theme_screen")
	var game: GameScreen = await _open_game(main)
	await _start_generated_level(game, 30)
	var title := game.get_node("%LevelTitle") as Label
	var icon := (game.get_node("%PauseButton") as Button).icon
	var counters := (game.get_node("%ArrowsLabel") as Label).get_theme_color("font_color")
	check(not game.get_theme_scene().visible, "Gold keeps the plain screen")
	for id: String in ["ruby", "snowflake"]:
		game.set_arrow_theme(ArrowTheme.find(id))
		await wait_frames(1)
		check(not game.get_theme_scene().visible and not game.get_board_view().has_board_card(), "%s keeps the plain screen" % id)
	for id: String in ThemeScreen.LOOKS:
		var look: Dictionary = ThemeScreen.LOOKS[id]
		game.set_arrow_theme(ArrowTheme.find(id))
		await wait_frames(1)
		check_eq(ArrowTheme.find(id)["id"], id, "%s is a theme" % id)
		check(ResourceLoader.exists(ThemeScreen.scene_path(id)), "%s has its scene" % id)
		check(game.get_theme_scene().visible, "%s shows it" % id)
		check_eq(game.get_theme_scene().is_moving(), ThemeScreen.MOTION.has(id), "%s moves if it has motion" % id)
		game.get_theme_scene().set_calm(true)
		check(not game.get_theme_scene().is_moving(), "%s is still with reduced motion" % id)
		game.get_theme_scene().set_calm(false)
		check_eq(title.get_theme_color("font_color"), look["title"], "%s colours the title" % id)
		check(game.get_board_view().has_board_card(), "%s has a board card" % id)
		# Light and dark mode leave a themed screen alone.
		for light: bool in [true, false]:
			Palette.set_light(light)
			Palette.apply_to_node(game)
			check_eq(title.get_theme_color("font_color"), look["title"], "%s keeps its title in both modes" % id)
			check_eq((game.get_node("%HintCount") as Label).get_theme_color("font_color"), look["ink"], "%s keeps its hint count in both modes" % id)
		check(contrast(look["text"], Color(look["panel"], 1.0)) >= 4.5, "%s counters read well" % id)
	Palette.set_light(main.get_settings().light_mode)
	Palette.apply_to_node(game)
	game.set_arrow_theme(ArrowTheme.find("gold"))
	check(not game.get_theme_scene().visible and not game.get_board_view().has_board_card(), "back to Gold: the plain screen")
	check(not title.has_theme_color_override("font_color"), "with its own title")
	check_eq((game.get_node("%PauseButton") as Button).icon, icon, "and its own buttons")
	check_eq((game.get_node("%ArrowsLabel") as Label).get_theme_color("font_color"), counters, "and counters")
	await _shutdown(main)


static func contrast(a: Color, b: Color) -> float:
	var first := a.srgb_to_linear().get_luminance() + 0.05
	var second := b.srgb_to_linear().get_luminance() + 0.05
	return maxf(first, second) / minf(first, second)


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
	game.use_hint()
	check_eq(main.get_hints().get_hints(), HintStore.STARTER_HINTS - 1, "tapping again spends nothing while the hinted arrow waits")
	check_eq(game.get_hint_target(), target, "the same arrow keeps its glow")
	var view := game.get_board_view()
	for other: Arrow in board.get_arrows():
		if other.id != target and board.can_exit(other.id):
			view.tap_at(view.cell_to_local(other.cell))
			break
	check(game.is_hint_active() and game.get_hint_target() != -1, "releasing another arrow keeps the hint")
	game.use_hint()
	check_eq(main.get_hints().get_hints(), HintStore.STARTER_HINTS - 1, "and the button still rests")
	target = game.get_hint_target()
	view.tap_at(view.cell_to_local(board.get_arrow(target).cell))
	check_eq(game.get_hint_target(), -1, "the glow goes when the arrow leaves")
	check(not game.is_hint_active(), "and the hint button works again")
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
	await wait_frames(1)
	var sound_switch := panel.get_toggle("sound_enabled").get_node("Switch") as SmoothSwitch
	check(sound_switch.is_on() and is_equal_approx(sound_switch.get_amount(), 1.0), "the switch starts on")
	panel.get_toggle("sound_enabled").button_pressed = false
	await wait_frames(2)
	check(not sound_switch.is_on(), "the switch turns off")
	check(sound_switch.get_amount() > 0.0 and sound_switch.get_amount() < 1.0, "sliding, not jumping")
	await wait_seconds(SmoothSwitch.SECONDS + 0.05)
	check(is_zero_approx(sound_switch.get_amount()), "and settles off")
	panel.get_toggle("reduced_motion").button_pressed = true
	check(not main.get_settings().sound_enabled and main.get_settings().reduced_motion, "store updated")
	var reloaded := SettingsStore.new(_paths[1])
	reloaded.load_settings()
	check(not reloaded.sound_enabled and reloaded.reduced_motion, "saved immediately")
	panel.close()
	var game: GameScreen = await _open_game(main)
	check(not game.get_board_view().is_intro_playing(), "reduced motion skips the level-start fly-in")
	await _shutdown(main)


func test_arrow_style_chains_and_locks() -> void:
	var main: Main = await _boot("flow_style")
	main.open_settings()
	await wait_frames(1)
	var panel := main.get_settings_panel()
	panel.open_arrow_style()
	var page := panel.get_arrow_style_page()
	page.show_tab(ArrowStylePage.Tab.CHAINS)
	page.get_tile(ArrowStylePage.Tab.CHAINS, "phoenix_flight").pressed.emit()
	check_eq(page.get_status(), "In the Shop", "a Shop chain skin says where it is")
	check_eq(main.get_chain_skin(), "", "and is not worn")
	main.get_shop().buy(ShopStore.CHAIN_PHOENIX, main.get_hints(), main.get_daily())
	page.get_tile(ArrowStylePage.Tab.CHAINS, "phoenix_flight").pressed.emit()
	check_eq(main.get_chain_skin(), "phoenix_flight", "bought, one tap wears it")
	check_eq(main.get_feedback().last_sound, Feedback.Sound.EQUIP, "with the equip sound")
	page.show_tab(ArrowStylePage.Tab.LOCKS)
	check_eq(page.get_shown_name(), "Skin's own", "its locks break its own way")
	# PREVIEW works on every tab: here the keys leave and the chains break.
	page.choose(ArrowStylePage.Tab.LOCKS, "firework")
	page.get_preview_button().pressed.emit()
	await wait_frames(2)
	var preview := panel.get_preview_panel()
	check(preview.visible and preview.get_status_text() == "Locked", "a locked lock break can be previewed")
	var sample := preview.get_board_view()
	check_eq(sample.arrow_lock_break, "firework", "its board wears it")
	var left := sample.get_board().arrow_count()
	sample.finish_intro()
	await wait_seconds(ThemePreviewPanel.RELEASE_DELAY + 0.2)
	check_eq(sample.get_board().arrow_count(), left - 1, "a key leaves by itself")
	main.handle_back()
	check(not preview.visible and panel.is_arrow_style_open(), "Back returns to Arrow style")
	for id: String in LockBreak.STYLES:
		check(page.get_tile(ArrowStylePage.Tab.LOCKS, id) != null, "%s is listed" % id)
	# The light switch builds the page again in the other colours.
	panel.get_dark_mode_toggle().button_pressed = true
	await wait_seconds(SmoothSwitch.SECONDS + 0.1)
	await wait_frames(3)
	check(panel.is_arrow_style_open(), "the page stays open through a light change")
	panel.close_arrow_style()
	panel.get_dark_mode_toggle().button_pressed = false
	await wait_seconds(SmoothSwitch.SECONDS + 0.1)
	await wait_frames(3)
	check(not panel.get_dark_mode_toggle().button_pressed and Palette.is_light, "the switch follows")
	await _shutdown(main)


func test_try_boards_can_be_cleared() -> void:
	check(BoardSolver.is_solvable(ShopPreview.try_board()), "every arrow can leave")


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
	check((main.get_current_screen() as HomeScreen).get_level_text().begins_with("LEVEL 1 "), "Home shows level 1")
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
	# The level whose clear first reaches 500 points (Emerald).
	var target := 500 / ProgressStore.POINTS_PER_LEVEL
	main.get_progress().record_level_completed(target - 1)
	var game := await _open_game(main)
	game.play_level(target)
	await wait_frames(2)
	check(await _clear_level(game), "level %d cleared" % target)
	var skins := game.get_skin_panel()
	check(not skins.visible, "not over the Level complete panel")
	game.get_complete_panel().get_next_button().pressed.emit()
	if game.get_vault_chest().visible:
		game.get_vault_chest().get_later_button().pressed.emit()
	await wait_frames(2)
	check(skins.visible, "the new skin pop-up follows Level complete")
	check_eq(skins.get_theme_id(), "emerald", "it shows Emerald")
	await wait_seconds(SkinUnlockPanel.ARRIVE_SECONDS + SkinUnlockReveal.SNAP_AT + SkinUnlockReveal.FALL_SECONDS + 0.3)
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


func test_tapping_the_new_skin_card_skips_to_the_end() -> void:
	var main: Main = await _boot("flow_skin_skip")
	main.open_settings()
	await wait_frames(2)
	main.get_settings_panel().get_test_skin_button().pressed.emit()
	await wait_frames(2)
	var panel := main.get_test_skin_panel()
	check(not panel.is_finished(), "the entrance is still playing")
	check(panel.get_use_button().mouse_filter == Control.MOUSE_FILTER_IGNORE, "the hidden buttons take no taps yet")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	panel._on_tap(tap)
	check(panel.is_finished(), "a tap skips to the end")
	check(panel.get_reveal().is_revealed(), "the gem is free")
	check_eq(panel.get_use_button().modulate.a, 1.0, "USE IT is shown")
	check(panel.get_use_button().mouse_filter == Control.MOUSE_FILTER_STOP, "and takes taps")
	main.handle_back()
	await _shutdown(main)


func test_reduced_motion_shows_the_new_skin_card_already_unlocked() -> void:
	var main: Main = await _boot("flow_skin_reduced")
	main.get_settings().reduced_motion = true
	main.open_settings()
	await wait_frames(2)
	main.get_settings_panel().get_test_skin_button().pressed.emit()
	await wait_frames(2)
	var panel := main.get_test_skin_panel()
	check(panel.is_finished(), "no entrance to wait for")
	check(panel.get_reveal().is_revealed(), "the gem is already free")
	main.handle_back()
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
	check(not panel.get_dark_mode_toggle().button_pressed, "the Dark mode switch starts off")
	panel.get_dark_mode_toggle().button_pressed = true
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
	check(again.get_settings_panel().get_dark_mode_toggle().button_pressed, "Dark mode shows on")
	again.get_settings_panel().get_dark_mode_toggle().button_pressed = false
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
	var waited := 0
	while SoftLoader.is_busy() and waited < 300:
		await wait_frames(1)
		waited += 1
	var missing := customize.get_tile("girl_crown").find_children("*", "TextureRect", true, false).filter(func(art: TextureRect) -> bool: return art.name != "Lock" and art.texture == null)
	check(missing.is_empty(), "the avatars' pictures arrive after the screen opens")
	customize.get_tile("girl_crown").pressed.emit()
	await wait_frames(1)
	check_eq(main.get_profile().avatar_id, "girl_crown", "an avatar is chosen and saved")
	customize.show_frames()
	await wait_frames(1)
	customize.get_tile("sapphire_star").pressed.emit()
	await wait_frames(1)
	check_eq(main.get_profile().frame_id, "sapphire_star", "a frame is chosen and saved")
	check_eq(customize.get_preview_frame().frame_id, "sapphire_star", "and shown in the preview")
	main.handle_back()
	await wait_frames(2)
	var profile := main.get_current_screen() as ProfileScreen
	check(profile != null and profile.get_hero_frame().frame_id == "sapphire_star", "back to Profile, framed")
	main.show_home()
	await wait_frames(2)
	var home := main.get_current_screen() as HomeScreen
	check(home.get_frame() != null and home.get_frame().visible and home.get_frame().frame_id == "sapphire_star", "and the home badge")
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
	check(not FrameCatalog.is_unlocked("sapphire_star", null, 999), "theme frames need their achievement, not levels")
	check_eq(FrameCatalog.unlock_hint("galaxy"), "Clear level 20", "a locked everyday frame says how to open it")
	check_eq(FrameCatalog.unlock_hint("ruby_crown"), "Earn Crimsonite Keeper", "a locked theme frame names its achievement")
	check_eq(FrameCatalog.resolve("black_crystal"), FrameCatalog.NONE, "the removed Black Crystal frame is worn as no frame")
	var main: Main = await _boot("flow_locked_custom")
	main.show_customize()
	await wait_frames(2)
	var customize := main.get_current_screen() as CustomizeScreen
	customize.get_tile("boy_sunglasses").pressed.emit()
	await wait_frames(1)
	check_eq(main.get_profile().avatar_id, AvatarCatalog.BADGE, "a locked avatar is only tried on, not chosen")
	check(customize.get_preview_note().contains("Clear level 20"), "the preview says what opens it")
	# The photo rules come first, once.
	ProfilePhoto.terms_path = temp_save_path("flow_photo_terms")
	customize._pick_photo()
	check(customize.get_photo_rules() != null and not ProfilePhoto.has_agreed(), "the photo rules before the first photo")
	(customize.get_photo_rules().find_child("PhotoCancel", true, false) as Button).pressed.emit()
	check(customize.get_photo_rules() == null and not ProfilePhoto.has_agreed(), "Cancel: no photo, not agreed")
	customize._pick_photo()
	customize.handle_back()
	check(customize.get_photo_rules() == null and main.get_current_screen() == customize, "back closes the rules, stays")
	customize._pick_photo()
	(customize.get_photo_rules().find_child("PhotoAgree", true, false) as Button).pressed.emit()
	check(customize.get_photo_rules() == null and ProfilePhoto.has_agreed(), "I agree: kept")
	customize._pick_photo()
	check(customize.get_photo_rules() == null, "and not asked again")
	remove_file(ProfilePhoto.terms_path)
	ProfilePhoto.terms_path = ProfilePhoto.TERMS_PATH
	await _shutdown(main)
	AvatarCatalog.unlock_all = false
	FrameCatalog.unlock_all = false


func test_previewing_an_arrow_theme_shows_it_on_a_board() -> void:
	var main: Main = await _boot("flow_theme_preview")
	# The splash's own padlock sound must not cut across the preview's.
	if main.get_current_screen() is SplashScreen:
		(main.get_current_screen() as SplashScreen).skip()
		await wait_frames(1)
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
	main.get_settings().arrow_theme = "gold"
	panel.preview_theme()
	await wait_frames(2)
	check(preview.get_use_button().visible, "an unlocked theme can be used from the preview")
	preview.get_use_button().pressed.emit()
	await wait_frames(2)
	check(not preview.visible, "closes")
	check_eq(main.get_settings().arrow_theme, "emerald", "and the theme is chosen")
	await _shutdown(main)


func test_theme_preview_shows_its_scenery_and_sells_shop_items() -> void:
	var main: Main = await _boot("flow_preview_shop")
	main.open_settings()
	await wait_frames(2)
	var panel := main.get_settings_panel()
	panel.open_arrow_style()
	var page := panel.get_arrow_style_page()
	var preview := panel.get_preview_panel()
	for id: String in ThemeScreen.LOOKS:
		panel.choose_theme(id)
		panel.preview_theme()
		await wait_frames(2)
		check_eq(preview.get_theme_scene().get_theme_id(), id, "%s is previewed over its own scenery" % id)
		check_eq(preview.get_status_text(), "Sold in the Shop", "%s says how to get it" % id)
		check(preview.get_buy_button().is_visible_in_tree(), "%s can be bought there" % id)
		check(not (preview.find_child("LockedButton", true, false) as Button).visible, "with no LOCKED button beside it")
		var bottom := preview.get_buy_button().get_global_rect().end.y
		check(bottom <= preview.size.y, "%s fits the screen" % id)
		main.handle_back()
	check_eq(preview.get_theme_scene().get_theme_id(), "", "closing lets the picture go")
	panel.choose_theme("ruby")
	panel.preview_theme()
	await wait_frames(2)
	check_eq(preview.get_theme_scene().get_theme_id(), "", "a theme without scenery keeps the plain screen")
	check(not preview.get_buy_button().visible, "points themes are never sold")
	main.handle_back()
	# BUY asks first; Cancel and Back buy nothing.
	panel.choose_theme("moonlit")
	panel.preview_theme()
	await wait_frames(2)
	preview.get_buy_button().pressed.emit()
	var confirm := panel.get_purchase_confirm()
	check(confirm.visible, "BUY asks first")
	check_eq(confirm.get_texts(), PackedStringArray(["Moonlit", "$3.99"]), "naming the theme and its price")
	confirm.get_cancel_button().pressed.emit()
	check(not confirm.visible and not main.get_shop().owns(ShopStore.THEME_MOONLIT), "Cancel buys nothing")
	preview.get_buy_button().pressed.emit()
	main.handle_back()
	check(not panel.get_purchase_confirm().visible and preview.visible, "Back closes only the question")
	preview.get_buy_button().pressed.emit()
	panel.get_purchase_confirm().get_buy_button().pressed.emit()
	await wait_frames(2)
	check(main.get_shop().owns(ShopStore.THEME_MOONLIT), "BUY there buys it")
	check(preview.visible and preview.get_use_button().visible and not preview.get_buy_button().visible, "the preview now offers USE")
	check_eq(preview.get_status_text(), "It's yours now", "and says it is the player's")
	preview.get_use_button().pressed.emit()
	await wait_frames(2)
	check_eq(main.get_settings().arrow_theme, "moonlit", "USE puts it on")
	# A Shop chain skin is sold the same way.
	page.show_tab(ArrowStylePage.Tab.CHAINS)
	page.choose(ArrowStylePage.Tab.CHAINS, "phoenix_flight")
	page.get_preview_button().pressed.emit()
	await wait_frames(2)
	check_eq(preview.get_theme_scene().get_theme_id(), "moonlit", "chains are shown over the worn theme's scenery")
	preview.get_buy_button().pressed.emit()
	panel.get_purchase_confirm().get_buy_button().pressed.emit()
	await wait_frames(2)
	check(main.get_shop().owns(ShopStore.CHAIN_PHOENIX) and preview.get_use_button().visible, "bought from the preview too")
	await _shutdown(main)


func test_daily_card_has_the_premium_look() -> void:
	var main: Main = await _boot("flow_mode_cards")
	main.show_home()
	await wait_frames(3)
	var home := main.get_current_screen() as HomeScreen
	# Only the Daily remains (the Weekly mode was removed).
	check(home.find_child("WeeklyButton", true, false) == null, "no Weekly card on Home")
	var card := home.get_daily_button().find_child("DailyCard", true, false) as GradientCard
	check(card != null and card.vertical and card.border > 0.0, "the warm ember card (Home v2)")
	check(home.get_daily_button().find_child("PlayTodayPill", true, false) != null, "with its Play pill")
	check_eq(home.get_daily_status(), "New puzzle", "Daily shows its status")
	home.set_daily_status("Solved")
	check_eq(home.get_daily_status(), "Solved", "and updates")
	await _shutdown(main)


func test_choosing_a_country_flag_shows_on_profile() -> void:
	var main: Main = await _boot("flow_country")
	main.show_profile()
	await wait_frames(2)
	var profile := main.get_current_screen() as ProfileScreen
	profile.get_country_button().pressed.emit()
	await wait_frames(2)
	var picker := profile.get_country_picker()
	check(picker.visible, "Country opens the flag list")
	check(CountryCatalog.all().size() > 200, "every country is listed")
	check(picker.find_children("Country_*", "Button", true, false).size() < 40, "only the rows on screen are built, so it opens at once")
	var country_list := picker.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
	country_list.scroll_vertical = 1000000
	await wait_frames(2)
	check(picker.get_row("zw") != null and picker.get_row("af") == null, "scrolling brings the last country")
	country_list.scroll_vertical = 0
	await wait_frames(2)
	check(picker.get_row("af") != null, "and back to the first")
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
	# Home v2's profile chip shows the flag beside the name.
	var flag := (main.get_current_screen() as HomeScreen).find_child("HomeFlag", true, false) as FlagBadge
	check(flag != null and flag.visible and not flag.country.is_empty(), "Home's chip shows the round flag")
	await _shutdown(main)


func test_home_chip_full_name_shop_streak_treasure_and_ring_chest() -> void:
	var main: Main = await _boot("flow_home_chip")
	main.get_profile().set_player_name("Shoaib Aslam Kha")
	main.get_profile().set_plate("gold_plate")
	main.show_home()
	await wait_frames(2)
	var home := main.get_current_screen() as HomeScreen
	# The whole name shows: the chip grows past 190 to fit it.
	var label := home.find_child("PlayerName", true, false) as Label
	var font := label.get_theme_font("font")
	var needed := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
	check_eq(label.text, "Shoaib Aslam Kha", "the full name")
	check(label.size.x + 0.5 >= needed, "the name is not cut")
	check(home.get_view_all_button().custom_minimum_size.x > HomeScreen._px(190), "the chip grows for a long name")
	# Home shows no name plate (Profile does).
	check(home.find_children("*", "NamePlate", true, false).is_empty(), "no name plate on Home")
	# The Shop bag asks for the Shop.
	var shop := [false]
	home.shop_requested.connect(func() -> void: shop[0] = true)
	home.get_shop_button().pressed.emit()
	check(shop[0], "the Shop bag opens the Shop")
	# The leaderboard button: the place in the tier this week once joined.
	check_eq(home.get_leaderboard_rank_text(), "", "no place before joining")
	home.set_leaderboard_rank(1284)
	check_eq(home.get_leaderboard_rank_text(), "#1.2K", "the place on the button")
	var ranking := [false]
	home.leaderboard_requested.connect(func() -> void: ranking[0] = true)
	home.get_leaderboard_button().pressed.emit()
	check(ranking[0], "the button opens the leaderboard")
	check(main.get_current_screen() is LeaderboardScreen, "the leaderboard screen shows")
	main.handle_back()
	await wait_frames(2)
	home = main.get_current_screen() as HomeScreen
	check(home != null, "back returns Home")
	# The Streak Treasure counts the Daily streak toward 20.
	home.set_daily_streak(6)
	check_eq(home.get_streak_treasure_text(), "Day 6 / 20", "Streak Treasure: day 6 of 20")
	home.set_daily_streak(23)
	check_eq(home.get_streak_treasure_text(), "Day 3 / 20", "a new treasure after 20 days")
	var daily := [false]
	home.daily_requested.connect(func() -> void: daily[0] = true)
	home.get_streak_treasure_button().pressed.emit()
	check(daily[0], "the Streak Treasure opens the Daily")
	# The Vault chest rides the ring: it moves round as the levels are done.
	var chest := home.find_child("Logo", true, false).get_children().filter(func(n: Node) -> bool: return n is VaultIcon)[0] as VaultIcon
	home.set_vault_progress(1, 10, 0)
	var early := chest.position
	home.set_vault_progress(7, 10, 0)
	check(chest.position.distance_to(early) > 20.0, "the chest moves along the ring with the Vault's progress")
	var dial := home.find_child("Logo", true, false) as Control
	check(chest.get_rect().get_center().x < dial.size.x * 0.5, "at 7 of 10 the chest is on the ring's left")
	await _shutdown(main)


func test_vault_track_and_sheet() -> void:
	check_eq(VaultTrack.vault_level(1), LevelSequence.FIRST_CHALLENGE_LEVEL, "Vault 1 is the first challenge")
	var levels := LevelSequence.new(load("res://levels/level_catalog.tres"))
	for number: int in range(1, 15):
		var level := VaultTrack.vault_level(number)
		check_eq(level, levels.challenge_level(number - 1), "Vault %d sits on its challenge level" % number)
		check_eq(VaultTrack.vault_number_at(level), number, "and is found there")
		check_eq(VaultTrack.vaults_up_to(level - 1), number - 1, "cleared count just before it")
	check_eq(VaultTrack.vault_number_at(LevelSequence.FIRST_CHALLENGE_LEVEL + 1), 0, "ordinary levels are not Vaults")
	check_eq(VaultTrack.pick(PackedStringArray(), VaultTrack.CREST_CHANCE)["id"], "lockpicker", "the lowest roll past the crest chance: the first common prize")
	check_eq(VaultTrack.pick(PackedStringArray(), 0.999)["rarity"], VaultTrack.LEGENDARY, "the highest roll: a legendary one")
	var odds := VaultTrack.odds(PackedStringArray())
	check(is_equal_approx(odds[VaultTrack.COMMON], 0.6) and is_equal_approx(odds[VaultTrack.RARE], 0.3) and is_equal_approx(odds[VaultTrack.LEGENDARY], 0.1), "odds 60 / 30 / 10")
	var all := PackedStringArray()
	for entry: Dictionary in VaultTrack.PRIZES:
		all.append(entry["id"])
	check_eq(VaultTrack.pick(all, 0.5)["kind"], VaultTrack.KIND_WALLET, "everything found: chests hold coins and diamonds")
	check_eq([VaultTrack.WALLET_PRIZE["coins"], VaultTrack.WALLET_PRIZE["diamonds"]], [200, 20], "200 coins and 20 diamonds")
	check_eq(VaultTrack.title_for(PackedStringArray(["safecracker", "lockpicker"]))["name"], "Safecracker", "the best title")
	# Many openings: never a repeat, legendary prizes come late on average.
	var store := ProgressStore.new(temp_save_path("vault_rolls"))
	# Every regular prize, then two chests of hints.
	var chests := VaultTrack.PRIZES.size() + 2
	store.record_level_completed(VaultTrack.vault_level(chests))
	check_eq(store.get_chests_to_open(), chests, "a chest per Vault cleared")
	var crests := PackedStringArray()
	for entry: Dictionary in VaultTrack.CREST_PRIZES:
		crests.append(entry["id"])
	for index: int in chests:
		store.open_vault_chest(0.06 + index * 0.93 / chests)
	var regular := Array(store.get_vault_prizes()).filter(func(id: String) -> bool: return not crests.has(id))
	check_eq(regular.size(), VaultTrack.PRIZES.size(), "every prize, no repeats")
	check_eq(store.get_chests_to_open(), 0, "every chest opened")
	check_eq(store.get_points(), VaultTrack.vault_level(chests) * ProgressStore.POINTS_PER_LEVEL + 3 * VaultTrack.BONUS_POINTS, "three titles add +20 each (chests of hints add no points)")
	check_eq(store.get_chests_opened(), chests, "chests of hints count as opened")
	store.reset()
	var main: Main = await _boot("flow_vault_sheet")
	main.get_progress().record_level_completed(VaultTrack.vault_level(2))
	main.show_home()
	await wait_frames(2)
	var home := main.get_current_screen() as HomeScreen
	check_eq(home.get_vault_text(), "Open 2 chests", "the pill counts the chests waiting")
	home.get_vault_pill().pressed.emit()
	await wait_frames(2)
	var sheet := main.get_vault_sheet()
	check(main.is_vault_open(), "the pill opens the Vault")
	check_eq(sheet.get_title_text(), "2 CHESTS TO OPEN", "two chests waiting")
	check(sheet.get_odds_text().contains("LEGENDARY") and not sheet.get_odds_text().contains("%"), "the rarity key is shown, without odds (%s)" % sheet.get_odds_text())
	check_eq(sheet.get_collection().size(), VaultTrack.collection().size(), "the whole collection is listed")
	sheet.get_open_button().pressed.emit()
	var opening := main.get_vault_opening()
	check(opening.visible and not opening.is_found_mode(), "OPEN CHEST opens one")
	var prize := opening.get_entry()
	check(main.get_progress().owns_vault_prize(prize["id"]), "its prize is saved at once")
	opening.get_collect_button().pressed.emit()
	check_eq(sheet.get_title_text(), "YOUR CHEST IS HERE", "one left")
	check(sheet.get_collection()[prize["id"]], "the prize shows as found")
	sheet.get_open_button().pressed.emit()
	opening.get_collect_button().pressed.emit()
	check_eq(sheet.get_title_text(), "VAULT 3", "then the countdown to the next Vault")
	check(not sheet.get_open_button().visible, "nothing left to open")
	main.handle_back()
	check(not main.is_vault_open(), "Back closes it")
	var title := VaultTrack.title_for(main.get_progress().get_vault_prizes())
	main.show_profile()
	await wait_frames(2)
	check_eq((main.get_current_screen() as ProfileScreen).get_vault_title_text(), String(title.get("name", "")), "the Profile wears the best title found")
	await _shutdown(main)


func test_vault_exit_trails() -> void:
	var main: Main = await _boot("flow_vault_trails")
	check_eq(main.get_arrow_theme().get("exit_trail", ""), "", "the default theme has no trail")
	main.get_profile().set_trail("sparks")
	check_eq(main.get_exit_trail(), "", "a trail still in its chest is not worn")
	main.get_progress().record_level_completed(VaultTrack.vault_level(1))
	# The second prize in the list (weight 6 to 12 of 80, past the crest
	# chance): a roll of 0.16.
	check_eq(main.get_progress().open_vault_chest(0.16)["id"], "sparks", "a chest gives Sparks")
	check_eq(main.get_arrow_theme().get("exit_trail", ""), "sparks", "once found every theme wears it")
	check_eq(ArrowTheme.find("ruby").get("exit_trail"), "ember", "the theme itself keeps its own trail")
	# Trails are chosen in Settings, beside the arrow theme (even mid-level).
	main.show_game()
	await wait_frames(2)
	var view := (main.get_current_screen() as GameScreen).get_board_view()
	main.open_settings()
	await wait_frames(1)
	var panel := main.get_settings_panel()
	panel.open_arrow_style()
	var page := panel.get_arrow_style_page()
	check(page.get_tab() == ArrowStylePage.Tab.THEME, "Arrow style opens on Theme")
	page.show_tab(ArrowStylePage.Tab.TRAIL)
	var trail_tile := func(id: String) -> Button: return page.get_tile(ArrowStylePage.Tab.TRAIL, id)
	check(trail_tile.call("") != null and trail_tile.call("lightning") != null, "Theme default and the three trails are listed")
	(trail_tile.call("lightning") as Button).pressed.emit()
	check_eq(page.get_shown_name() + " · " + page.get_status(), "Lightning · Found in Vault chests", "a locked trail says where to find it")
	check_eq(main.get_profile().trail_id, "sparks", "and is not chosen")
	(trail_tile.call("") as Button).pressed.emit()
	check_eq(main.get_profile().trail_id, "", "Theme default goes back to the theme's own trail")
	check_eq(view.arrow_exit_trail, "", "the board follows at once")
	(trail_tile.call("sparks") as Button).pressed.emit()
	check_eq(main.get_profile().trail_id, "sparks", "a found trail is chosen")
	check_eq(view.arrow_exit_trail, "sparks", "and the board's arrows fly off with it right away")
	await _shutdown(main)


func test_vault_rewards_screen() -> void:
	var main: Main = await _boot("flow_vault_rewards")
	main.get_progress().record_level_completed(VaultTrack.vault_level(2))
	check_eq(main.get_progress().open_vault_chest(0.16)["id"], "sparks", "a chest gives Sparks")
	main.open_vault()
	await wait_frames(2)
	var sheet := main.get_vault_sheet()
	(sheet.find_child("SeeAllButton", true, false) as Button).pressed.emit()
	await wait_frames(2)
	var rewards := main.get_rewards_screen()
	check(rewards != null and rewards.visible and not rewards.is_showcase_open(), "SEE ALL opens the Rewards gallery")
	check_eq(rewards.get_summary_text(), "1 of %d rewards found" % VaultTrack.collection().size(), "the summary counts what is found")
	var cards := rewards.get_cards()
	check_eq(cards.size(), VaultTrack.collection().size(), "a card for every reward")
	cards["sparks"].pressed.emit()
	check(rewards.is_showcase_open(), "a card opens its preview")
	check_eq(rewards.get_showcase_name(), "Sparks", "on that reward")
	check(rewards.is_reward_live(), "a found trail flies live in its own spot")
	check(rewards.find_child("ReplayButton", true, false) == null, "one layout, no mini board")
	var rays := rewards.get_rays()
	var rays_from := rays.get_time()
	await wait_seconds(0.3)
	check(rays.visible and rays.reach > 100.0 and rays.strength == 1.0, "a golden halo rises behind a found reward")
	check(rays.get_time() > rays_from, "and they move")
	var action := rewards.get_action_button()
	check_eq(action.text, "EQUIP", "a found trail can be equipped")
	action.pressed.emit()
	check_eq(main.get_profile().trail_id, "sparks", "EQUIP wears it")
	check_eq(action.text, "IN USE", "and the button says so")
	main.handle_back()
	check(rewards.visible and not rewards.is_showcase_open(), "Back goes from the preview to the gallery")
	rewards.get_cards()["lightning"].pressed.emit()
	check_eq(action.text, "OPEN CHEST", "a reward not found yet offers a chest")
	check(rewards.is_reward_live(), "not found yet: shown just as clearly, playing live")
	action.pressed.emit()
	check(not rewards.visible and main.is_vault_open(), "OPEN CHEST goes back to the Vault")
	# A tap on a Vault tile opens straight on its preview; Back closes it.
	(sheet.find_child("Preview", true, false) as Button).pressed.emit()
	await wait_frames(1)
	check(rewards.is_showcase_open(), "a Vault tile opens its reward's preview")
	main.handle_back()
	check(not rewards.visible and main.is_vault_open(), "Back returns to the Vault")
	main.handle_back()
	check(not main.is_vault_open(), "and then closes it")
	await _shutdown(main)


func test_rock_that_seals_an_arrow_in_ends_the_level_with_sealed_in() -> void:
	var main: Main = await _boot("flow_sealed")
	var game: GameScreen = await _open_game(main)
	game.play_level(12)
	game.get_board_view().finish_intro()
	await wait_frames(2)
	var view := game.get_board_view()
	# A stone that lands where nobody needs to fly: play goes on.
	var safe := BoardState.new(Vector2i(4, 3))
	var harmless := safe.add_arrow(Vector2i(0, 0), Arrow.Direction.RIGHT)
	safe.add_arrow(Vector2i(3, 2), Arrow.Direction.DOWN)
	safe.set_rock(harmless)
	view.set_board(safe)
	view.finish_intro()
	await wait_frames(2)
	check_eq(game.get_state(), GameScreen.State.PLAYING, "playing")
	view.tap_at(view.cell_to_local(Vector2i(0, 0)))
	await wait_seconds(BoardView.STONE_DROP_SECONDS + 0.3)
	check_eq(game.get_state(), GameScreen.State.PLAYING, "a harmless stone doesn't end the level")
	# The rock leaves first and its stone lands on the other arrow's way out.
	var board := BoardState.new(Vector2i(4, 3))
	var rock := board.add_arrow(Vector2i(0, 1), Arrow.Direction.RIGHT)
	var sealed := board.add_arrow(Vector2i(1, 2), Arrow.Direction.UP)
	board.add_arrow(Vector2i(3, 0), Arrow.Direction.UP)
	board.set_rock(rock)
	view.set_board(board)
	view.finish_intro()
	await wait_frames(2)
	view.tap_at(view.cell_to_local(Vector2i(0, 1)))
	await wait_frames(2)
	check_eq(game.get_state(), GameScreen.State.EXPLODED, "sealed in: the level is lost at once")
	check(view.input_locked, "no more taps")
	await wait_seconds(BoardView.STONE_DROP_SECONDS + GameScreen.BLAST_CARD_DELAY + 0.6)
	check(view.get_sealed().has(sealed), "the walled-in arrow is marked")
	check_eq(view.get_sealed().get(sealed, Vector2i(-9, -9)), Vector2i(1, 1), "with the stone that seals it")
	check(view.get_arrow_view(sealed).is_marked_wrong, "and turns red")
	var panel := game.get_out_of_moves_panel()
	check(panel.visible, "the failure card rises")
	check_eq(panel.get_title_text(), "SEALED IN!", "saying a stone sealed an arrow in")
	check(not panel.get_watch_button().visible, "no ad for an extra move: it can't help")
	panel.get_restart_button().pressed.emit()
	await wait_frames(2)
	view.finish_intro()
	await wait_frames(2)
	check(not panel.visible and not view.input_locked, "restart: a fresh attempt")
	check(view.get_sealed().is_empty(), "with no sealed marks left")
	await _shutdown(main)


func test_bomb_level_timer_pause_explosion_and_retry() -> void:
	var main: Main = await _boot("flow_bombs")
	var game: GameScreen = await _open_game(main)
	var level_number := main.get_levels().debut_level(LevelSequence.TWIST_ORDER.find(LevelData.TWIST_BOMBS))
	game.play_level(level_number)
	game.get_board_view().finish_intro()
	await wait_frames(2)
	var view := game.get_board_view()
	check(game.get_twist_popup().visible, "bomb arrows debut with their pop-up")
	check(view.has_bombs(), "the level has a bomb")
	var bomb_id := -1
	for arrow: Arrow in view.get_board().get_arrows():
		if arrow.fuse > 0:
			bomb_id = arrow.id
	var full := float(view.get_board().get_fuse(bomb_id))
	await wait_frames(3)
	check_eq(view.get_bomb_seconds(bomb_id), full, "no countdown behind the pop-up")
	game.get_twist_popup().get_got_it_button().pressed.emit()
	await wait_frames(3)
	check(view.bomb_clock_running, "the clock runs once play starts")
	await wait_seconds(0.3)
	check(view.get_bomb_seconds(bomb_id) < full, "and counts down")
	game.pause()
	await wait_frames(2)
	var paused_at := view.get_bomb_seconds(bomb_id)
	await wait_seconds(0.3)
	check_eq(view.get_bomb_seconds(bomb_id), paused_at, "pausing stops the bomb's clock")
	game.resume()
	await wait_frames(2)
	# Run the clock out.
	for step: int in int(full * 4.0) + 8:
		view._process(0.25)
	check_eq(game.get_state(), GameScreen.State.EXPLODED, "time ran out: the bomb exploded")
	check(view.input_locked, "no more taps")
	await wait_seconds(GameScreen.BLAST_CARD_DELAY + 0.6)
	check(game.get_out_of_moves_panel().visible, "the failure card rises")
	check_eq(game.get_out_of_moves_panel().get_title_text(), "BOOM!", "saying the bomb went off")
	check(not game.get_out_of_moves_panel().get_watch_button().visible, "no ad for an extra move")
	check_eq(game.position, Vector2.ZERO, "the shake settled")
	game.get_out_of_moves_panel().get_restart_button().pressed.emit()
	await wait_frames(2)
	game.get_board_view().finish_intro()
	await wait_frames(2)
	check(not game.get_out_of_moves_panel().visible, "retry closes the card")
	check(not view.has_exploded() and not view.input_locked, "a fresh attempt")
	var again := -1
	for arrow: Arrow in view.get_board().get_arrows():
		if arrow.fuse > 0:
			again = arrow.id
	check(view.get_bomb_seconds(again) >= full - 0.5, "the bomb is back on a full fuse")
	await _shutdown(main)


func test_burning_level_pause_failure_and_retry() -> void:
	var main: Main = await _boot("flow_burning")
	var game: GameScreen = await _open_game(main)
	var level_number := main.get_levels().debut_level(LevelSequence.TWIST_ORDER.find(LevelData.TWIST_BURNING))
	game.play_level(level_number)
	game.get_board_view().finish_intro()
	await wait_frames(2)
	var view := game.get_board_view()
	check(game.get_twist_popup().visible, "burning arrows debut with their pop-up")
	check(view.has_fire(), "the level has fire")
	var fire := view.get_fire()
	var first: int = fire.burning_ids()[0]
	var full := fire.time_to_spread(first, view.get_board())
	check(full > 0.0, "the fire has somewhere to spread")
	check(game.get_fire_group().visible, "the HUD shows the fire counter")
	check_eq(game.get_fire_label().text, "1/%d" % fire.limit, "1 burning of the limit")
	await wait_frames(3)
	check_eq(fire.time_to_spread(first, view.get_board()), full, "no spreading behind the pop-up")
	game.get_twist_popup().get_got_it_button().pressed.emit()
	await wait_frames(3)
	check(view.fire_clock_running, "the fire runs once play starts")
	await wait_seconds(0.3)
	check(fire.time_to_spread(first, view.get_board()) < full, "and counts on")
	game.pause()
	await wait_frames(2)
	var paused_at := fire.time_to_spread(first, view.get_board())
	await wait_seconds(0.3)
	check_eq(fire.time_to_spread(first, view.get_board()), paused_at, "pausing stops the fire's clock")
	game.resume()
	await wait_frames(2)
	# Let it spread until the level is lost.
	var critical_seen := false
	for step: int in 4000:
		view._process(0.25)
		if fire.is_critical():
			critical_seen = true
		if game.get_state() == GameScreen.State.EXPLODED:
			break
	check(critical_seen, "the critical warning came first")
	check_eq(game.get_state(), GameScreen.State.EXPLODED, "one too many caught: the level is lost")
	check(view.input_locked, "no more taps")
	check_eq(fire.burning_count(), fire.limit + 1, "one past the limit")
	await wait_seconds(GameScreen.BLAST_CARD_DELAY + 0.6)
	check(game.get_out_of_moves_panel().visible, "the failure card rises")
	check_eq(game.get_out_of_moves_panel().get_title_text(), "BURNED!", "saying the fire spread")
	check(not game.get_out_of_moves_panel().get_watch_button().visible, "no ad for an extra move")
	check_eq(game.position, Vector2.ZERO, "the shake settled")
	game.get_out_of_moves_panel().get_restart_button().pressed.emit()
	await wait_frames(2)
	game.get_board_view().finish_intro()
	await wait_frames(2)
	check(not game.get_out_of_moves_panel().visible, "retry closes the card")
	check(not view.has_exploded() and not view.input_locked, "a fresh attempt")
	var again := view.get_fire()
	check(again != fire, "a new fire")
	check_eq(again.burning_count(), 1, "back to the one starting fire")
	check_eq(game.get_fire_label().text, "1/%d" % again.limit, "the counter reset")
	await _shutdown(main)


func test_test_screen_opens_everything_and_saves_nothing() -> void:
	var main: Main = await _boot("flow_test_screen")
	main.open_settings()
	await wait_frames(2)
	var button := main.get_settings_panel().find_child("TestScreenButton", true, false) as Button
	check(button != null, "Settings has the TEST SCREEN button (debug build)")
	button.pressed.emit()
	await wait_frames(2)
	var screen := main.get_test_screen()
	check(screen != null and screen.visible, "it opens the Test screen")
	check(not main.is_settings_open(), "over Settings, which closes")
	var texts: Array[String] = []
	for node: Node in screen.find_children("*", "Button", true, false):
		texts.append((node as Button).text)
	for wanted: String in ["Level 1", "Burning arrows · %d" % main.get_levels().debut_level(LevelSequence.TWIST_ORDER.find(LevelData.TWIST_BURNING)), "Pause", "BURNED! (fire)", "Home", "Vault (real chests)", "Out of moves"]:
		check(texts.has(wanted), "it offers %s" % wanted)
	check(texts.filter(func(t: String) -> bool: return t.begins_with("Bomb arrows")).size() == 2, "every twist: its level and its pop-up")
	# A sandbox level: clearing it saves nothing.
	var highest := main.get_progress().get_highest_completed_level()
	var points := main.get_progress().get_points()
	var game := main.show_test_level(1)
	check(game.test_mode, "levels from the Test screen are a sandbox")
	game.get_board_view().finish_intro()
	await wait_frames(2)
	if game.get_twist_popup().visible:
		game.get_twist_popup().get_got_it_button().pressed.emit()
	await wait_frames(2)
	var view := game.get_board_view()
	var guard := 0
	while not view.get_board().is_cleared() and guard < 100:
		guard += 1
		for arrow: Arrow in view.get_board().get_arrows():
			if view.get_board().can_exit(arrow.id):
				view.tap_at(view.cell_to_local(arrow.cell))
				break
	check(view.get_board().is_cleared(), "the sandbox level can be cleared")
	await wait_frames(2)
	check_eq(main.get_progress().get_highest_completed_level(), highest, "no progress saved")
	check_eq(main.get_progress().get_points(), points, "no points")
	check(not main.get_progress().has_seen_twist(LevelData.TWIST_BOMBS), "no twist marked seen")
	# The chip brings the list back; Back closes it.
	screen.open()
	await wait_frames(1)
	check(screen.visible, "the menu comes back")
	main.handle_back()
	check(not screen.visible, "Back closes it")
	await _shutdown(main)


func test_gift_badges_lead_to_new_prizes() -> void:
	var main: Main = await _boot("flow_gift_badges")
	var progress := main.get_progress()
	progress.record_level_completed(VaultTrack.vault_level(40))
	# Open chests until a frame and a trail have come out.
	var frame_id := ""
	var trail_id := ""
	var roll := 0.0
	while (frame_id.is_empty() or trail_id.is_empty()) and roll < 1.0 and progress.get_chests_to_open() > 0:
		var entry := progress.open_vault_chest(roll)
		roll += 0.013
		if entry.get("kind", "") == VaultTrack.KIND_FRAME and frame_id.is_empty():
			frame_id = entry["id"]
		elif entry.get("kind", "") == VaultTrack.KIND_TRAIL and trail_id.is_empty():
			trail_id = entry["id"]
	check(not frame_id.is_empty() and not trail_id.is_empty(), "the chests gave a frame and a trail")
	check(progress.is_new_prize(frame_id) and progress.is_new_prize(trail_id), "fresh prizes are new")
	var on_profile := progress.new_prize_count(ProgressStore.NEW_ON_PROFILE)
	check(on_profile >= 1, "at least the frame waits down the Profile path")
	main.show_home()
	await wait_frames(2)
	var home := main.get_current_screen() as HomeScreen
	check(home.get_profile_gift().visible and home.get_profile_gift().count == on_profile, "Home's emblem counts them")
	check(home.get_settings_gift().visible, "the gear has a gift for the trail")
	main.show_profile()
	await wait_frames(2)
	check_eq(progress.new_prize_count([VaultTrack.KIND_TITLE]), 0, "titles are seen on Profile")
	var profile := main.get_current_screen() as ProfileScreen
	check(profile.get_customize_gift().visible, "the Customize card has a gift")
	main.show_customize()
	await wait_frames(2)
	var customize := main.get_current_screen() as CustomizeScreen
	check(customize.get_frame_gift().visible, "the FRAME tab has a gift")
	customize.show_frames()
	await wait_frames(1)
	var tile := customize.get_tile(frame_id)
	var badge := tile.get_node_or_null("GiftBadge") as GiftBadge
	check(badge != null and badge.plain, "the new frame's tile has the plain gift")
	tile.pressed.emit()
	check(not progress.is_new_prize(frame_id), "tapping it marks it seen")
	# The trail: in Settings.
	main.open_settings()
	await wait_frames(1)
	var panel := main.get_settings_panel()
	check(panel.get_arrow_style_gift().visible, "the Arrow style row has a gift")
	panel.open_arrow_style()
	var page := panel.get_arrow_style_page()
	check(page.get_tab_gifts()[ArrowStylePage.Tab.TRAIL].visible, "and so has its Trail tab")
	page.show_tab(ArrowStylePage.Tab.TRAIL)
	var trail_tile := page.get_tile(ArrowStylePage.Tab.TRAIL, trail_id)
	check(trail_tile.get_node_or_null("GiftBadge") != null, "the new trail's card has a gift")
	trail_tile.pressed.emit()
	check(not progress.is_new_prize(trail_id), "tapping the trail marks it seen")
	check(not page.get_tab_gifts()[ArrowStylePage.Tab.TRAIL].visible or progress.new_prize_count([VaultTrack.KIND_TRAIL]) > 0, "the TRAIL tab's gift goes with the last new trail")
	# Saved across a reload.
	var reloaded := ProgressStore.new(progress.path)
	reloaded.load_progress()
	check(not reloaded.is_new_prize(frame_id), "seen stays seen after reload")
	await _shutdown(main)


func test_button_sounds_switch() -> void:
	var main: Main = await _boot("flow_clicks")
	var feedback := main.get_feedback()
	var settings := main.get_settings()
	check(settings.button_sounds_enabled, "button sounds are on at first")
	var button := Button.new()
	main.add_child(button)
	feedback.last_sound = -1
	button.pressed.emit()
	check_eq(feedback.last_sound, Feedback.Sound.BUTTON, "a button tap clicks")
	var toggle := CheckButton.new()
	main.add_child(toggle)
	# A new tap (the one-click-per-tap guard counts real milliseconds).
	feedback._last_click_msec = -100000
	toggle.pressed.emit()
	check_eq(feedback.last_sound, Feedback.Sound.TICK, "a switch ticks")
	# Settings → Click off: taps are quiet, the game's sounds play on.
	settings.button_sounds_enabled = false
	feedback.apply_settings(settings)
	feedback._last_click_msec = -100000
	feedback.last_sound = -1
	button.pressed.emit()
	check_eq(feedback.last_sound, -1, "no click with Click off")
	feedback.play(Feedback.Sound.EXIT)
	check_eq(feedback.last_sound, Feedback.Sound.EXIT, "other sounds still play")
	settings.save_settings()
	var reloaded := SettingsStore.new(settings.path)
	reloaded.load_settings()
	check(not reloaded.button_sounds_enabled, "the choice is saved")
	await _shutdown(main)


func test_settings_credits_page() -> void:
	var main: Main = await _boot("flow_credits")
	main.open_settings()
	await wait_frames(2)
	var panel := main.get_settings_panel()
	check_eq(panel.get_version_label().text, "Version %s" % ProjectSettings.get_setting("application/config/version", ""), "only the version at the bottom")
	panel.get_credits_row().pressed.emit()
	check(panel.is_credits_open(), "Credits & licences opens its page")
	var page := panel.get_credits_page()
	for title: String in ["Music", "Sounds", "Font · Cairo", "Flags", "Game engine"]:
		check(page.get_entry_titles().has(title), "%s is credited" % title)
	for entry: Array in CreditsPage.ENTRIES:
		if not String(entry[3]).is_empty():
			check(CreditsPage.licence_text(entry[3]).length() > 200, "%s: the full licence is there" % entry[0])
	var show: Button = page.get_licence_buttons()[2]
	show.pressed.emit()
	check_eq(show.text, "Hide licence", "Show licence opens the text")
	main.handle_back()
	check(not panel.is_credits_open() and panel.visible, "back closes the page, Settings stays")
	await _shutdown(main)


func test_analytics_switch_and_level_events() -> void:
	var main: Main = await _boot("flow_analytics")
	check(Analytics.is_enabled(), "usage data is shared by default")
	check(not Analytics.has_bridge(), "no bridge on a PC: nothing leaves the machine")
	main.open_settings()
	await wait_frames(2)
	var panel := main.get_settings_panel()
	panel.get_credits_row().pressed.emit()
	var page := panel.get_credits_page()
	var row := page.find_child("share_usage", true, false) as CheckButton
	check(row != null and row.button_pressed, "Privacy & credits shows the switch, on")
	row.button_pressed = false
	check(not Analytics.is_enabled(), "turned off at once")
	var reloaded := SettingsStore.new(_paths[1])
	reloaded.load_settings()
	check(not reloaded.share_usage, "the choice is saved")
	row.button_pressed = true
	main.handle_back()
	main.handle_back()
	await wait_frames(2)
	var game: GameScreen = await _open_game(main)
	await _start_play(game)
	var start := Analytics.last("level_start")
	check_eq(int(start.get("params", {}).get("level", 0)), 1, "level_start for level 1")
	check_eq(start.get("params", {}).get("mode", ""), "level", "a normal level")
	check(start.get("params", {}).get("tutorial", false), "level 1 is a teaching level")
	check(await _clear_level(game), "level 1 cleared")
	var end: Dictionary = Analytics.last("level_end").get("params", {})
	check(end.get("success", false) and int(end.get("stars", 0)) == 3 and end.get("first_clear", false), "level_end: won, 3 stars, first clear (%s)" % [end])
	var coins_from_level := false
	for event: Dictionary in Analytics.sent:
		if event["name"] == "earn_virtual_currency" and event["params"]["virtual_currency_name"] == ShopStore.COINS and event["params"]["source"] == "level":
			coins_from_level = true
	check(coins_from_level, "the level's coins are counted with their source")
	for event: Dictionary in Analytics.sent:
		for key: String in event["params"]:
			check(not key.contains("name") or key in ["virtual_currency_name", "item_name", "screen_name"], "no names sent (%s)" % key)
	await _shutdown(main)
