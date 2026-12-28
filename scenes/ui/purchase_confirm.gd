class_name PurchaseConfirm
extends Control
## Asked before every purchase, in the Shop and in the theme preview: the
## product's art (flat, no halo), its name, what it gives, the price in gold,
## and Cancel beside a gold BUY. Nothing is bought here: [signal confirmed]
## tells the screen that asked.

signal confirmed(product: String)
## Short of coins or diamonds: GET COINS / GET DIAMONDS was tapped.
signal top_up(currency: String)

const WIDE := 330.0
const TALL := 360.0

## The card opens at once, without growing in.
var calm := false
var _product := ""
var _card := Control.new()
var _icon: TextureRect
## The Sovereign Crown, alive, in the art's place.
var _crown := SovereignFrame.new()
## The Royal Name Plate, when it is all the Royal Set has left to sell.
var _plate := NamePlate.new()
var _name: Label
var _what: Label
var _price := MetalLabel.new()
## A coin or a diamond before the price, when paid with them.
var _price_icon := TextureRect.new()
var _note: Label
var _kicker: Label
## Short of coins or diamonds (see [method ask_short]): which, else "".
var _short := ""
## How many of them the player has, as a bar, with its words under it.
var _bar := Panel.new()
var _bar_fill := Panel.new()
var _bar_text: Label
var _cancel := ShopScreen.ShopButton.new()
var _buy := ShopScreen.ShopButton.new()


func _ready() -> void:
	name = "PurchaseConfirm"
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(Color("0B0E1A"), 0.6 if Palette.is_light else 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.size = Vector2(DesignKit.px(WIDE), DesignKit.px(TALL))
	add_child(_card)
	var back := GradientCard.new()
	back.literal = true
	back.vertical = true
	back.setup(DesignKit.pick(ShopScreen.POPUP_TOP), DesignKit.pick(ShopScreen.POPUP_BOTTOM), Color("E8B04A"), DesignKit.px(28), DesignKit.px(2))
	DesignKit.place(back, 0, 0, WIDE, TALL, _card)
	_icon = DesignKit.picture(null)
	_icon.name = "ConfirmIcon"
	DesignKit.place(_icon, 108, -50, 114, 110, _card)
	_crown.shows_avatar = false
	_crown.load_in_background = true
	DesignKit.place(_crown, 100, -62, 130, 130, _card)
	_plate.plate_id = ShopStore.ROYAL_PLATE
	DesignKit.place(_plate, 80, 10, 170, 51.3, _card)
	_kicker = DesignKit.line(DesignKit.text("CONFIRM PURCHASE", 800, 11, ShopScreen.KICKER, 1.4), 0, 74, WIDE, 16, _card, HORIZONTAL_ALIGNMENT_CENTER)
	_kicker.name = "ConfirmKicker"
	_name = DesignKit.line(DesignKit.text("", 900, 22, ShopScreen.INK), 10, 94, WIDE - 20, 32, _card, HORIZONTAL_ALIGNMENT_CENTER)
	_name.name = "ConfirmName"
	_what = DesignKit.text("", 600, 13, ShopScreen.POPUP_BODY)
	_what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	DesignKit.place(_what, 30, 128, 270, 40, _card)
	_price.name = "ConfirmPrice"
	_price.add_theme_font_override("font", GameTheme.font(900))
	_price.add_theme_font_size_override("font_size", roundi(DesignKit.px(32)))
	_price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_price.colors = [Color("F2A93A"), Color("DE8630"), Color("C9631C")]
	_price.position.y = DesignKit.px(162)
	_card.add_child(_price)
	_price_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_price_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_price_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_price_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_price_icon.size = Vector2(DesignKit.px(34), DesignKit.px(34))
	_card.add_child(_price_icon)
	_note = DesignKit.text("", 600, 11, ShopScreen.MUTED)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	DesignKit.place(_note, 20, 218, 290, 36, _card)
	_bar.name = "ShortBar"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_stylebox_override("panel", DesignKit.box(DesignKit.GREY, Color.TRANSPARENT, 6))
	DesignKit.place(_bar, 50, 194, 230, 12, _card)
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(_bar_fill)
	_bar_text = DesignKit.line(DesignKit.text("", 700, 12, ShopScreen.MUTED), 0, 212, WIDE, 18, _card, HORIZONTAL_ALIGNMENT_CENTER)
	_bar_text.name = "ShortBarText"
	_bar.visible = false
	_bar_text.visible = false
	_cancel.name = "ConfirmCancel"
	_cancel.build(120, 52, 16, 16, ShopScreen.ShopButton.OWNED)
	DesignKit.place(_cancel, 22, 284, 120, 52, _card)
	_cancel.paint(ShopScreen.ShopButton.OWNED, "Cancel")
	_cancel.disabled = false
	_cancel.pressed.connect(close)
	_buy.name = "ConfirmBuy"
	_buy.build(166, 52, 17, 16, ShopScreen.ShopButton.GOLD)
	DesignKit.place(_buy, 152, 284, 166, 52, _card)
	_buy.pressed.connect(func() -> void:
		var product := _product
		var short := _short
		close()
		if not short.is_empty():
			top_up.emit(short)
		elif not product.is_empty():
			confirmed.emit(product))
	resized.connect(_fit)
	_fit()


## Asks about [param product]; [param what]: what it gives, in a line.
## Paid with coins or diamonds ([param currency]), [param price] is their
## number and [param have] how many the player holds.
func ask(product: String, price: String, what: String, currency: String = ShopStore.MONEY, have: int = 0) -> void:
	_product = product
	_short = ""
	_kicker.text = "CONFIRM PURCHASE"
	_bar.visible = false
	_bar_text.visible = false
	_price.visible = true
	_note.position.y = DesignKit.px(218)
	_cancel.paint(ShopScreen.ShopButton.OWNED, "Cancel")
	_cancel.disabled = false
	var info: Dictionary = ShopStore.PRODUCTS[product]
	var crowned := product == ShopStore.SOVEREIGN_CROWN or product == ShopStore.ROYAL_SET
	_icon.texture = ShopScreen.art_of(product)
	_icon.visible = not crowned
	var just_plate := product == ShopStore.ROYAL_PLATE or (product == ShopStore.ROYAL_SET and ShopStore.current != null and ShopStore.current.only_plate_left())
	_crown.visible = crowned and not just_plate
	_plate.visible = just_plate
	_name.text = "Royal Name Plate" if just_plate else String(info["name"])
	_what.text = what
	_price.text = price
	_price.reset_size()
	var paid_in := currency != ShopStore.MONEY
	_price_icon.visible = paid_in
	var side := DesignKit.px(34) if paid_in else 0.0
	var gap := DesignKit.px(8) if paid_in else 0.0
	var left := (_card.size.x - side - gap - _price.size.x) * 0.5
	_price_icon.texture = ShopScreen.COIN if currency == ShopStore.COINS else ShopScreen.DIAMOND
	_price_icon.position = Vector2(left, _price.position.y + (_price.size.y - side) * 0.5)
	_price.position.x = left + side + gap
	var kept := "One-time purchase · yours forever" if info.get("once", false) else "Added right away"
	if paid_in:
		_note.text = "%s\nYou have %s %s" % [kept, ShopScreen._amount(have), "coins" if currency == ShopStore.COINS else "diamonds"]
		_buy.paint(ShopScreen.ShopButton.GOLD, "BUY")
	else:
		_note.text = kept + ("\nTest purchase · no charge" if ShopStore.test_purchases else "")
		_buy.paint(ShopScreen.ShopButton.GOLD, "BUY  %s" % price)
	_open()


## Not enough coins or diamonds ([param currency]) for [param product]: how
## many more, a bar of what the player has, Later and GET COINS / DIAMONDS
## ([signal top_up]).
func ask_short(product: String, currency: String, have: int, cost: int) -> void:
	_product = ""
	_short = currency
	var gems := currency == ShopStore.DIAMONDS
	var word := "diamonds" if gems else "coins"
	_icon.texture = ShopScreen.DIAMOND if gems else ShopScreen.COIN
	_icon.visible = true
	_crown.visible = false
	_plate.visible = false
	_kicker.text = "NOT ENOUGH " + word.to_upper()
	_name.text = "You need %s more" % ShopScreen._amount(cost - have)
	_what.text = "%s for %s" % [word.capitalize(), String(ShopStore.PRODUCTS[product]["name"])]
	_price.visible = false
	_price_icon.visible = false
	_bar.visible = true
	_bar_text.visible = true
	var part := clampf(float(have) / maxf(float(cost), 1.0), 0.0, 1.0)
	var fill := Color("6FC3F2") if gems else Color("F2B23E")
	_bar_fill.add_theme_stylebox_override("panel", DesignKit.box(fill, Color.TRANSPARENT, 6))
	_bar_fill.visible = part > 0.0
	DesignKit.place(_bar_fill, 0, 0, maxf(230.0 * part, 12.0), 12)
	_bar_text.text = "You have %s of %s %s" % [ShopScreen._amount(have), ShopScreen._amount(cost), word]
	_note.text = "Get more %s in the Buy tab" % word
	_note.position.y = DesignKit.px(244)
	_cancel.paint(ShopScreen.ShopButton.OWNED, "Later")
	_cancel.disabled = false
	_buy.paint(ShopScreen.ShopButton.GOLD, "GET " + word.to_upper())
	_open()


func is_short() -> bool:
	return visible and not _short.is_empty()


func _open() -> void:
	visible = true
	_fit()
	if calm:
		return
	modulate.a = 0.0
	var rest := _card.scale
	_card.scale = rest * 0.92
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "modulate:a", 1.0, 0.15)
	tween.tween_property(_card, "scale", rest, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func close() -> void:
	visible = false
	_product = ""
	_short = ""


func get_buy_button() -> Button:
	return _buy


func get_cancel_button() -> Button:
	return _cancel


## The product's name and price.
func get_texts() -> PackedStringArray:
	return PackedStringArray([_name.text, _price.text])


func _fit() -> void:
	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2.ONE * DesignKit.fit_of(size.x)
	_card.position = (size - _card.size) * 0.5 + Vector2(0, DesignKit.px(20))
