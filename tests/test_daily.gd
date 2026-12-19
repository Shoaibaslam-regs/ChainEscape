extends TestSuite
## Daily challenge: dates, today's puzzle and results/streaks.


func test_date_round_trips_and_labels() -> void:
	check_eq(DailyDate.from_day_number(DailyDate.to_day_number("2026-11-24")), "2026-11-24", "round trip")
	check_eq(DailyDate.add_days("2026-11-30", 1), "2026-12-01", "month boundary")
	check_eq(DailyDate.add_days("2026-12-31", 1), "2027-01-01", "year boundary")
	check_eq(DailyDate.add_days("2028-02-28", 1), "2028-02-29", "leap day")
	check_eq(DailyDate.weekday("2026-11-24"), 2, "24 Nov 2026 is a Tuesday")
	check_eq(DailyDate.long_label("2026-11-24"), "Tuesday, 24 November", "long label")
	check_eq(DailyDate.short_label("2026-11-24"), "NOV 24", "short label")
	check(DailyDate.is_valid(DailyDate.today_key()), "today's key is valid")
	var remaining := DailyDate.seconds_until_tomorrow()
	check(remaining > 0 and remaining <= DailyDate.SECONDS_PER_DAY, "countdown in range")


func test_daily_puzzle_is_deterministic_and_solvable() -> void:
	var first := DailyChallenge.level_for("2026-11-24")
	var again := DailyChallenge.level_for("2026-11-24")
	check_eq(again.layout, first.layout, "same board for everyone on the same day")
	check(DailyChallenge.level_for("2026-11-25").layout != first.layout, "a new board the next day")
	for offset: int in 14:
		var key := DailyDate.add_days("2026-11-24", offset)
		var level := DailyChallenge.level_for(key)
		check(level != null and BoardSolver.is_solvable(level.build_board()), "%s solvable" % key)
		check_eq(level.twists.size(), DailyChallenge.WEEKDAY_TWIST_COUNTS[DailyDate.weekday(key)], "%s twist count" % key)


func test_daily_uses_only_met_twists() -> void:
	for offset: int in 7:
		var key := DailyDate.add_days("2026-11-24", offset)
		var none: Array[String] = []
		check(DailyChallenge.twists_for(key, none).is_empty(), "%s: a new player gets no twists" % key)
		var met: Array[String] = [LevelSequence.TWIST_ORDER[0], LevelSequence.TWIST_ORDER[2]]
		for twist: String in DailyChallenge.twists_for(key, met):
			check(met.has(twist), "%s: %s was met" % [key, twist])


func test_daily_puzzle_differs_from_numbered_levels() -> void:
	var sequence := LevelSequence.new(load("res://levels/level_catalog.tres"))
	var daily := DailyChallenge.level_for("2026-11-24")
	for level_number: int in range(9, 60):
		check(sequence.get_level(level_number).layout != daily.layout, "not a copy of level %d" % level_number)


func test_streaks() -> void:
	var path := temp_save_path("daily_streak")
	var store := DailyStore.new(path)
	check_eq(store.current_streak("2026-11-24"), 0, "no streak yet")
	store.record_solve("2026-11-21", 2)
	store.record_solve("2026-11-22", 0)
	store.record_solve("2026-11-23", 1)
	check_eq(store.current_streak("2026-11-24"), 3, "streak alive until today is played")
	store.record_solve("2026-11-24", 0)
	check_eq(store.current_streak("2026-11-24"), 4, "today extends it")
	check_eq(store.current_streak("2026-11-26"), 0, "a missed day breaks it")
	check_eq(store.best_streak(), 4, "best streak kept")
	store.record_solve("2026-11-26", 3)
	check_eq(store.current_streak("2026-11-26"), 1, "new streak after the gap")
	check_eq(store.best_streak(), 4, "best streak not lowered")
	remove_file(path)


func test_results_keep_fewest_wrong_taps_and_persist() -> void:
	var path := temp_save_path("daily_results")
	var store := DailyStore.new(path)
	check_eq(store.get_wrong_taps("2026-11-24"), -1, "unsolved")
	store.record_solve("2026-11-24", 3)
	store.record_solve("2026-11-24", 1)
	store.record_solve("2026-11-24", 5)
	check_eq(store.get_wrong_taps("2026-11-24"), 1, "best result kept")
	var reloaded := DailyStore.new(path)
	reloaded.load_results()
	check(reloaded.is_solved("2026-11-24") and reloaded.get_wrong_taps("2026-11-24") == 1, "saved and restored")
	check_eq(reloaded.best_streak(), 1, "best streak restored")
	var week := reloaded.week("2026-11-24")
	check_eq(week.size(), 7, "seven days")
	check(week[6]["is_today"] and week[6]["solved"] and week[6]["letter"] == "T", "today last: a solved Tuesday")
	check(not week[5]["solved"], "yesterday unsolved")
	reloaded.reset()
	check(not reloaded.is_solved("2026-11-24") and reloaded.best_streak() == 0, "reset clears results")
	remove_file(path)


func test_corrupt_daily_file_starts_fresh() -> void:
	var path := temp_save_path("daily_corrupt")
	var file := ConfigFile.new()
	file.set_value(DailyStore.SECTION, "results", {"not-a-date": 2, "2026-11-24": "x", "2026-11-23": 1})
	file.save(path)
	var store := DailyStore.new(path)
	store.load_results()
	check(store.is_solved("2026-11-23"), "valid entry kept")
	check(not store.is_solved("2026-11-24") and not store.is_solved("not-a-date"), "invalid entries dropped")
	remove_file(path)


func test_streak_freeze_keeps_a_streak_without_growing_it() -> void:
	var path := temp_save_path("daily_freeze")
	var store := DailyStore.new(path)
	# Nov 10 to 17 solved (8 days), Nov 18 missed, today is Nov 19.
	for day: int in range(10, 18):
		store.record_solve("2026-11-%02d" % day, 0)
	check_eq(store.current_streak("2026-11-19"), 0, "the missed day broke it")
	check_eq(store.freeze_day("2026-11-19"), "2026-11-18", "yesterday can be saved")
	check_eq(store.streak_before("2026-11-18"), 8, "the streak a freeze keeps")
	check_eq(store.freezes(), DailyStore.STARTING_FREEZES, "one freeze to start")
	for count: int in 4:
		store.add_freeze()
	check_eq(store.freezes(), DailyStore.MAX_FREEZES, "holds at most three")
	check(store.use_freeze("2026-11-18"), "freeze used")
	check_eq(store.freezes(), 2, "one spent")
	check_eq(store.current_streak("2026-11-19"), 8, "streak kept, not grown")
	check_eq(store.freeze_day("2026-11-19"), "", "nothing more to save")
	store.record_solve("2026-11-19", 0)
	check_eq(store.current_streak("2026-11-19"), 9, "today grows it")
	var reloaded := DailyStore.new(path)
	reloaded.load_results()
	check(reloaded.is_frozen("2026-11-18") and reloaded.freezes() == 2, "freezes saved")
	remove_file(path)


func test_freeze_needs_a_seven_day_streak_and_one_missed_day() -> void:
	var path := temp_save_path("daily_freeze_rules")
	var store := DailyStore.new(path)
	store.add_freeze()
	for day: int in range(12, 18):
		store.record_solve("2026-11-%02d" % day, 0)
	check_eq(store.freeze_day("2026-11-19"), "", "a 6-day streak is not offered one")
	store.record_solve("2026-11-11", 0)
	check_eq(store.freeze_day("2026-11-19"), "2026-11-18", "a 7-day streak is")
	check_eq(store.freeze_day("2026-11-20"), "", "two missed days cannot be saved")
	remove_file(path)


func test_calendar_week_and_treasure_day() -> void:
	var path := temp_save_path("daily_week")
	var store := DailyStore.new(path)
	# Friday 11 Dec 2026: Sunday 6 to Thursday 10 solved.
	for day: int in range(6, 11):
		store.record_solve("2026-12-%02d" % day, 0)
	var week := store.calendar_week("2026-12-11")
	check_eq(week.size(), 7, "Sunday to Saturday")
	check_eq(week[0]["key"], "2026-12-06", "starts on Sunday")
	check_eq(week[0]["letter"], "S", "Sunday letter")
	var states: Array = week.map(func(day: Dictionary) -> String: return day["state"])
	check_eq(states, ["lit", "lit", "lit", "lit", "lit", "today", "upcoming"], "lit days, today, upcoming")
	check_eq(week[5]["date"], 11, "date number")
	check_eq(store.treasure_day("2026-12-11"), 5, "day 5 of 20 before today")
	store.record_solve("2026-12-11", 0)
	check_eq(store.treasure_day("2026-12-11"), 6, "today counts once solved")
	var gap := DailyStore.new(temp_save_path("daily_week_gap"))
	gap.record_solve("2026-12-06", 0)
	gap.record_solve("2026-12-08", 0)
	check_eq(gap.calendar_week("2026-12-09")[1]["state"], "missed", "a missed day")
	remove_file(path)


func test_declining_a_freeze_and_opening_a_treasure() -> void:
	var path := temp_save_path("daily_treasure")
	var store := DailyStore.new(path)
	check_eq(store.freezes(), DailyStore.STARTING_FREEZES, "a new player starts with one freeze")
	for day: int in range(1, 10):
		store.record_solve("2026-11-%02d" % day, 0)
	check_eq(store.freeze_day("2026-11-11"), "2026-11-10", "offered")
	store.decline_freeze("2026-11-10")
	check_eq(store.freeze_day("2026-11-11"), "", "not asked again once declined")
	check_eq(store.freezes(), 1, "declining keeps the freeze")
	var run := DailyStore.new(temp_save_path("daily_treasure_run"))
	run.reset()
	for day: int in range(1, 21):
		run.record_solve("2026-11-%02d" % day, 0)
	check(run.treasure_ready("2026-11-20"), "20 days in a row opens a treasure")
	check(run.claim_treasure("2026-11-20"), "it holds a freeze")
	check_eq(run.freezes(), DailyStore.STARTING_FREEZES + 1, "one freeze added")
	check(not run.treasure_ready("2026-11-20"), "opened only once")
	check_eq(run.next_treasure_at("2026-11-20"), 40, "next one at 40")
	var reloaded := DailyStore.new(run.path)
	reloaded.load_results()
	check(not reloaded.treasure_ready("2026-11-20"), "the claim is saved")
	remove_file(path)
	remove_file(run.path)
