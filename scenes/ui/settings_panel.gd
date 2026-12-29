class_name SettingsPanel
extends Control
## Settings (Figma "Settings"), opened from Home or from Pause: sound and
## touch, display, the way to Arrow style, and Reset progress, which asks
## before it erases anything. Each change is saved immediately.

## Faded in: nothing behind the page shows any more.
signal covered
signal closed
signal settings_changed
signal reset_confirmed
## TEST (debug builds only): show the "New arrow skin" pop-up for a theme.
signal test_skin_popup_requested(theme_id: String)
## TEST (debug builds only): play the chest opening for a Vault prize.
signal test_chest_requested(prize_id: String)
## TEMPORARY (debug builds only): open the Test screen.
signal test_screen_requested

## Credits for what the game uses from others (all free for any use; see
## docs/audio_previews/MUSIC_SOURCES.md). Everything else is made for the game.
const INFO := preload("res://assets/icons/setting_info.svg")
const USAGE := preload("res://assets/icons/setting_usage.svg")

## The switch's room (the design's 52 x 30 switch at the icons' scale).
const SWITCH_SIZE := Vector2i(96, 55)
const CHEVRON := preload("res://assets/icons/chevron_right.svg")
const ARROW := preload("res://assets/icons/stat_arrow.svg")
const RESTART := preload("res://assets/icons/restart.svg")
const DANGER := [Color("B8392B"), Color("F08C82")]
const DANGER_FILL := [Color("FBE3DE"), Color("3A211F")]
## Each block of switches: its heading, then [setting, words, note, icon].
const SWITCHES: Array[Array] = [
	["SOUND AND TOUCH", [
		["sound_enabled", "Sound effects", "", preload("res://assets/icons/setting_sound.svg")],
		["button_sounds_enabled", "Click", "", preload("res://assets/icons/setting_click.svg")],
		["music_enabled", "Music", "", preload("res://assets/icons/setting_music.svg")],
		["vibration_enabled", "Vibration", "", preload("res://assets/icons/setting_vibration.svg")],
	]],
	["DISPLAY", [
		["dark_mode", "Dark mode", "", preload("res://assets/icons/setting_dark.svg")],
		["reduced_motion", "Reduce motion", "Stills the moving backgrounds", preload("res://assets/icons/setting_motion.svg")],
	]],
]
const INNER := 358.0

var _settings: SettingsStore
var _points := 0
var _profile: ProfileStore
var _owned := PackedStringArray()

var _guard: TapGuard
var _scroll: ScrollContainer
var _holder: Control
var _canvas: Control
var _back: Button
var _title: Label
var _toggles: Dictionary[String, CheckButton] = {}
## The page from top to bottom: each block's nodes are placed by _fit().
var _blocks: Array[Control] = []
var _rows: Array[Control] = []
var _style_row: Button
var _style_gift: GiftBadge
var _reset_card: Control
var _reset_row: Button
var _credits_row: Button
var _credits: CreditsPage
var _confirm: Control
var _confirm_what: Label
var _confirm_cancel: Button
var _confirm_reset: Button
var _footer: Control
var _version: Label
var _tests: Control
var _asking := false
var _page: ArrowStylePage
var _preview := ThemePreviewPanel.new()
## Asked before a purchase from the preview (null while nothing is asked).
var _purchase: PurchaseConfirm
## The tab the open preview belongs to.
var _previewed := ArrowStylePage.Tab.THEME
var _feedback: Feedback
var _built_light := true


func _ready() -> void:
	_build()
	resized.connect(_fit)
	add_child(_preview)
	_preview.use_requested.connect(func(id: String) -> void:
		_preview.close()
		_page.choose(_previewed, id))
	_preview.buy_requested.connect(_ask_purchase)


## [param points] decides which arrow themes are unlocked; [param profile]
## holds the chosen trail, chains and lock break and [param owned_trails] the
## Vault prizes found.
func open(settings: SettingsStore, points: int = 0, profile: ProfileStore = null, owned_trails: PackedStringArray = PackedStringArray()) -> void:
	_settings = settings
	_points = points
	_profile = profile
	_owned = owned_trails
	if _built_light != Palette.is_light:
		_rebuild()
	_page.visible = false
	_show_values()
	_show_confirm(false)
	_scroll.scroll_vertical = 0
	show()
	modulate.a = 0.0
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 1.0, 0.18)
	fade.tween_callback(covered.emit)


## Nothing behind the page shows.
func is_covering() -> bool:
	return visible and modulate.a >= 1.0


func close() -> void:
	hide()
	closed.emit()


func _show_values() -> void:
	if _settings == null:
		return
	for setting: String in _toggles:
		_toggles[setting].set_pressed_no_signal(bool(_settings.get(setting)))
		(_toggles[setting].get_node("Switch") as SmoothSwitch).snap()
	_count_gifts()
	_page.open(_settings, _points, _profile, _owned)


func _count_gifts() -> void:
	_style_gift.count = GiftBadge.count_of(ProgressStore.NEW_IN_SETTINGS)


func _on_toggle(pressed: bool, setting: String) -> void:
	if _settings == null:
		return
	if _guard.is_drag():
		# The page was scrolled with a finger on the switch.
		_toggles[setting].set_pressed_no_signal(not pressed)
		return
	_settings.set(setting, pressed)
	_settings.save_settings()
	if setting == "share_usage":
		Analytics.set_enabled(pressed)
	settings_changed.emit()
	if setting == "dark_mode":
		# Every colour here is its mode's own: built again in the new one,
		# once the switch has slid across.
		if not _settings.reduced_motion:
			await get_tree().create_timer(SmoothSwitch.SECONDS).timeout
		_rebuild.call_deferred()
	elif setting == "reduced_motion":
		for row: CheckButton in _toggles.values():
			(row.get_node("Switch") as SmoothSwitch).calm = pressed


# --- Arrow style --------------------------------------------------------------

func open_arrow_style() -> void:
	if _settings == null:
		return
	_page.open(_settings, _points, _profile, _owned)
	_page.visible = true
	if _settings.reduced_motion:
		return
	_page.modulate.a = 0.0
	_page.position.x = DesignKit.px(40)
	var tween := create_tween().set_parallel()
	tween.tween_property(_page, "modulate:a", 1.0, 0.16)
	tween.tween_property(_page, "position:x", 0.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close_arrow_style() -> void:
	_page.visible = false
	_count_gifts()


func open_credits() -> void:
	_credits.visible = true
	if _settings != null and _settings.reduced_motion:
		return
	_credits.modulate.a = 0.0
	_credits.position.x = DesignKit.px(40)
	var tween := create_tween().set_parallel()
	tween.tween_property(_credits, "modulate:a", 1.0, 0.16)
	tween.tween_property(_credits, "position:x", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close_credits() -> void:
	_credits.visible = false


func is_credits_open() -> bool:
	return _credits.visible


func get_credits_page() -> CreditsPage:
	return _credits


func get_credits_row() -> Button:
	return _credits_row


func is_arrow_style_open() -> bool:
	return _page.visible


func get_arrow_style_page() -> ArrowStylePage:
	return _page


## Taps a theme's tile (tests use this like a player's tap).
func choose_theme(id: String) -> void:
	_page.choose(ArrowStylePage.Tab.THEME, id)


## PREVIEW: what was last tapped, on a full sample board.
func preview_theme() -> void:
	_page.get_preview_button().pressed.emit()


func _open_preview(tab: ArrowStylePage.Tab, id: String, look: Dictionary) -> void:
	_previewed = tab
	_preview.calm = _settings.reduced_motion
	move_child(_preview, -1)
	var used := _page.get_chosen(tab) == id
	if tab == ArrowStylePage.Tab.THEME:
		_preview.open(look, ArrowTheme.is_unlocked(id, _points), used, _points)
	else:
		_preview.open_part(look, id, ArrowStylePage.TAB_WORDS[tab], _page.get_shown_name(), _page.owns(tab, id), used, _page.get_status())


## BUY in the preview asks first, like the Shop.
func _ask_purchase(product: String) -> void:
	if ShopStore.current == null or not ShopStore.current.can_buy(product):
		return
	if _purchase != null:
		_purchase.queue_free()
	_purchase = PurchaseConfirm.new()
	_purchase.calm = _settings.reduced_motion
	add_child(_purchase)
	_purchase.confirmed.connect(_buy)
	_purchase.ask(product, ShopStore.current.price_of(product), ShopScreen.line_of(product))


## Themes and chains only: nothing to hand out but the item itself.
func _buy(product: String) -> void:
	if ShopStore.current.buy(product, null, null).is_empty():
		return
	_page.refresh()
	# The same preview again, now with USE.
	preview_theme()
	_preview.say_bought()


func get_purchase_confirm() -> PurchaseConfirm:
	return _purchase


## For the theme preview's sounds.
func set_feedback(feedback: Feedback) -> void:
	_feedback = feedback
	_preview.set_feedback(feedback)
	if _page != null:
		_page.feedback = feedback


func get_preview_panel() -> ThemePreviewPanel:
	return _preview


## Back closes what is on top first: the purchase question, the big preview, Arrow style, then the
## reset question.
func handle_back() -> bool:
	if _purchase != null and _purchase.visible:
		_purchase.close()
		return true
	if _preview.visible:
		_preview.close()
		return true
	if _credits.visible:
		close_credits()
		return true
	if _page.visible:
		close_arrow_style()
		return true
	if _asking:
		_show_confirm(false)
		return true
	return false


# --- For the tests ------------------------------------------------------------

func get_toggle(setting: String) -> CheckButton:
	return _toggles.get(setting)


func get_dark_mode_toggle() -> CheckButton:
	return _toggles["dark_mode"]


func get_back_button() -> Button:
	return _back


func get_arrow_style_row() -> Button:
	return _style_row


func get_arrow_style_gift() -> GiftBadge:
	return _style_gift


func get_version_label() -> Label:
	return _version


func get_reset_row() -> Button:
	return _reset_row


func is_asking_reset() -> bool:
	return _asking


func get_cancel_reset_button() -> Button:
	return _confirm_cancel


func get_test_skin_button() -> Button:
	return find_child("TestSkinPopupButton", true, false) as Button


# --- Reset --------------------------------------------------------------------

## The question takes the row's place.
func _show_confirm(asking: bool) -> void:
	_asking = asking
	_reset_row.visible = not asking
	_confirm.visible = asking
	_fit()
	if asking:
		# In view on short phones too.
		_scroll.set_deferred("scroll_vertical", 10000)


func _on_reset_confirmed() -> void:
	_show_confirm(false)
	reset_confirmed.emit()


# --- Layout -------------------------------------------------------------------

## Design heights: everything fits a 16:9 phone with slimmer rows and gaps.
func _fit() -> void:
	if _canvas == null or size.x <= 0.0:
		return
	var fit := DesignKit.fit_of(size.x)
	_canvas.scale = Vector2(fit, fit)
	_canvas.position.x = (size.x - DesignKit.px(DesignKit.WIDTH) * fit) * 0.5
	var tall := size.y / (DesignKit.K * fit)
	var roomy := clampf(inverse_lerp(690.0, 840.0, tall), 0.0, 1.0)
	var row := roundf(lerpf(46.0, 56.0, roomy))
	var y := lerpf(18.0, DesignKit.top_of(tall), roomy)
	_back.position.y = DesignKit.px(y)
	DesignKit.set_y(_title, y)
	y += lerpf(54.0, 68.0, roomy)
	for block: Control in _blocks:
		block.position.y = DesignKit.px(y)
		var heading := 17.0 + lerpf(4.0, 7.0, roomy)
		var card := block.get_node("Card") as Control
		card.position.y = DesignKit.px(heading)
		var rows: Array = card.get_meta("rows")
		var inside := 4.0
		for index: int in rows.size():
			var line := rows[index] as Control
			line.position.y = DesignKit.px(inside)
			line.size.y = DesignKit.px(row)
			for part: Control in line.get_meta("parts"):
				part.position.y = (line.size.y - part.size.y) * 0.5
			inside += row
			var divider := card.get_node_or_null("Divider%d" % index) as Control
			if divider != null:
				divider.position.y = DesignKit.px(inside)
				inside += 1.0
		if block == _reset_card and _asking:
			inside = 128.0
		card.size.y = DesignKit.px(inside + 4.0)
		y += heading + inside + 4.0 + lerpf(7.0, 20.0, roomy)
	# Wrapped lines: their heights were measured before they had a width.
	_confirm_what.size = Vector2(DesignKit.px(326), DesignKit.px(40))
	_footer.position.y = DesignKit.px(y - lerpf(3.0, 2.0, roomy))
	y += lerpf(30.0, 36.0, roomy)
	if _tests != null:
		_tests.position.y = DesignKit.px(y + 6.0)
		y += 56.0
	_canvas.size = Vector2(DesignKit.px(DesignKit.WIDTH), DesignKit.px(y))
	_holder.custom_minimum_size = Vector2(0, _canvas.size.y * fit)


# --- Building -----------------------------------------------------------------

func _rebuild() -> void:
	var styling := _page.visible
	var at := _scroll.scroll_vertical
	for node: Node in [_guard, _scroll, _page, _credits]:
		remove_child(node)
		node.queue_free()
	_build()
	move_child(_preview, -1)
	_show_values()
	_show_confirm(false)
	_page.visible = styling
	_scroll.set_deferred("scroll_vertical", at)


func _build() -> void:
	_built_light = Palette.is_light
	_toggles.clear()
	_blocks.clear()
	_guard = TapGuard.new()
	add_child(_guard)
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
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
	_back = DesignKit.back_button("BackButton")
	_back.position.x = DesignKit.px(16)
	_back.pressed.connect(close)
	_canvas.add_child(_back)
	_title = DesignKit.text("Settings", 900, 28, DesignKit.INK)
	DesignKit.line(_title, 76, 46, 290, 46, _canvas)
	for group: Array in SWITCHES:
		var rows: Array[Control] = []
		for entry: Array in group[1]:
			rows.append(_switch_row(entry[0], entry[1], entry[2], entry[3]))
		_block(group[0], rows)
	_style_row = _link_row("ArrowStyleRow", "Arrow style", "Theme, trail, chains and locks", ARROW, DesignKit.CREAM, DesignKit.INK)
	_guard.tap(_style_row, open_arrow_style)
	_block("ARROWS", [_style_row])
	_style_gift = GiftBadge.attach(_style_row, 30.0)
	_style_gift.offset_left = DesignKit.px(-52)
	_style_gift.offset_right = _style_gift.offset_left + 30.0
	_style_gift.offset_top = DesignKit.px(20)
	_style_gift.offset_bottom = _style_gift.offset_top + 30.0
	_reset_row = _link_row("ResetRow", "Reset progress", "Asks before it erases anything", RESTART, DANGER_FILL, DANGER)
	_guard.tap(_reset_row, _show_confirm.bind(true))
	_reset_card = _block("YOUR GAME", [_reset_row])
	_build_confirm(_reset_card.get_node("Card") as Control)
	_credits_row = _link_row("CreditsRow", "Privacy & credits", "Usage data, music, sounds, fonts", INFO, DesignKit.CREAM, DesignKit.INK)
	_guard.tap(_credits_row, open_credits)
	_block("ABOUT", [_credits_row])
	_build_footer()
	_tests = null
	if BuildKind.has_test_tools():
		_build_tests()
	_page = ArrowStylePage.new()
	_page.feedback = _feedback
	_page.name = "ArrowStyle"
	_page.visible = false
	_page.back_requested.connect(close_arrow_style)
	_page.style_changed.connect(settings_changed.emit)
	_page.preview_requested.connect(_open_preview)
	add_child(_page)
	_credits = CreditsPage.new()
	_credits.name = "Credits"
	_credits.visible = false
	_credits.back_requested.connect(close_credits)
	add_child(_credits)
	_credits.add_privacy(_switch_row("share_usage", "Share usage data", "Play stats and crash reports", USAGE))
	_fit()


## A heading with its card of rows under it, a thin line between them.
func _block(heading: String, rows: Array[Control]) -> Control:
	var block := Control.new()
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(block)
	DesignKit.line(DesignKit.text(heading, 900, 12, DesignKit.KICKER, 1.5), 20, 0, 340, 16, block)
	var card := DesignKit.card()
	card.name = "Card"
	DesignKit.place(card, 16, 24, INNER, 64, block)
	for index: int in rows.size():
		card.add_child(rows[index])
		if index < rows.size() - 1:
			var divider := ColorRect.new()
			divider.name = "Divider%d" % index
			divider.color = Color(DesignKit.pick(DesignKit.EDGE), 0.6 if Palette.is_light else 0.9)
			divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
			DesignKit.place(divider, 14, 0, INNER - 28, 1, card)
	card.set_meta("rows", rows)
	_blocks.append(block)
	return block


## What every row starts with: its icon on a soft square, its words and the
## small line under them.
func _fill_row(row: Control, words: String, note: String, icon: Texture2D, fill: Variant, ink: Variant) -> void:
	DesignKit.place(row, 0, 0, INNER, 56)
	var parts: Array[Control] = []
	var square := DesignKit.panel(DesignKit.box(fill, Color.TRANSPARENT, 12))
	DesignKit.place(square, 14, 9, 38, 38, row)
	DesignKit.place(DesignKit.picture(icon), 8, 8, 22, 22, square)
	parts.append(square)
	var text := Control.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	DesignKit.place(text, 64, 10, 220, 19 if note.is_empty() else 35, row)
	DesignKit.line(DesignKit.text(words, 800, 15, ink), 0, -3.5, 220, 19, text)
	if not note.is_empty():
		DesignKit.line(DesignKit.text(note, 700, 12, DesignKit.MUTED), 0, 15, 220, 16, text)
	parts.append(text)
	row.set_meta("parts", parts)


static var _switch_room: ImageTexture


static func _clear_switch() -> ImageTexture:
	if _switch_room == null:
		var image := Image.create_empty(SWITCH_SIZE.x, SWITCH_SIZE.y, false, Image.FORMAT_RGBA8)
		_switch_room = ImageTexture.create_from_image(image)
	return _switch_room


## The whole row switches it.
func _switch_row(setting: String, words: String, note: String, icon: Texture2D) -> Control:
	var row := CheckButton.new()
	row.name = setting
	row.focus_mode = Control.FOCUS_NONE
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var bare := StyleBoxEmpty.new()
	bare.content_margin_right = DesignKit.px(13)
	DesignKit.dress(row, bare)
	row.add_theme_constant_override("icon_max_width", 0)
	# A clear picture keeps the switch's room; SmoothSwitch draws it and
	# slides between on and off.
	var room := _clear_switch()
	for state: String in ["checked", "checked_disabled", "checked_mirrored", "unchecked", "unchecked_disabled", "unchecked_mirrored"]:
		row.add_theme_icon_override(state, room)
	_fill_row(row, words, note, icon, DesignKit.CREAM, DesignKit.INK)
	var switch := SmoothSwitch.new()
	switch.calm = _settings != null and _settings.reduced_motion
	switch.attach(row, Vector2(room.get_size()), bare.content_margin_right)
	row.toggled.connect(_on_toggle.bind(setting))
	_toggles[setting] = row
	return row


func _link_row(node_name: String, words: String, note: String, icon: Texture2D, fill: Variant, ink: Variant) -> Button:
	var row := DesignKit.button(node_name)
	_fill_row(row, words, note, icon, fill, ink)
	var chevron := DesignKit.picture(CHEVRON, DesignKit.pick(DesignKit.KICKER))
	DesignKit.place(chevron, 328, 20, 16, 16, row)
	(row.get_meta("parts") as Array[Control]).append(chevron)
	return row


func _build_confirm(card: Control) -> void:
	_confirm = Control.new()
	_confirm.name = "ConfirmReset"
	_confirm.visible = false
	_confirm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	DesignKit.place(_confirm, 0, 0, INNER, 132, card)
	DesignKit.line(DesignKit.text("Reset all progress?", 900, 16, DANGER), 16, 13, 326, 22, _confirm)
	var what := DesignKit.text("Levels, points, hints, streaks and achievements start over. Purchases stay. This can't be undone.", 700, 12, DesignKit.MUTED)
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	what.add_theme_constant_override("line_spacing", -12)
	DesignKit.place(what, 16, 33, 326, 40, _confirm)
	_confirm_what = what
	_confirm_cancel = DesignKit.button("CancelResetButton", DesignKit.box(DesignKit.CREAM, Color.TRANSPARENT, 14))
	_confirm_reset = DesignKit.button("ConfirmResetButton", DesignKit.box(Color("C0473A"), Color.TRANSPARENT, 14))
	for pair: Array in [[_confirm_cancel, "Cancel", DesignKit.CREAM_INK, 16.0], [_confirm_reset, "Reset", Color.WHITE, 183.0]]:
		DesignKit.place(pair[0], pair[3], 80, 159, 42, _confirm)
		DesignKit.line(DesignKit.text(pair[1], 900, 15, pair[2]), 0, 0, 159, 42, pair[0], HORIZONTAL_ALIGNMENT_CENTER)
	_confirm_cancel.pressed.connect(_show_confirm.bind(false))
	_confirm_reset.pressed.connect(_on_reset_confirmed)


func _build_footer() -> void:
	_footer = Control.new()
	_footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	DesignKit.place(_footer, 0, 0, DesignKit.WIDTH, 80, _canvas)
	# Only the version: credits and licences have their own page (ABOUT).
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	_version = DesignKit.text("Version %s" % version, 600, 11, DesignKit.MUTED)
	_version.name = "VersionLabel"
	DesignKit.line(_version, 30, 0, 330, 18, _footer, HORIZONTAL_ALIGNMENT_CENTER)


# --- TEST, debug builds only (never in a release build) -------------------------

var _test_skin_index := 0
var _test_chest_index := 0


## A small row under everything else: the "New arrow skin" pop-up, the chest
## opening and the Test screen.
func _build_tests() -> void:
	_tests = Control.new()
	_tests.name = "TestRow"
	_tests.mouse_filter = Control.MOUSE_FILTER_IGNORE
	DesignKit.place(_tests, 16, 0, INNER, 34, _canvas)
	var entries: Array[Array] = [
		["TestSkinPopupButton", "Test pop-up", func() -> void:
			# Each tap: the next theme that points open.
			var earnable := ArrowTheme.THEMES.filter(func(theme: Dictionary) -> bool: return theme.has("icon") and not ArrowTheme.is_shop(theme))
			var theme: Dictionary = earnable[_test_skin_index % earnable.size()]
			_test_skin_index += 1
			test_skin_popup_requested.emit(theme["id"])],
		["TestChestButton", "Test chest", func() -> void:
			# Each tap: a chest with the next prize, every one, then the bonus.
			var prizes: Array[Dictionary] = VaultTrack.collection()
			prizes.append(VaultTrack.WALLET_PRIZE)
			var entry: Dictionary = prizes[_test_chest_index % prizes.size()]
			_test_chest_index += 1
			test_chest_requested.emit(String(entry["id"]))],
		["TestScreenButton", "Test screen", test_screen_requested.emit],
	]
	for index: int in entries.size():
		var button := DesignKit.button(entries[index][0], DesignKit.box(DesignKit.TILE, DesignKit.EDGE, 12))
		DesignKit.place(button, 122.0 * index, 0, 114, 34, _tests)
		DesignKit.line(DesignKit.text(entries[index][1], 800, 12, DesignKit.MUTED), 0, 0, 114, 34, button, HORIZONTAL_ALIGNMENT_CENTER)
		button.pressed.connect(entries[index][2])
