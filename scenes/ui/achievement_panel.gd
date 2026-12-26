class_name AchievementPanel
extends Control
## "Achievement unlocked": Level Finish's cut-corner card over the dimmed game,
## in the worn arrow theme's colours. The medal just earned stands big on the
## card's top edge in a soft glow of its metal; it drops in turning like a
## coin, lands with a little burst and a gleam runs over it. Its name rides a
## satin ribbon of its metal (bronze, silver or gold), then what it was for,
## its metal and any frame it gives. A second medal earned at once shows as
## "Also earned"; then the medal the player is closest to, CONTINUE and how
## many medals are earned. Shown after Level Finish, only when something
## unlocked. The card is built afresh each time it opens.

signal continue_requested

## Medals shown on one card; any more wait for the next card.
const MAX_PER_CARD := 2
const OPEN_SECONDS := 0.2
const POP_SECONDS := 0.4
## The medal drops in from DROP_AT and lands at LAND_AT.
const DROP_AT := 0.12
const LAND_AT := 0.62
const WORDS_AT := 0.5
const GLEAM_EVERY := 4.0
const SPARKLE_SECONDS := 5.0
const CARD_WIDTH := 345.0
const INNER_WIDTH := 297.0
## Design px: the medal's side and how far its middle sits above the card's
## top edge; the card leaves room for its lower half.
const MEDAL_SIDE := 172.0
const MEDAL_RISE := 22.0
const MEDAL_ROOM := 52.0
const BADGE_SHADER := preload("res://assets/shaders/tier_badge.gdshader")
const TROPHY := preload("res://assets/icons/trophy_cup.svg")
## By tier: 1 bronze, 2 silver, 3 gold.
const TIER_NAMES: Array[String] = ["", "BRONZE MEDAL", "SILVER MEDAL", "GOLD MEDAL"]
const TIER_COLORS: Array[Color] = [Color.WHITE, Color("D08A4E"), Color("A9B6CC"), Color("F2BE4E")]
const CHIP_COLORS: Array[Color] = [Color.WHITE, Color("A65A2A"), Color("66728A"), Color("A67417")]
const SATINS: Array[Dictionary] = [CurvedRibbon.SATIN, CurvedRibbon.BRONZE, CurvedRibbon.SILVER, CurvedRibbon.GOLD]
const GEMS: Array[Color] = [Color("8456DD"), Color("C0703A"), Color("8C9AB4"), Color("E0A93A")]

## The arrow theme worn (its scene colours the card).
var arrow_theme: Dictionary = {}
var reduced_motion: bool = false

@onready var _dim: ColorRect = %Dim
var _fx := CelebrationFx.new()
var _stage: Control
var _card: PanelContainer
var _column: VBoxContainer
var _look: Dictionary
var _tier := 1
var _medal: TextureRect
var _glow: Control
var _sparkles: Control
var _ribbon: CurvedRibbon
## What fades in after the medal: [node, delay].
var _words: Array[Array] = []
var _continue_button: Button
var _titles: PackedStringArray = []
var _time := 0.0
var _tweens: Array[Tween] = []


func _ready() -> void:
	hide()
	set_process(false)
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)
	resized.connect(_layout)


## [param definitions]: the medals just earned (up to MAX_PER_CARD shown).
## [param continue_caption] is the small line under CONTINUE, e.g. "Level 28".
func open(definitions: Array[Dictionary], tracker: AchievementTracker, continue_caption: String) -> void:
	_stop()
	if _stage != null:
		_stage.hide()
		_stage.queue_free()
	var shown := definitions.slice(0, MAX_PER_CARD)
	var first: Dictionary = shown[0]
	_tier = clampi(int(first["tier"]), 1, 3)
	_look = CompletePanel._look_for(arrow_theme)
	_dim.color = _look["dim"]
	_titles.clear()
	_words.clear()
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_stage)
	move_child(_fx, -1)
	_card = CardLook.cut_card(CutCard.new().setup(_look["card"], _look["line"], GEMS[_tier]), CARD_WIDTH, INNER_WIDTH, 22.0, 11.0)
	_stage.add_child(_card)
	_column = _card.find_child("Column", true, false) as VBoxContainer
	_add_medal(first)
	for definition: Dictionary in shown:
		_titles.append(String(definition["title"]).to_upper())

	CardLook.add_row(_column, Control.new(), MEDAL_ROOM)
	var kicker := CardLook.line("ACHIEVEMENT UNLOCKED" if shown.size() == 1 else "2 ACHIEVEMENTS UNLOCKED", 13, 700, _look["level"])
	kicker.add_theme_font_override("font", CardLook.font(700, roundi(CardLook.px(13)), roundi(CardLook.px(1.8))))
	kicker.custom_minimum_size.y = CardLook.px(20.0)
	_later(kicker, 0.0)
	CardLook.add_row(_column, kicker, 0.0)
	_ribbon = CurvedRibbon.new()
	_ribbon.satin = SATINS[_tier]
	_ribbon.text = _titles[0]
	_later(_ribbon, 0.05)
	CardLook.add_row(_column, _ribbon, 0.0)
	var description := CardLook.line(String(first["description"]).get_slice(". Reward", 0), 13, 600, _look["caption"])
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_later(description, 0.12)
	CardLook.add_row(_column, description, 0.0)
	var chips := _chips(first)
	_later(chips, 0.18)
	CardLook.add_row(_column, chips, 10.0)
	var prize := _prize(shown)
	_later(prize, 0.22)
	CardLook.add_row(_column, prize, 10.0)
	if shown.size() > 1:
		var also := _also_earned(shown[1])
		_later(also, 0.26)
		CardLook.add_row(_column, also, 16.0)
	var next := _next_up(shown, tracker)
	if not next.is_empty():
		var goal := _next_box(next, tracker)
		_later(goal, 0.32)
		CardLook.add_row(_column, goal, 16.0 if shown.size() == 1 else 8.0)
	_continue_button = CardLook.gold_button("CONTINUE", continue_caption)
	_continue_button.pressed.connect(continue_requested.emit)
	_later(_continue_button, 0.4)
	CardLook.add_row(_column, _continue_button, 16.0)
	var count := _count_line(tracker)
	_later(count, 0.45)
	CardLook.add_row(_column, count, 10.0)
	_card.minimum_size_changed.connect(_layout)
	_play_entrance()


func close() -> void:
	_stop()
	hide()


## The first medal's name (in capitals).
func get_title_text() -> String:
	return _titles[0] if not _titles.is_empty() else ""


func get_continue_button() -> Button:
	return _continue_button


func get_card() -> Control:
	return _card


func get_medal() -> TextureRect:
	return _medal


func get_ribbon() -> CurvedRibbon:
	return _ribbon


# --- Building the card -------------------------------------------------------------

## The big medal with its glow and sparkles, over the card's top edge.
func _add_medal(definition: Dictionary) -> void:
	_glow = Control.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.draw.connect(_draw_glow)
	_stage.add_child(_glow)
	_medal = CardLook.image(MedalView.texture_of(definition["id"]), MEDAL_SIDE)
	_medal.name = "Medal"
	_medal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_medal.size = _medal.custom_minimum_size
	_medal.pivot_offset = _medal.size * 0.5
	var paint := ShaderMaterial.new()
	paint.shader = BADGE_SHADER
	_medal.material = paint
	_stage.add_child(_medal)
	_sparkles = Control.new()
	_sparkles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sparkles.draw.connect(_draw_sparkles)
	_stage.add_child(_sparkles)
	TierMoveShow._make_textures()


## Its metal, and the frame it gives if any.
func _chips(definition: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.name = "Chips"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", roundi(CardLook.px(8.0)))
	row.add_child(CardLook.pill(TIER_NAMES[_tier], 11, {"fill": CHIP_COLORS[_tier], "edge": Color.TRANSPARENT, "text": Color.WHITE, "margins": Vector4(12, 3, 12, 3)}))
	if definition.has("frame"):
		var reward := CardLook.pill("+ %s frame" % FrameCatalog.find(definition["frame"])["name"], 11, {"fill": _look["tray"], "edge": Color("E0AE4A"), "text": _look["level"], "margins": Vector4(12, 3, 12, 3)})
		reward.name = "Reward"
		row.add_child(reward)
	return row


## What the medals on the card paid: their coins and diamonds, in a tray.
func _prize(shown: Array[Dictionary]) -> Control:
	var coins := 0
	for definition: Dictionary in shown:
		coins += ShopStore.achievement_coins(int(definition["tier"]))
	var diamonds := ShopStore.ACHIEVEMENT_DIAMONDS * shown.size()
	var tray := CardLook.box([_look["tray"]], _look["tray_edge"], 16.0, Vector4(16, 5, 16, 5))
	tray.name = "Prize"
	tray.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", roundi(CardLook.px(6.0)))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.get_node("Body").add_child(row)
	row.add_child(CardLook.text("REWARD", 10.5, 700, _look["level"], 1.2))
	for item: Array in [[CompletePanel.COIN_ICON, coins, "PrizeCoins"], [ShopScreen.DIAMOND, diamonds, "PrizeDiamonds"]]:
		var gap := Control.new()
		gap.custom_minimum_size.x = CardLook.px(4.0)
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(gap)
		row.add_child(CardLook.image(item[0], 20.0))
		var amount := CardLook.text("+%d" % int(item[1]), 15, 700, _look["value"])
		amount.name = item[2]
		row.add_child(amount)
	return tray


func get_prize_texts() -> PackedStringArray:
	var tray := _card.find_child("Prize", true, false) if _card != null else null
	if tray == null:
		return PackedStringArray()
	return PackedStringArray([(tray.find_child("PrizeCoins", true, false) as Label).text, (tray.find_child("PrizeDiamonds", true, false) as Label).text])


## The second medal of the same clear, small, in a tray.
func _also_earned(definition: Dictionary) -> Control:
	var tier := clampi(int(definition["tier"]), 1, 3)
	var box := CardLook.box([_look["tray"]], Color(TIER_COLORS[tier], 0.75), 16.0, Vector4(8, 4, 14, 4))
	box.name = "AlsoEarned"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(CardLook.px(8.0)))
	box.get_node("Body").add_child(row)
	row.add_child(CardLook.image(MedalView.texture_of(definition["id"]), 46.0))
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	row.add_child(column)
	column.add_child(CardLook.text("ALSO EARNED", 10.5, 700, _look["level"], 1.2))
	var title := CardLook.text(definition["title"], 14, 700, _look["text"])
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(title)
	var chip := CardLook.pill(TIER_NAMES[tier].get_slice(" ", 0), 10, {"fill": CHIP_COLORS[tier], "edge": Color.TRANSPARENT, "text": Color.WHITE, "margins": Vector4(9, 2, 9, 2)})
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chip)
	return box


## The next medal of a kind just earned, or else the closest one.
func _next_up(shown: Array[Dictionary], tracker: AchievementTracker) -> Dictionary:
	var best: Dictionary = {}
	for definition: Dictionary in shown:
		var next := tracker.next_tier(definition)
		if not next.is_empty() and (best.is_empty() or tracker.get_progress(next) > tracker.get_progress(best)):
			best = next
	if best.is_empty():
		for other: Dictionary in tracker.closest_locked(1):
			best = other
	return best


## Like Level Finish's "Next" tray: the faded medal, its name, numbers, a bar.
func _next_box(definition: Dictionary, tracker: AchievementTracker) -> Control:
	var box := CardLook.box([_look["tray"]], _look["tray_edge"], 16.0, Vector4(8, 5, 16, 5))
	box.name = "NextUp"
	box.custom_minimum_size.y = CardLook.px(52.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(CardLook.px(6.0)))
	box.get_node("Body").add_child(row)
	var medal := MedalView.create(definition["id"], false, 40.0)
	row.add_child(medal)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", roundi(CardLook.px(6.0)))
	row.add_child(column)
	var line := HBoxContainer.new()
	column.add_child(line)
	var name_label := CardLook.text("Next: %s" % definition["title"], 13, 600, _look["text"])
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(name_label)
	var goal: int = definition["goal"]
	line.add_child(CardLook.text("%s / %s" % [SkinUnlockPanel._thousands(mini(tracker.get_stat(definition["stat"]), goal)), SkinUnlockPanel._thousands(goal)], 12, 600, _look["caption"]))
	var bar := CardLook.bar(_look)
	CardLook.set_bar(bar, tracker.get_progress(definition))
	column.add_child(bar)
	return box


func _count_line(tracker: AchievementTracker) -> Control:
	var row := HBoxContainer.new()
	row.name = "Count"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", roundi(CardLook.px(6.0)))
	row.add_child(CardLook.image(TROPHY, 18.0))
	row.add_child(CardLook.text("%d of %d medals" % [tracker.unlocked_count(), AchievementTracker.DEFINITIONS.size()], 12.5, 600, _look["caption"]))
	return row


func _later(node: Control, delay: float) -> void:
	_words.append([node, delay])


## The card in the middle of the screen, the medal on its top edge.
func _layout() -> void:
	if _card == null or size.x <= 0.0:
		return
	CardLook.place(_card, size, MEDAL_SIDE * 0.5 + MEDAL_RISE - 8.0)
	var fit := _card.scale.x
	var middle := _card.position + Vector2(_card.size.x * 0.5 * fit, -CardLook.px(MEDAL_RISE) * fit)
	_medal.scale.y = fit
	if not _medal.has_meta("turning"):
		_medal.scale.x = fit
	_medal.position = middle - _medal.size * 0.5 + Vector2(0.0, float(_medal.get_meta("drop", 0.0)))
	for layer: Control in [_glow, _sparkles]:
		layer.size = Vector2.ONE * CardLook.px(360.0) * fit
		layer.position = middle - layer.size * 0.5
	_stage.pivot_offset = size * 0.5


# --- Drawing -----------------------------------------------------------------------

## A soft round light of the medal's metal; brighter as it lands.
func _draw_glow() -> void:
	var middle := _glow.size * 0.5
	var r := _glow.size.x * 0.5
	var landed := clampf((_time - LAND_AT + 0.1) / 0.3, 0.0, 1.0) if not reduced_motion else 1.0
	var flash := exp(-pow((_time - LAND_AT) * 4.0, 2.0)) if not reduced_motion else 0.0
	var tint := TIER_COLORS[_tier]
	var strength := (0.42 if Palette.is_light else 0.55) * landed + 0.35 * flash
	var soft := TierMoveShow._soft
	for ring: Array in [[1.0, 0.55], [0.62, 0.8], [0.36, 0.6]]:
		var side := r * float(ring[0]) * (1.0 + 0.12 * flash)
		_glow.draw_texture_rect(soft, Rect2(middle - Vector2.ONE * side, Vector2.ONE * side * 2.0), false, Color(tint, strength * float(ring[1])))


## A few small stars twinkling round the medal for a while.
func _draw_sparkles() -> void:
	var start := LAND_AT if not reduced_motion else 0.0
	if _time < start or _time > start + SPARKLE_SECONDS:
		return
	var fade := 1.0 - clampf((_time - start - SPARKLE_SECONDS + 1.0), 0.0, 1.0)
	var middle := _sparkles.size * 0.5
	var unit := _sparkles.size.x / 360.0
	var ink := TIER_COLORS[_tier].lerp(Color.WHITE, 0.15 if Palette.is_light else 0.55)
	var spots: Array[Vector2] = [Vector2(-74, -64), Vector2(78, -40), Vector2(-92, 14), Vector2(64, 58), Vector2(10, -96), Vector2(98, -2)]
	for index: int in spots.size():
		var phase := fmod((_time - start) * 0.75 + index * 0.37, 1.0)
		var bright := sin(PI * minf(phase * 2.2, 1.0))
		if bright <= 0.01:
			continue
		var side := (7.0 + 5.0 * (index % 3)) * unit * bright
		_sparkles.draw_set_transform(middle + spots[index] * unit, phase * 0.8)
		_sparkles.draw_texture_rect(TierMoveShow._spark, Rect2(-side, -side, side * 2.0, side * 2.0), false, Color(ink, bright * fade))
	_sparkles.draw_set_transform(Vector2.ZERO)


# --- Motion ------------------------------------------------------------------------

## The card pops in, the medal drops turning like a coin and lands with a
## little burst, the words follow one by one and a gleam runs over the medal
## now and then. Reduced motion: all in place, still.
func _play_entrance() -> void:
	show()
	_time = 0.0
	_layout()
	if reduced_motion:
		modulate.a = 1.0
		_time = LAND_AT + 1.0
		_refresh()
		return
	FramePacer.wake(LAND_AT + SPARKLE_SECONDS)
	modulate.a = 0.0
	_stage.scale = Vector2.ONE * 0.9
	var tween := _new_tween().set_parallel()
	tween.tween_property(self, "modulate:a", 1.0, OPEN_SECONDS)
	tween.tween_property(_stage, "scale", Vector2.ONE, POP_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for entry: Array in _words:
		var node: Control = entry[0]
		node.modulate.a = 0.0
		tween.tween_property(node, "modulate:a", 1.0, 0.3).set_delay(WORDS_AT + float(entry[1]))
	tween.tween_callback(_land).set_delay(LAND_AT)
	_medal.set_meta("turning", true)
	set_process(true)
	_process(0.0)


func _process(delta: float) -> void:
	_time += delta
	_refresh()
	if _time > LAND_AT + SPARKLE_SECONDS and not reduced_motion:
		set_process(false)
		_medal.remove_meta("turning")
		_layout()
		_gleam_later()


## The medal's drop, turn and gleam at this moment.
func _refresh() -> void:
	var fit := _card.scale.x
	var fall := clampf((_time - DROP_AT) / (LAND_AT - DROP_AT), 0.0, 1.0)
	_medal.modulate.a = clampf(fall * 4.0, 0.0, 1.0)
	_medal.set_meta("drop", -CardLook.px(70.0) * fit * pow(1.0 - fall, 2.0) + CardLook.px(5.0) * fit * sin(PI * clampf((_time - LAND_AT) / 0.22, 0.0, 1.0)))
	# One and a half turns, slowing to face the player as it lands.
	var turn := (1.0 - pow(1.0 - fall, 2.4)) * PI * 3.0
	_medal.scale.x = fit * maxf(absf(cos(turn)), 0.04)
	_medal.scale.y = fit
	var paint := _medal.material as ShaderMaterial
	paint.set_shader_parameter("white", 0.55 * exp(-pow((_time - LAND_AT) * 7.0, 2.0)) if not reduced_motion else 0.0)
	paint.set_shader_parameter("shine", lerpf(-0.3, 1.8, clampf((_time - LAND_AT - 0.25) / 0.8, 0.0, 1.0)) if _time < LAND_AT + 1.1 else -1.0)
	_layout()
	_glow.queue_redraw()
	_sparkles.queue_redraw()


func _land() -> void:
	var tint := TIER_COLORS[_tier]
	_fx.confetti_colors = [tint, tint.lightened(0.35), Color("FFF1C8"), tint.darkened(0.2)]
	_fx.burst(_medal.position + _medal.size * Vector2(0.5, 0.5) * _card.scale.x, 36, 900.0)


## Later on, a gleam now and then, nothing else moving.
func _gleam_later() -> void:
	var paint := _medal.material as ShaderMaterial
	var tween := _new_tween().set_loops()
	tween.tween_interval(GLEAM_EVERY)
	tween.tween_callback(FramePacer.wake.bind(1.0))
	tween.tween_method(func(at: float) -> void: paint.set_shader_parameter("shine", at), -0.3, 1.8, 0.9).set_trans(Tween.TRANS_SINE)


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
