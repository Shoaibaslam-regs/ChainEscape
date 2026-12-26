class_name RewardsScreen
extends Control
## The Vault's Rewards (Figma page "VAULT REWARDS PREVIEW"): every prize a
## chest can hold, found or not, to browse and preview. Opened over the
## Vault (its COLLECTION row's SEE ALL, or a tap on a prize tile).
##
## GALLERY: the crown header, a summary card (a shimmering chest, how many
## rewards are found, a bar, and a count per rarity), category tabs, then
## each kind's cards in a 3-column grid. A card's edge is its rarity's
## colour (no rarity words); in use: a gold edge and tick; new: the gift
## box; not found yet: dimmed with a padlock.
## SHOWCASE (tap a card), one layout for every reward: the rarity ribbon,
## the reward large and clear in a soft glow (live when it moves or shines,
## found or not), ‹ › (or a swipe)
## through the rewards, its kind and name, the Vault's 3D prize stage, and
## one button: EQUIP / IN USE, or OPEN CHEST (back to the Vault).
## Like the Vault, it shows no odds and never hints at what comes next.
## Built in code, light and dark from the shared Palette.

signal closed
## OPEN CHEST on a reward not found yet: back to the Vault.
signal open_chest_requested
## A reward was equipped (the profile changed).
signal equipped

const BACKGROUND := preload("res://scenes/ui/screen_background.tscn")
const PEDESTAL := preload("res://assets/vault/prize_stage.png")
const LOCK_ICON := preload("res://assets/icons/stat_lock.svg")
const CHECK_ICON := preload("res://assets/icons/check.svg")
const STAR_ICON := preload("res://assets/icons/star_full.svg")
const BACK_ICON := preload("res://assets/icons/back.svg")
const NEXT_ICON := preload("res://assets/icons/chevron_right.svg")

const COLUMNS := 3
const CARD_HEIGHT := 236.0
## The tabs: label and the kind they show ("" = all).
const TABS: Array[Array] = [["ALL", ""], ["TITLES", VaultTrack.KIND_TITLE], ["TRAILS", VaultTrack.KIND_TRAIL],
	["CHAINS", VaultTrack.KIND_SKIN], ["PLATES", VaultTrack.KIND_PLATE], ["LOCK BREAKS", VaultTrack.KIND_BREAK],
	["FRAMES", VaultTrack.KIND_FRAME]]
const SECTIONS: Dictionary[String, String] = {VaultTrack.KIND_TITLE: "TITLES", VaultTrack.KIND_TRAIL: "EXIT TRAILS",
	VaultTrack.KIND_SKIN: "CHAIN SKINS", VaultTrack.KIND_PLATE: "NAME PLATES", VaultTrack.KIND_BREAK: "LOCK BREAKS",
	VaultTrack.KIND_BACKGROUND: "BACKGROUNDS", VaultTrack.KIND_FRAME: "CREST FRAMES"}
const KIND_WORDS: Dictionary[String, String] = {VaultTrack.KIND_TITLE: "TITLE", VaultTrack.KIND_TRAIL: "EXIT TRAIL",
	VaultTrack.KIND_SKIN: "CHAIN SKIN", VaultTrack.KIND_PLATE: "NAME PLATE", VaultTrack.KIND_BREAK: "LOCK BREAK",
	VaultTrack.KIND_BACKGROUND: "BOARD BACKGROUND", VaultTrack.KIND_FRAME: "CREST FRAME"}
## A horizontal swipe this long steps to the next reward.
const SWIPE := 90.0

var _owned := PackedStringArray()
var _profile: ProfileStore
var _chests: int = 0
var _filter: String = ""
## The rewards the showcase steps through, and which one it shows.
var _list: Array[Dictionary] = []
var _index: int = -1
## Opened straight on one reward (a Vault tile): back closes it all.
var _direct := false

var _gallery := Control.new()
var _summary_count := Label.new()
var _summary_bar := ProgressBar.new()
var _summary_chips := HFlowContainer.new()
var _summary_chest := VaultChest.new()
var _shimmer: Tween
var _tabs := HBoxContainer.new()
var _sections := VBoxContainer.new()
var _gallery_scroll := ScrollContainer.new()

var _showcase := Control.new()
var _position := Label.new()
var _stage := Control.new()
var _art := VaultIcon.new()
## The reward on the stage (its still art and live piece), slid as a
## carousel when stepping; the outgoing one slides away as a ghost.
var _slide := Control.new()
var _ghost: Control
var _carousel: Tween
const SLIDE_SECONDS := 0.38
var _ribbon := Control.new()
var _name := Label.new()
var _kind_icon := Control.new()
var _kind := Label.new()
var _action := Button.new()
var _action_badge := Control.new()
var _action_count := Label.new()
var _dots := Control.new()
## Styles that follow light / dark (refreshed on open).
var _count_box := StyleBoxFlat.new()
var _round_boxes: Array[StyleBoxFlat] = []
var _action_tick := TextureRect.new()
var _drag_from := Vector2.ZERO
## The showcase's rows, rearranged per state (found / not found yet).
var _column: VBoxContainer
var _top := HBoxContainer.new()
var _kind_row := HBoxContainer.new()
var _glow := TextureRect.new()
## A soft golden halo rising off the prize stage, gently animated.
var _rays := RewardRays.new()
## The light coming out of the stage's mouth, in front of the stage.
var _rays_front := RewardRays.new()
## Found: the reward itself, live (a trail flying, a lock breaking, a frame
## or plate shining), in place of its still art.
var _hero := Control.new()
## Found: the pedestal stands alone under the name.
var _floor := TextureRect.new()
var _floor_gap := Control.new()
## Found: air between the top bar and the ribbon.
var _ribbon_gap := Control.new()
var _previous: Button
var _next: Button
var _dragging := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	add_child(BACKGROUND.instantiate())
	_build_gallery()
	_build_showcase()


## Shows the rewards: [param owned] the prizes found, [param profile] what
## is worn, [param chests] chests waiting. [param focus_id]: open straight
## on that reward's showcase.
func open(owned: PackedStringArray, profile: ProfileStore, chests: int, focus_id: String = "") -> void:
	_owned = owned
	_profile = profile
	_chests = chests
	_filter = ""
	_restyle()
	_fill_gallery()
	show()
	_start_shimmer()
	if not focus_id.is_empty():
		_direct = true
		_list = VaultTrack.collection()
		for index: int in _list.size():
			if String(_list[index]["id"]) == focus_id:
				_show_reward(index)
				return
	_direct = false
	_showcase.hide()
	_gallery.show()


func _restyle() -> void:
	_count_box.bg_color = Color(Palette.TEXT, 0.06)
	for box: StyleBoxFlat in _round_boxes:
		box.bg_color = Color.WHITE if Palette.is_light else Palette.SOFT_BUTTON
	_name.add_theme_color_override("font_color", Palette.TEXT)


func close() -> void:
	if _shimmer != null and _shimmer.is_valid():
		_shimmer.kill()
	if visible:
		hide()
		closed.emit()


## Android back: the showcase goes back to the gallery (or closes when it
## was opened straight from the Vault), the gallery closes.
func handle_back() -> bool:
	if _showcase.visible and not _direct:
		_back_to_gallery()
	else:
		close()
	return true


func get_rays() -> RewardRays:
	return _rays


func is_showcase_open() -> bool:
	return visible and _showcase.visible


func get_showcase_name() -> String:
	return _name.text


## Whether the showcase plays the reward live in its own spot.
func is_reward_live() -> bool:
	return _hero.get_child_count() > 0 and not _art.visible


func get_action_button() -> Button:
	return _action


## Gallery cards: [code]{id: card}[/code].
func get_cards() -> Dictionary[String, Button]:
	var cards: Dictionary[String, Button] = {}
	for node: Node in _sections.find_children("Card_*", "Button", true, false):
		cards[String(node.get_meta("id"))] = node as Button
	return cards


func get_summary_text() -> String:
	return _summary_count.text


# --- Gallery -------------------------------------------------------------------

func _build_gallery() -> void:
	_gallery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gallery.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_gallery)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 18)
	_gallery.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	margin.add_child(column)
	var header := CrownHeader.new("Rewards")
	header.back_button.pressed.connect(close)
	column.add_child(header)
	column.add_child(_build_summary())
	# The tabs scroll sideways.
	var tab_scroll := ScrollContainer.new()
	tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	tab_scroll.scroll_deadzone = 14
	tab_scroll.custom_minimum_size = Vector2(0, 62)
	column.add_child(tab_scroll)
	_tabs.add_theme_constant_override("separation", 12)
	tab_scroll.add_child(_tabs)
	for pair: Array in TABS:
		var tab := Button.new()
		tab.name = "Tab_" + (String(pair[1]) if not String(pair[1]).is_empty() else "all")
		tab.set_meta("kind", pair[1])
		tab.custom_minimum_size = Vector2(0, 56)
		tab.add_theme_font_override("font", GameTheme.font(900))
		tab.add_theme_font_size_override("font_size", 19)
		PopupStyle.tap_in_scroll(tab, tab_scroll, _choose_tab.bind(String(pair[1])))
		_tabs.add_child(tab)
	# The cards (drag to scroll, no bar).
	_gallery_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_gallery_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_gallery_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_gallery_scroll.scroll_deadzone = 14
	column.add_child(_gallery_scroll)
	_sections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sections.add_theme_constant_override("separation", 14)
	_gallery_scroll.add_child(_sections)
	var hint := Label.new()
	hint.theme_type_variation = &"CaptionLabel"
	hint.add_theme_font_size_override("font_size", 22)
	hint.text = "Tap a reward to preview it"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)


## The summary card: the chest (a shine sweeping over it), "26 of 29
## rewards found", a gold bar and a count per rarity.
func _build_summary() -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", PremiumCard.box(PremiumCard.Kind.CARD, 22.0, 18.0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	_summary_chest.view = VaultChest.CLOSED_BOX
	_summary_chest.custom_minimum_size = Vector2(170, 112)
	_summary_chest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_summary_chest)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 10)
	row.add_child(side)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	side.add_child(line)
	line.add_child(_icon(STAR_ICON, 30, Palette.GOLD))
	_summary_count.add_theme_font_override("font", GameTheme.font(800))
	_summary_count.add_theme_font_size_override("font_size", 26)
	_summary_count.add_theme_color_override("font_color", Palette.TEXT)
	line.add_child(_summary_count)
	_summary_bar.custom_minimum_size = Vector2(0, 14)
	_summary_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Palette.GOLD
	fill.set_corner_radius_all(7)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(Palette.TEXT, 0.1)
	back.set_corner_radius_all(7)
	_summary_bar.add_theme_stylebox_override("fill", fill)
	_summary_bar.add_theme_stylebox_override("background", back)
	side.add_child(_summary_bar)
	_summary_chips.add_theme_constant_override("h_separation", 14)
	_summary_chips.add_theme_constant_override("v_separation", 2)
	side.add_child(_summary_chips)
	return card


## The chest's gem glints and a shine passes over it, every few seconds.
func _start_shimmer() -> void:
	if _shimmer != null and _shimmer.is_valid():
		_shimmer.kill()
	_summary_chest.gem_glow = 0.7
	_shimmer = create_tween().set_loops()
	_shimmer.tween_property(_summary_chest, "glints", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	_shimmer.parallel().tween_property(_summary_chest, "gem_glow", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	_shimmer.tween_property(_summary_chest, "glints", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	_shimmer.parallel().tween_property(_summary_chest, "gem_glow", 0.6, 0.9).set_trans(Tween.TRANS_SINE)
	_shimmer.tween_interval(1.6)


func _fill_gallery() -> void:
	var all := VaultTrack.collection()
	var found := 0
	for entry: Dictionary in all:
		if _owned.has(entry["id"]):
			found += 1
	_summary_count.text = "%d of %d rewards found" % [found, all.size()]
	_summary_bar.max_value = all.size()
	_summary_bar.value = found
	for child: Node in _summary_chips.get_children():
		child.queue_free()
	for rarity: String in [VaultTrack.COMMON, VaultTrack.RARE, VaultTrack.LEGENDARY, VaultTrack.MYTHIC]:
		var have := 0
		var total := 0
		for entry: Dictionary in all:
			if entry["rarity"] == rarity:
				total += 1
				if _owned.has(entry["id"]):
					have += 1
		_summary_chips.add_child(_rarity_chip(rarity, "%s %d/%d" % [VaultTrack.RARITY_NAMES[rarity], have, total]))
	for tab: Node in _tabs.get_children():
		var kind := String(tab.get_meta("kind"))
		var have := 0
		var total := 0
		for entry: Dictionary in all:
			if kind.is_empty() or entry["kind"] == kind:
				total += 1
				if _owned.has(entry["id"]):
					have += 1
		var label := String(TABS[tab.get_index()][0])
		(tab as Button).text = "%s  %d/%d" % [label, have, total]
	_style_tabs()
	_fill_sections()


## A rarity's count in the summary: just small text in its rarity's colour
## (a touch deeper on the light theme, so it stays readable on white).
func _rarity_chip(rarity: String, text: String) -> Control:
	var color: Color = VaultTrack.RARITY_COLORS[rarity]
	var label := Label.new()
	label.name = "Rarity_" + rarity
	label.add_theme_font_override("font", GameTheme.font(800))
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", color.darkened(0.22) if Palette.is_light else color)
	label.text = text
	return label


func _choose_tab(kind: String) -> void:
	_filter = kind
	_style_tabs()
	_fill_sections()
	_gallery_scroll.scroll_vertical = 0


## The active tab is the gold pill, the others cream (as in Settings).
func _style_tabs() -> void:
	for node: Node in _tabs.get_children():
		var tab := node as Button
		var active := String(tab.get_meta("kind")) == _filter
		if active:
			PopupStyle.style_primary(tab)
		else:
			PopupStyle.style_secondary(tab)
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			tab.add_theme_color_override(state, Palette.GOLD_INK if active else Palette.TEXT)


func _fill_sections() -> void:
	for child: Node in _sections.get_children():
		_sections.remove_child(child)
		child.queue_free()
	for kind: String in SECTIONS:
		if not _filter.is_empty() and kind != _filter:
			continue
		var entries: Array[Dictionary] = []
		var have := 0
		for entry: Dictionary in VaultTrack.collection():
			if entry["kind"] == kind:
				entries.append(entry)
				if _owned.has(entry["id"]):
					have += 1
		if entries.is_empty():
			continue
		var heading := HBoxContainer.new()
		heading.add_theme_constant_override("separation", 10)
		var words := Label.new()
		words.theme_type_variation = &"OverlineLabel"
		words.add_theme_font_size_override("font_size", 20)
		words.add_theme_color_override("font_color", Palette.TEXT_SECONDARY)
		words.text = SECTIONS[kind]
		heading.add_child(words)
		var count := Label.new()
		count.theme_type_variation = &"OverlineLabel"
		count.add_theme_font_size_override("font_size", 20)
		count.add_theme_color_override("font_color", Palette.for_mode(Palette.GOLD))
		count.text = "%d/%d" % [have, entries.size()]
		heading.add_child(count)
		_sections.add_child(heading)
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 16)
		_sections.add_child(grid)
		for entry: Dictionary in entries:
			grid.add_child(_make_card(entry))
	# Room below the last row.
	var foot := Control.new()
	foot.custom_minimum_size = Vector2(0, 12)
	_sections.add_child(foot)


## A reward card: its icon and name; the edge in its rarity's colour.
func _make_card(entry: Dictionary) -> Button:
	var id := String(entry["id"])
	var found := _owned.has(id)
	var in_use := found and _in_use(entry)
	var rarity: Color = VaultTrack.RARITY_COLORS[entry["rarity"]]
	var card := Button.new()
	card.name = "Card_" + id
	card.set_meta("id", id)
	card.custom_minimum_size = Vector2(0, CARD_HEIGHT)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := StyleBoxFlat.new()
	box.bg_color = Color.WHITE if Palette.is_light else Palette.SURFACE
	if in_use:
		box.bg_color = box.bg_color.lerp(Palette.GOLD, 0.12)
	box.border_color = Palette.GOLD if in_use else Color(rarity, 1.0 if found else 0.45)
	box.set_border_width_all(5 if in_use else 3)
	box.set_corner_radius_all(24)
	box.anti_aliasing = true
	var pressed := box.duplicate() as StyleBoxFlat
	pressed.bg_color = box.bg_color.darkened(0.05)
	for state: String in ["normal", "hover", "focus", "disabled"]:
		card.add_theme_stylebox_override(state, box)
	card.add_theme_stylebox_override("pressed", pressed)
	PopupStyle.tap_in_scroll(card, _gallery_scroll, _open_card.bind(id))
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_top = 18
	column.offset_bottom = -16
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var icon := VaultIcon.new()
	icon.entry = entry
	icon.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not found:
		icon.modulate = Color(1, 1, 1, 0.35) if Palette.is_light else Color(0.6, 0.6, 0.66, 0.45)
	column.add_child(icon)
	var label := Label.new()
	label.add_theme_font_override("font", GameTheme.font(800))
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Palette.TEXT if found else Color(Palette.TEXT_SECONDARY, 0.8))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.text = String(entry["name"])
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(label)
	if in_use:
		card.add_child(_corner_tick())
	elif not found:
		var lock := _icon(LOCK_ICON, 28, Palette.TEXT_SECONDARY)
		lock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		lock.offset_left = -44
		lock.offset_right = -14
		lock.offset_top = 14
		lock.offset_bottom = 44
		card.add_child(lock)
	elif GiftBadge.is_new(id):
		GiftBadge.attach(card, 40.0, true)
	return card


## The gold tick on a card's top right corner (as in Settings).
static func _corner_tick() -> Control:
	var tick := Control.new()
	tick.name = "Tick"
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tick.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tick.draw.connect(func() -> void:
		var center := Vector2(-26, 26)
		Stamp.draw_disc(tick, center, 17.0, Palette.GOLD_DARK)
		Stamp.draw_disc(tick, center, 15.0, Palette.GOLD)
		tick.draw_texture_rect(CHECK_ICON, Rect2(center - Vector2.ONE * 10.0, Vector2.ONE * 20.0), false))
	return tick


func _open_card(id: String) -> void:
	_list = []
	for entry: Dictionary in VaultTrack.collection():
		if _filter.is_empty() or entry["kind"] == _filter:
			_list.append(entry)
	for index: int in _list.size():
		if String(_list[index]["id"]) == id:
			_show_reward(index)
			return


func _back_to_gallery() -> void:
	_showcase.hide()
	_fill_gallery()
	_gallery.show()


# --- Showcase ------------------------------------------------------------------

func _build_showcase() -> void:
	_showcase.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_showcase.hide()
	_showcase.gui_input.connect(_on_showcase_input)
	add_child(_showcase)
	var backdrop := BACKGROUND.instantiate()
	_showcase.add_child(backdrop)
	_rays.name = "Rays"
	_rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_showcase.add_child(_rays)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 22)
	_showcase.add_child(margin)
	_rays_front.name = "RaysFront"
	_rays_front.front = true
	_rays_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_showcase.add_child(_rays_front)
	var column := VBoxContainer.new()
	_column = column
	column.add_theme_constant_override("separation", 12)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	# Top: back, and the position (6 / 29).
	var top := _top
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	var back := Button.new()
	back.name = "ShowcaseBack"
	back.custom_minimum_size = Vector2.ONE * CrownHeader.BUTTON_SIDE
	back.theme_type_variation = &"IconButton"
	back.icon = BACK_ICON
	back.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.expand_icon = true
	back.pressed.connect(handle_back)
	top.add_child(back)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(gap)
	var count := PanelContainer.new()
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var count_box := _count_box
	count_box.bg_color = Color(Palette.TEXT, 0.06)
	count_box.border_color = Color(Palette.GOLD, 0.45)
	count_box.set_border_width_all(2)
	count_box.set_corner_radius_all(26)
	count_box.content_margin_left = 22
	count_box.content_margin_right = 22
	count_box.content_margin_top = 6
	count_box.content_margin_bottom = 6
	count.add_theme_stylebox_override("panel", count_box)
	_position.add_theme_font_override("font", GameTheme.font(800))
	_position.add_theme_font_size_override("font_size", 22)
	_position.add_theme_color_override("font_color", Palette.TEXT_SECONDARY)
	count.add_child(_position)
	top.add_child(count)

	# The stage: the reward glowing, ‹ ›.
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.custom_minimum_size = Vector2(0, 440)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_stage)
	var glow := _glow
	glow.name = "Glow"
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 0.93, 0.62, 0.38))
	gradient.set_color(1, Color(1.0, 0.85, 0.4, 0.0))
	var glow_texture := GradientTexture2D.new()
	glow_texture.gradient = gradient
	glow_texture.fill = GradientTexture2D.FILL_RADIAL
	glow_texture.fill_from = Vector2(0.5, 0.5)
	glow_texture.fill_to = Vector2(0.5, 1.0)
	glow.texture = glow_texture
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# No halo behind the reward: its light rises from the stage (RewardRays).
	glow.visible = false
	_stage.add_child(glow)
	_slide.name = "Slide"
	_slide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_slide)
	_slide.add_child(_art)
	_hero.name = "Hero"
	_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slide.add_child(_hero)
	_previous = _round_button("PreviousButton", true)
	_previous.pressed.connect(_step.bind(-1))
	_stage.add_child(_previous)
	_next = _round_button("NextButton", false)
	_next.pressed.connect(_step.bind(1))
	_stage.add_child(_next)
	_stage.resized.connect(_layout_stage)

	# The rarity ribbon, the name and its kind.
	_ribbon.custom_minimum_size = Vector2(0, 58)
	_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon.draw.connect(_draw_ribbon)
	column.add_child(_ribbon)
	_name.add_theme_font_override("font", GameTheme.font(900))
	_name.add_theme_font_size_override("font_size", 58)
	_name.add_theme_color_override("font_color", Palette.TEXT)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_name)
	var kind_row := _kind_row
	kind_row.alignment = BoxContainer.ALIGNMENT_CENTER
	kind_row.add_theme_constant_override("separation", 10)
	kind_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(kind_row)
	_kind_icon.custom_minimum_size = Vector2(28, 28)
	_kind_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kind_icon.draw.connect(func() -> void:
		var c := Vector2(14, 14)
		if bool(_kind_icon.get_meta("found", false)):
			Stamp.draw_disc(_kind_icon, c, 13.0, Palette.GOLD_DARK)
			Stamp.draw_disc(_kind_icon, c, 11.5, Palette.GOLD)
			_kind_icon.draw_texture_rect(CHECK_ICON, Rect2(c - Vector2.ONE * 8.0, Vector2.ONE * 16.0), false)
		else:
			_kind_icon.draw_texture_rect(LOCK_ICON, Rect2(Vector2(2, 1), Vector2(24, 24)), false, Palette.TEXT_SECONDARY))
	_kind_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kind_row.add_child(_kind_icon)
	_kind.theme_type_variation = &"OverlineLabel"
	_kind.add_theme_font_size_override("font_size", 21)
	kind_row.add_child(_kind)

	# The pedestal on its own under the name, then a breath.
	_floor.name = "Floor"
	_floor.texture = PEDESTAL
	_floor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_floor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_floor.custom_minimum_size = Vector2(0, 310)
	_floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_floor)
	_floor_gap.custom_minimum_size = Vector2(0, 70)
	_floor_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_floor_gap)
	_ribbon_gap.custom_minimum_size = Vector2(0, 140)
	_ribbon_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_ribbon_gap)

	# The one button, and where we are among the rewards.
	_action.name = "RewardActionButton"
	_action.custom_minimum_size = Vector2(0, 92)
	_action.add_theme_font_override("font", GameTheme.font(900))
	_action.add_theme_font_size_override("font_size", 32)
	_action.pressed.connect(_on_action)
	column.add_child(_action)
	# The chests waiting, a red count beside OPEN CHEST.
	_action_badge.size = Vector2(44, 44)
	_action_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action_badge.draw.connect(func() -> void: _action_badge.draw_circle(Vector2(22, 22), 22.0, Palette.CORAL))
	_action.add_child(_action_badge)
	_action_count.add_theme_font_override("font", GameTheme.font(900))
	_action_count.add_theme_font_size_override("font_size", 22)
	_action_count.add_theme_color_override("font_color", Color.WHITE)
	_action_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_action_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_action_count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_action_badge.add_child(_action_count)
	_action_tick.texture = CHECK_ICON
	_action_tick.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_action_tick.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_action_tick.size = Vector2(32, 32)
	_action_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action.add_child(_action_tick)
	_action.resized.connect(_place_action_badge)
	_dots.custom_minimum_size = Vector2(0, 22)
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	column.add_child(_dots)
	_order_rows()


## One layout for every reward, found or not: its name at the top, the
## reward glowing in rays that rise from the pedestal, its kind just above
## the pedestal, the rarity ribbon under it, then the button.
func _order_rows() -> void:
	var order: Array[Control] = [_top, _name, _stage, _kind_row, _floor, _ribbon, _ribbon_gap, _action, _dots]
	for index: int in order.size():
		_column.move_child(order[index], index)
	_floor_gap.visible = false
	_name.custom_minimum_size = Vector2(0, 84)
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ribbon_gap.custom_minimum_size = Vector2(0, 56)
	_floor.resized.connect(_place_rays)
	_stage.resized.connect(_place_rays)


## The rays start just inside the pedestal's top (so it hides their point)
## and reach up just past the reward.
func _place_rays() -> void:
	var texture := _floor.texture
	if texture == null or _floor.size.y <= 0.0:
		return
	var art := texture.get_size()
	var fit := minf(_floor.size.x / art.x, _floor.size.y / art.y)
	var drawn := art * fit
	var floor_rect := Rect2(_floor.global_position + (_floor.size - drawn) * 0.5, drawn)
	var to_local := _rays.get_global_transform().affine_inverse()
	var start := to_local * Vector2(floor_rect.get_center().x, floor_rect.position.y + drawn.y * 0.24)
	var top := to_local * _stage.global_position
	for rays: RewardRays in [_rays, _rays_front]:
		rays.origin = start
		# Shorter than the stage is tall: the light ends just above the reward.
		rays.reach = maxf(start.y - top.y, 100.0) * 0.62
		rays.mouth = drawn.x * 0.31


func _layout_stage() -> void:
	var w := _stage.size.x
	var h := _stage.size.y
	_slide.size = _stage.size
	_slide.pivot_offset = _slide.size * 0.5
	# The reward a little small, floating just above the stage's light.
	var art_side := minf(h * 0.56, w * 0.42)
	var art_center := Vector2(w * 0.5, h * 0.6)
	_glow.size = Vector2.ONE * art_side * 1.75
	_glow.position = art_center - _glow.size * 0.5
	_art.size = Vector2.ONE * art_side
	_art.position = art_center - _art.size * 0.5
	# The live reward has the stage between ‹ and ›.
	var inset := _previous.size.x + 8.0
	_hero.size = Vector2(w - inset * 2.0, minf(art_side * 1.15, h))
	_hero.position = Vector2(inset, art_center.y - _hero.size.y * 0.5)
	_previous.position = Vector2(0, art_center.y - _previous.size.y * 0.5)
	_next.position = Vector2(w - _next.size.x, art_center.y - _next.size.y * 0.5)


func _round_button(node_name: String, left: bool) -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = Vector2(76, 76)
	button.size = Vector2(76, 76)
	var box := StyleBoxFlat.new()
	box.bg_color = Color.WHITE if Palette.is_light else Palette.SOFT_BUTTON
	box.border_color = Palette.GOLD
	box.set_border_width_all(3)
	box.set_corner_radius_all(38)
	_round_boxes.append(box)
	box.anti_aliasing = true
	for state: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, box)
	var arrow := TextureRect.new()
	arrow.texture = NEXT_ICON
	arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arrow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	arrow.modulate = Palette.GOLD_DARK
	arrow.flip_h = left
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		arrow.set("offset_" + side, 22.0 if side in ["left", "top"] else -22.0)
	button.add_child(arrow)
	return button


func _show_reward(index: int) -> void:
	_index = clampi(index, 0, _list.size() - 1)
	var entry := _list[_index]
	var id := String(entry["id"])
	var found := _owned.has(id)
	if found:
		GiftBadge.seen(id)
	_gallery.hide()
	_showcase.show()
	_position.text = "%d / %d" % [_index + 1, _list.size()]
	_art.entry = entry
	_ribbon.set_meta("rarity", String(entry["rarity"]))
	_ribbon.queue_redraw()
	_name.text = String(entry["name"])
	_name.add_theme_color_override("font_color", Palette.TEXT)
	_kind.text = KIND_WORDS.get(String(entry["kind"]), "")
	_kind.add_theme_color_override("font_color", Palette.for_mode(Palette.GOLD_DARK) if found else Palette.TEXT_SECONDARY)
	_kind_icon.set_meta("found", found)
	_kind_icon.queue_redraw()
	_rays.strength = 1.0 if found else 0.6
	_rays_front.strength = _rays.strength
	_place_rays.call_deferred()
	_refresh_action()
	_build_live()
	_dots.queue_redraw()


func _step(by: int) -> void:
	if _list.is_empty():
		return
	_finish_carousel()
	# The reward on show becomes a ghost that slides out; the next one
	# slides in from the other side (a carousel).
	_ghost = Control.new()
	_ghost.name = "Ghost"
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.size = _slide.size
	_ghost.pivot_offset = _slide.pivot_offset
	_stage.add_child(_ghost)
	_stage.move_child(_ghost, _slide.get_index())
	if _art.visible:
		var still := VaultIcon.new()
		still.entry = _art.entry
		still.position = _art.position
		still.size = _art.size
		_ghost.add_child(still)
	else:
		var live := Control.new()
		live.mouse_filter = Control.MOUSE_FILTER_IGNORE
		live.position = _hero.position
		live.size = _hero.size
		_ghost.add_child(live)
		for child: Node in _hero.get_children():
			child.reparent(live, false)
	_show_reward(posmod(_index + by, _list.size()))
	var travel := _stage.size.x * 0.75 * signf(by)
	_slide.position.x = travel
	_slide.modulate.a = 0.0
	_slide.scale = Vector2.ONE * 0.86
	_name.modulate.a = 0.0
	_carousel = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_carousel.tween_property(_ghost, "position:x", -travel, SLIDE_SECONDS)
	_carousel.tween_property(_ghost, "scale", Vector2.ONE * 0.86, SLIDE_SECONDS)
	_carousel.tween_property(_ghost, "modulate:a", 0.0, SLIDE_SECONDS * 0.7)
	_carousel.tween_property(_slide, "position:x", 0.0, SLIDE_SECONDS)
	_carousel.tween_property(_slide, "scale", Vector2.ONE, SLIDE_SECONDS)
	_carousel.tween_property(_slide, "modulate:a", 1.0, SLIDE_SECONDS * 0.8)
	_carousel.tween_property(_name, "modulate:a", 1.0, SLIDE_SECONDS)
	_carousel.chain().tween_callback(_finish_carousel)


## Ends a slide at once (a quick second tap, or the slide done).
func _finish_carousel() -> void:
	if _carousel != null and _carousel.is_valid():
		_carousel.kill()
	_carousel = null
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	_slide.position.x = 0.0
	_slide.scale = Vector2.ONE
	_slide.modulate.a = 1.0
	_name.modulate.a = 1.0


func _on_showcase_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag_from = event.position
			_dragging = true
		elif _dragging:
			_dragging = false
			var moved: Vector2 = event.position - _drag_from
			if absf(moved.x) > SWIPE and absf(moved.x) > absf(moved.y) * 1.5:
				_step(-1 if moved.x > 0.0 else 1)


## Whether [param entry] is what the player wears now.
func _in_use(entry: Dictionary) -> bool:
	var id := String(entry["id"])
	if _profile == null:
		return false
	match String(entry["kind"]):
		VaultTrack.KIND_TITLE:
			return String(VaultTrack.title_for(_owned).get("id", "")) == id
		VaultTrack.KIND_TRAIL:
			return _profile.trail_id == id
		VaultTrack.KIND_SKIN:
			return _profile.chain_skin_id == id
		VaultTrack.KIND_PLATE:
			return _profile.plate_id == id
		VaultTrack.KIND_BREAK:
			return _profile.lock_choice() == id
		VaultTrack.KIND_FRAME:
			return _profile.frame_id == id
	return false


## Kinds the player picks (a title is the best one found; backgrounds have
## no picker yet).
static func _can_equip(entry: Dictionary) -> bool:
	return String(entry["kind"]) in [VaultTrack.KIND_TRAIL, VaultTrack.KIND_SKIN, VaultTrack.KIND_PLATE, VaultTrack.KIND_BREAK, VaultTrack.KIND_FRAME]


func _refresh_action() -> void:
	var entry := _list[_index]
	var found := _owned.has(String(entry["id"]))
	_action_badge.visible = false
	_action_tick.visible = false
	_action.disabled = false
	if not found:
		_action.text = "OPEN CHEST"
		PopupStyle.style_secondary(_action)
		_action.add_theme_color_override("font_color", Palette.TEXT)
		_action_badge.visible = _chests > 0
		_action_count.text = str(_chests)
		_place_action_badge()
	elif _in_use(entry):
		_action.text = "IN USE"
		_action_tick.visible = true
		_action_tick.modulate = Palette.GOLD_INK
		PopupStyle.style_primary(_action)
		_action.add_theme_color_override("font_color", Palette.GOLD_INK)
	elif _can_equip(entry):
		_action.text = "EQUIP"
		PopupStyle.style_primary(_action)
		_action.add_theme_color_override("font_color", Palette.GOLD_INK)
	else:
		_action.text = "FOUND"
		_action_tick.visible = true
		_action_tick.modulate = Palette.for_mode(Palette.GOLD_DARK)
		PopupStyle.style_secondary(_action)
		_action.add_theme_color_override("font_color", Palette.TEXT)
	for state: String in ["font_hover_color", "font_pressed_color", "font_focus_color"]:
		_action.add_theme_color_override(state, _action.get_theme_color("font_color"))
	_place_action_badge()


func _place_action_badge() -> void:
	var text_width := GameTheme.font(900).get_string_size(_action.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	_action_badge.position = Vector2(_action.size.x * 0.5 + text_width * 0.5 + 16, (_action.size.y - 44) * 0.5)
	_action_tick.position = Vector2(_action.size.x * 0.5 + text_width * 0.5 + 12, (_action.size.y - 32) * 0.5 - 2)


func _on_action() -> void:
	var entry := _list[_index]
	var id := String(entry["id"])
	if not _owned.has(id):
		close()
		open_chest_requested.emit()
		return
	if _in_use(entry) or not _can_equip(entry) or _profile == null:
		return
	match String(entry["kind"]):
		VaultTrack.KIND_TRAIL:
			_profile.set_trail(id)
		VaultTrack.KIND_SKIN:
			_profile.set_chain_skin(id)
		VaultTrack.KIND_PLATE:
			_profile.set_plate(id)
		VaultTrack.KIND_BREAK:
			_profile.set_lock_break(id)
		VaultTrack.KIND_FRAME:
			_profile.set_frame(id)
	equipped.emit()
	_refresh_action()
	_build_live()


# --- Drawing -----------------------------------------------------------------

## The rarity's ribbon: a band with folded, notched tails, its name on it.
func _draw_ribbon() -> void:
	var rarity := String(_ribbon.get_meta("rarity", VaultTrack.COMMON))
	var color: Color = VaultTrack.RARITY_COLORS[rarity]
	var w := 330.0
	var h := 50.0
	var c := Vector2(_ribbon.size.x * 0.5, _ribbon.size.y * 0.5)
	var dark := color.darkened(0.35)
	for side: float in [-1.0, 1.0]:
		var x0 := c.x + side * (w * 0.5 - 20.0)
		var x1 := c.x + side * (w * 0.5 + 26.0)
		var tail := PackedVector2Array([Vector2(x0, c.y - h * 0.32), Vector2(x1, c.y - h * 0.32), Vector2(x1 - side * 14.0, c.y + h * 0.12), Vector2(x1, c.y + h * 0.56), Vector2(x0, c.y + h * 0.56)])
		_ribbon.draw_colored_polygon(tail, dark)
	var band := Rect2(c.x - w * 0.5, c.y - h * 0.5, w, h)
	_ribbon.draw_rect(band, color.lerp(Color.WHITE, 0.15))
	_ribbon.draw_rect(Rect2(band.position, Vector2(w, h * 0.45)), Color(1, 1, 1, 0.25))
	_ribbon.draw_rect(band, dark, false, 2.0)
	var font := GameTheme.font(900)
	var word := VaultTrack.RARITY_NAMES[rarity].to_upper()
	var text := " ".join(word.split(""))
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	_ribbon.draw_string(font, Vector2(c.x - width * 0.5, c.y + 8.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, color.darkened(0.62))


func _draw_dots() -> void:
	if _list.is_empty():
		return
	var count := mini(5, _list.size())
	var active := roundi(float(_index) / maxf(_list.size() - 1, 1) * (count - 1))
	var gap := 22.0
	var width := (count - 1) * gap + 22.0
	var x := _dots.size.x * 0.5 - width * 0.5
	var y := _dots.size.y * 0.5
	for index: int in count:
		if index == active:
			_dots.draw_rect(Rect2(x - 2.0, y - 6.0, 34.0, 12.0), Palette.GOLD)
			x += 22.0 + gap
		else:
			_dots.draw_circle(Vector2(x + 4.0, y), 5.0, Color(Palette.TEXT_SECONDARY, 0.45))
			x += gap


# --- The live demo --------------------------------------------------------------

## A preview shows every reward clearly, found or not: what moves or
## shines plays live in its own spot; the rest shows its art.
func _build_live() -> void:
	for child: Node in _hero.get_children():
		_hero.remove_child(child)
		child.queue_free()
	if _index < 0:
		return
	var entry := _list[_index]
	var live := _animates(entry)
	_art.visible = not live
	if not live:
		return
	var piece := _make_piece(entry)
	piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piece.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hero.add_child(piece)


## Kinds that move or shine in play, shown live once found.
static func _animates(entry: Dictionary) -> bool:
	return String(entry["kind"]) in [VaultTrack.KIND_TRAIL, VaultTrack.KIND_SKIN, VaultTrack.KIND_BREAK, VaultTrack.KIND_PLATE, VaultTrack.KIND_FRAME]


## The reward in play, large in its own spot on the stage.
func _make_piece(entry: Dictionary) -> Control:
	var id := String(entry["id"])
	var piece: Control
	match String(entry["kind"]):
		VaultTrack.KIND_TRAIL:
			# Large, the arrow climbs steeply across like the prize art.
			var trail := TrailPreview.new()
			trail.kind = id
			piece = Control.new()
			piece.clip_contents = true
			piece.add_child(trail)
			var stage := piece
			stage.resized.connect(func() -> void:
				var grow := 1.5
				trail.scale = Vector2.ONE * grow
				trail.size = Vector2(stage.size.length() / grow, maxf(stage.size.y / grow, 290.0))
				trail.pivot_offset = trail.size * 0.5
				trail.rotation = -0.55
				trail.position = stage.size * 0.5 - trail.size * 0.5)
		VaultTrack.KIND_SKIN:
			piece = _chain_piece(id)
		VaultTrack.KIND_BREAK:
			piece = Control.new()
			var effect := LockBreak.new()
			effect.style = id
			effect.loop = true
			piece.add_child(effect)
			var holder := piece
			holder.resized.connect(func() -> void:
				effect.position = holder.size * 0.5
				effect.cell_size = minf(holder.size.y * 1.5, holder.size.x * 1.1))
		VaultTrack.KIND_PLATE:
			piece = _plate_demo(id)
		_:
			piece = _frame_demo(id)
	return piece


## The skin's chain with its padlock, rising large, as in play (shiny skins
## glint along it).
func _chain_piece(id: String) -> Control:
	var canvas := Control.new()
	var theme := ChainSkin.dress(ArrowTheme.THEMES[0], id)
	var chain := ArrowTheme.chain_of(theme)
	var segment := ChainSegment.new()
	segment.metal = chain
	canvas.add_child(segment)
	var padlock := Control.new()
	padlock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padlock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(padlock)
	var badge := Stamp.padlock_badge(ArrowTheme.padlock_of(theme), chain)
	padlock.draw.connect(func() -> void:
		var cell: float = padlock.get_meta("cell", 0.0)
		if cell > 0.0:
			Stamp.draw_badge(padlock, badge, padlock.get_meta("lock") as Vector2, cell * 0.01 * 1.15, 1.0))
	canvas.resized.connect(func() -> void:
		var s := canvas.size
		var cell := minf(s.x, s.y) * 0.62
		var lock := Vector2(s.x * 0.5 - cell * 0.62, s.y * 0.5 + cell * 0.34)
		var key := Vector2(s.x * 0.5 + cell * 0.72, s.y * 0.5 - cell * 0.42)
		var along := (key - lock).normalized()
		segment.setup(PackedVector2Array([lock - along * cell * ChainLayer.END_INSET_CELLS, key]), cell)
		padlock.set_meta("cell", cell)
		padlock.set_meta("lock", lock)
		padlock.queue_redraw())
	return canvas


## The plate with the player's own name on it.
func _plate_demo(id: String) -> Control:
	var center := CenterContainer.new()
	var plate := PanelContainer.new()
	plate.custom_minimum_size = Vector2(440, 104)
	plate.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	plate.draw.connect(func() -> void: NamePlate.draw(plate, Rect2(Vector2.ZERO, plate.size), id, true))
	var label := Label.new()
	label.add_theme_font_override("font", GameTheme.font(800))
	label.add_theme_font_size_override("font_size", 44)
	label.add_theme_color_override("font_color", NamePlate.ink_of(id, Palette.TEXT))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text = _profile.player_name if _profile != null else ProfileStore.DEFAULT_NAME
	plate.add_child(label)
	PlateShimmer.attach(plate, id, true)
	center.add_child(plate)
	return center


## The crest frame alone (previews never show the player's avatar); the
## empty picture only sizes the frame.
func _frame_demo(id: String) -> Control:
	var holder := Control.new()
	var avatar := TextureRect.new()
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	avatar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	holder.add_child(avatar)
	var frame := AnimatedFrame.new()
	frame.frame_id = id
	avatar.add_child(frame)
	holder.resized.connect(func() -> void:
		var side := holder.size.y * 0.62
		avatar.size = Vector2.ONE * side
		avatar.position = holder.size * 0.5 - avatar.size * 0.5 + Vector2(0, holder.size.y * 0.04)
		frame.refit())
	frame.fit_around(avatar)
	return holder


static func _icon(texture: Texture2D, side: float, color: Color) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2.ONE * side
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.modulate = color
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon
