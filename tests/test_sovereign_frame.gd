extends TestSuite
## The Sovereign Crown plays the artist's sequences: the idle loops on a
## 24 fps clock, and the 3 s legendary reveal once, then idle.


func test_sheets_match_the_pack() -> void:
	for sequence: String in SovereignFrame.SHEETS:
		var info: Dictionary = SovereignFrame.SHEETS[sequence]
		var sheets: Array = info["sheets"]
		check_eq(sheets.size(), ceili(float(info["frames"]) / info["per_sheet"]), sequence + " has every sheet")
		for file: String in sheets:
			check(ResourceLoader.exists(SovereignFrame.DIR + file), file + " exists")
	check_eq(SovereignFrame.SHEETS[SovereignFrame.REVEAL]["frames"], 72, "the reveal keeps all 72 frames")
	check_eq(SovereignFrame.reveal_ease(0.0), 0.0, "starts at the first frame")
	check(absf(SovereignFrame.reveal_ease(1.0) - 1.0) < 0.0001, "ends on the last frame")
	check(absf(SovereignFrame.reveal_ease(SovereignFrame.reveal_time_of(58) / SovereignFrame.REVEAL_SECONDS) * 71.0 - 58.0) < 0.01, "reveal_time_of finds a frame")


func test_idle_loops_and_reveal() -> void:
	var crown := SovereignFrame.new()
	crown.size = Vector2(300, 300)
	tree.root.add_child(crown)
	await wait_frames(1)
	for sequence: String in SovereignFrame.LOOPS:
		check(crown.get_frame_index(sequence) >= 0, sequence + " is playing")
	check_eq(crown.get_frame_index(SovereignFrame.REVEAL), -1, "no reveal until bought")
	# (However long loading took.)
	crown._time = 0.0
	crown._process(1.0)
	check_eq(crown.get_frame_index("02_crown_glow"), 24, "one second is 24 frames")
	crown._process(1.0)
	check_eq(crown.get_frame_index("02_crown_glow"), 0, "the 2 s crown glow loops")
	crown.play_reveal()
	check(crown.is_revealing(), "revealing")
	check_eq(crown.get_frame_index("01_golden_energy_flow"), -1, "idle loops wait for the reveal")
	crown._process(0.5)
	check_eq(crown.get_frame_index(SovereignFrame.REVEAL), 3, "eases in: only 3 frames in the first half second")
	crown._process(1.5)
	check_eq(crown.get_frame_index(SovereignFrame.REVEAL), 43, "full speed through the crown flare")
	crown._process(2.0)
	check(crown.get_frame_index(SovereignFrame.REVEAL) >= 69, "slow motion at the end: the last second holds the last frames")
	check(crown.is_revealing(), "still settling at 4 s")
	crown._process(1.1)
	check(not crown.is_revealing(), "the reveal ends after %.0f s" % SovereignFrame.REVEAL_SECONDS)
	check(crown.get_frame_index("01_golden_energy_flow") >= 0, "then the idle loops play")
	crown.animate = false
	check_eq(crown.get_frame_index("03_gemstone_shimmer"), -1, "reduced motion keeps it still")
	crown.queue_free()
