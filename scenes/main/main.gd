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
@export var hints_path: String = HintStore.DEFAULT_PATH
@export var profile_path: String = ProfileStore.DEFAULT_PATH
@export var shop_path: String = ShopStore.DEFAULT_PATH
@export var leaderboard_path: String = LeaderboardStore.DEFAULT_PATH
## Where generated levels are saved after their first build ("" = don't).
@export var level_cache_dir: String = "user://level_cache"
## Set by Boot, which has already played the splash: Main sets up without
## showing anything, and Boot then calls show_home.
var external_splash: bool = false
@export var profile_screen_scene: PackedScene
@export var customize_screen_scene: PackedScene
@export var shop_screen_scene: PackedScene
@export var leaderboard_screen_scene: PackedScene

## Screens loaded in the background while the splash plays (only the splash
## is loaded before the first frame, so it appears at once). A screen still
## loading when it is first needed is waited for then.
const LAZY_SCENES: Dictionary[String, String] = {
	"home_screen_scene": "res://scenes/screens/home_screen.tscn",
	"game_screen_scene": "res://scenes/screens/game_screen.tscn",
	"settings_panel_scene": "res://scenes/ui/settings_panel.tscn",
	"daily_screen_scene": "res://scenes/screens/daily_screen.tscn",
	"achievements_screen_scene": "res://scenes/screens/achievements_screen.tscn",
	"profile_screen_scene": "res://scenes/screens/profile_screen.tscn",
	"customize_screen_scene": "res://scenes/screens/customize_screen.tscn",
	"shop_screen_scene": "res://scenes/screens/shop_screen.tscn",
	"leaderboard_screen_scene": "res://scenes/screens/leaderboard_screen.tscn",
}
## Pins "today" for tests (e.g. "2026-11-24"); empty means the device date.
@export var daily_date_override: String = ""

## Fade-in for each new screen (the splash appears instantly so it continues
## seamlessly from the system boot image).
const SCREEN_FADE_SECONDS := 0.2
## The screen transition: the new screen slides in this far (design px at
## 720 wide) and fades in while the old one slides out the other way and
## fades; going Home slides back the other way.
const SCREEN_SLIDE := 72.0
const SCREEN_SLIDE_SECONDS := 0.26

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
## The Daily boards, built once.
var _challenges := ChallengeCache.new()
var _hints: HintStore
var _profile: ProfileStore
var _ads: RewardedAds
var _shop: ShopStore
var _ranking: LeaderboardStore
## DEMO players for now; the online ranking takes its place later.
var _ranking_source: LeaderboardSource = DemoLeaderboard.new()
## The online account and database (null: demo players, as in the tests).
var _firebase: FirebaseClient
## False keeps the demo players even with Firebase set up (tests, pictures).
var online := true


func _ready() -> void:
	theme = GameTheme.get_theme()
	add_child(FramePacer.new())
	# The splash plays at full speed.
	FramePacer.wake(8.0)
	# Paint the board's stamps (dots, chain links, badges) before any level.
	Stamp.warm_up()
	_progress = ProgressStore.new(save_path)
	_progress.load_progress()
	_settings = SettingsStore.new(settings_path)
	_settings.load_settings()
	Analytics.setup(_settings.share_usage)
	_apply_light_mode()
	AnimatedFrame.animate = not _settings.reduced_motion
	GiftBadge.store = _progress
	GiftBadge.calm = _settings.reduced_motion
	# Scenes are saved in dark colours: each node that appears is recoloured
	# for light mode.
	get_tree().node_added.connect(_on_node_added)
	_achievements = AchievementTracker.new(achievements_path)
	_achievements.load_achievements()
	# Points earned before the points achievements existed count too.
	var caught_up := _achievements.sync_points(_progress.get_points())
	caught_up.append_array(_achievements.sync_highest_level(_progress.get_highest_completed_level()))
	_hints = HintStore.new(hints_path)
	_hints.load_hints()
	_profile = ProfileStore.new(profile_path)
	_profile.load_profile()
	_profile.changed.connect(_note_premium)
	_daily = DailyStore.new(daily_path)
	_daily.load_results()
	_shop = ShopStore.new(shop_path)
	_shop.load_shop()
	_shop.daily = _daily
	# Every achievement pays coins (by its medal) and diamonds.
	_achievements.on_unlock = func(definition: Dictionary) -> void:
		_shop.add_coins(ShopStore.achievement_coins(int(definition["tier"])), "achievement")
		_shop.add_diamonds(ShopStore.ACHIEVEMENT_DIAMONDS, "achievement")
		Analytics.event("unlock_achievement", {"achievement_id": String(definition["id"])})
	for definition: Dictionary in caught_up:
		_achievements.on_unlock.call(definition)
	ShopStore.current = _shop
	_shop.changed.connect(_note_premium)
	_note_premium()
	_shop.items_granted.connect(_note_bought_new)
	_ranking = LeaderboardStore.new(leaderboard_path)
	_ranking.load_board()
	# A top-10 week pays diamonds.
	_ranking.on_prize = func(won: int) -> void: _shop.add_diamonds(won, "tier_prize")
	_profile.on_leaderboard = func() -> bool: return _ranking.joined
	_start_online()
	_note_ranking()
	if LagLog.wanted():
		var lag := LagLog.new()
		lag.name = "LagLog"
		add_child(lag)
	if PerfTour.wanted():
		var tour := PerfTour.new()
		tour.name = "PerfTour"
		add_child(tour)
		tour.start(self)
	_feedback = Feedback.new()
	add_child(_feedback)
	_ads = RewardedAds.new()
	add_child(_ads)
	_feedback.apply_settings(_settings)
	# Every button in the game clicks (Feedback keeps one tap to one click).
	get_tree().node_added.connect(_wire_click)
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
	_load_screens_in_background()
	if external_splash:
		return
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
	var screen := _show_screen(_scene("home_screen_scene")) as HomeScreen
	if screen == null:
		return
	_music.apply_settings(_settings)
	_note_ranking()
	var next_level := _progress.get_next_level_number()
	_levels.prefetch(next_level)
	# PLAY says what's coming ("LEVEL 121  ·  VAULT IN 16"), as in the design.
	screen.set_next_level(next_level, _levels.upcoming_label(next_level))
	var cleared := _progress.get_vaults_cleared()
	var next_vault := VaultTrack.vault_level(cleared + 1)
	var last_vault := VaultTrack.vault_level(cleared) if cleared > 0 else 0
	screen.set_vault(next_vault - next_level, _progress.get_chests_to_open())
	screen.set_vault_progress(next_level - 1 - last_vault, next_vault - last_vault, _progress.get_chests_opened())
	screen.vault_requested.connect(open_vault)
	screen.set_stars(_progress.total_stars())
	screen.set_reduced_motion(_settings.reduced_motion)
	_count_home_gifts()
	screen.set_points(_progress.get_points())
	var today := get_today()
	screen.set_daily_week(_daily.week(today), _daily.is_solved(today))
	screen.set_daily_streak(_daily.current_streak(today))
	screen.set_daily_status(_daily_status())
	screen.set_rewards(_achievements)
	screen.set_profile(_profile.player_name)
	screen.set_frame(FrameCatalog.resolve(_profile.frame_id, _achievements, _progress.get_highest_completed_level(), _wearable_vault_prizes()))
	screen.set_avatar(AvatarCatalog.resolve(_profile.avatar_id, _progress.get_highest_completed_level()))
	screen.set_country(_profile.country)
	screen.profile_requested.connect(_nav(show_profile))
	screen.customize_requested.connect(_nav(show_customize))
	screen.play_requested.connect(_nav(show_game))
	screen.settings_requested.connect(open_settings)
	screen.daily_requested.connect(_nav(show_daily))
	screen.shop_requested.connect(_nav(show_shop))
	screen.diamond_packs_requested.connect(_nav(show_diamond_packs))
	screen.leaderboard_requested.connect(_nav(show_leaderboard))
	screen.set_leaderboard_rank(_tier_rank() if _ranking.joined else 0)
	screen.set_shop_gift(func() -> bool: return _shop.gift_ready(get_today()))
	screen.watch_wallet(_shop)


func _exit_tree() -> void:
	# Background level generation must finish before the app closes.
	if _levels != null:
		_levels.finish_prefetch()
	_challenges.finish()


func show_achievements() -> void:
	var screen := _show_screen(_scene("achievements_screen_scene")) as AchievementsScreen
	if screen == null:
		return
	screen.setup(_achievements, AvatarCatalog.resolve(_profile.avatar_id, _progress.get_highest_completed_level()))
	screen.back_requested.connect(_nav(show_profile))


## Name, rank, Achievements and social login.
func show_profile() -> void:
	var screen := _show_screen(_scene("profile_screen_scene")) as ProfileScreen
	if screen == null:
		return
	screen.feedback = _feedback
	screen.setup(_profile, _progress.get_points(), _achievements, _progress.total_stars(), _progress.get_highest_completed_level(), _wearable_vault_prizes())
	screen.back_requested.connect(_nav(show_home))
	screen.achievements_requested.connect(_nav(show_achievements))
	screen.customize_requested.connect(_nav(show_customize))
	screen.set_wallet(_shop.coins(), _shop.diamonds())
	screen.shop_requested.connect(_nav(show_shop))
	if _ranking.joined:
		screen.show_tier(_ranking.tier, _tier_rank())
		screen.tier_requested.connect(_nav(show_leaderboard.bind(true)))


## Profile → CUSTOMIZE: avatars, frames and name plates, with a live preview.
func show_customize() -> void:
	var screen := _show_screen(_scene("customize_screen_scene")) as CustomizeScreen
	if screen == null:
		return
	screen.feedback = _feedback
	screen.setup(_profile, _achievements, _progress.get_highest_completed_level(), _wearable_vault_prizes())
	screen.back_requested.connect(_nav(show_profile))


func get_profile() -> ProfileStore:
	return _profile


func show_daily() -> void:
	var screen := _show_screen(_scene("daily_screen_scene")) as DailyScreen
	if screen == null:
		return
	var today := get_today()
	_challenges.known_twists = _progress.get_known_twists()
	screen.set_feedback(_feedback, _settings.reduced_motion)
	screen.setup(today, _daily, _challenges.daily(today), get_arrow_theme(), _hints)
	screen.back_requested.connect(_nav(show_home))
	screen.play_requested.connect(_nav(show_daily_game))
	screen.crown_requested.connect(_nav(show_crown_from_daily))
	screen.crown_equip_requested.connect(func() -> void: _equip_shop_item(ShopStore.SOVEREIGN_CROWN))


## The Daily's crown card: the Shop's Sovereign Crown page (locked with
## PREVIEW, or owned); back returns to the Daily.
func show_crown_from_daily() -> void:
	show_shop()
	var screen := _current_screen as ShopScreen if _current_screen is ShopScreen else null
	if screen == null:
		return
	_reroute_back(screen, show_daily)
	screen.open_crown_locked(true)


## Home's diamonds capsule → the Shop's Buy tab at the diamond packs.
func show_diamond_packs() -> void:
	show_shop()
	var screen := _current_screen as ShopScreen
	if screen != null:
		screen.show_diamond_packs.call_deferred()


## Home → the Shop bag.
func show_shop() -> void:
	var screen := _show_screen(_scene("shop_screen_scene")) as ShopScreen
	if screen == null:
		return
	_setup_shop(screen)
	screen.back_requested.connect(_nav(show_home))


func _setup_shop(screen: ShopScreen) -> void:
	screen.setup(_shop, _hints, _daily, get_today(), _profile.player_name, _settings.reduced_motion, AvatarCatalog.resolve(_profile.avatar_id, _progress.get_highest_completed_level()))
	screen.set_worn(get_arrow_theme(), get_chain_skin(), _feedback)
	screen.set_ads(_ads)
	screen.equip_requested.connect(func(item: String) -> void:
		_equip_shop_item(item)
		screen.set_worn(get_arrow_theme(), get_chain_skin(), _feedback))


## The Shop over a level (Out of moves → Shop): the level waits underneath,
## paused and not drawn, and Back returns to it with the new coins.
var _shop_over_game: ShopScreen


func _open_shop_over_game() -> void:
	if _shop_over_game != null:
		return
	Analytics.screen("shop_screen")
	var scene := _scene("shop_screen_scene")
	if scene == null:
		return
	FramePacer.wake(3.0)
	_shop_over_game = scene.instantiate() as ShopScreen
	_overlay_container.add_child(_shop_over_game)
	_setup_shop(_shop_over_game)
	_shop_over_game.back_requested.connect(_close_shop_over_game)
	_rest_covered_screen()
	_shop_over_game.modulate.a = 0.0
	_shop_over_game.create_tween().tween_property(_shop_over_game, "modulate:a", 1.0, SCREEN_FADE_SECONDS)
	# Straight to the coin packs, once the page is laid out.
	await get_tree().process_frame
	if _shop_over_game != null:
		_shop_over_game.show_coin_packs()


func _close_shop_over_game() -> void:
	if _shop_over_game == null:
		return
	_shop_over_game.queue_free()
	_shop_over_game = null
	_rest_covered_screen()
	FramePacer.wake(1.0)
	var game := _current_screen as GameScreen
	if game != null:
		game.refresh_coins()


func is_shop_over_game() -> bool:
	return _shop_over_game != null


func get_shop_over_game() -> ShopScreen:
	return _shop_over_game


## Home → the leaderboard; Profile's tier → My tier ([param my_tier]).
func show_leaderboard(my_tier: bool = false) -> void:
	_note_ranking()
	var screen := _show_screen(_scene("leaderboard_screen_scene")) as LeaderboardScreen
	if screen == null:
		return
	screen.back_requested.connect(_nav(show_profile if my_tier else show_home))
	screen.play_requested.connect(_nav(show_game))
	screen.shop_requested.connect(_show_shop_from_leaderboard)
	screen.setup(_ranking, _ranking_source, _profile, _ranked_player, _feedback, _settings.reduced_motion, my_tier)


## "See in Shop" on a player's card; back returns to the leaderboard.
func _show_shop_from_leaderboard(item: String) -> void:
	show_shop()
	var screen := _current_screen as ShopScreen
	if screen == null:
		return
	_reroute_back(screen, show_leaderboard)
	if item == ShopStore.SOVEREIGN_CROWN:
		screen.open_crown_locked(true)


## The player as the leaderboard shows them, with their points for
## [param period].
func _ranked_player(period: String) -> Dictionary:
	var level := _progress.get_highest_completed_level()
	var points := _progress.get_points()
	if period == LeaderboardSource.WEEK:
		points = _ranking.week_points()
	elif period == LeaderboardSource.LAST_WEEK:
		points = _ranking.get_last_week_points()
	var found := _progress.get_vault_prizes()
	return {
		"id": "me",
		"me": true,
		"name": _profile.player_name if not _profile.player_name.is_empty() else "Player",
		"country": _profile.country,
		"avatar": AvatarCatalog.resolve(_profile.avatar_id, level),
		"photo": ProfilePhoto.version(),
		"frame": FrameCatalog.resolve(_profile.frame_id, _achievements, level, _wearable_vault_prizes()),
		"plate": _profile.plate_id if NamePlate.is_unlocked(_profile.plate_id, _wearable_vault_prizes()) else "",
		"tier": _ranking.tier,
		"points": points,
		"all_points": _progress.get_points(),
		"level": level,
		"streak": _daily.current_streak(get_today()),
		"prizes": VaultTrack.collection().filter(func(entry: Dictionary) -> bool: return found.has(entry["id"])).size(),
		"prizes_total": VaultTrack.collection().size(),
	}


func _note_ranking() -> void:
	_ranking.note_points(_progress.get_points(), LeaderboardWeek.now())
	if _ranking_source is FirebaseLeaderboard and _ranking.joined:
		(_ranking_source as FirebaseLeaderboard).upload(_ranked_player(LeaderboardSource.WEEK))


## Real players when Firebase is set up (config/firebase.cfg) and a screen
## is there: headless runs (tests, pictures) keep the demo players.
func _start_online() -> void:
	if not online or DisplayServer.get_name() == "headless":
		return
	var client := FirebaseClient.new()
	if not client.is_configured():
		client.free()
		return
	_firebase = client
	PhotoCache.client = client
	client.name = "Firebase"
	add_child(client)
	_ranking_source = FirebaseLeaderboard.new(client, _ranking)
	# The Monday tier move waits for the real place in the group.
	_ranking.referee = Callable()
	_catch_up_online.call_deferred()


## A finished week's tier move, then the player's score (in the background).
func _catch_up_online() -> void:
	var source := _ranking_source as FirebaseLeaderboard
	if source == null:
		return
	await source.settle_pending()
	if _ranking.joined:
		await source.upload(_ranked_player(LeaderboardSource.WEEK), true)


## The place in the tier's group of 100 (0: no points yet).
func _tier_rank() -> int:
	var points := _ranking.week_points()
	if points <= 0:
		return 0
	if _ranking_source is FirebaseLeaderboard:
		return (_ranking_source as FirebaseLeaderboard).group_rank
	return DemoLeaderboard.group_rank(_ranking.tier, points) if _ranking_source is DemoLeaderboard else 0


## TEST: each page of the leaderboard, on a saved file of its own.
func show_test_leaderboard(kind: String) -> void:
	var screen := _show_screen(_scene("leaderboard_screen_scene")) as LeaderboardScreen
	var store := LeaderboardStore.new("user://leaderboard_test.cfg")
	var source := DemoLeaderboard.new()
	source.offline = kind == "ranking_offline"
	var points := maxi(_progress.get_points(), 365)
	var now := LeaderboardWeek.now()
	if kind != "ranking_join":
		store.join()
	store.note_points(points, now - LeaderboardWeek.SECONDS if kind == "ranking_results" else now)
	store.note_points(points, now)
	# "ranking_tier_3": My tier; "ranking_up_4", "ranking_down_2",
	# "ranking_stay_2", "ranking_idle_2": the week's news for that tier.
	var parts := kind.split("_")
	if parts.size() == 3:
		var tier := int(parts[2])
		var week := LeaderboardWeek.index_of(now) - 1
		match parts[1]:
			"tier":
				store.tier = tier
			"up":
				store.tell_tier_news(week, tier - 1, tier, 8 if tier >= Tiers.DIAMOND else 28, points)
			"stay":
				store.tell_tier_news(week, tier, tier, 41, points)
			"down":
				store.tell_tier_news(week, tier + 1, tier, 82, 120)
			"idle":
				store.tell_tier_news(week, tier + 1, tier, 0, 0)
	screen.back_requested.connect(_nav(show_home))
	screen.play_requested.connect(_nav(show_game))
	screen.shop_requested.connect(_show_shop_from_leaderboard)
	screen.setup(store, source, _profile, func(period: String) -> Dictionary:
		var me := _ranked_player(period)
		me["points"] = points
		me["tier"] = store.tier
		return me, _feedback, _settings.reduced_motion, parts.size() == 3)


## Wears a Shop item the player owns: the crown or the name plate on the
## profile, an arrow theme or a chain skin on the board.
## Items just bought in the Shop are new: gift badges lead to them
## (frames and plates down Profile → Customize; themes and chain skins down
## Settings → Style).
func _note_bought_new(items: Array) -> void:
	for item: String in items:
		var theme := ArrowTheme.of_shop_item(item)
		if not theme.is_empty():
			_progress.mark_bought_new(String(theme["id"]), VaultTrack.KIND_THEME)
		elif not ChainSkin.of_shop_item(item).is_empty():
			_progress.mark_bought_new(ChainSkin.of_shop_item(item), VaultTrack.KIND_SKIN)
		elif item == ShopStore.SOVEREIGN_CROWN:
			_progress.mark_bought_new(FrameCatalog.SOVEREIGN, VaultTrack.KIND_FRAME)
		elif item == ShopStore.ROYAL_PLATE:
			_progress.mark_bought_new(ShopStore.ROYAL_PLATE, VaultTrack.KIND_PLATE)


func _equip_shop_item(item: String) -> void:
	if not _shop.holds(item):
		return
	# Put on from the Shop, its preview or the Daily crown: the equip sound.
	if _feedback != null:
		_feedback.play(Feedback.Sound.EQUIP)
	Analytics.event("equip", {"item_id": item, "from": "shop"})
	var theme := ArrowTheme.of_shop_item(item)
	if not theme.is_empty():
		_choose_arrow_theme(String(theme["id"]))
	elif not ChainSkin.of_shop_item(item).is_empty():
		_profile.set_chain_skin(ChainSkin.of_shop_item(item))
		_apply_arrow_theme()
	elif item == ShopStore.SOVEREIGN_CROWN:
		_profile.set_frame(FrameCatalog.SOVEREIGN)
	elif item == ShopStore.ROYAL_PLATE:
		_profile.set_plate(ShopStore.ROYAL_PLATE)


func get_shop() -> ShopStore:
	return _shop


func get_hints() -> HintStore:
	return _hints


## Second line of the Daily card.
func show_daily_game() -> void:
	var screen := _show_screen(_scene("game_screen_scene")) as GameScreen
	if screen == null:
		return
	screen.home_requested.connect(_nav(show_home))
	screen.settings_requested.connect(open_settings)
	screen.challenge_finished.connect(_nav(show_daily))
	screen.setup(_levels, _progress, _achievements, _feedback, _settings.reduced_motion, _ads)
	screen.set_shop_store(_shop)
	screen.set_arrow_theme(get_arrow_theme())
	var today := get_today()
	_challenges.known_twists = _progress.get_known_twists()
	screen.play_daily(today, _challenges.daily(today), _daily)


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
	var screen := _show_screen(_scene("game_screen_scene")) as GameScreen
	if screen == null:
		return
	screen.home_requested.connect(_nav(show_home))
	screen.settings_requested.connect(open_settings)
	screen.arrow_theme_chosen.connect(_choose_arrow_theme)
	screen.vault_requested.connect(open_vault)
	screen.setup(_levels, _progress, _achievements, _feedback, _settings.reduced_motion, _ads)
	screen.set_arrow_theme(get_arrow_theme())
	screen.set_hint_store(_hints)
	screen.set_shop_store(_shop)
	screen.play_level(_progress.get_next_level_number())


## The Vault: the next Vault challenge and the chest track.
var _vault_sheet: VaultSheet


func open_vault() -> void:
	Analytics.screen("vault")
	if _vault_sheet == null:
		_vault_sheet = VaultSheet.new()
		_overlay_container.add_child(_vault_sheet)
		_vault_sheet.open_requested.connect(_open_vault_chest)
		_vault_sheet.closed.connect(_on_vault_closed)
		_vault_sheet.rewards_requested.connect(open_rewards)
		_vault_sheet.visibility_changed.connect(_rest_covered_screen)
	_overlay_container.move_child(_vault_sheet, -1)
	if _feedback != null:
		_feedback.play(Feedback.Sound.BUTTON)
	_vault_sheet.open(_progress.get_highest_completed_level(), _progress.get_vault_prizes(), _progress.get_chests_to_open())


## The Rewards screen (over the Vault): every prize to browse and preview;
## [param focus_id] opens straight on one. Its OPEN CHEST goes back to the
## Vault underneath.
var _rewards: RewardsScreen


func open_rewards(focus_id: String = "") -> void:
	Analytics.screen("rewards")
	if _rewards == null:
		_rewards = RewardsScreen.new()
		_overlay_container.add_child(_rewards)
		_rewards.visibility_changed.connect(_rest_covered_screen)
		_rewards.closed.connect(func() -> void:
			if is_vault_open():
				_vault_sheet.open(_progress.get_highest_completed_level(), _progress.get_vault_prizes(), _progress.get_chests_to_open(), false))
	_overlay_container.move_child(_rewards, -1)
	if _feedback != null:
		_feedback.play(Feedback.Sound.BUTTON)
	_rewards.open(_progress.get_vault_prizes(), _profile, _progress.get_chests_to_open(), focus_id)


func get_rewards_screen() -> RewardsScreen:
	return _rewards


## What a chest of hints or of coins and diamonds adds.
func _grant_chest(prize: Dictionary) -> void:
	if prize.get("kind", "") == VaultTrack.KIND_HINTS:
		_hints.add_hints(int(prize["hints"]), "vault_chest")
	elif prize.get("kind", "") == VaultTrack.KIND_WALLET:
		_shop.add_coins(int(prize["coins"]), "vault_chest")
		_shop.add_diamonds(int(prize["diamonds"]), "vault_chest")


## The Vault's OPEN CHEST: the prize is drawn and saved at once, then the
## chest opens over the Vault and reveals it.
func _open_vault_chest() -> void:
	var prize := _progress.open_vault_chest()
	if prize.is_empty():
		return
	_grant_chest(prize)
	Analytics.event("vault_chest_open", {"prize": String(prize.get("id", prize.get("kind", "")))})
	_testing_chest = false
	_show_chest_opening(prize)


## TEST (debug builds): plays the chest opening for [param id] without
## saving anything; COLLECT returns to Settings.
var _testing_chest := false


func _show_test_chest(id: String) -> void:
	_testing_chest = true
	_show_chest_opening(VaultTrack.prize(id))


func _show_chest_opening(prize: Dictionary) -> void:
	if _vault_opening == null:
		_vault_opening = VaultChestPanel.new()
		_overlay_container.add_child(_vault_opening)
		_vault_opening.set_feedback(_feedback)
		_vault_opening.collected.connect(func() -> void:
			if not _testing_chest:
				_vault_sheet.open(_progress.get_highest_completed_level(), _progress.get_vault_prizes(), _progress.get_chests_to_open(), false))
	_overlay_container.move_child(_vault_opening, -1)
	_vault_opening.reveal(prize, _settings.reduced_motion)


## The Vault prizes the player can wear: all of them in a TEST build.
func _wearable_vault_prizes() -> PackedStringArray:
	if not VaultTrack.unlock_all:
		return _progress.get_vault_prizes()
	var all := PackedStringArray()
	for entry: Dictionary in VaultTrack.PRIZES:
		all.append(String(entry["id"]))
	return all


## Home shows the new points, title and chest count.
## Home's gifts: new prizes down the Profile path, and in Settings.
func _count_home_gifts() -> void:
	var home := _current_screen as HomeScreen
	if home != null:
		home.set_new_prizes(_progress.new_prize_count(ProgressStore.NEW_ON_PROFILE), _progress.new_prize_count(ProgressStore.NEW_IN_SETTINGS))


func _on_vault_closed() -> void:
	if _current_screen is HomeScreen:
		show_home()


func get_vault_opening() -> VaultChestPanel:
	return _vault_opening


var _vault_opening: VaultChestPanel


func is_vault_open() -> bool:
	return _vault_sheet != null and _vault_sheet.visible


func get_vault_sheet() -> VaultSheet:
	return _vault_sheet


func open_settings() -> void:
	Analytics.screen("settings")
	if _settings_panel == null:
		_settings_panel = _scene("settings_panel_scene").instantiate() as SettingsPanel
		_overlay_container.add_child(_settings_panel)
		_settings_panel.set_feedback(_feedback)
		_settings_panel.settings_changed.connect(_feedback.apply_settings.bind(_settings))
		_settings_panel.settings_changed.connect(_music.apply_settings.bind(_settings))
		_settings_panel.settings_changed.connect(_apply_arrow_theme)
		_settings_panel.settings_changed.connect(_apply_light_mode)
		_settings_panel.settings_changed.connect(func() -> void:
			AnimatedFrame.animate = not _settings.reduced_motion
			GiftBadge.calm = _settings.reduced_motion)
		_settings_panel.closed.connect(_count_home_gifts)
		_settings_panel.visibility_changed.connect(_rest_covered_screen)
		_settings_panel.covered.connect(_rest_covered_screen)
		_settings_panel.reset_confirmed.connect(_on_reset_confirmed)
		_settings_panel.test_skin_popup_requested.connect(_show_test_skin_popup)
		_settings_panel.test_chest_requested.connect(_show_test_chest)
		_settings_panel.test_screen_requested.connect(show_test_screen)
	_settings_panel.open(_settings, _progress.get_points(), _profile, _wearable_vault_prizes())


## The chosen theme if unlocked, otherwise Gold.
## The chosen theme, wearing the player's Vault exit trail and chain skin if
## they chose them.
func get_arrow_theme() -> Dictionary:
	var theme := ArrowTheme.resolve(_settings.arrow_theme, _progress.get_points())
	var trail := get_exit_trail()
	if not trail.is_empty():
		theme = theme.duplicate()
		theme["exit_trail"] = trail
	theme = ChainSkin.dress(theme, get_chain_skin())
	_profile.premium_worn = ChainSkin.is_premium(ArrowTheme.chain_of(theme))
	var lock_break := get_lock_break()
	if not lock_break.is_empty():
		theme = theme.duplicate()
		theme["lock_break"] = lock_break
	return theme


## Keeps the profile told whether the worn chains are premium (they remember
## their own lock break choice).
func _note_premium() -> void:
	if _progress != null and _settings != null:
		get_arrow_theme()


## The Vault lock break effect the player wears ("" = the usual opening, or
## a premium chain skin's own break).
func get_lock_break() -> String:
	if _profile == null or _profile.lock_choice().is_empty():
		return ""
	return _profile.lock_choice() if _progress.owns_vault_prize(_profile.lock_choice()) else ""


## The Vault or Shop chain & lock skin the player wears ("" = the theme's own, or
## not opened yet).
func get_chain_skin() -> String:
	if _profile == null or _profile.chain_skin_id.is_empty():
		return ""
	var id := _profile.chain_skin_id
	var owned := ChainSkin.is_bought(id) if ChainSkin.is_shop(id) else _progress.owns_vault_prize(id)
	return id if owned else ""


## The Vault trail the player wears ("" = the theme's own, or not opened yet).
func get_exit_trail() -> String:
	if _profile == null or _profile.trail_id.is_empty():
		return ""
	return _profile.trail_id if _progress.owns_vault_prize(_profile.trail_id) else ""


## TEST (debug builds only): the "New arrow skin" pop-up over Settings.
var _test_skin_panel: SkinUnlockPanel


func _show_test_skin_popup(theme_id: String) -> void:
	if _test_skin_panel == null:
		_test_skin_panel = SkinUnlockPanel.new()
		_overlay_container.add_child(_test_skin_panel)
		_test_skin_panel.set_feedback(_feedback)
		_test_skin_panel.reduced_motion = _settings.reduced_motion
		_test_skin_panel.use_requested.connect(func(id: String) -> void:
			_test_skin_panel.close()
			_choose_arrow_theme(id)
			_settings_panel.open(_settings, _progress.get_points(), _profile, _wearable_vault_prizes()))
		_test_skin_panel.later_requested.connect(_test_skin_panel.close)
	_overlay_container.move_child(_test_skin_panel, -1)
	_test_skin_panel.open(ArrowTheme.find(theme_id))


func get_test_skin_panel() -> SkinUnlockPanel:
	return _test_skin_panel


## TEMPORARY (debug builds only): the Test screen, opened from Settings.
## Remove with scenes/ui/test_screen.gd when testing is done.
var _test_screen: TestScreen


func show_test_screen() -> void:
	if is_settings_open():
		_settings_panel.close()
	if _test_screen == null:
		_test_screen = TestScreen.new()
		_test_screen.setup(self)
		_overlay_container.add_child(_test_screen)
	_test_screen.open()


func get_test_screen() -> TestScreen:
	return _test_screen


## A sandbox level for the Test screen: plays like any level but saves
## nothing (GameScreen.test_mode); Home goes back to the Test screen.
func show_test_level(number: int) -> GameScreen:
	if is_settings_open():
		_settings_panel.close()
	var screen := _show_screen(_scene("game_screen_scene")) as GameScreen
	if screen == null:
		return null
	screen.test_mode = true
	screen.home_requested.connect(func() -> void:
		show_home()
		show_test_screen())
	screen.settings_requested.connect(open_settings)
	screen.arrow_theme_chosen.connect(_choose_arrow_theme)
	screen.setup(_levels, _progress, _achievements, _feedback, _settings.reduced_motion, _ads)
	screen.set_arrow_theme(get_arrow_theme())
	screen.set_hint_store(_hints)
	screen.set_shop_store(_shop)
	screen.play_level(number)
	return screen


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
	if theme_id != _settings.arrow_theme:
		Analytics.event("theme_select", {"theme": theme_id})
		Analytics.set_property("theme", theme_id)
	_settings.arrow_theme = theme_id
	_settings.save_settings()
	_note_premium()
	_apply_arrow_theme()


func _apply_arrow_theme() -> void:
	var game := _current_screen as GameScreen
	if game != null:
		game.set_arrow_theme(get_arrow_theme())


## Settings and Rewards cover the whole screen: what is under them is not
## drawn meanwhile.
func _rest_covered_screen() -> void:
	var rewards := _rewards != null and _rewards.visible
	var shop := _shop_over_game != null
	_screen_container.visible = not rewards and not shop and not (_settings_panel != null and _settings_panel.is_covering())
	if _vault_sheet != null:
		# (Still open, as is_vault_open says; only not drawn.)
		_vault_sheet.visibility_layer = 0 if rewards else 1
	# Under the Vault the screen still shows (dimmed) but holds still: its
	# moving bits would paint the whole screen again 30 times a second.
	_screen_container.process_mode = Node.PROCESS_MODE_DISABLED if is_vault_open() or shop else Node.PROCESS_MODE_INHERIT


func is_settings_open() -> bool:
	return _settings_panel != null and _settings_panel.visible


## Android back: closes Settings, otherwise lets the current screen handle
## it; if nothing does (Home), the app exits.
func handle_back() -> void:
	if _shop_over_game != null:
		_shop_over_game.handle_back()
		return
	if _rewards != null and _rewards.visible:
		_rewards.handle_back()
		return
	if is_vault_open():
		_vault_sheet.close()
		return
	if _test_skin_panel != null and _test_skin_panel.visible:
		_test_skin_panel.close()
		return
	if _vault_opening != null and _vault_opening.visible and _testing_chest:
		_vault_opening.close()
		return
	if _test_screen != null and _test_screen.visible:
		_test_screen.close()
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
	_hints.reset()
	_ranking.reset()
	_settings_panel.close()
	show_home()


func _show_screen(screen_scene: PackedScene, fade_in: bool = true) -> Node:
	if screen_scene == null:
		push_error("Main: screen scene is not assigned.")
		return null
	if _shop_over_game != null:
		_shop_over_game.queue_free()
		_shop_over_game = null
		_rest_covered_screen()
	var slide := fade_in and not _settings.reduced_motion and DisplayServer.get_name() != "headless"
	# Forward to a new screen slides in from the right; back Home, from the left.
	var forward := screen_scene != _scene("home_screen_scene")
	var leaving: Control = null
	if _current_screen != null:
		# Stop it right away (e.g. the splash's sound cues), not at frame end.
		if _current_screen.has_method("dismiss"):
			_current_screen.dismiss()
		var old := _current_screen as Control
		if old != null and old.modulate.a < 0.05:
			_current_screen.queue_free()
		elif slide and old != null and not (old is SplashScreen):
			# Frozen (no input, no work), it slides out once the new screen
			# is built (see _run_slide), then goes.
			old.process_mode = Node.PROCESS_MODE_DISABLED
			old.name = String(old.name) + "_Leaving"
			leaving = old
		else:
			_current_screen.queue_free()
	FramePacer.wake(3.0)
	var started := Time.get_ticks_usec()
	_current_screen = screen_scene.instantiate()
	Analytics.screen(screen_scene.resource_path.get_file().get_basename())
	if _current_screen is GameScreen:
		# (The crown's sheets are kept for the level: letting them go made
		# every screen after a level load them again, which was felt as lag.)
		(_current_screen as GameScreen).shop_requested.connect(_open_shop_over_game)
	_screen_container.add_child(_current_screen)
	var canvas_item := _current_screen as CanvasItem
	var control := _current_screen as Control
	if slide and control != null:
		control.modulate.a = 0.0
		control.position.x = SCREEN_SLIDE if forward else -SCREEN_SLIDE
		_run_slide(control, leaving, forward)
	elif fade_in and canvas_item != null:
		canvas_item.modulate.a = 0.0
		canvas_item.create_tween().tween_property(canvas_item, "modulate:a", 1.0, SCREEN_FADE_SECONDS)
	if leaving != null and not (slide and control != null):
		leaving.queue_free()
	LagLog.note("screen %s built in %d ms" % [_current_screen.name, (Time.get_ticks_usec() - started) / 1000])
	(func() -> void: LagLog.note("screen set up in %d ms" % ((Time.get_ticks_usec() - started) / 1000))).call_deferred()
	return _current_screen


## A screen's request to go elsewhere: the old screen slides away right on
## the tap; the old screen stays in view until the new one slides in.
func _nav(target: Callable) -> Callable:
	return func() -> void: _leave_then(target)


var _leaving_now := false


func _leave_then(target: Callable) -> void:
	# The old screen stays in view until the new one is built (fading it
	# first left a blank white moment); _run_slide then swaps them.
	if DisplayServer.get_name() == "headless":
		target.call()
		return
	# A double tap would build two screens: the second waits a frame out.
	if _leaving_now:
		return
	_leaving_now = true
	target.call()
	(func() -> void: _leaving_now = false).call_deferred()


## The Shop opened from elsewhere: its back goes to [param target], not Home.
func _reroute_back(screen: Node, target: Callable) -> void:
	for connection: Dictionary in screen.back_requested.get_connections():
		screen.back_requested.disconnect(connection.callable)
	screen.back_requested.connect(_nav(target))


## The transition itself, started once the new screen's heavy first frame
## is past (else that one long frame would swallow the whole slide).
func _run_slide(control: Control, leaving: Control, forward: bool) -> void:
	# Two frames: the new screen's heavy first frames are past (a long frame
	# would swallow the slide); the old one stays on show meanwhile (no
	# blank gap).
	await get_tree().process_frame
	await get_tree().process_frame
	FramePacer.wake(SCREEN_SLIDE_SECONDS + 0.3)
	if is_instance_valid(leaving):
		var out := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		out.tween_property(leaving, "position:x", -SCREEN_SLIDE * 0.5 if forward else SCREEN_SLIDE * 0.5, SCREEN_SLIDE_SECONDS)
		out.tween_property(leaving, "modulate:a", 0.0, SCREEN_SLIDE_SECONDS * 0.6)
		out.chain().tween_callback(leaving.queue_free)
	if not is_instance_valid(control) or control.is_queued_for_deletion():
		return
	var come := control.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	come.tween_property(control, "position:x", 0.0, SCREEN_SLIDE_SECONDS)
	come.tween_property(control, "modulate:a", 1.0, SCREEN_SLIDE_SECONDS * 0.75)


func _load_screens_in_background() -> void:
	for property: String in LAZY_SCENES:
		if get(property) == null:
			ResourceLoader.load_threaded_request(LAZY_SCENES[property], "PackedScene")


## The scene in [param property], finishing its background load if needed.
func _scene(property: String) -> PackedScene:
	var scene := get(property) as PackedScene
	if scene == null and LAZY_SCENES.has(property):
		var path := LAZY_SCENES[property]
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			scene = load(path) as PackedScene
		else:
			scene = ResourceLoader.load_threaded_get(path) as PackedScene
		set(property, scene)
	return scene


## A button anywhere: its tap clicks. Switches, toggles and tabs tick.
## Opt out with the meta "no_click"; "click_if" (() -> bool) can hold the
## click back (a scroll that ended over a button); "click" = "tick" ticks.
func _wire_click(node: Node) -> void:
	if not node is BaseButton or node.has_meta("_clicks"):
		return
	node.set_meta("_clicks", true)
	(node as BaseButton).pressed.connect(_on_button_click.bind(node))


func _on_button_click(button: BaseButton) -> void:
	if _feedback == null or button.has_meta("no_click"):
		return
	if button.has_meta("click_if") and not (button.get_meta("click_if") as Callable).call():
		return
	var tick: bool = button is CheckButton or button is CheckBox or button.toggle_mode or button.get_meta("click", "") == "tick"
	_feedback.play(Feedback.Sound.TICK if tick else Feedback.Sound.BUTTON)
