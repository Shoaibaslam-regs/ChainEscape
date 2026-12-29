class_name CreditsPage
extends Control
## Settings → Privacy & credits: the "Share usage data" switch (Analytics), then who made the music, sounds, fonts, flags
## and the engine, each with its licence (the full text opens under "Show
## licence"; the MIT and OFL licences ask for it to ship with the game).

signal back_requested

## [title, made by, licence, full text: a res:// file, "engine" or "parts"].
const ENTRIES: Array[Array] = [
	["Music", "\"November Snow\" by cynicmusic", "CC0 · OpenGameArt.org", ""],
	["Sounds", "Swishes Sound Pack, and chain, lock and effect recordings by OpenGameArt.org artists", "CC0 · OpenGameArt.org", ""],
	["Font · Cairo", "The Cairo Project Authors", "SIL Open Font License 1.1", "res://assets/fonts/OFL.txt"],
	["Font · Outfit", "The Outfit Project Authors", "SIL Open Font License 1.1", "res://assets/fonts/OFL-Outfit.txt"],
	["Flags", "flag-icons by Panayiotis Lipiridis", "MIT License", "res://assets/flags/LICENSE_flag-icons.txt"],
	["Game engine", "Godot Engine (godotengine.org)", "MIT License", "engine"],
	["Engine parts", "Libraries inside Godot, such as FreeType: portions of this software are copyright © The FreeType Project (freetype.org). All rights reserved.", "Their own licences", "parts"],
]

var _scroll: ScrollContainer
var _holder: Control
var _canvas: Control
var _list: VBoxContainer
var _back: Button
var _toggles: Array[Button] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var background := (load("res://scenes/ui/screen_background.tscn") as PackedScene).instantiate() as Control
	background.name = "PageBackground"
	add_child(background)
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 14
	add_child(_scroll)
	_holder = Control.new()
	_holder.mouse_filter = Control.MOUSE_FILTER_PASS
	_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_holder)
	_canvas = Control.new()
	_canvas.name = "Page"
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(_canvas)
	_back = DesignKit.back_button("CreditsBack")
	_back.pressed.connect(back_requested.emit)
	DesignKit.place(_back, 16, 18, 46, 46, _canvas)
	DesignKit.line(DesignKit.text("Privacy & credits", 900, 26, DesignKit.INK), 76, 18, 290, 46, _canvas)
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override("separation", roundi(DesignKit.px(10)))
	DesignKit.place(_list, 16, 82, 358, 10, _canvas)
	for entry: Array in ENTRIES:
		_list.add_child(_card(entry))
	var thanks := DesignKit.text("Thank you to everyone who shares their work.", 700, 12, DesignKit.MUTED)
	thanks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	thanks.custom_minimum_size.y = DesignKit.px(40)
	thanks.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_list.add_child(thanks)
	# Measured again whenever the content changes (a licence shown or
	# hidden, wrapped text settling), so the page never scrolls past its end.
	_list.minimum_size_changed.connect(_queue_fit)
	resized.connect(_queue_fit)
	_fit()


## The first card: [param row] (Settings' "Share usage data" switch, saved
## by Settings), with what it means under it.
func add_privacy(row: Control) -> void:
	var block := Control.new()
	block.name = "Privacy"
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.custom_minimum_size = Vector2(DesignKit.px(358), DesignKit.px(112))
	var card := DesignKit.panel(DesignKit.box(DesignKit.CARD_TOP, DesignKit.EDGE, 18))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	DesignKit.place(card, 0, 0, 358, 64, block)
	card.add_child(row)
	row.position.y = DesignKit.px(4)
	var words := DesignKit.text("Helps us find hard levels and fix crashes. Never your name, photo, e-mail or location. Off: nothing is sent.", 700, 12, DesignKit.MUTED)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_constant_override("line_spacing", roundi(DesignKit.px(-5)))
	DesignKit.place(words, 8, 70, 342, 40, block)
	_list.add_child(block)
	_list.move_child(block, 0)


func get_entry_titles() -> PackedStringArray:
	var titles := PackedStringArray()
	for entry: Array in ENTRIES:
		titles.append(entry[0])
	return titles


## The "Show licence" buttons, in ENTRIES order (null where none).
func get_licence_buttons() -> Array[Button]:
	return _toggles


func get_back_button() -> Button:
	return _back


var _fit_queued := false


func _queue_fit() -> void:
	if _fit_queued:
		return
	_fit_queued = true
	_fit.call_deferred()


func _fit() -> void:
	_fit_queued = false
	if _canvas == null or size.x <= 0.0:
		return
	var fit := DesignKit.fit_of(size.x)
	_canvas.scale = Vector2(fit, fit)
	_canvas.position.x = (size.x - DesignKit.px(DesignKit.WIDTH) * fit) * 0.5
	# 0 is below the list's minimum: it shrinks to exactly its content.
	_list.size = Vector2(DesignKit.px(358), 0.0)
	var height := _list.position.y + _list.size.y + DesignKit.px(24)
	_canvas.size = Vector2(DesignKit.px(DesignKit.WIDTH), height)
	_holder.custom_minimum_size = Vector2(0, height * fit)


func _card(entry: Array) -> Control:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := DesignKit.box(DesignKit.CARD_TOP, DesignKit.EDGE, 18)
	style.content_margin_left = DesignKit.px(16)
	style.content_margin_right = DesignKit.px(16)
	style.content_margin_top = DesignKit.px(12)
	style.content_margin_bottom = DesignKit.px(12)
	card.add_theme_stylebox_override("panel", style)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", roundi(DesignKit.px(3)))
	card.add_child(rows)
	rows.add_child(DesignKit.text(entry[0], 900, 15, DesignKit.INK))
	var who := DesignKit.text(entry[1], 700, 12, DesignKit.MUTED)
	who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	who.add_theme_constant_override("line_spacing", roundi(DesignKit.px(-5)))
	rows.add_child(who)
	rows.add_child(DesignKit.text(entry[2], 800, 12, DesignKit.KICKER))
	var source: String = entry[3]
	if source.is_empty():
		_toggles.append(null)
		return card
	var full := DesignKit.text("", 600, 10.5, DesignKit.MUTED)
	full.name = "LicenceText"
	full.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	full.add_theme_constant_override("line_spacing", roundi(DesignKit.px(-5)))
	full.visible = false
	var show := DesignKit.button("ShowLicence", StyleBoxEmpty.new())
	show.alignment = HORIZONTAL_ALIGNMENT_LEFT
	show.text = "Show licence"
	show.add_theme_font_override("font", GameTheme.font(800))
	show.add_theme_font_size_override("font_size", roundi(DesignKit.px(12)))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		show.add_theme_color_override(state, DesignKit.pick(DesignKit.CREAM_INK))
	show.custom_minimum_size.y = DesignKit.px(30)
	show.pressed.connect(func() -> void:
		# Filled on first open: the engine's own texts are long.
		if full.text.is_empty():
			full.text = licence_text(source)
		full.visible = not full.visible
		show.text = "Hide licence" if full.visible else "Show licence")
	rows.add_child(show)
	rows.add_child(full)
	_toggles.append(show)
	return card


## The full licence for [param source] (a res:// file, "engine" or "parts").
static func licence_text(source: String) -> String:
	match source:
		"engine":
			return _flow(Engine.get_license_text())
		"parts":
			var licences: Dictionary = Engine.get_license_info()
			var used: Dictionary = {}
			var lines := PackedStringArray()
			for part: Dictionary in Engine.get_copyright_info():
				for piece: Dictionary in part["parts"]:
					var copyright := ", ".join(piece["copyright"])
					lines.append("%s · %s · © %s" % [part["name"], piece["license"], copyright])
					for name: String in String(piece["license"]).replace("(", " ").replace(")", " ").replace(" or ", " ").replace(" and ", " ").split(" ", false):
						if licences.has(name):
							used[name] = true
			for name: String in used.keys():
				lines.append("\n— %s —\n%s" % [name, _flow(String(licences[name]))])
			return "\n".join(lines)
	return _flow(FileAccess.get_file_as_string(source))


## Licence files break their lines at a fixed width: each paragraph flows
## as one line here (the label wraps it to the screen).
static func _flow(text: String) -> String:
	var paragraphs := PackedStringArray()
	for paragraph: String in text.replace("\r", "").strip_edges().split("\n\n"):
		var words := " ".join(paragraph.split("\n")).strip_edges()
		if not words.is_empty():
			paragraphs.append(words)
	return "\n".join(paragraphs)
