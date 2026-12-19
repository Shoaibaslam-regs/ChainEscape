class_name CountryPicker
extends Control
## Profile → Country: a searchable list of every country (flag and name)
## plus "No flag". Tapping one chooses it and closes. Built in code. Only the
## rows on screen exist: scrolling moves them along and gives them new
## countries, so the long list opens at once.

signal chosen(code: String)
signal closed

const BACKGROUND := preload("res://scenes/ui/screen_background.tscn")
const BACK_ICON := preload("res://assets/icons/back.svg")

var _search := LineEdit.new()
const ROW_HEIGHT := 92.0
const ROW_STEP := 102.0

var _list := Control.new()
var _scroll := ScrollContainer.new()
var _current: String = CountryCatalog.NONE
var _scroll_at_press: int = 0
## The countries that match the search, in order: [code, name].
var _found: Array[Array] = []
## The rows on screen, reused; each carries its place in the list ("at").
var _rows: Array[Button] = []
## Waits for a short pause in typing before filtering.
var _search_wait := Timer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := BACKGROUND.instantiate() as Control
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 16)
	margin.add_child(layout)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 24)
	layout.add_child(top)
	var back := Button.new()
	back.custom_minimum_size = Vector2(88, 88)
	back.theme_type_variation = &"IconButton"
	back.icon = BACK_ICON
	back.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.expand_icon = true
	back.pressed.connect(close)
	top.add_child(back)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 42)
	title.text = "COUNTRY"
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(title)
	_search.placeholder_text = "Search countries"
	_search.custom_minimum_size = Vector2(0, 84)
	_search.add_theme_font_size_override("font_size", 30)
	_search.add_theme_color_override("font_color", Palette.TEXT)
	_search.add_theme_color_override("font_placeholder_color", Palette.TEXT_SECONDARY)
	_search.add_theme_color_override("caret_color", Palette.GOLD)
	_search.add_theme_stylebox_override("normal", PopupStyle.secondary_box())
	_search.add_theme_stylebox_override("focus", PopupStyle.secondary_box())
	_search_wait.one_shot = true
	_search_wait.wait_time = 0.12
	_search_wait.timeout.connect(_filter)
	add_child(_search_wait)
	_search.text_changed.connect(func(_text: String) -> void: _search_wait.start())
	layout.add_child(_search)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Scrolls by drag, with no visible bar.
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 14
	layout.add_child(_scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_list)
	_scroll.get_v_scroll_bar().value_changed.connect(_place_rows.unbind(1))
	_scroll.resized.connect(_place_rows)
	hide()


func open(current: String) -> void:
	_current = current
	_search.text = ""
	show()
	_filter()


func close() -> void:
	if visible:
		hide()
		closed.emit()


## Finds the countries matching the search ("No flag" with no search).
func _filter() -> void:
	_found.clear()
	if _search.text.strip_edges().is_empty():
		_found.append([CountryCatalog.NONE, "No flag"])
	for row: Dictionary in CountryCatalog.search(_search.text):
		_found.append([row["code"], row["name"]])
	_list.custom_minimum_size.y = maxf(_found.size() * ROW_STEP - (ROW_STEP - ROW_HEIGHT), 0.0)
	_scroll.scroll_vertical = 0
	for row: Button in _rows:
		row.set_meta("at", -1)
	_place_rows()


## Puts a row at every place on screen; a row scrolled away takes the place
## coming in on the other side.
func _place_rows() -> void:
	if not visible:
		return
	var count := int(ceilf(_scroll.size.y / ROW_STEP)) + 1
	while _rows.size() < count:
		var made := _row()
		_rows.append(made)
		_list.add_child(made)
	var first := maxi(int(_scroll.scroll_vertical / ROW_STEP), 0)
	for at: int in range(first, first + _rows.size()):
		var row := _rows[at % _rows.size()]
		row.visible = at < _found.size()
		if not row.visible or int(row.get_meta("at")) == at:
			continue
		row.set_meta("at", at)
		_fill_row(row, at)


## Row [param row] becomes the country at [param at]; the chosen one wears a
## thick gold edge.
func _fill_row(row: Button, at: int) -> void:
	var code: String = _found[at][0]
	row.name = "Country_" + (code if code != CountryCatalog.NONE else "none")
	row.set_meta("code", code)
	row.offset_top = at * ROW_STEP
	row.offset_bottom = row.offset_top + ROW_HEIGHT
	(row.get_meta("badge") as FlagBadge).country = code
	(row.get_meta("label") as Label).text = _found[at][1]
	for state: String in ["normal", "hover", "focus"]:
		var box := row.get_theme_stylebox(state) as StyleBoxFlat
		box.border_color = Palette.GOLD if code == _current else Color(Palette.GOLD, 0.4)
		box.set_border_width_all(4 if code == _current else 2)


func _row() -> Button:
	var button := Button.new()
	button.set_anchors_preset(Control.PRESET_TOP_WIDE)
	button.set_meta("at", -1)
	PopupStyle.style_secondary(button)
	for state: String in ["normal", "hover", "focus"]:
		# Each row its own box, so marking one doesn't mark them all.
		button.add_theme_stylebox_override(state, (button.get_theme_stylebox(state) as StyleBoxFlat).duplicate())
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.button_down.connect(func() -> void: _scroll_at_press = _scroll.scroll_vertical)
	button.pressed.connect(func() -> void:
		if absi(_scroll.scroll_vertical - _scroll_at_press) <= 8:
			chosen.emit(String(button.get_meta("code")))
			close())
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 24
	row.offset_right = -24
	row.add_theme_constant_override("separation", 22)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	var badge := FlagBadge.new()
	badge.custom_minimum_size = Vector2(56, 56)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.load_in_background = true
	button.set_meta("badge", badge)
	row.add_child(badge)
	var name_label := Label.new()
	name_label.theme_type_variation = &"HeadingLabel"
	name_label.add_theme_font_size_override("font_size", 28)
	button.set_meta("label", name_label)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(name_label)
	return button


## The row showing [param code], if it is on screen.
func get_row(code: String) -> Button:
	for row: Button in _rows:
		if row.visible and String(row.get_meta("code", "-")) == code:
			return row
	return null


func set_search(text: String) -> void:
	_search.text = text
	_filter()
