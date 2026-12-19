class_name ShopPreview
extends Control
## The Shop's try-it page for a theme or a chain skin (Figma "Shop Preview"):
## a real little board to tap, a switch between it and what the player uses
## now, close-ups of everything it brings, and the buy bar. Swiping the board
## goes to the next one. Once bought, the bar puts it on.

signal back_requested
signal buy_requested(product: String)
signal use_requested(product: String)

const INNER := 358.0
const BAR := 100.0
const OWNED_FILL := [Color("DDF3EC"), Color("12332E")]
const OWNED_INK := [Color("12695A"), Color("3BD9BD")]
## A swipe across the board at least this long (screen pixels) turns the page.
const SWIPE := 90.0
## The cleared board comes back after this long.
const REFILL := 0.9
## A chain skin breaks one chain by itself, until the player touches it.
const DEMO_AFTER := 1.4
const DEMO_EVERY := 4.0

var _groups: Array = []
var _product := ""
var _shop: ShopStore
## What the player wears now: the dressed theme and its name.
var _worn: Dictionary = ArrowTheme.THEMES[0]
var _worn_skin := ""
var _comparing := false
var _touched := false
var _calm := false
var _feedback: Feedback
var _own_sounds := ""
var _press := Vector2.ZERO
var _pressing := false
var _demo_at := 0.0
var _refill_at := 0.0

var _canvas := Control.new()
var _back: Button
var _title: Label
var _pill: Panel
var _pill_text: Label
var _frame: Panel
var _stage := BoardStage.new()
var _touch := Control.new()
var _hint: Label
var _compare: Button
var _knob: Panel
var _sides: Array[Label] = []
var _heading: Label
var _close_ups: Array[BoardStage] = []
var _trail := TrailShow.new()
var _extra: Array[Control] = []
var _captions: Array[Label] = []
var _bar := Panel.new()
var _bar_canvas := Control.new()
var _bar_title: Label
var _bar_note: Label
var _buy: Button
var _buy_text: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var ground := TextureRect.new()
	var colors: Array = ShopScreen.BG[0] if Palette.is_light else ShopScreen.BG[1]
	ground.texture = ShopScreen._gradient_texture(colors[0], colors[2], true, colors[1], 0.55)
	ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ground.stretch_mode = TextureRect.STRETCH_SCALE
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ground)
	_canvas.name = "PreviewPage"
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_build_header()
	_build_board()
	_build_compare()
	_build_close_ups()
	_build_bar()
	resized.connect(_fit)
	_fit()


# --- For the Shop and the tests -------------------------------------------------

## [param groups]: lists of products; a swipe stays inside the product's own.
func setup(shop: ShopStore, groups: Array, calm: bool) -> void:
	_shop = shop
	_groups = groups
	_calm = calm
	_trail.moving = not calm


## What the player wears now, to compare with ([param worn] already dressed).
func set_worn(worn: Dictionary, chain_skin: String) -> void:
	_worn = worn
	_worn_skin = chain_skin
	if visible:
		refresh()


func set_feedback(feedback: Feedback) -> void:
	_feedback = feedback


func open(product: String) -> void:
	if not visible and _feedback != null:
		_own_sounds = _feedback.arrow_theme
	_product = product
	_comparing = false
	_touched = false
	visible = true
	set_process(true)
	refresh()
	if _calm:
		return
	modulate.a = 0.0
	_canvas.position.y = DesignKit.px(30)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "modulate:a", 1.0, 0.2)
	tween.tween_property(_canvas, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close() -> void:
	if not visible:
		return
	visible = false
	_stage.live = false
	set_process(false)
	if _feedback != null:
		_feedback.arrow_theme = _own_sounds


func get_product() -> String:
	return _product


func get_title() -> String:
	return _title.text


func get_count_text() -> String:
	return _pill_text.text


func get_buy_button() -> Button:
	return _buy


func get_buy_text() -> String:
	return _buy_text.text


func get_toggle() -> Button:
	return _compare


func is_comparing() -> bool:
	return _comparing


func get_board_view() -> BoardView:
	return _stage.get_board_view()


## The next ([param step] 1) or the previous (-1) product of its kind.
func turn(step: int) -> void:
	var group := _group()
	if group.size() < 2:
		return
	_product = group[posmod(group.find(_product) + step, group.size())]
	_comparing = false
	_touched = false
	refresh()
	if _calm:
		return
	_canvas.position.x = _canvas_x() + DesignKit.px(60.0 * step)
	_canvas.modulate.a = 0.3
	var tween := create_tween().set_parallel()
	tween.tween_property(_canvas, "position:x", _canvas_x(), 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_canvas, "modulate:a", 1.0, 0.2)


# --- What is shown --------------------------------------------------------------

func _group() -> Array:
	for group: Array in _groups:
		if group.has(_product):
			return group
	return [_product]


func _is_chain() -> bool:
	return not ChainSkin.of_shop_item(_product).is_empty()


## The board's look with the product on it. A chain skin goes on the theme
## the player uses now.
func _dressed() -> Dictionary:
	if _is_chain():
		var own := ChainSkin.dress(_worn, ChainSkin.of_shop_item(_product)).duplicate()
		own["lock_break"] = ""
		return own
	return ArrowTheme.of_shop_item(_product)


func _owned() -> bool:
	return _shop != null and not _shop.can_buy(_product)


func _in_use() -> bool:
	if _is_chain():
		return ArrowTheme.chain_of(_worn) == ArrowTheme.chain_of(_dressed())
	return String(_worn["id"]) == String(_dressed().get("id", ""))


func refresh() -> void:
	if _product.is_empty() or not is_node_ready():
		return
	var title := String(ShopStore.PRODUCTS[_product]["name"])
	var group := _group()
	var owned := _owned()
	_title.text = title
	_pill_text.text = "Owned" if owned else "%d of %d" % [group.find(_product) + 1, group.size()]
	_pill.visible = owned or group.size() > 1
	DesignKit.ink(_pill_text, OWNED_INK if owned else DesignKit.CREAM_INK)
	_pill.add_theme_stylebox_override("panel", DesignKit.box(OWNED_FILL if owned else DesignKit.CREAM, Color.TRANSPARENT, 14))
	var wide := _pill_text.get_theme_font("font").get_string_size(_pill_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _pill_text.get_theme_font_size("font_size")).x + DesignKit.px(26)
	_pill.size.x = wide
	_pill_text.size.x = wide
	_pill.position.x = DesignKit.px(374) - wide
	_show_board()
	_show_compare(title)
	_show_close_ups()
	_show_bar()


func _show_board() -> void:
	var theme := _worn if _comparing else _dressed()
	_stage.show_theme(theme)
	_stage.live = not _calm or _touched
	_stage.get_board_view().idle_animations = not _calm
	_refill(false)
	if _feedback != null:
		_feedback.arrow_theme = theme["id"]
	_show_hint()


func _show_hint() -> void:
	var chains := _is_chain()
	if _comparing:
		_hint.text = "These are the chains you use now." if chains else "This is the theme you use now."
	elif _touched:
		_hint.text = "The board refills when you clear it."
	elif _owned():
		_hint.text = "Tap an arrow to play with it."
	elif _group().size() > 1:
		_hint.text = "Tap an arrow to try it. Swipe to see other %s." % ("chains" if chains else "themes")
	else:
		_hint.text = "Tap an arrow to try it."


func _show_compare(title: String) -> void:
	# A chain skin is compared with the chains in use, a theme with the theme.
	var mine := ChainSkin.name_of(_worn_skin) if _is_chain() and ChainSkin.exists(_worn_skin) else String(_worn["name"])
	_sides[0].text = "%s · %s" % ["In use" if _owned() else "Yours", mine]
	_sides[1].text = title
	for index: int in 2:
		var on := (index == 0) == _comparing
		DesignKit.weigh(_sides[index], 900 if on else 800)
		DesignKit.ink(_sides[index], DesignKit.GOLD_INK if on else DesignKit.MUTED)
	_knob.position.x = DesignKit.px(4 if _comparing else 181)


func _show_bar() -> void:
	var owned := _owned()
	var worn := owned and _in_use()
	_bar_title.text = "It's yours" if owned else "Yours forever"
	_bar_note.text = "Change it any time in Settings" if owned else "One payment, no renewal"
	_buy_text.text = "In use" if worn else "Use it now" if owned else "Buy for %s" % (_shop.price_of(_product) if _shop != null else "")
	_buy.disabled = worn
	DesignKit.dress(_buy, DesignKit.box(DesignKit.GREY if worn else DesignKit.GOLD, Color.TRANSPARENT, 18))
	DesignKit.ink(_buy_text, DesignKit.GREY_INK if worn else DesignKit.GOLD_INK)


## What it brings, close up. A theme: arrows, chains, locks and trail. A
## chain skin: its chain, its lock, and both breaking.
func _show_close_ups() -> void:
	var chains := _is_chain()
	var theme := _dressed()
	var words: Array = ["Chain", "Lock", "Chain break", "Lock break"] if chains else ["Arrows", "Chains", "Locks", "Trail"]
	for index: int in 4:
		_captions[index].text = words[index]
	for node: Control in _extra:
		node.queue_free()
	_extra.clear()
	for stage: BoardStage in _close_ups:
		stage.show_theme(theme)
	var cell := DesignKit.px(70)
	if chains:
		_zoom_chain(_close_ups[0], cell, false)
		_zoom_chain(_close_ups[1], cell * 1.9, true)
		for index: int in [2, 3]:
			_close_ups[index].set_board(BoardState.new(Vector2i(1, 1)))
			_add_break(_close_ups[index], index == 3, ChainSkin.style_of(ArrowTheme.chain_of(theme)))
	else:
		var one := BoardState.new(Vector2i(1, 1))
		one.add_arrow(Vector2i.ZERO, Arrow.Direction.UP)
		_close_ups[0].set_board(one)
		_close_ups[0].zoom_on(DesignKit.px(82), Vector2(0.5, 0.5))
		_zoom_chain(_close_ups[1], cell, false)
		_zoom_chain(_close_ups[2], cell * 1.9, true)
		_close_ups[3].set_board(BoardState.new(Vector2i(1, 1)))
		_trail.kind = ArrowTheme.exit_trail_of(theme)
		_trail.show_theme(theme)
	_trail.visible = not chains


## The middle of a long chain, or its lock.
func _zoom_chain(stage: BoardStage, cell: float, on_lock: bool) -> void:
	var board := BoardState.new(Vector2i(6, 1))
	var key := board.add_arrow(Vector2i(0, 0), Arrow.Direction.LEFT)
	var locked := board.add_arrow(Vector2i(5, 0), Arrow.Direction.UP)
	board.add_dependency(locked, key)
	stage.set_board(board)
	stage.zoom_on(cell, Vector2(3.0, 0.5))
	if on_lock:
		var view := stage.get_board_view().get_arrow_view(locked)
		var lift := view.get_padlock_offset() / maxf(view.cell_size, 1.0)
		# A little to the left, so the arrow stays out of the picture.
		stage.zoom_on(cell, Vector2(5.38, 0.5) + lift)


## A picture from the middle of the skin's own break.
func _add_break(stage: BoardStage, lock: bool, style: String) -> void:
	var art := Control.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.draw.connect(func() -> void:
		var middle := art.size * 0.5
		if lock:
			PremiumChain.draw_lock(art, style, middle + Vector2(0, art.size.y * 0.16), art.size.y * 0.95, PremiumChain.lock_seconds(style) * 0.45)
			return
		var cell := art.size.y * 0.9
		var from := middle - Vector2(cell * 1.3, 0)
		var to := middle + Vector2(cell * 1.3, 0)
		var links := PremiumChain.links_of(style, from, to, cell)
		PremiumChain.draw_chain_break(art, style, links, PremiumChain.lean_of(style, from, to), cell, PremiumChain.chain_seconds(style, links.size()) * 0.24))
	stage.add_layer(art)
	_extra.append(art)


# --- The board ------------------------------------------------------------------

## The board to try: two chains among free arrows; everything can leave.
static func try_board() -> BoardState:
	var board := BoardState.new(Vector2i(4, 4))
	for x: int in 3:
		board.add_arrow(Vector2i(x, 0), Arrow.Direction.UP)
	board.add_arrow(Vector2i(3, 0), Arrow.Direction.RIGHT)
	var first := board.add_arrow(Vector2i(0, 1), Arrow.Direction.LEFT)
	board.add_dependency(board.add_arrow(Vector2i(3, 1), Arrow.Direction.UP), first)
	board.add_arrow(Vector2i(0, 2), Arrow.Direction.LEFT)
	var second := board.add_arrow(Vector2i(3, 2), Arrow.Direction.RIGHT)
	board.add_dependency(board.add_arrow(Vector2i(1, 2), Arrow.Direction.DOWN), second)
	board.add_arrow(Vector2i(0, 3), Arrow.Direction.RIGHT)
	return board


func _refill(arriving: bool) -> void:
	_refill_at = 0.0
	_demo_at = DEMO_AFTER
	var view := _stage.get_board_view()
	for child: Node in view.get_children():
		if child is PremiumBreak or child is ChainBreakEffect or child is LockBreak:
			child.queue_free()
	_stage.set_board(try_board())
	if arriving and not _calm:
		_play(Feedback.Sound.LEVEL_START)
		view.play_intro()


func _process(delta: float) -> void:
	if not visible:
		return
	# A product on show plays at full speed.
	FramePacer.wake(0.5)
	if _refill_at > 0.0:
		_refill_at -= delta
		if _refill_at <= 0.0:
			_refill(true)
		return
	if _calm or _touched or _comparing or not _is_chain() or _stage.get_board_view().is_intro_playing():
		return
	_demo_at -= delta
	if _demo_at > 0.0:
		return
	_demo_at = DEMO_EVERY
	# The first chain's key, then the arrow it frees, then a fresh board.
	var view := _stage.get_board_view()
	var board := view.get_board()
	if board.get_arrow_at(Vector2i(0, 1)) != null:
		view.tap_at(view.cell_to_local(Vector2i(0, 1)))
	elif board.get_arrow_at(Vector2i(3, 2)) != null:
		view.tap_at(view.cell_to_local(Vector2i(3, 2)))
	else:
		_refill(true)


func _on_touch(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT:
		return
	var view := _stage.get_board_view()
	# The finger is on the canvas, the board in its window: same size, maybe
	# scaled.
	var at := press.position * (_stage.get_window_size() / _touch.size.max(Vector2.ONE)) - view.position
	if press.pressed:
		_press = press.global_position
		_pressing = true
		view.press_at(at)
		return
	if not _pressing:
		return
	_pressing = false
	var moved := press.global_position - _press
	if absf(moved.x) > SWIPE and absf(moved.x) > absf(moved.y) * 1.4:
		view.cancel_press()
		turn(1 if moved.x < 0.0 else -1)
		return
	if not _touched:
		_touched = true
		_stage.live = true
		_show_hint()
	view.release_at(at)


func _play(sound: Feedback.Sound, pitch: float = 1.0) -> void:
	if _feedback != null and visible:
		_feedback.play(sound, pitch)


# --- Layout -----------------------------------------------------------------------

func _canvas_x() -> float:
	return (size.x - DesignKit.px(DesignKit.WIDTH) * DesignKit.fit_of(size.x)) * 0.5


## The board takes the room the rest leaves (never more than the width).
func _fit() -> void:
	if _back == null or size.x <= 0.0:
		return
	var fit := DesignKit.fit_of(size.x)
	var tall := size.y / (DesignKit.K * fit)
	_canvas.scale = Vector2(fit, fit)
	_canvas.position.x = _canvas_x()
	var top := DesignKit.top_of(tall)
	_back.position.y = DesignKit.px(top)
	DesignKit.set_y(_title, top)
	_pill.position.y = DesignKit.px(top + 9)
	# Under the board: hint, compare, heading, close-ups and their words.
	var slack := clampf(remap(tall, 690.0, 867.0, 0.0, 1.0), 0.0, 1.0)
	var bar := lerpf(86.0, 111.0, slack)
	var rest := lerpf(220.0, 262.0, slack)
	var side := clampf(tall - bar - rest - top - 64.0, 150.0, INNER)
	var y := top + 64.0
	DesignKit.place(_frame, 195 - side * 0.5, y, side, side)
	DesignKit.place(_stage, 1, 1, side - 2, side - 2)
	DesignKit.place(_touch, 0, 0, side, side)
	y += side + lerpf(7.0, 12.0, slack)
	DesignKit.set_y(_hint, y)
	y += 16 + lerpf(8.0, 16.0, slack)
	_compare.position.y = DesignKit.px(y)
	y += 48 + lerpf(8.0, 16.0, slack)
	DesignKit.set_y(_heading, y)
	y += 19 + lerpf(5.0, 9.0, slack)
	for stage: BoardStage in _close_ups:
		stage.position.y = DesignKit.px(y)
	y += 85 + 5
	for caption: Label in _captions:
		DesignKit.set_y(caption, y)
	_bar.size = Vector2(size.x, DesignKit.px(bar) * fit)
	_bar.position = Vector2(0, size.y - _bar.size.y)
	_bar_canvas.scale = Vector2(fit, fit)
	_bar_canvas.position = Vector2(_canvas_x(), DesignKit.px(lerpf(-6.0, 0.0, slack)) * fit)


# --- Building -----------------------------------------------------------------------

func _build_header() -> void:
	_back = DesignKit.back_button("PreviewBack")
	_back.position.x = DesignKit.px(16)
	_canvas.add_child(_back)
	_back.pressed.connect(back_requested.emit)
	_title = DesignKit.text("", 900, 28, DesignKit.INK)
	_title.name = "PreviewTitle"
	DesignKit.line(_title, 76, 46, 232, 46, _canvas)
	_pill = DesignKit.panel(DesignKit.box(DesignKit.CREAM, Color.TRANSPARENT, 14))
	DesignKit.place(_pill, 314, 55, 60, 28, _canvas)
	_pill_text = DesignKit.text("", 800, 13, DesignKit.CREAM_INK)
	DesignKit.line(_pill_text, 0, 0, 60, 28, _pill, HORIZONTAL_ALIGNMENT_CENTER)


func _build_board() -> void:
	_frame = DesignKit.panel(DesignKit.box(DesignKit.TILE, DesignKit.EDGE, 24))
	DesignKit.place(_frame, 16, 110, INNER, INNER, _canvas)
	_stage.themed_ground = true
	_stage.corner = DesignKit.px(23)
	_stage.fill = DesignKit.pick(DesignKit.TILE)
	_frame.add_child(_stage)
	var view := _stage.get_board_view()
	view.arrow_exited.connect(func(_arrow: Arrow) -> void: _play(Feedback.Sound.EXIT))
	view.arrow_blocked.connect(func(_arrow: Arrow, _blocker: Arrow) -> void: _play(Feedback.Sound.BLOCKED))
	view.arrow_locked.connect(func(_arrow: Arrow, _keys: Array[Arrow]) -> void: _play(Feedback.Sound.BLOCKED, 0.85))
	view.plain_chain_broken.connect(_play.bind(Feedback.Sound.CHAIN_BREAK))
	view.premium_broken.connect(func(style: String, is_lock: bool) -> void:
		if _feedback != null and visible:
			_feedback.play_break(style, is_lock))
	view.board_cleared.connect(func() -> void: _refill_at = REFILL)
	_touch.name = "TryIt"
	_touch.mouse_filter = Control.MOUSE_FILTER_STOP
	_touch.gui_input.connect(_on_touch)
	_frame.add_child(_touch)
	_hint = DesignKit.text("", 700, 13, DesignKit.MUTED)
	DesignKit.line(_hint, 16, 480, INNER, 16, _canvas, HORIZONTAL_ALIGNMENT_CENTER)


func _build_compare() -> void:
	_compare = DesignKit.button("CompareToggle", DesignKit.box(DesignKit.CREAM, Color.TRANSPARENT, 18))
	DesignKit.place(_compare, 16, 512, INNER, 48, _canvas)
	_knob = DesignKit.panel(DesignKit.box(DesignKit.GOLD, Color.TRANSPARENT, 14))
	DesignKit.place(_knob, 181, 4, 173, 40, _compare)
	for x: float in [4.0, 181.0]:
		_sides.append(DesignKit.line(DesignKit.text("", 800, 14, DesignKit.MUTED), x + 4, 4, 165, 40, _compare, HORIZONTAL_ALIGNMENT_CENTER))
	_compare.pressed.connect(func() -> void:
		_comparing = not _comparing
		_show_board()
		_show_compare(_title.text))


func _build_close_ups() -> void:
	_heading = DesignKit.text("What you get", 900, 15, DesignKit.INK)
	DesignKit.line(_heading, 20, 576, 300, 19, _canvas)
	for index: int in 4:
		var stage := BoardStage.new()
		stage.themed_ground = true
		stage.corner = DesignKit.px(18)
		stage.fill = DesignKit.pick(DesignKit.CREAM)
		DesignKit.place(stage, 16 + 91 * index, 604, 85, 85, _canvas)
		_close_ups.append(stage)
		_captions.append(DesignKit.line(DesignKit.text("", 800, 13, DesignKit.INK), 14 + 91 * index, 694, 89, 16, _canvas, HORIZONTAL_ALIGNMENT_CENTER))
	_trail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_trail.half = DesignKit.px(27)
	_trail.at = Vector2(0.64, 0.5)
	_close_ups[3].add_layer(_trail)
	_close_ups[3].live = true


func _build_bar() -> void:
	var box := DesignKit.box(DesignKit.TILE, DesignKit.EDGE, 0)
	box.set_border_width_all(0)
	box.border_width_top = 2
	_bar.name = "BuyBar"
	_bar.add_theme_stylebox_override("panel", box)
	add_child(_bar)
	_bar_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(_bar_canvas)
	_bar_title = DesignKit.line(DesignKit.text("", 900, 17, DesignKit.INK), 20, 24, 172, 21, _bar_canvas)
	_bar_note = DesignKit.line(DesignKit.text("", 700, 12, DesignKit.MUTED), 20, 50, 174, 15, _bar_canvas)
	_buy = DesignKit.button("PreviewBuy", DesignKit.box(DesignKit.GOLD, Color.TRANSPARENT, 18))
	DesignKit.place(_buy, 196, 22, 178, 54, _bar_canvas)
	_buy_text = DesignKit.line(DesignKit.text("", 900, 17, DesignKit.GOLD_INK), 0, 0, 178, 54, _buy, HORIZONTAL_ALIGNMENT_CENTER)
	_buy.pressed.connect(func() -> void: (use_requested if _owned() else buy_requested).emit(_product))
