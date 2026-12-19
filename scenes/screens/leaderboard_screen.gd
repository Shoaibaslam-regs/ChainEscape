class_name LeaderboardScreen
extends Control
## The leaderboard (Figma "LEADERBOARD · HANGING BANNERS · GAME THEME"):
## players ranked by points, this week or all time, in the world or in the
## player's country. The first three hang from a gold bar on cloth banners
## (ClothBanner) that wave when touched.
##
## Pages: JOIN (name and country, the first time), BOARD, RESULTS (the week
## that just finished) and OFFLINE; a player's card opens over them. Each is
## built afresh from what LeaderboardSource answers. Sizes are design pixels
## (390 wide); the list takes whatever height the phone has left.

signal back_requested
signal play_requested
## "See in Shop" on a player's card.
signal shop_requested(item: String)

enum Page { NONE, JOIN, BOARD, RESULTS, OFFLINE }

const K := DesignKit.K
const W := DesignKit.WIDTH
## Shorter screens shrink the page instead.
const LEAST_HEIGHT := 640.0
const STAGE_HEIGHT := 262.0
const YOU_HEIGHT := 104.0
const ROW_STEP := 57.0
## Bars go on past the page to the edges of wide screens.
const SPILL := 600.0
const CARD_HEIGHT := 520.0
## A touched banner waves a moment before its player's card covers it.
const CARD_WAIT := 0.4
const TAP_SLOP := 10
const SHOP_ITEMS: Dictionary[String, String] = {
	FrameCatalog.SOVEREIGN: ShopStore.SOVEREIGN_CROWN,
	"royal_plate": ShopStore.ROYAL_PLATE,
}

var _store: LeaderboardStore
var _source: LeaderboardSource
var _profile: ProfileStore
## (period) -> the player as a Dictionary, with their points there.
var _me: Callable
var _feedback: Feedback
var _calm := false

var _page := Control.new()
var _page_kind := Page.NONE
var _height := 844.0
var _scope := LeaderboardSource.GLOBAL
var _period := LeaderboardSource.WEEK
var _board: Dictionary = {}
var _loading := false
var _banners: Array[ClothBanner] = []
var _left: Label
var _clock := Timer.new()
var _scroll: ScrollContainer
var _list: Control
var _rows: Array[LeaderboardRow] = []
var _scroll_at_press := 0
var _card: Control
var _picker: CountryPicker
var _name_edit: LineEdit
var _result_rank := 0
var _result_country: Label
var _waiting_card: SceneTreeTimer


func _ready() -> void:
	add_child(LeaderboardKit.backdrop())
	_page.name = "Page"
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	resized.connect(_fit)
	_clock.wait_time = 20.0
	_clock.timeout.connect(_show_time_left)
	add_child(_clock)
	_clock.start()


func _exit_tree() -> void:
	PlayerLook.let_go()


func setup(store: LeaderboardStore, source: LeaderboardSource, profile: ProfileStore, me: Callable, feedback: Feedback = null, reduced_motion: bool = false) -> void:
	if not is_node_ready():
		await ready
	_store = store
	_source = source
	_profile = profile
	_me = me
	_feedback = feedback
	_calm = reduced_motion
	ClothBanner.calm = reduced_motion
	_source.loaded.connect(_on_loaded)
	_source.failed.connect(_on_failed)
	_measure()
	if not _store.joined:
		_show_join()
	elif not _store.get_results().is_empty():
		_show_results()
	else:
		_ask()


func handle_back() -> bool:
	if _picker != null and _picker.visible:
		_picker.close()
	elif _name_edit != null and _name_edit.has_focus():
		_name_edit.release_focus()
	elif _card != null:
		close_card()
	elif _page_kind == Page.BOARD and _period == LeaderboardSource.LAST_WEEK:
		choose(_scope, LeaderboardSource.WEEK)
	else:
		back_requested.emit()
	return true


# --- For Main and the tests -----------------------------------------------------

func get_page_kind() -> Page:
	return _page_kind


func get_board() -> Dictionary:
	return _board


func get_banners() -> Array[ClothBanner]:
	return _banners


func get_rows() -> Array[LeaderboardRow]:
	return _rows


func get_scroll() -> ScrollContainer:
	return _scroll


func get_page() -> Control:
	return _page


func is_card_open() -> bool:
	return _card != null


func get_card() -> Control:
	return _card


func get_button(node_name: String) -> Button:
	return find_child(node_name, true, false) as Button


func get_country_picker() -> CountryPicker:
	return _picker


# --- Pages ------------------------------------------------------------------------

func _measure() -> float:
	var fit := DesignKit.fit_of(size.x)
	if size.y > 0.0:
		fit = minf(fit, size.y / DesignKit.px(LEAST_HEIGHT))
	_page.scale = Vector2.ONE * fit
	_height = size.y / (K * fit) if size.y > 0.0 else 844.0
	_page.size = Vector2(DesignKit.px(W), size.y / fit)
	_page.position = Vector2((size.x - DesignKit.px(W) * fit) * 0.5, 0.0)
	return fit


## The screen changed its size: the page is laid out again.
func _fit() -> void:
	if _store == null or (_name_edit != null and _name_edit.has_focus()):
		return
	var was := [_height, _page.scale.x]
	_measure()
	if was == [_height, _page.scale.x]:
		return
	match _page_kind:
		Page.JOIN:
			_show_join()
		Page.BOARD:
			_show_board()
		Page.RESULTS:
			_show_results()
		Page.OFFLINE:
			_show_offline()


func _clear(kind: Page) -> void:
	_page_kind = kind
	_drop_card()
	for node: Node in _page.get_children():
		_page.remove_child(node)
		node.queue_free()
	_banners.clear()
	_rows.clear()
	_left = null
	_scroll = null
	_name_edit = null
	_result_country = null


func _top() -> float:
	return DesignKit.top_of(_height)


func _header(title: String, note: String = "") -> void:
	var y := _top()
	var back := DesignKit.back_button("LeaderboardBack")
	back.pressed.connect(func() -> void:
		_click()
		handle_back())
	DesignKit.place(back, 16, y, 46, 46, _page)
	if note.is_empty():
		LeaderboardKit.text(title, 800, 23, LeaderboardKit.INK, 74, y, 196, 46, _page, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		LeaderboardKit.text(title, 800, 22, LeaderboardKit.INK, 74, y - 1, 196, 30, _page, HORIZONTAL_ALIGNMENT_LEFT)
		LeaderboardKit.text(note, 700, 11, LeaderboardKit.SOFT, 74, y + 28, 196, 16, _page, HORIZONTAL_ALIGNMENT_LEFT)


func _hang(banner: ClothBanner, x: float, y: float, parent: Control, delay: float = 0.0) -> void:
	DesignKit.place(banner, x, y, banner.custom_minimum_size.x / K, banner.custom_minimum_size.y / K, parent)
	_banners.append(banner)
	# A breath of wind as the page opens.
	if _calm:
		return
	get_tree().create_timer(0.15 + delay).timeout.connect(func() -> void:
		if is_instance_valid(banner) and banner.is_inside_tree():
			banner.gust(1.0 if _banners.find(banner) % 2 == 0 else -1.0, 0.6))


func _click() -> void:
	if _feedback != null:
		_feedback.play(Feedback.Sound.BUTTON)


func _on_press(button: BaseButton, action: Callable) -> void:
	button.pressed.connect(func() -> void:
		_click()
		action.call())


# --- The board ------------------------------------------------------------------------

func choose(scope: String, period: String) -> void:
	if scope == LeaderboardSource.COUNTRY and _profile.country.is_empty():
		# No country yet: choosing one opens its board.
		_pick_country()
		return
	_scope = scope
	_period = period
	_ask()


## Asks the source for the chosen board; it answers at once or a little later.
func _ask() -> void:
	_loading = true
	_source.request(_scope, _period, _me.call(_period))
	if _loading and _page_kind != Page.BOARD:
		_board = {}
		_show_board()


func _on_loaded(board: Dictionary) -> void:
	if _page_kind == Page.RESULTS:
		_fill_results(board)
		return
	if board["scope"] != _scope or board["period"] != _period:
		return
	_loading = false
	_board = board
	_show_board()


func _on_failed() -> void:
	_loading = false
	_show_offline()


func _show_board() -> void:
	_clear(Page.BOARD)
	var demo: bool = _board.get("demo", false)
	_header("Leaderboard", "Demo players" if demo else "")
	var y := _top()
	LeaderboardKit.pill(LeaderboardKit.CHIP, Color.TRANSPARENT, 268, y + 8, 106, 30, _page)
	_left = LeaderboardKit.text("", 800, 12, LeaderboardKit.GOLD_TEXT, 270, y + 8, 102, 30, _page)
	_show_time_left()
	y += 56.0
	_tabs("Where", [[LeaderboardSource.GLOBAL, "Global"], [LeaderboardSource.COUNTRY, "Country"]], _scope, 16, y, 214, func(id: String) -> void: choose(id, _period))
	_tabs("When", [[LeaderboardSource.WEEK, "Week"], [LeaderboardSource.ALL_TIME, "All time"]], _period, 238, y, 136, func(id: String) -> void: choose(_scope, id))
	y += 50.0
	var stage := LeaderboardKit.gradient(DesignKit.pick([LeaderboardKit.STAGE[0][0], LeaderboardKit.STAGE[1][0]]), DesignKit.pick([LeaderboardKit.STAGE[0][1], LeaderboardKit.STAGE[1][1]]), DesignKit.pick(LeaderboardKit.STAGE_EDGE), 28.0, 1.2)
	stage.name = "Stage"
	DesignKit.place(stage, 12, y, 366, STAGE_HEIGHT, _page)
	LeaderboardKit.halo(63, 10, 240, 240, stage)
	LeaderboardKit.rod(20, 9, 326, stage, true)
	if _board.is_empty():
		LeaderboardKit.text("Loading…", 700, 15, LeaderboardKit.SOFT, 0, 0, 366, STAGE_HEIGHT, stage)
		return
	var players: Array = _board["players"]
	# Second, first, third: each [place, cloth, size, x].
	var spots: Array[Array] = [
		[2, "silver", Vector2(96, 210), 17.0],
		[1, "gold", Vector2(106, 228), 130.0],
		[3, "bronze", Vector2(96, 200), 253.0],
	]
	for index: int in spots.size():
		var spot := spots[index]
		if players.size() < int(spot[0]):
			continue
		var player: Dictionary = players[int(spot[0]) - 1]
		var banner := LeaderboardKit.player_banner(player, spot[1], spot[2], int(spot[0]))
		banner.name = "Banner%d" % int(spot[0])
		_hang(banner, spot[3], 26.0, stage, index * 0.09)
		banner.tapped.connect(_open_card_soon.bind(player))
	_build_list(y + STAGE_HEIGHT + 8.0, players)
	_you_bar(int(_board["rank"]), _store.climbed(LeaderboardSource.key(_scope, _period), int(_board["rank"])))
	if int(_board["rank"]) > 0 and _period != LeaderboardSource.LAST_WEEK:
		_store.saw_rank(LeaderboardSource.key(_scope, _period), int(_board["rank"]))


func _show_time_left() -> void:
	if _left == null:
		return
	if _period == LeaderboardSource.LAST_WEEK:
		_left.text = "Last week"
	elif _period == LeaderboardSource.ALL_TIME:
		_left.text = "All time"
	else:
		_left.text = LeaderboardWeek.left_text(LeaderboardWeek.now())


func _tabs(node_name: String, choices: Array, chosen: String, x: float, y: float, w: float, on_choose: Callable) -> void:
	var bar := LeaderboardKit.pill(LeaderboardKit.CARD, LeaderboardKit.LINE, x, y, w, 40, _page)
	bar.name = node_name
	var each := (w - 6.0) / choices.size()
	for index: int in choices.size():
		var id: String = choices[index][0]
		var active := id == chosen
		var tab := DesignKit.button(node_name + "_" + id)
		DesignKit.place(tab, 3 + each * index, 3, each, 34, bar)
		if active:
			DesignKit.place(LeaderboardKit.gradient(LeaderboardKit.GOLD_TOP, LeaderboardKit.GOLD_LOW, Color.TRANSPARENT, 17.0), 0, 0, each, 34, tab)
		LeaderboardKit.text(String(choices[index][1]), 800 if active else 700, 13, LeaderboardKit.GOLD_INK if active else LeaderboardKit.SOFT, 0, 0, each, 34, tab)
		if not active:
			_on_press(tab, on_choose.bind(id))


func _build_list(y: float, players: Array) -> void:
	_scroll = ScrollContainer.new()
	_scroll.name = "List"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 14
	DesignKit.place(_scroll, 14, y, 362, _height - YOU_HEIGHT - y, _page)
	_list = Control.new()
	_list.mouse_filter = Control.MOUSE_FILTER_PASS
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var count := maxi(players.size() - 3, 0)
	_list.custom_minimum_size.y = DesignKit.px(count * ROW_STEP + 30.0)
	_scroll.add_child(_list)
	LeaderboardKit.text("Top %d of %s players" % [players.size(), LeaderboardSource.commas(int(_board["total"]))], 700, 11, LeaderboardKit.SOFT, 0, count * ROW_STEP, 362, 24, _list)
	for index: int in mini(ceili((_height - YOU_HEIGHT - y) / ROW_STEP) + 1, count):
		var row := LeaderboardRow.new()
		row.set_meta("at", -1)
		row.button_down.connect(func() -> void: _scroll_at_press = _scroll.scroll_vertical)
		row.pressed.connect(func() -> void:
			if absi(_scroll.scroll_vertical - _scroll_at_press) <= TAP_SLOP:
				_click()
				open_card(row.player))
		_rows.append(row)
		_list.add_child(row)
	_scroll.get_v_scroll_bar().value_changed.connect(_place_rows.unbind(1))
	_place_rows()


## Puts a row at every place on screen; one scrolled away takes the place
## coming in on the other side.
func _place_rows() -> void:
	if _rows.is_empty():
		return
	var players: Array = _board["players"]
	var first := maxi(int(_scroll.scroll_vertical / DesignKit.px(ROW_STEP)), 0)
	for at: int in range(first, first + _rows.size()):
		var row := _rows[at % _rows.size()]
		row.visible = at + 3 < players.size()
		if row.visible and int(row.get_meta("at")) != at:
			row.set_meta("at", at)
			row.position = Vector2(0.0, DesignKit.px(at * ROW_STEP))
			row.show_player(players[at + 3])


## The player's own place, always in sight at the bottom.
func _you_bar(rank: int, climbed: int, note: String = "") -> void:
	var me: Dictionary = _me.call(_period)
	var shades: Array = LeaderboardKit.YOU[0 if Palette.is_light else 1]
	var bar := DesignKit.button("YouBar")
	DesignKit.place(bar, 0, _height - YOU_HEIGHT, W, YOU_HEIGHT, _page)
	var back := LeaderboardKit.gradient(shades[0], shades[1], Color.TRANSPARENT, 0.0)
	DesignKit.place(back, -SPILL, 0, W + SPILL * 2.0, YOU_HEIGHT, bar)
	LeaderboardKit.rod(-SPILL, 0, W + SPILL * 2.0, bar).size.y = DesignKit.px(2.5)
	DesignKit.place(LeaderboardKit.gradient(LeaderboardKit.GOLD_TOP, LeaderboardKit.GOLD_LOW, Color.TRANSPARENT, 17.0), 14, 18, 72, 34, bar)
	LeaderboardKit.fitted("#" + LeaderboardSource.commas(rank) if rank > 0 else "–", 900, 17, 10, LeaderboardKit.GOLD_INK, 18, 18, 64, 34, bar)
	var look := PlayerLook.new()
	DesignKit.place(look, 92, 6, 58, 58, bar)
	look.dress(String(me["avatar"]), String(me["frame"]))
	LeaderboardKit.country(String(me["country"]), 12, LeaderboardKit.SOFT, 157, 13, 126, bar, false, "Top %d%%" % int(_board["percent"]) if rank > 0 and note.is_empty() else "")
	if NamePlate.exists(String(me["plate"])):
		LeaderboardKit.name_plate(me, 155, 33, 116, 25, bar, LeaderboardKit.INK)
	else:
		LeaderboardKit.name_plate(me, 157, 33, 124, 25, bar, LeaderboardKit.INK, false)
	LeaderboardKit.fitted(LeaderboardKit.points_text(int(me["points"])), 800, 17, 11, LeaderboardKit.INK, 284, 12, 92, 26, bar, HORIZONTAL_ALIGNMENT_RIGHT)
	if climbed != 0:
		LeaderboardKit.text("%s %s" % ["▲" if climbed > 0 else "▼", LeaderboardSource.commas(absi(climbed))], 700, 12, LeaderboardKit.UP if climbed > 0 else LeaderboardKit.DOWN, 284, 37, 92, 18, bar, HORIZONTAL_ALIGNMENT_RIGHT)
	var words := note
	if words.is_empty():
		var needed := int(_board["next_points"])
		if rank == 1:
			words = "You are first. Hold your place!"
		elif rank == 0:
			words = "Clear a level to get your place here"
		else:
			words = "%s more points to reach #%s" % [LeaderboardSource.commas(needed), LeaderboardSource.commas(int(_board["next_rank"]))]
		var share := 1.0 if rank == 1 else clampf(float(me["points"]) / maxf(float(me["points"]) + needed, 1.0), 0.0, 1.0)
		LeaderboardKit.pill(LeaderboardKit.YOU_TRACK, Color.TRANSPARENT, 16, 70, 358, 7, bar)
		if share > 0.0:
			DesignKit.place(LeaderboardKit.gradient(Color("FFE08A"), Color("E09A2C"), Color.TRANSPARENT, 4.0), 16, 70, maxf(358 * share, 7), 7, bar)
	LeaderboardKit.fitted(words, 700, 12, 9, LeaderboardKit.SOFT, 16, 80, 358, 18, bar)
	if note.is_empty():
		LeaderboardKit.press_feel(bar, back)
		me["rank"] = rank
		_on_press(bar, open_card.bind(me))


# --- A player's card ---------------------------------------------------------------------

func _open_card_soon(player: Dictionary) -> void:
	if _calm:
		open_card(player)
		return
	var wait := get_tree().create_timer(CARD_WAIT)
	_waiting_card = wait
	wait.timeout.connect(func() -> void:
		# Not if the page changed, or another banner was touched since.
		if _waiting_card == wait and _page_kind == Page.BOARD and _card == null:
			open_card(player))


func open_card(player: Dictionary) -> void:
	_drop_card()
	FramePacer.wake(1.0)
	_card = Control.new()
	_card.name = "PlayerCard"
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.size = _page.size
	var shade := ColorRect.new()
	shade.color = DesignKit.pick(LeaderboardKit.DIM)
	# Past the page's edges on wide screens.
	shade.position = Vector2(-2000, -200)
	shade.size = _page.size + Vector2(4000, 400)
	shade.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and not (event as InputEventMouseButton).pressed:
			close_card())
	_card.add_child(shade)
	_page.add_child(_card)
	var sheet_y := _height - CARD_HEIGHT
	var shades: Array = LeaderboardKit.SHEET[0 if Palette.is_light else 1]
	var sheet := LeaderboardKit.gradient(shades[0], shades[1], DesignKit.pick(LeaderboardKit.STAGE_EDGE), 28.0, 1.2)
	sheet.name = "Sheet"
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	# The lower corners stay below the screen.
	DesignKit.place(sheet, 0, sheet_y, W, CARD_HEIGHT + 40, _card)
	LeaderboardKit.halo(-30, 20, 220, 260, sheet)
	LeaderboardKit.rod(18, 26, 130, sheet, true)
	var rank := int(player.get("rank", 0))
	var mine: bool = player.get("me", false)
	var cloth := "navy" if mine else "gold" if rank == 1 else "silver" if rank == 2 else "bronze"
	var banner := LeaderboardKit.player_banner(player, cloth, Vector2(118, 254), rank)
	_hang(banner, 24, 43, sheet)
	# What the list says, in words.
	LeaderboardKit.country(String(player["country"]), 12, LeaderboardKit.SOFT, 166, 26, 160, sheet, false)
	LeaderboardKit.fitted(String(player["name"]), 800, 22, 13, LeaderboardKit.INK, 166, 46, 170, 34, sheet, HORIZONTAL_ALIGNMENT_LEFT)
	var title := String(Rank.for_points(int(player["all_points"]))["name"])
	var title_w := LeaderboardKit.width_of(title, 800, 12) + 24.0
	LeaderboardKit.pill(LeaderboardKit.CHIP, Color.TRANSPARENT, 166, 86, title_w, 26, sheet)
	LeaderboardKit.text(title, 800, 12, LeaderboardKit.GOLD_TEXT, 166, 86, title_w, 26, sheet)
	LeaderboardKit.stat("LEVEL", LeaderboardSource.commas(int(player["level"])), 166, 126, 100, 72, sheet)
	LeaderboardKit.stat("ALL POINTS", LeaderboardSource.commas(int(player["all_points"])), 274, 126, 100, 72, sheet)
	LeaderboardKit.stat("DAILY STREAK", "%d %s" % [int(player["streak"]), "day" if int(player["streak"]) == 1 else "days"], 166, 206, 100, 72, sheet)
	LeaderboardKit.stat("PRIZES", "%d / %d" % [int(player["prizes"]), int(player["prizes_total"])], 274, 206, 100, 72, sheet)
	LeaderboardKit.text("WEARING", 800, 12, LeaderboardKit.GOLD_TEXT, 18, 308, 200, 18, sheet, HORIZONTAL_ALIGNMENT_LEFT)
	_wearing_row(String(player["frame"]), false, 330, mine, sheet)
	_wearing_row(String(player["plate"]), true, 394, mine, sheet)
	_on_press(LeaderboardKit.link_button("CardClose", "Close", 135, 462, 120, LeaderboardKit.GOLD_TEXT, sheet), close_card)
	if not _calm:
		shade.modulate.a = 0.0
		sheet.position.y = DesignKit.px(_height)
		var slide := _card.create_tween().set_parallel()
		slide.tween_property(shade, "modulate:a", 1.0, 0.2)
		slide.tween_property(sheet, "position:y", DesignKit.px(sheet_y), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _wearing_row(id: String, plate: bool, y: float, mine: bool, sheet: Control) -> void:
	var row := LeaderboardKit.pill(LeaderboardKit.CARD, LeaderboardKit.LINE, 16, y, 358, 56, sheet, 18.0)
	var worn := NamePlate.exists(id) if plate else id != FrameCatalog.NONE
	if plate and worn:
		var bar := NamePlate.new()
		bar.plate_id = id
		DesignKit.place(bar, 10, 18, 88, 20, row)
	elif worn:
		# The frame alone.
		LeaderboardKit.pill(LeaderboardKit.CHIP, Color.TRANSPARENT, 30, 4, 48, 48, row, 12.0)
		var frame := AnimatedFrame.new()
		frame.load_in_background = true
		DesignKit.place(frame, 31, 5, 46, 46, row)
		frame.frame_id = id
	var words := NamePlate.name_of(id) if plate else String(FrameCatalog.find(id)["name"])
	LeaderboardKit.fitted(words, 800, 14, 10, LeaderboardKit.INK, 110, 9, 140, 22, row, HORIZONTAL_ALIGNMENT_LEFT)
	LeaderboardKit.text("Name plate" if plate else "Frame", 700, 11, LeaderboardKit.SOFT, 110, 30, 140, 16, row, HORIZONTAL_ALIGNMENT_LEFT)
	if worn and not mine and SHOP_ITEMS.has(id):
		var see := DesignKit.button("SeeInShop_" + id)
		DesignKit.place(see, 254, 11, 94, 34, row)
		var face := LeaderboardKit.gradient(LeaderboardKit.GOLD_TOP, LeaderboardKit.GOLD_LOW, Color.TRANSPARENT, 17.0)
		DesignKit.place(face, 0, 0, 94, 34, see)
		LeaderboardKit.text("See in Shop", 800, 12, LeaderboardKit.GOLD_INK, 0, 0, 94, 34, see)
		LeaderboardKit.press_feel(see, face)
		_on_press(see, func() -> void: shop_requested.emit(SHOP_ITEMS[id]))


func close_card() -> void:
	if _card == null:
		return
	var leaving := _card
	_forget_card()
	if _calm:
		leaving.queue_free()
		return
	leaving.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sheet := leaving.get_node("Sheet") as Control
	var slide := leaving.create_tween().set_parallel()
	slide.tween_property(leaving, "modulate:a", 0.0, 0.2)
	slide.tween_property(sheet, "position:y", sheet.position.y + DesignKit.px(120), 0.2)
	slide.chain().tween_callback(leaving.queue_free)


func _drop_card() -> void:
	_waiting_card = null
	if _card != null:
		var leaving := _card
		_forget_card()
		leaving.get_parent().remove_child(leaving)
		leaving.queue_free()


func _forget_card() -> void:
	_banners = _banners.filter(func(banner: ClothBanner) -> bool: return not _card.is_ancestor_of(banner))
	_card = null


# --- Joining ----------------------------------------------------------------------------------

func _show_join() -> void:
	_clear(Page.JOIN)
	_header("Leaderboard")
	var me: Dictionary = _me.call(LeaderboardSource.WEEK)
	var rod_y := _top() + 60.0
	LeaderboardKit.halo(45, rod_y, 300, 300, _page)
	LeaderboardKit.rod(-SPILL, rod_y, W + SPILL * 2.0, _page)
	# The lower part keeps its room; the banner takes what is left.
	var lower := 338.0
	var tall := clampf(_height - rod_y - 17.0 - lower - 14.0, 170.0, 236.0)
	var slack := maxf(_height - rod_y - 17.0 - tall - lower, 0.0)
	var banner := _own_banner(me, Vector2(176, tall), "YOUR BANNER", "")
	_hang(banner, 107, rod_y + 17.0, _page)
	var y := rod_y + 17.0 + tall + minf(slack * 0.5, 60.0)
	LeaderboardKit.text("Hang your banner", 800, 21, LeaderboardKit.INK, 16, y, 358, 32, _page)
	LeaderboardKit.text("Earn points from levels and climb each week", 600, 13, LeaderboardKit.SOFT, 16, y + 31, 358, 20, _page)
	y += 62.0
	var place := _field("JoinCountry", "Country", CountryCatalog.name_of(_profile.country) if not _profile.country.is_empty() else "Choose", y)
	if not _profile.country.is_empty():
		var flag := FlagBadge.new()
		flag.country = _profile.country
		DesignKit.place(flag, 300, 17, 22, 22, place)
	LeaderboardKit.text("›", 700, 22, LeaderboardKit.GOLD_TEXT, 328, 0, 20, 52, place)
	_on_press(place, _pick_country)
	var name_row := _field("JoinName", "Name", "", y + 62.0)
	_name_edit = LineEdit.new()
	_name_edit.name = "JoinNameEdit"
	_name_edit.max_length = ProfileStore.NAME_MAX
	_name_edit.placeholder_text = "Your name"
	_name_edit.text = _profile.player_name
	_name_edit.add_theme_font_override("font", GameTheme.font(800))
	_name_edit.add_theme_font_size_override("font_size", roundi(DesignKit.px(15)))
	_name_edit.add_theme_color_override("font_color", DesignKit.pick(LeaderboardKit.INK))
	_name_edit.add_theme_color_override("caret_color", DesignKit.pick(LeaderboardKit.GOLD_TEXT))
	for state: String in ["normal", "focus"]:
		_name_edit.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	DesignKit.place(_name_edit, 110, 2, 230, 50, name_row)
	_name_edit.text_submitted.connect(func(_words: String) -> void: _name_edit.release_focus())
	_name_edit.focus_entered.connect(_lift.bind(true))
	_name_edit.focus_exited.connect(_lift.bind(false))
	name_row.pressed.connect(_name_edit.grab_focus)
	LeaderboardKit.text("Everyone can see your name, flag and look", 600, 11.5, LeaderboardKit.SOFT, 16, y + 121, 358, 18, _page)
	_on_press(LeaderboardKit.gold_button("JoinButton", "JOIN", 16, y + 148, 358, _page), _join)
	_on_press(LeaderboardKit.link_button("JoinLater", "Not now", 135, y + 210, 120, LeaderboardKit.GOLD_TEXT, _page), func() -> void: back_requested.emit())


func _field(node_name: String, heading: String, value: String, y: float) -> Button:
	var row := DesignKit.button(node_name, DesignKit.box(LeaderboardKit.CARD, LeaderboardKit.FIELD_EDGE, 18, 1.0))
	DesignKit.place(row, 16, y, 358, 54, _page)
	LeaderboardKit.text(heading, 700, 12.5, LeaderboardKit.SOFT, 18, 0, 90, 54, row, HORIZONTAL_ALIGNMENT_LEFT)
	if not value.is_empty():
		LeaderboardKit.fitted(value, 800, 15, 11, LeaderboardKit.INK, 112, 0, 182, 54, row, HORIZONTAL_ALIGNMENT_LEFT)
	return row


## Keeps the name field above the phone's keyboard while typing.
func _lift(up: bool) -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return
	FramePacer.wake(0.5)
	create_tween().tween_property(_page, "position:y", -DesignKit.px(230) * _page.scale.y if up else 0.0, 0.2)


func _pick_country() -> void:
	if _name_edit != null:
		_profile.set_player_name(_name_edit.text)
	if _picker == null:
		_picker = CountryPicker.new()
		_picker.name = "CountryPicker"
		add_child(_picker)
		_picker.chosen.connect(func(code: String) -> void:
			_profile.set_country(code)
			_picker.close()
			if _page_kind == Page.JOIN:
				_show_join()
			elif not code.is_empty():
				choose(LeaderboardSource.COUNTRY, _period))
	_picker.open(_profile.country)


func _join() -> void:
	_profile.set_player_name(_name_edit.text)
	_store.join()
	_ask()


## The player's own banner: [param line] under the name, [param small] below.
func _own_banner(me: Dictionary, cloth: Vector2, line: String, small: String, line_size: float = 13.0) -> ClothBanner:
	var look: Array = LeaderboardKit.CLOTHS["navy"]
	var banner := ClothBanner.new(cloth, look)
	banner.ready.connect(_print_own.bind(banner, me, cloth, look, line, small, line_size), CONNECT_ONE_SHOT)
	return banner


static func _print_own(banner: ClothBanner, me: Dictionary, cloth: Vector2, look: Array, line: String, small: String, line_size: float) -> void:
	var face := banner.face
	var w := cloth.x
	# The portrait takes the room the words leave.
	var words := 94.0 + (line_size * 1.5 if not line.is_empty() else 0.0) + (22.0 if not small.is_empty() else 0.0)
	var side := minf(cloth.y - words, w - 24.0)
	var portrait := PlayerLook.new()
	DesignKit.place(portrait, (w - side) * 0.5, 12, side, side, face)
	portrait.ready_to_show.connect(banner.refresh)
	portrait.dress(String(me["avatar"]), String(me["frame"]))
	var y := 14.0 + side
	LeaderboardKit.country(String(me["country"]), 12.5, look[4], 12, y, w - 24, face)
	LeaderboardKit.name_plate(me, (w - 138.0) * 0.5, y + 21, 138, 30, face, look[4])
	y += 54.0
	LeaderboardKit.fitted(line, 900, line_size, 9, look[3], 10, y, w - 20, line_size * 1.5, face)
	if not small.is_empty():
		LeaderboardKit.fitted(small, 700, 11.5, 8, look[5], 12, y + line_size * 1.5, w - 24, 18, face)
	banner.live = LeaderboardKit.has_moving_look(me)
	banner.refresh()


# --- The week that finished ---------------------------------------------------------------------

func _show_results() -> void:
	_clear(Page.RESULTS)
	_result_rank = 0
	var me: Dictionary = _me.call(LeaderboardSource.LAST_WEEK)
	_source.request(LeaderboardSource.GLOBAL, LeaderboardSource.LAST_WEEK, me)


## The world board comes first and fills the page, then the country's.
func _fill_results(board: Dictionary) -> void:
	if board["period"] != LeaderboardSource.LAST_WEEK:
		return
	if board["scope"] == LeaderboardSource.COUNTRY:
		if _result_country != null:
			_result_country.text = "#" + LeaderboardSource.commas(int(board["rank"]))
		return
	var results := _store.get_results()
	var me: Dictionary = _me.call(LeaderboardSource.LAST_WEEK)
	_result_rank = int(board["rank"])
	_header("Week %d" % LeaderboardWeek.number(int(results["week"])), "Your results" + (" · demo" if board.get("demo", false) else ""))
	var rod_y := _top() + 60.0
	LeaderboardKit.halo(25, rod_y, 340, 360, _page)
	LeaderboardKit.rod(-SPILL, rod_y, W + SPILL * 2.0, _page)
	var lower := 292.0
	var tall := clampf(_height - rod_y - 17.0 - lower, 230.0, 350.0)
	var slack := maxf(_height - rod_y - 17.0 - tall - lower, 0.0)
	var wide := 216.0
	var banner := _own_banner(me, Vector2(wide, tall), "#" + LeaderboardSource.commas(_result_rank), "Top %d%% of %s players" % [int(board["percent"]), LeaderboardSource.commas(int(board["total"]))], clampf(tall * 0.15, 34.0, 50.0))
	_hang(banner, (W - wide) * 0.5, rod_y + 17.0, _page)
	var y := rod_y + 17.0 + tall + 16.0 + minf(slack * 0.4, 30.0)
	var country := String(me["country"])
	var climbed := _store.climbed_since_last_week(_result_rank)
	_result_country = LeaderboardKit.stat(CountryCatalog.name_of(country).to_upper() if not country.is_empty() else "COUNTRY", "–", 16, y, 114, 70, _page)
	LeaderboardKit.stat("POINTS EARNED", LeaderboardSource.commas(int(me["points"])), 138, y, 114, 70, _page)
	if climbed != 0:
		LeaderboardKit.stat("CLIMBED" if climbed > 0 else "DROPPED", "%s %s" % ["▲" if climbed > 0 else "▼", LeaderboardSource.commas(absi(climbed))], 260, y, 114, 70, _page, LeaderboardKit.UP if climbed > 0 else LeaderboardKit.DOWN)
	else:
		LeaderboardKit.stat("AHEAD OF", LeaderboardSource.commas(int(board["total"]) - _result_rank), 260, y, 114, 70, _page)
	LeaderboardKit.text("A new week has started.", 800, 15, LeaderboardKit.INK, 16, y + 84, 358, 24, _page)
	LeaderboardKit.text("Everyone begins again from zero points.", 600, 12.5, LeaderboardKit.SOFT, 16, y + 107, 358, 20, _page)
	_on_press(LeaderboardKit.gold_button("ClimbButton", "LET'S CLIMB", 16, y + 142, 358, _page), _leave_results.bind(LeaderboardSource.WEEK))
	_on_press(LeaderboardKit.link_button("LastWeekTop", "See last week's top 100", 75, y + 202, 240, LeaderboardKit.GOLD_TEXT, _page), _leave_results.bind(LeaderboardSource.LAST_WEEK))
	if not country.is_empty():
		_source.request(LeaderboardSource.COUNTRY, LeaderboardSource.LAST_WEEK, me)


func _leave_results(period: String) -> void:
	_store.results_seen(_result_rank)
	_page_kind = Page.NONE
	choose(LeaderboardSource.GLOBAL, period)


# --- No internet -----------------------------------------------------------------------------------

func _show_offline() -> void:
	_clear(Page.OFFLINE)
	_header("Leaderboard")
	var rod_y := _top() + 78.0
	LeaderboardKit.halo(65, rod_y, 260, 280, _page)
	LeaderboardKit.rod(-SPILL, rod_y, W + SPILL * 2.0, _page)
	var look: Array = LeaderboardKit.CLOTHS["navy"]
	var banner := ClothBanner.new(Vector2(112, 178), look, true)
	var icon := Control.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(_draw_no_signal.bind(icon, look[3]))
	DesignKit.place(icon, 28, 48, 56, 56, banner.face)
	_hang(banner, 160, rod_y + 17.0, _page)
	var y := minf(rod_y + 250.0 + maxf(_height - 844.0, 0.0) * 0.4, _height - YOU_HEIGHT - 190.0)
	LeaderboardKit.text("No internet", 800, 22, LeaderboardKit.INK, 16, y, 358, 34, _page)
	LeaderboardKit.text("Your points are safe on this phone.", 600, 13.5, LeaderboardKit.SOFT, 16, y + 34, 358, 22, _page)
	_on_press(LeaderboardKit.gold_button("TryAgain", "TRY AGAIN", 56, y + 72, 278, _page), _try_again)
	_on_press(LeaderboardKit.link_button("PlayMeanwhile", "Play a level meanwhile", 75, y + 134, 240, LeaderboardKit.GOLD_TEXT, _page), func() -> void: play_requested.emit())
	var seen := _store.last_seen(LeaderboardSource.key(_scope, _period))
	_you_bar(seen, 0, "The place you last saw" if seen > 0 else "Your place shows when you are online again")


func _try_again() -> void:
	_page_kind = Page.NONE
	if not _store.get_results().is_empty():
		_show_results()
	else:
		_ask()


func _draw_no_signal(icon: Control, color: Color) -> void:
	var foot := Vector2(0.5, 0.84) * icon.size
	var line := 4.2 * K
	for step: int in 3:
		icon.draw_arc(foot, (15.0 + step * 12.0) * K * 0.9, PI * 1.22, PI * 1.78, 24, color, line, true)
	icon.draw_circle(foot, 4.0 * K, color, true, -1.0, true)
	icon.draw_line(Vector2(0.14, 0.06) * icon.size, Vector2(0.86, 0.98) * icon.size, Color("1D2A62"), line * 2.6, true)
	icon.draw_line(Vector2(0.14, 0.06) * icon.size, Vector2(0.86, 0.98) * icon.size, color, line, true)
