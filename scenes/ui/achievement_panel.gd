class_name AchievementPanel
extends Control
## "Achievements": a card floating over the dimmed game (Figma "LEVEL FINISH
## · SCREEN REFRESH", CARD VERSION), in the worn arrow theme's colours. The
## trophy stands on its top edge; under it every medal just earned (a soft
## box tinted by its metal: its name, what it was for, any frame it rewards
## and its metal), the medal the player is closest to, CONTINUE and how many
## medals are earned. Shown after Level Finish, only when something unlocked.
## The card is built afresh each time it opens.

signal continue_requested

## Medals shown on one card; any more wait for the next card.
const MAX_PER_CARD := 2
const OPEN_SECONDS := 0.2
const POP_SECONDS := 0.4
const MEDAL_AT := 0.3
const MEDAL_STEP := 0.2
const TROPHY := preload("res://assets/icons/trophy_laurels.svg")
## Design px: the trophy's size, its top above the card's, and how much of
## that its picture really fills.
const TROPHY_SIDE := 180.0
const TROPHY_TOP := 90.0
const TROPHY_ABOVE := 70.0
## By tier: 1 bronze, 2 silver, 3 gold. The chip is deep enough for white.
const TIER_NAMES: Array[String] = ["", "BRONZE MEDAL", "SILVER MEDAL", "GOLD MEDAL"]
const TIER_COLORS: Array[Color] = [Color.WHITE, Color("C9803F"), Color("9AA6B8"), Color("E8B04A")]
const CHIP_COLORS: Array[Color] = [Color.WHITE, Color("B8692E"), Color("66728A"), Color("9C6B1C")]

## The arrow theme worn (its scene colours the card).
var arrow_theme: Dictionary = {}
var reduced_motion: bool = false

@onready var _dim: ColorRect = %Dim
var _stage: Control
var _card: PanelContainer
var _trophy: TextureRect
var _continue_button: Button
var _look: Dictionary
var _titles: PackedStringArray = []
var _badges: Array[TextureRect] = []
var _tween: Tween


func _ready() -> void:
	hide()
	resized.connect(_layout)


## [param definitions]: the medals just earned (up to MAX_PER_CARD shown).
## [param continue_caption] is the small line under CONTINUE, e.g. "Level 28".
func open(definitions: Array[Dictionary], tracker: AchievementTracker, continue_caption: String) -> void:
	_stop()
	if _stage != null:
		_stage.hide()
		_stage.queue_free()
	_look = CardLook.of(arrow_theme)
	_dim.color = _look["dim"]
	_titles.clear()
	_badges.clear()
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_stage)
	_card = CardLook.card(_look, 72.0, 14.0)
	_stage.add_child(_card)
	_trophy = CardLook.image(TROPHY, TROPHY_SIDE)
	_trophy.size = _trophy.custom_minimum_size
	_stage.add_child(_trophy)
	var column := _card.find_child("Column", true, false) as VBoxContainer

	var shown := definitions.slice(0, MAX_PER_CARD)
	CardLook.add_row(column, CardLook.gold_title("ACHIEVEMENTS", 24, _look), 0.0)
	CardLook.add_row(column, CardLook.line("1 new medal earned" if shown.size() == 1 else "%d new medals earned" % shown.size(), 13, 500, _look["caption"]), 2.0)
	for index: int in shown.size():
		_titles.append(String(shown[index]["title"]).to_upper())
		CardLook.add_row(column, _medal_box(shown[index]), 12.0 if index == 0 else 8.0)
	var next := _next_up(shown, tracker)
	if not next.is_empty():
		var heading := CardLook.text("NEXT UP", 12, 600, _look["heading"], 0.8)
		CardLook.add_row(column, _indent(heading, 4.0), 14.0)
		CardLook.add_row(column, _next_box(next, tracker), 4.0)
	_continue_button = CardLook.gold_button("CONTINUE", continue_caption)
	_continue_button.pressed.connect(continue_requested.emit)
	CardLook.add_row(column, _continue_button, 16.0)
	CardLook.add_row(column, CardLook.line("%d of %d earned" % [tracker.unlocked_count(), AchievementTracker.DEFINITIONS.size()], 12, 500, _look["caption"]), 13.0)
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


# --- Building the card -------------------------------------------------------------

## One earned medal: a soft box tinted by its metal, the medal on the left,
## and its name, what it was for and its metal on the right.
func _medal_box(definition: Dictionary) -> Control:
	var tier: int = definition["tier"]
	var tint := TIER_COLORS[tier]
	var box := CardLook.box([Color(tint, 0.14), Color(tint, 0.14)], Color(tint, 0.55), 20.0, Vector4(13, 2, 14, 2))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(CardLook.px(14.0)))
	box.get_node("Body").add_child(row)
	var badge := CardLook.image(MedalView.texture_of(definition["id"]), 74.0)
	row.add_child(badge)
	_badges.append(badge)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", roundi(CardLook.px(2.0)))
	# A long description keeps clear of the box's edges.
	var room := MarginContainer.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.add_theme_constant_override("margin_top", roundi(CardLook.px(7.0)))
	room.add_theme_constant_override("margin_bottom", roundi(CardLook.px(7.0)))
	room.add_child(column)
	row.add_child(room)
	var title := CardLook.text(String(definition["title"]).to_upper(), 14, 700, _look["text"])
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(title)
	# The reward has its own line.
	var description := CardLook.text(String(definition["description"]).get_slice(". Reward", 0), 12, 500, _look["caption"])
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(description)
	if definition.has("frame"):
		column.add_child(CardLook.text("Reward: %s frame" % FrameCatalog.find(definition["frame"])["name"], 12, 600, _look["heading"]))
	var chip := CardLook.pill(TIER_NAMES[tier], 11, {"fill": CHIP_COLORS[tier], "edge": Color.TRANSPARENT, "text": Color.WHITE, "margins": Vector4(10, 2, 10, 2)})
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(chip)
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


func _next_box(definition: Dictionary, tracker: AchievementTracker) -> Control:
	var box := CardLook.box(_look["inner"], _look["inner_edge"], 20.0, Vector4(15, 3, 16, 3))
	box.name = "NextUp"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(CardLook.px(12.0)))
	box.get_node("Body").add_child(row)
	var medal := CardLook.image(MedalView.texture_of(definition["id"]), 50.0)
	medal.modulate.a = 0.55
	row.add_child(medal)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", roundi(CardLook.px(5.0)))
	row.add_child(column)
	var line := HBoxContainer.new()
	column.add_child(line)
	var name_label := CardLook.text(definition["title"], 14, 600, _look["text"])
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(name_label)
	var goal: int = definition["goal"]
	line.add_child(CardLook.text("%s / %s" % [SkinUnlockPanel._thousands(mini(tracker.get_stat(definition["stat"]), goal)), SkinUnlockPanel._thousands(goal)], 12, 500, _look["caption"]))
	var bar := CardLook.bar(_look)
	CardLook.set_bar(bar, tracker.get_progress(definition))
	column.add_child(bar)
	return box


func _indent(label: Label, by: float) -> Control:
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", roundi(CardLook.px(by)))
	margin.add_child(label)
	return margin


func _layout() -> void:
	if _card == null or size.x <= 0.0:
		return
	CardLook.place(_card, size, TROPHY_ABOVE)
	var fit := _card.scale.x
	_trophy.scale = Vector2.ONE * fit
	_trophy.position = _card.position + Vector2(_card.size.x - _trophy.size.x, 0.0) * 0.5 * fit - Vector2(0.0, CardLook.px(TROPHY_TOP) * fit)
	_stage.pivot_offset = size * 0.5


# --- Motion ------------------------------------------------------------------------

## The card pops in with the trophy dropping onto it, then each medal lands
## in turn. Reduced motion: all in place.
func _play_entrance() -> void:
	show()
	_layout()
	modulate.a = 1.0
	if reduced_motion:
		return
	modulate.a = 0.0
	_stage.scale = Vector2.ONE * 0.88
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "modulate:a", 1.0, OPEN_SECONDS)
	_tween.tween_property(_stage, "scale", Vector2.ONE, POP_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_trophy.modulate.a = 0.0
	_tween.tween_property(_trophy, "modulate:a", 1.0, 0.15).set_delay(0.1)
	_tween.tween_method(func(lift: float) -> void:
		_layout()
		_trophy.position.y -= CardLook.px(60.0) * lift, 1.0, 0.0, 0.4).set_delay(0.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	for index: int in _badges.size():
		var badge := _badges[index]
		badge.pivot_offset = badge.custom_minimum_size * 0.5
		badge.scale = Vector2.ONE * 1.6
		badge.modulate.a = 0.0
		var delay := MEDAL_AT + index * MEDAL_STEP
		_tween.tween_property(badge, "scale", Vector2.ONE, 0.35).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_property(badge, "modulate:a", 1.0, 0.15).set_delay(delay)


func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
