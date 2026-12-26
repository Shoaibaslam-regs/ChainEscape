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
	profile.set_frame("sapphire_star")
	profile.set_frame("unicorn")
	check_eq(profile.frame_id, "sapphire_star", "the Marblite Star frame is chosen; unknown ids ignored")
	var again := ProfileStore.new(path)
	again.load_profile()
	check_eq(again.frame_id, "sapphire_star", "and saved")
	remove_file(path)
	FrameCatalog.unlock_all = false
	check(not FrameCatalog.is_unlocked("sapphire_star"), "premium frames are earned")
	var tracker := AchievementTracker.new(temp_save_path("frame_tracker"))
	tracker.record_level_cleared(0, 0, false, false, 5000)
	check(tracker.is_unlocked("ruby_keeper"), "5,000 points (Crimsonite theme) earns Crimsonite Keeper")
	check(FrameCatalog.is_unlocked("ruby_crown", tracker), "which unlocks the Crimsonite Crown frame")
	check(not FrameCatalog.is_unlocked("sapphire_star", tracker), "the Marblite Star needs more")
	tracker.record_level_cleared(0, 0, false, false, 10000)
	check(tracker.is_unlocked("frost_lord") and FrameCatalog.is_unlocked("sapphire_star", tracker), "10,000 points (Snowflake theme): Frost Lord and the Marblite Star frame")
	remove_file(temp_save_path("frame_tracker"))
	check_eq(FrameCatalog.resolve("ruby_crown"), FrameCatalog.NONE, "a locked choice shows no frame")
	check(FrameCatalog.is_unlocked(FrameCatalog.NONE), "no frame is always allowed")
	FrameCatalog.unlock_all = false


func test_animated_frame_comes_alive_on_screen_only() -> void:
	var holder := Control.new()
	holder.size = Vector2(100, 100)
	tree.root.add_child(holder)
	var frame := AnimatedFrame.new()
	frame.frame_id = "sapphire_star"
	holder.add_child(frame)
	frame.fit_around(holder)
	await wait_frames(2)
	check(frame.is_animating(), "animates while shown")
	var hole: Vector3 = FrameCatalog.find("sapphire_star")["hole"]
	check(is_equal_approx(frame.size.x * hole.z * 2.0, 100.0 * 1.08), "its opening fits around the badge")
	var opening := frame.position + Vector2(hole.x, hole.y) * frame.size
	check(opening.is_equal_approx(Vector2(50, 50)), "centred on the badge")
	holder.hide()
	await wait_frames(1)
	check(not frame.is_animating(), "stops when hidden")
	holder.show()
	AnimatedFrame.animate = false
	frame.frame_id = "ruby_crown"
	await wait_frames(1)
	check(not frame.is_animating(), "still for reduced motion")
	AnimatedFrame.animate = true
	holder.queue_free()
	await wait_frames(1)


func test_only_the_premium_frames_shimmer_each_their_own_way() -> void:
	var premium := ["golden_champion", "ruby_crown", "sapphire_star"]
	check_eq(AnimatedFrame.SHIMMERS.keys().size(), premium.size(), "the last four frames shimmer")
	for id: String in premium:
		check(AnimatedFrame.SHIMMERS.has(id), "%s shimmers" % id)
	for id: String in ["neon_glow", "galaxy", "nature_emerald", "golden_royal", "mystic_magic", "bronze_warrior"]:
		check(not AnimatedFrame.SHIMMERS.has(id), "%s does not" % id)
	var looks := {}
	for id: String in AnimatedFrame.SHIMMERS:
		looks[str(AnimatedFrame.SHIMMERS[id])] = true
	check_eq(looks.size(), premium.size(), "each premium frame's shimmer is different")
	var styles := {}
	for id: String in premium:
		styles[AnimatedFrame.SHIMMER_STYLES[id][0]] = true
	check_eq(styles.size(), premium.size(), "and each moves its own way")


func test_only_the_finest_plates_shimmer() -> void:
	check_eq(NamePlate.SHIMMERS.keys(), ["obsidian_plate", "diamond_plate", "royal_plate"], "the two legendary plates and the Shop's royal one shimmer")
	check(NamePlate.SHIMMERS["obsidian_plate"][3] != NamePlate.SHIMMERS["diamond_plate"][3], "each its own way")
	var holder := Control.new()
	holder.size = Vector2(300, 80)
	tree.root.add_child(holder)
	var plate := NamePlate.new()
	plate.plate_id = "gold_plate"
	holder.add_child(plate)
	check(plate.get_node_or_null("PlateShimmer") == null, "a gold plate has no shimmer")
	plate.plate_id = "royal_plate"
	await wait_frames(2)
	check(NamePlate.bare_texture("royal_plate").get_size() == NamePlate.bare_texture("gold_plate").get_size(), "the royal plate is the same size as the others")
	plate.plate_id = "diamond_plate"
	await wait_frames(2)
	var shimmer := plate.get_node_or_null("PlateShimmer") as PlateShimmer
	check(shimmer != null and shimmer.is_shimmering(), "a diamond plate shimmers while shown")
	plate.plate_id = "silver_plate"
	await wait_frames(1)
	check(not shimmer.is_shimmering(), "and stops when it becomes another plate")
	AnimatedFrame.animate = false
	plate.plate_id = "obsidian_plate"
	await wait_frames(1)
	check(not shimmer.is_shimmering(), "still for reduced motion")
	AnimatedFrame.animate = true
	holder.queue_free()
	await wait_frames(1)


func test_crest_frames_are_earned_at_levels_100_200_350() -> void:
	for id: String in ["royal_gold", "laurel", "fire_ring"]:
		check_eq(FrameCatalog.find(id)["id"], FrameCatalog.NONE, "the old %s frame is gone" % id)
	FrameCatalog.unlock_all = false
	var path := temp_save_path("crest_frames")
	var tracker := AchievementTracker.new(path)
	tracker.record_level_cleared(0, 1, false, false, -1, 400)
	check(not FrameCatalog.is_unlocked("nature_emerald", tracker, 400), "levels no longer earn crest frames")
	check(FrameCatalog.is_unlocked("golden_royal", tracker, 0, PackedStringArray(["golden_royal"])), "found in a Vault chest: it opens")
	check(not FrameCatalog.is_unlocked("mystic_magic", tracker, 0, PackedStringArray(["golden_royal"])), "only the one found")
	check_eq(FrameCatalog.unlock_hint("mystic_magic"), "Find in a Vault chest", "a locked one says where to find it")
	check(AchievementTracker.DEFINITIONS.all(func(d: Dictionary) -> bool: return not String(d.get("frame", "")) in ["nature_emerald", "golden_royal", "mystic_magic", "bronze_warrior", "golden_champion"]), "no achievement gives a crest frame")
	# The Vault: a crest CREST_CHANCE of the time, one not found yet.
	check_eq(VaultTrack.pick(PackedStringArray(), 0.0)["kind"], VaultTrack.KIND_FRAME, "the lowest rolls: a crest frame")
	check(VaultTrack.pick(PackedStringArray(), VaultTrack.CREST_CHANCE + 0.001)["kind"] != VaultTrack.KIND_FRAME, "above the chance: a usual prize")
	var crests := 0
	for index: int in 2000:
		if VaultTrack.pick(PackedStringArray(), index / 2000.0)["kind"] == VaultTrack.KIND_FRAME:
			crests += 1
	check_eq(crests, 100, "5% of chests")
	var owned := PackedStringArray(["nature_emerald", "golden_royal", "mystic_magic", "bronze_warrior"])
	check_eq(VaultTrack.pick(owned, 0.0)["id"], "golden_champion", "a crest not found yet")
	owned.append("golden_champion")
	check(VaultTrack.pick(owned, 0.0)["kind"] != VaultTrack.KIND_FRAME, "no repeats once all five are found")
	FrameCatalog.unlock_all = false
	remove_file(path)


func test_country_list() -> void:
	check(CountryCatalog.exists("ps") and CountryCatalog.name_of("ps") == "Palestine", "Palestine is listed")
	check(not CountryCatalog.exists("il"), "Israel is not listed")
	check(CountryCatalog.flag("ps") != null, "with its flag")


func test_chain_skins_dress_every_theme_and_are_saved() -> void:
	for theme: Dictionary in ArrowTheme.THEMES:
		check(ChainSkin.dress(theme, "") == theme, "no skin: %s keeps its own chains" % theme["name"])
		var dressed := ChainSkin.dress(theme, "rope")
		check_eq(ChainSkin.style_of(ArrowTheme.chain_of(dressed)), ChainSkin.ROPE, "Rope chains on %s" % theme["name"])
		check_eq(ArrowTheme.padlock_of(dressed)[0], ChainSkin.SKINS["rope"][2][0], "and the wooden lock")
		check_eq(dressed["id"], theme["id"], "the arrows stay the theme's")
	check_eq(ChainSkin.style_of(ArrowTheme.chain_of(ArrowTheme.THEMES[0])), ChainSkin.METAL, "a theme's own chain is plain metal")
	for entry: Dictionary in VaultTrack.PRIZES:
		if entry["kind"] == VaultTrack.KIND_SKIN:
			check(ChainSkin.exists(entry["id"]), "the Vault's %s skin is built" % entry["name"])
	var path := temp_save_path("chain_skin_profile")
	var profile := ProfileStore.new(path)
	profile.set_chain_skin("crystal")
	profile.set_chain_skin("nonsense")
	var reloaded := ProfileStore.new(path)
	reloaded.load_profile()
	check_eq(reloaded.chain_skin_id, "crystal", "the chosen skin is saved; unknown ids are ignored")
	remove_file(path)


func test_name_plates_are_vault_prizes_and_are_saved() -> void:
	for id: String in NamePlate.PLATES:
		if NamePlate.is_shop(id):
			check(VaultTrack.prize(id).is_empty(), "%s comes from the Shop, never a chest" % id)
			continue
		check_eq(VaultTrack.prize(id).get("kind", ""), VaultTrack.KIND_PLATE, "%s is a Vault prize" % id)
	for entry: Dictionary in VaultTrack.PRIZES:
		if entry["kind"] == VaultTrack.KIND_PLATE:
			check(NamePlate.exists(entry["id"]), "the Vault's %s is built" % entry["name"])
	var path := temp_save_path("plate_profile")
	var profile := ProfileStore.new(path)
	profile.set_plate("emerald_plate")
	profile.set_plate("nonsense")
	var reloaded := ProfileStore.new(path)
	reloaded.load_profile()
	check_eq(reloaded.plate_id, "emerald_plate", "the chosen plate is saved; unknown ids are ignored")
	remove_file(path)


func test_lock_breaks_are_vault_prizes_and_are_saved() -> void:
	for id: String in LockBreak.STYLES:
		check_eq(VaultTrack.prize(id).get("kind", ""), VaultTrack.KIND_BREAK, "%s is a Vault prize" % id)
		check(LockBreak.duration_of(id) > 0.0, "%s takes some time" % id)
	var path := temp_save_path("lock_break_profile")
	var profile := ProfileStore.new(path)
	profile.set_lock_break("firework")
	profile.set_lock_break("nonsense")
	var reloaded := ProfileStore.new(path)
	reloaded.load_profile()
	check_eq(reloaded.lock_break_id, "firework", "the chosen effect is saved; unknown ids are ignored")
	remove_file(path)


func test_premium_chains_come_with_themes_or_the_shop() -> void:
	check_eq(ChainSkin.style_of(ArrowTheme.chain_of(ArrowTheme.find("ember_forge"))), ChainSkin.INFERNO, "Ember Forge comes with Inferno Energy")
	check_eq(ChainSkin.style_of(ArrowTheme.chain_of(ArrowTheme.find("onyx"))), ChainSkin.ECLIPSE, "Black comes with Total Eclipse")
	for id: String in ChainSkin.SHOP_ITEMS:
		var dressed := ChainSkin.dress(ArrowTheme.THEMES[0], id)
		check(ChainSkin.is_premium(ArrowTheme.chain_of(dressed)), "%s is premium" % id)
		check(ShopStore.PRODUCTS.has(ChainSkin.SHOP_ITEMS[id]), "%s is sold in the Shop" % id)
		check_eq(ChainSkin.of_shop_item(ChainSkin.SHOP_ITEMS[id]), id, "the item gives the skin")
	for style: String in PremiumChain.LINKS:
		check(PremiumChain.sheet(style).get_image().has_mipmaps(), "%s pictures shrink smoothly" % style)
		check(PremiumChain.lock_seconds(style) > 0.5, "%s has its own lock break" % style)
	# A Vault skin still replaces a theme's premium chain.
	var roped := ChainSkin.dress(ArrowTheme.find("onyx"), "rope")
	check(not ChainSkin.is_premium(ArrowTheme.chain_of(roped)), "Rope can be worn on Black")


func test_premium_chains_remember_their_own_lock_choice() -> void:
	var path := temp_save_path("premium_lock_profile")
	var profile := ProfileStore.new(path)
	profile.set_lock_break("firework")
	profile.premium_worn = true
	check_eq(profile.lock_choice(), "", "a premium skin starts with its own break")
	profile.set_lock_break("smoke_puff")
	var reloaded := ProfileStore.new(path)
	reloaded.load_profile()
	check_eq(reloaded.lock_choice(), "firework", "ordinary chains keep their choice")
	reloaded.premium_worn = true
	check_eq(reloaded.lock_choice(), "smoke_puff", "premium chains remember theirs")
	remove_file(path)


func test_country_is_kept_on_the_leaderboard_until_the_results() -> void:
	var path := temp_save_path("profile_country_lock")
	var store := ProfileStore.new(path)
	store.load_profile()
	var now := [LeaderboardWeek.FIRST_MONDAY + 100 * LeaderboardWeek.SECONDS + 3600]
	var joined := [false]
	store.clock = func() -> int: return now[0]
	store.on_leaderboard = func() -> bool: return joined[0]
	store.set_country("pk")
	store.set_country("ae")
	check_eq(store.country, "ae", "off the leaderboard the country changes freely")
	joined[0] = true
	store.lock_country()
	check(store.country_locked(), "joining keeps the country for the week")
	store.set_country("pk")
	check_eq(store.country, "ae", "it cannot change before the week's results")
	var again := ProfileStore.new(path)
	again.load_profile()
	again.clock = store.clock
	again.on_leaderboard = store.on_leaderboard
	check(again.country_locked(), "the lock is saved")
	now[0] += LeaderboardWeek.SECONDS
	check(not store.country_locked(), "a new week (the results are in) frees it")
	store.set_country("pk")
	check_eq(store.country, "pk", "one change after the results")
	check(store.country_locked(), "the new country is kept for that week")
	store.set_country("ae")
	check_eq(store.country, "pk", "and not changed again that week")
	remove_file(path)


## A picked photo: cut square, 256 px, compressed to at most 10% of the file,
## chosen as the avatar, sent online with its version.
func test_own_photo_as_avatar() -> void:
	ProfilePhoto.path = temp_save_path("photo").get_basename() + ".webp"
	ProfilePhoto.remove()
	check(not AvatarCatalog.exists(AvatarCatalog.PHOTO), "no photo yet")
	# A phone-sized photo: 1600 x 1200 with detail, as a JPEG.
	var image := Image.create(1600, 1200, false, Image.FORMAT_RGB8)
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for y in range(0, 1200, 8):
		for x in range(0, 1600, 8):
			image.fill_rect(Rect2i(x, y, 8, 8), Color(dice.randf(), dice.randf(), dice.randf()))
	var jpeg := image.save_jpg_to_buffer(0.92)
	var result := ProfilePhoto.save_from_bytes(jpeg)
	check(result["ok"], "the photo is saved")
	check(int(result["saved"]) <= int(result["original"]) / 10, "at most 10%% of the picked file (%d of %d bytes)" % [result["saved"], result["original"]])
	var texture := ProfilePhoto.texture()
	check(texture != null and texture.get_width() == texture.get_height() and texture.get_width() <= ProfilePhoto.SIZE, "a square, at most 256 px")
	check(AvatarCatalog.exists(AvatarCatalog.PHOTO) and AvatarCatalog.is_unlocked(AvatarCatalog.PHOTO, 1), "an avatar open at once")
	var path := temp_save_path("photo_profile")
	var store := ProfileStore.new(path)
	store.load_profile()
	store.set_avatar(AvatarCatalog.PHOTO)
	check_eq(store.avatar_id, AvatarCatalog.PHOTO, "chosen as the avatar")
	var online := FirebaseLeaderboard.profile_of({"avatar": AvatarCatalog.PHOTO, "photo": ProfilePhoto.version()})
	check(online["avatar"] == AvatarCatalog.PHOTO and int(online["photo"]) == ProfilePhoto.version() and ProfilePhoto.version() > 0, "online: the photo and its version")
	check_eq(int(FirebaseLeaderboard.profile_of({"avatar": "boy_1", "photo": 5})["photo"]), 0, "no version without the photo")
	check(int(result["saved"]) <= ProfilePhoto.MAX_BYTES, "small enough for Firestore")
	check(ProfilePhoto.save_from_bytes(PackedByteArray([1, 2, 3])).get("ok") == false, "not a picture: nothing saved")
	ProfilePhoto.remove()
	check(not AvatarCatalog.exists(AvatarCatalog.PHOTO), "removed")
	ProfilePhoto.path = ProfilePhoto.PATH
	remove_file(path)


## Other players' photos: kept on the phone by version, hidden once reported.
func test_shared_photos_cache_and_reports() -> void:
	var base := temp_save_path("photos").get_basename()
	PhotoCache.folder = base + "_dir/"
	PhotoCache.hidden_path = base + "_hidden.cfg"
	PhotoCache.client = null
	PhotoCache.forget()
	var image := Image.create(64, 64, false, Image.FORMAT_RGB8)
	image.fill(Color.ORANGE)
	DirAccess.make_dir_recursive_absolute(PhotoCache.folder)
	var file := FileAccess.open(PhotoCache.folder + PhotoCache.key("abc", 7) + ".webp", FileAccess.WRITE)
	file.store_buffer(image.save_webp_to_buffer(true, 0.8))
	file.close()
	var got: Array = []
	PhotoCache.fetch("abc", 7, func(texture: Texture2D) -> void: got.append(texture))
	check(got.size() == 1 and got[0] != null, "a kept photo shows without going online")
	PhotoCache.fetch("abc", 8, func(texture: Texture2D) -> void: got.append(texture))
	check(got.size() == 2 and got[1] == null, "a newer version offline: the badge")
	PhotoCache.report("abc")
	check(PhotoCache.is_hidden("abc"), "reported: hidden here at once")
	PhotoCache.fetch("abc", 7, func(texture: Texture2D) -> void: got.append(texture))
	check(got.size() == 3 and got[2] == null, "and not shown any more")
	var look := PlayerLook.new()
	look.dress(AvatarCatalog.PHOTO, FrameCatalog.NONE, {"id": "zzz", "photo": 3})
	check(look.is_ready_to_show(), "an unknown photo: the badge, at once")
	look.free()
	PhotoCache.forget()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PhotoCache.folder + PhotoCache.key("abc", 7) + ".webp"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PhotoCache.folder))
	remove_file(PhotoCache.hidden_path)
	PhotoCache.folder = PhotoCache.FOLDER
	PhotoCache.hidden_path = PhotoCache.HIDDEN_PATH
