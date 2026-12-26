class_name VaultClearedPanel
extends Control
## "Vault cleared": the card after a Vault's level is cleared for the first
## time, in place of Level Finish. The Vault's treasure chest stands on the
## card's top edge (about the size of Level Finish's stars) in a soft golden
## halo: it drops in, lands with a glow and a little confetti, then floats
## gently with a few twinkles. Under it the level and the Vault's number,
## "VAULT CLEARED!" on a gold satin ribbon, "You won a treasure chest!", the
## level's stars, time, chains and points, OPEN THE CHEST and Home.
## Same cut-corner card as Level Finish (CutCard), in the arrow theme's
## colours. Built afresh each time it opens.

signal open_chest_requested
signal home_requested

const CARD_WIDTH := 345.0
const INNER_WIDTH := 297.0
## Design px: the chest's size (the closed chest's proportions) and how far
## its foot sits below the card's top edge.
const CHEST_SIZE := Vector2(150, 118.5)
const CHEST_SINK := 34.0
## Room the card keeps under its top edge for the chest's lower part.
const CHEST_ROOM := 22.0
## The drawing area round the chest (for its halo), as a multiple of its width.
const STAGE_SCALE := 2.2
## Moments (seconds): the chest drops in, lands; the words fade in.
const DROP_FROM := 0.1
const LAND_AT := 0.6
const WORDS_AT := 0.45
## The chest floats and twinkles this long, then rests.
const GLOW_SECONDS := 6.0
const TWINKLES := 6
const STAR := preload("res://assets/icons/star_full.svg")
const TIME_ICON := preload("res://assets/icons/clock.svg")
const CHAINS_ICON := preload("res://assets/icons/chain_link.svg")
const POINTS_ICON := preload("res://assets/icons/trophy_cup.svg")
const HOME_ICON := preload("res://assets/icons/home_solid.svg")
const GEM := Color("F2B23A")

var arrow_theme: Dictionary = {}
var reduced_motion: bool = false

var _dim := ColorRect.new()
var _fx := CelebrationFx.new()
var _stage: Control
var _card: PanelContainer
var _column: VBoxContainer
var _look: Dictionary
var _chest: Control
var _caption: Label
var _words: Array[Array] = []
var _open_button: Button
var _home_button: Button
var _time := 0.0
var _tweens: Array[Tween] = []


func _ready() -> void:
	hide()
	set_process(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)
	resized.connect(_layout)


## [param vault]: the Vault's number.
## Coins this clear earned (set before opening; 0 hides them).
var coins: int = 0


func open(level_number: int, vault: int, stars: int, seconds: float, chains_broken: int, points: int) -> void:
	_stop()
	if _stage != null:
		_stage.hide()
		_stage.queue_free()
	_words.clear()
	_look = CompletePanel._look_for(arrow_theme)
	_dim.color = _look["dim"]
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_stage)
	move_child(_fx, -1)
	_card = CardLook.cut_card(CutCard.new().setup(_look["card"], _look["line"], GEM), CARD_WIDTH, INNER_WIDTH, 22.0, 11.0)
	_stage.add_child(_card)
	_column = _card.find_child("Column", true, false) as VBoxContainer
	TierMoveShow._make_textures()
	_chest = Control.new()
	_chest.name = "VaultChestArt"
	_chest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chest.draw.connect(_draw_chest)
	_stage.add_child(_chest)

	CardLook.add_row(_column, Control.new(), CHEST_ROOM)
	var kicker := CardLook.line("LEVEL %s  ·  VAULT %d" % [SkinUnlockPanel._thousands(level_number), vault], 13, 700, _look["level"])
	kicker.add_theme_font_override("font", CardLook.font(700, roundi(CardLook.px(13)), roundi(CardLook.px(1.8))))
	kicker.custom_minimum_size.y = CardLook.px(20.0)
	_add(kicker, 0.0, 0.0)
	var ribbon := CurvedRibbon.new()
	ribbon.satin = CurvedRibbon.GOLD
	ribbon.text = "VAULT CLEARED!"
	_add(ribbon, 0.05, 0.0)
	_caption = CardLook.line("You won a treasure chest!", 13, 600, _look["caption"])
	_add(_caption, 0.12, 0.0)
	_add(_results(stars, seconds, chains_broken, points), 0.18, 14.0)
	_open_button = CardLook.gold_button("OPEN THE CHEST", "Then on to Level %s" % SkinUnlockPanel._thousands(level_number + 1))
	_open_button.name = "OpenChest"
	_open_button.pressed.connect(open_chest_requested.emit)
	_add(_open_button, 0.26, 16.0)
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Just the icon and the word, no box behind them (as on Level Finish).
	var plain := _look.duplicate()
	plain.merge({"soft": Color.TRANSPARENT, "soft_edge": Color.TRANSPARENT}, true)
	_home_button = CardLook.soft_button("Home", HOME_ICON, _look["text"], plain)
	_home_button.pressed.connect(home_requested.emit)
	# As wide as its icon and word, so they sit in the middle of the card.
	var words := _home_button.get_child(1) as Control
	var fit := func() -> void: _home_button.custom_minimum_size.x = words.get_combined_minimum_size().x + CardLook.px(40.0)
	words.minimum_size_changed.connect(fit)
	fit.call()
	bottom.add_child(_home_button)
	_add(bottom, 0.32, 6.0)
	_card.minimum_size_changed.connect(_layout)
	_play()


func close() -> void:
	_stop()
	hide()


func get_open_button() -> Button:
	return _open_button


func get_home_button() -> Button:
	return _home_button


func get_caption_text() -> String:
	return _caption.text if _caption != null else ""


func get_card() -> Control:
	return _card


func _add(node: Control, delay: float, gap: float) -> void:
	_words.append([node, delay])
	CardLook.add_row(_column, node, gap)


## The level's stars, time, chains broken and points, a rule between them.
func _results(stars: int, seconds: float, chains_broken: int, points: int) -> Control:
	var items: Array[Array] = [[null, stars, Color.WHITE]]
	if seconds >= 0.0:
		items.append([TIME_ICON, CompletePanel.format_time(seconds), Color.WHITE])
	if chains_broken > 0:
		items.append([CHAINS_ICON, SkinUnlockPanel._thousands(chains_broken), _look["steel"]])
	if points > 0:
		items.append([POINTS_ICON, "+%d" % points, Color.WHITE])
	if coins > 0:
		items.append([CompletePanel.COIN_ICON, "+%d" % coins, Color.WHITE])
	var tray := CardLook.box([_look["tray"]], _look["tray_edge"], 16.0, Vector4(6, 10, 6, 10))
	tray.name = "Results"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	tray.get_node("Body").add_child(row)
	for item: Array in items:
		if row.get_child_count() > 0:
			var divider := ColorRect.new()
			divider.color = _look["tray_edge"]
			divider.custom_minimum_size = Vector2(CardLook.px(1.0), CardLook.px(22.0))
			divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(divider)
		var cell := HBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_theme_constant_override("separation", roundi(CardLook.px(5.0)))
		row.add_child(cell)
		if item[0] == null:
			cell.add_theme_constant_override("separation", roundi(CardLook.px(1.0)))
			for index: int in 3:
				var star := CardLook.image(STAR, 19.0 if index == 1 else 16.0)
				star.modulate = Color.WHITE if index < int(item[1]) else Color(0.5, 0.5, 0.5, 0.35)
				cell.add_child(star)
			continue
		var icon := CardLook.image(item[0], 20.0)
		icon.modulate = item[2]
		cell.add_child(icon)
		cell.add_child(CardLook.text(item[1], 15, 700, _look["value"]))
	return tray


func _layout() -> void:
	if _card == null or size.x <= 0.0:
		return
	CardLook.place(_card, size, CHEST_SIZE.y - CHEST_SINK + 10.0)
	var fit := _card.scale.x
	var side := CardLook.px(CHEST_SIZE.x * STAGE_SCALE) * fit
	_chest.size = Vector2.ONE * side
	var foot := _card.position + Vector2(_card.size.x * 0.5 * fit, CardLook.px(CHEST_SINK) * fit)
	_chest.position = foot - Vector2(side * 0.5, side * 0.5 + CardLook.px(CHEST_SIZE.y * 0.5) * fit)
	_stage.pivot_offset = size * 0.5


static func _out_back(x: float) -> float:
	x = clampf(x, 0.0, 1.0) - 1.0
	return 1.0 + 2.2 * x * x * x + 1.2 * x * x


func _soft(at: Vector2, radius: float, color: Color) -> void:
	if color.a > 0.003:
		_chest.draw_texture_rect(TierMoveShow._soft, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)


func _draw_chest() -> void:
	var w := _chest.size.x / STAGE_SCALE
	var h := w * CHEST_SIZE.y / CHEST_SIZE.x
	var c := _chest.size * 0.5
	var t := _time if not reduced_motion else LAND_AT + 1.0
	var drop := _out_back((t - DROP_FROM) / (LAND_AT - DROP_FROM))
	var landed := clampf((t - LAND_AT) / 0.4, 0.0, 1.0)
	var flash := exp(-pow((t - LAND_AT) * 6.0, 2.0)) if not reduced_motion else 0.0
	var bob := sin((t - LAND_AT) * 1.6) * h * 0.03 * landed if not reduced_motion else 0.0
	var fade := clampf((t - DROP_FROM) / 0.2, 0.0, 1.0)
	# A soft round halo behind it, warmer once it has landed.
	_soft(c, w * 0.95, Color(Color("FFC45A"), ((0.2 if Palette.is_light else 0.28) + 0.2 * landed + 0.3 * flash) * fade))
	_soft(c + Vector2(0, h * 0.05), w * 0.55, Color(Color("FFE7A6"), (0.25 * landed + 0.35 * flash) * fade))
	# Its shadow on the card's edge.
	_soft(c + Vector2(0, h * 0.5), w * 0.4 * (0.6 + 0.4 * drop), Color(0, 0, 0, 0.22 * drop))
	var lift := (1.0 - drop) * -h + bob
	var box := Rect2(c + Vector2(-w * 0.5, -h * 0.5 + lift), Vector2(w, h))
	var paint := VaultChest.fit_transform(VaultChest.CLOSED_BOX, box.size)
	paint.origin += box.position
	var state := {"aura": 0.5 + 0.5 * landed, "glints": landed, "gem_glow": landed, "time": t}
	if fade < 1.0:
		state["tint"] = Color(1, 1, 1, fade)
	VaultChest.paint(_chest, state, paint)
	_chest.draw_set_transform_matrix(Transform2D.IDENTITY)
	# A few twinkles around it.
	var unit := w / CardLook.px(CHEST_SIZE.x)
	for index: int in TWINKLES:
		var a := TAU * index / TWINKLES + 0.4
		var spot := c + Vector2(cos(a) * w * 0.62, sin(a) * h * 0.62)
		var twinkle := pow(0.5 + 0.5 * sin(t * 2.2 + index * 1.7), 3.0) * landed
		var side := (4.0 + 1.5 * (index % 2)) * unit
		_chest.draw_texture_rect(TierMoveShow._spark, Rect2(spot - Vector2.ONE * side, Vector2.ONE * side * 2.0), false, Color(Color("FFE7A0"), twinkle))


# --- Motion ------------------------------------------------------------------------

func _play() -> void:
	show()
	_time = 0.0
	_layout()
	if reduced_motion:
		modulate.a = 1.0
		_chest.queue_redraw()
		return
	FramePacer.wake(GLOW_SECONDS)
	modulate.a = 0.0
	_stage.scale = Vector2.ONE * 0.9
	var tween := _new_tween().set_parallel()
	tween.tween_property(self, "modulate:a", 1.0, 0.2)
	tween.tween_property(_stage, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for entry: Array in _words:
		var node: Control = entry[0]
		node.modulate.a = 0.0
		tween.tween_property(node, "modulate:a", 1.0, 0.3).set_delay(WORDS_AT + float(entry[1]))
	tween.tween_callback(_burst).set_delay(LAND_AT)
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	_chest.queue_redraw()
	if _time > GLOW_SECONDS:
		set_process(false)


func _burst() -> void:
	_fx.confetti_colors = [Color("FFD36A"), Color("F2B23A"), Color("FFF1C8"), Color("B58CFF")]
	_fx.burst(_chest.position + _chest.size * 0.5, 18, 600.0)


func _new_tween() -> Tween:
	var tween := create_tween()
	_tweens.append(tween)
	return tween


func _stop() -> void:
	set_process(false)
	for tween: Tween in _tweens:
		if tween.is_valid():
			tween.kill()
	_tweens.clear()
	_fx.clear()
