class_name VaultChestPanel
extends Control
## The Vault's treasure chest, in two moments. [method found]: a Vault just
## cleared for the first time wins a closed chest; it drops in glowing, to be
## opened later in the Vault (OPEN IN VAULT or LATER). [method reveal]: the
## Vault's OPEN CHEST, the opening from the user's Figma
## design ("Legendary opening"), its 10 s timeline played in about 3 s. The
## chest lifts and settles, shakes as a spark orbits it and light leaks from
## the lid seam, the gem lock unlatches, the lid swings open on its back
## hinge and golden beams pour out of the box, sparkles burst, and the prize
## rises out (title badge, exit trail, chain & lock skin, board
## background or bonus points), its rarity above. The beams keep shining.
## COLLECT moves on. The found chest shows after Level finish, before any
## new theme or achievements.

signal collected
## OPEN on a found chest: the caller draws the prize and calls reveal().
signal open_requested

## The design's 10 s timeline, scaled.
const TIME_SCALE := 0.45
## Moments, in the design's seconds: the lock gives, the lid bursts open
## (flash of light), the prize starts to rise, all settled.
const SNAP_AT := 2.55 * TIME_SCALE
const BURST_AT := 3.1 * TIME_SCALE
const PRIZE_START := 5.45 * TIME_SCALE
const END_AT := 8.3 * TIME_SCALE
## Where the prize rests (frame space: in front of the open lid) and its size.
const PRIZE_CENTER := Vector2(384, 292)
const PRIZE_SIZE := 210.0
## The chest's frame region on the stage: the open chest, with room above.
const STAGE_VIEW := Rect2(150, 165, 468, 530)
## The open chest's width, as a share of the stage's.
const CHEST_WIDTH := 0.56
## The won chest floats this high above its pedestal (frame px), bobbing by
## FLOAT_BOB at FLOAT_SPEED, and drops back onto it as it opens.
const FLOAT_HEIGHT := 160.0
const FLOAT_BOB := 22.0
## On the "YOU GOT" screen the chest is bigger (share of the stage width).
const FOUND_CHEST_WIDTH := 0.68
const FLOAT_SPEED := 2.1
const FLOAT_SETTLE := 0.35

var _layout := VBoxContainer.new()
var _overline := Label.new()
var _stage := Control.new()
var _chest := VaultChest.new()
var _backdrop := PremiumBackdrop.new()
## Slowly turning rays of light behind the prize once it rests up top.
var _glory := Control.new()
var _glory_turn: float = 0.0
## The premium prize light (Figma "Premium chain chest"): soft rays behind
## the chest (the open lid frames them) and, in front, a glow, a gold halo
## ring and sparkles round the prize. They follow the prize up as it rises.
var _prize_rays := Control.new()
var _prize_halo := Control.new()
var _prize_light: float = 0.0
## Four long rays straight out, four shorter on the diagonals, and eight
## fine ones between them; reach as a share of the light's radius.
const PRIZE_RAYS := 8
const PRIZE_RAY_LONG := 0.95
const PRIZE_RAY_SHORT := 0.72
const PRIZE_RAY_TURN := 0.05
## The burst: a flash of light and crackles of lightning from the box.
var _flash := Control.new()
var _flash_amount: float = 0.0
var _time: float = 0.0
## The floating chest: on while it waits, its entry (0..1), its height when
## OPEN is pressed (the opening drops it from there) and its shadow.
var _floating: bool = false
var _float_in: float = 0.0
var _float_from: float = 0.0
var _float_shadow := Control.new()
## Opened from the floating chest: it stays up in the air, the same size,
## and opens there; nothing on the screen moves.
var _airborne: bool = false
## A band of light gliding over the prize now and then once it has landed.
const SHIMMER_CODE := "shader_type canvas_item;
uniform vec4 rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float sweep = -1.0;
void fragment() {
	vec2 uv = (SCREEN_UV - rect.xy) / max(rect.zw - rect.xy, vec2(0.0001));
	float along = (uv.x + uv.y) * 0.5;
	float at = mix(-0.25, 1.25, sweep);
	float band = (1.0 - smoothstep(0.0, 0.12, abs(along - at))) * step(0.0, sweep);
	float soft = (1.0 - smoothstep(0.0, 0.28, abs(along - at))) * step(0.0, sweep);
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.98, 0.88), min(band * 0.9 + soft * 0.35, 1.0));
}"
## How far the prize overshoots its landing spot (BackOut's constant).
const PRIZE_OVERSHOOT := 1.2
const SHIMMER_EVERY := 1.8
const SHIMMER_SECONDS := 0.8
var _shimmer: ShaderMaterial
## Seconds since the prize settled (-1: not yet).
var _settled_for: float = -1.0
var _prize := VaultIcon.new()
var _title := MetalLabel.new()
var _caption := Label.new()
var _points := Label.new()
var _collect_button := Button.new()
var _later_button := Button.new()
## Showing a found (closed) chest rather than an opening.
var _found_mode: bool = false
var _fx := CelebrationFx.new()
var _shine: ShineSweep
var _tween: Tween
var _feedback: Feedback
var _entry: Dictionary = {}
var _number: int = 0
var _reduced_motion: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	# A rich, colourful stage (not the plain screen) for the treasure.
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fx)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.draw.connect(_draw_flash)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 48)
	margin.add_theme_constant_override("margin_top", 70)
	margin.add_theme_constant_override("margin_bottom", 56)
	add_child(margin)
	add_child(_flash)
	_layout.add_theme_constant_override("separation", 14)
	_layout.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(_layout)

	_overline.theme_type_variation = &"OverlineLabel"
	_overline.add_theme_color_override("font_color", Palette.for_mode(Palette.GOLD))
	_overline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layout.add_child(_overline)
	_stage.custom_minimum_size = Vector2(0, 420)
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.resized.connect(_place_stage)
	_layout.add_child(_stage)
	_chest.view = STAGE_VIEW
	_chest.align_bottom = true
	_float_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_float_shadow.draw.connect(_draw_float_shadow)
	_float_shadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(_float_shadow)
	for layer: Control in [_prize_rays, _prize_halo]:
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prize_rays.draw.connect(_draw_prize_rays)
	_prize_halo.draw.connect(_draw_prize_halo)
	_stage.add_child(_prize_rays)
	_stage.add_child(_chest)
	_chest.glints = 1.0
	_glory.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glory.modulate.a = 0.0
	# The turning rays behind the landed prize are off (just the shimmer
	# over the prize); its fade still marks when the prize has landed.
	_glory.visible = false
	_glory.draw.connect(_draw_glory)
	_stage.add_child(_glory)
	_stage.add_child(_prize_halo)
	_stage.add_child(_prize)
	var shader := Shader.new()
	shader.code = SHIMMER_CODE
	_shimmer = ShaderMaterial.new()
	_shimmer.shader = shader
	_prize.material = _shimmer
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", 58)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layout.add_child(_title)
	_caption.theme_type_variation = &"CaptionLabel"
	_caption.add_theme_font_size_override("font_size", 28)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_layout.add_child(_caption)
	_points.add_theme_font_override("font", GameTheme.font(900))
	_points.add_theme_font_size_override("font_size", 34)
	_points.add_theme_color_override("font_color", Palette.for_mode(Palette.GOLD))
	_points.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layout.add_child(_points)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 20)
	_layout.add_child(gap)
	_collect_button.custom_minimum_size = Vector2(0, 120)
	_collect_button.text = "COLLECT"
	_collect_button.add_theme_font_override("font", GameTheme.font(900))
	_collect_button.add_theme_font_size_override("font_size", 40)
	_collect_button.pressed.connect(_on_primary)
	PopupStyle.style_primary(_collect_button)
	_layout.add_child(_collect_button)
	_shine = PopupStyle.add_shine(_collect_button)
	_later_button.custom_minimum_size = Vector2(0, 88)
	_later_button.text = "SKIP"
	_later_button.add_theme_font_override("font", GameTheme.font(900))
	_later_button.add_theme_font_size_override("font_size", 30)
	_later_button.pressed.connect(_on_collect)
	PopupStyle.style_secondary(_later_button)
	_layout.add_child(_later_button)


func set_feedback(feedback: Feedback) -> void:
	_feedback = feedback


## Vault [param number] cleared for the first time: YOU GOT a treasure
## chest, floating in the air over its pedestal. OPEN opens it here and now
## (open_requested; the caller draws the prize and calls reveal), SKIP keeps
## it for later in the Vault.
## The Daily Streak Treasure passes its own [param overline] and
## [param caption], with no SKIP ([param can_skip] false).
func found(number: int, reduced_motion: bool = false, overline: String = "", caption: String = "TREASURE CHEST", can_skip: bool = true) -> void:
	_found_mode = true
	_airborne = false
	_number = number
	_entry = {}
	_reduced_motion = reduced_motion
	_backdrop.animated = not reduced_motion
	_overline.text = overline if not overline.is_empty() else "VAULT %d CLEARED" % number
	_overline.add_theme_color_override("font_color", Palette.for_mode(Palette.GOLD))
	_title.text = "YOU GOT"
	# YOU GOT above the chest, what it is below it.
	_layout.move_child(_title, _overline.get_index() + 1)
	_caption.text = caption
	# Big and gold, clear of the pedestal's rings.
	_caption.add_theme_font_override("font", GameTheme.font(900))
	_caption.add_theme_font_size_override("font_size", 40)
	_caption.add_theme_color_override("font_color", Palette.for_mode(Palette.GOLD))
	_caption.custom_minimum_size.y = 96
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	# The points line keeps its room (empty) so the chest does not move when
	# the prize's points appear.
	_points.text = ""
	_points.visible = true
	_points.custom_minimum_size.y = 44
	_prize.visible = false
	_collect_button.text = "OPEN"
	_collect_button.disabled = false
	_later_button.text = "SKIP"
	_later_button.show()
	_later_button.disabled = not can_skip
	_later_button.mouse_filter = Control.MOUSE_FILTER_STOP if can_skip else Control.MOUSE_FILTER_IGNORE
	_later_button.self_modulate.a = 1.0 if can_skip else 0.0
	show()
	modulate.a = 1.0
	_place_stage()
	_fx.clear()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_chest.lid = VaultChest.LID_CLOSED
	for value: String in ["rays", "bloom", "orbit", "shackle", "lock_drop", "lock_turn", "shackle_swing"]:
		_chest.set(value, 0.0)
	_chest.lock_fade = 1.0
	_glory.modulate.a = 0.0
	_set_prize_light(0.0)
	_chest.scale = Vector2.ONE
	_chest.gem_glow = 1.0
	_chest.aura = 0.8
	_chest.leaks = 0.5
	_flash_amount = 0.0
	_flash.queue_redraw()
	_floating = true
	_time = 0.0
	if reduced_motion:
		_float_in = 1.0
		_apply_float()
		for item: Control in [_overline, _title, _caption, _collect_button, _later_button]:
			item.modulate.a = 1.0
		return
	_float_in = 0.0
	_apply_float()
	for item: Control in [_title, _caption, _collect_button, _later_button]:
		item.modulate.a = 0.0
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "_float_in", 1.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void:
		_play(Feedback.Sound.LOCK_SNAP)
		var at := _chest.global_position + _chest.to_local_point(Vector2(384, 420)) - _fx.global_position
		_fx.sparkle(at)).set_delay(0.45)
	var delay := 0.5
	for item: Control in [_title, _caption, _collect_button, _later_button]:
		_tween.tween_property(item, "modulate:a", 1.0, 0.3).set_delay(delay)
		delay += 0.1
	_tween.tween_callback(func() -> void:
		_shine.start(0.2)
		_breathe()).set_delay(delay + 0.3)


## How high the waiting chest floats now (frame px, up is negative): it
## rises in from below the pedestal, then bobs gently.
func _float_offset() -> float:
	var bob := sin(_time * FLOAT_SPEED) * FLOAT_BOB if not _reduced_motion else 0.0
	return lerpf(260.0, -FLOAT_HEIGHT + bob, _float_in)


func _apply_float() -> void:
	var height := _float_offset()
	# A slight sway as it bobs.
	var sway := sin(_time * FLOAT_SPEED * 0.5) * 0.035 if not _reduced_motion else 0.0
	_chest.pivot_offset = _chest.to_local_point(Vector2(384, 520))
	_chest.rotation = sway * _float_in
	_chest.nudge = Vector2(0, height)
	_chest.modulate.a = clampf(_float_in * 3.0, 0.0, 1.0)
	_float_shadow.queue_redraw()


## The soft shadow on the pedestal under the floating chest: smaller and
## fainter the higher it floats.
func _draw_float_shadow() -> void:
	if not visible or _chest.size.x <= 0.0:
		return
	if not _floating and _float_from >= 0.0:
		return
	var lift := -_chest.nudge.y
	var at := _chest.position + _chest.to_local_point(Vector2(384, 684)) - _float_shadow.position
	var height := clampf(lift / (FLOAT_HEIGHT + FLOAT_BOB), 0.0, 1.2)
	var width := _chest.size.x * lerpf(0.42, 0.3, clampf(height, 0.0, 1.0))
	var alpha := lerpf(0.5, 0.26, clampf(height, 0.0, 1.0)) * _chest.modulate.a
	for ring: int in 5:
		var k := 1.0 - ring * 0.18
		_float_shadow.draw_set_transform(at, 0.0, Vector2(1.0, 0.2))
		_float_shadow.draw_circle(Vector2.ZERO, width * k, Color(0, 0, 0, alpha * 0.22))
	_float_shadow.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The found chest's light breathes while it waits.
func _breathe() -> void:
	if not visible or not _found_mode:
		return
	_tween = create_tween().set_loops()
	_tween.tween_property(_chest, "leaks", 0.9, 0.8).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(_chest, "gem_glow", 0.6, 0.8).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_chest, "leaks", 0.35, 0.8).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(_chest, "gem_glow", 1.0, 0.8).set_trans(Tween.TRANS_SINE)


## Opens a chest holding [param entry] (a VaultTrack prize, already saved).
## [param land]: a floating chest drops onto its pedestal as it opens, and
## the prize's words sit under it, as the Vault's own OPEN CHEST shows them.
func reveal(entry: Dictionary, reduced_motion: bool = false, land: bool = false) -> void:
	# Opened from the floating "YOU GOT" chest: it drops onto its pedestal
	# as the opening starts.
	_float_from = _chest.nudge.y if _floating else 0.0
	VaultChest.load_lids()
	FramePacer.wake(9.0)
	_airborne = _floating and not land
	for name: StringName in [&"font", &"font_color"]:
		_caption.remove_theme_font_override(name) if name == &"font" else _caption.remove_theme_color_override(name)
	_caption.add_theme_font_size_override("font_size", 28)
	if _airborne:
		# Everything keeps its place: the prize's name where YOU GOT was,
		# what it is where TREASURE CHEST was.
		_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	else:
		# The chest right under the overline, then the name, what it is and
		# the points, in their usual order (YOU GOT had the name above it).
		_layout.move_child(_stage, _overline.get_index() + 1)
		_caption.custom_minimum_size.y = 0
		_points.custom_minimum_size.y = 0
		_caption.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_floating = false
	_chest.rotation = 0.0
	_found_mode = false
	_entry = entry
	_reduced_motion = reduced_motion
	_backdrop.animated = not reduced_motion
	var rarity := String(entry.get("rarity", VaultTrack.COMMON))
	_overline.text = "%s PRIZE" % VaultTrack.RARITY_NAMES[rarity].to_upper() if not entry["kind"] in [VaultTrack.KIND_POINTS, VaultTrack.KIND_HINTS, VaultTrack.KIND_WALLET] else "BONUS"
	if entry.has("overline"):
		_overline.text = String(entry["overline"])
	var rarity_color := VaultTrack.RARITY_COLORS[rarity]
	_overline.add_theme_color_override("font_color", rarity_color.darkened(0.3) if Palette.is_light else rarity_color)
	_title.text = String(_entry["name"]).to_upper()
	_caption.text = _caption_for(_entry)
	_prize.visible = true
	_collect_button.text = "COLLECT"
	if _airborne:
		# SKIP fades away but keeps its room.
		_later_button.disabled = true
		_later_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_later_button.create_tween().tween_property(_later_button, "modulate:a", 0.0, 0.2) if not reduced_motion else null
		if reduced_motion:
			_later_button.modulate.a = 0.0
	else:
		_later_button.hide()
	_chest.modulate.a = 1.0
	var points := int(_entry["points"])
	_points.text = "+%d POINTS" % points if points > 0 and _entry["kind"] != VaultTrack.KIND_POINTS else ""
	if _entry.has("extra"):
		_points.text = String(_entry["extra"])
	_points.visible = _airborne or not _points.text.is_empty()
	_prize.entry = _entry
	show()
	modulate.a = 1.0
	_place_stage()
	_fx.clear()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if reduced_motion:
		_show_open()
		return
	# Closed chest, the words hidden until it opens.
	_apply_time(0.0)
	if rarity == VaultTrack.LEGENDARY:
		_tween_legendary_extra()
	for item: Control in [_title, _caption, _points, _collect_button]:
		item.modulate.a = 0.0
	_tween = create_tween().set_parallel()
	_tween.tween_method(_apply_time, 0.0, END_AT, END_AT)
	# One sound for the whole opening, timed to its moments (the lock's
	# ticks and click, the burst, the prize rising and landing).
	_play(Feedback.Sound.CHEST_OPEN)
	_tween.tween_callback(_burst).set_delay(BURST_AT)
	var delay := PRIZE_START + 0.85
	for item: Control in [_title, _caption, _points, _collect_button]:
		_tween.tween_property(item, "modulate:a", 1.0, 0.3).set_delay(delay)
		delay += 0.12
	_tween.tween_callback(func() -> void: _shine.start(0.2)).set_delay(delay + 0.3)


## 1 when OPEN is pressed on the floating chest, easing to 0 as it lands.
func _float_settle(t: float) -> float:
	var left := 1.0 - smoothstep(0.0, FLOAT_SETTLE, t)
	return left * left


## A point of the chest's frame on the stage, where it is drawn now (raised
## by its float).
func _chest_at(frame_point: Vector2) -> Vector2:
	return _chest.position + _chest.to_local_point(frame_point + _chest.nudge)


## The opening at [param t] seconds: every layer from the design's keyframes.
func _apply_time(t: float) -> void:
	# The keyframes are in the design's own seconds (its 10 s timeline).
	var f := t / TIME_SCALE
	# Build-up: the chest lifts, then swells softly, again and again, faster
	# and fuller, light pushing out of its seam, a faint tremble growing, as
	# if about to burst; it gathers itself (squashes) and the lid blasts open.
	var lift := _key(f, [[0.0, 0.0], [0.6, -6.0], [1.1, 0.0]])
	var build := clampf((f - 0.9) / 2.0, 0.0, 1.0)
	var pulse := 0.5 - 0.5 * cos(TAU * (1.6 * build + 2.2 * build * build))
	var swell := (0.012 + 0.04 * build) * pulse if f < 2.9 else 0.0
	var squash := _key(f, [[2.85, 0.0], [3.05, 1.0], [3.15, -0.7], [3.4, 0.25], [3.6, 0.0]])
	_chest.pivot_offset = _chest.to_local_point(Vector2(384, 690))
	# Opened from the bigger "YOU GOT" chest: it shrinks back as it lands.
	var grow := 1.0 + (FOUND_CHEST_WIDTH / CHEST_WIDTH - 1.0) * _float_settle(t) if _float_from < 0.0 and not _airborne else 1.0
	_chest.scale = Vector2(1.0 + swell + 0.07 * squash, 1.0 + swell * 1.15 - 0.08 * squash) * grow
	var tremble := build * build * (1.0 if f < 3.05 else 0.0)
	var settle := 1.0 if _airborne else _float_settle(t)
	_chest.nudge = Vector2(sin(f * 95.0) * 1.6 * tremble, lift + _float_from * settle)
	if _float_from < 0.0 and not _airborne:
		_float_shadow.queue_redraw()
		if settle <= 0.0:
			_float_from = 0.0
	_chest.gem_glow = _key(f, [[0.0, 0.32], [1.0, 0.5], [2.9, 1.0], [3.4, 1.0], [4.2, 0.18]])
	_chest.orbit = _key(f, [[1.6, 0.0], [1.9, 0.7], [2.8, 1.0], [3.1, 0.0]])
	_chest.orbit_turn = clampf((f - 1.6) / 1.4, 0.0, 1.0) * 1.6
	_chest.leaks = clampf(0.2 + 0.85 * build * (0.55 + 0.45 * pulse), 0.0, 1.0) * _key(f, [[3.0, 1.0], [3.4, 0.0]])
	# The unlock: the padlock jiggles as the key turns, the shackle clicks
	# up and swings open, then the padlock unhooks, tips and falls away.
	_chest.lock_turn = _key(f, [[2.05, 0.0], [2.15, 0.07], [2.25, -0.07], [2.35, 0.06], [2.45, -0.04], [2.52, 0.0], [2.8, 0.0], [2.95, 0.3], [3.5, 1.1]])
	_chest.shackle = _key(f, [[2.52, 0.0], [2.6, 1.25], [2.68, 1.0]])
	_chest.shackle_swing = _key(f, [[2.6, 0.0], [2.78, -0.62], [2.86, -0.52]])
	_chest.lock_drop = _key(f, [[2.82, 0.0], [3.5, 1.0]])
	_chest.lock_fade = _key(f, [[3.15, 1.0], [3.5, 0.0]])
	# The burst: the lid flies open, light floods out at once.
	_chest.lid = _key(f, [[3.05, VaultChest.LID_CLOSED], [3.55, 0.12], [3.85, 0.0]])
	_chest.bloom = _key(f, [[3.05, 0.0], [3.25, 1.0], [4.2, 0.85], [7.0, 0.5]])
	_chest.rays = _key(f, [[3.05, 0.0], [3.3, 1.0], [4.4, 0.85], [6.6, 0.7], [7.75, 0.6]])
	_chest.aura = _key(f, [[1.2, 0.0], [2.9, 0.4], [3.25, 1.0], [4.4, 0.7], [7.0, 0.45]])
	_flash_amount = _key(f, [[3.05, 0.0], [3.15, 1.0], [3.9, 0.0]])
	_flash.queue_redraw()
	# The prize rises out of the box through the beams, then flies on up
	# into the top of the screen, growing, and settles there with a bounce
	# in turning rays.
	var rest := _chest_at(PRIZE_CENTER)
	var mouth := _chest_at(VaultChest.MOUTH)
	var lid_top := _chest_at(Vector2(384, 172)).y
	var top_side := minf(_stage.size.x * 0.46, maxf(lid_top * 0.78, PRIZE_SIZE * _chest.get_scale_factor()))
	var top := Vector2(_stage.size.x * 0.5, maxf(lid_top * 0.5, top_side * 0.5))
	if _airborne:
		# Up in the air: the prize rises out of the box and hovers big just
		# over the open lid, in its light.
		top_side = _stage.size.x * 0.42
		top = Vector2(_stage.size.x * 0.5, maxf(top_side * 0.5, lid_top - top_side * 0.12))
	# One continuous flight (no stops on the way: a stop reads as a dropped
	# frame): out of the mouth, curving past the chest's prize spot, up to
	# the top, with one soft overshoot to land. Sized once (scaled after),
	# so the prize's art is not redrawn every frame.
	var travel := smoothstep(5.45, 8.0, f)
	var arrive := _back_out(travel, PRIZE_OVERSHOOT)
	var center := _bezier(mouth, rest, top, arrive)
	var low_side := PRIZE_SIZE * _chest.get_scale_factor()
	var side := maxf(lerpf(low_side * 0.35, top_side, arrive), 1.0)
	_prize.size = Vector2.ONE * top_side
	_prize.pivot_offset = _prize.size * 0.5
	_prize.position = center - _prize.size * 0.5
	_prize.scale = Vector2.ONE * side / top_side
	_prize.modulate.a = smoothstep(5.45, 5.95, f)
	var glory_side := top_side * 3.0
	_glory.size = Vector2.ONE * glory_side
	_glory.position = top - _glory.size * 0.5
	_glory.modulate.a = _key(f, [[7.2, 0.0], [8.2, 1.0]])
	# The prize light rises with it: faint as it leaves the box, full once
	# it has landed.
	var light_side := side * 2.9
	for layer: Control in [_prize_rays, _prize_halo]:
		layer.size = Vector2.ONE * light_side
		layer.position = center - layer.size * 0.5
	_set_prize_light(_key(f, [[5.6, 0.0], [6.6, 0.55], [8.0, 1.0]]))


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _floating:
		_apply_float()
	if _flash_amount > 0.0:
		_flash.queue_redraw()
	if _prize_light > 0.0:
		_prize_rays.queue_redraw()
		_prize_halo.queue_redraw()
	if _glory.visible and _glory.modulate.a > 0.0:
		_glory_turn += delta * 0.07
		_glory.queue_redraw()
	# Once the prize has landed: a shimmer glides over it every so often.
	if _found_mode or _glory.modulate.a < 0.99:
		_settled_for = -1.0
		_shimmer.set_shader_parameter("sweep", -1.0)
		return
	_settled_for = maxf(_settled_for, 0.0) + delta
	var cycle := fposmod(_settled_for, SHIMMER_EVERY)
	var view := get_viewport_rect().size
	var box := _prize.get_global_rect()
	_shimmer.set_shader_parameter("rect", Vector4(box.position.x / view.x, box.position.y / view.y, box.end.x / view.x, box.end.y / view.y))
	_shimmer.set_shader_parameter("sweep", cycle / SHIMMER_SECONDS if cycle < SHIMMER_SECONDS else -1.0)


## The burst of light: the whole screen washes bright, a white-gold glow
## blooms from the box, and lightning crackles out of it for a moment.
func _draw_flash() -> void:
	if _flash_amount <= 0.0 or _found_mode:
		return
	var a := _flash_amount
	_flash.draw_rect(Rect2(Vector2.ZERO, _flash.size), Color(1.0, 0.85, 0.5, 0.16 * a))
	var mouth := _chest.get_global_transform() * _chest.to_local_point(VaultChest.MOUTH + _chest.nudge) - _flash.global_position
	var glow := VaultChest.soft_texture()
	var reach := _flash.size.x * (0.5 + 0.6 * (1.0 - a))
	_flash.draw_texture_rect(glow, Rect2(mouth - Vector2.ONE * reach, Vector2.ONE * reach * 2.0), false, Color(1.0, 0.93, 0.7, 0.85 * a))
	_flash.draw_texture_rect(glow, Rect2(mouth - Vector2.ONE * reach * 0.35, Vector2.ONE * reach * 0.7), false, Color(1, 1, 1, a))
	# Lightning: jagged bolts leaping out, re-struck every few frames.
	var strike := int(_time * 24.0)
	for bolt: int in 5:
		var angle := -PI * 0.5 + (bolt - 2) * 0.5 + (_rand(bolt, strike) - 0.5) * 0.3
		var length := _flash.size.x * (0.2 + 0.14 * _rand(bolt + 9, strike))
		var points := PackedVector2Array([mouth])
		var at := mouth
		var steps := 7
		for step: int in steps:
			var forward := Vector2.from_angle(angle) * length / steps
			at += forward + forward.orthogonal().normalized() * (_rand(bolt * 31 + step, strike) - 0.5) * length * 0.16
			points.append(at)
		_flash.draw_polyline(points, Color(1.0, 0.8, 0.35, 0.22 * a), 16.0 * a + 1.0, true)
		_flash.draw_polyline(points, Color(1.0, 0.88, 0.55, 0.4 * a), 7.0 * a + 1.0, true)
		_flash.draw_polyline(points, Color(1.0, 1.0, 0.95, 0.9 * a), 2.4 * a + 0.6, true)


static func _rand(a: int, b: int) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


## Calm golden rays round the prize: wide and faint, their edges and tips
## fading softly away, turning very slowly, over a gentle glow.
func _draw_glory() -> void:
	var center := _glory.size * 0.5
	var reach := _glory.size.x * 0.5
	var gold := Color(1.0, 0.84, 0.42)
	var clear := Color(gold, 0.0)
	for ray: int in 10:
		var angle := _glory_turn + TAU * ray / 10.0
		# Each ray layered wide-and-faint over narrow, bright only along its
		# middle near the prize, so no edge or point shows.
		for layer: Vector2 in [Vector2(0.3, 0.07), Vector2(0.17, 0.08), Vector2(0.08, 0.08)]:
			var points := PackedVector2Array([
				center,
				center + Vector2.from_angle(angle - layer.x) * reach * 0.8,
				center + Vector2.from_angle(angle) * reach,
				center + Vector2.from_angle(angle + layer.x) * reach * 0.8])
			_glory.draw_polygon(points, PackedColorArray([Color(gold, layer.y), clear, clear, clear]))
	# Little stars twinkling round the prize.
	for index: int in 8:
		var angle := TAU * index / 8.0 + 0.35
		var spot := center + Vector2.from_angle(angle) * reach * (0.3 + 0.08 * (index % 3))
		var twinkle := maxf(sin(_time * 3.1 + index * 2.4), 0.0)
		if twinkle > 0.05:
			Sparkle.draw(_glory, spot, reach * 0.07 * (0.5 + twinkle), Color(1.0, 0.97, 0.8, twinkle))


func _set_prize_light(amount: float) -> void:
	_prize_light = 0.0 if _found_mode else amount
	_prize_rays.visible = _prize_light > 0.0
	_prize_halo.visible = _prize_light > 0.0
	_prize_rays.queue_redraw()
	_prize_halo.queue_redraw()


## Soft golden rays round the prize: eight main ones (long on the straight
## angles, shorter on the diagonals) and eight fine ones between, each a
## wide faint layer under a narrow one, fading out along its length, over a
## warm glow; turning very slowly.
func _draw_prize_rays() -> void:
	var center := _prize_rays.size * 0.5
	var reach := _prize_rays.size.x * 0.5
	var a := _prize_light
	var glow := VaultChest.soft_texture()
	_prize_rays.draw_texture_rect(glow, Rect2(center - Vector2.ONE * reach * 0.55, Vector2.ONE * reach * 1.1), false, Color(1.0, 0.9, 0.62, 0.38 * a))
	var turn := _time * PRIZE_RAY_TURN
	var gold := Color(1.0, 0.86, 0.45)
	for ray: int in PRIZE_RAYS * 2:
		var main := ray % 2 == 0
		var angle := turn + TAU * ray / (PRIZE_RAYS * 2.0) - PI * 0.5
		var length := reach * (PRIZE_RAY_LONG if ray % 4 == 0 else PRIZE_RAY_SHORT) if main else reach * 0.8
		var layers: Array[Vector2] = [Vector2(0.075, 0.16), Vector2(0.035, 0.3)]
		if not main:
			layers = [Vector2(0.03, 0.12), Vector2(0.012, 0.22)]
		for layer: Vector2 in layers:
			var side := Vector2.from_angle(angle + PI * 0.5) * reach * layer.x
			var tip := center + Vector2.from_angle(angle) * length
			var root := center + Vector2.from_angle(angle) * reach * 0.08
			var hot := Color(Color(1.0, 0.97, 0.85) if layer.x < 0.04 else gold, layer.y * a)
			var clear := Color(gold, 0.0)
			_prize_rays.draw_polygon(PackedVector2Array([root - side * 0.4, root + side * 0.4, tip + side * 0.08, tip - side * 0.08]), PackedColorArray([hot, hot, clear, clear]))


## In front of the chest: the bright core and gold halo ring (four little
## diamonds on it), and sparkles twinkling round the prize.
func _draw_prize_halo() -> void:
	var center := _prize_halo.size * 0.5
	var reach := _prize_halo.size.x * 0.5
	var a := _prize_light
	var glow := VaultChest.soft_texture()
	_prize_halo.draw_texture_rect(glow, Rect2(center - Vector2.ONE * reach * 0.42, Vector2.ONE * reach * 0.84), false, Color(1.0, 0.97, 0.88, 0.5 * a))
	var ring := reach * 0.36
	var gold := Color(0.96, 0.76, 0.33)
	_prize_halo.draw_arc(center, ring, 0.0, TAU, 96, Color(1.0, 0.85, 0.45, 0.25 * a), reach * 0.035, true)
	_prize_halo.draw_arc(center, ring, 0.0, TAU, 96, Color(gold, 0.7 * a), maxf(reach * 0.011, 1.0), true)
	for index: int in 4:
		var at := center + Vector2.from_angle(TAU * index / 4.0 - PI * 0.5) * ring
		var d := reach * 0.03
		_prize_halo.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -d * 1.5), at + Vector2(d, 0), at + Vector2(0, d * 1.5), at + Vector2(-d, 0)]), Color(1.0, 0.96, 0.84, 0.9 * a))
	# The design's six glints round the prize, gold and ice-blue, in turn.
	var spots: Array[Vector3] = [Vector3(-0.42, -0.13, 26), Vector3(0.41, -0.24, 20), Vector3(0.36, 0.22, 16), Vector3(-0.33, 0.26, 14), Vector3(-0.1, -0.39, 12), Vector3(0.52, 0.07, 10)]
	for index: int in spots.size():
		var spot := spots[index]
		var twinkle := maxf(sin(_time * 2.6 + index * 2.1), 0.0)
		if twinkle > 0.05:
			var color := Color(0.8, 0.9, 1.0) if index == 2 or index == 3 else Color(1.0, 0.95, 0.75)
			Sparkle.draw(_prize_halo, center + Vector2(spot.x, spot.y) * reach, reach * spot.z / 150.0 * (0.6 + 0.4 * twinkle), Color(color, twinkle * a))


## Ease-out with a small overshoot past 1 before settling (0 at 0, 1 at 1,
## smooth all the way).
static func _back_out(x: float, overshoot: float) -> float:
	var y := x - 1.0
	return 1.0 + (overshoot + 1.0) * y * y * y + overshoot * y * y


static func _bezier(from: Vector2, via: Vector2, to: Vector2, t: float) -> Vector2:
	return from.lerp(via, t).lerp(via.lerp(to, t), t)


## Linear between keyframes [[at, value], ...] (eased), held at the ends.
static func _key(at: float, keys: Array) -> float:
	if at <= float(keys[0][0]):
		return float(keys[0][1])
	for index: int in range(1, keys.size()):
		var later: Array = keys[index]
		if at <= float(later[0]):
			var earlier: Array = keys[index - 1]
			var span := float(later[0]) - float(earlier[0])
			var t := (at - float(earlier[0])) / span if span > 0.0 else 1.0
			t = t * t * (3.0 - 2.0 * t)
			return lerpf(float(earlier[1]), float(later[1]), t)
	return float(keys[keys.size() - 1][1])


## Legendary prizes: a second, bigger burst as the prize lands up top.
func _tween_legendary_extra() -> void:
	get_tree().create_timer(7.55 * TIME_SCALE).timeout.connect(func() -> void:
		if visible and not _found_mode:
			var at := _prize.global_position + _prize.size * 0.5 - _fx.global_position
			_fx.burst(at, 120, 1200.0)
			_play(Feedback.Sound.TITLE_CHIME))


func close() -> void:
	_floating = false
	_chest.rotation = 0.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_fx.clear()
	_shine.stop()
	hide()
	VaultChest.free_lids()


func get_title_text() -> String:
	return _title.text


func get_overline_text() -> String:
	return _overline.text


func get_collect_button() -> Button:
	return _collect_button


func get_later_button() -> Button:
	return _later_button


func is_found_mode() -> bool:
	return _found_mode


func get_entry() -> Dictionary:
	return _entry


func _show_open() -> void:
	_apply_time(END_AT)
	for item: Control in [_title, _caption, _points, _collect_button]:
		item.modulate.a = 1.0


func _burst() -> void:
	_play(Feedback.Sound.TITLE_CHIME)
	if _feedback != null:
		_feedback.vibrate(40)
	var mouth := _chest.global_position + _chest.to_local_point(VaultChest.MOUTH + _chest.nudge) - _fx.global_position
	_fx.burst(mouth, 80, 900.0)
	_fx.sparkle(mouth)


## The chest sits low and centred on the stage, a modest size (its light
## spills out over the stage around it).
func _place_stage() -> void:
	var width := minf(_stage.size.x * (FOUND_CHEST_WIDTH if _found_mode or _airborne else CHEST_WIDTH), _stage.size.y * STAGE_VIEW.size.x / STAGE_VIEW.size.y)
	var height := width * STAGE_VIEW.size.y / STAGE_VIEW.size.x
	_chest.size = Vector2(width, height)
	_chest.position = Vector2((_stage.size.x - width) * 0.5, _stage.size.y - height)
	# The backdrop's pedestal under the chest and its light where the prize
	# rises (once laid out).
	_backdrop.set_deferred("floor_point", _stage.position + _layout_offset() + _chest.position + _chest.to_local_point(Vector2(384, 684)))
	_backdrop.set_deferred("floor_width_px", width * 0.62)
	_backdrop.set_deferred("light_point", _stage.position + _layout_offset() + _chest_at(PRIZE_CENTER))
	if visible and not _found_mode:
		_apply_time(END_AT if _tween == null or not _tween.is_valid() else 0.0)


## Where the stage's parent sits in this panel (for the backdrop).
func _layout_offset() -> Vector2:
	return _stage.get_parent().get_global_rect().position - get_global_rect().position


func _on_collect() -> void:
	_play(Feedback.Sound.BUTTON)
	close()
	collected.emit()


## COLLECT, or OPEN on a found chest (opens it right here).
func _on_primary() -> void:
	if _found_mode:
		_play(Feedback.Sound.BUTTON)
		_shine.stop()
		if _tween != null and _tween.is_valid():
			_tween.kill()
		open_requested.emit()
		return
	_on_collect()


func _play(sound: Feedback.Sound) -> void:
	if _feedback != null:
		_feedback.play(sound)


static func _caption_for(entry: Dictionary) -> String:
	if entry.has("caption"):
		return String(entry["caption"])
	match String(entry["kind"]):
		VaultTrack.KIND_TITLE:
			return "A new title and badge for your Profile"
		VaultTrack.KIND_TRAIL:
			return "A new exit trail for your arrows"
		VaultTrack.KIND_SKIN:
			return "New chains and padlocks for your boards"
		VaultTrack.KIND_BACKGROUND:
			return "A new background for your boards"
		VaultTrack.KIND_HINTS:
			return "Free hints for the toughest boards"
		VaultTrack.KIND_WALLET:
			return "+%d coins and +%d diamonds for the Shop" % [int(entry.get("coins", 0)), int(entry.get("diamonds", 0))]
		VaultTrack.KIND_FRAME:
			return "A rare crest frame for your badge"
		VaultTrack.KIND_PLATE:
			return "A new name plate for your Profile"
		VaultTrack.KIND_BREAK:
			return "A new way for your padlocks to break"
	return "Bonus points toward your next theme"
