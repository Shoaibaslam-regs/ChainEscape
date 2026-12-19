class_name AchievementsScreen
extends Control
## Every achievement as its own medal, opened from Profile. First the ones
## that earn a special frame, then what is in progress (closest first), then
## what is earned. Nothing in the list takes touches, so a drag anywhere scrolls.

signal back_requested

const MEDAL_SIDE := 132.0
const REWARD_SIDE := 200.0
## The medal in an in-progress row.
const ROW_MEDAL_SIDE := 84.0

var _avatar_id: String = AvatarCatalog.BADGE

@onready var _summary: Label = %Summary
@onready var _overall_bar: ProgressBar = %OverallBar
@onready var _list: VBoxContainer = %List
@onready var _scroll: ScrollContainer = %Scroll


func _ready() -> void:
	%BackButton.pressed.connect(back_requested.emit)


func setup(tracker: AchievementTracker, avatar_id: String = AvatarCatalog.BADGE) -> void:
	_avatar_id = avatar_id
	var total := AchievementTracker.DEFINITIONS.size()
	_summary.text = "%d of %d earned" % [tracker.unlocked_count(), total]
	_overall_bar.value = 100.0 * tracker.unlocked_count() / float(total)
	for child: Node in _list.get_children():
		child.queue_free()
	var in_progress: Array[Dictionary] = []
	var unlocked: Array[Dictionary] = []
	_add_heading("EARN A SPECIAL FRAME")
	for definition: Dictionary in AchievementTracker.DEFINITIONS:
		if definition.has("frame"):
			_list.add_child(_make_reward_card(definition, tracker))
			continue
		(unlocked if tracker.is_unlocked(definition["id"]) else in_progress).append(definition)
	in_progress.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return tracker.get_progress(a) > tracker.get_progress(b))
	# The best medals first.
	unlocked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["tier"] > b["tier"])
	_add_rows("IN PROGRESS", in_progress, tracker)
	_add_section("EARNED", unlocked, tracker)


func get_row_count() -> int:
	var count := 0
	for node: Node in _list.find_children("Row_*", "PanelContainer", true, false):
		if not node.is_queued_for_deletion():
			count += 1
	return count


func get_scroll() -> ScrollContainer:
	return _scroll


## Every control inside the list, to check none of them blocks scrolling.
func get_list_controls() -> Array[Control]:
	var controls: Array[Control] = []
	for node: Node in _list.find_children("*", "Control", true, false):
		controls.append(node as Control)
	return controls


func handle_back() -> bool:
	back_requested.emit()
	return true


func _add_heading(text: String) -> void:
	var label := Label.new()
	label.theme_type_variation = &"OverlineLabel"
	label.add_theme_color_override("font_color", Palette.TEXT_TERTIARY)
	label.text = text
	_calm(label)
	_list.add_child(label)


## In progress: one short row each (medal, name, goal and bar), closest
## first, so more fit on screen.
func _add_rows(heading: String, definitions: Array[Dictionary], tracker: AchievementTracker) -> void:
	if definitions.is_empty():
		return
	_add_heading(heading)
	for definition: Dictionary in definitions:
		_list.add_child(_make_row(definition, tracker))


func _make_row(definition: Dictionary, tracker: AchievementTracker) -> Control:
	var card := _card_panel(definition, tracker.is_unlocked(definition["id"]))
	(card.get_theme_stylebox("panel") as StyleBox).content_margin_top = 14
	(card.get_theme_stylebox("panel") as StyleBox).content_margin_bottom = 14
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_calm(row)
	card.add_child(row)
	var medal := MedalView.create(definition["id"], false, ROW_MEDAL_SIDE)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(medal)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 2)
	_calm(column)
	row.add_child(column)
	column.add_child(_text(definition["title"], 26, Palette.TEXT, true, HORIZONTAL_ALIGNMENT_LEFT))
	column.add_child(_text(definition["description"], 20, Palette.TEXT_SECONDARY, false, HORIZONTAL_ALIGNMENT_LEFT))
	column.add_child(_progress(definition, tracker, false))
	return card


## Medals two to a row.
func _add_section(heading: String, definitions: Array[Dictionary], tracker: AchievementTracker) -> void:
	if definitions.is_empty():
		return
	_add_heading(heading)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	_calm(grid)
	for definition: Dictionary in definitions:
		grid.add_child(_make_card(definition, tracker))
	_list.add_child(grid)


func _make_card(definition: Dictionary, tracker: AchievementTracker) -> Control:
	var earned := tracker.is_unlocked(definition["id"])
	var card := _card_panel(definition, earned)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	_calm(column)
	card.add_child(column)
	column.add_child(MedalView.create(definition["id"], earned, MEDAL_SIDE))
	column.add_child(_text(definition["title"], 26, Palette.TEXT, true))
	var description := _text(definition["description"], 21, Palette.TEXT_SECONDARY)
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(description)
	column.add_child(_progress(definition, tracker, true))
	return card


## An achievement that earns a special frame: the frame itself is the prize,
## shown around the player's own avatar.
func _make_reward_card(definition: Dictionary, tracker: AchievementTracker) -> Control:
	var earned := tracker.is_unlocked(definition["id"])
	var card := _card_panel(definition, earned)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_calm(row)
	card.add_child(row)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 4)
	_calm(column)
	row.add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	_calm(header)
	column.add_child(header)
	header.add_child(MedalView.create(definition["id"], earned, 84))
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", -4)
	_calm(names)
	header.add_child(names)
	names.add_child(_text(definition["title"], 28, Palette.TEXT, true, HORIZONTAL_ALIGNMENT_LEFT))
	names.add_child(_text("%s frame" % FrameCatalog.find(definition["frame"])["name"], 22, Palette.for_mode(Palette.GOLD), true, HORIZONTAL_ALIGNMENT_LEFT))
	column.add_child(_text(String(definition["description"]).get_slice(" (", 0), 21, Palette.TEXT_SECONDARY, false, HORIZONTAL_ALIGNMENT_LEFT))
	column.add_child(_progress(definition, tracker, false))
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(REWARD_SIDE, REWARD_SIDE)
	stage.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_calm(stage)
	row.add_child(stage)
	var hole: Vector3 = FrameCatalog.find(definition["frame"])["hole"]
	var side := REWARD_SIDE * 2.0 * hole.z / 1.08
	var avatar := TextureRect.new()
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	avatar.size = Vector2(side, side)
	avatar.position = Vector2(hole.x, hole.y) * REWARD_SIDE - avatar.size * 0.5
	_calm(avatar)
	AvatarCatalog.apply_to(avatar, _avatar_id)
	stage.add_child(avatar)
	var frame := AnimatedFrame.new()
	frame.frame_id = definition["frame"]
	avatar.add_child(frame)
	frame.fit_around(avatar)
	return card


func _card_panel(definition: Dictionary, earned: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Row_%s" % definition["id"]
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Earned: the gold-edged card; still to earn: the same card, steel edged.
	var box := PremiumCard.box(PremiumCard.Kind.CARD if earned else PremiumCard.Kind.QUIET, 20.0, 20.0)
	card.add_theme_stylebox_override("panel", box)
	_calm(card)
	return card


func _text(text: String, font_size: int, color: Color, bold: bool = false, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = alignment
	label.add_theme_font_override("font", GameTheme.font(800 if bold else 500))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("line_spacing", -6)
	label.add_theme_color_override("font_color", color)
	_calm(label)
	return label


## "Earned", or a bar with how far along it is.
func _progress(definition: Dictionary, tracker: AchievementTracker, centred: bool) -> Control:
	var alignment := HORIZONTAL_ALIGNMENT_CENTER if centred else HORIZONTAL_ALIGNMENT_LEFT
	if tracker.is_unlocked(definition["id"]):
		return _text("Earned", 22, Palette.for_mode(Palette.GOLD), true, alignment)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	_calm(column)
	var goal := int(definition["goal"])
	column.add_child(_text("%s / %s" % [with_commas(mini(tracker.get_stat(definition["stat"]), goal)), with_commas(goal)], 21, Palette.TEXT_SECONDARY, true, alignment))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 10)
	bar.show_percentage = false
	bar.value = tracker.get_progress(definition) * 100.0
	_calm(bar)
	column.add_child(bar)
	return column


static func with_commas(number: int) -> String:
	var digits := str(number)
	var index := digits.length() - 3
	while index > 0:
		digits = digits.insert(index, ",")
		index -= 3
	return digits


## Display only: lets touches fall through to the scroll container.
func _calm(control: Control) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
