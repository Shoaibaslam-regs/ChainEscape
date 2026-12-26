class_name VaultSheet
extends Control
## The Vault: opened from the Vault pill on Home and the countdown on Level
## finish. Its treasure chests: the ones won and waiting (OPEN CHEST draws a
## random prize: see VaultTrack), or how far the next Vault is; the odds of
## each rarity (never which prize comes next); and the collection, found
## prizes bright, the rest dimmed. Built in code, in the shared pop-up style.

signal closed
## OPEN CHEST: the player opens a waiting chest.
signal open_requested
## The Rewards screen: SEE ALL (id "") or a tap on a prize tile (its id).
signal rewards_requested(id: String)

const COLUMNS := 3

var _card := PanelContainer.new()
var _content := VBoxContainer.new()
var _overline := Label.new()
var _hero := VaultChest.new()
var _title := MetalLabel.new()
var _distance := Label.new()
var _open_button := Button.new()
var _odds := HBoxContainer.new()
var _collection_rule: Control
var _scroll := ScrollContainer.new()
var _grid := GridContainer.new()
var _close_button := Button.new()
var _glow: Tween
var _shine: ShineSweep
var _to_open: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			close())
	add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	margin.add_theme_constant_override("margin_top", 70)
	margin.add_theme_constant_override("margin_bottom", 50)
	add_child(margin)
	var box := PopupStyle.card_box(Palette.GOLD)
	box.content_margin_left = 28
	box.content_margin_right = 28
	box.content_margin_top = 30
	box.content_margin_bottom = 28
	_card.add_theme_stylebox_override("panel", box)
	_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(_card)
	_content.add_theme_constant_override("separation", 10)
	_card.add_child(_content)

	_overline.theme_type_variation = &"OverlineLabel"
	_overline.text = "THE VAULT"
	_overline.add_theme_color_override("font_color", Palette.for_mode(Palette.GOLD))
	_overline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_overline)
	# The chest: glowing when one is waiting.
	_hero.view = VaultChest.CLOSED_BOX
	_hero.custom_minimum_size = Vector2(0, 190)
	_content.add_child(_hero)
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", 44)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_title)
	_distance.theme_type_variation = &"CaptionLabel"
	_distance.add_theme_font_size_override("font_size", 23)
	_distance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_distance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(_distance)
	_open_button.name = "OpenChestButton"
	_open_button.custom_minimum_size = Vector2(0, 96)
	_open_button.text = "OPEN CHEST"
	_open_button.add_theme_font_override("font", GameTheme.font(900))
	_open_button.add_theme_font_size_override("font_size", 34)
	_open_button.pressed.connect(_on_open)
	PopupStyle.style_primary(_open_button)
	_content.add_child(_open_button)
	_shine = PopupStyle.add_shine(_open_button)
	_odds.alignment = BoxContainer.ALIGNMENT_CENTER
	_odds.add_theme_constant_override("separation", 10)
	_content.add_child(_odds)

	_collection_rule = _rule_label("COLLECTION")
	# SEE ALL: every reward, to browse and preview (the Rewards screen).
	var see_all := Button.new()
	see_all.name = "SeeAllButton"
	see_all.flat = true
	see_all.text = "SEE ALL ›"
	see_all.add_theme_font_override("font", GameTheme.font(900))
	see_all.add_theme_font_size_override("font_size", 18)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		see_all.add_theme_color_override(state, Palette.for_mode(Palette.GOLD_DARK))
	see_all.pressed.connect(func() -> void: rewards_requested.emit(""))
	_collection_rule.add_child(see_all)
	_content.add_child(_collection_rule)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Swiped with a finger (tiles let drags through), no bar.
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 14
	_content.add_child(_scroll)
	_grid.columns = COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	_scroll.add_child(_grid)

	_close_button.custom_minimum_size = Vector2(0, 84)
	_close_button.text = "CLOSE"
	_close_button.add_theme_font_override("font", GameTheme.font(900))
	_close_button.add_theme_font_size_override("font_size", 30)
	_close_button.pressed.connect(close)
	PopupStyle.style_secondary(_close_button)
	_content.add_child(_close_button)


## Shows the Vault for a player whose highest cleared level is
## [param highest_completed], who has found [param owned] and has
## [param to_open] chests waiting. [param animate]: the pop-up's entrance.
func open(highest_completed: int, owned: PackedStringArray, to_open: int, animate: bool = true) -> void:
	_to_open = to_open
	var next_number := VaultTrack.vaults_up_to(highest_completed) + 1
	var next_level := VaultTrack.vault_level(next_number)
	var distance := next_level - highest_completed
	var away := "your next level!" if distance <= 1 else "%d levels to go" % distance
	if to_open > 0:
		_title.text = "YOUR CHEST IS HERE" if to_open == 1 else "%d CHESTS TO OPEN" % to_open
		_distance.text = "What's inside is a surprise!"
	else:
		_title.text = "VAULT %d" % next_number
		_distance.text = "Level %d  ·  %s\nClear it to win a treasure chest" % [next_level, away]
	_open_button.visible = to_open > 0
	_hero.gem_glow = 0.9 if to_open > 0 else 0.25
	_hero.aura = 0.7 if to_open > 0 else 0.0
	_fill_odds(owned)
	_fill_collection(owned)
	if animate or not visible:
		PopupStyle.play_open(self, _card, _content)
	else:
		show()
	_start_glow()
	if to_open > 0:
		_shine.start(0.4)
	else:
		_shine.stop()


func close() -> void:
	if _glow != null and _glow.is_valid():
		_glow.kill()
	_shine.stop()
	if visible:
		hide()
		closed.emit()


func handle_back() -> bool:
	close()
	return true


func get_title_text() -> String:
	return _title.text


func get_open_button() -> Button:
	return _open_button


func get_odds_text() -> String:
	var parts: Array[String] = []
	for chip: Node in _odds.get_children():
		parts.append((chip.get_node("Text") as Label).text)
	return "  ".join(parts)


## Collection tiles: [code]{id: found}[/code].
func get_collection() -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	for tile: Node in _grid.get_children():
		found[String(tile.get_meta("id"))] = bool(tile.get_meta("found"))
	return found


func _on_open() -> void:
	if _to_open <= 0:
		return
	open_requested.emit()


## The waiting chest's gem pulses and its light breathes.
func _start_glow() -> void:
	if _glow != null and _glow.is_valid():
		_glow.kill()
	if _to_open <= 0:
		return
	_glow = create_tween().set_loops()
	_glow.tween_property(_hero, "gem_glow", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	_glow.parallel().tween_property(_hero, "leaks", 0.6, 0.7).set_trans(Tween.TRANS_SINE)
	_glow.tween_property(_hero, "gem_glow", 0.55, 0.7).set_trans(Tween.TRANS_SINE)
	_glow.parallel().tween_property(_hero, "leaks", 0.15, 0.7).set_trans(Tween.TRANS_SINE)


## A small key of the rarities still to find, each name in its colour (the
## colour of those prizes' tile borders).
func _fill_odds(owned: PackedStringArray) -> void:
	for child: Node in _odds.get_children():
		_odds.remove_child(child)
		child.queue_free()
	if VaultTrack.remaining(owned).is_empty():
		var done := Label.new()
		done.name = "Chip"
		done.theme_type_variation = &"CaptionLabel"
		done.add_theme_font_size_override("font_size", 21)
		done.text = "Every prize found · chests now hold %d coins + %d diamonds" % [VaultTrack.WALLET_COINS, VaultTrack.WALLET_DIAMONDS]
		var holder := Control.new()
		holder.custom_minimum_size = done.get_combined_minimum_size()
		done.name = "Text"
		holder.add_child(done)
		_odds.add_child(holder)
	else:
		var odds := VaultTrack.odds(owned)
		var share := 1.0 - (VaultTrack.CREST_CHANCE if not VaultTrack.remaining_crests(owned).is_empty() else 0.0)
		for rarity: String in VaultTrack.RARITIES:
			if odds[rarity] > 0.0:
				_add_odds_chip(VaultTrack.RARITY_NAMES[rarity].to_upper(), VaultTrack.RARITY_COLORS[rarity])
	if not VaultTrack.remaining_crests(owned).is_empty():
		_add_odds_chip("CREST FRAME", VaultTrack.RARITY_COLORS[VaultTrack.MYTHIC])


func _add_odds_chip(label: String, color: Color) -> void:
	var chip := MarginContainer.new()
	var text := Label.new()
	text.name = "Text"
	text.add_theme_font_override("font", GameTheme.font(800))
	text.add_theme_font_size_override("font_size", 14)
	text.add_theme_color_override("font_color", _ink(color))
	text.text = label
	chip.add_child(text)
	_odds.add_child(chip)


func _fill_collection(owned: PackedStringArray) -> void:
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	var found := 0
	var all := VaultTrack.collection()
	for entry: Dictionary in all:
		var has := owned.has(entry["id"])
		if has:
			found += 1
		_grid.add_child(_make_tile(entry, has))
	(_collection_rule.get_node("Text") as Label).text = "COLLECTION  %d / %d" % [found, all.size()]


## A prize: its icon and name, the border in its rarity's colour; dimmed
## with a "?" until found.
func _make_tile(entry: Dictionary, found: bool) -> Control:
	var color := VaultTrack.RARITY_COLORS[entry["rarity"]]
	var tile := PanelContainer.new()
	tile.set_meta("id", entry["id"])
	tile.set_meta("found", found)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Drags fall through to the scroll.
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(color, 0.14) if found else Palette.SOFT_BUTTON
	box.border_color = Color(color, 1.0 if found else 0.6)
	box.set_border_width_all(3)
	box.set_corner_radius_all(16)
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	box.anti_aliasing = true
	tile.add_theme_stylebox_override("panel", box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	tile.add_child(column)
	var icon := VaultIcon.new()
	icon.entry = entry
	icon.custom_minimum_size = Vector2(0, 64)
	if not found:
		icon.modulate = Color(0.6, 0.6, 0.66, 0.3) if Palette.is_light else Color(0.35, 0.35, 0.4, 0.55)
		var mark := Label.new()
		mark.text = "?"
		mark.add_theme_font_override("font", GameTheme.font(900))
		mark.add_theme_font_size_override("font_size", 40)
		mark.add_theme_color_override("font_color", Color(Palette.TEXT, 0.7))
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(0, 64)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		holder.add_child(mark)
		column.add_child(holder)
	else:
		column.add_child(icon)
	# A tap opens the reward's preview (drags still scroll).
	var tap := Button.new()
	tap.name = "Preview"
	tap.flat = true
	tap.focus_mode = Control.FOCUS_NONE
	tap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	PopupStyle.tap_in_scroll(tap, _scroll, func() -> void: rewards_requested.emit(String(entry["id"])))
	tile.add_child(tap)
	var name := Label.new()
	name.add_theme_font_override("font", GameTheme.font(800))
	name.add_theme_font_size_override("font_size", 20)
	name.add_theme_color_override("font_color", Palette.TEXT if found else Palette.TEXT_SECONDARY)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.text = String(entry["name"])
	column.add_child(name)
	return tile


## Rarity colours read darker on the light background.
static func _ink(color: Color) -> Color:
	return color.darkened(0.3) if Palette.is_light else color


func _rule_label(text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	for index: int in 3:
		if index == 1:
			var label := Label.new()
			label.name = "Text"
			label.theme_type_variation = &"OverlineLabel"
			label.add_theme_font_size_override("font_size", 18)
			label.add_theme_color_override("font_color", Palette.for_mode(Palette.GOLD))
			label.text = text
			row.add_child(label)
		else:
			var line := ColorRect.new()
			line.color = Color(Palette.for_mode(Palette.GOLD), 0.5)
			line.custom_minimum_size = Vector2(0, 2)
			line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(line)
	return row
