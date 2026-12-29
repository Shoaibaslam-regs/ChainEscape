extends TestSuite


func test_arrow_themes_unlock_by_points() -> void:
	check_eq(ArrowTheme.THEMES[0]["points"], 0, "Gold is free")
	check(ArrowTheme.is_unlocked("gold", 0), "Gold always unlocked")
	check(not ArrowTheme.is_unlocked("emerald", 495), "Emerald locked below 500")
	check(ArrowTheme.is_unlocked("emerald", 500), "Emerald at 500")
	check(ArrowTheme.is_unlocked("sapphire", 1200) and not ArrowTheme.is_unlocked("ruby", 4995), "Sapphire at 1200, Ruby not before 5000")
	check(ArrowTheme.is_shop(ArrowTheme.find("onyx")), "Black is sold in the Shop, never earned with points")
	check(ArrowTheme.is_unlocked("snowflake", 10000) and not ArrowTheme.is_unlocked("snowflake", 9995), "Snowflake at 10000")
	var order: Array[String] = []
	for theme: Dictionary in ArrowTheme.THEMES:
		order.append(theme["id"])
	check_eq(order, ["gold", "emerald", "sapphire", "ruby", "snowflake", "ember_forge", "moonlit", "coral_reef", "onyx"], "Gold first (default), then the gems, Snowflake, then the Shop's")
	check_eq(ArrowTheme.skin_of(ArrowTheme.find("snowflake")), "ice", "Snowflake arrows are ice")
	check_eq(ArrowTheme.skin_of(ArrowTheme.find("gold")), "metal", "the others are metal")
	for theme: Dictionary in ArrowTheme.THEMES.slice(1):
		check(load(theme["icon"]) is Texture2D, "%s has its gem picture" % theme["name"])
	check(not ArrowTheme.THEMES[0].has("icon"), "Gold shows its own arrow, not an icon")
	check_eq(ArrowTheme.resolve("sapphire", 600)["id"], "gold", "locked choice falls back to Gold")
	check_eq(ArrowTheme.resolve("nonsense", 9999)["id"], "gold", "unknown id falls back to Gold")
	check_eq(ArrowTheme.next_locked(600)["id"], "sapphire", "next theme to earn")
	check(ArrowTheme.next_locked(999999).is_empty(), "all unlocked eventually")
	var last := 0
	for theme: Dictionary in ArrowTheme.THEMES:
		if ArrowTheme.is_shop(theme):
			continue
		check(int(theme["points"]) >= last, "themes ordered by cost")
		last = theme["points"]


func test_shop_themes_open_only_when_bought() -> void:
	var path := temp_save_path("theme_shop")
	var before := ShopStore.current
	ShopStore.current = null
	check(not ArrowTheme.is_unlocked("moonlit", 999999), "points never open a Shop theme")
	var shop := ShopStore.new(path)
	ShopStore.current = shop
	check_eq(ArrowTheme.resolve("moonlit", 999999)["id"], "gold", "not bought: Gold")
	shop.buy(ShopStore.THEME_MOONLIT, null, null)
	check_eq(ArrowTheme.resolve("moonlit", 0)["id"], "moonlit", "bought: worn")
	check(not ArrowTheme.is_unlocked("coral_reef", 0), "the others stay shut")
	check_eq(ArrowTheme.board_of(ArrowTheme.find("moonlit")).size(), 3, "with its own board")
	check(ArrowTheme.board_of(ArrowTheme.find("ruby")).is_empty(), "the earned themes keep the open board")
	check(not ArrowTheme.is_unlocked("onyx", 999999), "Black is not earned with points")
	for item: String in [ShopStore.THEME_EMBER, ShopStore.THEME_MOONLIT, ShopStore.THEME_CORAL, ShopStore.THEME_BLACK]:
		check_eq(ArrowTheme.of_shop_item(item).get("shop", ""), item, "%s is built" % item)
	ShopStore.current = before
	remove_file(path)


func test_arrow_theme_setting_saved() -> void:
	var path := temp_save_path("theme_settings")
	var settings := SettingsStore.new(path)
	check_eq(settings.arrow_theme, "gold", "default Gold")
	settings.arrow_theme = "emerald"
	settings.save_settings()
	var reloaded := SettingsStore.new(path)
	reloaded.load_settings()
	check_eq(reloaded.arrow_theme, "emerald", "theme restored")
	remove_file(path)
## SettingsStore, AchievementTracker, ProgressStore.reset and Feedback.


func test_settings_default_and_round_trip() -> void:
	var path := temp_save_path("settings")
	var store := SettingsStore.new(path)
	store.load_settings()
	check(store.sound_enabled and store.vibration_enabled and not store.reduced_motion, "defaults")
	store.sound_enabled = false
	store.reduced_motion = true
	check(store.save_settings(), "saved")
	var reloaded := SettingsStore.new(path)
	reloaded.load_settings()
	check(not reloaded.sound_enabled and reloaded.vibration_enabled and reloaded.reduced_motion, "values restored")
	remove_file(path)


func test_settings_ignore_wrong_types() -> void:
	var path := temp_save_path("settings_bad")
	var file := ConfigFile.new()
	file.set_value(SettingsStore.SECTION, "sound_enabled", "nope")
	file.save(path)
	var store := SettingsStore.new(path)
	store.load_settings()
	check(store.sound_enabled, "invalid value falls back to default")
	remove_file(path)


func test_first_chain_unlocks_first_key() -> void:
	var path := temp_save_path("ach_first")
	var tracker := AchievementTracker.new(path)
	var unlocked := tracker.record_level_cleared(0, 0)
	check(unlocked.is_empty(), "no chains: nothing unlocked")
	unlocked = tracker.record_level_cleared(1, 2)
	check_eq(unlocked.size(), 1, "one unlock")
	if unlocked.size() == 1:
		check_eq(unlocked[0]["id"], "first_key", "First Key")
	check(tracker.record_level_cleared(1, 0).is_empty(), "never unlocks twice")
	remove_file(path)


func test_clean_streak_and_chain_reaction() -> void:
	var path := temp_save_path("ach_clean")
	var tracker := AchievementTracker.new(path)
	for level: int in 9:
		tracker.record_level_cleared(0, 0)
	check_eq(tracker.get_stat(AchievementTracker.STAT_CLEAN_STREAK), 9, "streak counts clean levels")
	tracker.record_level_cleared(0, 1)
	check_eq(tracker.get_stat(AchievementTracker.STAT_CLEAN_STREAK), 0, "a wrong tap resets the streak")
	for level: int in 9:
		tracker.record_level_cleared(0, 0)
	var unlocked := tracker.record_level_cleared(3, 0)
	var ids := unlocked.map(func(d: Dictionary) -> String: return d["id"])
	check(ids.has("clean_hands"), "10 clean levels in a row")
	check(ids.has("chain_reaction"), "3 chains in a clean level")
	check(ids.has("first_key"), "first chains")
	check(not tracker.record_level_cleared(5, 1).map(func(d: Dictionary) -> String: return d["id"]).has("chain_reaction"), "already unlocked")
	remove_file(path)


func test_tiers_progress_and_persistence() -> void:
	var path := temp_save_path("ach_tiers")
	var tracker := AchievementTracker.new(path)
	tracker.record_level_cleared(100, 1)
	check(tracker.is_unlocked("locksmith"), "100 chains: Locksmith")
	var locksmith: Dictionary = AchievementTracker.DEFINITIONS.filter(func(d: Dictionary) -> bool: return d["id"] == "locksmith")[0]
	check_eq(tracker.next_tier(locksmith).get("id", ""), "master_locksmith", "next tier")
	check(is_equal_approx(tracker.get_progress(tracker.next_tier(locksmith)), 0.4), "100 of 250")
	var closest := tracker.closest_locked(3)
	check_eq(closest.size(), 3, "three suggestions")
	check(closest.all(func(d: Dictionary) -> bool: return not tracker.is_unlocked(d["id"])), "only locked ones")
	var reloaded := AchievementTracker.new(path)
	reloaded.load_achievements()
	check(reloaded.is_unlocked("locksmith") and reloaded.get_stat(AchievementTracker.STAT_CHAINS_BROKEN) == 100, "saved and restored")
	reloaded.reset()
	check(reloaded.unlocked_count() == 0 and reloaded.get_stat(AchievementTracker.STAT_CHAINS_BROKEN) == 0, "reset clears all")
	remove_file(path)


func test_progress_reset() -> void:
	var path := temp_save_path("progress_reset")
	var store := ProgressStore.new(path)
	store.record_level_completed(12)
	store.reset()
	var reloaded := ProgressStore.new(path)
	reloaded.load_progress()
	check_eq(reloaded.get_next_level_number(), 1, "back to level 1")
	remove_file(path)


func test_release_streak_window_and_reset() -> void:
	var streak := ReleaseStreak.new()
	check_eq(streak.register_release(10.0), 1, "first release")
	check_eq(streak.register_release(10.5), 2, "quick follow-up continues")
	check_eq(streak.register_release(10.5 + ReleaseStreak.WINDOW_SECONDS - 0.01), 3, "just inside the window still counts")
	check_eq(streak.register_release(10.5 + ReleaseStreak.WINDOW_SECONDS * 2.0 + 0.01), 1, "just outside the window starts over")
	check_eq(streak.register_release(20.0), 1, "slow release starts over")
	streak.register_release(20.2)
	streak.reset()
	check_eq(streak.register_release(20.3), 1, "reset starts over")


func test_release_streak_praise_and_pitch() -> void:
	check_eq(ReleaseStreak.praise_for(1), "", "no praise for one")
	check_eq(ReleaseStreak.praise_for(2), "", "no praise for two")
	check_eq(ReleaseStreak.praise_for(3), "NICE!", "3")
	check_eq(ReleaseStreak.praise_for(5), "SWEET!", "5")
	check_eq(ReleaseStreak.praise_for(8), "GREAT!", "8")
	check_eq(ReleaseStreak.praise_for(12), "AMAZING!", "12")
	check_eq(ReleaseStreak.praise_for(16), "UNSTOPPABLE!", "16")
	check_eq(ReleaseStreak.praise_for(17), "", "not every release")
	check_eq(ReleaseStreak.praise_for(20), "UNSTOPPABLE!", "repeats every 4 after 16")
	check(is_equal_approx(ReleaseStreak.pitch_for(1), 1.0), "streak 1 at base pitch")
	check(is_equal_approx(ReleaseStreak.pitch_for(4), pow(2.0, 7.0 / 12.0)), "climbs the pentatonic scale")
	check(ReleaseStreak.pitch_for(5) > ReleaseStreak.pitch_for(4), "keeps rising")
	check(is_equal_approx(ReleaseStreak.pitch_for(500), ReleaseStreak.pitch_for(ReleaseStreak.SCALE_STEPS.size())), "capped at the top note")


func test_feedback_respects_sound_setting() -> void:
	var feedback := Feedback.new()
	tree.root.add_child(feedback)
	await wait_frames(1)
	feedback.play(Feedback.Sound.EXIT)
	check_eq(feedback.last_sound, Feedback.Sound.EXIT, "plays when enabled")
	var settings := SettingsStore.new("user://unused.cfg")
	settings.sound_enabled = false
	feedback.apply_settings(settings)
	feedback.play(Feedback.Sound.BLOCKED)
	check_eq(feedback.last_sound, Feedback.Sound.EXIT, "silent when disabled")
	feedback.queue_free()
	await wait_frames(1)


func test_themes_earned_between_points() -> void:
	check_eq(ArrowTheme.newly_earned(495, 500).map(func(t: Dictionary) -> String: return t["id"]), ["emerald"], "crossing 500 earns Emerald")
	check(ArrowTheme.newly_earned(500, 505).is_empty(), "nothing new just past it")
	check(ArrowTheme.newly_earned(0, 0).is_empty(), "Gold is never earned")
	check_eq(ArrowTheme.newly_earned(9995, 10000)[0]["id"], "snowflake", "Snowflake at 10000")
	var idles := {}
	for theme: Dictionary in ArrowTheme.THEMES:
		idles[ArrowTheme.idle_of(theme)] = true
	check_eq(idles.size(), ArrowTheme.THEMES.size(), "each theme comes alive its own way")


func test_each_theme_has_its_own_locked_metal() -> void:
	var seen := {}
	for theme: Dictionary in ArrowTheme.THEMES:
		var free := ArrowTheme.colors_of(theme)
		var locked := ArrowTheme.lock_of(theme)
		check_eq(locked.size(), 3, "%s: light, mid, dark" % theme["name"])
		var gap := absf(free[1].h - locked[1].h) + absf(free[1].v - locked[1].v) + absf(free[1].s - locked[1].s)
		check(gap > 0.3, "%s: locked arrows stand apart from free ones" % theme["name"])
		seen[locked[1].to_html()] = true
	check_eq(seen.size(), ArrowTheme.THEMES.size(), "every theme locks in its own metal")
	var ice := ArrowTheme.lock_of(ArrowTheme.find("snowflake"))
	check(ice[1].v < 0.6, "Snowflake's locked arrows are dark, never mistaken for ice")


func test_points_achievements_catch_up_and_reward_frames() -> void:
	var path := temp_save_path("points_sync")
	var tracker := AchievementTracker.new(path)
	var earned := tracker.sync_points(6000)
	var ids := earned.map(func(d: Dictionary) -> String: return d["id"])
	check(ids.has("emerald_finder") and ids.has("ruby_keeper"), "a player with 6,000 points already has Emerald Finder and Crimsonite Keeper")
	check(not ids.has("frost_lord"), "but not Frost Lord yet")
	check(tracker.sync_points(6000).is_empty(), "syncing again changes nothing")
	var rewards := AchievementTracker.DEFINITIONS.filter(func(d: Dictionary) -> bool: return d.has("frame"))
	check_eq(rewards.map(func(d: Dictionary) -> String: return "%s>%s" % [d["id"], d["frame"]]), ["ruby_keeper>ruby_crown", "frost_lord>sapphire_star"], "each premium frame has its achievement")
	check_eq(AchievementTracker.DEFINITIONS.size(), 21, "21 achievements")
	remove_file(path)


func test_each_theme_has_its_own_arrow_design() -> void:
	var styles := {}
	for theme: Dictionary in ArrowTheme.THEMES:
		var style := ArrowTheme.style_of(theme)
		check(ArrowView.STYLE_SHAPES.has(style), "%s's design exists" % theme["name"])
		styles[style] = true
	check_eq(styles.size(), ArrowTheme.THEMES.size(), "every theme has a different arrow")
	check_eq(ArrowTheme.idle_of(ArrowTheme.find("ruby")), "facets", "Ruby's facets catch the light (no pulse that looks like a hint)")


func test_each_theme_arrives_its_own_way() -> void:
	var entrances := {}
	for theme: Dictionary in ArrowTheme.THEMES:
		entrances[ArrowTheme.entrance_of(theme)] = true
	check_eq(entrances.size(), ArrowTheme.THEMES.size(), "every theme has its own level-start entrance")
	check_eq(ArrowTheme.style_of(ArrowTheme.find("gold")), "classic", "Gold keeps the original arrow")
	check(ArrowView.SKIN_ART.has(ArrowTheme.style_of(ArrowTheme.find("ruby"))) and ArrowView.SKIN_ART.has(ArrowTheme.style_of(ArrowTheme.find("snowflake"))), "Ruby and Snowflake use their painted arrows")


func test_every_achievement_has_its_own_medal_and_the_best_are_shown_first() -> void:
	for definition: Dictionary in AchievementTracker.DEFINITIONS:
		check(ResourceLoader.exists("res://assets/medals/%s.svg" % definition["id"]), "%s has a medal" % definition["id"])
		check(int(definition["tier"]) in [1, 2, 3], "%s is bronze, silver or gold" % definition["id"])
	var path := temp_save_path("ach_showcase")
	var tracker := AchievementTracker.new(path)
	check_eq(tracker.showcase(5).size(), 5, "a new player sees medals to aim for")
	tracker.record_level_cleared(250, 1)
	check_eq(tracker.showcase(5)[0]["id"], "master_locksmith", "the best earned medal comes first")
	remove_file(path)


func test_premium_themes_have_their_own_sounds() -> void:
	var feedback := Feedback.new()
	var own: Array[Feedback.Sound] = [Feedback.Sound.LEVEL_START, Feedback.Sound.TWIST_ARRIVE]
	for theme: String in ["ruby", "onyx", "snowflake", "ember_forge"]:
		feedback.arrow_theme = theme
		check_eq(ArrowTheme.find(theme)["id"], theme, "%s is a real theme" % theme)
		for sound: Feedback.Sound in own:
			check(feedback.stream_for(sound) != null and feedback.stream_for(sound) != Feedback.STREAMS.get(sound), "%s has its own sound" % theme)
		check_eq(feedback.stream_for(Feedback.Sound.EXIT), Feedback.STREAMS[Feedback.Sound.EXIT], "arrows leave with the same sound in every theme")
	feedback.arrow_theme = "gold"
	check(feedback.stream_for(Feedback.Sound.TWIST_ARRIVE) == null, "Gold has no twist sound")
	feedback.free()


func test_premium_breaks_have_light_sounds_of_their_own() -> void:
	var feedback := Feedback.new()
	Engine.get_main_loop().root.add_child(feedback)
	var streams: Array = []
	for style: String in PremiumChain.LINKS:
		check(Feedback.BREAK_STREAMS.has(style), "%s has its sounds" % style)
		for stream: AudioStream in Feedback.BREAK_STREAMS[style]:
			check(not streams.has(stream), "%s shares none of them" % style)
			streams.append(stream)
	feedback.play_break("phoenix", false)
	check_eq(feedback.last_break, "phoenix chain", "a chain")
	feedback.play_break("phoenix", true)
	check_eq(feedback.last_break, "phoenix lock", "then its lock")
	feedback.play_break("phoenix", false)
	check_eq(feedback.last_break, "phoenix lock", "chains broken together sound once")
	feedback.sound_enabled = false
	feedback.play_break("inferno", true)
	check_eq(feedback.last_break, "phoenix lock", "silent when sound is off")
	feedback.free()


## Cards follow light/dark mode when it changes (told by Palette, not by
## checking every frame).
func test_cards_follow_the_mode_change() -> void:
	var was := Palette.is_light
	var card := GradientCard.new().setup(Color("1A2244"), Color("0F1427"), Color("84703F"), 20.0, 1.0)
	tree.root.add_child(card)
	await wait_frames(1)
	check(not card.is_processing(), "no work every frame")
	Palette.set_light(not was)
	check_eq(card._light, not was, "switched with the mode")
	Palette.set_light(was)
	check_eq(card._light, was, "and back")
	card.queue_free()


func test_crash_logger_sends_each_error_once() -> void:
	var logger := CrashLogger.new()
	var none: Array[ScriptBacktrace] = []
	logger._log_error("f", "res://a.gd", 10, "code", "Broken thing", false, Logger.ERROR_TYPE_SCRIPT, none)
	logger._log_error("f", "res://a.gd", 10, "code", "Broken thing again", false, Logger.ERROR_TYPE_SCRIPT, none)
	logger._log_error("g", "res://b.gd", 5, "only code", "", false, Logger.ERROR_TYPE_ERROR, none)
	logger._log_error("h", "res://c.gd", 1, "w", "a warning", false, Logger.ERROR_TYPE_WARNING, none)
	var pending := logger.take_pending()
	check_eq(pending.size(), 2, "one report per place, warnings left out")
	check_eq(pending[0][0], "Broken thing", "the message")
	check_eq((pending[0][1] as PackedStringArray)[0], "f|res://a.gd|10", "where it happened")
	check_eq(pending[1][0], "only code", "the code when there is no message")
	check(logger.take_pending().is_empty(), "taken once")
	for index: int in 40:
		logger._log_error("f", "res://loop.gd", index, "c", "m", false, Logger.ERROR_TYPE_SCRIPT, none)
	check_eq(logger.count(), CrashLogger.MAX_PER_SESSION, "at most %d different errors a session" % CrashLogger.MAX_PER_SESSION)
	logger.sending = true
	logger._log_error("f", "res://d.gd", 1, "c", "while sending", false, Logger.ERROR_TYPE_SCRIPT, none)
	logger.sending = false
	check(logger.take_pending().all(func(entry: Array) -> bool: return entry[0] != "while sending"), "errors while sending one are not sent again")
	check(Analytics.logger == null, "not watching on a PC (the tests raise errors on purpose)")
