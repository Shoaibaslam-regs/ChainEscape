class_name CountryPicker
extends Control
## Profile → Country: a searchable list of every country (flag and name)
## plus "No flag". Tapping one chooses it and closes. Built in code.

signal chosen(code: String)
signal closed

const BACKGROUND := preload("res://scenes/ui/screen_background.tscn")
const BACK_ICON := preload("res://assets/icons/back.svg")

var _search := LineEdit.new()
var _list := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _current: String = CountryCatalog.NONE
var _scroll_at_press: int = 0
## Rows by country code, built once; searching only shows and hides them.
var _rows: Dictionary[String, Button] = {}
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
	_list.add_theme_constant_override("separation", 10)
	_scroll.add_child(_list)
	hide()


func open(current: String) -> void:
	_current = current
	_search.text = ""
	if _rows.is_empty():
		_build_rows()
	_filter()
	_mark_current()
	show()
	_scroll.scroll_vertical = 0


func close() -> void:
	if visible:
		hide()
		closed.emit()


## Every row, once (the list never changes while the game runs).
func _build_rows() -> void:
	_add_row(CountryCatalog.NONE, "No flag")
	for row: Dictionary in CountryCatalog.all():
		_add_row(row["code"], row["name"])


func _add_row(code: String, label_text: String) -> void:
	var button := _row(code, label_text)
	_rows[code] = button
	_list.add_child(button)


## Shows only the countries matching the search ("No flag" with no search).
func _filter() -> void:
	var wanted := _search.text.strip_edges().to_lower()
	for code: String in _rows:
		var button := _rows[code]
		if code == CountryCatalog.NONE:
			button.visible = wanted.is_empty()
		else:
			button.visible = wanted.is_empty() or String(button.get_meta("name")).contains(wanted)


## The chosen country's row wears a thick gold edge.
func _mark_current() -> void:
	for code: String in _rows:
		var button := _rows[code]
		for state: String in ["normal", "hover", "focus"]:
			var box := button.get_theme_stylebox(state) as StyleBoxFlat
			box.border_color = Palette.GOLD if code == _current else Color(Palette.GOLD, 0.4)
			box.set_border_width_all(4 if code == _current else 2)


func _row(code: String, label_text: String) -> Button:
	var button := Button.new()
	button.name = "Country_" + (code if code != CountryCatalog.NONE else "none")
	button.custom_minimum_size = Vector2(0, 92)
	PopupStyle.style_secondary(button)
	for state: String in ["normal", "hover", "focus"]:
		# Each row its own box, so marking one doesn't mark them all.
		button.add_theme_stylebox_override(state, (button.get_theme_stylebox(state) as StyleBoxFlat).duplicate())
	button.set_meta("name", label_text.to_lower())
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.button_down.connect(func() -> void: _scroll_at_press = _scroll.scroll_vertical)
	button.pressed.connect(func() -> void:
		if absi(_scroll.scroll_vertical - _scroll_at_press) <= 8:
			chosen.emit(code)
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
	badge.country = code
	row.add_child(badge)
	var name_label := Label.new()
	name_label.theme_type_variation = &"HeadingLabel"
	name_label.add_theme_font_size_override("font_size", 28)
	name_label.text = label_text
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(name_label)
	return button


## The row for [param code] if it is showing.
func get_row(code: String) -> Button:
	var button: Button = _rows.get(code)
	return button if button != null and button.visible else null


func set_search(text: String) -> void:
	_search.text = text
	_filter()
