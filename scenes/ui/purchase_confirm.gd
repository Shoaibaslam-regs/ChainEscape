class_name PurchaseConfirm
extends Control
## Asked before every purchase, in the Shop and in the theme preview: the
## product's art over a gold halo, its name, what it gives, the price in gold,
## and Cancel beside a gold BUY. Nothing is bought here: [signal confirmed]
## tells the screen that asked.

signal confirmed(product: String)

const WIDE := 330.0
const TALL := 360.0

## The card opens at once, without growing in.
var calm := false
var _product := ""
var _card := Control.new()
var _icon := TextureRect.new()
## The Sovereign Crown, alive, in the art's place.
var _crown := SovereignFrame.new()
## The Royal Name Plate, when it is all the Royal Set has left to sell.
var _plate := NamePlate.new()
var _name: Label
var _what: Label
var _price := MetalLabel.new()
var _note: Label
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
	DesignKit.place(DesignKit.picture(ShopScreen._radial_texture(Color(Color("FFD27A"), 0.55))), 75, -80, 180, 180, _card)
	_icon = DesignKit.picture(null)
	_icon.name = "ConfirmIcon"
	DesignKit.place(_icon, 108, -50, 114, 110, _card)
	_crown.shows_avatar = false
	DesignKit.place(_crown, 100, -62, 130, 130, _card)
	_plate.plate_id = ShopStore.ROYAL_PLATE
	DesignKit.place(_plate, 80, 10, 170, 51.3, _card)
	DesignKit.line(DesignKit.text("CONFIRM PURCHASE", 800, 11, ShopScreen.KICKER, 1.4), 0, 74, WIDE, 16, _card, HORIZONTAL_ALIGNMENT_CENTER)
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
	_note = DesignKit.text("", 600, 11, ShopScreen.MUTED)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	DesignKit.place(_note, 20, 218, 290, 36, _card)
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
		close()
		if not product.is_empty():
			confirmed.emit(product))
	resized.connect(_fit)
	_fit()


## Asks about [param product]; [param what]: what it gives, in a line.
func ask(product: String, price: String, what: String) -> void:
	_product = product
	var info: Dictionary = ShopStore.PRODUCTS[product]
	var crowned := product == ShopStore.SOVEREIGN_CROWN or product == ShopStore.ROYAL_SET
	_icon.texture = ShopScreen.art_of(product)
	_icon.visible = not crowned
	var just_plate := product == ShopStore.ROYAL_SET and ShopStore.current != null and ShopStore.current.only_plate_left()
	_crown.visible = crowned and not just_plate
	_plate.visible = just_plate
	_name.text = "Royal Name Plate" if just_plate else String(info["name"])
	_what.text = what
	_price.text = price
	_price.reset_size()
	_price.position.x = (_card.size.x - _price.size.x) * 0.5
	_note.text = ("One-time purchase · yours forever" if info.get("once", false) else "Added right away") + ("\nTest purchase · no charge" if ShopStore.test_purchases else "")
	_buy.paint(ShopScreen.ShopButton.GOLD, "BUY  %s" % price)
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
