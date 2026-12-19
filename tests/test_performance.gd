extends TestSuite
## Battery, memory and leaks: the savings that are easy to lose by accident.


func test_the_pacer_rests_when_nothing_happens() -> void:
	var pacer := FramePacer.new()
	tree.root.add_child(pacer)
	pacer._paces = true
	check(not FramePacer.is_awake(), "rests until something happens")
	pacer._pace()
	check_eq(Engine.max_fps, FramePacer.IDLE_FPS, "draws slowly at rest")
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	pacer._input(touch)
	check(FramePacer.is_awake(), "a touch wakes it")
	check_eq(Engine.max_fps, 0, "at the phone's full speed")
	pacer.queue_free()
	await wait_frames(2)
	check_eq(Engine.max_fps, 0, "and leaves the speed as it was")


func test_boards_leave_nothing_behind() -> void:
	var before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	for turn: int in 3:
		var view := BoardView.new()
		view.size = Vector2(400, 400)
		tree.root.add_child(view)
		var board := BoardState.new(Vector2i(3, 3))
		board.add_arrow(Vector2i(1, 1), Arrow.Direction.UP)
		view.set_board(board)
		await wait_frames(2)
		view.queue_free()
		await wait_frames(2)
	check_eq(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), before, "no lost nodes")


func test_chest_frames_load_only_for_an_opening() -> void:
	VaultChest.free_lids()
	check(VaultChest._lids.size() <= 2, "only the closed and open chest stay")
	VaultChest.load_lids()
	for angle: float in [VaultChest.LID_CLOSED, VaultChest.LID_OPEN, lerpf(VaultChest.LID_CLOSED, VaultChest.LID_OPEN, 0.5)]:
		check(VaultChest.lid_frame(angle) != null, "the lid has a picture at every angle")
	VaultChest.free_lids()
	check(VaultChest._lids.size() <= 2, "let go again afterwards")


func test_moving_scenes_are_drawn_on_their_own() -> void:
	for id: String in ThemeScreen.MOTION:
		var scene := ThemeScene.new()
		tree.root.add_child(scene)
		scene.size = Vector2(720, 1600)
		scene.show_theme(id)
		check(scene.material != null and scene._window.size.x <= 540, "%s works out its movement at half size" % id)
		check(scene.is_moving(), "%s moves" % id)
		scene.show_theme("moonlit")
		check(scene.material == null and not scene.is_moving(), "a still scene is just its picture")
		scene.queue_free()
		await wait_frames(1)
