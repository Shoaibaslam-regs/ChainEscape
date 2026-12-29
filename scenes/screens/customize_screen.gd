class_name CustomizeScreen
extends Control
## Profile → CUSTOMIZE: a large live preview of the player's avatar in their
## frame and their name on its plate, then AVATAR / FRAME / PLATE tabs over
## a scrolling grid. Tapping any tile
## tries it on in the preview; an unlocked one is also chosen and saved. A
## locked one says what opens it (avatars and everyday frames: clear level
## 20; theme frames: their achievement; Shop items: the Shop). Built in code.
## (Arrow themes and exit trails are chosen in Settings → Arrow style, which
## has a full preview of them.)

signal back_requested

const BACKGROUND := preload("res://scenes/ui/screen_background.tscn")
const BACK_ICON := preload("res://assets/icons/back.svg")
const CHEVRON_ICON := preload("res://assets/icons/chevron_right.svg")
const LOCK_ICON := preload("res://assets/icons/stat_lock.svg")
const CHECK_ICON := preload("res://assets/icons/check.svg")
const USER_ICON := preload("res://assets/icons/avatar_icon.svg")
const FRAME_ICON := preload("res://assets/icons/frame_icon.svg")
const PLATE_ICON := preload("res://assets/icons/plate_icon.svg")
const COLUMNS := 3
## Half the preview picture.
const PREVIEW_HALF := 100.0
## Smaller inside the Sovereign Crown: its opening is smaller, so the frame
## itself comes out as wide as the others.
const CROWNED_HALF := 80.0
const CROWNED_TILE_HALF := 37.0

enum Tab { AVATAR, FRAME, PLATE }

## Plays the equip sound, if set (Main).
var feedback: Feedback
var _profile: ProfileStore
var _tracker: AchievementTracker
var _level: int = 0
var _tab: Tab = Tab.AVATAR
## What the preview shows (tried on), which may be locked.
var _shown_avatar: String = AvatarCatalog.BADGE
var _shown_frame: String = FrameCatalog.NONE
var _shown_plate: String = NamePlate.NONE
## The Vault prizes found (frames that come from chests).
var _vault_prizes := PackedStringArray()

var _preview_picture := TextureRect.new()
## The photo rules card, while open.
var _photo_rules: Control
var _preview_frame := AnimatedFrame.new()
var _preview_name := Label.new()
var _preview_note := Label.new()
var _tabs := IconTabs.new()
var _avatar_tab := Button.new()
var _frame_tab := Button.new()
var _plate_tab := Button.new()
## The name's plate in the preview.
var _preview_plate := NamePlate.new()
var _grid := GridContainer.new()
## Gift badges on the FRAME and PLATE tabs: new prizes inside.
var _frame_gift: GiftBadge
var _plate_gift: GiftBadge
var _tiles: Dictionary[String, Button] = {}
var _scroll := ScrollContainer.new()
## Where the list was when a tile was touched: a tap that turned into a
## scroll does not choose the tile.
var _scroll_at_press: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func setup(profile: ProfileStore, tracker: AchievementTracker, highest_level: int, vault_prizes: PackedStringArray = PackedStringArray()) -> void:
	_profile = profile
	_tracker = tracker
	_level = highest_level
	_vault_prizes = vault_prizes
	_shown_avatar = profile.avatar_id
	_shown_frame = profile.frame_id
	_shown_plate = profile.plate_id
	_show_tab(Tab.AVATAR)
	_count_gifts()


## The tabs' gift counts.
func _count_gifts() -> void:
	_frame_gift.count = GiftBadge.count_of([VaultTrack.KIND_FRAME])
	_plate_gift.count = GiftBadge.count_of([VaultTrack.KIND_PLATE])


## A tile's plain gift when its prize is new.
func _gift_tile(tile: Control, id: String) -> void:
	if GiftBadge.is_new(id):
		GiftBadge.attach(tile, 37.0, true, true)


## A new prize's tile was tapped: seen, so its gift and the tab's count go.
func _see(id: String) -> void:
	if not GiftBadge.is_new(id):
		return
	GiftBadge.seen(id)
	if _tiles.has(id):
		var badge := (_tiles[id] as Node).get_node_or_null("GiftBadge")
		if badge != null:
			badge.queue_free()
	_count_gifts()


func get_frame_gift() -> GiftBadge:
	return _frame_gift


func handle_back() -> bool:
	if _photo_rules != null:
		_close_photo_rules()
		return true
	back_requested.emit()
	return true


func _build() -> void:
	add_child(BACKGROUND.instantiate())
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 16)
	margin.add_child(layout)

	var header := CrownHeader.new("Customize", null, true)
	header.back_button.pressed.connect(back_requested.emit)
	layout.add_child(header)

	# The live preview: the avatar, its frame around it, the name and status.
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 300)
	stage.draw.connect(func() -> void:
		# A soft gold halo behind the player.
		var center := stage.size * 0.5
		stage.draw_texture_rect(ArrowView._halo(), Rect2(center - Vector2.ONE * 240.0, Vector2.ONE * 480.0), false, Color(Palette.GOLD, 0.35))
		Stamp.draw_disc(stage, center, PREVIEW_HALF + 14.0, Color(Palette.GOLD, 0.3))
		# Small sparkles round the preview.
		for spark: Vector3 in [Vector3(-150, -70, 9), Vector3(160, -40, 7), Vector3(-120, 90, 6), Vector3(140, 100, 8), Vector3(-60, -140, 5)]:
			var at := center + Vector2(spark.x, spark.y)
			var arm := spark.z
			stage.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -arm * 2), at + Vector2(arm * 0.4, 0), at + Vector2(0, arm * 2), at + Vector2(-arm * 0.4, 0)]), Color(Palette.GOLD if Palette.is_light else Palette.GOLD_LIGHT, 0.8))
			stage.draw_colored_polygon(PackedVector2Array([at + Vector2(-arm * 2, 0), at + Vector2(0, arm * 0.4), at + Vector2(arm * 2, 0), at + Vector2(0, -arm * 0.4)]), Color(Palette.GOLD if Palette.is_light else Palette.GOLD_LIGHT, 0.8)))
	layout.add_child(stage)
	# Round arrows either side: step through the open tab's choices.
	for step: int in [-1, 1]:
		var arrow := Button.new()
		arrow.name = "PreviousButton" if step < 0 else "NextButton"
		arrow.icon = BACK_ICON if step < 0 else CHEVRON_ICON
		arrow.expand_icon = true
		arrow.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		arrow.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT if step < 0 else Control.PRESET_CENTER_RIGHT)
		arrow.custom_minimum_size = Vector2(80, 80)
		arrow.offset_top = -40
		arrow.offset_bottom = 40
		if step < 0:
			arrow.offset_left = 40
			arrow.offset_right = 120
		else:
			arrow.offset_left = -120
			arrow.offset_right = -40
		var round := PopupStyle.secondary_box()
		round.set_corner_radius_all(26)
		round.border_color = Color(Palette.GOLD, 0.6)
		round.set_border_width_all(2)
		round.set_content_margin_all(18)
		round.anti_aliasing = true
		var round_pressed := round.duplicate() as StyleBoxFlat
		round_pressed.bg_color = Palette.SOFT_BUTTON_PRESSED
		for state: String in ["normal", "hover", "focus"]:
			arrow.add_theme_stylebox_override(state, round)
		arrow.add_theme_stylebox_override("pressed", round_pressed)
		for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			arrow.add_theme_color_override(state, Palette.TEXT)
		arrow.pressed.connect(_step.bind(step))
		stage.add_child(arrow)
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
	_preview_name.add_theme_font_override("font", GameTheme.font(900))
	_preview_name.add_theme_font_size_override("font_size", 40)
	_preview_name.add_theme_color_override("font_color", Palette.TEXT)
	_preview_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -8)
	layout.add_child(words)
	# The name sits on its plate (a centred bar as wide as the name).
	var plate_row := CenterContainer.new()
	words.add_child(plate_row)
	_preview_plate.name = "PreviewPlate"
	plate_row.add_child(_preview_plate)
	_preview_name.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_preview_plate.add_child(_preview_name)
	_preview_note.add_theme_font_override("font", GameTheme.font(700))
	_preview_note.add_theme_font_size_override("font_size", 26)
	_preview_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(_preview_note)

	layout.add_child(_tabs)
	for entry: Array in [[_avatar_tab, "Avatar", Tab.AVATAR, USER_ICON], [_frame_tab, "Frame", Tab.FRAME, FRAME_ICON], [_plate_tab, "Plate", Tab.PLATE, PLATE_ICON]]:
		_tabs.add_tab(entry[0], entry[1], entry[3])
		(entry[0] as Button).pressed.connect(_show_tab.bind(entry[2]))
	_frame_gift = GiftBadge.attach(_frame_tab, 37.0)
	_plate_gift = GiftBadge.attach(_plate_tab, 37.0)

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
	_tabs.choose(tab)
	for child: Node in _grid.get_children():
		child.queue_free()
	_tiles.clear()
	_grid.columns = 2 if tab == Tab.PLATE else COLUMNS
	if tab == Tab.PLATE:
		_grid.add_child(_make_plate_tile(NamePlate.NONE))
		for id: String in NamePlate.PLATES:
			_grid.add_child(_make_plate_tile(id))
	elif tab == Tab.AVATAR:
		if ProfilePhoto.can_pick() or ProfilePhoto.exists():
			_grid.add_child(_make_photo_tile())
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
	tile.custom_minimum_size = Vector2(0, 200 if is_avatar else 218)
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
	var half := 74.0 if is_avatar else (CROWNED_TILE_HALF if id == FrameCatalog.SOVEREIGN else 48.0)
	picture.offset_left = -half
	picture.offset_right = half
	var lift := 0.0 if is_avatar else 22.0
	picture.offset_top = -half - lift
	picture.offset_bottom = half - lift
	tile.add_child(picture)
	if is_avatar:
		AvatarCatalog.apply_to(picture, id, true)
	else:
		AvatarCatalog.apply_to(picture, _profile.avatar_id if _profile != null else AvatarCatalog.BADGE, true)
		if id != FrameCatalog.NONE:
			var frame := AnimatedFrame.new()
			frame.load_in_background = true
			frame.frame_id = id
			picture.add_child(frame)
			frame.fit_around(picture)
	if not is_avatar:
		var label := Label.new()
		label.add_theme_font_override("font", GameTheme.font(700))
		label.add_theme_font_size_override("font_size", 22)
		label.add_theme_color_override("font_color", Palette.TEXT)
		label.text = String(FrameCatalog.find(id)["name"])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		label.offset_top = -48
		label.offset_bottom = -12
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tile.add_child(label)
	_add_marks(tile)
	_tiles[id] = tile
	_gift_tile(tile, id)
	return tile


## A name plate card: the plate with the player's name on it, its name and
## rarity below ("No plate" first).
## The player's own photo: "+ Your photo" until one is picked (a tap opens the
## phone's pictures), then the photo itself, chosen by a tap, with a small
## "Change" button to pick another.
func _make_photo_tile() -> Button:
	var id := AvatarCatalog.PHOTO
	var has := ProfilePhoto.exists()
	var tile := _make_tile(id, true) if has else Button.new()
	if not has:
		tile.name = "Avatar_photo"
		tile.custom_minimum_size = Vector2(0, 200)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.mouse_filter = Control.MOUSE_FILTER_PASS
		tile.button_down.connect(func() -> void: _scroll_at_press = _scroll.scroll_vertical)
		tile.pressed.connect(func() -> void:
			if absi(_scroll.scroll_vertical - _scroll_at_press) <= 8:
				_pick_photo())
		var plus := Label.new()
		plus.text = "+"
		plus.add_theme_font_override("font", GameTheme.font(800))
		plus.add_theme_font_size_override("font_size", 64)
		plus.add_theme_color_override("font_color", Palette.GOLD)
		plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		plus.offset_bottom = -40
		plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tile.add_child(plus)
		var words := Label.new()
		words.text = "Your photo"
		words.add_theme_font_override("font", GameTheme.font(700))
		words.add_theme_font_size_override("font_size", 22)
		words.add_theme_color_override("font_color", Palette.TEXT)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		words.offset_top = -56
		words.offset_bottom = -18
		tile.add_child(words)
		# Always open, never "chosen": no lock, no tick, not in the arrows' list.
		var box := PopupStyle.secondary_box()
		box.set_corner_radius_all(30)
		box.anti_aliasing = true
		for state: String in ["normal", "hover", "pressed", "focus"]:
			tile.add_theme_stylebox_override(state, box)
		return tile
	var change := Button.new()
	change.name = "ChangePhoto"
	change.text = "Change"
	change.focus_mode = Control.FOCUS_NONE
	change.add_theme_font_override("font", GameTheme.font(800))
	change.add_theme_font_size_override("font_size", 18)
	change.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	change.offset_left = 40
	change.offset_right = -40
	change.offset_top = -46
	change.offset_bottom = -10
	change.pressed.connect(_pick_photo)
	tile.add_child(change)
	return tile


func _pick_photo() -> void:
	if not ProfilePhoto.has_agreed():
		_open_photo_rules()
		return
	if not ProfilePhoto.can_pick():
		return
	ProfilePhoto.pick(func(result: Dictionary) -> void:
		if not result.get("ok", false):
			return
		AvatarCatalog.apply_to(_preview_picture, AvatarCatalog.PHOTO)
		_on_tile_pressed(AvatarCatalog.PHOTO, true)
		_show_tab(Tab.AVATAR))


## The photo rules, once, before the first photo: "I agree" opens the
## phone's pictures, "Cancel" closes.
func _open_photo_rules() -> void:
	if _photo_rules != null:
		return
	_photo_rules = Control.new()
	_photo_rules.name = "PhotoRules"
	_photo_rules.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo_rules.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_photo_rules)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo_rules.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo_rules.add_child(center)
	var card := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.CARD
	box.border_color = Color(Palette.GOLD, 0.4)
	box.set_border_width_all(2)
	box.set_corner_radius_all(GameTheme.CARD_RADIUS)
	box.set_content_margin_all(48)
	box.anti_aliasing = true
	card.add_theme_stylebox_override("panel", box)
	card.custom_minimum_size = Vector2(minf(880.0, size.x - 80.0), 0)
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	card.add_child(column)
	var title := Label.new()
	title.text = "Before you share a photo"
	title.add_theme_font_override("font", GameTheme.font(800))
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Palette.TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	for rule: String in ProfilePhoto.RULES:
		var line := Label.new()
		line.text = "•  " + rule
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_override("font", GameTheme.font(600))
		line.add_theme_font_size_override("font_size", 28)
		line.add_theme_color_override("font_color", Palette.TEXT_SECONDARY)
		column.add_child(line)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 12)
	column.add_child(gap)
	var agree := Button.new()
	agree.name = "PhotoAgree"
	agree.text = "I agree"
	agree.custom_minimum_size = Vector2(0, 96)
	agree.focus_mode = Control.FOCUS_NONE
	agree.add_theme_font_override("font", GameTheme.font(800))
	agree.add_theme_font_size_override("font_size", 32)
	PopupStyle.style_primary(agree)
	agree.pressed.connect(func() -> void:
		ProfilePhoto.agree()
		_close_photo_rules()
		_pick_photo())
	column.add_child(agree)
	var cancel := Button.new()
	cancel.name = "PhotoCancel"
	cancel.text = "Cancel"
	cancel.custom_minimum_size = Vector2(0, 84)
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.add_theme_font_override("font", GameTheme.font(700))
	cancel.add_theme_font_size_override("font_size", 28)
	PopupStyle.style_secondary(cancel)
	cancel.pressed.connect(_close_photo_rules)
	column.add_child(cancel)


func _close_photo_rules() -> void:
	if _photo_rules != null:
		_photo_rules.queue_free()
		_photo_rules = null


## TEST: the open photo rules (null when closed).
func get_photo_rules() -> Control:
	return _photo_rules


func _make_plate_tile(id: String) -> Button:
	var tile := Button.new()
	tile.name = "Plate_" + (id if not id.is_empty() else "none")
	tile.custom_minimum_size = Vector2(0, 176)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.clip_contents = true
	tile.mouse_filter = Control.MOUSE_FILTER_PASS
	tile.button_down.connect(func() -> void: _scroll_at_press = _scroll.scroll_vertical)
	tile.pressed.connect(func() -> void:
		if absi(_scroll.scroll_vertical - _scroll_at_press) <= 8:
			_on_plate_pressed(id))
	var plate := NamePlate.new()
	plate.plate_id = id
	plate.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	plate.offset_left = 14
	plate.offset_right = -14
	plate.offset_top = 40
	plate.offset_bottom = 112
	tile.add_child(plate)
	var name_label := Label.new()
	name_label.name = "PlayerName"
	name_label.add_theme_font_override("font", GameTheme.font(800))
	name_label.add_theme_font_size_override("font_size", 24)
	name_label.add_theme_color_override("font_color", NamePlate.ink_of(id, Palette.TEXT_SECONDARY))
	name_label.text = _profile.player_name if _profile != null and not id.is_empty() else "Plain"
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	name_label.offset_left = 44
	name_label.offset_right = -44
	name_label.offset_bottom = -2
	plate.add_child(name_label)
	var foot := HBoxContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_left = 20
	foot.offset_right = -20
	foot.offset_top = -52
	foot.offset_bottom = -14
	tile.add_child(foot)
	var label := Label.new()
	label.add_theme_font_override("font", GameTheme.font(700))
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Palette.TEXT)
	label.text = NamePlate.name_of(id)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(label)
	if not id.is_empty():
		# The Shop's plate is Mythic, like the crown it comes with.
		var shop := NamePlate.is_shop(id)
		var key := "" if shop else String(VaultTrack.prize(id)["rarity"])
		var rarity := Label.new()
		rarity.add_theme_font_override("font", GameTheme.font(800))
		rarity.add_theme_font_size_override("font_size", 16)
		var color: Color = Color("D9A441") if shop else VaultTrack.RARITY_COLORS[key]
		rarity.add_theme_color_override("font_color", color.darkened(0.25) if Palette.is_light else color)
		rarity.text = "SHOP" if shop else VaultTrack.RARITY_NAMES[key].to_upper()
		rarity.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rarity.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.add_child(rarity)
	_add_marks(tile)
	_tiles[id] = tile
	_gift_tile(tile, id)
	return tile


func _plate_unlocked(id: String) -> bool:
	return NamePlate.is_unlocked(id, _vault_prizes)


func _on_plate_pressed(id: String) -> void:
	_see(id)
	_shown_plate = id
	if _profile != null and _plate_unlocked(id):
		_equip_sound(_profile.plate_id != id, "plate", id)
		_profile.set_plate(id)
	_refresh()


## The padlock (locked) and the gold tick (in use) on a tile's corner.
func _add_marks(tile: Button) -> void:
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
		var center := Vector2(-32, 32)
		Stamp.draw_disc(tick, center, 22.0, Palette.GOLD_DARK)
		Stamp.draw_disc(tick, center, 19.5, Palette.GOLD)
		tick.draw_texture_rect(CHECK_ICON, Rect2(center - Vector2.ONE * 13.0, Vector2.ONE * 26.0), false))
	tile.add_child(tick)


func _tile_unlocked(id: String) -> bool:
	if _tab == Tab.PLATE:
		return _plate_unlocked(id)
	return _is_unlocked(id, _tab == Tab.AVATAR)


func _is_unlocked(id: String, is_avatar: bool) -> bool:
	return AvatarCatalog.is_unlocked(id, _level) if is_avatar else FrameCatalog.is_unlocked(id, _tracker, _level, _vault_prizes)


## A soft latch and glint when something new is put on.
func _equip_sound(changed: bool, kind: String, id: String) -> void:
	if not changed:
		return
	if feedback != null:
		feedback.play(Feedback.Sound.EQUIP)
	Analytics.event("equip", {"item_id": id if not id.is_empty() else "none", "kind": kind, "from": "customize"})


## Any tile tries itself on; an unlocked one is chosen and saved too.
func _on_tile_pressed(id: String, is_avatar: bool) -> void:
	if is_avatar:
		_shown_avatar = id
		if _profile != null and _is_unlocked(id, true):
			_equip_sound(_profile.avatar_id != id, "avatar", id)
			_profile.set_avatar(id)
	else:
		_see(id)
		_shown_frame = id
		if _profile != null and _is_unlocked(id, false):
			_equip_sound(_profile.frame_id != id, "frame", id)
			_profile.set_frame(id)
	_refresh()


## The preview's arrows: try on the previous or next choice in the open tab
## (an unlocked one is chosen too, like a tap on its tile).
func _step(step: int) -> void:
	var ids: Array = _tiles.keys()
	if ids.is_empty():
		return
	var shown: String = [_shown_avatar, _shown_frame, _shown_plate][int(_tab)]
	var at := maxi(ids.find(shown), 0)
	var next: String = ids[posmod(at + step, ids.size())]
	if _tab == Tab.PLATE:
		_on_plate_pressed(next)
	else:
		_on_tile_pressed(next, _tab == Tab.AVATAR)
	_scroll.ensure_control_visible(_tiles[next])


func _refresh() -> void:
	AvatarCatalog.apply_to(_preview_picture, _shown_avatar)
	_preview_frame.frame_id = _shown_frame
	_preview_frame.visible = _shown_frame != FrameCatalog.NONE
	var half := CROWNED_HALF if _shown_frame == FrameCatalog.SOVEREIGN else PREVIEW_HALF
	_preview_picture.offset_left = -half
	_preview_picture.offset_right = half
	_preview_picture.offset_top = -half
	_preview_picture.offset_bottom = half
	_preview_frame.fit_around(_preview_picture)
	var chosen := ""
	if _profile != null:
		chosen = [_profile.avatar_id, _profile.frame_id, _profile.plate_id][int(_tab)]
	var shown: String = [_shown_avatar, _shown_frame, _shown_plate][int(_tab)]
	var open := _tile_unlocked(shown)
	_preview_name.text = _profile.player_name if _profile != null else ""
	# The plate tried on (or the one worn) behind the name, sized to it.
	var plate := _shown_plate if _tab == Tab.PLATE else (_profile.plate_id if _profile != null and _plate_unlocked(_profile.plate_id) else "")
	_preview_plate.plate_id = plate
	_preview_name.add_theme_color_override("font_color", NamePlate.ink_of(plate))
	var font := _preview_name.get_theme_font("font")
	var name_width := font.get_string_size(_preview_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x if font != null else 300.0
	_preview_plate.custom_minimum_size = Vector2(name_width + 170.0, 84) if not plate.is_empty() else Vector2(name_width, 56)
	if open:
		_preview_note.text = "Equipped" if shown == chosen else ""
		_preview_note.remove_theme_color_override("font_color")
	else:
		var hint := ""
		match _tab:
			Tab.AVATAR:
				hint = "Clear level %d" % AvatarCatalog.UNLOCK_LEVEL
			Tab.FRAME:
				hint = FrameCatalog.unlock_hint(shown)
			Tab.PLATE:
				hint = "In the Shop's Royal Set" if NamePlate.is_shop(shown) else "%s · found in Vault chests" % VaultTrack.RARITY_NAMES[VaultTrack.prize(shown)["rarity"]]
		_preview_note.text = "Locked · " + hint
		_preview_note.add_theme_color_override("font_color", Palette.GOLD)
	for id: String in _tiles:
		var tile := _tiles[id]
		var box := PopupStyle.secondary_box()
		box.set_corner_radius_all(30)
		box.anti_aliasing = true
		if id == chosen:
			box.border_color = Palette.GOLD
			box.set_border_width_all(4)
			box.bg_color = Palette.SOFT_BUTTON.lerp(Palette.GOLD, 0.3 if Palette.is_light else 0.16)
		for state: String in ["normal", "hover", "pressed", "focus"]:
			tile.add_theme_stylebox_override(state, box)
		var unlocked := _tile_unlocked(id)
		(tile.get_node("Lock") as Control).visible = not unlocked
		(tile.get_node("Tick") as Control).visible = id == chosen and unlocked
		tile.modulate.a = 1.0 if unlocked else 0.6


func show_plates() -> void:
	_show_tab(Tab.PLATE)


func get_tile(id: String) -> Button:
	return _tiles.get(id)


func show_frames() -> void:
	_show_tab(Tab.FRAME)


func get_preview_note() -> String:
	return _preview_note.text


func get_preview_frame() -> AnimatedFrame:
	return _preview_frame
