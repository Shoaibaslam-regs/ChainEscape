class_name DailyPopup
extends Control
## The Daily screen's Streak Freeze and Streak Treasure moments, built to the
## Figma Daily flows (390 x 844 design frame, scaled to the screen):
##   RISK       a 7+ day streak missed yesterday and a freeze is held:
##              offer it ("Use Streak Freeze" / "Let my streak reset").
##   CONFIRM    always asked before a freeze is spent (2 / 3 -> 1 / 3).
##   PROTECTED  the freeze melted into the flame: streak saved.
##   NO_FREEZE  the streak is at risk and no freeze is held: how to earn one.
##   TREASURE   a 20-day run is complete: the Vault's own treasure chest
##              (VaultChestPanel) floats in, OPEN plays the same opening and
##              the prize rises: 1 Streak Freeze and 3 hints.
##   FREEZE     what a Streak Freeze is (the first one earned, or "How to earn").
##   CROWN      a 100-day streak won the Sovereign Crown (Figma "Daily ·
##              Sovereign Crown unlocked"): the crown plays its legendary
##              reveal on the player's avatar; EQUIP NOW or Later. Once.
## Popups are always night blue, in light and dark mode alike.

signal play_requested
## The store changed (a freeze was used or a treasure opened).
signal changed
signal closed
## EQUIP NOW on the day-100 crown moment.
signal crown_equip_requested

enum Page { NONE, RISK, CONFIRM, PROTECTED, NO_FREEZE, TREASURE, FREEZE, CROWN }

const K := 720.0 / 390.0
const STAGE := Vector2(390, 844)
const TREASURE_HINTS := 3

const CRYSTAL := preload("res://assets/daily/freeze_crystal.svg")
const CRYSTAL_EMPTY := preload("res://assets/daily/freeze_crystal_empty.svg")
const FREEZE_ICON := preload("res://assets/daily/freeze_icon.svg")
const FLAME := preload("res://assets/daily/streak_flame.svg")
const SHARDS := preload("res://assets/daily/ice_shards.svg")
const SNOW := preload("res://assets/daily/snow.svg")
const CHEST := preload("res://assets/daily/vault_chest.svg")

const BODY := Color("D8DDEA")
const GOLD_LABEL := Color("C9B78E")
const ICE_TEXT := Color("CFEFFF")

var page := Page.NONE

var _store: DailyStore
var _hints: HintStore
var _today := ""
var _missed := ""
## Whether the last treasure added a freeze (false when already full).
var _freeze_added := false
var _dim := ColorRect.new()
var _stage := Control.new()
var _fx := CelebrationFx.new()
var _feedback: Feedback
var _chest := VaultChestPanel.new()
var _reduced_motion := false
var _primary: Button
var _secondary: Button
var _time := 0.0
## Things that move while a page is open: {node, kind, phase}.
var _moving: Array[Dictionary] = []
## The player's avatar, worn by the crown on the day-100 moment.


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	_dim.color = Color("0B0E1A", 0.9)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_stage.name = "Stage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.size = STAGE * K
	add_child(_stage)
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fx)
	_chest.name = "TreasureChest"
	add_child(_chest)
	_chest.open_requested.connect(_claim)
	_chest.collected.connect(_after_treasure)
	resized.connect(_fit)
	_fit()
	set_process(false)


## Shows whatever today calls for (a streak at risk first, then a treasure).
## Returns false when there is nothing to show.
func offer(store: DailyStore, today: String, hints: HintStore = null) -> bool:
	_store = store
	_today = today
	_hints = hints
	_missed = store.freeze_day(today)
	if not _missed.is_empty():
		open(Page.RISK if store.freezes() > 0 else Page.NO_FREEZE)
		return true
	if store.treasure_ready(today):
		open(Page.TREASURE)
		return true
	if _crown_due():
		open(Page.CROWN)
		return true
	return false


## Test screen only: shows [param which] with a sample record.
func test_open(store: DailyStore, today: String, which: Page) -> void:
	_store = store
	_today = today
	_missed = DailyDate.add_days(today, -1)
	if which == Page.PROTECTED:
		_store.use_freeze(_missed)
	open(which)


## The free crown's moment is due: won by the streak, not shown yet, and not
## bought already (then it was the player's anyway; marked shown quietly).
func _crown_due() -> bool:
	if _store == null or not _store.crown_ready():
		return false
	if ShopStore.current != null and ShopStore.current.owns(ShopStore.SOVEREIGN_CROWN):
		_store.mark_crown_shown()
		return false
	return true


## Sounds and the reduced-motion setting, as the Vault's chest uses them.
func set_feedback(feedback: Feedback, reduced_motion: bool = false) -> void:
	_feedback = feedback
	_chest.set_feedback(feedback)
	_reduced_motion = reduced_motion


## The treasure chest (the Vault's), for tests.
func get_chest_panel() -> VaultChestPanel:
	return _chest


func open(which: Page) -> void:
	FramePacer.wake(5.0)
	_chest.close()
	_dim.show()
	_stage.show()
	for child: Node in _stage.get_children():
		_stage.remove_child(child)
		child.queue_free()
	_moving.clear()
	_fx.clear()
	_primary = null
	_secondary = null
	page = which
	_page_sound(which)
	match which:
		Page.RISK: _build_risk()
		Page.CONFIRM: _build_confirm()
		Page.PROTECTED: _build_protected()
		Page.NO_FREEZE: _build_no_freeze()
		Page.TREASURE:
			_dim.hide()
			_stage.hide()
			show()
			page = which
			_chest.found(0, _reduced_motion, "%d-DAY STREAK" % _store.current_streak(_today), "STREAK TREASURE", false)
			return
		Page.FREEZE: _build_freeze_info()
		Page.CROWN: _build_crown()
	# Full-screen moments hide the page a little more than the cards do.
	_dim.color.a = 0.86 if _stage.get_node_or_null("Card") != null else 0.94
	show()
	set_process(true)
	_enter()


func close() -> void:
	page = Page.NONE
	_fx.clear()
	_chest.close()
	set_process(false)
	hide()
	closed.emit()


func get_primary_button() -> Button:
	return _primary


func get_secondary_button() -> Button:
	return _secondary


## The words on the page, for tests.
func get_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for label: Node in _stage.find_children("*", "Label", true, false):
		texts.append((label as Label).text)
	return texts


## Back: close the question for now (it is asked again next time), or
## finish a celebration.
func handle_back() -> bool:
	if not visible:
		return false
	match page:
		Page.CONFIRM:
			open(Page.RISK)
		Page.CROWN:
			_crown_later()
		Page.TREASURE:
			if _chest.is_found_mode():
				_claim()
			else:
				_after_treasure()
		_:
			close()
	return true


# --- Actions ----------------------------------------------------------------

func _use_freeze() -> void:
	if _store.use_freeze(_missed):
		changed.emit()
		open(Page.PROTECTED)
	else:
		close()


func _let_reset() -> void:
	_store.decline_freeze(_missed)
	changed.emit()
	close()


func _claim() -> void:
	var streak := _store.current_streak(_today)
	_freeze_added = _store.claim_treasure(_today)
	if _hints != null:
		_hints.add_hints(TREASURE_HINTS, "daily_treasure")
	changed.emit()
	var entry := {
		"id": "streak_treasure_%d" % streak,
		"kind": VaultIcon.KIND_STREAK_TREASURE,
		"rarity": VaultTrack.LEGENDARY,
		"points": 0,
		"hints": TREASURE_HINTS,
		"freeze": _freeze_added,
		"overline": "%d-DAY STREAK TREASURE" % streak,
		"name": "Streak Freeze" if _freeze_added else "%d Hints" % TREASURE_HINTS,
		"extra": "+%d HINTS" % TREASURE_HINTS if _freeze_added else "",
		"caption": "Next treasure at %d days" % (streak + DailyStore.TREASURE_DAYS) if _freeze_added else "Your Streak Freezes are full (%d of %d)" % [DailyStore.MAX_FREEZES, DailyStore.MAX_FREEZES],
	}
	_chest.reveal(entry, _reduced_motion, true)


## COLLECT: the first freeze ever earned is explained, otherwise done.
func _after_treasure() -> void:
	_chest.close()
	if _freeze_added and not _store.freeze_seen():
		open(Page.FREEZE)
	elif _crown_due():
		open(Page.CROWN)
	else:
		close()


func _got_it() -> void:
	_store.mark_freeze_seen()
	if _crown_due():
		open(Page.CROWN)
	else:
		close()


func _equip_crown() -> void:
	_store.mark_crown_shown()
	close()
	crown_equip_requested.emit()


func _crown_later() -> void:
	_store.mark_crown_shown()
	close()


# --- Pages ------------------------------------------------------------------

func _build_risk() -> void:
	var streak := _store.streak_before(_missed)
	var card := _popup_card(24, 211, 342, 470, Color("1C2C4A"), Color("9FDBFF", 0.9))
	_crystal(CRYSTAL, 109.5, -63.5, 120, card)
	_title("YOUR STREAK IS AT RISK!", 62.5, 342, card)
	_streak_pill(streak, 98.5, card)
	_recent_days(55.1, 140.5, 1.0, card)
	_body("You missed %s. Use a Streak Freeze to protect your %d-day streak." % [_weekday(_missed), streak], 224.5, card)
	var info := HBoxContainer.new()
	info.add_theme_constant_override("separation", roundi(_px(10)))
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(_inventory("%d / %d" % [_store.freezes(), DailyStore.MAX_FREEZES], true))
	var rule := VBoxContainer.new()
	rule.add_theme_constant_override("separation", roundi(_px(-2)))
	rule.alignment = BoxContainer.ALIGNMENT_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.add_child(_label("Uses 1 Streak Freeze", 700, 12, ICE_TEXT))
	rule.add_child(_label("Streak stays at %d, it won't grow" % streak, 500, 11, Color("9AA3B8")))
	info.add_child(rule)
	_place(info, 0, 286.5, 342, 58, card)
	_primary = _button("ice", "USE STREAK FREEZE", 22.5, 348.5, 294, 54, card, open.bind(Page.CONFIRM))
	_secondary = _button("quiet", "Let my streak reset", 22.5, 412.5, 294, 44, card, _let_reset)


func _build_confirm() -> void:
	var held := _store.freezes()
	var card := _popup_card(24, 231, 342, 430, Color("1C2C4A"), Color("9FDBFF", 0.9))
	_crystal(CRYSTAL, 123, -48, 96, card)
	_title("USE 1 STREAK FREEZE?", 58, 342, card)
	var change := HBoxContainer.new()
	change.add_theme_constant_override("separation", roundi(_px(12)))
	change.alignment = BoxContainer.ALIGNMENT_CENTER
	change.mouse_filter = Control.MOUSE_FILTER_IGNORE
	change.add_child(_inventory("%d / %d" % [held, DailyStore.MAX_FREEZES], true))
	var arrow := Control.new()
	arrow.custom_minimum_size = Vector2(_px(22), _px(14))
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.draw.connect(func() -> void:
		var points := PackedVector2Array([Vector2(_px(1), _px(7)), Vector2(_px(20), _px(7))])
		arrow.draw_polyline(points, Color("F2C766"), _px(2.2), true)
		arrow.draw_polyline(PackedVector2Array([Vector2(_px(14), _px(1.5)), Vector2(_px(20), _px(7)), Vector2(_px(14), _px(12.5))]), Color("F2C766"), _px(2.2), true))
	var arrow_box := CenterContainer.new()
	arrow_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow_box.add_child(arrow)
	change.add_child(arrow_box)
	change.add_child(_inventory("%d / %d" % [held - 1, DailyStore.MAX_FREEZES], true))
	_place(change, 0, 100, 342, 58, card)
	var day := DayDot.new()
	day.setup(_weekday(_missed).substr(0, 3).to_upper(), _missed.get_slice("-", 2).to_int(), DailyStore.DAY_FROZEN, 48.0 / 39.36)
	_place(day, 147, 158, 48, 84, card)
	_moving.append({"node": day, "kind": "redraw", "phase": 0.0})
	var date := DailyDate.long_label(_missed).split(", ")
	_body("%s, %s will be frozen.\nYour %d-day streak is kept. It doesn't grow." % [date[0], _month_day(_missed), _store.streak_before(_missed)], 250, card)
	_primary = _button("ice", "CONFIRM", 24, 310, 294, 54, card, _use_freeze)
	_secondary = _button("quiet", "Cancel", 24, 372, 294, 44, card, open.bind(Page.RISK))


func _build_no_freeze() -> void:
	var streak := _store.streak_before(_missed)
	var card := _popup_card(24, 226, 342, 440, Color("262B44"), Color("F2C766", 0.6))
	_crystal(CRYSTAL_EMPTY, 111, -62, 120, card)
	_title("YOUR STREAK IS AT RISK!", 64, 342, card)
	_streak_pill(streak, 100, card)
	var held := _inventory("0 / %d" % DailyStore.MAX_FREEZES, false)
	var held_box := CenterContainer.new()
	held_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	held_box.add_child(held)
	_place(held_box, 0, 146, 342, 58, card)
	_body("No Streak Freeze left. Every %d-day treasure holds one, and you can keep up to %d." % [DailyStore.TREASURE_DAYS, DailyStore.MAX_FREEZES], 206, card)
	var earn := Panel.new()
	earn.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.05), Color("F2C766", 0.3), 14, 1))
	earn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(earn, 66.5, 268, 209, 59, card)
	_place(_art(CHEST), 13, 14.5, 33, 30, earn)
	_at(_label("EARN A FREEZE", 800, 9, GOLD_LABEL, 0.72), 55.8, 9, earn)
	_at(_label("In every %d-day treasure" % DailyStore.TREASURE_DAYS, 700, 13, Color.WHITE), 55.8, 26, earn)
	_primary = _button("gold", "HOW TO EARN", 24, 328, 294, 54, card, open.bind(Page.FREEZE))
	_secondary = _button("quiet", "Start a new streak", 24, 390, 294, 44, card, _let_reset)


func _build_protected() -> void:
	var streak := _store.current_streak(_today)
	_halo(65, 70, 260, Color("FF9A2E", 0.35))
	_halo(95, 120, 200, Color("8FD3FF", 0.18))
	var flame := _place(_art(FLAME), 114, 70, 162, 189, _stage) as Control
	flame.pivot_offset = flame.size * Vector2(0.5, 1.0)
	_moving.append({"node": flame, "kind": "flame", "phase": 0.0})
	var shards := _place(_art(SHARDS), 75, 60, 240, 220, _stage) as Control
	shards.pivot_offset = shards.size * 0.5
	_moving.append({"node": shards, "kind": "shards", "phase": 0.0})
	_sparkles([[60, 110, 14], [320, 90, 18], [300, 230, 12], [78, 250, 10]])
	_center(_gold_label("STREAK PROTECTED", 24, 1.44), 300)
	var number := _gold_label(str(streak), 84, 0.0)
	_center(number, 330)
	number.pivot_offset = number.size * 0.5
	_moving.append({"node": number, "kind": "pop", "phase": 0.0})
	_center(_label("DAY STREAK SAVED", 900, 14, Color.WHITE, 1.4), 448)
	_recent_days(80.6, 488, 1.0, _stage)
	var used := Panel.new()
	used.add_theme_stylebox_override("panel", _box(Color("0F2A44"), Color("8FD3FF", 0.6), 22, 1))
	used.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(used, 73, 600, 244, 44, _stage)
	_place(_art(CRYSTAL), 7, 7, 30, 30, used)
	var words := _label("1 Streak Freeze used  ·  %d / %d left" % [_store.freezes(), DailyStore.MAX_FREEZES], 700, 13, ICE_TEXT)
	_at(words, 45, 0, used)
	words.position.y = (used.size.y - words.size.y) * 0.5
	used.size.x = words.position.x + words.size.x + _px(16)
	used.position.x = (_stage.size.x - used.size.x) * 0.5
	var solved := _store.is_solved(_today)
	_primary = _button("gold", "CONTINUE" if solved else "PLAY TODAY", 32, 700, 326, 56, _stage, close if solved else _play)


## Figma "Daily · Sovereign Crown unlocked (day 100)": the gold ribbon, the
## crown forming on the player's avatar (its legendary reveal), confetti,
## what it is and where it shows, EQUIP NOW and Later.
func _build_crown() -> void:
	_halo(20, 120, 350, Color("F2C766", 0.32))
	var ribbon := GradientCard.new()
	ribbon.literal = true
	ribbon.vertical = true
	ribbon.setup(Color("FFE29A"), Color("E8B04A"), Color("B9822E"), _px(10), maxf(_px(1), 2.0))
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.name = "CrownRibbon"
	_place(ribbon, 70, 96, 250, 44, _stage)
	var words := _label("%d-DAY STREAK!" % ShopStore.CROWN_STREAK, 900, 22, Color("2B1D08"), 0.6)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ribbon.add_child(words)
	var crown := SovereignFrame.new()
	crown.name = "Crown"
	crown.shows_avatar = false
	crown.animate = not _reduced_motion
	_place(crown, 75, 150, 240, 240, _stage)
	if not _reduced_motion:
		crown.play_reveal.call_deferred()
		_fx.burst.call_deferred(_stage.position + Vector2(_px(195), _px(250)) * _stage.scale, 70, 900.0)
	_sparkles([[64, 170, 14], [318, 160, 18], [86, 360, 10], [300, 352, 12]])
	_center(_label("MYTHIC FRAME · UNLOCKED FREE", 800, 11, GOLD_LABEL, 1.2), 410)
	_center(_gold_label("Sovereign Crown", 26, 0.0), 430)
	_body("%d days in a row. The rarest frame in Chain Escape is yours, free forever." % ShopStore.CROWN_STREAK, 476, _stage)
	var chips := HBoxContainer.new()
	chips.name = "ShowsOn"
	chips.add_theme_constant_override("separation", roundi(_px(8)))
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for where: String in ["Home", "Profile", "Customize"]:
		var chip := PanelContainer.new()
		var box := _box(Color(1, 1, 1, 0.1), Color("F2C766", 0.6), 14, 1)
		box.content_margin_left = _px(12)
		box.content_margin_right = _px(12)
		box.content_margin_top = _px(2)
		box.content_margin_bottom = _px(2)
		chip.add_theme_stylebox_override("panel", box)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(_label(where, 700, 11, Color("FFE9B8")))
		chips.add_child(chip)
	_stage.add_child(chips)
	chips.reset_size()
	chips.position = Vector2((_stage.size.x - chips.size.x) * 0.5, _px(540))
	_primary = _button("gold", "EQUIP NOW", 32, 690, 326, 56, _stage, _equip_crown)
	_secondary = _button("quiet", "Later", 135, 762, 120, 40, _stage, _crown_later)


func _build_freeze_info() -> void:
	_halo(55, 100, 280, Color("8FD3FF", 0.25))
	if _freeze_added:
		var pill := GradientCard.new()
		pill.literal = true
		pill.vertical = true
		pill.setup(Color("FFE29A"), Color("E8B04A"), Color.TRANSPARENT, _px(14), 0)
		_place(pill, 153, 84, 84, 27, _stage)
		var new_text := _label("NEW ITEM", 900, 11, Color("2B1D08"), 1.32)
		pill.add_child(new_text)
		new_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		new_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		new_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var orbit := Control.new()
	orbit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orbit.draw.connect(func() -> void:
		var center := orbit.size * 0.5
		for dot: int in 72:
			var angle := TAU * dot / 72.0
			orbit.draw_circle(center + Vector2(cos(angle), sin(angle)) * (orbit.size.x * 0.5), _px(0.9), Color("9FDBFF", 0.6)))
	_place(orbit, 80, 130, 230, 230, _stage)
	orbit.pivot_offset = orbit.size * 0.5
	_moving.append({"node": orbit, "kind": "spin", "phase": 0.0})
	var crystal := _place(_art(CRYSTAL), 99, 149, 192, 192, _stage) as Control
	crystal.pivot_offset = crystal.size * 0.5
	_moving.append({"node": crystal, "kind": "float", "phase": 0.0})
	_sparkles([[285, 160, 18], [96, 330, 12]])
	var title := _label("STREAK FREEZE", 900, 26, Color("E6F7FF"), 2.08)
	title.add_theme_color_override("font_shadow_color", Color("8FD3FF", 0.45))
	title.add_theme_constant_override("shadow_outline_size", roundi(_px(6)))
	title.add_theme_constant_override("shadow_offset_y", 0)
	_center(title, 380)
	_center(_label("Protect your streak if you miss a day.", 600, 15, Color("E9DDBF")), 418)
	var rules := Panel.new()
	rules.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.05), Color("8FD3FF", 0.35), 18, 1))
	rules.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(rules, 58.5, 462, 273, 156, _stage)
	var lines := ["Saves one missed day", "Keeps your streak, it doesn't add to it", "Always asks before it's used", "Hold up to %d" % DailyStore.MAX_FREEZES]
	for index: int in lines.size():
		_place(_art(SNOW), 19, 19 + 34 * index, 16, 16, rules)
		_at(_label(lines[index], 700, 13, BODY), 45, 15 + 34 * index, rules)
	var held := CenterContainer.new()
	held.mouse_filter = Control.MOUSE_FILTER_IGNORE
	held.add_child(_inventory("%d / %d" % [_store.freezes(), DailyStore.MAX_FREEZES], _store.freezes() > 0))
	_place(held, 0, 620, 390, 58, _stage)
	_primary = _button("gold", "GOT IT", 32, 700, 326, 56, _stage, _got_it)


## Each page's sound: a soft knock for the streak questions, the frost for
## a freeze used, the swell for the crown.
func _page_sound(which: Page) -> void:
	if _feedback == null:
		return
	match which:
		Page.RISK, Page.NO_FREEZE:
			_feedback.play(Feedback.Sound.NOTICE)
		Page.PROTECTED:
			_feedback.play(Feedback.Sound.STREAK_SAVED)
		Page.CROWN:
			_feedback.play(Feedback.Sound.CROWN_EARNED)


func _play() -> void:
	close()
	play_requested.emit()


# --- Pieces -----------------------------------------------------------------

## The night-blue card the questions sit on.
func _popup_card(x: float, y: float, w: float, h: float, top: Color, edge: Color) -> GradientCard:
	var card := GradientCard.new()
	card.literal = true
	card.vertical = true
	card.setup(top, Color("121628"), edge, _px(28), maxf(_px(1.5), 2.0))
	card.name = "Card"
	_place(card, x, y, w, h, _stage)
	return card


func _crystal(texture: Texture2D, x: float, y: float, size_px: float, parent: Control) -> void:
	var art := _place(_art(texture), x, y, size_px, size_px, parent) as Control
	art.pivot_offset = art.size * 0.5
	_moving.append({"node": art, "kind": "float", "phase": 0.0})


func _title(text: String, y: float, width: float, parent: Control) -> void:
	var label := _label(text, 900, 20, Color.WHITE, 0.8)
	_at(label, 0, y, parent)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size.x = _px(width)


func _body(text: String, y: float, parent: Control) -> void:
	var label := _label(text, 600, 14, BODY)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	label.position = Vector2((parent.size.x - _px(290)) * 0.5, _px(y))
	label.size = Vector2(_px(290), 0)


## "12 DAY STREAK" on a warm pill, centred in [param parent].
func _streak_pill(streak: int, y: float, parent: Control) -> void:
	var pill := PanelContainer.new()
	var box := _box(Color("FF9A2E", 0.12), Color("F2C766", 0.5), 16, 1)
	box.content_margin_left = _px(8)
	box.content_margin_right = _px(14)
	box.content_margin_top = _px(1)
	box.content_margin_bottom = _px(1)
	pill.add_theme_stylebox_override("panel", box)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(_px(6)))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var flame := _art(FLAME)
	flame.custom_minimum_size = Vector2(_px(22.3), _px(26))
	row.add_child(flame)
	row.add_child(_gold_label("%d DAY STREAK" % streak, 14, 0.84))
	pill.add_child(row)
	parent.add_child(pill)
	pill.reset_size()
	pill.position = Vector2((parent.size.x - pill.size.x) * 0.5, _px(y))


## The Freeze Inventory chip: crystal, "2 / 3", STREAK FREEZE.
func _inventory(count: String, lit: bool) -> PanelContainer:
	var chip := PanelContainer.new()
	var box := _box(Color("0F2A44") if lit else Color("1B2033"), Color("8FD3FF", 0.7) if lit else Color("2E3552"), 24, 1.5)
	box.content_margin_left = _px(6)
	box.content_margin_right = _px(14)
	box.content_margin_top = _px(6)
	box.content_margin_bottom = _px(6)
	chip.add_theme_stylebox_override("panel", box)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(_px(8)))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := _art(CRYSTAL if lit else CRYSTAL_EMPTY)
	icon.custom_minimum_size = Vector2(_px(34), _px(34))
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", roundi(_px(-6)))
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(_label(count, 900, 16, Color("E6F7FF") if lit else Color("A9AFBB")))
	words.add_child(_label("STREAK FREEZE", 800, 9, Color("9FDBFF") if lit else Color("7A8099"), 0.72))
	row.add_child(words)
	chip.add_child(row)
	return chip


## The five days ending today, as the popups show them.
func _recent_days(x: float, y: float, scale_by: float, parent: Control) -> void:
	for offset: int in 5:
		var key := DailyDate.add_days(_today, offset - 4)
		var state := DailyStore.DAY_MISSED
		if key == _today and not _store.is_solved(key):
			state = DailyStore.DAY_TODAY
		elif _store.is_solved(key):
			state = DailyStore.DAY_LIT
		elif _store.is_frozen(key):
			state = DailyStore.DAY_FROZEN
		var letter := "TODAY" if key == _today else _weekday(key).substr(0, 3).to_upper()
		var day := DayDot.new()
		day.setup(letter, key.get_slice("-", 2).to_int(), state, scale_by)
		_place(day, x + 47.36 * offset * scale_by, y, 39.36 * scale_by, 68.88 * scale_by, parent)
		_moving.append({"node": day, "kind": "redraw", "phase": 0.0})


## Gold (main action), Ice (spend a freeze) or Quiet (the other way out).
func _button(style: String, text: String, x: float, y: float, w: float, h: float, parent: Control, action: Callable) -> Button:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_place(button, x, y, w, h, parent)
	var face: Control
	if style == "quiet":
		var panel := Panel.new()
		panel.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.06), Color("F2C766", 0.4), 18, 1))
		face = panel
	else:
		var card := GradientCard.new()
		card.literal = true
		card.vertical = true
		if style == "ice":
			card.setup(Color("BFE9FF"), Color("4FA3E6"), Color("F2C766"), _px(18), maxf(_px(1.5), 2.0))
		else:
			card.setup(Color("FFD978"), Color("E8A93A"), Color("B9822E"), _px(18), maxf(_px(1), 2.0))
		var shine := ShineSweep.new()
		card.add_child(shine)
		shine.start.call_deferred(0.6)
		face = card
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(face)
	var ink := Color("E9DDBF") if style == "quiet" else (Color("0B2C4D") if style == "ice" else Color("2B1D08"))
	var label := _label(text, 700 if style == "quiet" else 900, 16 if style == "quiet" else 20, ink, 0.0 if style == "quiet" else 0.8)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(label)
	if style != "quiet":
		button.button_down.connect(func() -> void: button.position.y += _px(3))
		button.button_up.connect(func() -> void: button.position.y -= _px(3))
	button.pressed.connect(action)
	return button


func _halo(x: float, y: float, diameter: float, color: Color) -> TextureRect:
	var gradient := Gradient.new()
	gradient.set_color(0, color)
	gradient.add_point(0.5, Color(color, color.a * 0.55))
	gradient.set_color(gradient.get_point_count() - 1, Color(color, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var art := TextureRect.new()
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The design's blur spreads the glow past its circle.
	var spread := diameter * 0.35
	_place(art, x - spread, y - spread, diameter + spread * 2.0, diameter + spread * 2.0, _stage)
	art.pivot_offset = art.size * 0.5
	return art


func _sparkles(spots: Array) -> void:
	for index: int in spots.size():
		var spot: Array = spots[index]
		var star := Control.new()
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.draw.connect(func() -> void:
			var center := star.size * 0.5
			var points := PackedVector2Array()
			for corner: int in 8:
				var radius := star.size.x * (0.5 if corner % 2 == 0 else 0.14)
				var angle := -PI * 0.5 + PI * 0.25 * corner
				points.append(center + Vector2(cos(angle), sin(angle)) * radius)
			star.draw_colored_polygon(points, Color("FFF6D6")))
		_place(star, spot[0], spot[1], spot[2], spot[2], _stage)
		star.pivot_offset = star.size * 0.5
		_moving.append({"node": star, "kind": "twinkle", "phase": index * 1.7})


func _gold_label(text: String, font_size: float, spacing: float) -> MetalLabel:
	var label := MetalLabel.new()
	_text(label, 900, font_size, Color.WHITE, spacing)
	label.text = text
	return label


func _label(text: String, weight: int, font_size: float, color: Color, spacing: float = 0.0) -> Label:
	var label := Label.new()
	_text(label, weight, font_size, color, spacing)
	label.text = text
	return label


func _text(label: Label, weight: int, font_size: float, color: Color, spacing: float) -> void:
	label.add_theme_font_override("font", GameTheme.font(weight, roundi(spacing * K)))
	label.add_theme_font_size_override("font_size", roundi(font_size * K))
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("line_spacing", roundi(_px(-4)))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _center(label: Label, y: float) -> void:
	_stage.add_child(label)
	label.reset_size()
	label.position = Vector2((_stage.size.x - label.size.x) * 0.5, _px(y))


func _at(label: Label, x: float, y: float, parent: Control) -> Label:
	parent.add_child(label)
	label.reset_size()
	label.position = Vector2(_px(x), _px(y))
	return label


func _art(texture: Texture2D) -> TextureRect:
	var art := TextureRect.new()
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art


func _place(node: Control, x: float, y: float, w: float, h: float, parent: Control) -> Control:
	if node.get_parent() == null:
		parent.add_child(node)
	node.position = Vector2(_px(x), _px(y))
	node.size = Vector2(_px(w), _px(h))
	return node


static func _box(fill: Color, edge: Color, corner: float, width: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(maxi(roundi(width * K), 2) if width > 0.0 else 0)
	box.set_corner_radius_all(roundi(corner * K))
	box.anti_aliasing = true
	return box


static func _px(design: float) -> float:
	return design * K


static func _weekday(key: String) -> String:
	return DailyDate.long_label(key).get_slice(",", 0)


static func _month_day(key: String) -> String:
	return "%s %d" % [DailyDate.short_label(key).substr(0, 3).capitalize(), key.get_slice("-", 2).to_int()]


# --- Motion -----------------------------------------------------------------

func _fit() -> void:
	var fit := minf(size.x / _stage.size.x, size.y / _stage.size.y) if size.x > 0.0 else 1.0
	fit = minf(fit, 1.0)
	_stage.scale = Vector2(fit, fit)
	_stage.position = (size - _stage.size * fit) * 0.5


func _enter() -> void:
	_time = 0.0
	_dim.modulate.a = 0.0
	_stage.modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(_dim, "modulate:a", 1.0, 0.2)
	tween.tween_property(_stage, "modulate:a", 1.0, 0.25)
	var card := _stage.get_node_or_null("Card") as Control
	if card != null:
		card.pivot_offset = card.size * 0.5
		card.scale = Vector2(0.92, 0.92)
		tween.tween_property(card, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	for item: Dictionary in _moving:
		var node := item["node"] as Control
		if node == null or not is_instance_valid(node):
			continue
		var phase: float = item["phase"]
		match item["kind"]:
			"float":
				if not node.has_meta("y0"):
					node.set_meta("y0", node.position.y)
				node.position.y = float(node.get_meta("y0")) + sin((_time + phase) * TAU / 3.0) * _px(3)
				node.rotation = deg_to_rad(3.0) * sin(_time * TAU / 6.0)
			"flame":
				var grow := minf(_time / 0.45, 1.0)
				node.scale = Vector2(1.0, 1.0 + 0.035 * sin(_time * TAU / 1.6)) * (0.6 + 0.4 * ease(grow, 0.4))
			"shards":
				var t := minf(_time / 1.1, 1.0)
				node.scale = Vector2.ONE * (0.55 + 0.6 * ease(t, 0.4))
				node.modulate.a = 1.0 - t * 0.85
			"pop":
				var t := minf(maxf(_time - 0.15, 0.0) / 0.4, 1.0)
				node.scale = Vector2.ONE * (0.4 + 0.6 * _back_out(t))
			"twinkle":
				var glow := 0.5 + 0.5 * sin((_time + phase) * TAU / 1.6)
				node.modulate.a = 0.35 + 0.65 * glow
				node.scale = Vector2.ONE * (0.75 + 0.3 * glow)
			"breathe":
				node.modulate.a = 0.75 + 0.25 * sin(_time * TAU / 2.4)
			"spin":
				node.rotation = _time * TAU / 40.0
			"redraw":
				(node as DayDot).pulse = 0.5 + 0.5 * sin(_time * TAU / 1.4)
				node.queue_redraw()


static func _back_out(t: float) -> float:
	var c := 1.70158
	return 1.0 + (c + 1.0) * pow(t - 1.0, 3.0) + c * pow(t - 1.0, 2.0)


## A day in the popups: its letter, a circle with the date, a small badge.
class DayDot extends Control:
	var state := DailyStore.DAY_LIT
	var pulse := 0.0
	var _unit := 1.0

	func setup(letter: String, date: int, day_state: String, scale_by: float) -> void:
		state = day_state
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_unit = K * scale_by
		var inks := {
			DailyStore.DAY_LIT: [Color("C9B78E"), Color("161B2E")],
			DailyStore.DAY_MISSED: [Color("7A8099"), Color("7A8099")],
			DailyStore.DAY_TODAY: [Color("F2C766"), Color("F2C766")],
			DailyStore.DAY_FROZEN: [Color("9FDBFF"), Color("0B2C4D")],
		}
		var ink: Array = inks.get(state, inks[DailyStore.DAY_MISSED])
		var top := Label.new()
		top.text = letter
		top.add_theme_font_override("font", GameTheme.font(800, roundi(0.49 * _unit)))
		top.add_theme_font_size_override("font_size", roundi(8.2 * _unit))
		top.add_theme_color_override("font_color", ink[0])
		top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(top)
		var number := Label.new()
		number.text = str(date)
		number.add_theme_font_override("font", GameTheme.font(900))
		number.add_theme_font_size_override("font_size", roundi(14.76 * _unit))
		number.add_theme_color_override("font_color", ink[1])
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(number)
		resized.connect(func() -> void:
			top.reset_size()
			top.size.x = size.x
			top.position = Vector2(0, -0.12 * top.size.y)
			number.reset_size()
			number.size.x = size.x
			number.position.y = 37.72 * _unit - number.size.y * 0.5)

	func _draw() -> void:
		var u := _unit
		var center := Vector2(19.68, 37.72) * u
		var radius := 19.68 * u
		match state:
			DailyStore.DAY_LIT:
				draw_circle(center, radius + 4.0 * u, Color("FFCF5C", 0.18))
				_gradient_circle(center, radius, Color("FFE9A8"), Color("E8A93A"))
				_badge(Color("161B2E"), Color("F2C766"), "check")
				draw_circle(Vector2(19.68, 63.5) * u, 2.6 * u, Color("FF8A1F"))
				draw_circle(Vector2(19.68, 63.5) * u, 1.3 * u, Color("FFD15C"))
			DailyStore.DAY_MISSED:
				draw_circle(center, radius, Color("1A1F35"))
				for dash: int in 16:
					var from := TAU * dash / 16.0
					draw_arc(center, radius - 0.75 * u, from, from + TAU / 32.0, 4, Color("C96F5F"), 1.5 * u, true)
				_badge(Color("2A2034"), Color("C96F5F"), "cross")
			DailyStore.DAY_TODAY:
				draw_circle(center, radius + (3.0 + 3.0 * pulse) * u, Color("F2C766", 0.18 * (1.0 - pulse)))
				draw_circle(center, radius, Color("1A1F35"))
				draw_arc(center, radius - u, 0.0, TAU, 48, Color("F2C766"), 2.0 * u, true)
			DailyStore.DAY_FROZEN:
				draw_circle(center, radius + (5.0 + 3.0 * pulse) * u, Color("8FD3FF", 0.16 + 0.08 * pulse))
				_gradient_circle(center, radius, Color("E6F7FF"), Color("4FA3E6"))
				draw_arc(center, radius - 0.6 * u, 0.0, TAU, 48, Color(1, 1, 1, 0.7), 1.2 * u, true)
				_badge(Color("0F2A44"), Color("8FD3FF"), "snow")

	func _gradient_circle(center: Vector2, radius: float, top: Color, bottom: Color) -> void:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for step: int in 40:
			var angle := TAU * step / 40.0
			var point := center + Vector2(cos(angle), sin(angle)) * radius
			points.append(point)
			colors.append(top.lerp(bottom, (point.y - center.y + radius) / (radius * 2.0)))
		draw_polygon(points, colors)

	func _badge(fill: Color, edge: Color, glyph: String) -> void:
		var u := _unit
		var center := Vector2(26.24 + 8.2, 44.28 + 8.2) * u
		draw_circle(center, 8.2 * u, fill)
		draw_arc(center, 7.6 * u, 0.0, TAU, 24, edge, 1.23 * u, true)
		var w := 1.4 * u
		match glyph:
			"check":
				draw_polyline(PackedVector2Array([center + Vector2(-3.2, 0.2) * u, center + Vector2(-0.8, 2.6) * u, center + Vector2(3.4, -2.4) * u]), edge, w, true)
			"cross":
				draw_line(center + Vector2(-2.6, -2.6) * u, center + Vector2(2.6, 2.6) * u, edge, w, true)
				draw_line(center + Vector2(2.6, -2.6) * u, center + Vector2(-2.6, 2.6) * u, edge, w, true)
			"snow":
				for arm: int in 3:
					var angle := PI * arm / 3.0 + PI * 0.5
					var reach := Vector2(cos(angle), sin(angle)) * 4.0 * u
					draw_line(center - reach, center + reach, edge, w, true)
