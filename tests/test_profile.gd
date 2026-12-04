extends TestSuite
## The saved profile (player name).


func test_names_are_cleaned() -> void:
	check_eq(ProfileStore.clean_name("  Ali   Raza "), "Ali Raza", "spaces tidied")
	check_eq(ProfileStore.clean_name("Escape<>Artist!"), "EscapeArtist", "symbols dropped")
	check_eq(ProfileStore.clean_name("a"), "", "too short")
	check_eq(ProfileStore.clean_name("ABCDEFGHIJKLMNOPQRSTUVWXYZ"), "ABCDEFGHIJKLMNOP", "at most 16 characters")
	check_eq(ProfileStore.clean_name("علی رضا"), "علی رضا", "Arabic-script names are kept")
	check_eq(ProfileStore.clean_name("Ali 😀"), "Ali", "emoji dropped (the font has none)")


func test_profile_saves_and_survives_bad_files() -> void:
	var path := temp_save_path("profile_store")
	var store := ProfileStore.new(path)
	store.load_profile()
	check_eq(store.player_name, ProfileStore.DEFAULT_NAME, "default name")
	check(store.set_player_name("Shoaib"), "a good name is accepted")
	var again := ProfileStore.new(path)
	again.load_profile()
	check_eq(again.player_name, "Shoaib", "the name is saved")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("[profile]\nname=42\n")
	file.close()
	again.load_profile()
	check_eq(again.player_name, ProfileStore.DEFAULT_NAME, "a bad value falls back to the default name")
	remove_file(path)


func test_premium_frame_is_saved_and_unknown_ids_ignored() -> void:
	var path := temp_save_path("profile_frame")
	var profile := ProfileStore.new(path)
	check_eq(profile.frame_id, FrameCatalog.NONE, "no frame by default")
	profile.set_frame("dragon")
	profile.set_frame("unicorn")
	check_eq(profile.frame_id, "dragon", "the dragon frame is chosen; unknown ids ignored")
	var again := ProfileStore.new(path)
	again.load_profile()
	check_eq(again.frame_id, "dragon", "and saved")
	remove_file(path)
	FrameCatalog.unlock_all = false
	check(not FrameCatalog.is_unlocked("dragon"), "premium frames are earned")
	var tracker := AchievementTracker.new(temp_save_path("frame_tracker"))
	tracker.record_level_cleared(0, 0, false, false, 5000)
	check(tracker.is_unlocked("ruby_keeper"), "5,000 points (Ruby theme) earns Ruby Keeper")
	check(FrameCatalog.is_unlocked("deer", tracker), "which unlocks the Crystal Deer frame")
	check(not FrameCatalog.is_unlocked("dragon", tracker), "the Frost Dragon needs more")
	tracker.record_level_cleared(0, 0, false, false, 10000)
	check(tracker.is_unlocked("frost_lord") and FrameCatalog.is_unlocked("dragon", tracker), "10,000 points (Snowflake theme): Frost Lord and the Frost Dragon frame")
	remove_file(temp_save_path("frame_tracker"))
	check_eq(FrameCatalog.resolve("deer"), FrameCatalog.NONE, "a locked choice shows no frame")
	check(FrameCatalog.is_unlocked(FrameCatalog.NONE), "no frame is always allowed")
	FrameCatalog.unlock_all = false


func test_animated_frame_comes_alive_on_screen_only() -> void:
	var holder := Control.new()
	holder.size = Vector2(100, 100)
	tree.root.add_child(holder)
	var frame := AnimatedFrame.new()
	frame.frame_id = "dragon"
	holder.add_child(frame)
	frame.fit_around(holder)
	await wait_frames(2)
	check(frame.is_animating(), "animates while shown")
	var hole: Vector3 = FrameCatalog.find("dragon")["hole"]
	check(is_equal_approx(frame.size.x * hole.z * 2.0, 100.0 * 1.08), "its opening fits around the badge")
	var opening := frame.position + Vector2(hole.x, hole.y) * frame.size
	check(opening.is_equal_approx(Vector2(50, 50)), "centred on the badge")
	holder.hide()
	await wait_frames(1)
	check(not frame.is_animating(), "stops when hidden")
	holder.show()
	AnimatedFrame.animate = false
	frame.frame_id = "deer"
	await wait_frames(1)
	check(not frame.is_animating(), "still for reduced motion")
	AnimatedFrame.animate = true
	holder.queue_free()
	await wait_frames(1)


func test_only_the_three_special_frames_shimmer_each_their_own_way() -> void:
	check_eq(AnimatedFrame.SHIMMERS.keys().size(), 3, "three frames shimmer")
	for id: String in ["dragon", "deer", "owl"]:
		check(AnimatedFrame.SHIMMERS.has(id), "%s shimmers" % id)
	for id: String in ["royal_gold", "neon_glow", "galaxy", "laurel", "fire_ring"]:
		check(not AnimatedFrame.SHIMMERS.has(id), "%s does not" % id)
	var looks := {}
	for id: String in AnimatedFrame.SHIMMERS:
		looks[str(AnimatedFrame.SHIMMERS[id])] = true
	check_eq(looks.size(), 3, "each special frame's shimmer is different")


func test_country_list() -> void:
	check(CountryCatalog.exists("ps") and CountryCatalog.name_of("ps") == "Palestine", "Palestine is listed")
	check(not CountryCatalog.exists("il"), "Israel is not listed")
	check(CountryCatalog.flag("ps") != null, "with its flag")
