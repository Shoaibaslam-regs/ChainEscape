class_name CoinCounter
extends Control
## The player's coins: a gold coin over the left end of a small flat pill
## and the number. [method add] counts up with a little bump; flying coins
## (CoinBurst) land on [method target].
## Sizes are design pixels (DesignKit): place it with DesignKit.place.

const COIN := preload("res://assets/coins/coin.png")
const DIAMOND := preload("res://assets/coins/diamond.png")
const HEIGHT := 32.0
const COIN_SIDE := 34.0

var amount := 0
## The pill's height and the coin's side (design px); [method tiny] makes
## them small.
var height := HEIGHT
var coin_size := COIN_SIDE
var _font_size := 15
var _pill: Panel
var _coin: TextureRect
var _label: Label
var _shown := 0.0
var _bump := 0.0


func _init() -> void:
	name = "CoinCounter"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill = DesignKit.panel(DesignKit.box(DesignKit.TILE, DesignKit.EDGE, HEIGHT * 0.5))
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pill)
	_label = DesignKit.text("0", 900, _font_size, DesignKit.INK)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)
	_coin = DesignKit.picture(COIN)
	_coin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_coin)
	resized.connect(_layout)
	set_process(false)


func _layout() -> void:
	var w := size.x / DesignKit.K
	DesignKit.place(_pill, coin_size * 0.45, 0, w - coin_size * 0.45, height)
	DesignKit.place(_label, coin_size * 0.9, 0, w - coin_size * 0.9 - 6.0, height)
	DesignKit.place(_coin, 0, (height - coin_size) * 0.5, coin_size, coin_size)
	_coin.pivot_offset = _coin.size * 0.5


## The small size: a 22 tall pill, a 24 coin and 11 px numbers.
func tiny() -> CoinCounter:
	height = 22.0
	coin_size = 24.0
	_font_size = 11
	_label.add_theme_font_size_override("font_size", roundi(DesignKit.px(_font_size)))
	_pill.add_theme_stylebox_override("panel", DesignKit.box(DesignKit.TILE, DesignKit.EDGE, height * 0.5))
	_layout()
	return self


## Shows diamonds instead of coins.
func as_diamonds() -> CoinCounter:
	name = "DiamondCounter"
	_coin.texture = DIAMOND
	return self


## The width that fits [param value] (design px).
func fit_width(value: int) -> float:
	var font := _label.get_theme_font("font")
	var words := font.get_string_size(LeaderboardSource.commas(value), HORIZONTAL_ALIGNMENT_LEFT, -1, _label.get_theme_font_size("font_size")).x
	return coin_size * 0.9 + words / DesignKit.K + (12.0 if height < HEIGHT else 14.0)


func set_amount(value: int) -> void:
	amount = value
	_shown = value
	_label.text = LeaderboardSource.commas(value)


## Counts up to [param value] more, with a bump of the coin.
func add(value: int) -> void:
	amount += value
	_bump = 1.0
	set_process(true)
	FramePacer.wake(0.6)


## Where a flying coin lands (global).
func target() -> Vector2:
	return _coin.get_global_rect().get_center()


## The coin's size on screen, for the flying coins to end at.
func coin_side() -> float:
	return _coin.get_global_rect().size.x


func _process(delta: float) -> void:
	_shown = move_toward(_shown, amount, maxf(absf(amount - _shown) * delta * 9.0, delta * 30.0))
	_label.text = LeaderboardSource.commas(roundi(_shown))
	_bump = maxf(_bump - delta * 4.0, 0.0)
	var pop := sin(PI * (1.0 - _bump)) * _bump
	_coin.scale = Vector2.ONE * (1.0 + 0.22 * pop)
	_label.pivot_offset = _label.size * 0.5
	_label.scale = Vector2.ONE * (1.0 + 0.08 * pop)
	if _bump <= 0.0 and roundi(_shown) == amount:
		set_process(false)
