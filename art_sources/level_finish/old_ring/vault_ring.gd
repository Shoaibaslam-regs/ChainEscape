class_name VaultRing
extends Control
## Level Finish's centre: a ring that fills one step with each level toward
## the next Vault, the chest riding its tip, and a gold and a grey arrow
## with their chain broken and lock open inside. On the level that reaches
## a Vault the ring is full and purple with the chest itself inside. A small
## pill under it says how far the Vault is. Tapping it opens the Vault.

signal pressed

## The centre art in layers that line up (one 96 x 96 drawing): the gold and
## grey arrows, each one's end of the chain, the broken links, the lock body,
## its shackle closed and open, and the sparks.
const ART_PATH := "res://assets/icons/arrows_lock_%s.svg"
## In the drawing's 96 units: each arrow (and its chain end) shrinks toward
## the chain (so the chain still meets the lock); the lock pops from its middle.
const ART_UNITS := 96.0
const ARROW_SCALE := 0.8
const GOLD_PIVOT := Vector2(27.0, 50.0)
const GREY_PIVOT := Vector2(60.0, 53.0)
const LOCK_PIVOT := Vector2(49.5, 53.0)
## Design px.
const SIDE := 146.0
const HEIGHT := 162.0
const THICKNESS := 8.0
const DISC := 121.7
const ART_SIDE := 99.3
const RIDER := Vector2(30.0, 27.4)
const CHEST := Vector2(91.6, 84.0)
const FILL_SECONDS := 0.6
const STEPS := 120

var _look: Dictionary
var _art := Control.new()
var _gold := _layer("gold")
var _grey := _layer("grey")
var _gold_chain := _layer("chain_gold")
var _grey_chain := _layer("chain_grey")
var _links := _layer("links")
var _sparks := _layer("sparks")
## The lock body with its two shackles, popping together.
var _lock := Control.new()
var _shut := _layer("shackle_closed")
var _open := _layer("shackle_open")
var _art_tween: Tween
## Reduced motion: the art stays still.
var calm := false
var _rider := VaultIcon.new()
var _chest := VaultIcon.new()
var _pill: PanelContainer
var _won := false
var _tween: Tween
## 0..1 around the ring, clockwise from the top.
var share: float = 0.0:
	set(value):
		share = value
		_place_rider()
		queue_redraw()


func _init(look: Dictionary) -> void:
	_look = look
	custom_minimum_size = Vector2(CardLook.px(SIDE), CardLook.px(HEIGHT))
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var side := CardLook.px(SIDE)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.size = Vector2.ONE * CardLook.px(ART_SIDE)
	_art.position = (Vector2.ONE * side - _art.size) * 0.5
	add_child(_art)
	var unit := _art.size.x / ART_UNITS
	_lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for layer: Array in [[_sparks, Vector2.ZERO, 1.0], [_links, Vector2.ZERO, 1.0], [_gold_chain, GOLD_PIVOT, ARROW_SCALE], [_grey_chain, GREY_PIVOT, ARROW_SCALE], [_gold, GOLD_PIVOT, ARROW_SCALE], [_grey, GREY_PIVOT, ARROW_SCALE], [_lock, LOCK_PIVOT, 1.0]]:
		var picture: Control = layer[0]
		picture.size = _art.size
		picture.pivot_offset = layer[1] * unit
		picture.scale = Vector2.ONE * layer[2]
		_art.add_child(picture)
	for part: TextureRect in [_shut, _open, _layer("lock")]:
		part.size = _art.size
		_lock.add_child(part)
	_chest.size = CHEST * CardLook.K
	_chest.position = (Vector2.ONE * side - _chest.size) * 0.5
	_rider.size = RIDER * CardLook.K
	for chest: VaultIcon in [_chest, _rider]:
		chest.show = VaultIcon.Show.CHEST
		chest.chest_state = VaultIcon.ChestState.CLOSED
		chest.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		chest.hide()
		add_child(chest)
	_pill = CardLook.pill("", 12, {"fill": look["vault"], "edge": look["vault_edge"], "text": look["vault_text"]})
	_pill.minimum_size_changed.connect(_place_pill)
	_pill.hide()
	add_child(_pill)
	gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit())


func _ready() -> void:
	_place_rider()
	_place_pill()


## [param highest]: the highest level cleared; the ring fills from [param
## before] (the highest before this clear) after [param delay] seconds (< 0:
## already full, nothing moves).
func show_vault(highest: int, before: int, delay: float) -> void:
	var number := VaultTrack.vaults_up_to(highest)
	var start := VaultTrack.vault_level(number) if number > 0 else 0
	var goal := VaultTrack.vault_level(number + 1)
	var left := goal - highest
	_won = false
	_show_progress(float(highest - start) / (goal - start), float(before - start) / (goal - start), "Vault in the next level" if left <= 1 else "Vault in %d levels" % left, delay)
	_make_tappable()


## A ring toward something else (the Daily's Streak Treasure).
func show_days(day: int, goal: int, words: String, delay: float) -> void:
	_won = false
	_show_progress(float(day) / goal, float(day - 1) / goal, words, delay)


## A Vault was just reached: its chest is ready.
func show_won(delay: float) -> void:
	_won = true
	_art.hide()
	_rider.hide()
	_chest.visible = true
	_set_words("Vault chest ready")
	_fill(1.0, 0.0, delay)
	if delay >= 0.0:
		_chest.pivot_offset = _chest.size * Vector2(0.5, 0.8)
		_chest.scale = Vector2.ONE * 0.6
		_tween.parallel().tween_property(_chest, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		# It shakes now and then, waiting to be opened.
		_tween.tween_callback(_shake)
	_make_tappable()


func is_won() -> bool:
	return _won


func get_words() -> String:
	return (_pill.find_child("Label", true, false) as Label).text


## Empty until the ring says how far something is: then no pill, no chest.
func _set_words(words: String) -> void:
	(_pill.find_child("Label", true, false) as Label).text = words
	_pill.visible = not words.is_empty()


func _show_progress(to: float, from: float, words: String, delay: float) -> void:
	_art.show()
	_chest.hide()
	_rider.visible = true
	_set_words(words)
	_fill(to, clampf(from, 0.0, to), delay)
	_animate_art(delay)


## Quick (about half a second): the arrows come in, then the chain and the
## shut lock, then the lock clicks open with sparks. Then the gold arrow keeps
## bobbing, free. Still, already open, when calm (or delay < 0).
func _animate_art(delay: float) -> void:
	if _art_tween != null and _art_tween.is_valid():
		_art_tween.kill()
	var unit := _art.size.x / ART_UNITS
	for picture: Control in [_gold, _grey, _gold_chain, _grey_chain, _links, _lock, _sparks, _shut, _open]:
		picture.position = Vector2.ZERO
		picture.modulate.a = 1.0
	_lock.scale = Vector2.ONE
	_lock.rotation = 0.0
	_shut.visible = false
	_open.visible = true
	if calm or delay < 0.0:
		return
	_gold.position.y = 14.0 * unit
	_grey.position.y = -14.0 * unit
	for picture: Control in [_gold, _grey, _gold_chain, _grey_chain, _links, _lock, _sparks]:
		picture.modulate.a = 0.0
	_lock.scale = Vector2.ONE * 0.5
	_shut.visible = true
	_open.visible = false
	var t := create_tween()
	_art_tween = t
	t.tween_interval(delay)
	# The arrows come in.
	for arrow: Control in [_gold, _grey]:
		t.parallel().tween_property(arrow, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(arrow, "modulate:a", 1.0, 0.1)
	# Then the chain and the shut lock.
	t.tween_property(_lock, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for part: Control in [_gold_chain, _grey_chain, _lock]:
		t.parallel().tween_property(part, "modulate:a", 1.0, 0.1)
	# Then it unlocks: the shackle springs open, the chain breaks, sparks.
	t.tween_interval(0.06)
	t.tween_callback(func() -> void:
		_shut.visible = false
		_open.visible = true)
	t.tween_property(_lock, "rotation", 0.12, 0.05)
	t.parallel().tween_property(_links, "modulate:a", 1.0, 0.08)
	t.parallel().tween_property(_sparks, "modulate:a", 1.0, 0.08)
	t.tween_property(_lock, "rotation", -0.06, 0.05)
	t.tween_property(_lock, "rotation", 0.0, 0.05)
	t.tween_callback(_bob.bind(unit))


func _bob(unit: float) -> void:
	_art_tween = create_tween().set_loops()
	_art_tween.tween_property(_gold, "position:y", -3.0 * unit, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_art_tween.parallel().tween_property(_gold_chain, "position:y", -3.0 * unit, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_art_tween.parallel().tween_property(_sparks, "modulate:a", 0.45, 0.9).set_trans(Tween.TRANS_SINE)
	_art_tween.tween_property(_gold, "position:y", 0.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_art_tween.parallel().tween_property(_gold_chain, "position:y", 0.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_art_tween.parallel().tween_property(_sparks, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)


func _fill(to: float, from: float, delay: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if delay < 0.0:
		share = to
		return
	share = from
	_tween = create_tween()
	_tween.tween_interval(delay)
	_tween.tween_property(self, "share", to, FILL_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _shake() -> void:
	_tween = create_tween().set_loops()
	_tween.tween_interval(1.4)
	for turn: float in [0.07, -0.07, 0.05, -0.03, 0.0]:
		_tween.tween_property(_chest, "rotation", turn, 0.07)


func _make_tappable() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _place_rider() -> void:
	var radius := CardLook.px(SIDE - THICKNESS) * 0.5
	var tip := Vector2.ONE * CardLook.px(SIDE) * 0.5 + Vector2.from_angle(-PI * 0.5 + TAU * share) * radius
	_rider.position = tip - _rider.size * 0.5


func _place_pill() -> void:
	_pill.size = _pill.get_combined_minimum_size()
	_pill.position = Vector2((CardLook.px(SIDE) - _pill.size.x) * 0.5, CardLook.px(HEIGHT) - _pill.size.y)


func _draw() -> void:
	var side := CardLook.px(SIDE)
	var center := Vector2.ONE * side * 0.5
	draw_circle(center, CardLook.px(DISC) * 0.5, Color.WHITE if _won else _look["disc"], true, -1.0, true)
	_draw_band(center, 1.0, _look["track"], _look["track"])
	if share > 0.0:
		_draw_band(center, share, Color("B48CF0") if _won else Color("F5CF78"), Color("7A4FD0") if _won else Color("D9982E"))


## The band from the top round to [param to], shaded top to bottom.
func _draw_band(center: Vector2, to: float, top: Color, bottom: Color) -> void:
	var radius := CardLook.px(SIDE - THICKNESS) * 0.5
	var count := maxi(ceili(STEPS * to), 2)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for index: int in count + 1:
		var way := Vector2.from_angle(-PI * 0.5 + TAU * to * index / count)
		points.append(center + way * radius)
		colors.append(top.lerp(bottom, way.y * 0.5 + 0.5))
	draw_polyline_colors(points, colors, CardLook.px(THICKNESS), true)


static func _layer(part: String) -> TextureRect:
	return CardLook.image(load(ART_PATH % part), ART_SIDE)
