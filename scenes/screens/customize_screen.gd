class_name CustomizeScreen
extends Control
## Profile → CUSTOMIZE: a large live preview of the player's avatar in their
## frame, then AVATAR / FRAME tabs over a scrolling grid. Tapping any tile
## tries it on in the preview; an unlocked one is also chosen and saved. A
## locked one says what opens it (avatars and everyday frames: clear level
## 20; theme frames: their achievement). Built in code.

signal back_requested

const BACKGROUND := preload("res://scenes/ui/screen_background.tscn")
const BACK_ICON := preload("res://assets/icons/back.svg")
const LOCK_ICON := preload("res://assets/icons/stat_lock.svg")
const CHECK_ICON := preload("res://assets/icons/check.svg")
const COLUMNS := 3
## Half the preview picture.
const PREVIEW_HALF := 84.0

enum Tab { AVATAR, FRAME }

var _profile: ProfileStore
var _tracker: AchievementTracker
var _level: int = 0
var _tab: Tab = Tab.AVATAR
## What the preview shows (tried on), which may be locked.
var _shown_avatar: String = AvatarCatalog.BADGE
var _shown_frame: String = FrameCatalog.NONE

var _preview_picture := TextureRect.new()
var _preview_frame := AnimatedFrame.new()
var _preview_name := Label.new()
var _preview_note := Label.new()
var _avatar_tab := Button.new()
var _frame_tab := Button.new()
var _grid := GridContainer.new()
var _tiles: Dictionary[String, Button] = {}
var _scroll := ScrollContainer.new()
## Where the list was when a tile was touched: a tap that turned into a
## scroll does not choose the tile.
var _scroll_at_press: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func setup(profile: ProfileStore, tracker: AchievementTracker, highest_level: int) -> void:
	_profile = profile
	_tracker = tracker
	_level = highest_level
	_shown_avatar = profile.avatar_id
	_shown_frame = profile.frame_id
	_show_tab(Tab.AVATAR)


func handle_back() -> bool:
	back_requested.emit()
	return true


func _build() -> void:
	add_child(BACKGROUND.instantiate())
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
	back.name = "BackButton"
	back.custom_minimum_size = Vector2(88, 88)
	back.theme_type_variation = &"IconButton"
	back.icon = BACK_ICON
	back.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.expand_icon = true
	back.pressed.connect(back_requested.emit)
	top.add_child(back)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 42)
	title.text = "CUSTOMIZE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(title)

	# The live preview: the avatar, its frame around it, the name and status.
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 326)
	stage.draw.connect(func() -> void:
		# A soft gold spotlight with rays behind the player.
		var center := stage.size * 0.5
		for ray: int in 12:
			var angle := TAU * ray / 12.0
			stage.draw_polygon(PackedVector2Array([center, center + Vector2.from_angle(angle) * 230.0, center + Vector2.from_angle(angle + 0.24) * 230.0]), PackedColorArray([Color(Palette.GOLD, 0.3), Color(Palette.GOLD, 0.0), Color(Palette.GOLD, 0.0)]))
		Stamp.draw_disc(stage, center, PREVIEW_HALF + 12.0, Color(Palette.GOLD, 0.3)))
	layout.add_child(stage)
	_preview_picture.name = "PreviewPicture"
	_preview_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_picture.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_preview_picture.offset_left = -PREVIEW_HALF
	_preview_picture.offset_right = PREVIEW_HALF
	_preview_picture.offset_top = -PREVIEW_HALF
	_preview_picture.offset_bottom = PREVIEW_HALF
	stage.add_child(_preview_picture)
	_preview_picture.add_child(_preview_frame)
	_preview_frame.fit_around(_preview_picture)
	_preview_name.theme_type_variation = &"HeadingLabel"
	_preview_name.add_theme_font_size_override("font_size", 32)
	_preview_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -8)
	layout.add_child(words)
	words.add_child(_preview_name)
	_preview_note.theme_type_variation = &"CaptionLabel"
	_preview_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(_preview_note)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 14)
	layout.add_child(tabs)
	for pair: Array in [[_avatar_tab, "AVATAR", Tab.AVATAR], [_frame_tab, "FRAME", Tab.FRAME]]:
		var tab := pair[0] as Button
		tab.text = pair[1]
		tab.custom_minimum_size = Vector2(0, 84)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_show_tab.bind(pair[2]))
		tabs.add_child(tab)

	var scroll := _scroll
	scroll.name = "TileScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Scrolls by drag, with no visible bar.
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	# A finger drag scrolls even when it starts on a tile.
	scroll.scroll_deadzone = 14
	layout.add_child(scroll)
	_grid.columns = COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(_grid)


func _show_tab(tab: Tab) -> void:
	_tab = tab
	if tab == Tab.AVATAR:
		PopupStyle.style_primary(_avatar_tab)
		PopupStyle.style_secondary(_frame_tab)
	else:
		PopupStyle.style_secondary(_avatar_tab)
		PopupStyle.style_primary(_frame_tab)
	for button: Button in [_avatar_tab, _frame_tab]:
		var ink := Palette.GOLD_INK if (button == _avatar_tab) == (tab == Tab.AVATAR) else Palette.TEXT
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(state, ink)
	for child: Node in _grid.get_children():
		child.queue_free()
	_tiles.clear()
	if tab == Tab.AVATAR:
		_grid.add_child(_make_tile(AvatarCatalog.BADGE, true))
		for avatar: Dictionary in AvatarCatalog.AVATARS:
			_grid.add_child(_make_tile(avatar["id"], true))
	else:
		for frame: Dictionary in FrameCatalog.FRAMES:
			_grid.add_child(_make_tile(frame["id"], false))
	_refresh()


func _make_tile(id: String, is_avatar: bool) -> Button:
	var tile := Button.new()
	tile.name = ("Avatar_" if is_avatar else "Frame_") + (id if not id.is_empty() else "badge")
	tile.custom_minimum_size = Vector2(0, 196)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.clip_contents = true
	# Drags pass through the tile to the list, so it scrolls.
	tile.mouse_filter = Control.MOUSE_FILTER_PASS
	tile.button_down.connect(func() -> void: _scroll_at_press = _scroll.scroll_vertical)
	tile.pressed.connect(func() -> void:
		if absi(_scroll.scroll_vertical - _scroll_at_press) <= 8:
			_on_tile_pressed(id, is_avatar))
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	var half := 76.0 if is_avatar else 43.0
	picture.offset_left = -half
	picture.offset_right = half
	var lift := 0.0 if is_avatar else 18.0
	picture.offset_top = -half - lift
	picture.offset_bottom = half - lift
	tile.add_child(picture)
	if is_avatar:
		AvatarCatalog.apply_to(picture, id)
	else:
		AvatarCatalog.apply_to(picture, _profile.avatar_id if _profile != null else AvatarCatalog.BADGE)
		if id != FrameCatalog.NONE:
			var frame := AnimatedFrame.new()
			frame.frame_id = id
			picture.add_child(frame)
			frame.fit_around(picture)
	if not is_avatar:
		var label := Label.new()
		label.theme_type_variation = &"CaptionLabel"
		label.add_theme_font_size_override("font_size", 20)
		label.text = String(FrameCatalog.find(id)["name"])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		label.offset_top = -44
		label.offset_bottom = -12
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tile.add_child(label)
	var lock := TextureRect.new()
	lock.name = "Lock"
	lock.texture = LOCK_ICON
	lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	lock.offset_left = -54
	lock.offset_right = -10
	lock.offset_top = 10
	lock.offset_bottom = 54
	tile.add_child(lock)
	# A gold tick on the one in use.
	var tick := Control.new()
	tick.name = "Tick"
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tick.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tick.draw.connect(func() -> void:
		var center := Vector2(-30, 30)
		Stamp.draw_disc(tick, center, 20.0, Palette.GOLD_DARK)
		Stamp.draw_disc(tick, center, 18.0, Palette.GOLD)
		tick.draw_texture_rect(CHECK_ICON, Rect2(center - Vector2.ONE * 12.0, Vector2.ONE * 24.0), false))
	tile.add_child(tick)
	_tiles[id] = tile
	return tile


func _is_unlocked(id: String, is_avatar: bool) -> bool:
	return AvatarCatalog.is_unlocked(id, _level) if is_avatar else FrameCatalog.is_unlocked(id, _tracker, _level)


## Any tile tries itself on; an unlocked one is chosen and saved too.
func _on_tile_pressed(id: String, is_avatar: bool) -> void:
	if is_avatar:
		_shown_avatar = id
		if _profile != null and _is_unlocked(id, true):
			_profile.set_avatar(id)
	else:
		_shown_frame = id
		if _profile != null and _is_unlocked(id, false):
			_profile.set_frame(id)
	_refresh()


func _refresh() -> void:
	AvatarCatalog.apply_to(_preview_picture, _shown_avatar)
	_preview_frame.frame_id = _shown_frame
	_preview_frame.visible = _shown_frame != FrameCatalog.NONE
	var is_avatar := _tab == Tab.AVATAR
	var shown := _shown_avatar if is_avatar else _shown_frame
	var open := _is_unlocked(shown, is_avatar)
	_preview_name.text = _profile.player_name if _profile != null else ""
	if open:
		_preview_note.text = "Equipped" if (is_avatar and shown == _profile.avatar_id) or (not is_avatar and shown == _profile.frame_id) else ""
		_preview_note.remove_theme_color_override("font_color")
	else:
		_preview_note.text = "Locked · " + ("Clear level %d" % AvatarCatalog.UNLOCK_LEVEL if is_avatar else FrameCatalog.unlock_hint(shown))
		_preview_note.add_theme_color_override("font_color", Palette.GOLD)
	var chosen := (_profile.avatar_id if is_avatar else _profile.frame_id) if _profile != null else ""
	for id: String in _tiles:
		var tile := _tiles[id]
		var box := PopupStyle.secondary_box()
		if id == chosen:
			box.border_color = Palette.GOLD
			box.set_border_width_all(4)
			box.bg_color = Palette.SOFT_BUTTON.lerp(Palette.GOLD, 0.16)
		for state: String in ["normal", "hover", "pressed", "focus"]:
			tile.add_theme_stylebox_override(state, box)
		var unlocked := _is_unlocked(id, is_avatar)
		(tile.get_node("Lock") as Control).visible = not unlocked
		(tile.get_node("Tick") as Control).visible = id == chosen and unlocked
		tile.modulate.a = 1.0 if unlocked else 0.6


func get_tile(id: String) -> Button:
	return _tiles.get(id)


func show_frames() -> void:
	_show_tab(Tab.FRAME)


func get_preview_note() -> String:
	return _preview_note.text


func get_preview_frame() -> AnimatedFrame:
	return _preview_frame
