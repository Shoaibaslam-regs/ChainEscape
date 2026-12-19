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
