class_name LeaderboardScreen
extends Control
## The leaderboard (Figma "LEADERBOARD · HANGING BANNERS · GAME THEME"):
## players ranked by points, this week or all time, in the world or in the
## player's country, or this week in the player's tier (Tiers). The first
## three hang from a gold bar on cloth banners (ClothBanner) that wave when
## touched.
##
## Pages: JOIN (name and country, the first time), BOARD, RESULTS (the week
## that just finished), TIER_NEWS (what it did to the tier; TierMoveShow),
## TIERS (all six) and OFFLINE; a player's card opens over them. Each is
## built afresh from what LeaderboardSource answers. Sizes are design pixels
## (390 wide); the list takes whatever height the phone has left.

signal back_requested
signal play_requested
## "See in Shop" on a player's card.
signal shop_requested(item: String)

enum Page { NONE, JOIN, BOARD, RESULTS, OFFLINE, TIERS, TIER_NEWS }

const K := DesignKit.K
const W := DesignKit.WIDTH
## Shorter screens shrink the page instead.
const LEAST_HEIGHT := 690.0
const STAGE_HEIGHT := 262.0
const YOU_HEIGHT := 104.0
const ROW_STEP := 57.0
## A line between two zones of a tier's group takes this much more.
const STRIP_STEP := 32.0
## Bars go on past the page to the edges of wide screens.
const SPILL := 600.0
const CARD_HEIGHT := 536.0
## After the tier news: each of the first three's cloths rolls down this
## long, one after another (second ROLL_GAP later).
const ROLL_SECONDS := 1.6
const ROLL_WAIT := 0.15
const ROLL_GAP := 0.18
const CLOCK := preload("res://assets/icons/clock.svg")
const GLOBE := preload("res://assets/icons/globe.svg")
const FROST := preload("res://assets/shaders/frost_glass.gdshader")
const CHEVRON := preload("res://assets/icons/chevron_right.svg")
const STAT_ICONS: Array[Texture2D] = [preload("res://assets/icons/stat_levels.svg"), preload("res://assets/icons/trophy_cup.svg"), preload("res://assets/daily/streak_flame.svg")]
## A touched banner waves a moment before its player's card covers it.
const CARD_WAIT := 0.4
## The six tiers' track on the news, and the badge's flight into the box.
const TRACK_X := 45.0
const TRACK_STEP := 60.0
const FLY_TIME := 1.0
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
var _least := LEAST_HEIGHT
var _scope := LeaderboardSource.GLOBAL
var _period := LeaderboardSource.WEEK
## The ranking last looked at, for the way back from My tier.
var _ranking := [LeaderboardSource.GLOBAL, LeaderboardSource.WEEK]
var _board: Dictionary = {}
var _loading := false
var _banners: Array[ClothBanner] = []
var _left: Label
var _clock := Timer.new()
var _scroll: ScrollContainer
var _list: Control
var _rows: Array[LeaderboardRow] = []
## Where the rows begin in the list (the tier's banners scroll above them).
var _rows_from := 0.0
var _show: TierMoveShow
## The week's news waits for My tier's board; then it is the glass over it.
var _news_waiting := false
## My tier's first three, in last week's tier colours till the new badge
## lands, then dyed in the new tier's: [banner, place].
var _dye_banners: Array[Array] = []
## Last week's first three of the group the tier news is about: on the
## banners till the new tier's cloth rolls in with the new players.
var _old_three: Array = []
var _old_three_for := {}
var _news: Control
var _news_leaving := false
## Where the news's big badge stands (design pixels).
var _news_badge := Rect2()
## My tier's box: its badge, name and group.
var _tier_badge: TextureRect
var _tier_next: TextureRect
var _tier_name: Label
var _tier_note: Label
var _track_fill: Control
var _track_badges: Array[TextureRect] = []
var _track_from := 0
var _track_to := 0
## The words of the tier news: [node, seconds after the first, place].
var _reveal: Array[Array] = []
var _scroll_at_press := 0
var _card: Control
## The report reasons over the player card, while open.
var _reasons: Control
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
	_hush()
	PlayerLook.let_go()


## [param my_tier]: opens on My tier.
func setup(store: LeaderboardStore, source: LeaderboardSource, profile: ProfileStore, me: Callable, feedback: Feedback = null, reduced_motion: bool = false, my_tier: bool = false) -> void:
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
	if my_tier:
		_scope = LeaderboardSource.TIER
	if not _store.joined:
		_show_join()
	elif not _store.get_results().is_empty():
		_show_results()
	elif not _store.get_tier_news().is_empty():
		_show_tier_news()
	else:
		_ask()


func handle_back() -> bool:
	if _picker != null and _picker.visible:
		_picker.close()
	elif _name_edit != null and _name_edit.has_focus():
		_name_edit.release_focus()
	elif _reasons != null:
		_close_report_reasons()
	elif _card != null:
		close_card()
	elif _page_kind == Page.TIERS:
		choose(LeaderboardSource.TIER, LeaderboardSource.WEEK)
	elif _page_kind == Page.TIER_NEWS:
		_leave_tier_news()
	elif _page_kind == Page.BOARD and _period == LeaderboardSource.LAST_WEEK:
		if not _store.get_tier_news().is_empty():
			_show_tier_news()
		else:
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


func get_show() -> TierMoveShow:
	return _show


func is_card_open() -> bool:
	return _card != null


func get_card() -> Control:
	return _card


func get_button(node_name: String) -> Button:
	return find_child(node_name, true, false) as Button


func get_country_picker() -> CountryPicker:
	return _picker


# --- Pages ------------------------------------------------------------------------

func _measure(least: float = LEAST_HEIGHT) -> float:
	var fit := DesignKit.fit_of(size.x)
	if size.y > 0.0:
		fit = minf(fit, size.y / DesignKit.px(least))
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
	_measure(_least)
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
		Page.TIERS:
			show_tiers()
		Page.TIER_NEWS:
			_show_tier_news()


func _clear(kind: Page, least: float = LEAST_HEIGHT) -> void:
	_page_kind = kind
	_least = least
	_measure(least)
	_drop_card()
	for node: Node in _page.get_children():
		_page.remove_child(node)
		node.queue_free()
	_banners.clear()
	_rows.clear()
	_reveal.clear()
	_hush()
	_show = null
	_news = null
	_news_leaving = false
	_tier_badge = null
	_tier_next = null
	_track_fill = null
	_track_badges.clear()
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
	if scope != LeaderboardSource.TIER:
		_ranking = [scope, period]
	_ask()


## Asks the source for the chosen board; it answers at once or a little later.
func _ask() -> void:
	_loading = true
	_source.request(_scope, _period, _me.call(_period))
	# Nothing kept for this board: the new tab shows at once, with a
	# spinner where the players will be, instead of waiting on the server.
	if _loading:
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
	_header("Leaderboard", "Demo players" if _board.get("demo", false) else "")
	_clock_pill()
	var y := _top() + 58.0
	_tier_switch(y)
	y += 48.0
	if _scope == LeaderboardSource.TIER:
		_show_tier_board(y)
		return
	_where_and_when(y)
	y += 48.0
	var stage := _stage(_page, 12, y)
	if _board.is_empty():
		_spinner(stage, 366, STAGE_HEIGHT)
		return
	var players: Array = _board["players"]
	_hang_three(players, stage)
	_build_list(y + STAGE_HEIGHT + 8.0, players)
	_you_bar(int(_board["rank"]), _store.climbed(LeaderboardSource.key(_scope, _period), int(_board["rank"])))
	if int(_board["rank"]) > 0 and _period != LeaderboardSource.LAST_WEEK:
		_store.saw_rank(LeaderboardSource.key(_scope, _period), int(_board["rank"]))


## A turning spinner and "Loading" in the middle of a [param w] x [param h] box.
func _spinner(parent: Control, w: float, h: float) -> void:
	var spin := LoadingSpinner.new()
	spin.name = "Loading"
	spin.color = DesignKit.pick(LeaderboardKit.GOLD_TEXT)
	DesignKit.place(spin, w * 0.5 - 15, h * 0.5 - 26, 30, 30, parent)
	LeaderboardKit.text("Loading", 700, 12, LeaderboardKit.FAINT, 0, h * 0.5 + 8, w, 20, parent)


## When the weekly boards next change: "Next weekly update in" over the time.
func _clock_pill() -> void:
	var y := _top() + 3.0
	LeaderboardKit.pill(LeaderboardKit.CARD, LeaderboardKit.LINE, 214, y, 160, 40, _page, 20.0)
	DesignKit.place(DesignKit.picture(CLOCK), 226, y + 11, 18, 18, _page)
	LeaderboardKit.text("Next weekly update in", 700, 9.5, LeaderboardKit.FAINT, 250, y + 4, 118, 15, _page, HORIZONTAL_ALIGNMENT_LEFT)
	_left = LeaderboardKit.text("", 800, 13, LeaderboardKit.INK, 250, y + 17, 118, 19, _page, HORIZONTAL_ALIGNMENT_LEFT)
	_show_time_left()


func _tier_switch(y: float) -> void:
	var mine := _scope == LeaderboardSource.TIER
	var bar := LeaderboardKit.pill(LeaderboardKit.CARD, LeaderboardKit.LINE, 16, y, 358, 40, _page)
	bar.name = "RankingOrTier"
	for index: int in 2:
		var active := (index == 1) == mine
		var tab := DesignKit.button("TabMyTier" if index == 1 else "TabRanking")
		DesignKit.place(tab, 3 + 176 * index, 3, 176, 34, bar)
		if active:
			DesignKit.place(LeaderboardKit.gradient(LeaderboardKit.GOLD_TOP, LeaderboardKit.GOLD_LOW, Color.TRANSPARENT, 17.0), 0, 0, 176, 34, tab)
		var words := "My tier" if index == 1 else "Ranking"
		var ink: Variant = LeaderboardKit.GOLD_INK if active else LeaderboardKit.SOFT
		LeaderboardKit.text(words, 800 if active else 700, 13, ink, 14 * index, 0, 176, 34, tab)
		if index == 1:
			DesignKit.place(Tiers.shine(DesignKit.picture(Tiers.small_badge(_store.tier)), _store.tier), 44, 3, 28, 28, tab)
		if not active:
			_on_press(tab, func() -> void:
				if index == 1:
					choose(LeaderboardSource.TIER, LeaderboardSource.WEEK)
				else:
					choose(_ranking[0], _ranking[1]))


func _where_and_when(y: float) -> void:
	var where := LeaderboardKit.pill(LeaderboardKit.CARD, LeaderboardKit.LINE, 16, y, 214, 40, _page)
	where.name = "Where"
	for index: int in 2:
		var id := LeaderboardSource.COUNTRY if index == 1 else LeaderboardSource.GLOBAL
		var active := _scope == id
		var tab := DesignKit.button("Where_" + id)
		DesignKit.place(tab, 3 + 104 * index, 3, 104, 34, where)
		if active:
			DesignKit.place(LeaderboardKit.gradient(LeaderboardKit.GOLD_TOP, LeaderboardKit.GOLD_LOW, Color.TRANSPARENT, 17.0), 0, 0, 104, 34, tab)
		var ink: Variant = LeaderboardKit.GOLD_INK if active else LeaderboardKit.SOFT
		var words := "Global"
		if index == 1:
			words = CountryCatalog.name_of(_profile.country) if not _profile.country.is_empty() else "Country"
		var size := 13.0
		while size > 9.5 and LeaderboardKit.width_of(words, 800, size) > 72.0:
			size -= 0.5
		var words_w := minf(LeaderboardKit.width_of(words, 800 if active else 700, size) + 2.0, 74.0)
		var x := (104.0 - words_w - 21.0) * 0.5
		if index == 0:
			DesignKit.place(DesignKit.picture(GLOBE, DesignKit.pick(ink)), x, 9, 16, 16, tab)
		elif not _profile.country.is_empty():
			var flag := FlagBadge.new()
			flag.country = _profile.country
			DesignKit.place(flag, x, 9, 16, 16, tab)
		else:
			x -= 10.0
		LeaderboardKit.text(words, 800 if active else 700, size, ink, x + 21.0, 0, words_w, 34, tab, HORIZONTAL_ALIGNMENT_LEFT).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if not active:
			_on_press(tab, choose.bind(id, _period))
	var when := LeaderboardKit.pill(LeaderboardKit.CARD, LeaderboardKit.LINE, 238, y, 136, 40, _page)
	when.name = "When"
	for index: int in 2:
		var id := LeaderboardSource.ALL_TIME if index == 1 else LeaderboardSource.WEEK
		var active := _period == id
		var wide := 71.0 if index == 1 else 59.0
		var tab := DesignKit.button("When_" + id)
		DesignKit.place(tab, 62 if index == 1 else 3, 3, wide, 34, when)
		if active:
			LeaderboardKit.pill(LeaderboardKit.CHIP, Color.TRANSPARENT, 0, 0, wide, 34, tab)
		LeaderboardKit.text("All time" if index == 1 else "Week", 800 if active else 700, 13, LeaderboardKit.INK if active else LeaderboardKit.FAINT, 0, 0, wide, 34, tab)
		if not active:
			_on_press(tab, choose.bind(_scope, id))


## The box the three banners hang in, with its gold bar.
func _stage(parent: Control, x: float, y: float) -> Control:
	var stage := LeaderboardKit.gradient(DesignKit.pick([LeaderboardKit.STAGE[0][0], LeaderboardKit.STAGE[1][0]]), DesignKit.pick([LeaderboardKit.STAGE[0][1], LeaderboardKit.STAGE[1][1]]), DesignKit.pick(LeaderboardKit.STAGE_EDGE), 28.0, 1.2)
	stage.name = "Stage"
	DesignKit.place(stage, x, y, 366, STAGE_HEIGHT, parent)
	LeaderboardKit.halo(33, -10, 300, 280, stage)
	LeaderboardKit.rod(12, 9, 342, stage, true)
	return stage


## The ranking's first three carry their place on a padlock and their tier's
## badge; in My tier the cloth has the tier's colour and the place in words.
func _hang_three(players: Array, stage: Control) -> void:
	var tiered := _scope == LeaderboardSource.TIER
	_dye_banners.clear()
	var tier := int(_board["tier"])
	var old_three: Array = []
	if tiered and _news_waiting and not _store.get_tier_news().is_empty():
		tier = int(_store.get_tier_news()["from"])
		old_three = _old_three
	# Second, first, third: [place, width, height, height in My tier, x].
	var spots: Array[Array] = [[2, 96, 185, 203, 17], [1, 106, 198, 222, 130], [3, 96, 175, 190, 253]]
	for index: int in spots.size():
		var spot := spots[index]
		var rank: int = spot[0]
		if players.size() < rank:
			continue
		var player: Dictionary = players[rank - 1]
		# Till the news is seen: last week's player at this place, if known.
		var shown: Dictionary = old_three[rank - 1] if old_three.size() >= rank else player
		var look := LeaderboardKit.tier_cloth(tier, rank) if tiered else LeaderboardKit.rank_cloth(rank)
		var banner := LeaderboardKit.player_banner(shown, look, Vector2(spot[1], spot[3] if tiered else spot[2]), rank, not tiered, not tiered)
		banner.name = "Banner%d" % rank
		if tiered and (tier != int(_board["tier"]) or shown != player):
			_dye_banners.append([banner, rank, player if shown != player else {}])
		_hang(banner, spot[4], 26.0, stage, index * 0.09)
		banner.tapped.connect(func() -> void: _open_card_soon(banner.get_meta("player", player)))


# --- My tier --------------------------------------------------------------------------

func _show_tier_board(y: float) -> void:
	var tier := _store.tier
	var news := _news_waiting and not _board.is_empty() and not _store.get_tier_news().is_empty()
	if news:
		# Last week's tier, till the new badge lands.
		tier = int(_store.get_tier_news()["from"])
	var box := LeaderboardKit.pill(LeaderboardKit.CARD, LeaderboardKit.LINE, 12, y, 366, 70, _page, 22.0)
	box.name = "YourTier"
	_tier_badge = DesignKit.place(Tiers.shine(DesignKit.picture(Tiers.badge(tier)), tier), 8, 4, 62, 62, box) as TextureRect
	_tier_name = LeaderboardKit.text(Tiers.NAMES[tier], 800, 19, Tiers.INKS[tier], 80, 8, 180, 30, box, HORIZONTAL_ALIGNMENT_LEFT)
	_tier_note = LeaderboardKit.fitted(Tiers.group_text(tier), 600, 12.5, 10, LeaderboardKit.SOFT, 80, 36, 190, 22, box, HORIZONTAL_ALIGNMENT_LEFT)
	var all := DesignKit.button("AllTiers")
	DesignKit.place(all, 274, 19, 80, 32, box)
	var face := LeaderboardKit.pill(LeaderboardKit.CHIP, Color.TRANSPARENT, 0, 0, 80, 32, all)
	LeaderboardKit.text("All tiers", 800, 12, LeaderboardKit.GOLD_TEXT, 0, 0, 80, 32, all)
	LeaderboardKit.press_feel(all, face)
	_on_press(all, show_tiers)
	y += 78.0
	if _board.is_empty():
		var room := Control.new()
		room.mouse_filter = Control.MOUSE_FILTER_IGNORE
		DesignKit.place(room, 12, y, 366, STAGE_HEIGHT, _page)
		_spinner(room, 366, STAGE_HEIGHT)
		return
	_build_list(y, _board["players"])
	_tier_bar()
	if news:
		_news_waiting = false
		_open_tier_news()


## The player's place in the group, and how far the next line is.
func _tier_bar() -> void:
	var tier: int = _board["tier"]
	var rank: int = _board["rank"]
	var players: Array = _board["players"]
	var points := int(_me.call(_period)["points"])
	var ink: Variant = LeaderboardKit.SOFT
	var words := "Clear a level to keep your tier" if tier > Tiers.BRONZE else "Clear a level to start climbing"
	if rank > 0:
		var to_up := maxi(int(players[Tiers.UP[tier] - 1]["points"]) - points, 5) if tier < Tiers.LEGEND and rank > Tiers.UP[tier] else 0
		if tier < Tiers.LEGEND and to_up == 0:
			ink = LeaderboardKit.UP
			words = "You are moving up · %s points above the line" % LeaderboardSource.commas(points - int(players[Tiers.UP[tier]]["points"]))
		elif rank > Tiers.STAY[tier]:
			ink = LeaderboardKit.DOWN
			words = "You are moving down · %s more points to stay" % LeaderboardSource.commas(maxi(int(players[Tiers.STAY[tier] - 1]["points"]) - points, 5))
		elif tier == Tiers.LEGEND:
			ink = LeaderboardKit.UP
			words = "You stay in Legend · %s points above the line" % LeaderboardSource.commas(points - int(players[Tiers.STAY[tier]]["points"]))
		else:
			words = "You stay in %s · %s more points to move up" % [Tiers.NAMES[tier], LeaderboardSource.commas(to_up)]
	var key := LeaderboardSource.key(_scope, _period)
	_you_bar(rank, _store.climbed(key, rank) if rank > 0 else 0, "", [words, ink, (Tiers.GROUP + 1.0 - rank) / Tiers.GROUP if rank > 0 else 0.0])
	if rank > 0:
		_store.saw_rank(key, rank)


## All six tiers, the highest first.
func show_tiers() -> void:
	_clear(Page.TIERS)
	_header("Tiers")
	var y := _top() + 54.0
	var scroll := ScrollContainer.new()
	scroll.name = "TierList"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	DesignKit.place(scroll, 14, y, 362, _height - y, _page)
	var list := Control.new()
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.custom_minimum_size.y = DesignKit.px(708.0)
	scroll.add_child(list)
	for index: int in Tiers.COUNT:
		var tier := Tiers.LEGEND - index
		var mine := tier == _store.tier
		var card := LeaderboardKit.pill(LeaderboardKit.CHIP if mine else LeaderboardKit.CARD, Color("E8B04C") if mine else LeaderboardKit.LINE, 0, 2 + 105 * index, 362, 98, list, 22.0)
		card.name = "Tier_" + Tiers.IDS[tier]
		DesignKit.place(Tiers.shine(DesignKit.picture(Tiers.badge(tier)), tier), 8, 7, 84, 84, card)
		LeaderboardKit.text(Tiers.NAMES[tier], 800, 18, Tiers.INKS[tier], 104, 10, 150, 28, card, HORIZONTAL_ALIGNMENT_LEFT)
		LeaderboardKit.text(Tiers.rule_text(tier), 600, 12.5, LeaderboardKit.SOFT, 104, 38, 246, 22, card, HORIZONTAL_ALIGNMENT_LEFT)
		if mine:
			DesignKit.place(LeaderboardKit.gradient(LeaderboardKit.GOLD_TOP, LeaderboardKit.GOLD_LOW, Color.TRANSPARENT, 12.0), 300, 13, 50, 24, card)
			LeaderboardKit.text("YOU", 800, 11.5, LeaderboardKit.GOLD_INK, 300, 13, 50, 24, card)
		var x := 104.0
		for part: Array in [[Tiers.UP[tier], LeaderboardKit.BAR_UP], [Tiers.STAY[tier] - Tiers.UP[tier], LeaderboardKit.BAR_STAY], [Tiers.GROUP - Tiers.STAY[tier], LeaderboardKit.BAR_DOWN]]:
			if int(part[0]) > 0:
				var wide := int(part[0]) * 2.4
				LeaderboardKit.pill(part[1], Color.TRANSPARENT, x, 72, wide - 2.0, 7, card)
				x += wide
	LeaderboardKit.text("No points in a week moves you down one tier", 700, 13, LeaderboardKit.GOLD_TEXT, 0, 640, 362, 24, list)
	LeaderboardKit.text("A new week starts every Monday", 600, 12.5, LeaderboardKit.SOFT, 0, 664, 362, 22, list)


# --- What the week did to the tier ------------------------------------------------------

## The week's news opens over My tier's board, once it is there.
func _show_tier_news() -> void:
	_news_waiting = true
	_page_kind = Page.NONE
	var news := _store.get_tier_news()
	if _old_three_for != news:
		_old_three_for = news
		_old_three = await _source.last_top(news, _me.call(LeaderboardSource.LAST_WEEK))
		if not is_inside_tree() or not _news_waiting:
			return
	choose(LeaderboardSource.TIER, LeaderboardSource.WEEK)


## A dark glass over the board: the badge's show, the tier's name, the six
## tiers on a track that fills to the new one. Going on, the badge flies down
## into the My tier box.
func _open_tier_news() -> void:
	var news := _store.get_tier_news()
	var from := int(news["from"])
	var to := int(news["to"])
	var rank := int(news["rank"])
	var up := to > from
	var down := to < from
	_page_kind = Page.TIER_NEWS
	_reveal.clear()
	if _tier_badge != null:
		_tier_next = Tiers.shine(DesignKit.picture(Tiers.badge(to)), to)
		_tier_next.position = _tier_badge.position
		_tier_next.size = _tier_badge.size
		_tier_next.modulate.a = 0.0
		_tier_badge.get_parent().add_child(_tier_next)
	_news = Control.new()
	_news.name = "TierNews"
	_news.size = _page.size
	_news.mouse_filter = Control.MOUSE_FILTER_STOP
	_page.add_child(_news)
	var across := size.x / (K * _page.scale.x)
	var left := (W - across) * 0.5
	var veil := ColorRect.new()
	veil.name = "Veil"
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frost := ShaderMaterial.new()
	frost.shader = FROST
	frost.set_shader_parameter("reach", 18.0 * _page.scale.x * K)
	veil.material = frost
	DesignKit.place(veil, left - 20.0, -20.0, across + 40.0, _height + 40.0, _news)
	var top := _top() + 18.0
	var room := _height - top - 400.0
	var side := clampf(room, 150.0, 230.0)
	var middle := Vector2(W * 0.5, top + 70.0 + side * 0.5)
	_news_badge = Rect2(middle - Vector2.ONE * side * 0.5, Vector2.ONE * side)
	var glow := DesignKit.picture(VaultChest.soft_texture(), Color(TierMoveShow.GLOW[to], 0.5 if up else 0.3))
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	DesignKit.place(glow, W * 0.5 - side * 1.3, middle.y - side * 1.15, side * 2.6, side * 2.3, _news)
	# A pool of light under the badge.
	var floor := DesignKit.picture(VaultChest.soft_texture(), Color(Color(TierMoveShow.GLOW[to]).lightened(0.3), 0.55))
	floor.name = "Floor"
	floor.stretch_mode = TextureRect.STRETCH_SCALE
	DesignKit.place(floor, W * 0.5 - side * 0.75, middle.y + side * 0.4, side * 1.5, side * 0.26, _news)
	# A thin line of light across, behind the badge.
	for index: int in 2:
		var beam := LeaderboardKit.gradient(Color(TierMoveShow.GLOW[to], 0.0), Color(TierMoveShow.GLOW[to], 0.0), Color.TRANSPARENT, 0.0, 0.0, Color(Color(TierMoveShow.GLOW[to]).lightened(0.5), 0.55 - 0.3 * index))
		beam.vertical = false
		beam.name = "Beam"
		DesignKit.place(beam, left, middle.y + (index * 2 - 1) * side * 0.18 - 1.0, across, 2.0, _news)
		_later(beam, -0.2)
	var words: Variant = [Color("FFE6A6"), Color("FFE6A6")]
	var kicker := "TIER UP" if up else "TIER DOWN" if down else "TIER KEPT"
	var kicker_ink: Variant = [Color("FFD772"), Color("FFD772")] if not down else [Color("C9D2E3"), Color("C9D2E3")]
	_later(LeaderboardKit.text("WEEK %d RESULTS" % LeaderboardWeek.number(int(news["week"])), 800, 11.5, [Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.55)], 16, top, 358, 18, _news), -0.3)
	var title := LeaderboardKit.text(kicker, 900, 30, kicker_ink, 16, top + 18, 358, 42, _news)
	_later(title, -0.25)
	var title_w := LeaderboardKit.width_of(kicker, 900, 30)
	for way: int in [-1, 1]:
		var line := LeaderboardKit.gradient(Color(kicker_ink[0], 0.0 if way < 0 else 0.9), Color(kicker_ink[0], 0.9 if way < 0 else 0.0), Color.TRANSPARENT, 0.0, 0.0)
		line.vertical = false
		var x := W * 0.5 + way * (title_w * 0.5 + 12.0) - (70.0 if way < 0 else 0.0)
		DesignKit.place(line, x, top + 38.0, 70, 1.6, _news)
		_later(line, -0.25)
	_show = TierMoveShow.new(from if up or down else to, to, middle, side, Rect2(left, 0.0, across, _height))
	_news.add_child(_show)
	var y := middle.y + side * 0.5 + 14.0
	_later(LeaderboardKit.text(Tiers.NAMES[to].to_upper(), 900, 34, [Tiers.INKS[to][1], Tiers.INKS[to][1]], 16, y, 358, 46, _news), 0.1)
	var place := ("#%d of %d" % [rank, Tiers.GROUP]) if rank > 0 else "No points last week"
	_later(LeaderboardKit.text("%s  ·  %s" % [place, LeaderboardKit.points_text(int(news["points"]))], 700, 13, [Color(1, 1, 1, 0.72), Color(1, 1, 1, 0.72)], 16, y + 44, 358, 20, _news), 0.18)
	y += 82.0
	_tier_track(from, to, y)
	y += 78.0
	_later(LeaderboardKit.fitted(Tiers.goal_text(to, down), 600, 12.5, 9, [Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.6)], 16, y, 358, 20, _news), 0.3)
	var won := int(news.get("diamonds", 0))
	if won > 0:
		y += 34.0
		_prize_line(won, rank, y)
	var late := 0.75 if _show.grand else 0.0
	var go := LeaderboardKit.gold_button("TierGo", "LET'S CLIMB" if up else "CLIMB BACK" if down else "TRY AGAIN" if to < Tiers.LEGEND else "KEEP IT UP", 16, maxf(y + 34.0, _height - 84.0), 358, _news)
	_on_press(go, _leave_tier_news)
	_later(go, late + 0.45)
	_news.add_child(_show.cover)
	# A tap shows everything at once.
	var skip := Control.new()
	skip.name = "Skip"
	skip.size = _news.size
	skip.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and _show.t > 0.4:
			_show.finish())
	_news.add_child(skip)
	var show := _show
	show.finished.connect(skip.queue_free)
	show.moved.connect(_reveal_words)
	if _calm:
		show.finish()
		skip.queue_free()
	else:
		show.play()
		if (up or down) and _feedback != null:
			# Moving up: the tier's own sound. Falling back: a soft, kind one.
			_feedback.play_tier(Tiers.IDS[to] if up else Feedback.TIER_DOWN)
			show.finished.connect(_hush)
		if show.grand and _feedback != null:
			for hit: Array in [[show.breaks(), 40], [show.slam() + 0.2, 90]]:
				get_tree().create_timer(float(hit[0])).timeout.connect(func() -> void:
					if show == _show and show.is_playing():
						_feedback.vibrate(int(hit[1])))


## A top-10 week's diamonds, already in the wallet: a glass pill with the
## diamond, "+N" and the place that won it.
func _prize_line(won: int, rank: int, y: float) -> void:
	var words := "+%d" % won
	var why: String = "TOP 10 PRIZE" if rank > 3 else ["1ST PLACE PRIZE", "2ND PLACE PRIZE", "3RD PLACE PRIZE"][rank - 1]
	var gem := 26.0
	var wide := gem + 6.0 + LeaderboardKit.width_of(words, 900, 18) + 12.0 + LeaderboardKit.width_of(why, 800, 10.5) + 2.0
	var pill := Panel.new()
	pill.name = "TierPrize"
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", DesignKit.box(Color(1, 1, 1, 0.08), Color(Color("8FDBFF"), 0.45), 18, 1))
	var outer := wide + 32.0
	DesignKit.place(pill, (W - outer) * 0.5, y, outer, 36, _news)
	_later(pill, 0.36)
	DesignKit.place(DesignKit.picture(ShopScreen.DIAMOND), 16, 5, gem, gem, pill)
	var amount := LeaderboardKit.text(words, 900, 18, [Color.WHITE, Color.WHITE], 16 + gem + 6.0, 6, 80, 24, pill, HORIZONTAL_ALIGNMENT_LEFT)
	amount.name = "TierPrizeAmount"
	LeaderboardKit.text(why, 800, 10.5, [Color("8FDBFF"), Color("8FDBFF")], outer - 16.0 - LeaderboardKit.width_of(why, 800, 10.5) - 2.0, 10, 120, 16, pill, HORIZONTAL_ALIGNMENT_LEFT)


## The six tiers on a track: lit up to last week's, then on to the new one.
func _tier_track(from: int, to: int, y: float) -> void:
	var track := Control.new()
	track.name = "TierTrack"
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	DesignKit.place(track, 0, y, W, 70, _news)
	_later(track, 0.16)
	_track_from = from
	_track_to = to
	LeaderboardKit.pill([Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.14)], Color.TRANSPARENT, TRACK_X, 20, TRACK_STEP * 5.0, 4, track)
	_track_fill = LeaderboardKit.gradient(Color("FFE08A"), Color("E09A2C"), Color.TRANSPARENT, 2.0, 0.0)
	_track_fill.vertical = false
	DesignKit.place(_track_fill, TRACK_X, 20, TRACK_STEP * from, 4, track)
	_track_badges.clear()
	for tier: int in Tiers.COUNT:
		var x := TRACK_X + TRACK_STEP * tier
		var big := tier == to
		var badge_side := 46.0 if big else 30.0
		var badge := DesignKit.picture(Tiers.small_badge(tier))
		DesignKit.place(badge, x - badge_side * 0.5, 22.0 - badge_side * 0.5, badge_side, badge_side, track)
		badge.pivot_offset = badge.size * 0.5
		badge.modulate = Color.WHITE if tier <= maxi(from, to) else Color(1, 1, 1, 0.35)
		_track_badges.append(badge)
		LeaderboardKit.text(Tiers.NAMES[tier], 800 if big else 700, 10.5 if big else 9.5, [Tiers.INKS[tier][1], Tiers.INKS[tier][1]] if big else [Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.5)], x - 40.0, 48, 80, 16, track)


## The track fills (or empties) to the new tier, which pops.
func _move_track(time: float) -> void:
	if _track_fill == null or _track_badges.is_empty():
		return
	var at := _show.words_at() + 0.45
	var share := TierMoveShow.out3((time - at) / 0.6) if time < _show.length() else 1.0
	_track_fill.size.x = DesignKit.px(TRACK_STEP * lerpf(_track_from, _track_to, share))
	var pop := TierMoveShow.sm(0.85, 1.0, share) if _track_to != _track_from else 1.0
	var badge := _track_badges[_track_to]
	badge.scale = Vector2.ONE * (1.0 + 0.25 * sin(PI * pop) * float(_track_to > _track_from))
	if _track_to < _track_from:
		_track_badges[_track_from].modulate.a = lerpf(1.0, 0.35, share)


func _later(node: Control, wait: float, ink: Variant = null) -> void:
	_reveal.append([node, wait, node.position.y, ink])


## The words come after the badge, one by one; over the dark show they are
## light in both modes.
func _reveal_words(time: float) -> void:
	if _news != null and not _news_leaving:
		_news.modulate.a = TierMoveShow.sm(0.0, 0.3, time)
	_move_track(time)
	for entry: Array in _reveal:
		var node := entry[0] as CanvasItem
		var wait: float = entry[1]
		var from := _show.words_at() + wait if wait >= 0.0 else 0.15 - wait
		var share := TierMoveShow.out3((time - from) / 0.4)
		node.modulate.a = share
		(node as Control).position.y = float(entry[2]) + DesignKit.px(14.0) * (1.0 - share)
		if node is BaseButton:
			(node as BaseButton).disabled = share < 0.5
		if _show.grand and wait == 0.1:
			# The name lands big.
			var big := lerpf(2.2, 1.0, TierMoveShow.out3((time - from) / 0.35))
			node.set("pivot_offset", (node as Control).size * 0.5)
			node.set("scale", Vector2.ONE * big)


## No sound without its show.
func _hush() -> void:
	if _show != null and _feedback != null and _feedback.is_inside_tree():
		_feedback.fade_tier()


func _leave_tier_news() -> void:
	var to := int(_store.get_tier_news().get("to", _store.tier))
	_store.tier_news_seen()
	_page_kind = Page.BOARD
	if _news == null or _tier_badge == null:
		choose(LeaderboardSource.TIER, LeaderboardSource.WEEK)
		return
	_hush()
	if _show != null:
		_show.set_process(false)
		_show.visible = false
		_show.cover.visible = false
	var news := _news
	_news_leaving = true
	_news = null
	_track_fill = null
	_track_badges.clear()
	if _calm:
		news.queue_free()
		_land_badge(to)
		return
	FramePacer.wake(FLY_TIME + 1.0)
	# The words go first, the glass after.
	var fade := news.create_tween().set_parallel()
	for node: Node in news.get_children():
		if node is CanvasItem and node.name != "Veil":
			fade.tween_property(node, "modulate:a", 0.0, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	var veil := news.get_node_or_null("Veil") as CanvasItem
	if veil != null:
		fade.tween_property(veil, "modulate:a", 0.0, FLY_TIME * 0.85).set_delay(0.12).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	fade.chain().tween_callback(news.queue_free)
	# The badge flies down in a soft curve into the My tier box, a glow
	# behind it.
	var fly := Control.new()
	fly.name = "FlyingBadge"
	fly.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(fly)
	var trail := DesignKit.picture(VaultChest.soft_texture(), Color(TierMoveShow.GLOW[to], 0.0))
	trail.stretch_mode = TextureRect.STRETCH_SCALE
	trail.set_anchors_preset(Control.PRESET_FULL_RECT)
	fly.add_child(trail)
	var art := DesignKit.picture(Tiers.badge(to))
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	fly.add_child(art)
	var start := _news_badge
	var box := _tier_badge.get_parent() as Control
	var end := Rect2((box.position + _tier_badge.position) / K, _tier_badge.size / K)
	var from := start.get_center()
	var into := end.get_center()
	# Up and over, then down into the box.
	var bend := Vector2(lerpf(from.x, into.x, 0.3), minf(from.y, into.y) - 70.0)
	var old := _tier_badge
	var old_words: Array[Label] = [_tier_name, _tier_note]
	var words_changed := [false]
	var path := fly.create_tween()
	path.tween_method(func(t: float) -> void:
		# A small lift before it goes.
		var lift := 1.0 + 0.06 * sin(PI * clampf(t / 0.16, 0.0, 1.0)) * float(t < 0.16)
		var u := clampf((t - 0.08) / 0.92, 0.0, 1.0)
		var e := u * u * u * (u * (u * 6.0 - 15.0) + 10.0)
		var p := from.lerp(bend, e).lerp(bend.lerp(into, e), e)
		var side := lerpf(start.size.x, end.size.x, TierMoveShow.sm(0.0, 0.9, u)) * lift
		fly.position = (p - Vector2.ONE * side * 0.5) * K
		fly.size = Vector2.ONE * side * K
		fly.pivot_offset = fly.size * 0.5
		trail.position = -fly.size * 0.35
		trail.size = fly.size * 1.7
		trail.modulate.a = 0.75 * sin(PI * u)
		# The old badge and words make way as it comes.
		var make_way := TierMoveShow.sm(0.62, 0.95, u)
		if is_instance_valid(old):
			old.modulate.a = 1.0 - make_way
		for label: Label in old_words:
			if is_instance_valid(label):
				label.modulate.a = 1.0 - TierMoveShow.sm(0.5, 0.75, u) + TierMoveShow.sm(0.8, 1.0, u)
		if u >= 0.78 and not words_changed[0]:
			words_changed[0] = true
			_tier_name.text = Tiers.NAMES[to]
			_tier_name.add_theme_color_override("font_color", DesignKit.pick(Tiers.INKS[to]))
			_tier_note.text = Tiers.group_text(to), 0.0, 1.0, FLY_TIME)
	path.tween_callback(func() -> void:
		fly.queue_free()
		_land_badge(to))


## The new tier takes its place in the box: a soft settle and a ring of
## light. (Its badge was made with the news, hidden, so nothing stutters.)
func _land_badge(to: int) -> void:
	_news_leaving = false
	if _tier_badge == null:
		return
	var box := _tier_badge.get_parent() as Control
	var at := _tier_badge.position
	var side := _tier_badge.size
	_tier_badge.queue_free()
	if _tier_next == null:
		_tier_next = Tiers.shine(DesignKit.picture(Tiers.badge(to)), to)
		_tier_next.position = at
		_tier_next.size = side
		box.add_child(_tier_next)
	_tier_badge = _tier_next
	_tier_next = null
	_tier_badge.modulate.a = 1.0
	_tier_name.text = Tiers.NAMES[to]
	_tier_name.add_theme_color_override("font_color", DesignKit.pick(Tiers.INKS[to]))
	_tier_note.text = Tiers.group_text(to)
	_tier_name.modulate.a = 1.0
	_tier_note.modulate.a = 1.0
	_dye_in(to)
	if _calm:
		return
	FramePacer.wake(0.9)
	var ring := DesignKit.picture(VaultChest.soft_texture(), Color(TierMoveShow.GLOW[to], 0.85))
	ring.stretch_mode = TextureRect.STRETCH_SCALE
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.position = at + side * 0.5 - side
	ring.size = side * 2.0
	ring.pivot_offset = side
	box.add_child(ring)
	box.move_child(ring, _tier_badge.get_index())
	var flash := ring.create_tween().set_parallel()
	flash.tween_property(ring, "scale", Vector2.ONE * 1.5, 0.7).from(Vector2.ONE * 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	flash.tween_property(ring, "modulate:a", 0.0, 0.7).from(1.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	flash.chain().tween_callback(ring.queue_free)
	_tier_badge.pivot_offset = side * 0.5
	_tier_badge.create_tween().tween_property(_tier_badge, "scale", Vector2.ONE, 0.5).from(Vector2.ONE * 1.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## The first three's cloths take the new tier's colours, one after another
## (first, second, third).
func _dye_in(to: int) -> void:
	var banners := _dye_banners.duplicate()
	_dye_banners.clear()
	banners.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) < int(b[1]))
	for index: int in banners.size():
		var banner: ClothBanner = banners[index][0]
		var rank := int(banners[index][1])
		var look := LeaderboardKit.tier_cloth(to, rank)
		# This week's player rolls in with the cloth (else only the colour).
		var newcomer: Dictionary = banners[index][2]
		var change := func(seconds: float) -> void:
			if not is_instance_valid(banner):
				return
			if newcomer.is_empty():
				banner.change_look(look, seconds)
			else:
				LeaderboardKit.roll_in_player(banner, newcomer, look, rank, false, false, seconds)
		if _calm:
			change.call(0.0)
			continue
		get_tree().create_timer(ROLL_WAIT + ROLL_GAP * index).timeout.connect(change.bind(ROLL_SECONDS))


# --- The list ------------------------------------------------------------------------------

func _show_time_left() -> void:
	if _left == null:
		return
	_left.text = LeaderboardWeek.left_text(LeaderboardWeek.now()).trim_suffix(" left")


func _build_list(y: float, players: Array) -> void:
	var tiered := _scope == LeaderboardSource.TIER
	_scroll = ScrollContainer.new()
	_scroll.name = "List"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 14
	DesignKit.place(_scroll, 0, y, W, _height - YOU_HEIGHT - y, _page)
	_list = Control.new()
	_list.mouse_filter = Control.MOUSE_FILTER_PASS
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	_rows_from = 0.0
	if tiered:
		# The tier's banners go up with the list, to leave it all the room.
		_hang_three(players, _stage(_list, 12, 0))
		_rows_from = STAGE_HEIGHT + 8.0
		_zone_lines(int(_board["tier"]))
	var count := maxi(players.size() - 3, 0)
	var end := _row_y(count)
	_list.custom_minimum_size.y = DesignKit.px(end + 30.0)
	if not tiered:
		LeaderboardKit.text("Top %d of %s players" % [players.size(), LeaderboardSource.commas(int(_board["total"]))], 700, 11, LeaderboardKit.SOFT, 14, end, 362, 24, _list)
	for index: int in mini(ceili((_height - YOU_HEIGHT - y) / ROW_STEP) + 2, count):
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


## The places after which a line runs across the tier's group.
func _line_places() -> Array[int]:
	var places: Array[int] = []
	if _scope == LeaderboardSource.TIER and not _board.is_empty():
		var tier: int = _board["tier"]
		if Tiers.UP[tier] > 0:
			places.append(Tiers.UP[tier])
		if Tiers.STAY[tier] < Tiers.GROUP:
			places.append(Tiers.STAY[tier])
	return places


## Where row [param at] (0: the 4th place) begins.
func _row_y(at: int) -> float:
	var y := _rows_from + at * ROW_STEP
	for place: int in _line_places():
		if at + 3 >= place:
			y += STRIP_STEP
	return y


func _zone_lines(tier: int) -> void:
	for place: int in _line_places():
		var up := place == Tiers.UP[tier]
		var words := "TOP %d MOVE UP TO %s" % [place, Tiers.NAMES[mini(tier + 1, Tiers.LEGEND)].to_upper()] if up else "%d TO %d MOVE DOWN TO %s" % [place + 1, Tiers.GROUP, Tiers.NAMES[maxi(tier - 1, 0)].to_upper()]
		var strip := LeaderboardKit.pill(LeaderboardKit.UP_STRIP if up else LeaderboardKit.DOWN_STRIP, Color.TRANSPARENT, 14, _row_y(place - 3) - STRIP_STEP + 1.0, 362, 26, _list)
		strip.name = "LineUp" if up else "LineDown"
		LeaderboardKit.text(("▲  " if up else "▼  ") + words, 800, 11.5, LeaderboardKit.UP if up else LeaderboardKit.DOWN, 0, 0, 362, 26, strip)


## Puts a row at every place on screen; one scrolled away takes the place
## coming in on the other side.
func _place_rows() -> void:
	if _rows.is_empty():
		return
	var players: Array = _board["players"]
	var badge := _scope != LeaderboardSource.TIER
	var from := _scroll.scroll_vertical / K
	var first := maxi(int((from - _rows_from) / ROW_STEP), 0)
	while first > 0 and _row_y(first) > from:
		first -= 1
	for at: int in range(first, first + _rows.size()):
		var row := _rows[at % _rows.size()]
		row.visible = at + 3 < players.size()
		if row.visible and int(row.get_meta("at")) != at:
			row.set_meta("at", at)
			row.position = Vector2(DesignKit.px(14.0), DesignKit.px(_row_y(at)))
			row.show_player(players[at + 3], badge)


## The player's own place, always in sight at the bottom.
## [param zone]: in My tier, [words, their colour, how far up the group].
func _you_bar(rank: int, climbed: int, note: String = "", zone: Array = []) -> void:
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
	LeaderboardKit.country(String(me["country"]), 12, LeaderboardKit.SOFT, 157, 13, 126, bar, false, "Top %d%%" % int(_board["percent"]) if rank > 0 and note.is_empty() and zone.is_empty() else "")
	if NamePlate.exists(String(me["plate"])):
		LeaderboardKit.name_plate(me, 155, 33, 116, 25, bar, LeaderboardKit.INK)
	else:
		LeaderboardKit.name_plate(me, 157, 33, 124, 25, bar, LeaderboardKit.INK, false)
	LeaderboardKit.fitted(LeaderboardKit.points_text(int(me["points"])), 800, 17, 11, LeaderboardKit.INK, 284, 12, 92, 26, bar, HORIZONTAL_ALIGNMENT_RIGHT)
	if zone.is_empty():
		DesignKit.place(Tiers.shine(DesignKit.picture(Tiers.small_badge(int(me.get("tier", _store.tier)))), int(me.get("tier", _store.tier))), 284, 33, 30, 30, bar).name = "TierBadge"
	if climbed != 0:
		LeaderboardKit.text("%s %s" % ["▲" if climbed > 0 else "▼", LeaderboardSource.commas(absi(climbed))], 700, 12, LeaderboardKit.UP if climbed > 0 else LeaderboardKit.DOWN, 314, 37, 62, 18, bar, HORIZONTAL_ALIGNMENT_RIGHT)
	var words := note
	if not zone.is_empty():
		words = zone[0]
		LeaderboardKit.pill(LeaderboardKit.YOU_TRACK, Color.TRANSPARENT, 16, 71, 358, 5, bar)
		if float(zone[2]) > 0.0:
			LeaderboardKit.pill(zone[1] if zone[1] != LeaderboardKit.SOFT else LeaderboardKit.BAR_UP, Color.TRANSPARENT, 16, 71, maxf(358 * float(zone[2]), 5), 5, bar)
	elif words.is_empty():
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
	LeaderboardKit.fitted(words, 700, 12, 9, LeaderboardKit.SOFT if zone.is_empty() else zone[1], 16, 80, 358, 18, bar)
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
	LeaderboardKit.halo(-30, 20, 240, 280, sheet)
	LeaderboardKit.rod(10, 22, 150, sheet, true)
	var rank := int(player.get("rank", 0))
	var mine: bool = player.get("me", false)
	var tier := Tiers.valid(int(player.get("tier", _store.tier)))
	var tiered := _scope == LeaderboardSource.TIER
	# The same cloth as on the board; everyone below the third wears navy.
	var look := LeaderboardKit.tier_cloth(tier, rank) if tiered and rank > 0 else LeaderboardKit.rank_cloth(rank)
	var banner := LeaderboardKit.player_banner(player, look, Vector2(134, 250 if rank in [1, 2, 3] and not tiered else 274), rank, rank in [1, 2, 3] and not tiered, false)
	_hang(banner, 21, 40, sheet)
	var close := DesignKit.button("CardClose", DesignKit.box(LeaderboardKit.CARD, LeaderboardKit.LINE, 15))
	DesignKit.place(close, 328, 16, 46, 46, sheet)
	var cross := Control.new()
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.draw.connect(func() -> void:
		for line: Array in [[Vector2(17, 17), Vector2(29, 29)], [Vector2(29, 17), Vector2(17, 29)]]:
			cross.draw_line(line[0] * K, line[1] * K, DesignKit.pick(LeaderboardKit.INK), 2.4 * K, true))
	DesignKit.place(cross, 0, 0, 46, 46, close)
	_on_press(close, close_card)
	LeaderboardKit.text("TITLE", 800, 11, LeaderboardKit.GOLD_TEXT, 178, 18, 140, 16, sheet, HORIZONTAL_ALIGNMENT_LEFT)
	LeaderboardKit.fitted(String(Rank.for_points(int(player["all_points"]))["name"]), 800, 15, 11, LeaderboardKit.INK, 178, 34, 146, 26, sheet, HORIZONTAL_ALIGNMENT_LEFT)
	var streak := int(player["streak"])
	_card_line(0, "Level", LeaderboardSource.commas(int(player["level"])), "", sheet)
	_card_line(1, "Total points", LeaderboardSource.commas(int(player["all_points"])), "", sheet)
	_card_line(2, "Streak", LeaderboardSource.commas(streak), "day" if streak == 1 else "days", sheet)
	DesignKit.place(Tiers.shine(DesignKit.picture(Tiers.small_badge(tier)), tier), 166, 262, 64, 64, sheet).name = "TierBadge"
	LeaderboardKit.text(Tiers.NAMES[tier], 800, 19, Tiers.INKS[tier], 234, 268, 130, 28, sheet, HORIZONTAL_ALIGNMENT_LEFT)
	LeaderboardKit.text("Current tier", 600, 12.5, LeaderboardKit.SOFT, 234, 295, 130, 20, sheet, HORIZONTAL_ALIGNMENT_LEFT)
	LeaderboardKit.text("WEARING", 800, 11, LeaderboardKit.GOLD_TEXT, 20, 350, 200, 20, sheet, HORIZONTAL_ALIGNMENT_LEFT)
	_wearing_row(String(player["frame"]), false, 374, mine, sheet)
	_wearing_row(String(player["plate"]), true, 452, mine, sheet)
	# Somebody else's own photo: the player may report it (hidden for them at
	# once, and for everyone after PhotoCache.HIDE_AT reports).
	if not mine and String(player.get("avatar", "")) == AvatarCatalog.PHOTO and player.has("id") and not PhotoCache.is_hidden(String(player["id"])):
		var report := DesignKit.button("ReportPhoto", DesignKit.box(Color.TRANSPARENT, Color.TRANSPARENT, 10))
		DesignKit.place(report, 230, 318, 140, 28, sheet)
		var words := LeaderboardKit.text("Report photo", 700, 12.5, LeaderboardKit.SOFT, 4, 0, 136, 28, report, HORIZONTAL_ALIGNMENT_LEFT)
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_on_press(report, func() -> void:
			_open_report_reasons(sheet, func(reason: String) -> void:
				words.text = "Reported · hidden"
				report.disabled = true
				PhotoCache.report(String(player["id"]), reason)))
	if not _calm:
		shade.modulate.a = 0.0
		sheet.position.y = DesignKit.px(_height)
		var slide := _card.create_tween().set_parallel()
		slide.tween_property(shade, "modulate:a", 1.0, 0.2)
		slide.tween_property(sheet, "position:y", DesignKit.px(sheet_y), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## An icon, a few small words and a gold number; a hairline below.
func _card_line(index: int, heading: String, value: String, unit: String, sheet: Control) -> void:
	var y := 76.0 + 60.0 * index
	DesignKit.place(DesignKit.picture(STAT_ICONS[index]), 181, y + (6.0 if index == 2 else 9.0), 36, 42 if index == 2 else 36, sheet)
	LeaderboardKit.text(heading, 600, 12, LeaderboardKit.SOFT, 234, y + 4, 130, 18, sheet, HORIZONTAL_ALIGNMENT_LEFT)
	var number := LeaderboardKit.fitted(value, 800, 21, 13, LeaderboardKit.NUMBER, 234, y + 21, 138.0 if unit.is_empty() else 100.0, 28, sheet, HORIZONTAL_ALIGNMENT_LEFT)
	number.name = ["CardLevel", "CardPoints", "CardStreak"][index]
	if not unit.is_empty():
		LeaderboardKit.text(unit, 700, 13, LeaderboardKit.GOLD_TEXT, 234 + LeaderboardKit.width_of(value, 800, 21) + 5, y + 27, 50, 20, sheet, HORIZONTAL_ALIGNMENT_LEFT)
	var hair := TextureRect.new()
	hair.texture = _hairline()
	hair.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	DesignKit.place(hair, 234, y + 56, 140, 1.1, sheet)


static var _hair: GradientTexture2D


static func _hairline() -> GradientTexture2D:
	if _hair == null:
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color(Color("E0AE4A"), 0.55), Color(Color("E0AE4A"), 0.0)])
		_hair = GradientTexture2D.new()
		_hair.gradient = fade
		_hair.width = 64
		_hair.height = 1
	return _hair


func _wearing_row(id: String, plate: bool, y: float, mine: bool, sheet: Control) -> void:
	var worn := NamePlate.exists(id) if plate else id != FrameCatalog.NONE
	var shop := worn and not mine and SHOP_ITEMS.has(id)
	var row := LeaderboardKit.pill(LeaderboardKit.CARD, Color("E8B44C") if worn else LeaderboardKit.LINE, 16, y, 358, 68, sheet, 18.0)
	LeaderboardKit.pill(Color("FFF1D1"), Color.TRANSPARENT, 10, 8, 60, 52, row, 12.0)
	if plate and worn:
		var bar := NamePlate.new()
		bar.plate_id = id
		DesignKit.place(bar, 13, 27.5, 54, 13, row)
	elif worn:
		# The frame alone.
		var frame := AnimatedFrame.new()
		frame.load_in_background = true
		DesignKit.place(frame, 15, 9, 50, 50, row)
		frame.frame_id = id
	LeaderboardKit.text("NAME PLATE" if plate else "FRAME", 800, 10.5, LeaderboardKit.GOLD_TEXT, 84, 12, 160, 18, row, HORIZONTAL_ALIGNMENT_LEFT)
	LeaderboardKit.fitted(NamePlate.name_of(id) if plate else String(FrameCatalog.find(id)["name"]), 800, 15, 11, LeaderboardKit.INK, 84, 30, 150 if shop else 260, 26, row, HORIZONTAL_ALIGNMENT_LEFT)
	if shop:
		var see := DesignKit.button("SeeInShop_" + id)
		DesignKit.place(see, 236, 10, 114, 48, row)
		var words := LeaderboardKit.text("See in Shop", 800, 12, LeaderboardKit.GOLD_TEXT, 0, 0, 86, 48, see, HORIZONTAL_ALIGNMENT_RIGHT)
		DesignKit.place(DesignKit.picture(CHEVRON, DesignKit.pick(LeaderboardKit.GOLD_TEXT)), 90, 16, 16, 16, see)
		LeaderboardKit.press_feel(see, words)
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
	_reasons = null


## "Why report this photo?": the reasons over the player card; [param chosen]
## gets the reason's id. Cancel (or back) reports nothing.
func _open_report_reasons(sheet: Control, chosen: Callable) -> void:
	if _reasons != null:
		return
	var shades: Array = LeaderboardKit.SHEET[0 if Palette.is_light else 1]
	_reasons = LeaderboardKit.gradient(shades[0], shades[1], DesignKit.pick(LeaderboardKit.STAGE_EDGE), 28.0, 1.2)
	_reasons.name = "ReportReasons"
	_reasons.mouse_filter = Control.MOUSE_FILTER_STOP
	DesignKit.place(_reasons, 0, 0, W, CARD_HEIGHT + 40, sheet)
	LeaderboardKit.text("Why report this photo?", 800, 19, LeaderboardKit.INK, 20, 26, W - 40, 30, _reasons)
	LeaderboardKit.text("It is hidden for you right away.", 600, 12.5, LeaderboardKit.SOFT, 20, 58, W - 40, 20, _reasons)
	for index: int in PhotoCache.REASONS.size():
		var pair: Array = PhotoCache.REASONS[index]
		var row := DesignKit.button("Reason_" + String(pair[0]), DesignKit.box(LeaderboardKit.CARD, LeaderboardKit.LINE, 14))
		DesignKit.place(row, 24, 94 + 54 * index, W - 48, 46, _reasons)
		LeaderboardKit.text(String(pair[1]), 700, 15, LeaderboardKit.INK, 0, 0, W - 48, 46, row).mouse_filter = Control.MOUSE_FILTER_IGNORE
		var id := String(pair[0])
		_on_press(row, func() -> void:
			_close_report_reasons()
			chosen.call(id))
	var cancel := DesignKit.button("ReasonCancel", DesignKit.box(Color.TRANSPARENT, Color.TRANSPARENT, 14))
	DesignKit.place(cancel, 24, 94 + 54 * PhotoCache.REASONS.size() + 4, W - 48, 40, _reasons)
	LeaderboardKit.text("Cancel", 700, 14, LeaderboardKit.SOFT, 0, 0, W - 48, 40, cancel).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_on_press(cancel, _close_report_reasons)


func _close_report_reasons() -> void:
	if _reasons != null:
		_reasons.queue_free()
		_reasons = null


## TEST: the open reasons list (null when closed).
func get_report_reasons() -> Control:
	return _reasons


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
	Analytics.event("leaderboard_join", {"country": _profile.country})
	# A soft welcome (the daily gift's airy lift).
	if _feedback != null:
		_feedback.play(Feedback.Sound.COLLECT)
	# On the leaderboard the country is kept until the week's results.
	_profile.lock_country()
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
	var news := not _store.get_tier_news().is_empty()
	_on_press(LeaderboardKit.gold_button("ClimbButton", "SEE YOUR TIER" if news else "LET'S CLIMB", 16, y + 142, 358, _page), _leave_results.bind(LeaderboardSource.WEEK))
	_on_press(LeaderboardKit.link_button("LastWeekTop", "See last week's top 100", 75, y + 202, 240, LeaderboardKit.GOLD_TEXT, _page), _leave_results.bind(LeaderboardSource.LAST_WEEK))
	if not country.is_empty():
		_source.request(LeaderboardSource.COUNTRY, LeaderboardSource.LAST_WEEK, me)


func _leave_results(period: String) -> void:
	_store.results_seen(_result_rank)
	_page_kind = Page.NONE
	if period == LeaderboardSource.WEEK and not _store.get_tier_news().is_empty():
		_show_tier_news()
	else:
		choose(LeaderboardSource.GLOBAL, period)


# --- No internet -----------------------------------------------------------------------------------

func _show_offline() -> void:
	# A soft knock when the page turns offline (not on every redraw).
	if _page_kind != Page.OFFLINE and _feedback != null:
		_feedback.play(Feedback.Sound.NOTICE)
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
