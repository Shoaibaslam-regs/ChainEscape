class_name Main
extends Control
## Application root. Lives for the whole session and hosts exactly one screen
## at a time inside ScreenContainer, plus the Settings overlay. Owns
## navigation, the Android back button and the shared services (levels,
## progress, achievements, settings, feedback), which it hands to screens.

@export var splash_screen_scene: PackedScene
@export var home_screen_scene: PackedScene
@export var game_screen_scene: PackedScene
@export var settings_panel_scene: PackedScene
@export var daily_screen_scene: PackedScene
@export var achievements_screen_scene: PackedScene
@export var level_catalog: LevelCatalog
## Save locations, overridable so tests never touch the player's real data.
@export var save_path: String = ProgressStore.DEFAULT_PATH
@export var settings_path: String = SettingsStore.DEFAULT_PATH
@export var achievements_path: String = AchievementTracker.DEFAULT_PATH
@export var daily_path: String = DailyStore.DEFAULT_PATH
@export var weekly_path: String = WeeklyStore.DEFAULT_PATH
@export var hints_path: String = HintStore.DEFAULT_PATH
@export var profile_path: String = ProfileStore.DEFAULT_PATH
## Where generated levels are saved after their first build ("" = don't).
@export var level_cache_dir: String = "user://level_cache"
@export var profile_screen_scene: PackedScene
@export var customize_screen_scene: PackedScene
@export var weekly_screen_scene: PackedScene
## Pins "today" for tests (e.g. "2026-11-24"); empty means the device date.
@export var daily_date_override: String = ""

## Fade-in for each new screen (the splash appears instantly so it continues
## seamlessly from the system boot image).
const SCREEN_FADE_SECONDS := 0.2

@onready var _screen_container: Control = %ScreenContainer
@onready var _overlay_container: Control = %OverlayContainer

var _current_screen: Node = null
var _settings_panel: SettingsPanel
var _music: Music
var _progress: ProgressStore
var _levels: LevelSequence
var _settings: SettingsStore
var _achievements: AchievementTracker
var _feedback: Feedback
var _daily: DailyStore
var _weekly: WeeklyStore
var _hints: HintStore
var _profile: ProfileStore
var _ads: RewardedAds


func _ready() -> void:
	theme = GameTheme.get_theme()
	# Paint the board's stamps (dots, chain links, badges) before any level.
	Stamp.warm_up()
	_progress = ProgressStore.new(save_path)
	_progress.load_progress()
	_settings = SettingsStore.new(settings_path)
	_settings.load_settings()
	_apply_light_mode()
	AnimatedFrame.animate = not _settings.reduced_motion
	# Scenes are saved in dark colours: each node that appears is recoloured
	# for light mode.
	get_tree().node_added.connect(_on_node_added)
	_achievements = AchievementTracker.new(achievements_path)
	_achievements.load_achievements()
	# Points earned before the points achievements existed count too.
	_achievements.sync_points(_progress.get_points())
	_weekly = WeeklyStore.new(weekly_path)
	_weekly.load_results()
	_hints = HintStore.new(hints_path)
	_hints.load_hints()
	_profile = ProfileStore.new(profile_path)
	_profile.load_profile()
	_daily = DailyStore.new(daily_path)
	_daily.load_results()
	_feedback = Feedback.new()
	add_child(_feedback)
	_ads = RewardedAds.new()
	add_child(_ads)
	_feedback.apply_settings(_settings)
	# Music starts on Home (the splash has its own sounds).
	_music = Music.new()
	add_child(_music)
	if level_catalog == null:
		push_error("Main: level_catalog is not assigned.")
		level_catalog = LevelCatalog.new()
	_levels = LevelSequence.new(level_catalog, level_cache_dir)
	# Start preparing the next level now, so it is ready by the time the
	# splash ends and Play is pressed.
	_levels.prefetch(_progress.get_next_level_number())
	if splash_screen_scene != null:
		show_splash()
	else:
		show_home()


## The animated intro; continues to Home when it ends or is skipped.
func show_splash() -> void:
	var screen := _show_screen(splash_screen_scene, false) as SplashScreen
	if screen != null:
		screen.finished.connect(show_home, CONNECT_ONE_SHOT)
		screen.play(_settings.reduced_motion, _feedback)


func show_home() -> void:
	var screen := _show_screen(home_screen_scene) as HomeScreen
	if screen == null:
		return
	_music.apply_settings(_settings)
	var next_level := _progress.get_next_level_number()
	_levels.prefetch(next_level)
	screen.set_next_level(next_level, _levels.upcoming_label(next_level))
	screen.set_stars(_progress.total_stars())
	screen.set_reduced_motion(_settings.reduced_motion)
	screen.set_points(_progress.get_points())
	screen.set_daily_status(_daily_status())
	var week := WeeklyChallenge.week_key(get_today())
	screen.set_weekly_progress(_weekly.solved_count(week), WeeklyChallenge.PUZZLES)
	screen.weekly_requested.connect(show_weekly)
	screen.set_rewards(_achievements)
	screen.set_profile(_profile.player_name)
	screen.set_frame(FrameCatalog.resolve(_profile.frame_id, _achievements, _progress.get_highest_completed_level()))
	screen.set_avatar(AvatarCatalog.resolve(_profile.avatar_id, _progress.get_highest_completed_level()))
	screen.set_country(_profile.country)
	screen.profile_requested.connect(show_profile)
	screen.play_requested.connect(show_game)
	screen.settings_requested.connect(open_settings)
	screen.daily_requested.connect(show_daily)


func _exit_tree() -> void:
	# Background level generation must finish before the app closes.
	if _levels != null:
		_levels.finish_prefetch()


func show_achievements() -> void:
	var screen := _show_screen(achievements_screen_scene) as AchievementsScreen
	if screen == null:
		return
	screen.setup(_achievements, AvatarCatalog.resolve(_profile.avatar_id, _progress.get_highest_completed_level()))
	screen.back_requested.connect(show_profile)


## Name, rank, Achievements and social login.
func show_profile() -> void:
	var screen := _show_screen(profile_screen_scene) as ProfileScreen
	if screen == null:
		return
	screen.setup(_profile, _progress.get_points(), _achievements, _progress.total_stars())
	screen.back_requested.connect(show_home)
	screen.achievements_requested.connect(show_achievements)
	screen.customize_requested.connect(show_customize)


## Profile → CUSTOMIZE: avatars and frames, with a live preview.
func show_customize() -> void:
	var screen := _show_screen(customize_screen_scene) as CustomizeScreen
	if screen == null:
		return
	screen.setup(_profile, _achievements, _progress.get_highest_completed_level())
	screen.back_requested.connect(show_profile)


func get_profile() -> ProfileStore:
	return _profile


func show_daily() -> void:
	var screen := _show_screen(daily_screen_scene) as DailyScreen
	if screen == null:
		return
	var today := get_today()
	screen.setup(today, _daily, DailyChallenge.level_for(today), get_arrow_theme())
	screen.back_requested.connect(show_home)
	screen.play_requested.connect(show_daily_game)


func show_weekly() -> void:
	var screen := _show_screen(weekly_screen_scene) as WeeklyScreen
	if screen == null:
		return
	screen.setup(get_today(), _weekly)
	screen.back_requested.connect(show_home)
	screen.puzzle_requested.connect(show_weekly_game)


func show_weekly_game(index: int) -> void:
	var screen := _show_screen(game_screen_scene) as GameScreen
	if screen == null:
		return
	screen.home_requested.connect(show_home)
	screen.settings_requested.connect(open_settings)
	screen.challenge_finished.connect(show_weekly)
	screen.setup(_levels, _progress, _achievements, _feedback, _settings.reduced_motion, _ads)
	screen.set_arrow_theme(get_arrow_theme())
	var week := WeeklyChallenge.week_key(get_today())
	screen.play_challenge(WeeklyMode.new(week, index, _weekly), WeeklyChallenge.level_for(week, index))


func get_hints() -> HintStore:
	return _hints


func get_weekly() -> WeeklyStore:
	return _weekly


## Second line of the Daily card.
func show_daily_game() -> void:
	var screen := _show_screen(game_screen_scene) as GameScreen
	if screen == null:
		return
	screen.home_requested.connect(show_home)
	screen.settings_requested.connect(open_settings)
	screen.challenge_finished.connect(show_daily)
	screen.setup(_levels, _progress, _achievements, _feedback, _settings.reduced_motion, _ads)
	screen.set_arrow_theme(get_arrow_theme())
	var today := get_today()
	screen.play_daily(today, DailyChallenge.level_for(today), _daily)


func get_today() -> String:
	return daily_date_override if not daily_date_override.is_empty() else DailyDate.today_key()


func get_daily() -> DailyStore:
	return _daily


func _daily_status() -> String:
	var today := get_today()
	if _daily.is_solved(today):
		return "Solved"
	var streak := _daily.current_streak(today)
	return "%d-day streak" % streak if streak > 0 else "New puzzle"


## Opens gameplay at the level after the highest one completed.
func show_game() -> void:
	var screen := _show_screen(game_screen_scene) as GameScreen
	if screen == null:
		return
	screen.home_requested.connect(show_home)
	screen.settings_requested.connect(open_settings)
	screen.arrow_theme_chosen.connect(_choose_arrow_theme)
	screen.setup(_levels, _progress, _achievements, _feedback, _settings.reduced_motion, _ads)
	screen.set_arrow_theme(get_arrow_theme())
	screen.set_hint_store(_hints)
	screen.play_level(_progress.get_next_level_number())


func open_settings() -> void:
	if _settings_panel == null:
		_settings_panel = settings_panel_scene.instantiate() as SettingsPanel
		_overlay_container.add_child(_settings_panel)
		_settings_panel.set_feedback(_feedback)
		_settings_panel.settings_changed.connect(_feedback.apply_settings.bind(_settings))
		_settings_panel.settings_changed.connect(_music.apply_settings.bind(_settings))
		_settings_panel.settings_changed.connect(_apply_arrow_theme)
		_settings_panel.settings_changed.connect(_apply_light_mode)
		_settings_panel.settings_changed.connect(func() -> void: AnimatedFrame.animate = not _settings.reduced_motion)
		_settings_panel.reset_confirmed.connect(_on_reset_confirmed)
		_settings_panel.test_skin_popup_requested.connect(_show_test_skin_popup)
	_settings_panel.open(_settings, _progress.get_points())


## The chosen theme if unlocked, otherwise Gold.
func get_arrow_theme() -> Dictionary:
	return ArrowTheme.resolve(_settings.arrow_theme, _progress.get_points())


## TEST (debug builds only): the "New arrow skin" pop-up over Settings.
var _test_skin_panel: SkinUnlockPanel


func _show_test_skin_popup(theme_id: String) -> void:
	if _test_skin_panel == null:
		_test_skin_panel = SkinUnlockPanel.new()
		_overlay_container.add_child(_test_skin_panel)
		_test_skin_panel.set_feedback(_feedback)
		_test_skin_panel.use_requested.connect(func(id: String) -> void:
			_test_skin_panel.close()
			_choose_arrow_theme(id)
			_settings_panel.open(_settings, _progress.get_points()))
		_test_skin_panel.later_requested.connect(_test_skin_panel.close)
	_overlay_container.move_child(_test_skin_panel, -1)
	_test_skin_panel.open(ArrowTheme.find(theme_id))


func get_test_skin_panel() -> SkinUnlockPanel:
	return _test_skin_panel


## Switches the whole game between light and dark mode when the setting
## changed: palette, shared theme, then every node already on screen.
func _apply_light_mode() -> void:
	if _settings.light_mode == Palette.is_light:
		return
	Palette.set_light(_settings.light_mode)
	GameTheme.refresh()
	RenderingServer.set_default_clear_color(Palette.BACKGROUND)
	if is_inside_tree():
		Palette.apply_to_node(self)


func _on_node_added(node: Node) -> void:
	if Palette.is_light and (node is Control or node is CanvasItem) and is_ancestor_of(node):
		Palette.apply_to_node(node, false)


## A newly earned skin was chosen (USE IT): save it and recolour the board.
func _choose_arrow_theme(theme_id: String) -> void:
	_settings.arrow_theme = theme_id
	_settings.save_settings()
	_apply_arrow_theme()


func _apply_arrow_theme() -> void:
	var game := _current_screen as GameScreen
	if game != null:
		game.set_arrow_theme(get_arrow_theme())


func is_settings_open() -> bool:
	return _settings_panel != null and _settings_panel.visible


## Android back: closes Settings, otherwise lets the current screen handle
## it; if nothing does (Home), the app exits.
func handle_back() -> void:
	if _test_skin_panel != null and _test_skin_panel.visible:
		_test_skin_panel.close()
		return
	if is_settings_open():
		if not _settings_panel.handle_back():
			_settings_panel.close()
		return
	if _current_screen != null and _current_screen.has_method("handle_back") and _current_screen.handle_back():
		return
	_quit()


func get_current_screen() -> Node:
	return _current_screen


## Stops the music first, then closes the app a moment later, once the
## audio engine has let go of the track.
func _quit() -> void:
	_music.set_enabled(false)
	await get_tree().create_timer(Music.FADE_OUT_SECONDS + 0.1).timeout
	get_tree().quit()


func get_music() -> Music:
	return _music


func get_settings_panel() -> SettingsPanel:
	return _settings_panel


func get_progress() -> ProgressStore:
	return _progress


func get_levels() -> LevelSequence:
	return _levels


func get_achievements() -> AchievementTracker:
	return _achievements


func get_settings() -> SettingsStore:
	return _settings


func get_feedback() -> Feedback:
	return _feedback


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()


func _on_reset_confirmed() -> void:
	_progress.reset()
	_achievements.reset()
	_daily.reset()
	_weekly.reset()
	_hints.reset()
	_settings_panel.close()
	show_home()


func _show_screen(screen_scene: PackedScene, fade_in: bool = true) -> Node:
	if screen_scene == null:
		push_error("Main: screen scene is not assigned.")
		return null
	if _current_screen != null:
		# Stop it right away (e.g. the splash's sound cues), not at frame end.
		if _current_screen.has_method("dismiss"):
			_current_screen.dismiss()
		_current_screen.queue_free()
	_current_screen = screen_scene.instantiate()
	_screen_container.add_child(_current_screen)
	var canvas_item := _current_screen as CanvasItem
	if fade_in and canvas_item != null:
		canvas_item.modulate.a = 0.0
		canvas_item.create_tween().tween_property(canvas_item, "modulate:a", 1.0, SCREEN_FADE_SECONDS)
	return _current_screen
