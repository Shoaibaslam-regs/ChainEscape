class_name PerfTour
extends Node
## Tester builds only: measures how smoothly every screen and every theme's
## board runs on the phone. Starts when user://perf_tour exists (put there
## over USB: adb shell run-as <package> touch files/perf_tour), deletes it,
## visits each screen at full speed (scrolling the long lists) and each
## theme's board (entrance, standing still, arrows leaving), then writes
## user://perf_result.txt and "PERF|..." lines to the log.

const FLAG := "user://perf_tour"
const RESULT := "user://perf_result.txt"
## No new-twist popup over this level's board.
const LEVEL := 61
const SCREEN_SECONDS := 4.0
const SETTLE_SECONDS := 1.2

var _main: Main
var _lines: PackedStringArray = []
var _deltas: PackedFloat32Array = []
var _measuring := false
var _draws := 0
## What the flag file asked for: "" everything, "boards" the boards only.
var _only := ""


static func wanted() -> bool:
	return BuildKind.is_unlocked() and FileAccess.file_exists(FLAG)


func start(main: Main) -> void:
	_main = main
	_only = FileAccess.get_file_as_string(FLAG).strip_edges()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FLAG))
	_run.call_deferred()


func _process(delta: float) -> void:
	if _measuring:
		_deltas.append(delta)
		_draws = maxi(_draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		FramePacer.wake(0.5)


func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		FramePacer.wake(0.5)
		await get_tree().process_frame


## Measures [param seconds] while [param during] (optional) runs.
func _measure(name: String, seconds: float, during: Callable = Callable()) -> void:
	await _wait(SETTLE_SECONDS)
	_deltas.clear()
	_draws = 0
	_measuring = true
	if during.is_valid():
		during.call(seconds)
	await _wait(seconds)
	_measuring = false
	var sorted := _deltas.duplicate()
	sorted.sort()
	var total := 0.0
	for d: float in _deltas:
		total += d
	var count := maxi(_deltas.size(), 1)
	var avg := count / maxf(total, 0.001)
	var p99: float = sorted[int((count - 1) * 0.99)] if not sorted.is_empty() else 0.0
	var worst: float = sorted[-1] if not sorted.is_empty() else 0.0
	var target := 1.0 / maxf(DisplayServer.screen_get_refresh_rate(), 30.0)
	var janky := 0
	for d: float in _deltas:
		if d > target * 1.8:
			janky += 1
	var line := "PERF|%s|avg %.0f fps|1%% low %.0f fps|worst %.0f ms|janky %d of %d|draws %d|mem %d MB" % [name, avg, 1.0 / maxf(p99, 0.001), worst * 1000.0, janky, _deltas.size(), _draws, int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)]
	print(line)
	_lines.append(line)


## Scrolls the screen's biggest list down and back up.
func _scroll_list(seconds: float) -> void:
	var lists := get_tree().root.find_children("*", "ScrollContainer", true, false)
	var best: ScrollContainer = null
	for node: Node in lists:
		var list := node as ScrollContainer
		if list.is_visible_in_tree() and list.get_v_scroll_bar().max_value > list.size.y + 50.0:
			if best == null or list.get_v_scroll_bar().max_value > best.get_v_scroll_bar().max_value:
				best = list
	if best == null:
		return
	var end := maxf(best.get_v_scroll_bar().max_value - best.size.y, 0.0)
	var move := best.create_tween()
	move.tween_property(best, "scroll_vertical", int(end), seconds * 0.5).set_trans(Tween.TRANS_SINE)
	move.tween_property(best, "scroll_vertical", 0, seconds * 0.5).set_trans(Tween.TRANS_SINE)


func _run() -> void:
	_lines.append("Chain Escape perf tour · %s · %d Hz · %s" % [OS.get_model_name(), roundi(DisplayServer.screen_get_refresh_rate()), Time.get_datetime_string_from_system()])
	# After the splash.
	await _wait(7.0)
	if _only == "boards":
		await _boards()
		_finish()
		return
	var screens: Array = [
		["home", _main.show_home], ["profile", _main.show_profile], ["customize", _main.show_customize],
		["achievements", _main.show_achievements], ["daily", _main.show_daily], ["shop", _main.show_shop],
		["leaderboard ranking", _main.show_leaderboard.bind(false)], ["leaderboard my tier", _main.show_leaderboard.bind(true)],
	]
	for entry: Array in screens:
		(entry[1] as Callable).call()
		await _measure(String(entry[0]) + " · still", 2.0)
		await _measure(String(entry[0]) + " · scrolling", SCREEN_SECONDS, _scroll_list)
	_main.show_home()
	_main.open_vault()
	await _measure("vault", SCREEN_SECONDS, _scroll_list)
	await _close_overlays()
	_main.show_home()
	_main.open_settings()
	await _measure("settings", SCREEN_SECONDS, _scroll_list)
	await _close_overlays()
	_main.show_home()
	_main.open_rewards()
	await _measure("rewards", SCREEN_SECONDS, _scroll_list)
	await _close_overlays()
	_main.show_home()
	await _boards()
	_finish()


## The Vault, Rewards and Settings sit over the screens: shut them.
func _close_overlays() -> void:
	if _main.is_settings_open():
		_main.get_settings_panel().close()
	for field: String in ["_rewards", "_vault_sheet"]:
		var overlay: Variant = _main.get(field)
		if overlay is CanvasItem and (overlay as CanvasItem).visible and (overlay as Object).has_method("close"):
			overlay.close()
	await _wait(0.8)


func _finish() -> void:
	_main.show_home()
	var file := FileAccess.open(RESULT, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(_lines) + "\n")
	print("PERF|done")


func _boards() -> void:
	var settings: SettingsStore = _main.get_settings()
	var chosen := settings.arrow_theme
	for theme: Dictionary in ArrowTheme.THEMES:
		settings.arrow_theme = String(theme["id"])
		var game := _main.show_test_level(LEVEL)
		if game == null:
			continue
		var name := String(theme.get("name", theme["id"]))
		if game.get_twist_popup().visible:
			game.get_twist_popup().close()
		_deltas.clear()
		_measuring = true
		await _wait(2.5)
		_measuring = false
		_lines.append("PERF|%s board · entrance|%d frames in 2.5 s" % [name, _deltas.size()])
		await _measure(name + " board · still", 3.0)
		if _only == "boards":
			# Which layer costs: the scenery, then the board itself.
			var scene := game.get_theme_scene()
			if scene != null and scene.visible:
				scene.visible = false
				await _measure(name + " board · without scenery", 2.0)
				scene.visible = true
			var view := game.get_board_view()
			view.visible = false
			await _measure(name + " board · without board", 2.0)
			view.visible = true
		await _measure(name + " board · arrows leaving", SCREEN_SECONDS, _tap_arrows.bind(game))
	settings.arrow_theme = chosen


## Taps a free arrow every 0.4 s.
func _tap_arrows(seconds: float, game: GameScreen) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and is_instance_valid(game):
		var view := game.get_board_view()
		var board := view.get_board() if view != null else null
		if board != null:
			for arrow: Arrow in board.get_arrows():
				if board.can_exit(arrow.id):
					view.tap_at(view.cell_to_local(arrow.cell))
					break
		await get_tree().create_timer(0.4).timeout
