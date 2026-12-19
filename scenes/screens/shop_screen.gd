class_name ShopScreen
extends Control
## The Shop (Figma "Shop · v2", page SHOP · PAID PRODUCTS): the Free Daily
## Gift, a Featured carousel, the Starter Bundle (first month only), the Royal
## Set, arrow themes, Remove Ads, hint packs and Streak Freezes, then Restore
## purchases. The page scrolls; the carousel and the themes row swipe.
## Purchases go through ShopStore (no payment yet: see
## ShopStore.test_purchases) and end on the "+20 HINTS" success card.

signal back_requested
## EQUIP NOW on the crown's reveal: wear ShopStore item [param item].
signal equip_requested(item: String)

## Design pixels to screen pixels (the design frame is 390 wide).
const K := 720.0 / 390.0
const DESIGN_WIDTH := 390.0
## Space between one section's card and the next section's label.
const SECTION_GAP := 26.0
const SLIDE_STEP := 349.0
const SLIDE_SECONDS := 6.0
const THEME_STRIP := 668.0
## Finger travel (screen pixels) that makes a touch a drag, not a tap.
const TAP_SLOP := 18.0

const GIFT := preload("res://assets/shop/gift.svg")
const HINT_BULB := preload("res://assets/shop/hint_bulb.svg")
const REMOVE_ADS_ICON := preload("res://assets/shop/remove_ads.svg")
const FREEZE := preload("res://assets/shop/streak_freeze.svg")
const CLOCK := preload("res://assets/shop/clock.svg")
const SMALL_FLAME := preload("res://assets/shop/small_flame.svg")
const STARFIELD := preload("res://assets/shop/starfield.svg")
const THEME_ART := {
	ShopStore.THEME_EMBER: preload("res://assets/shop/theme_ember_forge.png"),
	ShopStore.THEME_MOONLIT: preload("res://assets/shop/theme_moonlit.svg"),
	ShopStore.THEME_CORAL: preload("res://assets/shop/theme_coral_reef.svg"),
	ShopStore.THEME_BLACK: preload("res://assets/shop/theme_black.png"),
	ShopStore.THEME_SOVEREIGN: preload("res://assets/shop/theme_sovereign.svg"),
}
const THEMES: Array[Array] = [
	[ShopStore.THEME_EMBER, "Ember Forge", "With Inferno Energy chains"],
	[ShopStore.THEME_MOONLIT, "Moonlit", "Silver arrows, starlight"],
	[ShopStore.THEME_CORAL, "Coral Reef", "Coral arrows, sea glow"],
	[ShopStore.THEME_BLACK, "Astralite Cosmic", "With Total Eclipse chains"],
]
const CHAIN_ART := {
	ShopStore.CHAIN_BUTTERFLY: preload("res://assets/shop/chain_butterfly_court.png"),
	ShopStore.CHAIN_PHOENIX: preload("res://assets/shop/chain_phoenix_flight.png"),
}
const CHAINS: Array[Array] = [
	[ShopStore.CHAIN_BUTTERFLY, "Butterfly Court", "The chain flies away"],
	[ShopStore.CHAIN_PHOENIX, "Phoenix Flight", "A firebird breaks free"],
]
const STAGE_FILL := [Color("FFF4DC"), Color("141A30")]
const PACKS: Array[Array] = [
	[ShopStore.HINTS_5, "5", ""],
	[ShopStore.HINTS_20, "20", "MOST POPULAR"],
	[ShopStore.HINTS_100, "100", "BEST VALUE"],
]
const GOLD_TEXT: Array[Color] = [Color("FFF1B8"), Color("EDC472"), Color("D9A23E")]

# Colours as [light, dark].
const BG := [[Color("FFFDF8"), Color("FFF7EC"), Color("FFF0DE")], [Color("0C1020"), Color("111629"), Color("161B30")]]
const SUN := [Color("FFB86B"), Color("6A4A3A")]
const INK := [Color("1F2233"), Color("FFF6E7")]
const MUTED := [Color("8A8E9C"), Color("A5B0CD")]
const KICKER := [Color("9C6B1C"), Color("E8B04A")]
const CONTROL_TOP := [Color("FFFFFF"), Color("1C2340")]
const CONTROL_EDGE := [Color("F1DFBF"), Color("343D58")]
const PILL_FILL := [Color(1, 1, 1, 0.9), Color("1C2340")]
const PILL_EDGE := [Color("EBD3A0"), Color("343D58")]
const CREAM_TOP := [Color("FFFEFA"), Color("1C2340")]
const CREAM_BOTTOM := [Color("FFF4E2"), Color("161C33")]
const WHITE_CARD := [Color(1, 1, 1, 0.92), Color("1C2340")]
const WHITE_EDGE := [Color("EBD3A0"), Color("343D58")]
const POPULAR_TOP := [Color("FFF8E6"), Color("2A2214")]
const POPULAR_BOTTOM := [Color("FFEFC9"), Color("221A0E")]
const STARTER_BOTTOM := [Color("FFE9BE"), Color("1F1A10")]
const ITEM_FILL := [Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.06)]
const ITEM_EDGE := [Color("EBD3A0"), Color("5A4A2A")]
const PLUS := Color("C08E3A")
const STRIKE := [Color("A08A6A"), Color("8A7A60")]
const GIFT_TOP := [Color("E9FBF6"), Color("12332E")]
const GIFT_BOTTOM := [Color("D4F3EA"), Color("0F2925")]
const GIFT_EDGE := [Color("8FDCCB"), Color("2A6B5E")]
const GIFT_KICKER := [Color("17806F"), Color("3BD9BD")]
const GIFT_SOFT := [Color("4E8F82"), Color("7FC9B8")]
const CLAIMED_FILL := [Color("F3F1EC"), Color("1E2236")]
const CLAIMED_EDGE := [Color("E2DCCF"), Color("343D58")]
const ICE_TOP := [Color("F1FAFF"), Color("15263A")]
const ICE_BOTTOM := [Color("DDF1FF"), Color("112033")]
const ICE_EDGE := [Color("9FDBFF"), Color("2F5F8A")]
const ICE_SOFT := [Color("4E7EA8"), Color("8FC4EE")]
const POPUP_TOP := [Color("FFFEFA"), Color("1C2340")]
const POPUP_BOTTOM := [Color("FFF2D9"), Color("161C33")]
const POPUP_BODY := [Color("5A5E6E"), Color("C4C7DA")]
const RECEIPT_FILL := [Color("FFFFFF"), Color("242C48")]

var _scroll := ScrollContainer.new()
var _holder := Control.new()
var _canvas := Control.new()
var _sun := TextureRect.new()
var _back_button := Button.new()
var _hints_pill := Panel.new()
var _hints_label := Label.new()
var _gift_card := GradientCard.new()
var _gift_art: TextureRect
var _wobble: Tween
var _gift_title := Label.new()
var _gift_sub := Label.new()
var _gift_button: ShopButton
var _blocks: Array[Control] = []
var _starter_block := Control.new()
var _starter_timer := Label.new()
var _starter_pill := Panel.new()
var _strip := Control.new()
var _slides: Array[Control] = []
var _dots: Array[Panel] = []
var _slide_count := Label.new()
var _slide := 0
var _slide_timer := Timer.new()
var _slide_tween: Tween
var _theme_row := Control.new()
var _theme_strip := Control.new()
## Every price button, by product id.
var _buttons: Dictionary[String, ShopButton] = {}
## Every price button (a product can have two: its featured slide and its card).
var _all_buttons: Array[ShopButton] = []
var _clock := Timer.new()
var _overlay := Control.new()
## Asked before every purchase: what it is, its price, Cancel or BUY.
var _confirm := PurchaseConfirm.new()
var _popup := Control.new()
var _popup_icon := TextureRect.new()
var _popup_title := MetalLabel.new()
var _popup_body := Label.new()
var _popup_receipt := Label.new()
var _popup_button: ShopButton
var _toast := Label.new()
var _toast_tween: Tween
## Every name written on a Royal Name Plate, and the point it stays centred on.
var _plate_names: Dictionary[Label, Vector2] = {}
## The Royal Set whole (shown until the crown is the player's, and again once
## both are), and with just the name plate left to buy.
var _royal_whole: Array[Control] = []
var _royal_rest: Array[Control] = []
## "Purchased" over the frame and the plate, where the set is listed.
var _crown_marks: Array[Control] = []
var _plate_marks: Array[Control] = []
var _royal_dimmed: Array[Control] = []
var _rs_line := Label.new()
var _rs_note := Label.new()
var _rd_own := Label.new()
var _popup_plate: NamePlate
var _loops: Array[Tween] = []
var _preview_layer := ShopPreview.new()
var _crowns: Array[SovereignFrame] = []
var _detail_layer := Control.new()
var _rd_canvas := Control.new()
var _rd_bar := Panel.new()
var _rd_bar_content := Control.new()
var _rd_buy: ShopButton
var _rd_note := Label.new()
var _rd_set_price := Label.new()
var _rd_save := Label.new()
var _reveal_layer := Control.new()
## The Sovereign Crown, locked: held shut by two thin steel chains and a padlock,
## with PREVIEW at the bottom (it unlocks for a look before buying).
var _cl_layer := Control.new()
var _cl_canvas := Control.new()
var _cl_crown: SovereignFrame
var _cl_chains := Control.new()
var _cl_lock := Control.new()
## 0: locked; 1: chains gone, the crown alive (the preview).
var _cl_open := 0.0
var _cl_tween: Tween
var _cl_bar := Panel.new()
var _cl_bar_content := Control.new()
var _cl_button: ShopButton
var _cl_buy: ShopButton
var _cl_day := Label.new()
var _cl_fill := Panel.new()
var _cl_status := Label.new()
## Opened on its own (the Daily's crown card): back leaves the Shop.
var _cl_alone := false
var _rv_canvas := Control.new()
var _rv_crown: SovereignFrame
var _rv_words: Array[Control] = []
var _rv_equip: ShopButton
## The reveal frame where the words start to rise (the reflection, 2.4 s
## into the artist's 3 s timing).
const REVEAL_WORDS_FRAME := 58

var _shop: ShopStore
var _hints: HintStore
var _daily: DailyStore
var _today := ""
var _reduced_motion := false
var _fit_scale := 1.0
## Touch tracking: a drag (scroll or swipe) is not a tap.
var _press_at := Vector2.ZERO
var _travel := 0.0
var _swipe_from := Vector2.ZERO
var _swipe_target: Control = null
var _swipe_start := 0.0


func _ready() -> void:
	_build()
	resized.connect(_fit)
	_fit()
	_clock.wait_time = 1.0
	_clock.autostart = true
	_clock.timeout.connect(_tick)
	add_child(_clock)
	_slide_timer.wait_time = SLIDE_SECONDS
	_slide_timer.timeout.connect(func() -> void: _show_slide((_slide + 1) % _slides.size()))
	add_child(_slide_timer)


## [param player_name] is written on the Royal name plate preview.
func setup(shop: ShopStore, hints: HintStore, daily: DailyStore, today: String, player_name: String = "", reduced_motion: bool = false, avatar_id: String = "") -> void:
	if not is_node_ready():
		await ready
	_shop = shop
	_hints = hints
	_daily = daily
	_today = today
	_reduced_motion = reduced_motion
	_preview_layer.setup(shop, [THEMES.map(func(entry: Array) -> String: return entry[0]), CHAINS.map(func(entry: Array) -> String: return entry[0])], reduced_motion)
	_shop.start_starter(int(Time.get_unix_time_from_system()))
	if _hints != null and not _hints.changed.is_connected(_on_hints_changed):
		_hints.changed.connect(_on_hints_changed)
	var shown_name := player_name if not player_name.strip_edges().is_empty() else "Your name"
	for label: Label in _plate_names:
		label.text = shown_name
		label.reset_size()
		label.position = _plate_names[label] - label.size * 0.5
	for crown: SovereignFrame in _crowns:
		crown.animate = not reduced_motion
	_refresh()
	if not _reduced_motion:
		_slide_timer.start()
		_start_loops()


func get_back_button() -> Button:
	return _back_button


## The price button for [param product] (a ShopStore product id).
func get_buy_button(product: String) -> Button:
	return _buttons.get(product)


func get_gift_button() -> Button:
	return _gift_button


func get_gift_text() -> String:
	return _gift_title.text


func get_hints_text() -> String:
	return _hints_label.text


## The button's words ("$2.99", "Owned", "Full").
func get_price_text(product: String) -> String:
	var button: ShopButton = _buttons.get(product)
	return button.label.text if button != null else ""


func is_starter_shown() -> bool:
	return _starter_block.visible


func is_popup_open() -> bool:
	return _overlay.visible


func is_confirm_open() -> bool:
	return _confirm.visible


func get_confirm_buy_button() -> Button:
	return _confirm.get_buy_button()


func get_confirm_cancel_button() -> Button:
	return _confirm.get_cancel_button()


## The confirmation's product name and price.
func get_confirm_texts() -> PackedStringArray:
	return _confirm.get_texts()


func get_popup_title() -> String:
	return _popup_title.text


func get_popup_button() -> Button:
	return _popup_button


## Opens the try-it page for [param product] (a theme or a chain skin).
func open_theme_preview(product: String) -> void:
	_preview_layer.open(product)


func get_preview() -> ShopPreview:
	return _preview_layer


func is_preview_open() -> bool:
	return _preview_layer.visible


func get_preview_title() -> String:
	return _preview_layer.get_title()


func get_preview_buy_button() -> Button:
	return _preview_layer.get_buy_button()


func get_preview_toggle() -> Button:
	return _preview_layer.get_toggle()


## True while the preview shows what the player uses now.
func is_preview_classic() -> bool:
	return _preview_layer.is_comparing()


## What the player wears now ([param theme] already dressed) and the game's
## sounds, for the try-it page.
func set_worn(theme: Dictionary, chain_skin: String, feedback: Feedback = null) -> void:
	if feedback != null:
		_preview_layer.set_feedback(feedback)
	_preview_layer.set_worn(theme, chain_skin)


func get_slide() -> int:
	return _slide


func get_page() -> Control:
	return _canvas


func handle_back() -> bool:
	if _confirm.visible:
		_confirm.close()
		return true
	if _overlay.visible:
		_close_popup()
		return true
	var top := _top_layer()
	if top != null:
		if top == _preview_layer:
			_preview_layer.close()
		top.visible = false
		if top == _cl_layer and _cl_alone:
			back_requested.emit()
		return true
	back_requested.emit()
	return true


# --- State --------------------------------------------------------------------

func _refresh() -> void:
	if _shop == null:
		return
	_on_hints_changed(_hints.get_hints() if _hints != null else 0)
	_show_gift()
	var held := _daily.freezes() if _daily != null else 0
	var best := _daily.best_streak() if _daily != null else 0
	for button: ShopButton in _all_buttons:
		var product: String = button.get_meta("product")
		var price := _shop.price_of(product)
		if product == ShopStore.SOVEREIGN_CROWN and _shop.owns_crown(best):
			button.paint(ShopButton.OWNED, "Owned")
		elif _shop.can_buy(product, held):
			button.paint(button.base_style, price)
		elif product.begins_with("freeze_"):
			button.paint(ShopButton.OWNED, "Full")
		else:
			button.paint(ShopButton.OWNED, "Owned")
	_preview_layer.refresh()
	_show_royal_button()
	_show_crown_locked()
	_starter_block.visible = _shop.starter_seconds_left(int(Time.get_unix_time_from_system())) > 0
	_tick()
	_layout()


func _on_hints_changed(count: int) -> void:
	_hints_label.text = "%d %s" % [count, "hint" if count == 1 else "hints"]
	_hints_label.reset_size()
	var width := _px(6 + 20.7 + 4 + 10) + _hints_label.size.x
	_hints_pill.size = Vector2(width, _px(28))
	_hints_pill.position.x = (_px(DESIGN_WIDTH) - width) * 0.5
	_hints_label.position = Vector2(_px(30.7), (_px(28) - _hints_label.size.y) * 0.5)


func _show_gift() -> void:
	var ready := _shop.gift_ready(_today)
	if ready:
		_gift_card.setup(_c(GIFT_TOP), _c(GIFT_BOTTOM), _c(GIFT_EDGE), _px(22), 2.0)
		_gift_title.text = "1 free hint"
		_gift_sub.text = "A new gift every day"
		_gift_button.paint(ShopButton.TEAL, "CLAIM")
	else:
		_gift_card.setup(_c(CLAIMED_FILL), _c(CLAIMED_FILL), _c(CLAIMED_EDGE), _px(22), 2.0)
		_gift_title.text = "Claimed"
		_gift_sub.text = "Next gift tomorrow"
		_gift_button.paint(ShopButton.OWNED, _countdown())
	_gift_art.rotation = 0.0


func _tick() -> void:
	if _shop == null:
		return
	if not _shop.gift_ready(_today):
		_gift_button.label.text = _countdown()
	var left := _shop.starter_seconds_left(int(Time.get_unix_time_from_system()))
	var days := left / 86400
	var hours := (left % 86400) / 3600
	_starter_timer.text = "Ends in %dd %dh" % [days, hours] if days > 0 else "Ends in %dh %dm" % [hours, (left % 3600) / 60]
	_starter_timer.reset_size()
	_starter_pill.size = Vector2(_px(8 + 11 + 5 + 9) + _starter_timer.size.x, maxf(_px(18), _starter_timer.size.y + _px(2)))
	_starter_timer.position.y = (_starter_pill.size.y - _starter_timer.size.y) * 0.5


func _countdown() -> String:
	var seconds := DailyDate.seconds_until_tomorrow()
	return "%02d:%02d:%02d" % [seconds / 3600, (seconds % 3600) / 60, seconds % 60]


func _claim_gift() -> void:
	if _shop == null or not _shop.claim_gift(_today, _hints):
		return
	if _wobble != null:
		_wobble.kill()
	_refresh()
	_open_popup(GIFT, "+%d HINT" % ShopStore.GIFT_HINTS, "Your free daily gift. You now have %d." % _hints.get_hints(), "Free gift · come back tomorrow")


## A Buy button: asks first (the confirmation card); BUY there buys.
func _buy(product: String) -> void:
	if _shop == null or not _shop.can_buy(product, _daily.freezes() if _daily != null else 0):
		return
	_confirm.calm = _reduced_motion
	_confirm.ask(product, _shop.price_of(product), line_of(product, _hints))


func _purchase(product: String) -> void:
	if _shop == null:
		return
	var price := _shop.price_of(product)
	var just_plate := product == ShopStore.ROYAL_SET and _shop.only_plate_left()
	var grant := _shop.buy(product, _hints, _daily)
	if grant.is_empty():
		return
	_refresh()
	var receipt := "Test purchase · no charge" if ShopStore.test_purchases else "Paid %s · Google Play" % price
	var hints: int = grant["hints"]
	var freezes: int = grant["freezes"]
	match product:
		ShopStore.HINTS_5, ShopStore.HINTS_20, ShopStore.HINTS_100:
			_open_popup(HINT_BULB, "+%d HINTS" % hints, "Added to your hints. You now have %d." % _hints.get_hints(), receipt)
		ShopStore.FREEZE_1, ShopStore.FREEZE_3:
			_open_popup(FREEZE, "+%d %s" % [freezes, "FREEZE" if freezes == 1 else "FREEZES"], "You now hold %d of %d Streak Freezes." % [_daily.freezes(), DailyStore.MAX_FREEZES], receipt)
		ShopStore.REMOVE_ADS:
			_open_popup(REMOVE_ADS_ICON, "ADS REMOVED", "No more ads between levels. Video hints stay optional.", receipt)
		ShopStore.STARTER:
			_open_popup(GIFT, "WELCOME PACK", "Ads removed, %d hints and a Streak Freeze added." % hints, receipt)
		ShopStore.ROYAL_SET, ShopStore.SOVEREIGN_CROWN:
			if just_plate:
				_open_popup(null, "NAME PLATE", "Your set is complete. Wear it in Customize.", receipt)
			else:
				_open_reveal()
		ShopStore.CHAIN_BUTTERFLY, ShopStore.CHAIN_PHOENIX:
			_open_popup(CHAIN_ART[product], String(ShopStore.PRODUCTS[product]["name"]).to_upper(), "Put it on now, or any time in Settings.", receipt)
		_:
			_open_popup(THEME_ART[product], String(ShopStore.PRODUCTS[product]["name"]).to_upper(), "A new arrow theme for every board.", receipt)


func _restore() -> void:
	var count := _shop.restore() if _shop != null else 0
	_show_toast("Purchases are up to date" if count >= 0 else "")


# --- Layout -------------------------------------------------------------------

func _fit() -> void:
	_fit_scale = minf(size.x / _px(DESIGN_WIDTH), 1.25) if size.x > 0.0 else 1.0
	_canvas.scale = Vector2(_fit_scale, _fit_scale)
	_canvas.position.x = (size.x - _px(DESIGN_WIDTH) * _fit_scale) * 0.5
	_layout()
	var sun_size := _px(500) * _fit_scale
	_sun.size = Vector2(sun_size, sun_size)
	_sun.position = Vector2(_canvas.position.x + _px(80) * _fit_scale, _px(-230) * _fit_scale)
	_popup.scale = Vector2(_fit_scale, _fit_scale)
	_popup.position = Vector2((size.x - _px(330) * _fit_scale) * 0.5, (size.y - _px(300) * _fit_scale) * 0.5 + _px(24))
	_toast.position.y = size.y - _px(120)
	var fit := minf(_fit_scale, size.y / _px(844)) if size.y > 0.0 else _fit_scale
	var bar := Vector2(size.x, _px(104) * fit)
	var page_x := (size.x - _px(DESIGN_WIDTH) * fit) * 0.5
	for page: Control in [_rd_canvas, _rv_canvas, _cl_canvas]:
		page.scale = Vector2(fit, fit)
		page.position.x = (size.x - _px(DESIGN_WIDTH) * fit) * 0.5
	_rd_bar.size = bar
	_rd_bar.position = Vector2(0, size.y - bar.y)
	_rd_bar_content.scale = Vector2(fit, fit)
	_rd_bar_content.position.x = page_x
	_cl_bar.size = bar
	_cl_bar.position = Vector2(0, size.y - bar.y)
	_cl_bar_content.scale = Vector2(fit, fit)
	_cl_bar_content.position.x = page_x
	_rv_canvas.position.y = maxf((size.y - _px(844) * fit) * 0.5, 0.0)


## Stacks the sections (the Starter Bundle leaves no gap once it is gone).
func _layout() -> void:
	var y := 230.0
	for block: Control in _blocks:
		if not block.visible:
			continue
		block.position.y = _px(y)
		y += block.size.y / K
	var height := y + 4.0
	_canvas.size.y = _px(height)
	_holder.custom_minimum_size = Vector2(0, _px(height) * _fit_scale)


# --- Touch: taps, swipes ------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var button := event as InputEventMouseButton
		if button.pressed:
			_press_at = button.position
			_travel = 0.0
		elif _swipe_target != null:
			_end_swipe(button.position)
	elif event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		var motion := event as InputEventMouseMotion
		_travel = maxf(_travel, motion.position.distance_to(_press_at))
		if _swipe_target != null:
			_drag_swipe(motion.position)


## [param on_tap] runs when [param button] is tapped, not when a drag that
## began on it scrolls or swipes.
func _tap(button: BaseButton, on_tap: Callable) -> void:
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.pressed.connect(func() -> void:
		var top := _top_layer()
		var layer_ok := top == null or top.is_ancestor_of(button)
		if _travel <= TAP_SLOP and not _overlay.visible and layer_ok:
			on_tap.call())


## Lets [param area] be swiped sideways (the carousel, the themes row).
func _swipeable(area: Control) -> void:
	area.mouse_filter = Control.MOUSE_FILTER_PASS
	area.gui_input.connect(func(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		if press != null and press.button_index == MOUSE_BUTTON_LEFT and press.pressed:
			_swipe_target = area
			_swipe_from = get_global_mouse_position()
			_swipe_start = (_strip if area != _theme_row else _theme_strip).position.x)


func _drag_swipe(at: Vector2) -> void:
	var delta := at - _swipe_from
	if absf(delta.x) < absf(delta.y) or absf(delta.x) < TAP_SLOP:
		return
	var moved := delta.x / (_canvas.get_global_transform().get_scale().x)
	if _swipe_target == _theme_row:
		_theme_strip.position.x = clampf(_swipe_start + moved, -_px(THEME_STRIP - DESIGN_WIDTH), 0.0)
	else:
		_slide_timer.stop()
		_strip.position.x = _swipe_start + moved


func _end_swipe(at: Vector2) -> void:
	var target := _swipe_target
	_swipe_target = null
	if target == _theme_row:
		return
	var delta := at - _swipe_from
	var next := _slide
	if absf(delta.x) > _px(40) and absf(delta.x) > absf(delta.y):
		next = clampi(_slide + (1 if delta.x < 0.0 else -1), 0, _slides.size() - 1)
	_show_slide(next)
	if not _reduced_motion:
		_slide_timer.start()


func _show_slide(index: int) -> void:
	_slide = index
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	var end := -_px(SLIDE_STEP) * index
	if _reduced_motion or not is_inside_tree():
		_strip.position.x = end
	else:
		_slide_tween = create_tween()
		_slide_tween.tween_property(_strip, "position:x", end, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide_count.text = "%d / %d" % [index + 1, _slides.size()]
	_right_label(_slide_count, 370)
	var x := 159.0
	for dot_index: int in _dots.size():
		var dot := _dots[dot_index]
		var wide := dot_index == index
		dot.size = Vector2(_px(18 if wide else 7), _px(7))
		dot.position.x = _px(x)
		(dot.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color("F2C766") if wide else Color(1, 1, 1, 0.25)
		x += (18.0 if wide else 7.0) + 6.0


# --- Popup and toast ----------------------------------------------------------

func _open_popup(icon: Texture2D, title: String, body: String, receipt: String) -> void:
	_popup_icon.texture = icon
	# No picture: the Royal Name Plate, which is drawn.
	_popup_plate.visible = icon == null
	_popup_title.text = title
	_popup_title.reset_size()
	_popup_title.position.x = (_px(330) - _popup_title.size.x) * 0.5
	_popup_body.text = body
	_popup_receipt.text = receipt
	_popup_receipt.reset_size()
	var receipt_box := _popup_receipt.get_parent() as Control
	receipt_box.size.x = _popup_receipt.size.x + _px(28)
	receipt_box.position.x = (_px(330) - receipt_box.size.x) * 0.5
	_popup_receipt.position.x = _px(14)
	_overlay.visible = true
	if _reduced_motion:
		return
	_overlay.modulate.a = 0.0
	_popup_icon.scale = Vector2(0.4, 0.4)
	var tween := create_tween().set_parallel()
	tween.tween_property(_overlay, "modulate:a", 1.0, 0.18)
	tween.tween_property(_popup_icon, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.08)
	_popup_title.play_glint(0.7, 0.3)


func _close_popup() -> void:
	_overlay.visible = false


## The picture of [param product].
static func art_of(product: String) -> Texture2D:
	match product:
		ShopStore.HINTS_5, ShopStore.HINTS_20, ShopStore.HINTS_100:
			return HINT_BULB
		ShopStore.FREEZE_1, ShopStore.FREEZE_3:
			return FREEZE
		ShopStore.REMOVE_ADS:
			return REMOVE_ADS_ICON
		ShopStore.STARTER:
			return GIFT
	return CHAIN_ART.get(product, THEME_ART.get(product, GIFT))


## What [param product] gives, in a line.
static func line_of(product: String, hints: HintStore = null) -> String:
	var info: Dictionary = ShopStore.PRODUCTS[product]
	match product:
		ShopStore.HINTS_5, ShopStore.HINTS_20, ShopStore.HINTS_100:
			return "%d hints added to your %d." % [int(info["hints"]), hints.get_hints() if hints != null else 0]
		ShopStore.FREEZE_1, ShopStore.FREEZE_3:
			return "Keeps your Daily streak safe on a missed day."
		ShopStore.REMOVE_ADS:
			return "No more ads between levels."
		ShopStore.STARTER:
			return "No ads, %d hints and a Streak Freeze." % int(info["hints"])
		ShopStore.SOVEREIGN_CROWN:
			return "Mythic animated avatar frame."
		ShopStore.ROYAL_SET:
			if ShopStore.current != null and ShopStore.current.only_plate_left():
				return "The last piece of your Royal Set."
			return "Sovereign Crown and Royal Name Plate."
	if CHAIN_ART.has(product):
		return "New chains and locks on every theme."
	return "A new arrow theme for every board."


func _show_toast(text: String) -> void:
	if text.is_empty():
		return
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast.text = text
	_toast.reset_size()
	_toast.position.x = (size.x - _toast.size.x) * 0.5
	_toast.visible = true
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.3)
	_toast_tween.tween_callback(func() -> void: _toast.visible = false)


## Idle motion: the gift wobbles until claimed, the stars twinkle and the
## crown's halo breathes. (The hint packs stay still.)
func _start_loops() -> void:
	for tween: Tween in _loops:
		tween.kill()
	_loops.clear()
	if _shop.gift_ready(_today):
		_wobble = create_tween().set_loops()
		_wobble.tween_interval(1.6)
		for angle: float in [-0.12, 0.1, -0.06, 0.0]:
			_wobble.tween_property(_gift_art, "rotation", angle, 0.12)
		_loops.append(_wobble)
	for glow: Control in _canvas.find_children("Breathe*", "", true, false):
		var breathe := create_tween().set_loops()
		breathe.tween_property(glow, "modulate:a", 0.55, 1.8).set_trans(Tween.TRANS_SINE)
		breathe.tween_property(glow, "modulate:a", 1.0, 1.8).set_trans(Tween.TRANS_SINE)
		_loops.append(breathe)


# --- Building -----------------------------------------------------------------

func _build() -> void:
	var back := TextureRect.new()
	var colors: Array = BG[0] if Palette.is_light else BG[1]
	back.texture = _gradient_texture(colors[0], colors[2], true, colors[1], 0.55)
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_sun.texture = _radial_texture(Color(_c(SUN), 0.24))
	_sun.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sun.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sun)
	_scroll.name = "Scroll"
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 14
	add_child(_scroll)
	_holder.mouse_filter = Control.MOUSE_FILTER_PASS
	_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_holder)
	_canvas.name = "Page"
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.size = Vector2(_px(DESIGN_WIDTH), _px(1938))
	_holder.add_child(_canvas)
	_build_header()
	_build_gift()
	_blocks.append(_build_featured())
	_blocks.append(_build_starter())
	_blocks.append(_build_royal())
	_blocks.append(_build_themes())
	_blocks.append(_build_chains())
	_blocks.append(_build_remove_ads())
	_blocks.append(_build_packs())
	_blocks.append(_build_freezes())
	_blocks.append(_build_footer())
	_show_slide(0)
	_build_preview()
	_build_royal_detail()
	_build_crown_locked()
	_build_reveal()
	_build_popup()
	add_child(_confirm)
	_confirm.confirmed.connect(_purchase)
	_toast.name = "Toast"
	_text(_toast, 800, 12, Color.WHITE)
	var toast_box := StyleBoxFlat.new()
	toast_box.bg_color = Color(Color("2B1D08"), 0.88)
	toast_box.set_corner_radius_all(roundi(_px(12)))
	toast_box.content_margin_left = _px(14)
	toast_box.content_margin_right = _px(14)
	toast_box.content_margin_top = _px(6)
	toast_box.content_margin_bottom = _px(6)
	_toast.add_theme_stylebox_override("normal", toast_box)
	_toast.visible = false
	add_child(_toast)


func _build_header() -> void:
	_back_button.name = "BackButton"
	_back_button.flat = true
	_back_button.focus_mode = Control.FOCUS_NONE
	_back_button.tooltip_text = "Back"
	for state: String in ["normal", "hover", "pressed", "focus"]:
		_back_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_tap(_back_button, back_requested.emit)
	_place(_back_button, 18, 18, 44, 44, _canvas)
	var face := _card(_c(CONTROL_TOP), _c(CONTROL_TOP), _c(CONTROL_EDGE), 14, 1.5)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back_button.add_child(face)
	var chevron := Control.new()
	chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chevron.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chevron.draw.connect(func() -> void:
		var points := PackedVector2Array([Vector2(_px(24), _px(13)), Vector2(_px(16), _px(21)), Vector2(_px(24), _px(29))])
		chevron.draw_polyline(points, Color("E8902A"), _px(3.2), true))
	_back_button.add_child(chevron)
	var title := _text(Label.new(), 900, 30, INK)
	title.text = "Shop"
	_at(title, 76, 14, _canvas)
	# Hints owned: the bulb and "3 hints", centred under the title row.
	_hints_pill.name = "HintsOwned"
	_hints_pill.add_theme_stylebox_override("panel", _flat_box(_c(PILL_FILL), _c(PILL_EDGE), 14))
	_hints_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hints_pill.position.y = _px(84)
	_canvas.add_child(_hints_pill)
	_place(_art(HINT_BULB), 6, 4, 20.7, 20, _hints_pill)
	_hints_pill.add_child(_text(_hints_label, 800, 12, INK))


func _build_gift() -> void:
	_gift_card.literal = true
	_gift_card.vertical = true
	_gift_card.name = "FreeDailyGift"
	_place(_gift_card, 16, 120, 358, 84, _canvas)
	var glow := TextureRect.new()
	glow.texture = _radial_texture(Color(Color("2BC4AA"), 0.35))
	_place(_fit_art(glow), -10, -12, 106, 106, _gift_card)
	_gift_art = _art(GIFT)
	_place(_gift_art, 13, 13, 56, 56, _gift_card)
	_gift_art.pivot_offset = Vector2(_px(28), _px(50))
	_at(_text(Label.new(), 800, 10, GIFT_KICKER, 1.4), 81, 13, _gift_card).text = "FREE DAILY GIFT"
	_at(_text(_gift_title, 900, 17, INK), 81, 27, _gift_card)
	_at(_text(_gift_sub, 600, 11, GIFT_SOFT), 81, 53, _gift_card)
	_gift_button = ShopButton.new()
	_gift_button.name = "GiftButton"
	_gift_button.build(90, 42, 15, 14, ShopButton.TEAL)
	_place(_gift_button, 253, 20, 90, 42, _gift_card)
	_tap(_gift_button, _claim_gift)


## FEATURED: Sovereign Crown, Ember Forge and the Royal Set, a slide every
## six seconds (swipe to change), the next one peeking in on the right.
func _build_featured() -> Control:
	var block := _block(284)
	_section(block, "FEATURED", "")
	_slide_count.name = "SlideCount"
	_at(_text(_slide_count, 600, 11, MUTED), 348, 0, block)
	var area := Control.new()
	area.name = "Carousel"
	area.clip_contents = true
	_place(area, 0, 22, DESIGN_WIDTH, 240, block)
	_swipeable(area)
	area.add_child(_strip)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slides.append(_crown_slide())
	_slides.append(_ember_slide())
	_slides.append(_royal_slide())
	for index: int in _slides.size():
		var slide := _slides[index]
		_place(slide, 16 + SLIDE_STEP * index, 0, 334, 236, _strip)
	for index: int in 3:
		var dot := Panel.new()
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(roundi(_px(4)))
		box.anti_aliasing = true
		dot.add_theme_stylebox_override("panel", box)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.position.y = _px(22 + 210)
		block.add_child(dot)
		_dots.append(dot)
	return block


func _slide_frame(from: Color, to: Color, edge: Color, direction: Vector2) -> GradientCard:
	var card := GradientCard.new()
	card.literal = true
	card.vertical = direction == Vector2.ZERO
	card.direction = direction
	card.setup(from, to, edge, _px(22), maxf(_px(2), 2.0))
	card.clip_contents = true
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	return card


func _slide_text(slide: Control, badge: String, badge_from: Color, badge_to: Color, title: String, body: String, body_color: Color) -> void:
	var pill := GradientCard.new()
	pill.literal = true
	pill.vertical = true
	pill.setup(badge_from, badge_to, Color("F2C766"), _px(9), maxf(_px(1), 2.0))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_label := _gold(9, 1.26, [Color("FFF1B8"), Color("F4D27F"), Color("E8B04A")])
	badge_label.text = badge
	badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slide.add_child(pill)
	pill.add_child(badge_label)
	# Size the pill from the measured text (letter spacing included), then
	# centre the label in it: 8 px each side, 18 tall.
	var font := badge_label.get_theme_font("font")
	var font_size := badge_label.get_theme_font_size("font_size")
	var text_width := font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	pill.position = Vector2(_px(164), _px(16))
	pill.size = Vector2(ceilf(text_width) + _px(16), _px(18))
	badge_label.position = Vector2.ZERO
	badge_label.size = pill.size
	# Cairo sits low in its line box; lift it to the optical centre.
	badge_label.position.y = -_px(0.5)
	var title_label := _gold(19, 0, GOLD_TEXT)
	title_label.text = title
	_at(title_label, 164, 36, slide)
	var body_label := _text(Label.new(), 600, 11, body_color)
	body_label.text = body
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.add_theme_constant_override("line_spacing", roundi(_px(-3)))
	_at(body_label, 164, 64, slide)
	body_label.size.x = _px(158)


func _crown_slide() -> Control:
	var slide := _slide_frame(Color("1A2460"), Color("080B22"), Color("FFE29A"), Vector2(0.686, 0.728))
	var spot := TextureRect.new()
	spot.texture = _radial_texture(Color(Color("3550B8"), 0.85))
	_place(_fit_art(spot), 7, 39, 153, 157, slide)
	var halo := TextureRect.new()
	halo.name = "BreatheHalo"
	halo.texture = _radial_texture(Color(Color("F2C766"), 0.42))
	_place(_fit_art(halo), -12, 3, 182, 182, slide)
	var stars := _art(STARFIELD)
	stars.stretch_mode = TextureRect.STRETCH_SCALE
	_place(stars, -2, -2, 334, 236, slide)
	_place(_crown(), -6, 4, 170, 170, slide)
	var peek := Button.new()
	peek.name = "CrownLockedOpen"
	peek.flat = true
	peek.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "focus"]:
		peek.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_place(peek, 7, 20, 150, 160, slide)
	_tap(peek, open_crown_locked)
	_slide_text(slide, "MYTHIC", Color("8E1F2E"), Color("5A0F1C"), "Sovereign Crown", "Animated royal frame for your avatar.", Color("C9D3EE"))
	_place(_art(SMALL_FLAME), 164, 102, 12, 14, slide)
	_at(_text(Label.new(), 700, 10, Color("FFB547")), 180, 99, slide).text = "or free at a %d-day streak" % ShopStore.CROWN_STREAK
	_price_button(ShopStore.SOVEREIGN_CROWN, 164, 128, 140, 44, 15, slide)
	return slide


func _ember_slide() -> Control:
	var slide := _slide_frame(Color("3A1C10"), Color("1C0E08"), Color("F5A860"), Vector2.ZERO)
	var glow := TextureRect.new()
	glow.name = "BreatheEmber"
	glow.texture = _radial_texture(Color(Color("FF7A2A"), 0.38))
	_place(_fit_art(glow), -10, 8, 182, 182, slide)
	_place(_art(THEME_ART[ShopStore.THEME_EMBER]), 14, 41, 136, 136, slide)
	_peek_button(ShopStore.THEME_EMBER, 14, 41, 136, 136, slide)
	_slide_text(slide, "NEW THEME", Color("C2410C"), Color("7A2408"), "Ember Forge", "Molten arrows and ember sparks on every board.", Color("F3C9A8"))
	_price_button(ShopStore.THEME_EMBER, 164, 128, 140, 44, 15, slide)
	return slide


## The Royal Name Plate, drawn (and shimmering) as it will be on Profile.
func _royal_plate_art() -> NamePlate:
	var plate := NamePlate.new()
	plate.plate_id = ShopStore.ROYAL_PLATE
	return plate


## A Royal Name Plate with the player's name on it, [param w] wide.
func _named_plate(x: float, y: float, w: float, font_size: float, parent: Control) -> Label:
	var tall := w * 0.302
	_place(_royal_plate_art(), x, y, w, tall, parent)
	var label := _gold(font_size, 0, [Color("FFF5CC"), Color("F2C766"), Color("BF8C38")])
	label.text = "Your name"
	parent.add_child(label)
	_plate_names[label] = Vector2(_px(x + w * 0.5), _px(y + tall * 0.5))
	return label


## An empty layer over all of [param parent].
func _layer(parent: Control, group: Array[Control]) -> Control:
	var layer := Control.new()
	layer.name = "Layer"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.size = parent.size
	parent.add_child(layer)
	group.append(layer)
	return layer


static func _draw_tick(tick: Control) -> void:
	var r := tick.size.x * 0.5
	tick.draw_circle(Vector2(r, r), r, Color("1E9E8A"), true, -1.0, true)
	tick.draw_polyline(PackedVector2Array([Vector2(r * 0.52, r * 1.02), Vector2(r * 0.86, r * 1.36), Vector2(r * 1.5, r * 0.7)]), Color.WHITE, maxf(r * 0.24, 2.0), true)


## A teal "Purchased" pill with a tick, its middle at [param x], [param y].
func _purchased_mark(x: float, y: float, parent: Control, group: Array[Control]) -> void:
	var pill := Panel.new()
	pill.name = "Purchased"
	pill.add_theme_stylebox_override("panel", _flat_box(Color("1E9E8A"), Color.TRANSPARENT, 11))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(pill, x - 43, y - 11, 86, 22, parent)
	var tick := Control.new()
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tick.draw.connect(_draw_tick.bind(tick))
	_place(tick, 4, 4, 14, 14, pill)
	var word := _text(Label.new(), 800, 10, Color.WHITE)
	word.name = "Word"
	word.text = "Purchased"
	_center(word, 18, 62, 0, pill)
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	word.size.y = pill.size.y
	group.append(pill)


func _royal_slide() -> Control:
	var slide := _slide_frame(Color("140F16"), Color("140F16"), Color("FFE29A"), Vector2.ZERO)
	var glow := TextureRect.new()
	glow.texture = _radial_texture(Color(Color("4A3418"), 0.9))
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	_place(_fit_art(glow), -40, 20, 260, 220, slide)
	# The set as it is worn: the crown over the name plate.
	slide.size = Vector2(_px(334), _px(236))
	var whole := _layer(slide, _royal_whole)
	_place(_crown(), 3, 8, 158, 158, whole)
	_place(_royal_plate_art(), 33, 166, 98, 29.6, whole)
	# The crown is the player's: just the plate.
	var rest := _layer(slide, _royal_rest)
	_named_plate(12, 80, 140, 11, rest)
	_purchased_mark(82, 148, rest, _crown_marks)
	var frame_word := _text(Label.new(), 700, 10, Color("E8DCC4"))
	frame_word.text = "Sovereign Crown"
	_center(frame_word, 12, 140, 162, rest)
	_slide_text(rest, "COMPLETE THE SET", Color("8E1F2E"), Color("5A0F1C"), "Royal Name Plate", "The frame is yours. Add its name plate.", Color("E8DCC4"))
	_peek_button(ShopStore.ROYAL_SET, 14, 41, 136, 136, slide, true)
	_slide_text(whole, "BUNDLE · SAVE 8%", Color("8E1F2E"), Color("5A0F1C"), "The Royal Set", "The Sovereign Crown and a royal name plate.", Color("E8DCC4"))
	_price_button(ShopStore.ROYAL_SET, 164, 128, 140, 44, 15, slide)
	return slide


## STARTER BUNDLE: Welcome pack, new players' first month only.
func _build_starter() -> Control:
	var block := _starter_block
	block.name = "StarterBundle"
	_block_size(block, 274)
	_section(block, "STARTER BUNDLE", "New players · once only")
	var card := _card(_c(POPULAR_TOP), _c(STARTER_BOTTOM), Color("E8B04A"), 22, 2)
	_place(card, 16, 22, 358, 226, block)
	var ribbon := GradientCard.new()
	ribbon.literal = true
	ribbon.setup(Color("E0461A"), Color("FF8A1F"), Color.TRANSPARENT, _px(12), 0.0)
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(ribbon, 254, 14, 84, 24, card)
	var save := _text(Label.new(), 900, 10, Color.WHITE, 0.8)
	save.text = "SAVE 37%"
	_center(save, 0, 84, 4, ribbon)
	_at(_text(Label.new(), 900, 18, INK), 16, 10, card).text = "Welcome pack"
	_starter_pill.add_theme_stylebox_override("panel", _flat_box(_c([Color("1F2233"), Color("4A3A1C")]), Color.TRANSPARENT, 9))
	_starter_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_starter_pill.position = Vector2(_px(16), _px(40))
	card.add_child(_starter_pill)
	_place(_art(CLOCK), 8, 3.5, 11, 11, _starter_pill)
	_starter_timer.name = "StarterTimer"
	_starter_timer.position.x = _px(24)
	_starter_pill.add_child(_text(_starter_timer, 700, 10, Color.WHITE))
	var items := [[REMOVE_ADS_ICON, "No ads", "forever"], [HINT_BULB, "20", "hints"], [FREEZE, "1", "Streak Freeze"]]
	for index: int in items.size():
		var x := 16.0 + 106.0 * index
		var box := Panel.new()
		box.add_theme_stylebox_override("panel", _flat_box(_c(ITEM_FILL), _c(ITEM_EDGE), 16))
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(box, x, 72, 96, 82, card)
		_place(_art(items[index][0]), 29, 5, 36, 36 if index != 1 else 34.8, box)
		_center(_text(Label.new(), 900, 13, INK), 0, 96, 41, box).text = items[index][1]
		_center(_text(Label.new(), 700, 9, KICKER), 0, 96, 60, box).text = items[index][2]
		if index < 2:
			_at(_text(Label.new(), 900, 16, PLUS), x + 97, 98, card).text = "+"
	_strike(_at(_text(Label.new(), 700, 16, STRIKE), 16, 168, card), ShopStore.PRODUCTS[ShopStore.STARTER]["worth"])
	_at(_text(Label.new(), 600, 10, MUTED), 16, 194, card).text = "Worth %s if bought separately" % ShopStore.PRODUCTS[ShopStore.STARTER]["worth"]
	_price_button(ShopStore.STARTER, 218, 168, 120, 44, 15, card)
	return block


## ROYAL SET: frame and name plate, Shop-only.
func _build_royal() -> Control:
	var block := _block(292)
	_section(block, "ROYAL SET", "Bundle · best value")
	var card := _slide_frame(Color("140F16"), Color("140F16"), Color("FFE29A"), Vector2.ZERO)
	_place(card, 16, 22, 358, 244, block)
	var glow := TextureRect.new()
	glow.texture = _radial_texture(Color(Color("4A3418"), 0.9))
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	_place(_fit_art(glow), 0, 57, 358, 192, card)
	_at(_text(Label.new(), 800, 10, Color("C9A35A"), 1.6), 16, 12, card).text = "THE ROYAL SET"
	var title := _gold(18, 0, GOLD_TEXT)
	title.text = "Crown your profile"
	_at(title, 16, 26, card)
	var names := ["Frame", "Name plate"]
	for index: int in 2:
		var box := Panel.new()
		box.add_theme_stylebox_override("panel", _flat_box(Color(1, 1, 1, 0.05), Color(Color("F2C766"), 0.3), 16))
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.clip_contents = true
		_place(box, 16 + 166 * index, 60, 156, 116, card)
		_center(_text(Label.new(), 700, 9, Color("E8DCC4")), 0, 156, 98, box).text = names[index]
		match index:
			0:
				var frame := _crown()
				_place(frame, 29, 2, 98, 98, box)
				_royal_dimmed.append(frame)
				_purchased_mark(78, 54, box, _crown_marks)
			1:
				_named_plate(25, 36, 106, 8, box).name = "PlateName"
				_purchased_mark(78, 82, box, _plate_marks)
	_peek_button(ShopStore.ROYAL_SET, 16, 60, 322, 116, card, true)
	var worth := _at(_text(Label.new(), 700, 13, Color("8A8070")), 16, 190, card)
	_strike(worth, ShopStore.PRODUCTS[ShopStore.ROYAL_SET]["worth"])
	_royal_whole.append(worth)
	_rs_line.name = "RoyalLine"
	_at(_text(_rs_line, 800, 13, Color("F2CD78")), 16, 190, card)
	_at(_text(_rs_note, 600, 10, Color("C9A35A")), 16, 212, card)
	_price_button(ShopStore.ROYAL_SET, 214, 188, 124, 44, 15, card)
	return block


## ARROW THEMES: a row of cards that swipes sideways.
func _build_themes() -> Control:
	var block := _block(294)
	_section(block, "ARROW THEMES", "Change every board")
	_theme_row.name = "ThemeRow"
	_theme_row.clip_contents = true
	_place(_theme_row, 0, 18, DESIGN_WIDTH, 246, block)
	_swipeable(_theme_row)
	_theme_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_theme_strip, 0, 0, THEME_STRIP, 246, _theme_row)
	for index: int in THEMES.size():
		var theme: Array = THEMES[index]
		var x := 16.0 + 162.0 * index
		var card := _card(_c(CREAM_TOP), _c(CREAM_BOTTOM), _c(WHITE_EDGE), 22, 1)
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		_place(card, x, 4, 150, 232, _theme_strip)
		_place(_art(THEME_ART[theme[0]]), 7, 7, 134, 134, card)
		_peek_button(theme[0], 7, 7, 134, 134, card)
		_at(_text(Label.new(), 900, 14, INK), 11, 145, card).text = theme[1]
		_at(_text(Label.new(), 600, 10, MUTED), 11, 166, card).text = theme[2]
		_price_button(theme[0], 11, 187, 126, 36, 14, card)
	var swipe := _text(Label.new(), 600, 10, MUTED)
	swipe.text = "Swipe for more · Tap a theme to preview it"
	_center(swipe, 0, DESIGN_WIDTH, 264, block)
	return block


## CHAIN SKINS: two cards side by side, each with its real chain.
func _build_chains() -> Control:
	var block := _block(258)
	_section(block, "CHAIN SKINS", "Worn on every theme")
	for index: int in CHAINS.size():
		var chain: Array = CHAINS[index]
		var x := 16.0 + 185.0 * index
		var card := _card(_c(CREAM_TOP), _c(CREAM_BOTTOM), _c(WHITE_EDGE), 22, 1)
		_place(card, x, 22, 173, 206, block)
		var ground := Panel.new()
		ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ground.add_theme_stylebox_override("panel", _flat_box(_c(STAGE_FILL), Color.TRANSPARENT, 16))
		_place(ground, 7, 7, 159, 108, card)
		var stage := ChainStage.new()
		stage.grid = Vector2i(3, 1)
		stage.row = 0
		stage.fill = _c(STAGE_FILL)
		_place(stage, 2, 26, 155, 56, ground)
		stage.show_theme(_chain_theme(chain[0]))
		_peek_button(chain[0], 7, 7, 159, 108, card)
		_at(_text(Label.new(), 900, 14, INK), 12, 119, card).text = chain[1]
		_at(_text(Label.new(), 600, 10, MUTED), 12, 140, card).text = chain[2]
		_price_button(chain[0], 12, 161, 149, 36, 14, card)
	return block


## The classic board wearing the chain skin [param product] sells.
static func _chain_theme(product: String) -> Dictionary:
	return ChainSkin.dress(ArrowTheme.THEMES[0], ChainSkin.of_shop_item(product))


func _build_remove_ads() -> Control:
	var block := _block(122)
	_section(block, "REMOVE ADS", "")
	var card := _card(Color("2A2F4A"), Color("141829"), Color("F2C766"), 22, 1)
	_place(card, 16, 22, 358, 74, block)
	_place(_art(REMOVE_ADS_ICON), 9, 9, 54, 54, card)
	var title := _gold(16, 0, [Color("FFF1B8"), Color("F2CD78"), Color("E8B04A")])
	title.text = "Remove Ads"
	_at(title, 71, 11, card)
	_at(_text(Label.new(), 600, 11, Color("C9C3D6")), 71, 37, card).text = "No ads between levels · one-time"
	_price_button(ShopStore.REMOVE_ADS, 253, 16, 92, 40, 15, card)
	return block


func _build_packs() -> Control:
	var block := _block(248)
	_section(block, "HINT PACKS", "Never expire")
	var bulbs := [
		[[27, 24, 60, 58]],
		[[10, 34, 52, 50], [44, 22, 62, 60]],
		[[4, 38, 46, 44], [60, 38, 46, 44], [28, 20, 60, 58]],
	]
	for index: int in PACKS.size():
		var pack: Array = PACKS[index]
		var x := 16.0 + 125.0 * index
		var popular := index == 1
		var edge: Color = Color("E8B04A") if popular else (Color("1E9E8A") if index == 2 else _c(WHITE_EDGE))
		var card := _card(_c(POPULAR_TOP if popular else WHITE_CARD), _c(POPULAR_BOTTOM if popular else WHITE_CARD), edge, 20, 2 if popular else 1)
		_place(card, x, 28, 108, 196, block)
		for bulb: Array in bulbs[index]:
			var art := _art(HINT_BULB)
			art.name = "Bulb%d" % bulb[0]
			_place(art, bulb[0], bulb[1], bulb[2], bulb[3], card)
		_center(_text(Label.new(), 900, 28, INK), 0, 108, 92, card).text = pack[1]
		_center(_text(Label.new(), 800, 10, KICKER, 1.2), 0, 108, 126, card).text = "HINTS"
		_price_button(pack[0], 12, 148, 84, 36, 15, card)
		if not String(pack[2]).is_empty():
			var ribbon := Panel.new()
			ribbon.add_theme_stylebox_override("panel", _flat_box(Color("E8B04A") if popular else Color("1E9E8A"), Color.TRANSPARENT, 10))
			ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var words := _text(Label.new(), 900, 8, Color.WHITE, 0.64)
			words.text = pack[2]
			ribbon.add_child(words)
			words.reset_size()
			ribbon.size = Vector2(words.size.x + _px(16), _px(17))
			words.position = Vector2(_px(8), (ribbon.size.y - words.size.y) * 0.5)
			ribbon.position = Vector2(_px(x + 54) - ribbon.size.x * 0.5, _px(28 - 9))
			block.add_child(ribbon)
	return block


func _build_freezes() -> Control:
	var block := _block(142)
	_section(block, "STREAK FREEZE", "Hold up to %d" % DailyStore.MAX_FREEZES)
	var packs := [[ShopStore.FREEZE_1, "1 Freeze", 1, 62.0], [ShopStore.FREEZE_3, "3 Freezes", 3, 81.0]]
	for index: int in packs.size():
		var pack: Array = packs[index]
		var x := 16.0 + 185.0 * index
		var card := _card(_c(ICE_TOP), _c(ICE_BOTTOM), _c(ICE_EDGE), 22, 1)
		_place(card, x, 22, 173, 92, block)
		for icon: int in pack[2]:
			_place(_art(FREEZE), (12 if pack[2] == 1 else 11) + 16 * icon, 24 if pack[2] == 1 else 23, 40, 40, card)
		var left: float = pack[3]
		_at(_text(Label.new(), 900, 14, INK), left, 12, card).text = pack[1]
		_at(_text(Label.new(), 600, 10, ICE_SOFT), left, 33, card).text = "Saves a missed day"
		_price_button(pack[0], left, 51, 80, 32, 13, card, ShopButton.ICE)
	return block


func _build_footer() -> Control:
	var block := _block(66)
	var restore := Button.new()
	restore.name = "RestoreButton"
	restore.flat = true
	restore.focus_mode = Control.FOCUS_NONE
	restore.text = "Restore purchases"
	restore.add_theme_font_override("font", GameTheme.font(700))
	restore.add_theme_font_size_override("font_size", roundi(_px(13)))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		restore.add_theme_color_override(state, _c(KICKER))
	for state: String in ["normal", "hover", "pressed", "focus"]:
		restore.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_place(restore, 120, -4, 150, 32, block)
	_tap(restore, _restore)
	var note := _text(Label.new(), 500, 10, MUTED)
	note.text = "Prices in your local currency. Shop items are Shop-only; Vault prizes stay Vault-only."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(note, 35, 26, 320, 38, block)
	return block


func _build_popup() -> void:
	_overlay.name = "PurchaseSuccess"
	_overlay.visible = false
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(Color("0B0E1A"), 0.6 if Palette.is_light else 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(dim)
	_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup.size = Vector2(_px(330), _px(300))
	_overlay.add_child(_popup)
	_place(_card(_c(POPUP_TOP), _c(POPUP_BOTTOM), Color("E8B04A"), 28, 2), 0, 0, 330, 300, _popup)
	var halo := TextureRect.new()
	halo.texture = _radial_texture(Color(Color("FFD27A"), 0.55))
	_place(_fit_art(halo), 75, -80, 180, 180, _popup)
	_popup_icon.name = "PopupIcon"
	_place(_fit_art(_popup_icon), 108, -50, 114, 110, _popup)
	_popup_icon.pivot_offset = _popup_icon.size * 0.5
	_popup_plate = _royal_plate_art()
	_place(_popup_plate, 0, 0, 170, 51.3, _popup)
	_popup_plate.position = Vector2(_px(80), _px(6))
	_popup_title.add_theme_font_override("font", GameTheme.font(900))
	_popup_title.add_theme_font_size_override("font_size", roundi(_px(30)))
	_popup_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup_title.colors = [Color("F2A93A"), Color("DE8630"), Color("C9631C")]
	_popup_title.position.y = _px(70)
	_popup.add_child(_popup_title)
	_text(_popup_body, 600, 13, POPUP_BODY)
	_popup_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_popup_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(_popup_body, 40, 118, 250, 40, _popup)
	var receipt := Panel.new()
	receipt.add_theme_stylebox_override("panel", _flat_box(_c(RECEIPT_FILL), _c(PILL_EDGE), 12))
	receipt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(receipt, 77, 160, 177, 40, _popup)
	_text(_popup_receipt, 700, 12, INK)
	receipt.add_child(_popup_receipt)
	_popup_receipt.position.y = _px(9)
	_popup_button = ShopButton.new()
	_popup_button.name = "GreatButton"
	_popup_button.build(270, 52, 18, 16, ShopButton.GOLD)
	_popup_button.paint(ShopButton.GOLD, "GREAT!")
	_place(_popup_button, 30, 226, 270, 52, _popup)
	_popup_button.pressed.connect(_close_popup)


# --- Pieces -------------------------------------------------------------------

## A section: [param height] design pixels from its label to the next label.
func _block(height: float) -> Control:
	var block := Control.new()
	_block_size(block, height)
	return block


func _block_size(block: Control, height: float) -> void:
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.size = Vector2(_px(DESIGN_WIDTH), _px(height))
	_canvas.add_child(block)


## The section's gold label on the left and its grey note on the right.
func _section(block: Control, title: String, note: String) -> void:
	_at(_text(Label.new(), 800, 11, KICKER, 1.4), 20, 0, block).text = title
	if not note.is_empty():
		var right := _text(Label.new(), 600, 11, MUTED)
		right.text = note
		block.add_child(right)
		_right_label(right, 370)


func _price_button(product: String, x: float, y: float, w: float, h: float, font_size: float, parent: Control, style: int = ShopButton.GOLD) -> ShopButton:
	var button := ShopButton.new()
	button.name = "Buy_" + product
	button.build(w, h, font_size, 14, style)
	_place(button, x, y, w, h, parent)
	_tap(button, _buy.bind(product))
	button.set_meta("product", product)
	_all_buttons.append(button)
	_buttons[product] = button
	return button


func _gold(font_size: float, spacing: float, colors: Array[Color]) -> MetalLabel:
	var label := MetalLabel.new()
	label.add_theme_font_override("font", GameTheme.font(900, roundi(spacing * K)))
	label.add_theme_font_size_override("font_size", roundi(font_size * K))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.colors = colors
	return label


func _strike(label: Label, text: String) -> void:
	label.text = text
	label.reset_size()
	var line := ColorRect.new()
	line.color = label.get_theme_color("font_color")
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.position = Vector2(0, label.size.y * 0.52)
	line.size = Vector2(label.size.x, maxf(_px(1.2), 2.0))
	label.add_child(line)


func _card(top: Color, bottom: Color, edge: Color, corner: float, edge_width: float) -> GradientCard:
	var card := GradientCard.new()
	card.literal = true
	card.vertical = true
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.setup(top, bottom, edge, _px(corner), maxf(_px(edge_width), 2.0) if edge_width > 0.0 else 0.0)
	return card


static func _flat_box(fill: Color, edge: Color, corner: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(maxi(roundi(K), 2) if edge.a > 0.0 else 0)
	box.set_corner_radius_all(roundi(corner * K))
	box.anti_aliasing = true
	return box


static func _px(design: float) -> float:
	return design * K


static func _c(pair: Variant) -> Color:
	if pair is Color:
		return pair
	return pair[0] if Palette.is_light else pair[1]


func _text(label: Label, weight: int, font_size: float, color: Variant, spacing: float = 0.0) -> Label:
	label.add_theme_font_override("font", GameTheme.font(weight, roundi(spacing * K)))
	label.add_theme_font_size_override("font_size", roundi(font_size * K))
	label.add_theme_color_override("font_color", _c(color))
	label.add_theme_constant_override("line_spacing", 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _at(label: Label, x: float, y: float, parent: Control) -> Label:
	label.position = Vector2(_px(x), _px(y))
	if label.get_parent() == null:
		parent.add_child(label)
	label.reset_size()
	return label


## [param label] centred across [param width] from [param left].
func _center(label: Label, left: float, width: float, y: float, parent: Control) -> Label:
	if label.get_parent() == null:
		parent.add_child(label)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(_px(left), _px(y))
	label.size.x = _px(width)
	return label


func _right_label(label: Label, right: float) -> void:
	label.reset_size()
	label.position.x = _px(right) - label.size.x


func _place(node: Control, x: float, y: float, w: float, h: float, parent: Control) -> Control:
	if node.get_parent() == null:
		parent.add_child(node)
	node.position = Vector2(_px(x), _px(y))
	node.size = Vector2(_px(w), _px(h))
	return node


func _art(texture: Texture2D) -> TextureRect:
	var art := TextureRect.new()
	art.texture = texture
	return _fit_art(art)


func _fit_art(art: TextureRect) -> TextureRect:
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if art.stretch_mode != TextureRect.STRETCH_SCALE:
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art


static func _gradient_texture(from: Color, to: Color, vertical: bool, middle: Color = Color.TRANSPARENT, middle_at: float = 0.5) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, from)
	gradient.set_color(1, to)
	if middle.a > 0.0:
		gradient.add_point(middle_at, middle)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 4 if vertical else 256
	texture.height = 256 if vertical else 4
	texture.fill_from = Vector2(0, 0)
	texture.fill_to = Vector2(0, 1) if vertical else Vector2(1, 0)
	return texture


static func _radial_texture(color: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, color)
	gradient.set_color(1, Color(color, 0.0))
	gradient.add_point(0.45, Color(color, color.a * 0.75))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


# --- Theme preview --------------------------------------------------------------

## An invisible button over a theme's art: a tap opens its preview.
func _peek_button(product: String, x: float, y: float, w: float, h: float, parent: Control, royal: bool = false) -> void:
	var peek := Button.new()
	peek.name = ("Royal_" if royal else "Preview_") + product
	peek.flat = true
	peek.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "focus"]:
		peek.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_place(peek, x, y, w, h, parent)
	_tap(peek, open_royal_detail if royal else open_theme_preview.bind(product))


func _build_preview() -> void:
	_preview_layer.name = "ThemePreview"
	_preview_layer.visible = false
	add_child(_preview_layer)
	_preview_layer.back_requested.connect(handle_back)
	_preview_layer.buy_requested.connect(_buy)
	_preview_layer.use_requested.connect(func(product: String) -> void: equip_requested.emit(product))


## A rounded word chip that hugs its text.
func _chip(word: String, fill: Color, edge: Color, ink: Color, weight: int, font_size: float, spacing: float, pad_x: float, pad_y: float, corner: float) -> PanelContainer:
	var chip := PanelContainer.new()
	var box := _flat_box(fill, edge, corner)
	box.content_margin_left = _px(pad_x)
	box.content_margin_right = _px(pad_x)
	box.content_margin_top = _px(pad_y)
	box.content_margin_bottom = _px(pad_y)
	chip.add_theme_stylebox_override("panel", box)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var label := _text(Label.new(), weight, font_size, ink, spacing)
	label.text = word
	chip.add_child(label)
	return chip


# --- Royal Set detail and the Legendary reveal ----------------------------------

## A live Sovereign Crown (the artist's animations) on the player's avatar.
func _crown() -> SovereignFrame:
	var crown := SovereignFrame.new()
	crown.name = "SovereignCrown%d" % _crowns.size()
	# Previews show the frame alone, never the player's avatar.
	crown.shows_avatar = false
	_crowns.append(crown)
	return crown


## The open page on top (reveal, detail or theme preview), or null.
func _top_layer() -> Control:
	for layer: Control in [_reveal_layer, _cl_layer, _detail_layer, _preview_layer]:
		if layer.visible:
			return layer
	return null


## Opens the Royal Set detail: how others see you, what is included.
func open_royal_detail() -> void:
	_show_royal_button()
	_detail_layer.visible = true
	if not _reduced_motion:
		_detail_layer.modulate.a = 0.0
		_rd_canvas.position.y = _px(30)
		var tween := create_tween().set_parallel()
		tween.tween_property(_detail_layer, "modulate:a", 1.0, 0.2)
		tween.tween_property(_rd_canvas, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func is_royal_detail_open() -> bool:
	return _detail_layer.visible


## True when the Royal Set shows just the name plate: the crown is owned.
func is_royal_plate_only() -> bool:
	return _royal_rest.all(func(part: Control) -> bool: return part.visible) and not _royal_whole.any(func(part: Control) -> bool: return part.visible)


## How many of the set's parts say "Purchased" (frame, plate).
func get_royal_marks() -> Vector2i:
	return Vector2i(int(_crown_marks.all(func(mark: Control) -> bool: return mark.visible)), int(_plate_marks.all(func(mark: Control) -> bool: return mark.visible)))


func get_royal_buy_button() -> Button:
	return _rd_buy


func is_reveal_open() -> bool:
	return _reveal_layer.visible


func get_reveal_crown() -> SovereignFrame:
	return _rv_crown


func get_reveal_equip_button() -> Button:
	return _rv_equip


func _show_royal_button() -> void:
	if _rd_buy == null or _shop == null:
		return
	var price := _shop.price_of(ShopStore.ROYAL_SET)
	_rd_set_price.text = price
	_rd_save.text = "You save $1.99"
	_rd_save.reset_size()
	var pill := _rd_save.get_parent() as Control
	pill.size = _rd_save.size + Vector2(_px(20), _px(8))
	pill.position.x = _px(343) - pill.size.x
	var owns_crown := _shop.holds(ShopStore.SOVEREIGN_CROWN)
	var owns_plate := _shop.owns(ShopStore.ROYAL_PLATE)
	var rest := _shop.only_plate_left()
	for part: Control in _royal_whole:
		part.visible = not owns_crown
	for part: Control in _royal_rest:
		part.visible = rest
	# Both owned: the set shows whole again, with nothing left to pay.
	if owns_crown and owns_plate:
		for part: Control in _royal_whole:
			if part.name.begins_with("Layer"):
				part.visible = true
	for mark: Control in _crown_marks:
		mark.visible = owns_crown
		# Earned with a Daily streak, not paid for.
		(mark.get_node("Word") as Label).text = "Purchased" if _shop.owns(ShopStore.SOVEREIGN_CROWN) else "Yours"
	for mark: Control in _plate_marks:
		mark.visible = owns_plate
	for part: Control in _royal_dimmed:
		part.modulate.a = 0.4 if owns_crown else 1.0
	_rs_line.visible = owns_crown
	_rs_line.text = "Set complete" if owns_plate else "Only the plate left"
	_rs_note.text = "Save 8% · both are Shop-only" if not owns_crown else ("Wear them in Customize" if owns_plate else "The frame is already yours")
	_rd_own.text = "Own both forever" if not owns_crown else ("Yours forever" if owns_plate else "Complete the set")
	_rd_own.reset_size()
	_rd_note.text = ("Already own the Sovereign Crown? The set drops to %s." % ShopStore.ROYAL_UPGRADE_PRICE) if not owns_crown \
		else ("Wear them any time in Customize." if owns_plate else "The frame is already yours, so you only pay for the plate.")
	_rd_note.position.y = _px(540 if owns_crown else 602)
	if _shop.can_buy(ShopStore.ROYAL_SET):
		_rd_buy.paint(ShopButton.GOLD, "BUY  %s" % price)
	else:
		_rd_buy.paint(ShopButton.OWNED, "OWNED")


## A full-screen page: the Shop's background, a back button and a title.
func _page_layer(layer: Control, canvas: Control, layer_name: String, title: String) -> void:
	layer.name = layer_name
	layer.visible = false
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(layer)
	var back := TextureRect.new()
	var colors: Array = BG[0] if Palette.is_light else BG[1]
	back.texture = _gradient_texture(colors[0], colors[2], true, colors[1], 0.55)
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(back)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.size = Vector2(_px(DESIGN_WIDTH), _px(740))
	layer.add_child(canvas)
	var close := Button.new()
	close.name = layer_name + "Back"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "focus"]:
		close.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_place(close, 18, 18, 44, 44, canvas)
	var face := _card(_c(CONTROL_TOP), _c(CONTROL_TOP), _c(CONTROL_EDGE), 14, 1.5)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close.add_child(face)
	var chevron := Control.new()
	chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chevron.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chevron.draw.connect(func() -> void:
		var points := PackedVector2Array([Vector2(_px(24), _px(13)), Vector2(_px(16), _px(21)), Vector2(_px(24), _px(29))])
		chevron.draw_polyline(points, Color("E8902A"), _px(3.2), true))
	close.add_child(chevron)
	close.pressed.connect(handle_back)
	_at(_text(Label.new(), 900, 30, INK), 76, 14, canvas).text = title


## Figma "Royal Set · Detail".
func _build_royal_detail() -> void:
	_page_layer(_detail_layer, _rd_canvas, "RoyalSetDetail", "Royal Set")
	var c := _rd_canvas
	# Hero: how others will see you.
	var hero := _card(_c([Color("FFFDF7"), Color("1C2340")]), _c([Color("FFEFD0"), Color("161C33")]), Color("F2C766"), 28, 2)
	hero.clip_contents = true
	_place(hero, 16, 84, 358, 232, c)
	var halo := TextureRect.new()
	halo.name = "BreatheRoyal"
	halo.texture = _radial_texture(Color(Color("F2C766"), 0.5))
	_place(_fit_art(halo), 27, -22, 300, 240, hero)
	_center(_text(Label.new(), 800, 10, Color("B58A3A"), 1.6), 0, 358, 10, hero).text = "HOW OTHERS WILL SEE YOU"
	var whole := _layer(hero, _royal_whole)
	_place(_crown(), 100, 27, 158, 158, whole)
	_named_plate(112, 184, 134, 10.5, whole).name = "RoyalName"
	# The crown is the player's: just the plate, large.
	_named_plate(59, 82, 240, 18, _layer(hero, _royal_rest))
	# Included.
	_at(_text(Label.new(), 800, 11, KICKER, 1.76), 20, 332, c).text = "INCLUDED"
	var right := _text(Label.new(), 600, 11, MUTED)
	right.text = "Both are Shop-only"
	c.add_child(right)
	_right_label(right, 370)
	right.position.y = _px(332)
	var items := [
		["Sovereign Crown", "Mythic animated avatar frame", "$19.99"],
		["Royal Name Plate", "Gold and black enamel, sapphires", "$3.99"],
	]
	for index: int in items.size():
		var y := 356.0 + 86.0 * index
		var row := _card(_c(WHITE_CARD), _c(WHITE_CARD), _c(WHITE_EDGE), 20, 1)
		_place(row, 16, y, 358, 76, c)
		var thumb := _card(_c([Color("FFF6E4"), Color("242C48")]), _c([Color("FCE7C0"), Color("1A2138")]), _c(WHITE_EDGE), 14, 1)
		thumb.clip_contents = true
		_place(thumb, 7, 7, 60, 60, row)
		match index:
			0:
				_place(_crown(), -2, -3, 64, 64, thumb)
			1:
				_place(_royal_plate_art(), 4, 22.2, 52, 15.7, thumb)
		_at(_text(Label.new(), 900, 15, INK), 79, 9, row).text = items[index][0]
		_at(_text(Label.new(), 600, 11, MUTED), 79, 34, row).text = items[index][1]
		var was := _text(Label.new(), 700, 12, Color("B5A58A"))
		row.add_child(was)
		_strike(was, items[index][2])
		was.position = Vector2(_px(343) - was.size.x, _px(11))
		_royal_whole.append(was)
		var tick := Control.new()
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tick.draw.connect(_draw_tick.bind(tick))
		_place(tick, 321, 39, 22, 22, row)
		_royal_whole.append(tick)
		_purchased_mark(300, 38, row, _crown_marks if index == 0 else _plate_marks)
		if index == 1:
			var now := _text(Label.new(), 900, 15, INK)
			now.text = items[index][2]
			row.add_child(now)
			_right_label(now, 343)
			now.position.y = (row.size.y - now.size.y) * 0.5
			_royal_rest.append(now)
	# Value summary.
	var value := _card(_c(POPULAR_TOP), _c([Color("FFE9BE"), Color("1F1A10")]), Color(Color("E8B04A"), 0.7), 18, 1)
	_place(value, 16, 532, 358, 62, c)
	_royal_whole.append(value)
	_at(_text(Label.new(), 600, 11, [Color("8A6A2A"), Color("C9B48A")]), 15, 7, value).text = "Separately"
	_strike(_at(_text(Label.new(), 700, 16, STRIKE), 15, 25, value), ShopStore.PRODUCTS[ShopStore.ROYAL_SET]["worth"])
	var arrow := Control.new()
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.draw.connect(func() -> void:
		var w := arrow.size.x
		var h := arrow.size.y
		var ink := Color("C08E3A")
		arrow.draw_line(Vector2(0, h * 0.5), Vector2(w - 1.0, h * 0.5), ink, maxf(_px(1.6), 2.0), true)
		arrow.draw_polyline(PackedVector2Array([Vector2(w - h * 0.5, 1), Vector2(w - 1.0, h * 0.5), Vector2(w - h * 0.5, h - 1.0)]), ink, maxf(_px(1.6), 2.0), true))
	_place(arrow, 95, 29, 28, 14, value)
	_at(_text(Label.new(), 600, 11, [Color("8A6A2A"), Color("C9B48A")]), 135, 7, value).text = "Royal Set"
	_rd_set_price.name = "RoyalSetPrice"
	_at(_text(_rd_set_price, 900, 18, INK), 135, 23, value)
	var save := GradientCard.new()
	save.literal = true
	save.vertical = true
	save.setup(Color("FF8A5C"), Color("E0461A"), Color.TRANSPARENT, _px(12), 0.0)
	save.mouse_filter = Control.MOUSE_FILTER_IGNORE
	save.position.y = _px(16)
	value.add_child(save)
	_text(_rd_save, 900, 12, Color.WHITE)
	_rd_save.position = Vector2(_px(10), _px(4))
	save.add_child(_rd_save)
	_center(_text(_rd_note, 600, 11, MUTED), 0, DESIGN_WIDTH, 602, c)
	# Buy bar.
	var bar_box := _flat_box(_c([Color(Color("FFFEFA"), 0.97), Color("141A30")]), Color.TRANSPARENT, 0)
	bar_box.border_color = _c(WHITE_EDGE)
	bar_box.border_width_top = maxi(roundi(K), 2)
	_rd_bar.add_theme_stylebox_override("panel", bar_box)
	_rd_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_layer.add_child(_rd_bar)
	_rd_bar_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rd_bar.add_child(_rd_bar_content)
	_rd_own.text = "Own both forever"
	_at(_text(_rd_own, 900, 14, INK), 20, 25, _rd_bar_content)
	_at(_text(Label.new(), 600, 11, MUTED), 20, 47, _rd_bar_content).text = "One-time purchase"
	var glow := TextureRect.new()
	glow.texture = _radial_texture(Color(Color("E8B04A"), 0.35))
	_place(_fit_art(glow), 180, 0, 210, 100, _rd_bar_content)
	_rd_buy = ShopButton.new()
	_rd_buy.name = "RoyalBuy"
	_rd_buy.build(170, 54, 18, 16, ShopButton.GOLD)
	_place(_rd_buy, 200, 21, 170, 54, _rd_bar_content)
	_rd_buy.pressed.connect(func() -> void: _buy(ShopStore.ROYAL_SET))


# --- Sovereign Crown, locked ----------------------------------------------------

## Opens the Sovereign Crown page: locked by chains and a padlock until the
## player owns it; PREVIEW unlocks it for a look.
## [param alone]: opened from outside the Shop (the Daily's crown card), so
## closing it leaves the Shop too.
func open_crown_locked(alone: bool = false) -> void:
	_cl_alone = alone
	_set_crown_open(1.0 if _owns_crown() else 0.0)
	_show_crown_locked()
	_cl_layer.visible = true
	if not _reduced_motion:
		_cl_layer.modulate.a = 0.0
		_cl_canvas.position.y = _px(30)
		var tween := create_tween().set_parallel()
		tween.tween_property(_cl_layer, "modulate:a", 1.0, 0.2)
		tween.tween_property(_cl_canvas, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func is_crown_locked_open() -> bool:
	return _cl_layer.visible


func is_crown_previewing() -> bool:
	return _cl_open >= 1.0


func get_crown_preview_button() -> Button:
	return _cl_button


func get_crown_buy_button() -> Button:
	return _cl_buy


func _owns_crown() -> bool:
	return _shop != null and _shop.owns_crown(_daily.best_streak() if _daily != null else 0)


## PREVIEW: the padlock springs open, the chains fall away and the crown
## comes alive on the player's avatar. Tapping again locks it back.
func _preview_crown() -> void:
	if _owns_crown():
		return
	if _cl_tween != null and _cl_tween.is_valid():
		_cl_tween.kill()
	var to := 0.0 if _cl_open >= 0.5 else 1.0
	if _reduced_motion:
		_set_crown_open(to)
	else:
		_cl_tween = create_tween()
		_cl_tween.tween_method(_set_crown_open, _cl_open, to, 0.9 if to > 0.5 else 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_show_crown_locked.call_deferred()


func _set_crown_open(value: float) -> void:
	_cl_open = value
	var light := clampf((value - 0.35) / 0.65, 0.0, 1.0)
	_cl_crown.modulate = Color(0.42, 0.42, 0.48).lerp(Color.WHITE, light)
	_cl_crown.animate = light >= 1.0 and not _reduced_motion
	_cl_chains.queue_redraw()
	_cl_lock.queue_redraw()
	_show_crown_locked()


func _show_crown_locked() -> void:
	if _cl_button == null or _shop == null:
		return
	var owned := _owns_crown()
	var day := _daily.current_streak(_today) if _daily != null else 0
	_cl_day.text = "Day %d of %d" % [mini(day, ShopStore.CROWN_STREAK), ShopStore.CROWN_STREAK]
	_cl_fill.size.x = _px(326.0 * clampf(float(day) / ShopStore.CROWN_STREAK, 0.0, 1.0))
	_cl_fill.visible = day > 0
	if owned:
		_cl_status.text = "Yours · wear it from Customize"
		_cl_button.paint(ShopButton.OWNED, "OWNED")
		_cl_buy.visible = false
	else:
		var looking := _cl_open >= 0.5
		_cl_status.text = "Previewing · not yours yet" if looking else "Locked"
		_cl_button.paint(ShopButton.TEAL if looking else ShopButton.GOLD, "LOCK AGAIN" if looking else "PREVIEW")
		_cl_buy.visible = true
		_cl_buy.paint(ShopButton.GOLD, "BUY  %s" % _shop.price_of(ShopStore.SOVEREIGN_CROWN))


## Two thin steel chains (the default theme's) crossing over the crown and a padlock where they meet.
## As [member _cl_open] rises the shackle springs, the chains part and fall
## and everything fades.
func _draw_crown_chains() -> void:
	var t := _cl_open
	if t >= 1.0:
		return
	var box := _cl_chains.size
	var middle := box * 0.5
	# The default (Gold) arrow theme's steel chain.
	var steel := ArrowTheme.chain_of(ArrowTheme.THEMES[0])
	# Thin links, drawn as on the board (ChainLayer).
	var cell := _px(78)
	var step := cell * ChainLayer.LINK_SPACING_CELLS
	var fade := 1.0 - clampf((t - 0.3) / 0.6, 0.0, 1.0)
	var drop := _px(140) * pow(clampf((t - 0.25) / 0.75, 0.0, 1.0), 2.0)
	var part := _px(60) * clampf((t - 0.25) / 0.75, 0.0, 1.0)
	for way: Vector2 in [Vector2(1, 1).normalized(), Vector2(1, -1).normalized()]:
		var reach := box.length() * 0.5
		var count := int(reach * 2.0 / step)
		for index: int in count:
			var along := -reach + (index + 0.5) * step
			# Leave the middle for the padlock.
			if absf(along) < step * 1.2:
				continue
			var at := middle + way * (along + signf(along) * part) + Vector2(0, drop)
			ChainLayer.draw_link(_cl_chains, at, way.angle(), index % 2 == 1, cell, fade, steel)
	_cl_chains.draw_set_transform_matrix(Transform2D.IDENTITY)


## The padlock where the chains cross: its shackle springs open, then it
## drops and fades.
func _draw_crown_lock() -> void:
	var t := _cl_open
	if t >= 1.0:
		return
	var drop := _px(170) * pow(clampf((t - 0.25) / 0.75, 0.0, 1.0), 2.0)
	var at := _cl_lock.size * 0.5 + Vector2(0, _px(4) + drop)
	_cl_lock.modulate.a = 1.0 - clampf((t - 0.45) / 0.45, 0.0, 1.0)
	LockIcon.draw_lock(_cl_lock, at, _px(26), t >= 0.15)


func _build_crown_locked() -> void:
	_page_layer(_cl_layer, _cl_canvas, "SovereignCrownLocked", "Sovereign Crown")
	var c := _cl_canvas
	var tags := HBoxContainer.new()
	tags.alignment = BoxContainer.ALIGNMENT_CENTER
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(tags, 0, 72, DESIGN_WIDTH, 18, c)
	tags.add_child(_chip("MYTHIC", Color("8E1F2E"), Color.TRANSPARENT, Color("FFE9B8"), 800, 10, 0.8, 10, 1, 10))
	# Hero: the crown on the player's avatar, chained shut.
	var hero := _card(Color("1A2460"), Color("080B22"), Color("FFE29A"), 28, 2)
	hero.clip_contents = true
	_place(hero, 16, 100, 358, 352, c)
	var stars := _art(STARFIELD)
	stars.stretch_mode = TextureRect.STRETCH_SCALE
	_place(stars, 0, 0, 358, 352, hero)
	var halo := TextureRect.new()
	halo.texture = _radial_texture(Color(Color("F2C766"), 0.35))
	_place(_fit_art(halo), 29, 10, 300, 300, hero)
	_cl_crown = _crown()
	_place(_cl_crown, 39, 16, 280, 280, hero)
	_cl_chains.name = "CrownChains"
	_cl_chains.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cl_chains.draw.connect(_draw_crown_chains)
	_place(_cl_chains, 29, 16, 300, 300, hero)
	_cl_lock.name = "CrownLock"
	_cl_lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cl_lock.draw.connect(_draw_crown_lock)
	_place(_cl_lock, 29, 16, 300, 300, hero)
	_cl_status.name = "CrownStatus"
	_center(_text(_cl_status, 800, 12, Color("FFE9B8"), 0.6), 0, 358, 312, hero)
	# What it is.
	_center(_text(Label.new(), 900, 22, INK, 0.4), 0, DESIGN_WIDTH, 466, c).text = "SOVEREIGN CROWN"
	_center(_text(Label.new(), 600, 12, MUTED), 0, DESIGN_WIDTH, 496, c).text = "Animated avatar frame · the rarest in Chain Escape"
	# Earn it free.
	var earn := _card(_c(WHITE_CARD), _c(WHITE_CARD), _c(WHITE_EDGE), 20, 1)
	_place(earn, 16, 528, 358, 92, c)
	_place(_art(SMALL_FLAME), 16, 15, 14, 17, earn)
	_at(_text(Label.new(), 900, 14, INK), 36, 12, earn).text = "Or earn it free"
	_at(_text(Label.new(), 600, 11, MUTED), 16, 36, earn).text = "Keep a %d-day Daily streak" % ShopStore.CROWN_STREAK
	_cl_day.name = "CrownStreakDay"
	_text(_cl_day, 700, 11, [Color("C2541A"), Color("FFB074")])
	earn.add_child(_cl_day)
	_cl_day.position = Vector2(_px(250), _px(14))
	var track := Panel.new()
	track.add_theme_stylebox_override("panel", _flat_box(_c([Color("F1E6CF"), Color("2A3352")]), Color.TRANSPARENT, 5))
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(track, 16, 64, 326, 10, earn)
	_cl_fill.add_theme_stylebox_override("panel", _flat_box(Color("FF8A3D"), Color.TRANSPARENT, 5))
	_cl_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_cl_fill, 0, 0, 0, 10, track)
	# Bottom bar: PREVIEW, and BUY.
	var bar_box := _flat_box(_c([Color(Color("FFFEFA"), 0.97), Color("141A30")]), Color.TRANSPARENT, 0)
	bar_box.border_color = _c(WHITE_EDGE)
	bar_box.border_width_top = maxi(roundi(K), 2)
	_cl_bar.add_theme_stylebox_override("panel", bar_box)
	_cl_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cl_layer.add_child(_cl_bar)
	_cl_bar_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cl_bar.add_child(_cl_bar_content)
	_cl_button = ShopButton.new()
	_cl_button.name = "CrownPreview"
	_cl_button.build(170, 54, 17, 16, ShopButton.GOLD)
	_place(_cl_button, 20, 21, 170, 54, _cl_bar_content)
	_cl_button.pressed.connect(_preview_crown)
	_cl_buy = ShopButton.new()
	_cl_buy.name = "CrownBuy"
	_cl_buy.build(170, 54, 17, 16, ShopButton.GOLD)
	_place(_cl_buy, 200, 21, 170, 54, _cl_bar_content)
	_cl_buy.pressed.connect(func() -> void: _buy(ShopStore.SOVEREIGN_CROWN))


## Figma "2 · Purchase · Legendary reveal": the crown forms (06 legendary
## reveal, 3 s, once), then its name, MYTHIC and EQUIP NOW appear.
func _build_reveal() -> void:
	_reveal_layer.name = "LegendaryReveal"
	_reveal_layer.visible = false
	_reveal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reveal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_reveal_layer)
	var dark := ColorRect.new()
	dark.color = Color("0E0C12")
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reveal_layer.add_child(dark)
	var warm := TextureRect.new()
	warm.texture = _radial_texture(Color(Color("4A3418"), 0.9))
	warm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	warm.stretch_mode = TextureRect.STRETCH_SCALE
	warm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reveal_layer.add_child(warm)
	_rv_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rv_canvas.size = Vector2(_px(DESIGN_WIDTH), _px(844))
	_reveal_layer.add_child(_rv_canvas)
	var unlocked := _center(_text(Label.new(), 800, 13, Color("C9A35A"), 3.9), 0, DESIGN_WIDTH, 100, _rv_canvas)
	unlocked.text = "UNLOCKED"
	_rv_crown = _crown()
	_rv_crown.name = "RevealCrown"
	_place(_rv_crown, 25, 150, 340, 340, _rv_canvas)
	var title := _gold(30, 1.2, GOLD_TEXT)
	title.text = "SOVEREIGN CROWN"
	_rv_canvas.add_child(title)
	title.reset_size()
	title.position = Vector2((_px(DESIGN_WIDTH) - title.size.x) * 0.5, _px(516))
	# MYTHIC, between two little diamonds.
	var badge := GradientCard.new()
	badge.literal = true
	badge.vertical = true
	badge.setup(Color("8E1F2E"), Color("5A0F1C"), Color("F2C766"), _px(14), maxf(_px(1.5), 2.0))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(badge, 135, 566, 120, 30, _rv_canvas)
	var mythic := _gold(14, 2.52, [Color("FFF1B8"), Color("F4D27F"), Color("E8B04A")])
	mythic.text = "MYTHIC"
	badge.add_child(mythic)
	mythic.reset_size()
	mythic.position = Vector2((_px(120) - mythic.size.x) * 0.5 + _px(1.2), (_px(30) - mythic.size.y) * 0.5)
	var diamonds := Control.new()
	diamonds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diamonds.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	diamonds.draw.connect(func() -> void:
		for x: float in [_px(17), _px(103)]:
			var mid := Vector2(x, diamonds.size.y * 0.5)
			var r := _px(4)
			diamonds.draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -r), mid + Vector2(r, 0), mid + Vector2(0, r), mid + Vector2(-r, 0)]), Color("F2C766")))
	badge.add_child(diamonds)
	var words := _center(_text(Label.new(), 600, 13, Color("D8CDB8")), 0, DESIGN_WIDTH, 608, _rv_canvas)
	words.text = "Your avatar now wears the crown."
	var glow := TextureRect.new()
	glow.texture = _radial_texture(Color(Color("F2C766"), 0.4))
	_place(_fit_art(glow), 25, 670, 340, 114, _rv_canvas)
	_rv_equip = ShopButton.new()
	_rv_equip.name = "EquipNow"
	_rv_equip.build(300, 54, 19, 18, ShopButton.GOLD)
	_rv_equip.paint(ShopButton.GOLD, "EQUIP NOW")
	_rv_equip.label.add_theme_font_override("font", GameTheme.font(900, roundi(_px(1.52))))
	_place(_rv_equip, 45, 700, 300, 54, _rv_canvas)
	_rv_equip.pressed.connect(func() -> void:
		equip_requested.emit(ShopStore.SOVEREIGN_CROWN)
		_close_reveal())
	var later := Button.new()
	later.name = "Later"
	later.flat = true
	later.focus_mode = Control.FOCUS_NONE
	later.text = "Later"
	later.add_theme_font_override("font", GameTheme.font(700))
	later.add_theme_font_size_override("font_size", roundi(_px(14)))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		later.add_theme_color_override(state, Color("C9A35A"))
	for state: String in ["normal", "hover", "pressed", "focus"]:
		later.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_place(later, 145, 764, 100, 34, _rv_canvas)
	later.pressed.connect(_close_reveal)
	_rv_words = [title, badge, words, glow, _rv_equip, later]


func _open_reveal() -> void:
	_reveal_layer.visible = true
	if _reduced_motion:
		for word: Control in _rv_words:
			word.modulate.a = 1.0
		return
	for word: Control in _rv_words:
		word.modulate.a = 0.0
	_rv_crown.play_reveal()
	# The words rise in, slowly, as the reflection settles in slow motion.
	var start := SovereignFrame.reveal_time_of(REVEAL_WORDS_FRAME)
	var tween := create_tween().set_parallel()
	for index: int in _rv_words.size():
		var word := _rv_words[index]
		var end_y := word.position.y
		word.position.y = end_y + _px(16)
		tween.tween_property(word, "modulate:a", 1.0, 0.6).set_delay(start + 0.1 * index).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(word, "position:y", end_y, 0.7).set_delay(start + 0.1 * index).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _close_reveal() -> void:
	_reveal_layer.visible = false


## The Shop's price button: a flat gradient face (gold,
## teal or ice), or a flat white "Owned" / "Full" / countdown face.
class ShopButton extends Button:
	const GOLD := 0
	const TEAL := 1
	const ICE := 2
	const OWNED := 3
	## Face top, face bottom, text.
	const COLORS := {
		GOLD: [Color("FFE29A"), Color("E8B04A"), Color("2B1D08")],
		TEAL: [Color("3BD9BD"), Color("1E9E8A"), Color("FFFFFF")],
		ICE: [Color("9FDBFF"), Color("3B8FD9"), Color("FFFFFF")],
	}

	var label := Label.new()
	var base_style := GOLD
	var _face := GradientCard.new()
	var _corner := 14.0

	func build(w: float, h: float, font_size: float, corner: float, style: int) -> void:
		base_style = style
		_corner = corner
		flat = true
		focus_mode = Control.FOCUS_NONE
		for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		_face.literal = true
		_face.vertical = true
		_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_face.size = Vector2(ShopScreen._px(w), ShopScreen._px(h))
		add_child(_face)
		label.add_theme_font_override("font", GameTheme.font(900, roundi(ShopScreen._px(font_size * 0.02))))
		label.add_theme_font_size_override("font_size", roundi(ShopScreen._px(font_size)))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.size = _face.size
		_face.add_child(label)
		button_down.connect(func() -> void: _face.position.y = ShopScreen._px(2))
		button_up.connect(func() -> void: _face.position.y = 0.0)
		paint(style, "")

	func paint(style: int, text: String) -> void:
		label.text = text
		disabled = style == OWNED
		if style == OWNED:
			_face.setup(ShopScreen._c(ShopScreen.CONTROL_TOP), ShopScreen._c(ShopScreen.CONTROL_TOP), ShopScreen._c([Color("D6CFBF"), Color("343D58")]), ShopScreen._px(_corner), 2.0)
			label.add_theme_color_override("font_color", ShopScreen._c(ShopScreen.MUTED))
			return
		var colors: Array = COLORS[style]
		_face.setup(colors[0], colors[1], Color.TRANSPARENT, ShopScreen._px(_corner), 0.0)
		label.add_theme_color_override("font_color", colors[2])
