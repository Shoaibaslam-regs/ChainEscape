class_name TwistPopup
extends Control
## Premium pop-up over the dimmed board, shown once the level has flown in:
## a new twist's debut (or twists the player meets for the first time), or the first
## master arrow; and on the first levels, How to play: that level's lesson.
## A tiny live board plays the twist by itself in the centre
## (turning gold rays behind); its name is said once, then one short line on
## how it works, then GOT IT.

signal dismissed

## The first levels' tips: [the lesson demo, a short headline].
const LESSONS: Dictionary[String, Array] = {
	"Tap an arrow to send it off the board.": [TwistDemo.LESSON_TAP, "TAP TO FREE"],
	"An arrow can only leave when its path is clear.": [TwistDemo.LESSON_PATH, "CLEAR THE WAY"],
	"Free the key arrow first to open the lock.": [TwistDemo.LESSON_KEY, "KEY FIRST"],
	"One freed arrow can unlock the next.": [TwistDemo.LESSON_CHAIN, "ONE BY ONE"],
	"Chains block the way. Free a chain's key arrow to break it.": [TwistDemo.LESSON_CHAINS_BLOCK, "BREAK THE CHAIN"],
}
const MASTER_NAME := "Master arrow"
const MASTER_DESCRIPTION := "Free it and every other arrow escapes too."
## Demo size on the stage: one twist, or each of several side by side.
const STAGE_PADDING := 30.0
const DEMO_SIZE_SINGLE := 350.0
const DEMO_GAP := 20.0
const RAY_COUNT := 12

var _stage := Control.new()
var _demos: Array[TwistDemo] = []
var _arrow_theme: Dictionary = ArrowTheme.THEMES[0]
## The tip shown (How to play), or "".
var _tip: String = ""
var _ray_angle: float = 0.0
var _rays_alpha: float = 0.0
var _shine: ShineSweep

@onready var _card: PanelContainer = %Card
@onready var _overline: Label = %Overline
@onready var _title: MetalLabel = %Title
@onready var _entries: VBoxContainer = %Entries
@onready var _got_it_button: Button = %GotItButton
## The card's column (the overline moves into the ribbon inside it).
@onready var _content: VBoxContainer = _overline.get_parent() as VBoxContainer


func _ready() -> void:
	hide()
	set_process(false)
	_got_it_button.pressed.connect(_on_got_it)
	_card.add_theme_stylebox_override("panel", PopupStyle.card_box(Palette.KEY))
	_shine = PopupStyle.add_shine(_got_it_button)
	# The stage sits between the overline and the name.
	_stage.custom_minimum_size = Vector2(0, DEMO_SIZE_SINGLE + STAGE_PADDING)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.draw.connect(_draw_stage)
	_stage.resized.connect(_layout_stage)
	_overline.get_parent().add_child(_stage)
	_overline.get_parent().move_child(_stage, _overline.get_index() + 1)
	# Last: the overline moves into its ribbon (the stage is placed by it).
	_make_ribbon()


func _process(delta: float) -> void:
	_ray_angle = fmod(_ray_angle + delta * 0.35, TAU)
	_stage.queue_redraw()


## True when [param level] should show this pop-up.
static func is_needed(level: LevelData) -> bool:
	return not level.new_twist.is_empty() or level.is_first_master


## [param unseen]: twists on this level the player has never been shown
## (e.g. they skipped the level where it was introduced); explained here.
func open(level: LevelData, unseen: PackedStringArray = PackedStringArray()) -> void:
	FramePacer.wake(4.0)
	_clear()
	_got_it_button.text = "GOT IT"
	# Each entry: [twist, name, how it works].
	var shown: Array[Array] = []
	if not level.new_twist.is_empty():
		_overline.text = "NEW TWIST"
		_title.text = String(LevelData.TWIST_NAMES[level.new_twist]).to_upper()
		shown.append([level.new_twist, LevelData.TWIST_NAMES[level.new_twist], LevelData.TWIST_DESCRIPTIONS.get(level.new_twist, "")])
	elif not unseen.is_empty():
		_overline.text = "NEW TWIST" if unseen.size() == 1 else "NEW TWISTS"
		_title.text = String(LevelData.TWIST_NAMES.get(unseen[0], unseen[0])).to_upper() if unseen.size() == 1 else "NEW TWISTS"
		for twist: String in unseen:
			shown.append([twist, LevelData.TWIST_NAMES.get(twist, twist), LevelData.TWIST_DESCRIPTIONS.get(twist, "")])
		if level.is_first_master:
			shown.append([TwistDemo.MASTER, MASTER_NAME, MASTER_DESCRIPTION])
	else:
		_overline.text = "NEW"
		_title.text = "MASTER ARROW"
		shown.append([TwistDemo.MASTER, MASTER_NAME, MASTER_DESCRIPTION])
	if level.is_first_master and not level.new_twist.is_empty():
		shown.append([TwistDemo.MASTER, MASTER_NAME, MASTER_DESCRIPTION])
	for entry: Array in shown:
		var demo := TwistDemo.new(entry[0], _arrow_theme)
		demo.set_meta("entry_name", entry[1])
		_stage.add_child(demo)
		_demos.append(demo)
		# The name is the title for one twist; with two, each line names its twist once.
		_entries.add_child(_make_description(entry[2], entry[1] if shown.size() > 1 else ""))
	_play_open()


## How to play (the first levels): the lesson plays on the little board,
## then the tip, then LET'S PLAY.
func open_tip(tip: String) -> void:
	_clear()
	_tip = tip
	var lesson: Array = LESSONS.get(tip, [TwistDemo.LESSON_TAP, "HOW TO PLAY"])
	_overline.text = "HOW TO PLAY"
	_title.text = lesson[1]
	var demo := TwistDemo.new(lesson[0], _arrow_theme)
	demo.set_meta("entry_name", lesson[1])
	_stage.add_child(demo)
	_demos.append(demo)
	var line := _make_description(tip, "")
	line.add_theme_font_size_override("font_size", 32)
	line.add_theme_color_override("font_color", Palette.TEXT)
	_entries.add_child(line)
	_got_it_button.text = "LET'S PLAY"
	_play_open()


func get_tip() -> String:
	return _tip if visible else ""


func _clear() -> void:
	_tip = ""
	for child: Node in _entries.get_children():
		child.queue_free()
	for demo: TwistDemo in _demos:
		demo.queue_free()
	_demos.clear()


func _play_open() -> void:
	set_process(true)
	_layout_stage()
	var tween := PopupStyle.play_open(self, _card, _content, null, _shine)
	# The twist pops in, a beat after the card.
	_rays_alpha = 0.0
	tween.tween_property(self, "_rays_alpha", 1.0, 0.6).set_delay(0.15)
	for index: int in _demos.size():
		var demo := _demos[index]
		demo.scale = Vector2.ONE * 0.4
		demo.modulate.a = 0.0
		var delay := 0.18 + index * 0.12
		tween.tween_property(demo, "scale", Vector2.ONE, 0.5).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(demo, "modulate:a", 1.0, 0.2).set_delay(delay)
		demo.play()
	_title.play_glint(0.7, 0.45)


func close() -> void:
	PopupStyle.stop(null, _shine)
	for demo: TwistDemo in _demos:
		demo.stop()
	set_process(false)
	hide()


func get_title_text() -> String:
	return _title.text


func get_overline_text() -> String:
	return _overline.text


func get_entry_names() -> PackedStringArray:
	var names := PackedStringArray()
	for demo: TwistDemo in _demos:
		names.append(demo.get_meta("entry_name", ""))
	return names


## Every visible text in the pop-up (tests check nothing is said twice).
func get_all_text() -> String:
	var parts := PackedStringArray([_overline.text, _title.text])
	for entry: Node in _entries.get_children():
		if not entry.is_queued_for_deletion() and entry is Label:
			parts.append((entry as Label).text)
	return " | ".join(parts)


func get_demos() -> Array[TwistDemo]:
	return _demos


## The demos play in the player's own arrow theme.
func set_arrow_theme(theme: Dictionary) -> void:
	_arrow_theme = theme


func get_got_it_button() -> Button:
	return _got_it_button


func _on_got_it() -> void:
	close()
	dismissed.emit()


## One centred line on how a twist works; with two twists it starts with
## the twist's name ("Walls: ...") so each name is said exactly once.
func _make_description(description: String, prefix: String) -> Label:
	var label := Label.new()
	label.text = description if prefix.is_empty() else "%s: %s" % [prefix, description]
	label.theme_type_variation = &"CaptionLabel"
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Palette.TEXT_SECONDARY)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(520, 0)
	return label


func _layout_stage() -> void:
	var count := _demos.size()
	if count == 0:
		return
	var side := minf(DEMO_SIZE_SINGLE, (_stage.size.x - (count - 1) * DEMO_GAP) / count)
	_stage.custom_minimum_size.y = side + STAGE_PADDING
	var left := (_stage.size.x - count * side - (count - 1) * DEMO_GAP) * 0.5
	for index: int in count:
		var demo := _demos[index]
		demo.size = Vector2.ONE * side
		demo.pivot_offset = demo.size * 0.5
		demo.position = Vector2(left + index * (side + DEMO_GAP), (_stage.size.y - side) * 0.5)


## Gold rays turning slowly behind the demo, and a soft glow.
func _draw_stage() -> void:
	if _rays_alpha <= 0.0:
		return
	var center := _stage.size * 0.5
	var radius := _stage.size.y * 0.8
	# Slow gold rays and a warm glow behind the twist.
	var color := Color(Palette.GOLD, 0.22 * _rays_alpha)
	var clear := Color(Palette.GOLD, 0.0)
	for i: int in RAY_COUNT:
		var a := _ray_angle + i * TAU / RAY_COUNT
		var b := a + TAU / RAY_COUNT * 0.45
		_stage.draw_polygon(PackedVector2Array([center, center + Vector2.from_angle(a) * radius, center + Vector2.from_angle(b) * radius]), PackedColorArray([color, clear, clear]))
	Stamp.draw_disc(_stage, center, radius * 0.55, Color(Palette.GOLD_LIGHT, 0.28 * _rays_alpha))


## "NEW TWIST" as a gold ribbon (like the REWARD tab on Level complete).
func _make_ribbon() -> void:
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var parent := _overline.get_parent()
	parent.add_child(holder)
	parent.move_child(holder, _overline.get_index())
	var pill := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.GOLD
	box.set_corner_radius_all(30)
	box.content_margin_left = 34
	box.content_margin_right = 34
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	box.anti_aliasing = true
	pill.add_theme_stylebox_override("panel", box)
	holder.add_child(pill)
	_overline.reparent(pill)
	_overline.add_theme_color_override("font_color", Color.WHITE)
	_overline.add_theme_font_size_override("font_size", 26)
