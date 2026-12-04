class_name WeeklyPath
extends Control
## The week's five puzzles as padlocks along one winding chain that ends at
## the Weekly seal below. A solved puzzle's lock hangs open and its chain
## turns gold. Any puzzle can be played at any time; the next unsolved one
## glows.

signal puzzle_requested(index: int)

const LEVEL_NAMES: Array[String] = ["Warm-up", "Tricky", "Hard", "Brutal", "Mastermind"]
## Lock centres: share of the width, left and right of the winding path.
const PATH_X := Vector2(0.12, 0.27)
const TEXT_X := 0.42
const LINK_LENGTH := 25.0
## Bright gold and dark ink that stay the same in light and dark mode.
const PILL_GOLD := Color("ECB450")
const PILL_INK := Color("2A1C05")
const GOLD_CHAIN: Array[Color] = [Color("E8B04A"), Color("FFF0BF"), Color("9C6B1C")]

var _wrong_taps := PackedInt32Array()
var _buttons: Array[Button] = []
var _next: int = -1
var _time: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(_place)


## [param wrong_taps]: each puzzle's result, -1 while unsolved.
## [param twists]: the twist names of each puzzle.
func setup(wrong_taps: PackedInt32Array, twists: Array[String]) -> void:
	_wrong_taps = wrong_taps
	_next = wrong_taps.find(-1)
	for button: Button in _buttons:
		button.queue_free()
	_buttons.clear()
	for index: int in wrong_taps.size():
		var button := _make_button(index, twists[index])
		_buttons.append(button)
		add_child(button)
	_place()


func get_button(index: int) -> Button:
	return _buttons[index]


func _process(delta: float) -> void:
	if AnimatedFrame.animate and _next >= 0 and is_visible_in_tree():
		_time += delta
		queue_redraw()


func _row_height() -> float:
	return size.y / maxf(_wrong_taps.size(), 1.0)


func _lock_radius() -> float:
	return minf(_row_height() * 0.4, 72.0)


func _lock_center(index: int) -> Vector2:
	return Vector2(size.x * (PATH_X.x if index % 2 == 0 else PATH_X.y), _row_height() * (index + 0.5))


func _place() -> void:
	for index: int in _buttons.size():
		_buttons[index].position = Vector2(0, _row_height() * index)
		_buttons[index].size = Vector2(size.x, _row_height())
	queue_redraw()


func _make_button(index: int, twists: String) -> Button:
	var solved := _wrong_taps[index] >= 0
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.pressed.connect(puzzle_requested.emit.bind(index))
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.anchor_left = TEXT_X
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", -4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)
	column.add_child(_label(LEVEL_NAMES[index], 31, Palette.TEXT, 800))
	var stars := WeeklyChallenge.stars_for(index)
	column.add_child(_label("●".repeat(stars) + "○".repeat(WeeklyChallenge.PUZZLES - stars), 20, Palette.for_mode(Palette.GOLD), 700))
	var detail := _sentence(ChallengeMode.wrong_taps_text(_wrong_taps[index])) if solved else twists
	if not detail.is_empty():
		var note := _label(detail, 20, Palette.for_mode(Palette.KEY) if solved else Palette.TEXT_SECONDARY, 600)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_constant_override("line_spacing", -8)
		column.add_child(note)
	var pill := PanelContainer.new()
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := PopupStyle.primary_box() if index == _next else PopupStyle.secondary_box()
	if index == _next:
		box.bg_color = PILL_GOLD
	box.set_corner_radius_all(28)
	box.content_margin_left = 22
	box.content_margin_right = 22
	box.content_margin_top = 6
	box.content_margin_bottom = 8
	pill.add_theme_stylebox_override("panel", box)
	pill.add_child(_label("Again" if solved else "Play", 25, PILL_INK if index == _next else Palette.TEXT, 800))
	row.add_child(pill)
	return button


static func _sentence(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


func _label(text: String, font_size: int, color: Color, weight: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", GameTheme.font(weight))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _draw() -> void:
	for index: int in _wrong_taps.size():
		var from := _lock_center(index)
		# The last chain runs down to the seal.
		var last := index == _wrong_taps.size() - 1
		var to := Vector2(84.0, size.y + 24.0) if last else _lock_center(index + 1)
		_draw_chain(from, to, _wrong_taps[index] >= 0)
	for index: int in _wrong_taps.size():
		_draw_lock(_lock_center(index), _lock_radius(), _wrong_taps[index] >= 0, index == _next)


## A slack chain between two locks, link by link.
func _draw_chain(from: Vector2, to: Vector2, gold: bool) -> void:
	var metal := PackedColorArray(GOLD_CHAIN) if gold else PackedColorArray()
	var drop := Vector2(0, (to.y - from.y) * 0.5)
	var length := from.distance_to(to) * 1.06
	var count := maxi(int(length / LINK_LENGTH), 2)
	for link: int in count + 1:
		var t := float(link) / count
		var at := from.bezier_interpolate(from + drop, to - drop, to, t)
		var ahead := from.bezier_interpolate(from + drop, to - drop, to, minf(t + 0.02, 1.0))
		var behind := from.bezier_interpolate(from + drop, to - drop, to, maxf(t - 0.02, 0.0))
		var texture := Stamp.link(link % 2 == 1, metal)
		draw_set_transform(at, (ahead - behind).angle(), Vector2.ONE * 0.72)
		draw_texture(texture, -texture.get_size() * 0.5)
	draw_set_transform(Vector2.ZERO)


func _draw_lock(center: Vector2, radius: float, solved: bool, next: bool) -> void:
	if next:
		var pulse := 0.5 + 0.5 * sin(_time * 3.0)
		Stamp.draw_disc(self, center, radius * (1.12 + 0.08 * pulse), Color(Palette.GOLD, 0.16 + 0.12 * pulse))
	Stamp.draw_disc(self, center + Vector2(0, 4), radius + 1.0, Color(0, 0, 0, 0.16))
	Stamp.draw_disc(self, center, radius, Palette.GOLD if solved or next else Palette.TILE)
	Stamp.draw_disc(self, center, radius - 4.0, Palette.CARD)
	LockIcon.draw_lock(self, center, radius, solved)
	if solved:
		var badge := center + Vector2(radius, radius) * 0.68
		Stamp.draw_disc(self, badge, radius * 0.32, Palette.CARD)
		Stamp.draw_disc(self, badge, radius * 0.27, Color("1F9A8A"))
		var unit := radius * 0.13
		draw_polyline(PackedVector2Array([badge + Vector2(-unit, 0), badge + Vector2(-unit * 0.25, unit * 0.8), badge + Vector2(unit * 1.1, -unit * 0.8)]), Color.WHITE, radius * 0.07, true)
