class_name ShopScreen
extends Control
## The Shop (Figma "Shop v9", page ECONOMY · COINS & DIAMONDS): the coins and
## diamonds held, then two tabs. REDEEM spends coins and diamonds: the 7-day
## check-in, Boosters, Arrow Themes and Chain Skins. BUY is real money:
## Featured, Coin Packs, Diamond Packs, the Royal Collection and Themes &
## Chains, then Restore purchases. One grid: two equal cards a row, each a
## tinted stage with the art, a name, a line and a full-width button (gold
## with a coin: coins; blue with a diamond: diamonds; gold with the price:
## money). Purchases go through ShopStore (no payment yet: see
## ShopStore.test_purchases), ask first and end on the success card.

signal back_requested
## EQUIP NOW on the crown's reveal: wear ShopStore item [param item].
signal equip_requested(item: String)

## Design pixels to screen pixels (the design frame is 390 wide).
const K := 720.0 / 390.0
const DESIGN_WIDTH := 390.0
## Finger travel (screen pixels) that makes a touch a drag, not a tap.
const TAP_SLOP := 18.0
const REDEEM := 0
const BUY := 1
## Where the tab's sections start, under the header and the tabs.
const CONTENT_TOP := 132.0
## The grid: 16 px margins, two 174 px columns 10 px apart.
const COLUMN := 174.0
const GUTTER := 10.0
const STAGE_TALL := 100.0
const CARD_TALL := 206.0

const GIFT := preload("res://assets/shop/gift.svg")
const HINT_BULB := preload("res://assets/shop/hint_bulb.svg")
const REMOVE_ADS_ICON := preload("res://assets/shop/remove_ads.svg")
const FREEZE := preload("res://assets/shop/streak_freeze.svg")
const SMALL_FLAME := preload("res://assets/shop/small_flame.svg")
const STARFIELD := preload("res://assets/shop/starfield.svg")
const COIN := preload("res://assets/coins/coin.png")
const DIAMOND := preload("res://assets/coins/diamond.png")
const ICON_BOOST := preload("res://assets/shop/section_boost.svg")
const ICON_THEME := preload("res://assets/shop/section_theme.svg")
const ICON_CHAIN := preload("res://assets/shop/section_chain.svg")
const ICON_STAR := preload("res://assets/shop/section_star.svg")
const ICON_CROWN := preload("res://assets/shop/section_crown.svg")
## The paper cannons fire (and the poppers sound) this long after the card opens.
const PURCHASE_SOUND_DELAY := 0.18
const THEME_ART := {
	ShopStore.THEME_EMBER: preload("res://assets/shop/theme_ember_forge.png"),
	ShopStore.THEME_MOONLIT: preload("res://assets/shop/theme_moonlit.svg"),
	ShopStore.THEME_CORAL: preload("res://assets/shop/theme_coral_reef.svg"),
	ShopStore.THEME_BLACK: preload("res://assets/shop/theme_black.png"),
	ShopStore.THEME_SOVEREIGN: preload("res://assets/shop/theme_sovereign.svg"),
}
## Product, name, line (the order of the preview's swipes).
const THEMES: Array[Array] = [
	[ShopStore.THEME_EMBER, "Ember Forge", "+ Inferno chains"],
	[ShopStore.THEME_MOONLIT, "Moonlit", "Silver arrows, starlight"],
	[ShopStore.THEME_CORAL, "Coral Reef", "Coral arrows, deep sea"],
	[ShopStore.THEME_BLACK, "Astralite Cosmic", "+ Eclipse chains"],
]
const CHAIN_ART := {
	ShopStore.CHAIN_BUTTERFLY: preload("res://assets/shop/chain_butterfly_court.png"),
	ShopStore.CHAIN_PHOENIX: preload("res://assets/shop/chain_phoenix_flight.png"),
}
const CHAINS: Array[Array] = [
	[ShopStore.CHAIN_BUTTERFLY, "Butterfly Court", "The chain flies away"],
	[ShopStore.CHAIN_PHOENIX, "Phoenix Flight", "A firebird breaks free"],
]
const GOLD_TEXT: Array[Color] = [Color("FFF1B8"), Color("EDC472"), Color("D9A23E")]

# Colours: [light, dark].
const BG := [[Color("FDEBDA"), Color("FEF2E6"), Color("FFF8F0")], [Color("0C1020"), Color("111629"), Color("161B30")]]
const SUN := [Color("FFB86B"), Color("6A4A3A")]
const INK := [Color("1C1F33"), Color("FFF6E7")]
const MUTED := [Color("7C7C86"), Color("A5B0CD")]
const KICKER := [Color("9C6B1C"), Color("E8B04A")]
const GREEN := [Color("22A65A"), Color("5EDB8F")]
const CONTROL_TOP := [Color("FFFFFF"), Color("1C2340")]
const CONTROL_EDGE := [Color("F1DFBF"), Color("343D58")]
const PILL_FILL := [Color(1, 1, 1, 0.9), Color("1C2340")]
const PILL_EDGE := [Color("EBD3A0"), Color("343D58")]
const CARD_FILL := [Color("FFFFFF"), Color("1A2038")]
const CARD_EDGE := [Color("ECE0CA"), Color("313A56")]
const GEM_EDGE := [Color("9CC8F5"), Color("2F5F8A")]
const TAB_BAR := [Color("F1E4CB"), Color("1A2038")]
const TAB_ON := [Color("FFFFFF"), Color("2A3354")]
const TAB_EDGE := [Color("E3C98F"), Color("4A5576")]
const TAB_OFF_TEXT := [Color("8A7A5E"), Color("8E97B4")]
const STRIKE := [Color("A9A296"), Color("8A7A60")]
## Each section's colour: [icon tile, card stage].
const BOOST := [[Color("FFE7A8"), Color("FFF4D9")], [Color("3A2E12"), Color("2A2414")]]
const THEME := [[Color("E4D9FF"), Color("F2ECFF")], [Color("2E2650"), Color("221E3A")]]
const CHAIN := [[Color("FFD9D3"), Color("FFEFEC")], [Color("4A2420"), Color("2E1C1C")]]
const FEATURED := [[Color("FFD6D6"), Color("FFF0F0")], [Color("4A1C22"), Color("2E1418")]]
const COINS := [[Color("FFE7A8"), Color("FFF4D9")], [Color("3A2E12"), Color("2A2414")]]
const GEMS := [[Color("D6E9FF"), Color("E8F3FF")], [Color("1C3050"), Color("172A44")]]
const ROYAL := [[Color("EADBFF"), Color("F5EDFF")], [Color("33244E"), Color("261E38")]]
const FREEZE_STAGE := [Color("E8F4FF"), Color("172A44")]
const ADS_STAGE := [Color("ECEEF8"), Color("222840")]
const GIFT_TOP := [Color("E9FBF6"), Color("12332E")]
const GIFT_BOTTOM := [Color("D4F3EA"), Color("0F2925")]
const GIFT_EDGE := [Color("8FDCCB"), Color("2A6B5E")]
const GIFT_KICKER := [Color("17806F"), Color("3BD9BD")]
const GIFT_SOFT := [Color("4E8F82"), Color("7FC9B8")]
const CLAIMED_FILL := [Color("F3F1EC"), Color("1E2236")]
const CLAIMED_EDGE := [Color("E2DCCF"), Color("343D58")]
const POPUP_TOP := [Color("FFFEFA"), Color("1C2340")]
const POPUP_BOTTOM := [Color("FFF2D9"), Color("161C33")]
const POPUP_BODY := [Color("5A5E6E"), Color("C4C7DA")]
const RECEIPT_FILL := [Color("FFFFFF"), Color("242C48")]
## Used by the Royal Set and crown pages.
const WHITE_CARD := [Color(1, 1, 1, 0.92), Color("1C2340")]
const WHITE_EDGE := [Color("EBD3A0"), Color("343D58")]
const POPULAR_TOP := [Color("FFF8E6"), Color("2A2214")]

var _scroll := ScrollContainer.new()
var _holder := Control.new()
var _canvas := Control.new()
var _sun := TextureRect.new()
var _back_button := Button.new()
## The coins and diamonds held, top right: earned ones fly into them.
var _coin_counter := CoinCounter.new()
var _gem_counter := CoinCounter.new().as_diamonds()
## Coins and diamonds already added but still to fly in (not shown yet), the
## flights waiting for their start (the success card closing) and the
## flights under way.
var _held := {ShopStore.COINS: 0, ShopStore.DIAMONDS: 0}
var _to_fly: Array[Array] = []
var _flying := {ShopStore.COINS: 0, ShopStore.DIAMONDS: 0}
var _tab := REDEEM
var _tab_buttons: Array[Button] = []
## The Buy tab waits until it is needed (see _ensure_buy).
var _buy_built := false
var _shown_name := "Your name"
var _tab_faces: Array[Panel] = []
var _tab_words: Array[Label] = []
## Each tab's sections, top to bottom.
var _blocks: Array[Array] = [[], []]
var _coin_packs_block: Control
var _gem_packs_block: Control
var _gift_card := GradientCard.new()
var _gift_art: TextureRect
var _wobble: Tween
var _gift_title := Label.new()
var _gift_sub := Label.new()
var _gift_button: ShopButton
## The money price buttons, by product id.
var _buttons: Dictionary[String, ShopButton] = {}
## The coin and diamond buttons, by product id.
var _redeem_buttons: Dictionary[String, ShopButton] = {}
var _all_buttons: Array[ShopButton] = []
## A chain skin's diamonds so far: [have, to go, bar fill].
var _progress: Dictionary[String, Array] = {}
var _clock := Timer.new()
var _overlay := Control.new()
## Cut-paper confetti over everything when an item is bought.
var _feedback: Feedback
## Asked before every purchase: what it is, its price, Cancel or BUY.
var _confirm := PurchaseConfirm.new()
var _paper := PaperConfetti.new()
## How the purchase being asked about is paid (ShopStore.MONEY, COINS or
## DIAMONDS).
var _paying := ShopStore.MONEY
## The check-in card: the seven days and COLLECT.
var _ck_layer := Control.new()
var _ck_card := Control.new()
var _ck_title := Label.new()
var _ck_tiles: Array[Control] = []
var _ck_collect: ShopButton
var _ck_note := Label.new()
var _ads: RewardedAds
## True while the check-in's ad plays.
var _ck_waiting := false
var _popup := Control.new()
var _popup_icon := TextureRect.new()
var _popup_title := MetalLabel.new()
var _popup_body := Label.new()
var _popup_receipt := Label.new()
## The success card's show: the medallion, its glow, the sparkles, the
## ribbon, the kind tag, the receipt and Later (themes and chain skins).
const POPUP_TALL := 484.0
const ICE_SATIN := {
	"ends": Color("1F5FA8"), "shoulder": Color("3B82D6"), "crown": Color("7FB9F2"), "shade": Color("0A2348"),
	"tail": [Color("3A7CCB"), Color("235A9E"), Color("133A6B")], "fold": Color("0B2140"), "under": Color("173F75"),
}
const ROSE_SATIN := {
	"ends": Color("9E2B3A"), "shoulder": Color("C8465A"), "crown": Color("EC7A8A"), "shade": Color("3A0812"),
	"tail": [Color("C44356"), Color("9A2C3E"), Color("631726")], "fold": Color("3D0D17"), "under": Color("60172A"),
}
var _cel_product := ""
var _cel_medal: GradientCard
var _cel_halo := TextureRect.new()
var _cel_shine := TextureRect.new()
var _cel_sparkles: Sparkles
var _cel_ribbon: CurvedRibbon
var _cel_chip: PanelContainer
var _cel_receipt: Panel
var _cel_paid := Label.new()
var _cel_paid_icon: TextureRect
var _cel_keep := Label.new()
var _cel_later: ShopButton
var _cel_use: ShopButton
var _cel_tweens: Array[Tween] = []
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
var _rv_unlocked: Label
## The cinema bars, top and bottom, while the crown forms.
var _rv_bars: Array[ColorRect] = []
## The reveal's effects: sparks drawn in, rings and the burst (drawn by
## _draw_reveal_fx from _rv_t), the white flash and the halo behind.
var _rv_fx := Control.new()
var _rv_flash := ColorRect.new()
var _rv_halo := TextureRect.new()
var _rv_t := -1.0
var _rv_run: Tween
var _rv_base := Vector2.ZERO
var _rv_words: Array[Control] = []
var _rv_equip: ShopButton

var _shop: ShopStore
var _hints: HintStore
var _daily: DailyStore
var _today := ""
var _reduced_motion := false
var _fit_scale := 1.0
## Touch tracking: a drag (scroll) is not a tap.
var _press_at := Vector2.ZERO
var _travel := 0.0


func _ready() -> void:
	_build()
	resized.connect(_fit)
	_fit()
	_clock.wait_time = 1.0
	_clock.autostart = true
	_clock.timeout.connect(_tick)
	add_child(_clock)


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
	if not _shop.changed.is_connected(_refresh):
		_shop.changed.connect(_refresh)
	_shown_name = player_name if not player_name.strip_edges().is_empty() else "Your name"
	_name_plates()
	for crown: SovereignFrame in _crowns:
		crown.animate = not reduced_motion
	_refresh()
	if not _reduced_motion:
		_start_loops()


## Builds the Buy tab the first time it is needed.
func _ensure_buy() -> void:
	if _buy_built or is_queued_for_deletion():
		return
	_buy_built = true
	var started := Time.get_ticks_usec()
	_build_buy()
	for block: Control in _blocks[BUY]:
		block.visible = _tab == BUY
	_name_plates()
	if _shop != null:
		_refresh()
		if not _reduced_motion:
			_start_loops()
	_layout()
	LagLog.note("shop Buy tab built in %d ms" % ((Time.get_ticks_usec() - started) / 1000))


func _name_plates() -> void:
	for label: Label in _plate_names:
		label.text = _shown_name
		label.reset_size()
		label.position = _plate_names[label] - label.size * 0.5


func get_back_button() -> Button:
	return _back_button


## The money price button for [param product] (a ShopStore product id).
func get_buy_button(product: String) -> Button:
	_ensure_buy()
	return _buttons.get(product)


## The coin or diamond button for [param product].
func get_redeem_button(product: String) -> Button:
	return _redeem_buttons.get(product)


## The check-in card's OPEN button.
func get_gift_button() -> Button:
	return _gift_button


## The check-in card's title ("Day 4 of 7", "Collected").
func get_gift_text() -> String:
	return _gift_title.text


## The coins and diamonds held ("1,240", "35"), as the top shows them once
## any flying in have landed.
func get_wallet_text() -> PackedStringArray:
	return PackedStringArray([_amount(_shop.coins()), _amount(_shop.diamonds())]) if _shop != null else PackedStringArray(["0", "0"])


func is_checkin_open() -> bool:
	return _ck_layer.visible


func get_checkin_collect_button() -> Button:
	return _ck_collect


func get_tab() -> int:
	return _tab


## Shows the REDEEM or BUY tab, from the top.
func show_tab(tab: int) -> void:
	if tab == BUY:
		_ensure_buy()
	if tab != _tab:
		Analytics.event("shop_tab", {"tab": "buy" if tab == BUY else "redeem"})
	_tab = tab
	for index: int in 2:
		var on := index == tab
		(_tab_faces[index].get_theme_stylebox("panel") as StyleBoxFlat).bg_color = _c(TAB_ON) if on else Color.TRANSPARENT
		(_tab_faces[index].get_theme_stylebox("panel") as StyleBoxFlat).border_color = _c(TAB_EDGE) if on else Color.TRANSPARENT
		_tab_words[index].add_theme_color_override("font_color", _c(INK) if on else _c(TAB_OFF_TEXT))
		for block: Control in _blocks[index]:
			block.visible = on
	_layout()
	_scroll.scroll_vertical = 0


## The words on a button ("$2.99", "100", "Owned", "Full").
func get_price_text(product: String) -> String:
	_ensure_buy()
	var button: ShopButton = _buttons.get(product, _redeem_buttons.get(product))
	return button.label.text if button != null else ""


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
	_feedback = feedback
	if feedback != null:
		_preview_layer.set_feedback(feedback)
	_preview_layer.set_worn(theme, chain_skin)


func get_page() -> Control:
	return _canvas


func handle_back() -> bool:
	if _confirm.visible:
		_confirm.close()
		return true
	if _overlay.visible:
		_close_popup()
		return true
	if _ck_layer.visible:
		_ck_layer.visible = false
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
	_show_wallet()
	_show_gift()
	var held := _daily.freezes() if _daily != null else 0
	var best := _daily.best_streak() if _daily != null else 0
	for button: ShopButton in _all_buttons:
		var product: String = button.get_meta("product")
		var currency: String = button.get_meta("currency")
		var price := _shop.price_of(product) if currency == ShopStore.MONEY else _amount(ShopStore.cost_of(product, currency))
		if product == ShopStore.SOVEREIGN_CROWN and _shop.owns_crown(best):
			button.paint(ShopButton.OWNED, "Owned")
		elif _shop.can_buy(product, held, currency):
			button.paint(button.base_style, price)
		elif int(ShopStore.PRODUCTS[product].get("freezes", 0)) > 0:
			button.paint(ShopButton.OWNED, "Full")
		else:
			button.paint(ShopButton.OWNED, "Owned")
	for product: String in _progress:
		var parts: Array = _progress[product]
		var cost := ShopStore.cost_of(product, ShopStore.DIAMONDS)
		var have := mini(_shop.diamonds(), cost)
		var owned := _shop.owns(product)
		for part: Control in parts:
			part.get_parent().visible = not owned
		(parts[0] as Label).text = "You have %d" % have
		(parts[1] as Label).text = "Ready" if have >= cost else "%d to go" % (cost - have)
		_right_label(parts[1], 162)
		(parts[2] as Control).size.x = _px(154) * float(have) / float(maxi(cost, 1))
	_preview_layer.refresh()
	_show_royal_button()
	_show_crown_locked()
	_tick()
	_layout()


## "1,240": [param value] with thousands commas.
static func _amount(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return digits + out


func _show_wallet() -> void:
	var x := 374.0
	for pair: Array in [[_gem_counter, ShopStore.DIAMONDS, _shop.diamonds()], [_coin_counter, ShopStore.COINS, _shop.coins()]]:
		var counter: CoinCounter = pair[0]
		var held: int = pair[2]
		var wide := counter.fit_width(held)
		x -= wide
		DesignKit.place(counter, x, 42.0 - counter.height * 0.5, wide, counter.height)
		if _flying[pair[1]] == 0:
			counter.set_amount(held - int(_held[pair[1]]))
		x -= 8.0


## [param amount] coins or diamonds ([param currency]) just added: the top
## keeps them back until they fly in ([method _fly_from]).
func _hold(currency: String, amount: int) -> void:
	if _reduced_motion or amount <= 0:
		return
	_held[currency] += amount
	_to_fly.append([currency, amount])


## Sends the held coins and diamonds flying from [param from] (global) into
## the counters at the top.
func _fly_from(from: Vector2) -> void:
	var flights := _to_fly.duplicate()
	_to_fly.clear()
	if _scroll.scroll_vertical > 0 and is_inside_tree():
		# The counters scroll with the page: bring them back into view first.
		var glide := create_tween()
		glide.tween_property(_scroll, "scroll_vertical", 0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		glide.tween_callback(_launch.bind(flights, from))
	else:
		_launch(flights, from)


func _launch(flights: Array, from: Vector2) -> void:
	for flight: Array in flights:
		var currency: String = flight[0]
		var amount: int = flight[1]
		var gems := currency == ShopStore.DIAMONDS
		var burst := CoinBurst.new()
		if gems:
			burst.as_diamonds()
		burst.feedback = _feedback
		add_child(burst)
		_flying[currency] += 1
		burst.finished.connect(func() -> void:
			_flying[currency] -= 1
			_held[currency] -= amount
			if _shop != null:
				_show_wallet())
		burst.play(from, _gem_counter if gems else _coin_counter, amount, mini(amount, 8))


func _show_gift() -> void:
	var ready := _shop.gift_ready(_today)
	var day := _shop.checkin_day(_today)
	var reward := ShopStore.checkin_reward(day)
	if ready:
		_gift_card.setup(_c(GIFT_TOP), _c(GIFT_BOTTOM), _c(GIFT_EDGE), _px(20), 2.0)
		_gift_title.text = "Day %d of 7" % day
		_gift_sub.text = "Today  +%d %s" % [reward["coins"], "coins"] if reward["coins"] > 0 else "Today  +%d diamonds" % reward["diamonds"]
	else:
		_gift_card.setup(_c(CLAIMED_FILL), _c(CLAIMED_FILL), _c(CLAIMED_EDGE), _px(20), 2.0)
		_gift_title.text = "Collected"
		_gift_sub.text = "Day %d of 7" % day
	# OPEN always opens the week (once collected, it shows the time left).
	_gift_button.paint(ShopButton.TEAL, "OPEN")
	_gift_art.rotation = 0.0


func _tick() -> void:
	if _shop != null and not _shop.gift_ready(_today):
		if _ck_layer.visible:
			_ck_collect.label.text = "NEXT IN  %s" % _countdown()


func _countdown() -> String:
	var seconds := DailyDate.seconds_until_tomorrow()
	return "%02d:%02d:%02d" % [seconds / 3600, (seconds % 3600) / 60, seconds % 60]


## The purchase sound, just after the popup starts to open.
func _purchase_sound() -> void:
	var pop := create_tween()
	pop.tween_interval(PURCHASE_SOUND_DELAY)
	pop.tween_callback(func() -> void:
		if _feedback != null:
			_feedback.play(Feedback.Sound.PURCHASE))


## A soft knock: not enough coins, or a short message (no ad...).
func _notice() -> void:
	if _feedback != null:
		_feedback.play(Feedback.Sound.NOTICE)


## A money price button: asks first (the confirmation card); BUY there buys.
func _buy(product: String) -> void:
	if _shop == null or not _shop.can_buy(product, _daily.freezes() if _daily != null else 0):
		return
	_paying = ShopStore.MONEY
	_confirm.calm = _reduced_motion
	_confirm.ask(product, _shop.price_of(product), line_of(product, _hints))


## A coin or diamond button: asks first; short of them, the Buy tab's packs.
func _redeem(product: String, currency: String) -> void:
	if _shop == null or not _shop.can_buy(product, _daily.freezes() if _daily != null else 0, currency):
		return
	var missing := _shop.short_of(product, currency)
	if missing > 0:
		var held := _shop.coins() if currency == ShopStore.COINS else _shop.diamonds()
		_confirm.calm = _reduced_motion
		_confirm.ask_short(product, currency, held, ShopStore.cost_of(product, currency))
		_notice()
		return
	_paying = currency
	_confirm.calm = _reduced_motion
	var have := _shop.coins() if currency == ShopStore.COINS else _shop.diamonds()
	_confirm.ask(product, _amount(ShopStore.cost_of(product, currency)), line_of(product, _hints), currency, have)


## GET COINS / GET DIAMONDS: the Buy tab, at those packs.
func _show_packs(currency: String) -> void:
	show_tab(BUY)
	var block := _coin_packs_block if currency == ShopStore.COINS else _gem_packs_block
	_scroll.scroll_vertical = int(block.position.y * _fit_scale)


## The Buy tab at the coin packs (Out of moves → Shop).
func show_coin_packs() -> void:
	_show_packs(ShopStore.COINS)


## The Buy tab at the diamond packs (Home's diamonds capsule).
func show_diamond_packs() -> void:
	_show_packs(ShopStore.DIAMONDS)
	# A Buy tab just built settles its height a frame later: scroll again.
	await get_tree().process_frame
	if is_inside_tree():
		_show_packs(ShopStore.DIAMONDS)


func is_short_open() -> bool:
	return _confirm.is_short()


func _purchase(product: String) -> void:
	if _shop == null:
		return
	var currency := _paying
	_paying = ShopStore.MONEY
	var just_plate := product == ShopStore.ROYAL_SET and _shop.only_plate_left()
	var grant := _shop.buy(product, _hints, _daily, currency)
	if grant.is_empty():
		return
	_hold(ShopStore.COINS, grant["coins"])
	_hold(ShopStore.DIAMONDS, grant["diamonds"])
	_refresh()
	var info: Dictionary = ShopStore.PRODUCTS[product]
	# Packs: the purchase sound (no confetti), then the coins clink in.
	if int(grant["coins"]) > 0 or int(grant["diamonds"]) > 0:
		_purchase_sound()
	if int(grant["coins"]) > 0:
		_open_popup(COIN, "+%s COINS" % _amount(grant["coins"]), "You now have %s coins." % _amount(_shop.coins()), product, currency)
		return
	if int(grant["diamonds"]) > 0:
		_open_popup(DIAMOND, "+%d DIAMONDS" % grant["diamonds"], "You now have %s diamonds." % _amount(_shop.diamonds()), product, currency)
		return
	# The crown has its own show (the legendary reveal).
	if not (product in [ShopStore.ROYAL_SET, ShopStore.SOVEREIGN_CROWN] and not just_plate):
		_celebrate(product)
	var hints: int = grant["hints"]
	var freezes: int = grant["freezes"]
	match product:
		ShopStore.HINTS_5, ShopStore.HINTS_20, ShopStore.HINTS_100, ShopStore.HINT_COIN:
			_open_popup(HINT_BULB, "+%d %s" % [hints, "HINT" if hints == 1 else "HINTS"], "Added to your hints. You now have %d." % _hints.get_hints(), product, currency)
		ShopStore.FREEZE_1, ShopStore.FREEZE_3, ShopStore.FREEZE_COIN:
			_open_popup(FREEZE, "+%d %s" % [freezes, "FREEZE" if freezes == 1 else "FREEZES"], "You now hold %d of %d Streak Freezes." % [_daily.freezes(), DailyStore.MAX_FREEZES], product, currency)
		ShopStore.REMOVE_ADS:
			_open_popup(REMOVE_ADS_ICON, "ADS REMOVED", "No more ads between levels.", product, currency)
		ShopStore.STARTER:
			_open_popup(GIFT, "WELCOME PACK", "Ads removed, %d hints and a Streak Freeze added." % hints, product, currency)
		ShopStore.ROYAL_PLATE:
			_open_popup(null, "NAME PLATE", "Wear it any time in Customize.", product, currency)
		ShopStore.ROYAL_SET, ShopStore.SOVEREIGN_CROWN:
			if just_plate:
				_open_popup(null, "NAME PLATE", "Your set is complete. Wear it in Customize.", product, currency)
			else:
				_open_reveal()
		ShopStore.CHAIN_BUTTERFLY, ShopStore.CHAIN_PHOENIX:
			_open_popup(CHAIN_ART[product], String(info["name"]).to_upper(), "Put it on now, or any time in Settings.", product, currency)
		_:
			_open_popup(THEME_ART[product], String(info["name"]).to_upper(), "A new arrow theme for every board.", product, currency)


## An item bought (not a coin or diamond pack): the paper cannons and the
## popper sound, in step with the card opening. Reduced motion: sound only.
func _celebrate(product: String) -> void:
	var glow: Color = _kind_of(product)["glow"]
	_purchase_sound()
	if _reduced_motion:
		return
	move_child(_paper, -1)
	_paper.celebrate([glow, glow.lightened(0.35)], PURCHASE_SOUND_DELAY + 0.02)


func get_paper() -> PaperConfetti:
	return _paper


func _restore() -> void:
	var count := _shop.restore() if _shop != null else 0
	_show_toast("Purchases are up to date" if count >= 0 else "")


# --- Check-in -----------------------------------------------------------------

## The ads the check-in plays before it pays (from Main).
func set_ads(ads: RewardedAds) -> void:
	_ads = ads


func is_checkin_waiting() -> bool:
	return _ck_waiting


func _open_checkin() -> void:
	if _shop == null:
		return
	var ready := _shop.gift_ready(_today)
	var day := _shop.checkin_day(_today)
	_ck_title.text = "Day %d of 7" % day
	for index: int in _ck_tiles.size():
		# Collected: today's tile is ticked like the days before it.
		_paint_day(_ck_tiles[index], index + 1, day if ready else day + 1)
	if not ready and day < 7:
		(_ck_tiles[day].get_node("Word") as Label).text = "TOMORROW"
	var reward := ShopStore.checkin_reward(day)
	var diamonds_day: bool = reward["diamonds"] > 0
	_ck_collect.icon_texture = DIAMOND if diamonds_day else COIN
	# An ad first: a short one for coins, a video for day 7's diamonds.
	var amount: int = reward["diamonds"] if diamonds_day else reward["coins"]
	_ck_collect.paint(ShopButton.TEAL, "COLLECT  %d" % amount)
	_ck_note.text = "Watch a video to collect your diamonds" if diamonds_day else "Watch a short ad to collect your coins"
	if not ready:
		# Collected today: the week to look at, and the time to the next.
		_ck_collect.icon_texture = null
		_ck_collect.paint(ShopButton.OWNED, "NEXT IN  %s" % _countdown())
		_ck_note.text = "Collected today · come back tomorrow" if day < 7 else "A full week! A new one starts tomorrow"
	_ck_layer.visible = true
	if _reduced_motion:
		return
	_ck_layer.modulate.a = 0.0
	var rest := _ck_card.scale
	_ck_card.scale = rest * 0.92
	var tween := create_tween().set_parallel()
	tween.tween_property(_ck_layer, "modulate:a", 1.0, 0.15)
	tween.tween_property(_ck_card, "scale", rest, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _collect_checkin() -> void:
	if _shop == null or _ck_waiting:
		return
	if not _shop.gift_ready(_today):
		_ck_layer.visible = false
		return
	# The ad comes first (Main gives the Shop its ads; without, as in a
	# bare Shop, it collects straight away).
	if _ads != null:
		if not _ads.is_available():
			_show_toast("No ad available right now · try again later")
			_notice()
			return
		var video: bool = ShopStore.checkin_reward(_shop.checkin_day(_today))["diamonds"] > 0
		_ck_waiting = true
		_ads.show_ad_of(RewardedAds.Kind.VIDEO if video else RewardedAds.Kind.SHORT)
		var watched: bool = await _ads.finished
		_ck_waiting = false
		if not is_inside_tree():
			return
		if not watched:
			_show_toast("Watch the whole ad to collect")
			_notice()
			return
	var from := _ck_collect.get_global_rect().get_center()
	var got := _shop.claim_checkin(_today)
	_ck_layer.visible = false
	if got.is_empty():
		return
	if _wobble != null:
		_wobble.kill()
	_hold(ShopStore.COINS, got["coins"])
	_hold(ShopStore.DIAMONDS, got["diamonds"])
	_refresh()
	if _feedback != null:
		_feedback.play(Feedback.Sound.COLLECT)
	_fly_from(from)
	_show_toast("Day %d of 7 collected · come back tomorrow" % got["day"] if got["day"] < 7 else "A full week! A new one starts tomorrow")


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
	var popup_fit := minf(_fit_scale, size.y / _px(POPUP_TALL + 140)) if size.y > 0.0 else _fit_scale
	_popup.scale = Vector2(popup_fit, popup_fit)
	_popup.position = Vector2((size.x - _px(330) * popup_fit) * 0.5, (size.y - _px(POPUP_TALL) * popup_fit) * 0.5 + _px(20))
	var ck_fit := minf(_fit_scale, size.y / _px(560)) if size.y > 0.0 else _fit_scale
	_ck_card.scale = Vector2(ck_fit, ck_fit)
	_ck_card.position = Vector2((size.x - _ck_card.size.x * ck_fit) * 0.5, (size.y - _ck_card.size.y * ck_fit) * 0.5 + _px(20))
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


## Stacks the open tab's sections under the tabs.
func _layout() -> void:
	var y := CONTENT_TOP
	for block: Control in _blocks[_tab]:
		if not block.visible:
			continue
		block.position.y = _px(y)
		y += block.size.y / K
	var height := y + 8.0
	_canvas.size.y = _px(height)
	_holder.custom_minimum_size = Vector2(0, _px(height) * _fit_scale)


# --- Touch --------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var button := event as InputEventMouseButton
		if button.pressed:
			_press_at = button.position
			_travel = 0.0
	elif event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		var motion := event as InputEventMouseMotion
		_travel = maxf(_travel, motion.position.distance_to(_press_at))


## [param on_tap] runs when [param button] is tapped, not when a drag that
## began on it scrolls.
func _tap(button: BaseButton, on_tap: Callable) -> void:
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.pressed.connect(func() -> void:
		var top := _top_layer()
		var layer_ok := top == null or top.is_ancestor_of(button)
		if _travel <= TAP_SLOP and not _overlay.visible and not _ck_layer.visible and layer_ok:
			on_tap.call())


# --- Popup and toast ----------------------------------------------------------

## The picture of [param product].
static func art_of(product: String) -> Texture2D:
	match product:
		ShopStore.HINTS_5, ShopStore.HINTS_20, ShopStore.HINTS_100, ShopStore.HINT_COIN:
			return HINT_BULB
		ShopStore.FREEZE_1, ShopStore.FREEZE_3, ShopStore.FREEZE_COIN:
			return FREEZE
		ShopStore.REMOVE_ADS:
			return REMOVE_ADS_ICON
		ShopStore.STARTER:
			return GIFT
	if ShopStore.COIN_PACKS.has(product):
		return COIN
	if ShopStore.GEM_PACKS.has(product):
		return DIAMOND
	return CHAIN_ART.get(product, THEME_ART.get(product, GIFT))


## What [param product] gives, in a line.
static func line_of(product: String, hints: HintStore = null) -> String:
	var info: Dictionary = ShopStore.PRODUCTS[product]
	match product:
		ShopStore.HINTS_5, ShopStore.HINTS_20, ShopStore.HINTS_100:
			return "%d hints added to your %d." % [int(info["hints"]), hints.get_hints() if hints != null else 0]
		ShopStore.HINT_COIN:
			return "Shows the next free arrow. You have %d." % (hints.get_hints() if hints != null else 0)
		ShopStore.FREEZE_1, ShopStore.FREEZE_3, ShopStore.FREEZE_COIN:
			return "Keeps your Daily streak safe on a missed day."
		ShopStore.REMOVE_ADS:
			return "No more ads between levels."
		ShopStore.STARTER:
			return "No ads, %d hints and a Streak Freeze." % int(info["hints"])
		ShopStore.SOVEREIGN_CROWN:
			return "Mythic animated avatar frame."
		ShopStore.ROYAL_PLATE:
			return "A golden plate for your name."
		ShopStore.ROYAL_SET:
			if ShopStore.current != null and ShopStore.current.only_plate_left():
				return "The last piece of your Royal Set."
			return "Sovereign Crown and Royal Name Plate."
	if info.has("coins"):
		return "Coins for themes, hints and Streak Freezes."
	if info.has("diamonds"):
		return "Diamonds for premium themes and chain skins."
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


## Idle motion: the check-in gift wobbles until collected and the crown's
## halo breathes.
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
		breathe.tween_method(_stepped_alpha.bind(glow, 1.0, 0.55, 1.8), 0.0, 1.0, 1.8)
		breathe.tween_method(_stepped_alpha.bind(glow, 0.55, 1.0, 1.8), 0.0, 1.0, 1.8)
		_loops.append(breathe)


## A slow breath in 30 steps a second, not one per frame: each step paints
## the whole Shop again (at 90 Hz the Shop was painted 90 times a second).
func _stepped_alpha(t: float, glow: Control, from: float, to: float, seconds: float) -> void:
	var step := floori(t * seconds * 30.0)
	if glow.get_meta("breath_step", -1) == step:
		return
	glow.set_meta("breath_step", step)
	glow.modulate.a = lerpf(from, to, 0.5 - 0.5 * cos(PI * t))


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
	_sun.texture = _radial_texture(Color(_c(SUN), 0.2))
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
	_canvas.size = Vector2(_px(DESIGN_WIDTH), _px(2000))
	_holder.add_child(_canvas)
	_build_header()
	_build_tabs()
	_build_redeem()
	# The Buy tab (about a third of the Shop) is built when it is first
	# shown, so a tap on the Shop button opens the Shop at once.
	show_tab(REDEEM)
	_build_preview()
	_build_royal_detail()
	_build_crown_locked()
	_build_reveal()
	_build_checkin()
	_build_popup()
	_paper.name = "PurchasePaper"
	_paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_paper)
	add_child(_confirm)
	_confirm.confirmed.connect(_purchase)
	_confirm.top_up.connect(_show_packs)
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
	_place(_back_button, 16, 20, 44, 44, _canvas)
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
	var title := _text(Label.new(), 900, 28, INK)
	title.text = "Shop"
	_at(title, 72, 18, _canvas)
	# The coins and diamonds held, sized by _show_wallet.
	_canvas.add_child(_coin_counter)
	_canvas.add_child(_gem_counter)


## REDEEM | BUY: a cream bar with the open tab in white.
func _build_tabs() -> void:
	var bar := Panel.new()
	bar.name = "Tabs"
	bar.add_theme_stylebox_override("panel", _flat_box(_c(TAB_BAR), Color.TRANSPARENT, 14))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(bar, 16, 78, 358, 42, _canvas)
	for index: int in 2:
		var tab := Button.new()
		tab.name = ["TabRedeem", "TabBuy"][index]
		tab.set_meta("click", "tick")
		tab.flat = true
		tab.focus_mode = Control.FOCUS_NONE
		for state: String in ["normal", "hover", "pressed", "focus"]:
			tab.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		_place(tab, 4 + 177 * index, 4, 173, 34, bar)
		var face := Panel.new()
		var box := _flat_box(Color.TRANSPARENT, Color.TRANSPARENT, 11)
		face.add_theme_stylebox_override("panel", box)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tab.add_child(face)
		var word := _text(Label.new(), 900, 15, INK)
		word.text = ["Redeem", "Buy"][index]
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		word.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tab.add_child(word)
		_tap(tab, show_tab.bind(index))
		_tab_buttons.append(tab)
		_tab_faces.append(face)
		_tab_words.append(word)


func _build_redeem() -> void:
	# The 7-day check-in: a mint box, OPEN shows the week.
	var block := _new_block(REDEEM, 108)
	_gift_card.literal = true
	_gift_card.vertical = true
	_gift_card.name = "DailyCheckIn"
	_place(_gift_card, 16, 0, 358, 84, block)
	var glow := TextureRect.new()
	glow.texture = _radial_texture(Color(Color("2BC4AA"), 0.3))
	_place(_fit_art(glow), -10, -12, 106, 106, _gift_card)
	_gift_art = _art(GIFT)
	_place(_gift_art, 13, 14, 56, 56, _gift_card)
	_gift_art.pivot_offset = Vector2(_px(28), _px(50))
	_at(_text(Label.new(), 800, 10, GIFT_KICKER, 1.4), 81, 12, _gift_card).text = "DAILY CHECK-IN"
	_at(_text(_gift_title, 900, 17, INK), 81, 26, _gift_card)
	_at(_text(_gift_sub, 600, 11, GIFT_SOFT), 81, 52, _gift_card)
	_gift_button = ShopButton.new()
	_gift_button.name = "GiftButton"
	_gift_button.build(90, 42, 15, 14, ShopButton.TEAL)
	_place(_gift_button, 253, 21, 90, 42, _gift_card)
	_tap(_gift_button, _open_checkin)
	# Boosters.
	block = _new_block(REDEEM, 278)
	_head(block, BOOST, ICON_BOOST, "Boosters", "Help when you're stuck")
	var hint := _grid_card(block, 0, 46, CARD_TALL, _pick(BOOST)[1], "1 Hint", "Shows a free arrow")
	_stage_art(hint[1], HINT_BULB, 70, 68)
	_pay_button(ShopStore.HINT_COIN, ShopStore.COINS, hint[0])
	var freeze := _grid_card(block, 1, 46, CARD_TALL, _c(FREEZE_STAGE), "Streak Freeze", "Saves a missed day")
	_stage_art(freeze[1], FREEZE, 64, 64)
	_badge(freeze[0], "MAX %d" % DailyStore.MAX_FREEZES, _c(CARD_FILL), Color("2E64B4"))
	_pay_button(ShopStore.FREEZE_COIN, ShopStore.COINS, freeze[0])
	# Arrow Themes: two for coins, two premium for diamonds.
	block = _new_block(REDEEM, 494)
	_head(block, THEME, ICON_THEME, "Arrow Themes", "Change the look of every board", "4 themes", Color("6A44D0"))
	var order := [ShopStore.THEME_MOONLIT, ShopStore.THEME_CORAL, ShopStore.THEME_EMBER, ShopStore.THEME_BLACK]
	for index: int in order.size():
		var product: String = order[index]
		var entry: Array = THEMES.filter(func(row: Array) -> bool: return row[0] == product)[0]
		var gems := ShopStore.cost_of(product, ShopStore.DIAMONDS) > 0
		var card := _grid_card(block, index % 2, 46 + 216 * (index / 2), CARD_TALL, _pick(THEME)[1], entry[1], entry[2], _c(GEM_EDGE) if gems else _c(CARD_EDGE), 1.5 if gems else 1.0)
		_cover_art(card[1], THEME_ART[product])
		_peek_button(product, 6, 6, 162, STAGE_TALL, card[0])
		if gems:
			_badge(card[0], "PREMIUM", _c(CARD_FILL), Color("2E64B4"), DIAMOND)
		_pay_button(product, ShopStore.DIAMONDS if gems else ShopStore.COINS, card[0])
	# Chain Skins, with how far the player's diamonds go.
	block = _new_block(REDEEM, 302)
	_head(block, CHAIN, ICON_CHAIN, "Chain Skins", "Worn on every theme", "2 skins", Color("C2453A"))
	for index: int in CHAINS.size():
		var chain: Array = CHAINS[index]
		var card := _grid_card(block, index, 46, CARD_TALL + 24, _pick(CHAIN)[1], chain[1], chain[2], _c(GEM_EDGE), 1.5)
		_stage_art(card[1], CHAIN_ART[chain[0]], 150, 92)
		_peek_button(chain[0], 6, 6, 162, STAGE_TALL, card[0])
		_progress_bar(chain[0], card[0])
		_pay_button(chain[0], ShopStore.DIAMONDS, card[0])


func _build_buy() -> void:
	# Featured: the Sovereign Crown.
	var block := _new_block(BUY, 232)
	_head(block, FEATURED, ICON_STAR, "Featured", "Mythic · Shop only")
	var hero := _panel_card(16, 46, 358, 160, _c(CARD_FILL), Color("E8B04A"), 20, 2, block)
	var stage := GradientCard.new()
	stage.literal = true
	stage.vertical = true
	stage.setup(Color("2A2E63"), Color("12153A"), Color.TRANSPARENT, _px(14), 0.0)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(stage, 8, 8, 136, 144, hero)
	var halo := TextureRect.new()
	halo.name = "BreatheHalo"
	halo.texture = _radial_texture(Color(Color("F2C766"), 0.38))
	_place(_fit_art(halo), -12, -8, 160, 160, stage)
	var stars := _art(STARFIELD)
	stars.stretch_mode = TextureRect.STRETCH_SCALE
	_place(stars, 0, 0, 136, 144, stage)
	_place(_crown(), 4, 8, 128, 128, stage)
	var peek := Button.new()
	peek.name = "CrownLockedOpen"
	peek.flat = true
	peek.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "focus"]:
		peek.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_place(peek, 8, 8, 136, 144, hero)
	_tap(peek, open_crown_locked)
	var mythic := _chip("MYTHIC FRAME", _c([Color("FBE1DF"), Color("4A1C22")]), Color.TRANSPARENT, _c([Color("A52A2A"), Color("FF9A9A")]), 900, 9, 0.9, 8, 1, 8)
	hero.add_child(mythic)
	mythic.position = Vector2(_px(156), _px(12))
	_at(_text(Label.new(), 900, 19, INK), 156, 30, hero).text = "Sovereign Crown"
	var about := _text(Label.new(), 600, 11.5, MUTED)
	about.text = "Animated royal frame for your avatar"
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.add_theme_constant_override("line_spacing", roundi(_px(-4)))
	_place(about, 156, 58, 190, 36, hero)
	_place(_art(SMALL_FLAME), 156, 98, 11, 13, hero)
	_at(_text(Label.new(), 700, 10.5, [Color("D9792B"), Color("FFB547")]), 171, 94, hero).text = "or free at a %d-day streak" % ShopStore.CROWN_STREAK
	_pay_button(ShopStore.SOVEREIGN_CROWN, ShopStore.MONEY, hero, Rect2(156, 114, 190, 38))
	# Coin Packs: four cards, then the biggest one wide.
	block = _new_block(BUY, 612)
	_coin_packs_block = block
	_head(block, COINS, COIN, "Coin Packs", "Bigger packs, bigger bonus")
	var coin_packs := [[ShopStore.COINS_600, "Starter pack", 1, ""], [ShopStore.COINS_1300, "+8% bonus", 2, ""], [ShopStore.COINS_2800, "+16% bonus", 3, "POPULAR"], [ShopStore.COINS_6000, "+24% bonus", 4, ""]]
	for index: int in coin_packs.size():
		var pack: Array = coin_packs[index]
		var popular: bool = not String(pack[3]).is_empty()
		var card := _grid_card(block, index % 2, 46 + 216 * (index / 2), CARD_TALL, _pick(COINS)[1], "%s coins" % _amount(ShopStore.PRODUCTS[pack[0]]["coins"]), pack[1], Color("F0B85A") if popular else _c(CARD_EDGE), 1.5 if popular else 1.0)
		if index > 0:
			(card[0].get_node("Sub") as Label).add_theme_color_override("font_color", _c(GREEN))
		_stack(card[1], COIN, pack[2], 50)
		if popular:
			_badge(card[0], pack[3], Color("F0A63A"), Color.WHITE)
		_pay_button(pack[0], ShopStore.MONEY, card[0])
	var wide := _panel_card(16, 478, 358, 108, _c(CARD_FILL), Color("3CC3A6"), 18, 1.5, block)
	var pile := _stage(wide, 6, 6, 150, 96, _pick(COINS)[1])
	_stack(pile, COIN, 5, 46)
	_at(_text(Label.new(), 900, 17, INK), 168, 10, wide).text = "12,000 coins"
	_at(_text(Label.new(), 700, 11.5, GREEN), 168, 34, wide).text = "+32% bonus"
	_pay_button(ShopStore.COINS_12000, ShopStore.MONEY, wide, Rect2(168, 58, 176, 40))
	_badge(wide, "BEST VALUE", Color("1E9E8A"), Color.WHITE)
	# Diamond Packs.
	block = _new_block(BUY, 494)
	_gem_packs_block = block
	_head(block, GEMS, DIAMOND, "Diamond Packs", "For premium themes and chain skins")
	var gem_packs := [[ShopStore.GEMS_12, "Try it", 1], [ShopStore.GEMS_40, "Over half a chain skin", 2], [ShopStore.GEMS_85, "A chain + extra", 3], [ShopStore.GEMS_225, "Most for your money", 4]]
	for index: int in gem_packs.size():
		var pack: Array = gem_packs[index]
		var best := index == 3
		var card := _grid_card(block, index % 2, 46 + 216 * (index / 2), CARD_TALL, _pick(GEMS)[1], "%d diamonds" % ShopStore.PRODUCTS[pack[0]]["diamonds"], pack[1], Color("3CC3A6") if best else _c(GEM_EDGE), 1.5)
		_stack(card[1], DIAMOND, pack[2], 50)
		if best:
			_badge(card[0], "BEST VALUE", Color("1E9E8A"), Color.WHITE)
		_pay_button(pack[0], ShopStore.MONEY, card[0])
	# Royal Collection: the set, then the plate and Remove Ads.
	block = _new_block(BUY, 488)
	_head(block, ROYAL, ICON_CROWN, "Royal Collection", "Crown your profile")
	_build_royal_card(block)
	var plate := _grid_card(block, 0, 256, CARD_TALL, _pick(ROYAL)[1], "Name Plate", "Golden plate for your name")
	var plate_art := _royal_plate_art()
	_place(plate_art, 11, 29, 140, 42.3, plate[1])
	_pay_button(ShopStore.ROYAL_PLATE, ShopStore.MONEY, plate[0])
	var ads := _grid_card(block, 1, 256, CARD_TALL, _c(ADS_STAGE), "Remove Ads", "No ads between levels")
	_stage_art(ads[1], REMOVE_ADS_ICON, 58, 58)
	_pay_button(ShopStore.REMOVE_ADS, ShopStore.MONEY, ads[0])
	# Themes & Chains for money.
	block = _new_block(BUY, 710)
	_head(block, THEME, ICON_THEME, "Themes & Chains", "Unlock instantly with money", "6 items", Color("6A44D0"))
	var items := [ShopStore.THEME_MOONLIT, ShopStore.THEME_CORAL, ShopStore.THEME_EMBER, ShopStore.THEME_BLACK, ShopStore.CHAIN_BUTTERFLY, ShopStore.CHAIN_PHOENIX]
	for index: int in items.size():
		var product: String = items[index]
		var chain := CHAIN_ART.has(product)
		var card := _grid_card(block, index % 2, 46 + 216 * (index / 2), CARD_TALL, _pick(CHAIN if chain else THEME)[1], ShopStore.PRODUCTS[product]["name"], "Chain skin" if chain else ("Theme" + (" + Inferno chains" if product == ShopStore.THEME_EMBER else (" + Eclipse chains" if product == ShopStore.THEME_BLACK else ""))))
		if chain:
			_stage_art(card[1], CHAIN_ART[product], 150, 92)
		else:
			_cover_art(card[1], THEME_ART[product])
		_peek_button(product, 6, 6, 162, STAGE_TALL, card[0])
		_pay_button(product, ShopStore.MONEY, card[0])
	# Restore purchases, alone at the bottom.
	block = _new_block(BUY, 40)
	var restore := Button.new()
	restore.name = "RestoreButton"
	restore.flat = true
	restore.focus_mode = Control.FOCUS_NONE
	restore.text = "Restore purchases"
	restore.add_theme_font_override("font", GameTheme.font(900))
	restore.add_theme_font_size_override("font_size", roundi(_px(15)))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		restore.add_theme_color_override(state, _c([Color("B8701A"), Color("E8B04A")]))
	for state: String in ["normal", "hover", "pressed", "focus"]:
		restore.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_place(restore, 110, 0, 170, 32, block)
	_tap(restore, _restore)


## The Royal Set: the crown and the plate side by side; once the crown is the
## player's, the crown dims and just the plate is sold.
func _build_royal_card(block: Control) -> void:
	var card := _panel_card(16, 46, 358, 200, _c(CARD_FILL), Color("B58BEB"), 20, 2, block)
	var stage := GradientCard.new()
	stage.literal = true
	stage.vertical = true
	stage.setup(_c([Color("F5EDFF"), Color("2A2140")]), _c([Color("E9DCFF"), Color("1E1830")]), Color.TRANSPARENT, _px(14), 0.0)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(stage, 8, 8, 342, 128, card)
	var whole := _layer(stage, _royal_whole)
	_place(_crown(), 30, 12, 104, 104, whole)
	_at(_text(Label.new(), 900, 22, [Color("8E5BD6"), Color("C9A6F5")]), 148, 46, whole).text = "+"
	_place(_royal_plate_art(), 176, 43, 140, 42.3, whole)
	var rest := _layer(stage, _royal_rest)
	var dim := _crown()
	_place(dim, 30, 12, 104, 104, rest)
	_royal_dimmed.append(dim)
	_at(_text(Label.new(), 900, 22, [Color("8E5BD6"), Color("C9A6F5")]), 148, 46, rest).text = "+"
	_named_plate(176, 43, 140, 9, rest)
	_purchased_mark(82, 64, stage, _crown_marks)
	_purchased_mark(246, 100, stage, _plate_marks)
	_peek_button(ShopStore.ROYAL_SET, 8, 8, 342, 128, card, true)
	_badge(card, "BUNDLE", Color("8E5BD6"), Color.WHITE)
	_at(_text(Label.new(), 900, 18, INK), 14, 142, card).text = "Royal Set"
	var worth := _at(_text(Label.new(), 700, 12, STRIKE), 14, 168, card)
	_strike(worth, ShopStore.PRODUCTS[ShopStore.ROYAL_SET]["worth"])
	_royal_whole.append(worth)
	var save := _at(_text(Label.new(), 900, 12, GREEN), 70, 168, card)
	save.text = "Save $1.99"
	_royal_whole.append(save)
	_rs_line.name = "RoyalLine"
	_at(_text(_rs_line, 800, 12, KICKER), 14, 168, card)
	# Kept for the Royal Set page's wording; not shown on the card.
	_rs_note.visible = false
	card.add_child(_rs_note)
	_pay_button(ShopStore.ROYAL_SET, ShopStore.MONEY, card, Rect2(208, 146, 136, 44), 17)


func _build_checkin() -> void:
	_ck_layer.name = "CheckIn"
	_ck_layer.visible = false
	_ck_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ck_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_ck_layer)
	var dim := ColorRect.new()
	dim.color = Color(Color("0B0E1A"), 0.6 if Palette.is_light else 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ck_layer.add_child(dim)
	_ck_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ck_card.size = Vector2(_px(338), _px(472))
	_ck_layer.add_child(_ck_card)
	_place(_card(_c(GIFT_TOP), _c(GIFT_BOTTOM), _c(GIFT_EDGE), 26, 2), 0, 42, 338, 430, _ck_card)
	var medal := Panel.new()
	medal.add_theme_stylebox_override("panel", _flat_box(_c(GIFT_TOP), _c(GIFT_EDGE), 42))
	(medal.get_theme_stylebox("panel") as StyleBoxFlat).set_border_width_all(roundi(_px(3)))
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(medal, 127, 0, 84, 84, _ck_card)
	_place(_art(GIFT), 17, 14, 50, 50, medal)
	var close := Button.new()
	close.name = "CheckInClose"
	close.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "focus"]:
		close.add_theme_stylebox_override(state, _flat_box(_c(CONTROL_TOP), _c(GIFT_EDGE), 17))
	# Inside the card's top-right corner, 14 from both edges.
	_place(close, 290, 56, 34, 34, _ck_card)
	var cross := Control.new()
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cross.draw.connect(func() -> void:
		var a := _px(11)
		var b := _px(23)
		cross.draw_line(Vector2(a, a), Vector2(b, b), _c(GIFT_KICKER), _px(2.6), true)
		cross.draw_line(Vector2(b, a), Vector2(a, b), _c(GIFT_KICKER), _px(2.6), true))
	close.add_child(cross)
	close.pressed.connect(func() -> void: _ck_layer.visible = false)
	_center(_text(Label.new(), 800, 10.5, GIFT_KICKER, 1.6), 0, 338, 96, _ck_card).text = "DAILY CHECK-IN"
	_center(_text(_ck_title, 900, 25, INK), 0, 338, 112, _ck_card)
	_center(_text(Label.new(), 600, 11.5, GIFT_SOFT), 0, 338, 148, _ck_card).text = "Come back every day · miss one and it restarts"
	for index: int in 7:
		var x := 21.0 + 76.0 * (index % 4)
		var y := 180.0 if index < 4 else 276.0
		_ck_tiles.append(_day_tile(index + 1, x, y, 144.0 if index == 6 else 68.0))
	_ck_collect = ShopButton.new()
	_ck_collect.name = "CollectButton"
	_ck_collect.build(296, 54, 18, 16, ShopButton.TEAL)
	_place(_ck_collect, 21, 380, 296, 54, _ck_card)
	_ck_collect.pressed.connect(_collect_checkin)
	_text(_ck_note, 700, 11, GIFT_SOFT)
	_ck_note.name = "CheckInNote"
	_center(_ck_note, 0, 338, 442, _ck_card)


## One day of the check-in week, [param width] wide (day 7 is double).
func _day_tile(day: int, x: float, y: float, width: float) -> Control:
	var tile := Panel.new()
	tile.name = "Day%d" % day
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_theme_stylebox_override("panel", _flat_box(Color.WHITE, Color.WHITE, 14))
	_place(tile, x, y, width, 88, _ck_card)
	var word := _center(_text(Label.new(), 800, 9, GIFT_SOFT, 0.8), 0, width, 8, tile)
	word.name = "Word"
	var reward := ShopStore.checkin_reward(day)
	var gems: bool = reward["diamonds"] > 0
	var icon := _art(DIAMOND if gems else COIN)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_place(icon, (width - 28) * 0.5, 28, 28, 28, tile)
	var amount := _center(_text(Label.new(), 900, 13, INK), 0, width, 58, tile)
	amount.name = "Amount"
	amount.text = "+%d" % (reward["diamonds"] if gems else reward["coins"])
	var tick := Control.new()
	tick.name = "Tick"
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tick.draw.connect(_draw_tick.bind(tick))
	_place(tick, width - 13, -7, 20, 20, tile)
	return tile


## Colours day [param day]'s tile: done (faded, ticked), today (teal) or
## still to come (white; day 7 icy).
func _paint_day(tile: Control, day: int, today: int) -> void:
	var box := tile.get_theme_stylebox("panel") as StyleBoxFlat
	var word := tile.get_node("Word") as Label
	var amount := tile.get_node("Amount") as Label
	var done := day < today
	var now := day == today
	(tile.get_node("Tick") as Control).visible = done
	word.text = "TODAY" if now else "DAY %d" % day
	tile.modulate.a = 0.6 if done else 1.0
	if now:
		box.bg_color = Color("1E9E8A")
		box.border_color = Color("17806F")
		word.add_theme_color_override("font_color", Color.WHITE)
		amount.add_theme_color_override("font_color", Color.WHITE)
	elif day == 7:
		box.bg_color = _c([Color("E6F2FF"), Color("172A44")])
		box.border_color = _c([Color("9CC8F5"), Color("2F5F8A")])
		word.add_theme_color_override("font_color", _c([Color("2E64B4"), Color("8FC4EE")]))
		amount.add_theme_color_override("font_color", _c([Color("2E64B4"), Color("8FC4EE")]))
	else:
		box.bg_color = _c([Color("FFFFFF"), Color("1A2B2A")])
		box.border_color = _c(GIFT_EDGE)
		word.add_theme_color_override("font_color", _c(GIFT_KICKER))
		amount.add_theme_color_override("font_color", _c(INK))


# --- Grid pieces ----------------------------------------------------------------

## A section of [param tab], [param height] design pixels tall (its gap below
## included).
func _new_block(tab: int, height: float) -> Control:
	var block := Control.new()
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.size = Vector2(_px(DESIGN_WIDTH), _px(height))
	_canvas.add_child(block)
	_blocks[tab].append(block)
	return block


## The light or dark half of a [light, dark] pair of colours.
static func _pick(pair: Array) -> Array:
	return pair[0] if Palette.is_light else pair[1]


## A section's head: its coloured icon tile, title and line, and a note on
## the right.
func _head(block: Control, colors: Array, icon: Texture2D, title: String, line: String, note: String = "", note_color: Color = Color.TRANSPARENT) -> void:
	var tile := Panel.new()
	tile.add_theme_stylebox_override("panel", _flat_box(_pick(colors)[0], Color.TRANSPARENT, 10))
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(tile, 16, 0, 34, 34, block)
	var art := _art(icon)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_place(art, 6, 6, 22, 22, tile)
	_at(_text(Label.new(), 900, 17, INK), 60, -5, block).text = title
	_at(_text(Label.new(), 600, 11.5, MUTED), 60, 18, block).text = line
	if not note.is_empty():
		var right := _text(Label.new(), 700, 11.5, note_color if Palette.is_light else note_color.lightened(0.35))
		right.text = note
		right.position.y = _px(8)
		block.add_child(right)
		_right_label(right, 374)


## A flat card: [param fill] with a [param edge] line.
func _panel_card(x: float, y: float, w: float, h: float, fill: Color, edge: Color, corner: float, edge_width: float, parent: Control) -> Panel:
	var card := Panel.new()
	var box := _flat_box(fill, edge, corner)
	box.set_border_width_all(maxi(roundi(_px(edge_width)), 1))
	card.add_theme_stylebox_override("panel", box)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	_place(card, x, y, w, h, parent)
	return card


## A tinted stage that cuts its art to its round corners.
func _stage(parent: Control, x: float, y: float, w: float, h: float, tint: Color) -> Panel:
	var stage := Panel.new()
	stage.name = "Stage"
	stage.add_theme_stylebox_override("panel", _flat_box(tint, Color.TRANSPARENT, 13))
	stage.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(stage, x, y, w, h, parent)
	return stage


## The grid's card in [param column] (0 left, 1 right): a stage on top, the
## name and a line under it; the button goes at the bottom. Returns
## [card, stage].
func _grid_card(block: Control, column: int, y: float, tall: float, tint: Color, title: String, line: String, edge: Color = Color.TRANSPARENT, edge_width: float = 1.0) -> Array:
	var card := _panel_card(16 + (COLUMN + GUTTER) * column, y, COLUMN, tall, _c(CARD_FILL), edge if edge.a > 0.0 else _c(CARD_EDGE), 18, edge_width, block)
	card.name = "Card_" + title.replace(" ", "_").replace(",", "")
	var stage := _stage(card, 6, 6, COLUMN - 12, STAGE_TALL, tint)
	var name_label := _at(_text(Label.new(), 900, 15, INK), 10, STAGE_TALL + 8, card)
	name_label.name = "Title"
	name_label.text = title
	var sub := _at(_text(Label.new(), 600, 11.5, MUTED), 10, STAGE_TALL + 30, card)
	sub.name = "Sub"
	sub.text = line
	return [card, stage]


## [param texture] in the middle of [param stage], [param w] by [param h].
func _stage_art(stage: Control, texture: Texture2D, w: float, h: float) -> void:
	var art := _art(texture)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_place(art, (stage.size.x / K - w) * 0.5, (stage.size.y / K - h) * 0.5, w, h, stage)


## [param texture] filling all of [param stage] (a theme's board).
func _cover_art(stage: Control, texture: Texture2D) -> void:
	var art := _art(texture)
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(art)


## [param count] coins (or diamonds) in an overlapping row, in the middle of
## [param stage].
func _stack(stage: Control, texture: Texture2D, count: int, side: float) -> void:
	var step := side * 0.45
	var wide := side + step * (count - 1)
	var x := (stage.size.x / K - wide) * 0.5
	var y := (stage.size.y / K - side - 8.0) * 0.5
	for index: int in count:
		var art := _art(texture)
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_place(art, x + step * index, y + (0.0 if index % 2 == 1 else 8.0), side, side, stage)


## A small word chip on a card's top-left corner (MAX 3, PREMIUM, POPULAR).
func _badge(card: Control, word: String, fill: Color, ink: Color, icon: Texture2D = null) -> void:
	var chip := Panel.new()
	chip.name = "Badge"
	chip.add_theme_stylebox_override("panel", _flat_box(fill, Color.TRANSPARENT, 9))
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(chip)
	var label := _text(Label.new(), 900, 9.5, ink, 0.6)
	label.text = word
	chip.add_child(label)
	label.reset_size()
	var left := 8.0
	if icon != null:
		var art := _art(icon)
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_place(art, 6, 3.5, 12, 12, chip)
		left = 21.0
	chip.position = Vector2(_px(12), _px(12))
	chip.size = Vector2(_px(left + 8) + label.size.x, _px(19))
	label.position = Vector2(_px(left), (chip.size.y - label.size.y) * 0.5)


## A chain skin's diamonds so far: "You have 70", "30 to go" and a bar.
func _progress_bar(product: String, card: Control) -> void:
	var holder := Control.new()
	holder.name = "Progress"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(holder, 0, STAGE_TALL + 50, COLUMN, 24, card)
	var have := _at(_text(Label.new(), 800, 10.5, [Color("2E64B4"), Color("8FC4EE")]), 10, 0, holder)
	var to_go := _text(Label.new(), 600, 10.5, MUTED)
	to_go.position.y = 0
	holder.add_child(to_go)
	var track := Panel.new()
	track.add_theme_stylebox_override("panel", _flat_box(_c([Color("DCE8F7"), Color("24344F")]), Color.TRANSPARENT, 3))
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(track, 10, 19, 154, 5, holder)
	var fill := Panel.new()
	fill.add_theme_stylebox_override("panel", _flat_box(Color("3D8BE6"), Color.TRANSPARENT, 3))
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(fill, 0, 0, 0, 5, track)
	_progress[product] = [have, to_go, fill]


## The card's full-width button at the bottom (or at [param at]): money is
## gold with the price; coins gold with a coin; diamonds blue with a diamond.
func _pay_button(product: String, currency: String, card: Control, at: Rect2 = Rect2(), font_size: float = 15) -> ShopButton:
	var rect := at if at.size != Vector2.ZERO else Rect2(6, card.size.y / K - 8 - 38, COLUMN - 12, 38)
	var style := ShopButton.GEM if currency == ShopStore.DIAMONDS else ShopButton.GOLD
	var button := ShopButton.new()
	button.name = ("Buy_" if currency == ShopStore.MONEY else currency.capitalize() + "_") + product
	button.icon_texture = COIN if currency == ShopStore.COINS else (DIAMOND if currency == ShopStore.DIAMONDS else null)
	button.build(rect.size.x, rect.size.y, font_size, 12, style)
	_place(button, rect.position.x, rect.position.y, rect.size.x, rect.size.y, card)
	button.set_meta("product", product)
	button.set_meta("currency", currency)
	if currency == ShopStore.MONEY:
		_tap(button, _buy.bind(product))
		_buttons[product] = button
	else:
		_tap(button, _redeem.bind(product, currency))
		_redeem_buttons[product] = button
	_all_buttons.append(button)
	return button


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


func _build_popup() -> void:
	_overlay.name = "PurchaseSuccess"
	_overlay.visible = false
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(Color("0B0E1A"), 0.7 if Palette.is_light else 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(dim)
	_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup.size = Vector2(_px(330), _px(POPUP_TALL))
	_overlay.add_child(_popup)
	# A wide soft glow in the item's colour behind everything (no rays).
	_cel_halo.name = "Halo"
	_cel_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cel_halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_place(_cel_halo, -60, -110, 450, 450, _popup)
	_cel_halo.pivot_offset = _cel_halo.size * 0.5
	# The card: a cream face, a gold edge and a fine inner gold line.
	_place(_card(_c(POPUP_TOP), _c(POPUP_BOTTOM), Color("E8B04A"), 26, 2), 0, 96, 330, POPUP_TALL - 96, _popup)
	var inner := Panel.new()
	var line := _flat_box(Color.TRANSPARENT, Color(Color("E8B04A"), 0.45), 20)
	line.set_border_width_all(maxi(roundi(_px(1)), 1))
	inner.add_theme_stylebox_override("panel", line)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(inner, 7, 103, 316, POPUP_TALL - 110, _popup)
	for corner: Vector2 in [Vector2(16, 112), Vector2(306, 112), Vector2(16, POPUP_TALL - 24), Vector2(306, POPUP_TALL - 24)]:
		var gem := Control.new()
		gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gem.draw.connect(func() -> void:
			var r := gem.size.x * 0.5
			gem.draw_colored_polygon(PackedVector2Array([Vector2(r, 0), Vector2(r * 2, r), Vector2(r, r * 2), Vector2(0, r)]), Color(Color("E8B04A"), 0.8)))
		_place(gem, corner.x - 4, corner.y - 4, 8, 8, _popup)
	# Sparkles twinkling around the medallion.
	_cel_sparkles = Sparkles.new()
	_place(_cel_sparkles, -20, -40, 370, 250, _popup)
	# The medallion: the item on a round stage in its colour, a gold ring and
	# a shine that sweeps across.
	_cel_medal = GradientCard.new()
	_cel_medal.name = "Medal"
	_cel_medal.literal = true
	_cel_medal.vertical = true
	_cel_medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_cel_medal, 87, 0, 156, 156, _popup)
	_cel_medal.pivot_offset = _cel_medal.size * 0.5
	var mask := _cel_medal.add_mask()
	_cel_shine.name = "Shine"
	_cel_shine.texture = _gradient_texture(Color(1, 1, 1, 0), Color(1, 1, 1, 0), false, Color(1, 1, 1, 0.55), 0.5)
	_cel_shine.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cel_shine.stretch_mode = TextureRect.STRETCH_SCALE
	_cel_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cel_shine.rotation = 0.42
	_place(_cel_shine, -120, -40, 70, 240, mask)
	_popup_icon.name = "PopupIcon"
	_place(_fit_art(_popup_icon), 26, 26, 104, 104, _cel_medal)
	_popup_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_popup_icon.pivot_offset = _popup_icon.size * 0.5
	_popup_plate = _royal_plate_art()
	_place(_popup_plate, 10, 56, 136, 41, _cel_medal)
	_cel_medal.move_child(mask, -1)
	# "PURCHASED!" on a satin ribbon, like a level's finish.
	_cel_ribbon = CurvedRibbon.new()
	_cel_ribbon.name = "Ribbon"
	_cel_ribbon.text = "PURCHASED!"
	_place(_cel_ribbon, -31.5, 150, 393, CurvedRibbon.HEIGHT, _popup)
	_cel_ribbon.pivot_offset = Vector2(_px(196.5), _px(40))
	# What kind of thing it is.
	_cel_chip = _chip("BOOSTER", Color.WHITE, Color.TRANSPARENT, Color.WHITE, 900, 9.5, 1.2, 10, 2, 9)
	_cel_chip.name = "Kind"
	_popup.add_child(_cel_chip)
	_cel_chip.position.y = _px(240)
	_popup_title.add_theme_font_override("font", GameTheme.font(900))
	_popup_title.add_theme_font_size_override("font_size", roundi(_px(27)))
	_popup_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup_title.colors = [Color("F2A93A"), Color("DE8630"), Color("C9631C")]
	_popup_title.position.y = _px(258)
	_popup.add_child(_popup_title)
	_text(_popup_body, 600, 12.5, POPUP_BODY)
	_popup_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_popup_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(_popup_body, 34, 298, 262, 38, _popup)
	# The receipt: what was paid, and that it is the player's.
	_cel_receipt = Panel.new()
	_cel_receipt.name = "Receipt"
	_cel_receipt.add_theme_stylebox_override("panel", _flat_box(_c(RECEIPT_FILL), _c(PILL_EDGE), 14))
	_cel_receipt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_cel_receipt, 30, 344, 270, 52, _popup)
	_at(_text(Label.new(), 800, 9, KICKER, 1.4), 14, 7, _cel_receipt).text = "PAID"
	_cel_paid_icon = _art(COIN)
	_cel_paid_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_place(_cel_paid_icon, 14, 24, 18, 18, _cel_receipt)
	_at(_text(_cel_paid, 900, 15, INK), 14, 19, _cel_receipt)
	var split := ColorRect.new()
	split.color = _c(PILL_EDGE)
	split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(split, 120, 10, 1, 32, _cel_receipt)
	var tick := Control.new()
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tick.draw.connect(_draw_tick.bind(tick))
	_place(tick, 134, 16, 20, 20, _cel_receipt)
	_at(_text(_cel_keep, 800, 12.5, INK), 162, 8, _cel_receipt)
	_at(_text(_popup_receipt, 600, 10, MUTED), 162, 27, _cel_receipt)
	_popup_button = ShopButton.new()
	_popup_button.name = "GreatButton"
	_popup_button.build(270, 52, 18, 16, ShopButton.GOLD)
	_place(_popup_button, 30, 408, 270, 52, _popup)
	_popup_button.pressed.connect(_on_popup_button)
	# Themes and chain skins: Later beside USE IT NOW.
	_cel_later = ShopButton.new()
	_cel_later.name = "LaterButton"
	_cel_later.build(92, 52, 16, 16, ShopButton.OWNED)
	_place(_cel_later, 30, 408, 92, 52, _popup)
	_cel_use = ShopButton.new()
	_cel_use.name = "UseButton"
	_cel_use.build(168, 52, 17, 16, ShopButton.GOLD)
	_cel_use.paint(ShopButton.GOLD, "USE IT NOW")
	_place(_cel_use, 132, 408, 168, 52, _popup)
	_cel_use.pressed.connect(_on_popup_button)
	_cel_later.pressed.connect(_close_popup)


## The look of each kind of purchase: tag, tag colour, medallion top and
## bottom, glow, ribbon satin.
func _kind_of(product: String) -> Dictionary:
	if ShopStore.COIN_PACKS.has(product):
		return {"tag": "COIN PACK", "chip": Color("E0912A"), "medal": [Color("FFF4D9"), Color("F3C76B")], "glow": Color("FFD27A"), "satin": CurvedRibbon.GOLD}
	if ShopStore.GEM_PACKS.has(product):
		return {"tag": "DIAMOND PACK", "chip": Color("2E7BE4"), "medal": [Color("EEF7FF"), Color("8CC4F2")], "glow": Color("8FD3FF"), "satin": ICE_SATIN}
	if CHAIN_ART.has(product):
		return {"tag": "PREMIUM CHAIN SKIN", "chip": Color("C2453A"), "medal": [Color("FFEDE8"), Color("F2A99C")], "glow": Color("FF9A8A"), "satin": ROSE_SATIN}
	if THEME_ART.has(product):
		return {"tag": "PREMIUM THEME", "chip": Color("6A44D0"), "medal": [Color("4B2B9E"), Color("1E1150")], "glow": Color("B49BFF"), "satin": CurvedRibbon.SATIN}
	match product:
		ShopStore.ROYAL_PLATE, ShopStore.ROYAL_SET, ShopStore.SOVEREIGN_CROWN:
			return {"tag": "ROYAL COLLECTION", "chip": Color("8E5BD6"), "medal": [Color("3A1C5E"), Color("150A26")], "glow": Color("C9A6F5"), "satin": CurvedRibbon.SATIN}
		ShopStore.REMOVE_ADS, ShopStore.STARTER:
			return {"tag": "AD-FREE FOREVER", "chip": Color("1E9E8A"), "medal": [Color("E6FBF5"), Color("8FDCCB")], "glow": Color("7FE3CF"), "satin": CurvedRibbon.GOLD}
	return {"tag": "BOOSTER", "chip": Color("D98A1E"), "medal": [Color("FFF6DB"), Color("F5C969")], "glow": Color("FFD27A"), "satin": CurvedRibbon.GOLD}


## The success card for [param product] (bought with [param currency]):
## the item on its medallion, PURCHASED!, its kind, its name, a line, the
## receipt and the button (USE IT NOW for themes and chain skins).
func _open_popup(icon: Texture2D, title: String, body: String, product: String = "", currency: String = ShopStore.MONEY) -> void:
	var look := _kind_of(product)
	_cel_product = product
	_popup_icon.texture = icon
	# No picture: the Royal Name Plate, which is drawn.
	_popup_plate.visible = icon == null
	var medal: Array = look["medal"]
	_cel_medal.setup(medal[0], medal[1], Color("F2C766"), _px(78), _px(3))
	_cel_halo.texture = _radial_texture(Color(look["glow"], 0.7))
	_cel_sparkles.tint = look["glow"]
	_cel_ribbon.satin = look["satin"]
	_cel_ribbon.queue_redraw()
	var chip_box := _cel_chip.get_theme_stylebox("panel") as StyleBoxFlat
	chip_box.bg_color = look["chip"]
	var chip_word := _cel_chip.get_child(0) as Label
	chip_word.text = look["tag"]
	_cel_chip.reset_size()
	_cel_chip.position.x = (_px(330) - _cel_chip.size.x) * 0.5
	_popup_title.text = title
	_popup_title.reset_size()
	_popup_title.position.x = (_px(330) - _popup_title.size.x) * 0.5
	_popup_body.text = body
	# The receipt.
	var paid_in := currency != ShopStore.MONEY
	_cel_paid_icon.visible = paid_in
	_cel_paid_icon.texture = COIN if currency == ShopStore.COINS else DIAMOND
	_cel_paid.text = _amount(ShopStore.cost_of(product, currency)) if paid_in else (_shop.price_of(product) if _shop != null and product == ShopStore.ROYAL_SET else String(ShopStore.PRODUCTS.get(product, {}).get("price", "")))
	_cel_paid.position.x = _px(36 if paid_in else 14)
	var once: bool = ShopStore.PRODUCTS.get(product, {}).get("once", false)
	_cel_keep.text = "Yours forever" if once else "Added right away"
	_popup_receipt.text = ("Paid with %s" % ("coins" if currency == ShopStore.COINS else "diamonds")) if paid_in else ("Test purchase · no charge" if ShopStore.test_purchases else "Google Play")
	var wearable := THEME_ART.has(product) or CHAIN_ART.has(product)
	_popup_button.paint(ShopButton.GOLD, "AWESOME!")
	_popup_button.visible = not wearable
	_cel_later.paint(ShopButton.OWNED, "Later")
	_cel_later.disabled = false
	_cel_later.visible = wearable
	_cel_use.visible = wearable
	_overlay.visible = true
	_cel_sparkles.play(not _reduced_motion)
	if _reduced_motion:
		return
	# The show: the glow blooms, the medallion bursts in and turns, the
	# ribbon swings up, the words rise one after another, a shine sweeps.
	for tween: Tween in _cel_tweens:
		tween.kill()
	_cel_tweens.clear()
	_overlay.modulate.a = 0.0
	_cel_halo.scale = Vector2(0.4, 0.4)
	_cel_medal.scale = Vector2(0.2, 0.2)
	_cel_medal.rotation = -0.5
	_cel_ribbon.scale = Vector2(0.6, 0.6)
	_cel_ribbon.modulate.a = 0.0
	var rising: Array[Control] = [_cel_chip, _popup_title, _popup_body, _cel_receipt, _popup_button, _cel_later, _cel_use]
	for part: Control in rising:
		part.modulate.a = 0.0
	var show := create_tween().set_parallel()
	show.tween_property(_overlay, "modulate:a", 1.0, 0.2)
	show.tween_property(_cel_halo, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	show.tween_property(_cel_medal, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.08)
	show.tween_property(_cel_medal, "rotation", 0.0, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT).set_delay(0.08)
	show.tween_property(_cel_ribbon, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.3)
	show.tween_property(_cel_ribbon, "modulate:a", 1.0, 0.2).set_delay(0.3)
	for index: int in rising.size():
		var part := rising[index]
		var rest := part.position.y
		part.position.y = rest + _px(14)
		show.tween_property(part, "modulate:a", 1.0, 0.3).set_delay(0.5 + 0.08 * index)
		show.tween_property(part, "position:y", rest, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.5 + 0.08 * index)
	_cel_tweens.append(show)
	_popup_title.play_glint(0.8, 0.75)
	# The shine crosses the medallion now and again; the glow breathes.
	var sweep := create_tween().set_loops()
	sweep.tween_interval(0.7)
	sweep.tween_property(_cel_shine, "position:x", _px(230), 0.75).from(_px(-120)).set_trans(Tween.TRANS_SINE)
	sweep.tween_interval(1.6)
	_cel_tweens.append(sweep)
	var breathe := create_tween().set_loops()
	breathe.tween_interval(0.8)
	breathe.tween_property(_cel_halo, "modulate:a", 0.6, 1.6).set_trans(Tween.TRANS_SINE)
	breathe.tween_property(_cel_halo, "modulate:a", 1.0, 1.6).set_trans(Tween.TRANS_SINE)
	_cel_tweens.append(breathe)
	FramePacer.wake(2.5)


## USE IT NOW puts the theme or chain skin on; otherwise it just closes.
func _on_popup_button() -> void:
	var product := _cel_product
	_close_popup()
	if THEME_ART.has(product) or CHAIN_ART.has(product):
		equip_requested.emit(product)
		_show_toast("%s is on" % ShopStore.PRODUCTS[product]["name"])


func _close_popup() -> void:
	_overlay.visible = false
	_cel_sparkles.play(false)
	for tween: Tween in _cel_tweens:
		tween.kill()
	_cel_tweens.clear()
	# A pack's coins or diamonds fly from the card into the top.
	if not _to_fly.is_empty():
		_fly_from(_popup_icon.get_global_rect().get_center())


## Little four-point stars that twinkle in and out around the medallion.
class Sparkles extends Control:
	var tint := Color("FFD27A")
	var _stars: Array[Vector4] = []
	var _time := 0.0

	func _init() -> void:
		name = "Sparkles"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(false)
		var dice := RandomNumberGenerator.new()
		dice.seed = 7
		for index: int in 18:
			# x, y (0..1 of the area, kept off the medallion), size, phase.
			var angle := dice.randf() * TAU
			var reach := dice.randf_range(0.62, 1.0)
			_stars.append(Vector4(0.5 + cos(angle) * 0.46 * reach, 0.42 + sin(angle) * 0.5 * reach, dice.randf_range(3.0, 7.5), dice.randf()))

	func play(on: bool) -> void:
		_time = 0.0
		visible = on
		set_process(on)
		queue_redraw()

	func _process(delta: float) -> void:
		_time += delta
		FramePacer.wake(0.2)
		queue_redraw()

	func _draw() -> void:
		for star: Vector4 in _stars:
			var beat := sin((_time * 0.9 + star.w) * TAU)
			var glow := clampf(beat, 0.0, 1.0)
			if glow <= 0.02:
				continue
			var at := Vector2(star.x * size.x, star.y * size.y)
			var r := ShopScreen._px(star.z) * (0.5 + 0.5 * glow)
			var w := r * 0.28
			var points := PackedVector2Array([at + Vector2(0, -r), at + Vector2(w, -w), at + Vector2(r, 0), at + Vector2(w, w), at + Vector2(0, r), at + Vector2(-w, w), at + Vector2(-r, 0), at + Vector2(-w, -w)])
			draw_colored_polygon(points, Color(Color.WHITE.lerp(tint, 0.35), glow))


# --- Pieces -------------------------------------------------------------------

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
	# The big animation sheets load in the background (after a level they
	# have been let go), so opening the Shop never waits for them.
	crown.load_in_background = true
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
		["Sovereign Crown", "Mythic animated avatar frame", ShopStore.PRODUCTS[ShopStore.SOVEREIGN_CROWN]["price"]],
		["Royal Name Plate", "Gold and black enamel, sapphires", ShopStore.PRODUCTS[ShopStore.ROYAL_PLATE]["price"]],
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
## reveal once, in three acts: see _open_reveal), then its name, MYTHIC
## and EQUIP NOW appear.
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
	_rv_halo.name = "RevealHalo"
	_rv_halo.texture = _radial_texture(Color(Color("F2C766"), 0.3))
	_rv_halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rv_halo.stretch_mode = TextureRect.STRETCH_SCALE
	_rv_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rv_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rv_canvas.size = Vector2(_px(DESIGN_WIDTH), _px(844))
	_reveal_layer.add_child(_rv_canvas)
	_rv_fx.name = "RevealFx"
	_rv_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rv_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rv_fx.draw.connect(_draw_reveal_fx)
	_reveal_layer.add_child(_rv_fx)
	_rv_flash.name = "RevealFlash"
	_rv_flash.color = Color("FFF6DC")
	_rv_flash.modulate.a = 0.0
	_rv_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rv_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reveal_layer.add_child(_rv_flash)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.name = "CinemaBar"
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		_reveal_layer.add_child(bar)
		_rv_bars.append(bar)
	var unlocked := _center(_text(Label.new(), 800, 13, Color("C9A35A"), 3.9), 0, DESIGN_WIDTH, 100, _rv_canvas)
	unlocked.text = "UNLOCKED"
	_rv_unlocked = unlocked
	_place(_rv_halo, -80, 60, 550, 520, _rv_canvas)
	_rv_crown = _crown().use_cinematic()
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


## The reveal in three acts:
## 1. the summoning (0-1.6 s): cinema bars close, gold sparks are drawn in
##    to a growing light while the screen trembles;
## 2. the forging (1.6 s on): a flash, and the artist's reveal plays at its
##    own speed as the frame takes shape;
## 3. the crowning (on the crown's flare): a big flash, shock rings, a burst
##    of sparks, a punch and a shake, the halo lights; then SOVEREIGN CROWN
##    and MYTHIC stamp in, the bars part and EQUIP NOW rises.
const RV_SUMMON := 1.6
const RV_FX_SECONDS := 6.4


func _open_reveal() -> void:
	_reveal_layer.visible = true
	if _rv_run != null and _rv_run.is_valid():
		_rv_run.kill()
	for bar: ColorRect in _rv_bars:
		bar.visible = not _reduced_motion
	if _reduced_motion:
		for word: Control in _rv_words + [_rv_unlocked, _rv_halo]:
			word.modulate.a = 1.0
		_rv_crown.visible = true
		return
	for word: Control in _rv_words + [_rv_unlocked, _rv_halo]:
		word.modulate.a = 0.0
	_rv_crown.visible = false
	_rv_base = _rv_canvas.position
	var flare := RV_SUMMON + float(SovereignFrame.FLARE_FRAME) / SovereignFrame.FPS
	var words := flare + 0.7
	FramePacer.wake(RV_FX_SECONDS + 1.0)
	_rv_run = create_tween().set_parallel()
	var run := _rv_run
	run.tween_method(_step_reveal_fx, 0.0, RV_FX_SECONDS, RV_FX_SECONDS)
	# Its sound: one track timed to every moment below (bars, summoning,
	# flash, crowning, the two stamps, the bars parting).
	if _feedback != null:
		_feedback.play_crown_reveal()
	# Act 1: the bars close.
	var tall := _px(84)
	for index: int in _rv_bars.size():
		var top := index == 0
		var edge := "offset_bottom" if top else "offset_top"
		_rv_bars[index].set(edge, 0.0)
		run.tween_property(_rv_bars[index], edge, tall if top else -tall, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		run.tween_property(_rv_bars[index], edge, 0.0, 0.9).set_delay(words + 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	run.tween_property(_rv_unlocked, "modulate:a", 1.0, 0.8).set_delay(0.3)
	# Act 2: a flash, and the crown starts to form.
	run.tween_callback(func() -> void:
		_rv_crown.visible = true
		_rv_crown.play_reveal()).set_delay(RV_SUMMON)
	run.tween_property(_rv_flash, "modulate:a", 0.55, 0.06).set_delay(RV_SUMMON - 0.04)
	run.tween_property(_rv_flash, "modulate:a", 0.0, 0.45).set_delay(RV_SUMMON + 0.02)
	# Act 3: the crowning.
	run.tween_property(_rv_flash, "modulate:a", 0.9, 0.05).set_delay(flare - 0.03)
	run.tween_property(_rv_flash, "modulate:a", 0.0, 0.7).set_delay(flare + 0.03).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	run.tween_callback(func() -> void:
		if _feedback != null:
			_feedback.vibrate(60)).set_delay(flare)
	_rv_crown.pivot_offset = _rv_crown.size * 0.5
	_rv_crown.scale = Vector2.ONE
	run.tween_property(_rv_crown, "scale", Vector2.ONE * 1.12, 0.08).set_delay(flare)
	run.tween_property(_rv_crown, "scale", Vector2.ONE, 0.55).set_delay(flare + 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	run.tween_property(_rv_halo, "modulate:a", 1.0, 0.5).set_delay(flare)
	# The words: the title and MYTHIC stamp in, then the rest rise.
	for index: int in _rv_words.size():
		var word := _rv_words[index]
		var at := words + 0.22 * index
		if index < 2:
			word.pivot_offset = word.size * 0.5
			word.scale = Vector2.ONE * 1.7
			run.tween_property(word, "modulate:a", 1.0, 0.18).set_delay(at)
			run.tween_property(word, "scale", Vector2.ONE, 0.32).set_delay(at).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			var end_y := word.position.y
			word.position.y = end_y + _px(18)
			run.tween_property(word, "modulate:a", 1.0, 0.5).set_delay(at + 0.2).set_trans(Tween.TRANS_SINE)
			run.tween_property(word, "position:y", end_y, 0.6).set_delay(at + 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func is_reveal_playing() -> bool:
	return _rv_run != null and _rv_run.is_running()


## One step of the reveal's effects at [param t] seconds: the tremble, and
## a redraw of the sparks and rings.
func _step_reveal_fx(t: float) -> void:
	_rv_t = t
	var flare := RV_SUMMON + float(SovereignFrame.FLARE_FRAME) / SovereignFrame.FPS
	var amp := 0.0
	if t < RV_SUMMON:
		amp = _px(2.5) * pow(t / RV_SUMMON, 2.0)
	elif t >= flare and t < flare + 0.4:
		amp = _px(9) * (1.0 - (t - flare) / 0.4)
	_rv_canvas.position = _rv_base + Vector2(sin(t * 91.0), cos(t * 73.0)) * amp
	if t >= RV_FX_SECONDS - 0.01:
		_rv_canvas.position = _rv_base
		_rv_t = -1.0
	_rv_fx.queue_redraw()


func _draw_reveal_fx() -> void:
	if _rv_t < 0.0 or not _rv_crown.is_inside_tree():
		return
	var t := _rv_t
	var origin := _rv_fx.get_global_rect().position
	var c := _rv_crown.get_global_rect().get_center() - origin
	var r := _rv_crown.get_global_rect().size.x * 0.5
	var gold := Color("F6CF6A")
	var soft := VaultChest.soft_texture()
	var noise := RandomNumberGenerator.new()
	# Act 1: sparks drawn in to a growing light.
	if t < RV_SUMMON + 0.3:
		noise.seed = 7
		for i: int in 56:
			var angle := TAU * i / 56.0 + noise.randf_range(-0.05, 0.05)
			var from := r * noise.randf_range(1.5, 2.6)
			var delay := noise.randf_range(0.0, 0.7)
			var u := clampf((t - delay) / (RV_SUMMON - delay), 0.0, 1.0)
			if u <= 0.0 or u >= 1.0:
				continue
			var e := u * u * u
			var dir := Vector2.from_angle(angle)
			var head := lerpf(from, r * 0.04, e)
			var tail := lerpf(from, r * 0.04, maxf(e - 0.035 - 0.05 * u, 0.0))
			var alpha := sin(u * PI) * 0.9 + 0.1
			_rv_fx.draw_line(c + dir * tail, c + dir * head, Color(gold, alpha * 0.85), maxf(_px(1.6), 1.5), true)
			_rv_fx.draw_circle(c + dir * head, _px(1.8), Color(1, 0.97, 0.85, alpha))
		var grow := clampf(t / RV_SUMMON, 0.0, 1.0)
		var fade := 1.0 - clampf((t - RV_SUMMON) / 0.3, 0.0, 1.0)
		var glow := r * (0.12 + 0.6 * grow * grow)
		_rv_fx.draw_texture_rect(soft, Rect2(c - Vector2.ONE * glow, Vector2.ONE * glow * 2.0), false, Color(Color("FFE3A0"), (0.3 + 0.6 * grow) * fade))
		_rv_fx.draw_circle(c, r * 0.05 * (0.4 + grow), Color(1, 1, 0.95, 0.9 * fade))
	# Act 2's ring, as the crown starts.
	_shock_ring(c, r, t - RV_SUMMON, 0.6, 0.15, 1.4, _px(5))
	# Act 3: the crowning, two rings and a burst of sparks.
	var flare := RV_SUMMON + float(SovereignFrame.FLARE_FRAME) / SovereignFrame.FPS
	_shock_ring(c, r, t - flare, 0.9, 0.35, 2.6, _px(10))
	_shock_ring(c, r, t - flare - 0.14, 1.0, 0.3, 2.1, _px(4))
	var s := t - flare
	if s >= 0.0 and s < 1.4:
		noise.seed = 11
		var u := s / 1.4
		for i: int in 72:
			var angle := TAU * i / 72.0 + noise.randf_range(-0.04, 0.04)
			var reach := r * noise.randf_range(1.2, 2.5)
			var dir := Vector2.from_angle(angle)
			var out := reach * (1.0 - pow(1.0 - u, 3.0))
			var drop := Vector2(0, r * 0.35 * u * u)
			var head := c + dir * (r * 0.35 + out) + drop
			var tail := c + dir * (r * 0.35 + out * 0.9) + drop * 0.9
			var alpha := pow(1.0 - u, 1.4)
			var tint := Color(1, 0.97, 0.88) if i % 3 == 0 else gold
			_rv_fx.draw_line(tail, head, Color(tint, alpha), maxf(_px(2.0), 2.0), true)
			_rv_fx.draw_circle(head, _px(1.6), Color(tint, alpha))


## A ring of light from the crown's centre, [param age] seconds old, that
## grows from [param from] to [param to] crown radii in [param seconds].
func _shock_ring(c: Vector2, r: float, age: float, seconds: float, from: float, to: float, width: float) -> void:
	if age < 0.0 or age >= seconds:
		return
	var u := age / seconds
	var radius := r * lerpf(from, to, 1.0 - pow(1.0 - u, 3.0))
	_rv_fx.draw_arc(c, radius, 0.0, TAU, 96, Color(Color("FFE6A6"), 0.85 * (1.0 - u)), maxf(width * (1.0 - u), 1.0), true)


func _close_reveal() -> void:
	_reveal_layer.visible = false
	if _rv_run != null and _rv_run.is_valid():
		_rv_run.kill()
		# Left early: its sound goes softly with it.
		if _feedback != null:
			_feedback.fade_tier()
	_rv_t = -1.0
	_rv_canvas.position = _rv_base if _rv_base != Vector2.ZERO else _rv_canvas.position


## The Shop's price button: a flat gradient face (gold, teal, ice or the
## diamonds' blue), or a flat white "Owned" / "Full" / countdown face. With
## [member icon_texture] (a coin, a diamond) the picture sits before the words.
class ShopButton extends Button:
	const GOLD := 0
	const TEAL := 1
	const ICE := 2
	const OWNED := 3
	const GEM := 4
	## Face top, face bottom, text.
	const COLORS := {
		GOLD: [Color("FFE29A"), Color("E8B04A"), Color("2B1D08")],
		TEAL: [Color("3BD9BD"), Color("1E9E8A"), Color("FFFFFF")],
		ICE: [Color("9FDBFF"), Color("3B8FD9"), Color("FFFFFF")],
		GEM: [Color("79C6FF"), Color("2E7BE4"), Color("FFFFFF")],
	}

	var label := Label.new()
	var icon_texture: Texture2D
	var _icon := TextureRect.new()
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
		_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon.visible = false
		_face.add_child(_icon)
		button_down.connect(func() -> void: _face.position.y = ShopScreen._px(2))
		button_up.connect(func() -> void: _face.position.y = 0.0)
		paint(style, "")

	func paint(style: int, text: String) -> void:
		label.text = text
		disabled = style == OWNED
		_place_icon(style != OWNED and icon_texture != null)
		if style == OWNED:
			_face.setup(ShopScreen._c(ShopScreen.CONTROL_TOP), ShopScreen._c(ShopScreen.CONTROL_TOP), ShopScreen._c([Color("D6CFBF"), Color("343D58")]), ShopScreen._px(_corner), 2.0)
			label.add_theme_color_override("font_color", ShopScreen._c(ShopScreen.MUTED))
			return
		var colors: Array = COLORS[style]
		_face.setup(colors[0], colors[1], Color.TRANSPARENT, ShopScreen._px(_corner), 0.0)
		label.add_theme_color_override("font_color", colors[2])

	## The icon and the words centred together, or just the words.
	func _place_icon(shown: bool) -> void:
		_icon.visible = shown
		if not shown:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.position.x = 0.0
			label.size.x = _face.size.x
			return
		_icon.texture = icon_texture
		# The glass diamond is lost on the blue face: lift it.
		_icon.modulate = Color(1.7, 1.7, 1.8) if base_style == GEM else Color.WHITE
		var font := label.get_theme_font("font")
		var font_size := label.get_theme_font_size("font_size")
		var words := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var side := roundf(_face.size.y * 0.52)
		var gap := ShopScreen._px(6)
		var left := (_face.size.x - side - gap - words) * 0.5
		_icon.position = Vector2(left, (_face.size.y - side) * 0.5)
		_icon.size = Vector2(side, side)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.position.x = left + side + gap
		label.size.x = words + ShopScreen._px(4)
