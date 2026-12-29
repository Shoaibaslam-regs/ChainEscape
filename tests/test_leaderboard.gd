extends TestSuite
## The leaderboard: weeks, what the phone remembers, the demo players, the
## cloth banners and the screen's pages.

const MONDAY := LeaderboardWeek.FIRST_MONDAY


func _player(points: int = 365) -> Callable:
	return func(_period: String) -> Dictionary:
		return {"id": "me", "me": true, "name": "Tester", "country": "pk", "avatar": "", "frame": "none", "plate": "", "points": points, "all_points": points, "level": points / 5, "streak": 2, "prizes": 1, "prizes_total": 26}


func _open(name: String, joined: bool = true, offline: bool = false) -> LeaderboardScreen:
	var store := LeaderboardStore.new(temp_save_path(name))
	store.joined = joined
	store.note_points(365, LeaderboardWeek.now())
	var profile := ProfileStore.new(temp_save_path(name + "_profile"))
	profile.load_profile()
	profile.set_country("pk")
	var source := DemoLeaderboard.new()
	source.offline = offline
	var screen := (load("res://scenes/screens/leaderboard_screen.tscn") as PackedScene).instantiate() as LeaderboardScreen
	tree.root.add_child(screen)
	screen.setup(store, source, profile, _player(), null, true)
	await wait_frames(2)
	return screen


func _shut(screen: LeaderboardScreen, name: String) -> void:
	screen.queue_free()
	await wait_frames(1)
	for path: String in [temp_save_path(name), temp_save_path(name + "_profile")]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_week_starts_on_monday_utc() -> void:
	check_eq(LeaderboardWeek.index_of(MONDAY - 1) + 1, LeaderboardWeek.index_of(MONDAY), "a new week at Monday 00:00")
	check_eq(LeaderboardWeek.seconds_left(MONDAY), LeaderboardWeek.SECONDS, "a whole week left")
	check_eq(LeaderboardWeek.left_text(MONDAY + 3600), "6d 23h left", "days and hours")
	check_eq(LeaderboardWeek.left_text(MONDAY + LeaderboardWeek.SECONDS - 600), "10m left", "minutes at the end")
	# 2026-12-19 is in week 51; 2026-12-28 begins week 53.
	check_eq(LeaderboardWeek.number(LeaderboardWeek.index_of(1797638400)), 51, "week number")


func test_weekly_points_and_results() -> void:
	var path := temp_save_path("board_store")
	var store := LeaderboardStore.new(path)
	store.join()
	store.note_points(0, MONDAY)
	store.note_points(120, MONDAY + 100)
	check_eq(store.week_points(), 120, "points this week")
	store.note_points(150, MONDAY + LeaderboardWeek.SECONDS + 5)
	check_eq(store.week_points(), 30, "a new week counts from the last known total")
	check_eq(int(store.get_results().get("points", 0)), 120, "last week's points wait as results")
	var again := LeaderboardStore.new(path)
	again.load_board()
	check(again.joined, "joined is kept")
	check_eq(again.week_points(), 30, "the week is kept")
	check_eq(int(again.get_results().get("points", 0)), 120, "the results are kept")
	again.results_seen(90)
	check(again.get_results().is_empty(), "results show once")
	check_eq(again.climbed_since_last_week(60), 30, "climbed against the week before")
	again.saw_rank("global/week", 50)
	check_eq(again.climbed("global/week", 44), 6, "climbed since last looked")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_demo_ranks_by_points() -> void:
	var demo := DemoLeaderboard.new()
	for scope: String in [LeaderboardSource.GLOBAL, LeaderboardSource.COUNTRY]:
		for period: String in [LeaderboardSource.WEEK, LeaderboardSource.ALL_TIME]:
			for points: int in [0, 5, 365, 1150, 50000]:
				var me: Dictionary = _player(points).call(period)
				var board := demo.build(scope, period, me)
				var players: Array = board["players"]
				var sorted := true
				for index: int in range(1, players.size()):
					sorted = sorted and int(players[index - 1]["points"]) >= int(players[index]["points"])
				check(sorted, "%s %s %d: in order of points" % [scope, period, points])
				check_eq(int(board["rank"]) == 0, points == 0, "no points, no place")
				if points == 50000:
					check_eq(int(board["rank"]), 1, "the most points come first")
					check(players[0].get("me", false), "the player heads the list")
				elif int(board["rank"]) > 0:
					check(int(board["next_rank"]) < int(board["rank"]), "a better place to reach")


func test_short_numbers() -> void:
	check_eq(LeaderboardSource.commas(1234567), "1,234,567", "commas")
	check_eq(LeaderboardSource.short_rank(312), "#312", "small rank")
	check_eq(LeaderboardSource.short_rank(1284), "#1.2K", "thousands")
	check_eq(LeaderboardSource.short_rank(48200), "#48K", "ten thousands")


## Pulled anywhere, the cloth comes to rest straight, and then costs nothing.
func test_cloth_comes_back_straight() -> void:
	for by: Vector2 in [Vector2(120, 0), Vector2(-120, -60), Vector2(0, -160), Vector2(0, 120)]:
		var net := ClothNet.new(Vector2(106, 228))
		net.grab(Vector2(53, 150))
		for step: int in 20:
			net.pull(Vector2(53, 150), by * (step + 1) / 20.0)
			net.advance(4)
		check(net.away() > 8.0, "the cloth follows the finger")
		net.release()
		net.advance(int(5.0 / ClothNet.STEP))
		check(net.away() < 2.5, "straight again after %s" % by)
		check(not net.awake, "asleep at rest")


func test_join_then_board() -> void:
	var screen := await _open("board_join", false)
	check_eq(screen.get_page_kind(), LeaderboardScreen.Page.JOIN, "the first time asks to join")
	(screen.find_child("JoinNameEdit", true, false) as LineEdit).text = "New Name"
	screen.get_button("JoinButton").pressed.emit()
	await wait_frames(2)
	check_eq(screen.get_page_kind(), LeaderboardScreen.Page.BOARD, "then the board")
	check_eq(screen.get_banners().size(), 3, "three banners")
	check_eq(int(screen.get_rows()[0].player["rank"]), 4, "the list starts at #4")
	# No star anywhere: players are ranked by points.
	for label: Node in screen.find_children("*", "Label", true, false):
		check(not (label as Label).text.contains("★") and not (label as Label).text.to_lower().contains("star"), "no stars: " + (label as Label).text)
	screen.choose(LeaderboardSource.COUNTRY, LeaderboardSource.ALL_TIME)
	await wait_frames(1)
	check_eq(screen.get_board()["scope"], LeaderboardSource.COUNTRY, "the country's board")
	# The list reuses its few rows down to the last place.
	screen.get_scroll().scroll_vertical = 100000
	await wait_frames(2)
	var last := 0
	for row: LeaderboardRow in screen.get_rows():
		if row.visible:
			last = maxi(last, int(row.player["rank"]))
	check_eq(last, 100, "scrolls to #100")
	# A row's card; back closes it first.
	screen.open_card(screen.get_board()["players"][0])
	check(screen.is_card_open(), "a player's card")
	var asked := [""]
	screen.shop_requested.connect(func(item: String) -> void: asked[0] = item)
	screen.get_button("SeeInShop_sovereign_crown").pressed.emit()
	check_eq(asked[0], ShopStore.SOVEREIGN_CROWN, "See in Shop")
	screen.handle_back()
	check(not screen.is_card_open(), "back closes the card")
	# Somebody's own photo: reported with a reason.
	var hidden_before := PhotoCache.hidden_path
	var client_before := PhotoCache.client
	PhotoCache.hidden_path = temp_save_path("board_hidden")
	PhotoCache.client = null
	var pictured: Dictionary = screen.get_board()["players"][1].duplicate()
	pictured["avatar"] = AvatarCatalog.PHOTO
	pictured["id"] = "pic_test"
	pictured.erase("me")
	screen.open_card(pictured)
	screen.get_button("ReportPhoto").pressed.emit()
	check(screen.get_report_reasons() != null, "Report photo asks why")
	check_eq(screen.get_report_reasons().find_children("Reason_*", "Button", true, false).size(), PhotoCache.REASONS.size(), "one button for each reason")
	screen.handle_back()
	check(screen.get_report_reasons() == null and screen.is_card_open() and not PhotoCache.is_hidden("pic_test"), "back closes the reasons only, nothing reported")
	screen.get_button("ReportPhoto").pressed.emit()
	(screen.get_report_reasons().find_child("Reason_hate", true, false) as Button).pressed.emit()
	await wait_frames(1)
	check(screen.get_report_reasons() == null and PhotoCache.is_hidden("pic_test"), "a reason reports it and hides it here")
	check(screen.get_button("ReportPhoto").disabled, "reported once")
	screen.close_card()
	remove_file(PhotoCache.hidden_path)
	PhotoCache.hidden_path = hidden_before
	PhotoCache.client = client_before
	check(PhotoCache.is_reason("spam") and not PhotoCache.is_reason("anything"), "only the listed reasons")
	var left := [false]
	screen.back_requested.connect(func() -> void: left[0] = true)
	screen.handle_back()
	check(left[0], "then leaves")
	await _shut(screen, "board_join")


func test_offline_then_again() -> void:
	var screen := await _open("board_offline", true, true)
	check_eq(screen.get_page_kind(), LeaderboardScreen.Page.OFFLINE, "no internet")
	(screen._source as DemoLeaderboard).offline = false
	screen.get_button("TryAgain").pressed.emit()
	await wait_frames(1)
	check_eq(screen.get_page_kind(), LeaderboardScreen.Page.BOARD, "TRY AGAIN brings the board")
	await _shut(screen, "board_offline")


func test_results_show_once() -> void:
	var path := temp_save_path("board_results")
	var store := LeaderboardStore.new(path)
	store.join()
	store.note_points(200, LeaderboardWeek.now() - LeaderboardWeek.SECONDS)
	store.note_points(200, LeaderboardWeek.now())
	var profile := ProfileStore.new(temp_save_path("board_results_profile"))
	profile.load_profile()
	var screen := (load("res://scenes/screens/leaderboard_screen.tscn") as PackedScene).instantiate() as LeaderboardScreen
	tree.root.add_child(screen)
	screen.setup(store, DemoLeaderboard.new(), profile, _player(200), null, true)
	await wait_frames(2)
	check_eq(screen.get_page_kind(), LeaderboardScreen.Page.RESULTS, "last week's results first")
	screen.get_button("ClimbButton").pressed.emit()
	await wait_frames(1)
	check_eq(screen.get_page_kind(), LeaderboardScreen.Page.TIER_NEWS, "then what they did to the tier")
	screen.get_button("TierGo").pressed.emit()
	await wait_frames(1)
	check_eq(screen.get_page_kind(), LeaderboardScreen.Page.BOARD, "then the new week")
	check(store.get_results().is_empty(), "results show once")
	await _shut(screen, "board_results")


## Frames and plates move on the cloth and in the list, as on Profile, and
## stay still for reduced motion.
func test_frames_and_plates_move() -> void:
	for moving: bool in [true, false]:
		AnimatedFrame.animate = moving
		var screen := await _open("board_moving")
		ClothBanner.calm = not moving
		screen.choose(LeaderboardSource.GLOBAL, LeaderboardSource.ALL_TIME)
		await wait_seconds(1.5)
		var board := screen.get_board()
		var first := screen.get_banners()[1]
		check_eq(first.is_repainting(), moving, "the cloth's picture is kept fresh")
		check(not first.find_children("*", "PlateShimmer", true, false).is_empty(), "the royal plate has its shimmer")
		for shimmer: PlateShimmer in first.find_children("*", "PlateShimmer", true, false):
			check_eq(shimmer.is_shimmering(), moving, "the plate shimmers")
		for row: LeaderboardRow in screen.get_rows():
			if row.visible and row.player["frame"] != FrameCatalog.NONE:
				var frame := (row.find_children("*", "AnimatedFrame", true, false)[0]) as AnimatedFrame
				check_eq(frame.frame_id, String(row.player["frame"]), "the row wears its frame")
				check_eq(frame.is_animating(), moving, "the row's frame moves")
		check(not board.is_empty(), "a board")
		await _shut(screen, "board_moving")
	AnimatedFrame.animate = true
	ClothBanner.calm = false


# --- Tiers ----------------------------------------------------------------------

func test_tier_rules() -> void:
	# The last place that moves up, and the last that stays, tier by tier.
	for line: Array in [[0, 70, 100], [1, 50, 70], [2, 35, 50], [3, 20, 35], [4, 10, 20], [5, 0, 15]]:
		var tier: int = line[0]
		var name := Tiers.NAMES[tier]
		if tier < Tiers.LEGEND:
			check_eq(Tiers.after(tier, line[1]), tier + 1, name + ": the last place up")
		check_eq(Tiers.after(tier, int(line[1]) + 1), tier, name + ": the first that stays")
		check_eq(Tiers.after(tier, line[2]), tier, name + ": the last that stays")
		if int(line[2]) < Tiers.GROUP:
			check_eq(Tiers.after(tier, int(line[2]) + 1), tier - 1, name + ": the first that falls")
		check_eq(Tiers.after(tier, 0), maxi(tier - 1, 0), name + ": no points, one tier down")
	for pair: Array in [[1, "1st"], [2, "2nd"], [3, "3rd"], [4, "4th"], [11, "11th"], [12, "12th"], [22, "22nd"], [101, "101st"]]:
		check_eq(Tiers.place_text(pair[0]), pair[1], "place in words")


func test_tier_moves_with_the_week() -> void:
	var path := temp_save_path("tier_store")
	var store := LeaderboardStore.new(path)
	store.referee = func(_tier: int, points: int) -> int: return 101 - points
	store.join()
	var week := LeaderboardWeek.SECONDS
	store.note_points(0, MONDAY)
	store.note_points(90, MONDAY + 5)
	store.note_points(90, MONDAY + week)
	check_eq(store.tier, Tiers.SILVER, "11th in Bronze moves up")
	check_eq([store.get_tier_news()["from"], store.get_tier_news()["to"], store.get_tier_news()["rank"]], [0, 1, 11], "and is told so")
	var again := LeaderboardStore.new(path)
	again.load_board()
	check_eq(again.tier, Tiers.SILVER, "the tier is kept")
	check_eq(again.get_tier_news(), store.get_tier_news(), "the news waits")
	store.note_points(130, MONDAY + week + 5)
	store.note_points(130, MONDAY + week * 2)
	check_eq(store.tier, Tiers.SILVER, "61st in Silver stays")
	# A week away: one tier down, with the news of it.
	store.note_points(130, MONDAY + week * 3)
	check_eq(store.tier, Tiers.BRONZE, "no points, one tier down")
	check_eq(store.get_tier_news()["rank"], 0, "for want of points")
	store.note_points(130, MONDAY + week * 4)
	check(store.get_tier_news().is_empty(), "Bronze without points is no news")
	# Long away: one down for every week, not below Bronze.
	store.tier = Tiers.LEGEND
	store.note_points(230, MONDAY + week * 4 + 5)
	store.note_points(230, MONDAY + week * 7)
	check_eq(store.tier, Tiers.AMETHYST, "first in Legend, then two weeks away")
	store.note_points(230, MONDAY + week * 60)
	check_eq(store.tier, Tiers.BRONZE, "never below Bronze")
	remove_file(path)


func test_demo_groups_of_a_hundred() -> void:
	var demo := DemoLeaderboard.new()
	var before := 0
	for tier: int in Tiers.COUNT:
		for points: int in [0, 5, 365, 9999]:
			var me: Dictionary = _player(points).call("")
			me["tier"] = tier
			var board := demo.build(LeaderboardSource.TIER, LeaderboardSource.WEEK, me)
			var players: Array = board["players"]
			check_eq(players.size(), Tiers.GROUP, "%s: 100 players" % Tiers.NAMES[tier])
			check_eq(int(board["rank"]), DemoLeaderboard.group_rank(tier, points) if points > 0 else 0, "the same place everywhere")
			var names := {}
			for index: int in players.size():
				check(index == 0 or int(players[index - 1]["points"]) >= int(players[index]["points"]), "in order of points")
				if not players[index].get("me", false):
					names[players[index]["name"]] = true
					check_eq(players[index]["tier"], tier, "all of one tier")
			check(names.size() > 95, "different people")
		# Every tier asks for more to move up.
		if tier < Tiers.LEGEND:
			var needed := DemoLeaderboard.points_at("tier/%d" % tier, Tiers.UP[tier])
			check(needed > before, "%s is harder" % Tiers.NAMES[tier])
			before = needed


func test_my_tier_page() -> void:
	var screen := await _open("board_tier")
	check(screen.get_banners()[1].get_lock() != null, "the ranking's first three have padlocks")
	screen.get_button("TabMyTier").pressed.emit()
	await wait_frames(2)
	check_eq(screen.get_board()["scope"], LeaderboardSource.TIER, "My tier")
	check_eq(screen.get_banners().size(), 3, "three banners")
	check(screen.get_banners()[1].get_lock() == null, "no padlocks in My tier")
	# Up and down the whole group: every place once, in its place.
	for step: int in 40:
		screen.get_scroll().scroll_vertical = step * 300 if step < 25 else (40 - step) * 400
		await wait_frames(1)
		var seen := {}
		for row: LeaderboardRow in screen.get_rows():
			if row.visible:
				var rank := int(row.player["rank"])
				check(not seen.has(rank), "#%d once" % rank)
				seen[rank] = row.position.y
		for rank: int in seen:
			if seen.has(rank + 1):
				var gap: float = (seen[rank + 1] - seen[rank]) / DesignKit.K
				var expected := LeaderboardScreen.ROW_STEP + (LeaderboardScreen.STRIP_STEP if rank == Tiers.UP[0] else 0.0)
				check(absf(gap - expected) < 0.5, "the line is after #%d" % Tiers.UP[0])
	check(screen.find_child("LineUp", true, false) != null, "a line where players move up")
	check(screen.find_child("LineDown", true, false) == null, "nobody falls from Bronze")
	screen.get_button("AllTiers").pressed.emit()
	check_eq(screen.get_page_kind(), LeaderboardScreen.Page.TIERS, "all tiers")
	screen.handle_back()
	await wait_frames(1)
	check_eq(screen.get_board()["scope"], LeaderboardSource.TIER, "back to My tier")
	screen.get_button("TabRanking").pressed.emit()
	await wait_frames(1)
	check_eq(screen.get_board()["scope"], LeaderboardSource.GLOBAL, "back to the ranking")
	await _shut(screen, "board_tier")


## The news shows once, for every way a week can end; a tap skips the show.
func test_tier_news() -> void:
	for news: Array in [[0, 1, 5], [3, 4, 8], [4, 5, 2], [2, 2, 41], [2, 1, 82], [2, 1, 0], [5, 5, 3]]:
		for calm: bool in [true, false]:
			var store := LeaderboardStore.new(temp_save_path("tier_news"))
			store.join()
			store.note_points(365, LeaderboardWeek.now())
			store.tell_tier_news(LeaderboardWeek.index_of(LeaderboardWeek.now()) - 1, news[0], news[1], news[2], 120)
			var profile := ProfileStore.new(temp_save_path("tier_news_profile"))
			profile.load_profile()
			var screen := (load("res://scenes/screens/leaderboard_screen.tscn") as PackedScene).instantiate() as LeaderboardScreen
			tree.root.add_child(screen)
			var me := _player()
			screen.setup(store, DemoLeaderboard.new(), profile, func(period: String) -> Dictionary:
				var player: Dictionary = me.call(period)
				player["tier"] = store.tier
				return player, null, calm)
			await wait_frames(3)
			check_eq(screen.get_page_kind(), LeaderboardScreen.Page.TIER_NEWS, "the tier's news first")
			var show := screen.get_show()
			check_eq(show.grand, int(news[1]) > int(news[0]) and int(news[1]) >= Tiers.DIAMOND, "only Diamond and Legend are a big show")
			check_eq(show.is_playing(), not calm, "reduced motion: at once")
			var at := 0.0
			while not calm and at < show.length():
				show.seek(at)
				at += 0.25
				await wait_frames(1)
			show.finish()
			check(not show.is_playing(), "nothing runs after it")
			var go := screen.get_button("TierGo")
			check(go.modulate.a > 0.99 and not go.disabled, "the button is there")
			var first := screen.find_child("Banner1", true, false) as ClothBanner
			if first != null:
				check_eq(first.get_look(), LeaderboardKit.tier_cloth(int(news[0]), 1), "the banners wear last week's tier first")
			go.pressed.emit()
			await wait_frames(1)
			if first != null and calm:
				await wait_frames(2)
				var now := screen.find_child("Banner1", true, false) as ClothBanner
				check_eq(now.get_look(), LeaderboardKit.tier_cloth(int(news[1]), 1), "then the new tier's")
			check(store.get_tier_news().is_empty(), "the news shows once")
			check_eq(screen.get_page_kind(), LeaderboardScreen.Page.BOARD, "then My tier")
			check_eq(screen.get_board()["scope"], LeaderboardSource.TIER, "then My tier's board")
			await _shut(screen, "tier_news")


## Every way up has its sound, falling back a soft one; staying is quiet
## and skipping fades it.
func test_tier_sounds() -> void:
	var feedback := Feedback.new()
	tree.root.add_child(feedback)
	for news: Array in [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [2, 2], [3, 2]]:
		feedback.last_tier = ""
		var store := LeaderboardStore.new(temp_save_path("tier_sound"))
		store.join()
		store.tell_tier_news(LeaderboardWeek.index_of(LeaderboardWeek.now()) - 1, news[0], news[1], 30, 120)
		var profile := ProfileStore.new(temp_save_path("tier_sound_profile"))
		profile.load_profile()
		var screen := (load("res://scenes/screens/leaderboard_screen.tscn") as PackedScene).instantiate() as LeaderboardScreen
		tree.root.add_child(screen)
		screen.setup(store, DemoLeaderboard.new(), profile, _player(), feedback, false)
		await wait_frames(2)
		var up: bool = news[1] > news[0]
		var down: bool = news[1] < news[0]
		check_eq(feedback.last_tier, Tiers.IDS[news[1]] if up else (Feedback.TIER_DOWN if down else ""), "its own sound")
		check_eq(feedback.is_tier_sounding(), up or down, "sounds when the tier changes")
		screen.get_show().finish()
		await tree.create_timer(0.7).timeout
		check(not feedback.is_tier_sounding(), "skipped: it fades away")
		await _shut(screen, "tier_sound")
	feedback.sound_enabled = false
	feedback.play_tier("legend")
	check(not feedback.is_tier_sounding(), "sound off: silent")
	feedback.queue_free()
	await wait_frames(1)


## Online there is no referee: the finished week waits, with its group,
## until the place in the group is read; then the tier moves and is kept.
func test_online_week_waits_for_its_place() -> void:
	var path := temp_save_path("online_settle")
	var store := LeaderboardStore.new(path)
	store.referee = Callable()
	store.join()
	var week := LeaderboardWeek.SECONDS
	store.note_points(0, MONDAY)
	store.set_group(LeaderboardWeek.index_of(MONDAY), "0-3")
	store.note_points(90, MONDAY + 5)
	check_eq(store.group_of(LeaderboardWeek.index_of(MONDAY)), "0-3", "the week's group is kept")
	store.note_points(90, MONDAY + week)
	check(store.has_pending_settle(), "the week waits for its place")
	check_eq(store.tier, Tiers.BRONZE, "the tier has not moved yet")
	var pending := store.get_pending_settle()
	check_eq([pending["earned"], pending["group"], pending["missed"]], [90, "0-3", 0], "with its points and group")
	check_eq(store.group_of(LeaderboardWeek.index_of(MONDAY + week)), "", "a new week, no group yet")
	var again := LeaderboardStore.new(path)
	again.load_board()
	check(again.has_pending_settle(), "the waiting week is saved")
	again.finish_settle(11)
	check_eq(again.tier, Tiers.SILVER, "11th in Bronze moves up")
	check_eq(again.get_tier_news()["rank"], 11, "and is told so")
	check(not again.has_pending_settle(), "nothing waits any more")
	remove_file(path)


func test_online_groups_and_profiles() -> void:
	check_eq(FirebaseLeaderboard.group_id(2, 1), "2-0", "the first to join a tier")
	check_eq(FirebaseLeaderboard.group_id(2, 100), "2-0", "the 100th still in the first group")
	check_eq(FirebaseLeaderboard.group_id(2, 101), "2-1", "the 101st starts the next")
	var profile := FirebaseLeaderboard.profile_of({"name": "A very long name that goes on and on", "country": "pk", "tier": 3, "points": 40, "secret": "x"})
	check_eq(String(profile["name"]).length(), 24, "names are cut")
	check(not profile.has("points") and not profile.has("secret"), "only who they are")
	check_eq(profile["frame"], "", "missing fields are empty")
	check_eq(FirebaseClient.from_fields(FirebaseClient.to_fields({"a": 5, "b": "x", "c": true, "d": 1.5})), {"a": 5, "b": "x", "c": true, "d": 1.5}, "values go and come back")


func test_online_board_is_put_together() -> void:
	var me := {"id": "me", "name": "Tester", "country": "pk", "tier": 1, "points": 300}
	var found: Array = []
	for index: int in 5:
		found.append({"id": "u%d" % index, "data": {"name": "P%d" % index, "points": 500 - index * 100}})
	# The player's own old score comes back too: it is left out, fresh data shown.
	found.append({"id": "my-uid", "data": {"name": "Old me", "points": 10}})
	var board := FirebaseLeaderboard.assemble(LeaderboardSource.GLOBAL, LeaderboardSource.WEEK, me, found, 40, 3, "my-uid")
	var players: Array = board["players"]
	check_eq(players.size(), 6, "five others and the player")
	check_eq(players.map(func(player: Dictionary) -> int: return player["rank"]), [1, 2, 3, 4, 5, 6], "ranked in order")
	check(players[2].get("me", false) and players[2]["name"] == "Tester", "the player at their place")
	check_eq([board["rank"], board["total"], board["percent"]], [3, 40, 8], "rank, players and percent")
	check_eq([board["next_rank"], board["next_points"]], [2, 101], "the next place and what it takes")
	var none := FirebaseLeaderboard.assemble(LeaderboardSource.GLOBAL, LeaderboardSource.WEEK, {"points": 0}, found, 40, 0, "my-uid")
	check(not (none["players"] as Array).any(func(player: Dictionary) -> bool: return player.get("me", false)), "no points, no row of their own")
