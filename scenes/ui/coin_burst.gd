class_name CoinBurst
extends Control
## Coins earned: they pop out of [param from], hang a breath, then fly one
## by one in a curve into a CoinCounter, spinning like real coins, while
## "+15" floats up where they were won. Each coin that lands adds its share.
## Put it over everything (full screen); it frees itself when done.
## [method as_diamonds] makes it diamonds: they sway and twinkle instead of
## flipping, with an icy "+5" and blue flashes.

signal finished

const COIN := preload("res://assets/coins/coin.png")
const DIAMOND := preload("res://assets/coins/diamond.png")
## Seconds: the pop, the wait, the flight, and the gap between coins.
const POP_TIME := 0.32
const HANG := 0.12
const FLY_TIME := 0.62
const GAP := 0.07
## A coin's size where it is won (design px).
const SIDE := 34.0

var _coins: Array[Dictionary] = []
var _counter: CoinCounter
var _from := Vector2.ZERO
var _amount := 0
var _left := 0
var _t := 0.0
var _plus: Label
var _rings: Array[Dictionary] = []
var _gem := false
## Plays a clink (a twinkle for diamonds) as each coin lands, if set.
var feedback: Feedback
var _landed := 0


func _init() -> void:
	name = "CoinBurst"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)


## Diamonds instead of coins (call before [method play]).
func as_diamonds() -> CoinBurst:
	_gem = true
	return self


## [param from]: where the coins are won (global); [param amount] coins in
## all, shown as [param count] flying coins.
func play(from: Vector2, counter: CoinCounter, amount: int, count: int = 8) -> void:
	_counter = counter
	_from = from - global_position
	_amount = amount
	count = clampi(count, 1, amount) if amount > 0 else 1
	_left = amount
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(amount) + count
	for index: int in count:
		var coin := DesignKit.picture(DIAMOND if _gem else COIN)
		coin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		coin.size = Vector2.ONE * DesignKit.px(SIDE)
		coin.pivot_offset = coin.size * 0.5
		coin.visible = false
		add_child(coin)
		var angle := TAU * index / count + dice.randf_range(-0.35, 0.35)
		var reach := DesignKit.px(dice.randf_range(34.0, 62.0))
		var share := int(amount / count) + (1 if index < amount % count else 0)
		_coins.append({"node": coin, "out": Vector2(cos(angle), sin(angle) * 0.8) * reach, "spin": dice.randf_range(2.2, 3.4), "phase": dice.randf(), "share": share, "landed": false, "bend": dice.randf_range(-1.0, 1.0)})
	var ink := Color("BFE6FF") if _gem else Color("FFD772")
	_plus = DesignKit.text("+%s" % LeaderboardSource.commas(amount), 900, 26, [ink, ink])
	_plus.add_theme_color_override("font_outline_color", Color("1F4F8A") if _gem else Color("7A4A0A"))
	_plus.add_theme_constant_override("outline_size", roundi(DesignKit.px(5)))
	_plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plus.size = Vector2(DesignKit.px(140), DesignKit.px(40))
	_plus.pivot_offset = _plus.size * 0.5
	add_child(_plus)
	FramePacer.wake(length() + 0.3)
	set_process(true)
	# The coins spill out with a soft scatter; each clinks again as it lands.
	if feedback != null:
		feedback.play(Feedback.Sound.GEM_POP if _gem else Feedback.Sound.COIN_POP)


func length() -> float:
	return POP_TIME + HANG + GAP * (_coins.size() - 1) + FLY_TIME + 0.35


func _process(delta: float) -> void:
	_t += minf(delta, 0.05)
	seek(_t)
	if _t >= length():
		set_process(false)
		finished.emit()
		queue_free()


func seek(time: float) -> void:
	var end := _counter.target() - global_position
	var end_side := _counter.coin_side()
	for index: int in _coins.size():
		var c := _coins[index]
		var coin := c["node"] as TextureRect
		var pop := TierMoveShow.out3(time / POP_TIME)
		var start := _from + (c["out"] as Vector2) * pop
		var go := clampf((time - POP_TIME - HANG - GAP * index) / FLY_TIME, 0.0, 1.0)
		coin.visible = time > 0.0 and go < 1.0
		# Up and over in a curve, faster as it nears the counter.
		var e := go * go * (3.0 - 2.0 * go)
		e = lerpf(e, go * go, 0.45)
		var bend := (start + end) * 0.5 + Vector2(DesignKit.px(60.0) * float(c["bend"]), -DesignKit.px(90.0))
		var at := start.lerp(bend, e).lerp(bend.lerp(end, e), e)
		var side := lerpf(DesignKit.px(SIDE) * (0.4 + 0.6 * pop), end_side * 0.9, e)
		# The spin: the coin turns on its upright axis, like a coin flipped.
		var turn := cos((time * float(c["spin"]) + float(c["phase"])) * TAU)
		coin.size = Vector2.ONE * side
		coin.pivot_offset = coin.size * 0.5
		coin.position = at - coin.size * 0.5
		if _gem:
			# A diamond sways and catches the light, settling as it lands.
			coin.rotation = 0.35 * turn * (1.0 - e)
			coin.scale = Vector2.ONE
			var glint := pow(maxf(sin((time * float(c["spin"]) * 1.3 + float(c["phase"])) * TAU), 0.0), 6.0)
			coin.modulate = Color(1, 1, 1).lerp(Color(1.6, 1.7, 1.8), glint * (1.0 - e * 0.5))
		else:
			coin.scale = Vector2(maxf(absf(turn), 0.12) * lerpf(1.0, 1.0 / maxf(absf(turn), 0.12), e * e), 1.0)
			coin.modulate = Color(1, 1, 1, 1).lerp(Color(1.15, 1.1, 0.95), 1.0 - absf(turn))
		if go >= 1.0 and not c["landed"]:
			c["landed"] = true
			_counter.add(int(c["share"]))
			_ring()
			if feedback != null:
				feedback.play(Feedback.Sound.GEM_LAND if _gem else Feedback.Sound.COIN_LAND, Feedback.rise(_landed, _coins.size()))
			_landed += 1
	# "+15" rises and fades where the coins were won.
	var up := TierMoveShow.out3(time / 0.5)
	_plus.position = _from - _plus.size * 0.5 + Vector2(0, -DesignKit.px(26.0) - DesignKit.px(22.0) * up)
	_plus.scale = Vector2.ONE * lerpf(0.6, 1.0, TierMoveShow.back_out(clampf(time / 0.35, 0.0, 1.0)))
	_plus.modulate.a = TierMoveShow.sm(0.0, 0.15, time) * (1.0 - TierMoveShow.sm(length() - 0.6, length() - 0.2, time))
	for ring: Dictionary in _rings:
		var age := time - float(ring["at"])
		var node := ring["node"] as Control
		node.scale = Vector2.ONE * lerpf(0.5, 1.6, TierMoveShow.out3(age / 0.4))
		node.modulate.a = 0.8 * (1.0 - clampf(age / 0.4, 0.0, 1.0))


## A soft flash on the counter's coin as a coin lands.
func _ring() -> void:
	var glow := DesignKit.picture(VaultChest.soft_texture(), Color("8FD3FF") if _gem else Color("FFD772"))
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.size = Vector2.ONE * _counter.coin_side() * 1.8
	glow.pivot_offset = glow.size * 0.5
	glow.position = _counter.target() - global_position - glow.size * 0.5
	add_child(glow)
	move_child(glow, 0)
	_rings.append({"node": glow, "at": _t})
