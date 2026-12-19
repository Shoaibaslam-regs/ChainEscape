class_name SkinUnlockPanel
extends Control
## "New theme unlocked": shown after Level complete when the level's points
## earned a theme. A cut-corner card with a gold rim over the dimmed game
## (Figma "NEW THEME UNLOCK · CARD") in two designs: the wrapped ribbon (the
## gem stands over the top edge, the name on a ribbon round the card) and the
## hanging ribbon (the gem on a pennant from the top edge). Both have a
## premium entrance in the theme's own colours:
## - the card pops in; inside it an aurora sky ripples (ThemeAuroraBackdrop);
## - a comet of light streaks down and strikes the middle: a flash and a
##   shockwave ring, and the gem with its padlock grows out of the impact;
## - the padlock breaks (SkinUnlockReveal), rays rise round the gem in the
##   theme's colour and sparkles orbit it;
## - the name pops in with a glint, the theme's arrows arrive, then the
##   buttons rise one after another.
## A tap anywhere jumps to the end. With Reduced Motion the card simply fades
## in, already unlocked, and holds still.
## USE IT switches to the skin; LATER keeps the current one.

signal use_requested(theme_id: String)
signal later_requested

## When the comet strikes (the gem appears and its padlock starts to shake).
const ARRIVE_SECONDS := 0.75
const FADE_SECONDS := 0.4
const COMET_FROM := 0.2
const ORBIT_MOTES := 10
## How faint the locked gem waits while the comet falls.
const GHOST_ALPHA := 0.18
## Themes on the hanging ribbon; the others wear the wrapped one.
const HANGING: Array[String] = ["ruby", "snowflake"]
## Ribbon cloth (bright, deep, its folds) and the card's thin inner line on
## dark. Other themes: made from their own colours.
const CLOTH := {
	"emerald": [Color("2F9A52"), Color("14532A"), Color("0A2E17"), Color("8FE0A4")],
	"sapphire": [Color("3F6FDA"), Color("1B3680"), Color("0E1D4A"), Color("A9C4FF")],
	"ruby": [Color("D13A4E"), Color("7A1626"), Color("420A14"), Color("FFA9B4")],
	"snowflake": [Color("3C93C4"), Color("1B5478"), Color("0C2E45"), Color("BFEBFF")],
}
const GOLD := Color("F0C768")
const CREAM: Array[Color] = [Color("FFF8E6"), Color("FFF8E6"), Color("FFF8E6")]
## The hanging card's name, on dark and light.
const NAME_DARK: Array[Color] = [Color("FCE3A2"), Color("EABF6D"), Color("D79B38")]
const NAME_LIGHT: Array[Color] = [Color("D39A32"), Color("B17D23"), Color("8F5F14")]
## Design px (CardLook.K): the card's width, and each design's height, what
## stands over its top edge, and the places of its parts on the card.
const WIDTH := 345.0
const WRAPPED := {
	"height": 480.0, "above": 45.0, "gem": Rect2(88.5, -45, 168, 168), "over": Rect2(0, 133, 345, 18), "name": Rect2(0, 168, 345, 44),
	"caption": Rect2(0, 231, 345, 22), "tray": Rect2(24, 264, 297, 78), "use": Rect2(24, 358, 297, 54), "later": Rect2(92, 420, 161, 40),
}
const HUNG := {
	"height": 518.0, "above": 10.0, "gem": Rect2(84.5, 58, 176, 176), "over": Rect2(0, 18, 345, 20), "name": Rect2(0, 275, 345, 40),
	"caption": Rect2(0, 311, 345, 20), "tray": Rect2(38, 344, 269, 67), "use": Rect2(24, 414, 297, 54), "later": Rect2(92, 471, 161, 38),
}
const BAND := Rect2(-10, 160, 365, 60)
const PENNANT := Rect2(78, 0, 189, 276)

var _theme: Dictionary = {}
var _hangs: bool = false
var _scrim := ColorRect.new()
var _card := Control.new()
## Behind the card: the ribbon's folds.
var _folds := Control.new()
var _backdrop := ThemeAuroraBackdrop.new()
var _rim := CutCard.new()
## The ribbon's cloth, and what belongs to the name on it.
var _cloth := Control.new()
var _over := Label.new()
var _reveal := SkinUnlockReveal.new()
var _title := MetalLabel.new()
var _caption := Label.new()
var _tray := Control.new()
## The theme on show: an arrow, and a key chained to a locked arrow.
var _board := BoardView.new()
var _use_button: Button
var _later_button := Button.new()
## Comet, flash, shockwave and orbiting motes, over everything.
var _fx := Control.new()
var _shine: ShineSweep
var _feedback: Feedback
var _tween: Tween
var _accent: Color = Palette.GOLD
var _light: Color = Color.WHITE
var _colors: Array = CLOTH["emerald"]
## 0..1: how far the wrapped ribbon has unrolled from the card's middle.
var _unroll: float = 1.0:
	set(value):
		_unroll = value
		_cloth.queue_redraw()
		_folds.queue_redraw()
## 0..1 along the comet's flight (-1: none); the impact flash and ring (0..1);
## the orbiting motes' strength.
var _comet: float = -1.0
var _impact: float = -1.0
var _orbit: float = 0.0
## The card's size on this screen (1 = the design's).
var _fit: float = 1.0
var _time: float = 0.0
## True once the whole entrance has played (or was skipped).
var _done: bool = false
## Set by the game from Settings: no comet, shockwave or moving sky.
var reduced_motion: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Above the board's raised arrows (a ticking bomb sits a layer up).
	z_index = 5
	# The game stays in view behind, dimmed.
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_scrim.gui_input.connect(_on_tap)
	add_child(_scrim)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.gui_input.connect(_on_tap)
	add_child(_card)
	for part: Control in [_folds, _cloth, _tray, _board]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_folds.draw.connect(_draw_folds)
	_cloth.draw.connect(_draw_cloth)
	_tray.draw.connect(_draw_tray)
	# The aurora fills the card inside its rim; the content sits on it.
	_backdrop.corner_cut = CardLook.px(CutCard.CUT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The arrows' entrance stays in their own strip (not over the caption).
	_board.clip_contents = true
	_board.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for label: Label in [_over, _title, _caption]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_use_button = CardLook.gold_button("USE THIS THEME", "", true)
	_use_button.pressed.connect(func() -> void: use_requested.emit(String(_theme.get("id", ""))))
	for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		_later_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_later_button.text = "Maybe later"
	_later_button.add_theme_font_override("font", GameTheme.font(700))
	_later_button.add_theme_font_size_override("font_size", roundi(CardLook.px(15.0)))
	_later_button.pressed.connect(later_requested.emit)
	for part: Control in [_folds, _backdrop, _rim, _tray, _cloth, _reveal, _over, _title, _caption, _board, _use_button, _later_button]:
		_card.add_child(part)
	resized.connect(_place)
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fx)
	add_child(_fx)

	_shine = CardLook.add_shine(_use_button)
	_reveal.snapped.connect(_on_snapped)
	_reveal.revealed.connect(_on_revealed)
	hide()


## Optional: plays the padlock snap and the reveal chime.
func set_feedback(feedback: Feedback) -> void:
	_feedback = feedback


func open(theme: Dictionary) -> void:
	FramePacer.wake(6.0)
	_theme = theme
	var colors := _card_colors(theme)
	_accent = colors[1]
	_light = colors[0]
	_reveal.set_gem(load(String(theme["icon"])) if theme.has("icon") else null, colors[1])
	_dress(theme)
	_caption.text = "Unlocked at %s points" % _thousands(int(theme["points"]))
	# Dark: the game dimmed; light: a warm cream veil (not a grey wash).
	_scrim.color = Color(0, 0, 0, 0.62) if not Palette.is_light else Color(Color("F3ECDD"), 0.86)
	_board.apply_theme(theme)
	_board.set_board(null)
	_backdrop.set_colors(colors)
	_backdrop.strength = 0.0
	_backdrop.rays = 0.0
	_kill()
	_place()
	_shine.stop()
	show()
	modulate.a = 1.0
	_time = 0.0
	_orbit = 0.0
	_impact = -1.0
	_comet = -1.0
	_done = false
	_backdrop.animated = not reduced_motion
	_set_buttons_live(false)
	set_process(true)
	# Everything waits its turn: only the card and its sky at first (the
	# pennant hangs already), and the locked gem, faint, where the comet will
	# strike.
	for item: Control in _late_parts():
		item.modulate.a = 0.0
	_unroll = 1.0 if _hangs else 0.0
	_reveal.stop()
	_reveal.reset()
	_reveal.scale = Vector2.ONE
	_reveal.modulate.a = GHOST_ALPHA
	_scrim.modulate.a = 0.0
	_card.modulate.a = 0.0
	if reduced_motion:
		_finish_now()
		_scrim.modulate.a = 0.0
		_card.modulate.a = 0.0
		_tween = create_tween().set_parallel()
		_tween.tween_property(_scrim, "modulate:a", 1.0, 0.25)
		_tween.tween_property(_card, "modulate:a", 1.0, 0.25)
		return
	_tween = create_tween().set_parallel()
	_tween.tween_property(_scrim, "modulate:a", 1.0, 0.25)
	_tween.tween_property(_card, "modulate:a", 1.0, 0.2)
	_tween.tween_method(_pop_card, 0.86, 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_backdrop, "strength", 1.0, FADE_SECONDS).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void:
		_backdrop.focus_point = _sky_gem_center()
		_comet = 0.0).set_delay(COMET_FROM)
	_tween.tween_property(self, "_comet", 1.0, ARRIVE_SECONDS - COMET_FROM).set_delay(COMET_FROM).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_on_impact).set_delay(ARRIVE_SECONDS)


func close() -> void:
	_kill()
	_reveal.stop()
	_board.set_board(null)
	_shine.stop()
	set_process(false)
	hide()


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


## The card's light / main / deep colours: the theme's own, except where its
## main colour would vanish: a very dark one (Black) takes the theme's accent
## (gold), a very pale one in light mode (Snowflake) its deep colour.
static func _card_colors(theme: Dictionary) -> PackedColorArray:
	var colors := ArrowTheme.colors_of(theme)
	var main := colors[1]
	if main.get_luminance() < 0.3:
		main = theme.get("accent", main)
	elif Palette.is_light and main.get_luminance() > 0.6:
		main = colors[2]
	return PackedColorArray([colors[0], main, colors[2]])


## Where the gem sits (in this panel's space).
func _gem_center() -> Vector2:
	return _reveal.get_global_rect().get_center() - get_global_rect().position


## Where the gem sits in the card's sky.
func _sky_gem_center() -> Vector2:
	return _reveal.get_global_rect().get_center() - _backdrop.get_global_rect().position


func _late_parts() -> Array[Control]:
	return [_title, _caption, _tray, _board, _use_button, _later_button]


## The card's design, colours and words for [param theme].
func _dress(theme: Dictionary) -> void:
	_hangs = HANGING.has(theme["id"])
	var light := Palette.is_light
	_colors = CLOTH.get(theme["id"], [_accent, _accent.darkened(0.55), _accent.darkened(0.78), _light])
	var line: Color = _colors[0] if light else _colors[3]
	_rim.setup([], Color(line, 0.38), _colors[0])
	var words := String(theme["name"]).to_upper()
	var size_px := 32.0 if _hangs else 30.0
	_title.colors = (NAME_LIGHT if light else NAME_DARK) if _hangs else CREAM
	CardLook.style(_title, size_px, 900, Color.WHITE, 1.2)
	# A long name shrinks to fit its ribbon.
	var room := CardLook.px(300.0 if _hangs else 236.0)
	var wide := _name_width(words)
	if wide > room:
		CardLook.style(_title, floorf(size_px * room / wide), 900, Color.WHITE, 1.2)
	_title.text = words
	_over.text = "NEW THEME" if _hangs else "NEW THEME UNLOCKED"
	CardLook.style(_over, 14.0 if _hangs else 12.0, 900, Color("FFF3D0") if _hangs else (Color("9A6A1C") if light else Color("F0CB7A")), 2.2 if _hangs else 1.6)
	CardLook.style(_caption, 13.0 if _hangs else 14.0, 600, Color("4B5563") if light else Color("C6CDD8"))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		_later_button.add_theme_color_override(state, Color("6B5426") if light else Color("D8DCE4"))


func _name_width(words: String) -> float:
	return _title.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, _title.get_theme_font_size("font_size")).x


## Every part in its place, the card (with what stands over its top edge) in
## the middle of the screen, smaller on a screen too short for it.
func _place() -> void:
	var plan: Dictionary = HUNG if _hangs else WRAPPED
	var parts := {"gem": _reveal, "over": _over, "name": _title, "caption": _caption, "tray": _board, "use": _use_button, "later": _later_button}
	_card.size = Vector2(WIDTH, plan["height"]) * CardLook.K
	for part: String in parts:
		var spot: Rect2 = plan[part]
		(parts[part] as Control).position = spot.position * CardLook.K
		(parts[part] as Control).size = spot.size * CardLook.K
	for whole: Control in [_folds, _cloth, _tray, _rim]:
		whole.position = Vector2.ZERO
		whole.size = _card.size
		whole.queue_redraw()
	# Just under the rim, so no sky shows past it.
	_backdrop.position = Vector2.ONE * CardLook.K
	_backdrop.size = _card.size - Vector2.ONE * CardLook.K * 2.0
	var above := CardLook.px(plan["above"])
	var room := size.y - CardLook.px(CardLook.SCREEN_MARGIN) * 2.0
	_fit = minf(1.0, room / (_card.size.y + above)) if room > 0.0 else 1.0
	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2.ONE * _fit
	_card.position = (size - _card.size) * 0.5 + Vector2(0, above * 0.5 * _fit)


## The card pops in about its middle.
func _pop_card(amount: float) -> void:
	_card.scale = Vector2.ONE * _fit * amount


## Behind the card: where the wrapped ribbon turns round its sides, or the
## pennant goes over its top edge.
func _draw_folds() -> void:
	var k := CardLook.K
	if _hangs:
		var top := PENNANT.position * k
		_folds.draw_colored_polygon(PackedVector2Array([top + Vector2(0, 2) * k, top + Vector2(10, -10) * k, top + Vector2(PENNANT.size.x - 10, -10) * k, top + Vector2(PENNANT.size.x, 2) * k]), _colors[2])
		return
	if _unroll < 1.0:
		return
	var low := BAND.end.y * k
	for side: Array in [[BAND.position.x, 1.0], [BAND.end.x, -1.0]]:
		_folds.draw_colored_polygon(PackedVector2Array([Vector2(side[0] * k, low - 1.0), Vector2((side[0] + 12.0 * side[1]) * k, low - 1.0), Vector2((side[0] + 12.0 * side[1]) * k, low + 12.0 * k)]), _colors[2])


func _draw_cloth() -> void:
	if _hangs:
		_draw_pennant()
	elif _unroll > 0.0:
		_draw_band()


## The wrapped ribbon: cloth brighter in the middle, gold piping, stitches,
## and a diamond with a line each side of the name.
func _draw_band() -> void:
	var k := CardLook.K
	var middle := BAND.get_center().x * k
	var half := BAND.size.x * 0.5 * k * _unroll
	var top := BAND.position.y * k
	var tall := BAND.size.y * k
	var ends: Color = (_colors[0] as Color).lerp(_colors[1], _unroll)
	for side: float in [-1.0, 1.0]:
		var edge := middle + half * side
		_cloth.draw_polygon(PackedVector2Array([Vector2(middle, top), Vector2(edge, top), Vector2(edge, top + tall), Vector2(middle, top + tall)]), PackedColorArray([_colors[0], ends, ends, _colors[0]]))
		# The turn round the card's side, in shade.
		_cloth.draw_rect(Rect2(minf(edge, edge - side * 10.0 * k), top, 10.0 * k, tall), Color(_colors[2], 0.35))
	for line: Array in [[4.5, 2.0, 1.0], [BAND.size.y - 4.5, 2.0, 1.0]]:
		_cloth.draw_line(Vector2(middle - half, top + line[0] * k), Vector2(middle + half, top + line[0] * k), GOLD, line[1] * k)
	for down: float in [9.0, BAND.size.y - 9.0]:
		_cloth.draw_dashed_line(Vector2(middle - half, top + down * k), Vector2(middle + half, top + down * k), Color(GOLD, 0.45), k, 4.0 * k)
	if _unroll < 1.0:
		return
	var reach := _name_width(_title.text) * 0.5 + 24.0 * k
	var level := top + tall * 0.5
	for side: float in [-1.0, 1.0]:
		CutCard.draw_diamond(_cloth, Vector2(middle + side * reach, level), 6.0 * k, GOLD)
		var room := minf(22.0 * k, half - reach - 22.0 * k)
		if room > 0.0:
			_cloth.draw_line(Vector2(middle + side * (reach + 12.0 * k), level), Vector2(middle + side * (reach + 12.0 * k + room), level), GOLD, 1.6 * k, true)


## The pennant: cloth darker toward its notched end, gold piping, stitches,
## and a small divider under NEW THEME; a tear line on the card below it.
func _draw_pennant() -> void:
	var k := CardLook.K
	var at := PENNANT.position * k
	var wide := PENNANT.size.x
	var shape := PackedVector2Array()
	var shades := PackedColorArray()
	for point: Vector2 in [Vector2.ZERO, Vector2(wide, 0), Vector2(wide, 276), Vector2(wide * 0.5, 244), Vector2(0, 276)]:
		shape.append(at + point * k)
		shades.append((_colors[0] as Color).lerp(_colors[1], point.y / PENNANT.size.y))
	_cloth.draw_polygon(shape, shades)
	shape.append(shape[0])
	shades.append(shades[0])
	_cloth.draw_polyline_colors(shape, shades, 1.5, true)
	var piping := PackedVector2Array()
	for point: Vector2 in [Vector2(7, 0), Vector2(7, 264), Vector2(94.5, 234.5), Vector2(182, 264), Vector2(182, 0)]:
		piping.append(at + point * k)
	_cloth.draw_polyline(piping, GOLD, 2.0 * k, true)
	var stitch := [Vector2(12, 0), Vector2(12, 256), Vector2(94.5, 228.5), Vector2(177, 256), Vector2(177, 0)]
	for index: int in stitch.size() - 1:
		_cloth.draw_dashed_line(at + stitch[index] * k, at + stitch[index + 1] * k, Color(GOLD, 0.4), k, 4.0 * k, true, true)
	var level := 48.0 * k
	var middle := WIDTH * 0.5 * k
	CutCard.draw_diamond(_cloth, Vector2(middle, level), 5.0 * k, GOLD)
	for side: float in [-1.0, 1.0]:
		_cloth.draw_line(Vector2(middle + side * 12.0 * k, level), Vector2(middle + side * 56.0 * k, level), GOLD, 1.5 * k, true)


## What the arrows stand on: a tray, or on the hanging card a tear line.
func _draw_tray() -> void:
	var k := CardLook.K
	var line: Color = _colors[0] if Palette.is_light else _colors[3]
	if _hangs:
		_tray.draw_dashed_line(Vector2(22, 338) * k, Vector2(323, 338) * k, Color(line, 0.45), 1.5 * k, 4.0 * k)
		return
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 1, 1, 0.66) if Palette.is_light else Color(Color("05070C"), 0.5)
	box.border_color = Color(line, 0.3)
	box.set_border_width_all(roundi(k))
	box.set_corner_radius_all(roundi(16.0 * k))
	var spot: Rect2 = WRAPPED["tray"]
	_tray.draw_style_box(box, Rect2(spot.position * k, spot.size * k))


## The comet strikes: a flash and a shockwave, the gem grows out of it and
## its padlock starts to break.
func _on_impact() -> void:
	_comet = -1.0
	_impact = 0.0
	if _feedback != null:
		_feedback.play(Feedback.Sound.TITLE_CHIME)
		_feedback.vibrate(30)
	_reveal.pivot_offset = _reveal.size * 0.5
	_reveal.scale = Vector2.ONE * 0.7
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "_impact", 1.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_reveal, "modulate:a", 1.0, 0.15)
	_tween.tween_property(_reveal, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_reveal.play()


func get_theme_id() -> String:
	return String(_theme.get("id", ""))


func get_card() -> Control:
	return _card


func get_title_text() -> String:
	return _title.text


func get_reveal() -> SkinUnlockReveal:
	return _reveal


func get_use_button() -> Button:
	return _use_button


func get_later_button() -> Button:
	return _later_button


func _on_snapped() -> void:
	if _feedback != null:
		_feedback.play(Feedback.Sound.LOCK_SNAP)


## The gem is free: rays rise round it in the theme's colour, sparkles
## orbit it, the name pops in, the arrows arrive and the buttons rise.
func _on_revealed() -> void:
	if _feedback != null:
		_feedback.play(Feedback.Sound.UNLOCK)
	_backdrop.focus_point = _sky_gem_center()
	_tween = create_tween().set_parallel()
	var tween := _tween
	if not _hangs:
		tween.tween_property(self, "_unroll", 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_backdrop, "rays", 1.0, 0.7)
	tween.tween_property(self, "_orbit", 1.0, 0.8)
	_title.pivot_offset = _title.size * 0.5
	_title.scale = Vector2.ONE * 1.35
	tween.tween_property(_title, "modulate:a", 1.0, 0.2)
	tween.tween_property(_title, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: _title.play_glint(0.7, 0.0)).set_delay(0.3)
	tween.tween_property(_caption, "modulate:a", 1.0, 0.3).set_delay(0.25)
	tween.tween_property(_tray, "modulate:a", 1.0, 0.3).set_delay(0.3)
	tween.tween_property(_board, "modulate:a", 1.0, 0.2).set_delay(0.35)
	tween.tween_callback(func() -> void:
		_board.set_board(_showcase_board())
		_board.play_intro()).set_delay(0.35)
	var delay := 0.45
	for button: Control in [_use_button, _later_button]:
		var rest := button.position.y
		button.position.y = rest + 60.0
		tween.tween_property(button, "modulate:a", 1.0, 0.3).set_delay(delay)
		tween.tween_property(button, "position:y", rest, 0.4).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		delay += 0.12
	tween.tween_callback(func() -> void:
		_done = true
		_set_buttons_live(true)).set_delay(delay)
	tween.tween_callback(func() -> void: _shine.start(0.1)).set_delay(delay + 0.3)


## A tap before the end skips straight to it.
func _on_tap(event: InputEvent) -> void:
	if _done or not visible:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		_finish_now()
		get_viewport().set_input_as_handled()


func is_finished() -> bool:
	return _done


## Everything in its final place at once: the gem free, rays up, the name,
## the arrows and the buttons shown.
func _finish_now() -> void:
	_kill()
	_reveal.finish()
	if reduced_motion:
		_reveal.stop()
	_comet = -1.0
	_impact = -1.0
	_orbit = 0.0 if reduced_motion else 1.0
	_scrim.modulate.a = 1.0
	_card.modulate.a = 1.0
	_place()
	_backdrop.strength = 1.0
	_backdrop.rays = 1.0
	_backdrop.focus_point = _sky_gem_center()
	_reveal.scale = Vector2.ONE
	_title.scale = Vector2.ONE
	_unroll = 1.0
	_reveal.modulate.a = 1.0
	for item: Control in _late_parts():
		item.modulate.a = 1.0
	_board.set_board(_showcase_board())
	_board.finish_intro()
	_done = true
	_set_buttons_live(true)
	if not reduced_motion:
		_shine.start(0.1)
	_fx.queue_redraw()


## The buttons take taps only once they are shown (before that a tap skips).
func _set_buttons_live(live: bool) -> void:
	for button: Button in [_use_button, _later_button]:
		button.mouse_filter = Control.MOUSE_FILTER_STOP if live else Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	_fx.queue_redraw()


## The comet with its tail; the impact's flash and shockwave; the sparkles
## orbiting the gem.
func _draw_fx() -> void:
	var gem := _gem_center()
	var side := minf(_reveal.size.x, _reveal.size.y)
	if _comet >= 0.0:
		var start := Vector2(gem.x + size.x * 0.18, -40.0)
		var head := start.lerp(gem, _comet)
		var back := (start - gem).normalized()
		var length := minf(side * 1.6, head.distance_to(start))
		var core := Color.WHITE if not Palette.is_light else _accent.darkened(0.1)
		# A smooth tapering tail: a wide soft glow and a bright thin core.
		for step: int in 24:
			var k0 := float(step) / 24.0
			var k1 := float(step + 1) / 24.0
			var a := head + back * k0 * length
			var b := head + back * k1 * length
			_fx.draw_line(a, b, Color(_accent, 0.35 * (1.0 - k0)), lerpf(side * 0.12, 2.0, k0), true)
			_fx.draw_line(a, b, Color(core, 0.9 * (1.0 - k0)), lerpf(side * 0.04, 1.0, k0), true)
		Stamp.draw_disc(_fx, head, side * 0.11, Color(_light if not Palette.is_light else _accent, 0.35))
		Stamp.draw_disc(_fx, head, side * 0.045, Color(core, 0.95))
		Sparkle.draw(_fx, head, side * 0.18, Color(core, 0.9))
	if _impact >= 0.0 and _impact < 1.0:
		var flash := 1.0 - _impact
		Stamp.draw_disc(_fx, gem, side * (0.3 + 0.5 * _impact), Color(_light if not Palette.is_light else _accent, (0.6 if not Palette.is_light else 0.3) * flash * flash))
		for ring: int in 2:
			var t := clampf(_impact * (1.0 + ring * 0.35) - ring * 0.12, 0.0, 1.0)
			if t > 0.0 and t < 1.0:
				var ring_color := (_light if ring == 0 else _accent) if not Palette.is_light else (_accent if ring == 0 else _accent.darkened(0.3))
				_fx.draw_arc(gem, side * lerpf(0.2, 1.3 + ring * 0.4, t), 0.0, TAU, 64, Color(ring_color, (1.0 - t) * 0.9), lerpf(10.0, 1.0, t), true)
	if _orbit > 0.0:
		for index: int in ORBIT_MOTES:
			var angle := _time * 0.7 + TAU * index / ORBIT_MOTES
			var at := gem + Vector2(cos(angle) * side * 0.62, sin(angle) * side * 0.2 - side * 0.05)
			# The ones behind the gem are smaller and dimmer.
			var front := 0.5 + 0.5 * sin(angle)
			var twinkle := 0.6 + 0.4 * sin(_time * 3.0 + index * 1.7)
			var mote := _light.lerp(Color.WHITE, 0.4) if not Palette.is_light else _accent
			Sparkle.draw(_fx, at, side * lerpf(0.025, 0.06, front) * twinkle, Color(mote, _orbit * lerpf(0.35, 1.0, front)))


static func _showcase_board() -> BoardState:
	var board := BoardState.new(Vector2i(4, 1))
	board.add_arrow(Vector2i(0, 0), Arrow.Direction.UP)
	var key := board.add_arrow(Vector2i(1, 0), Arrow.Direction.UP)
	board.add_dependency(board.add_arrow(Vector2i(3, 0), Arrow.Direction.RIGHT), key)
	return board


static func _thousands(value: int) -> String:
	var text := str(value)
	var out := ""
	while text.length() > 3:
		out = "," + text.right(3) + out
		text = text.left(text.length() - 3)
	return text + out
