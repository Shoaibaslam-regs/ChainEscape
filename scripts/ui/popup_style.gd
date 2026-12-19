class_name PopupStyle
extends RefCounted
## The premium look shared by every pop-up (Out of moves, New twist, Out of
## hints, Pause, Achievement): a clean deep card with no border, outline,
## corner marks or shadow, softly filled secondary buttons so
## only the gold main button stands out, slow gold rays behind celebrations (not Out of moves or Out of hints), a shine
## across the main button, and an entrance where the card springs up and its
## contents cascade in.

const OPEN_SECONDS := 0.45
const CASCADE_START := 0.1
const CASCADE_STEP := 0.05


## The card's panel: the premium pop-up card (PremiumCard FRAME: a soft
## fill and a bold gold edge, no shadow).
static func card_box(_accent: Color) -> StyleBoxTexture:
	var box := PremiumCard.box(PremiumCard.Kind.FRAME, 44.0, 44.0)
	box.content_margin_top = 48
	return box


## An inner box (stat or progress card) without an outline: a soft fill.
static func soft_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.SOFT_BUTTON
	box.set_corner_radius_all(GameTheme.CARD_RADIUS)
	box.content_margin_left = 32
	box.content_margin_right = 32
	box.content_margin_top = 24
	box.content_margin_bottom = 24
	box.anti_aliasing = true
	return box


# --- The one button style (the Pause card's) ----------------------------------

const PRIMARY_RADIUS := 40
const SECONDARY_RADIUS := 30


## The main button: a flat gold pill.
static func primary_box(pressed: bool = false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.GOLD.darkened(0.08) if pressed else Palette.GOLD
	box.set_corner_radius_all(PRIMARY_RADIUS)
	box.content_margin_left = 32
	box.content_margin_right = 32
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	box.anti_aliasing = true
	return box


## Every other button: cream with a thin gold edge.
static func secondary_box(pressed: bool = false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.SOFT_BUTTON_PRESSED if pressed else Palette.SOFT_BUTTON
	box.border_color = Color(Palette.GOLD, 0.4)
	box.set_border_width_all(2)
	box.set_corner_radius_all(SECONDARY_RADIUS)
	box.content_margin_left = 32
	box.content_margin_right = 32
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	box.anti_aliasing = true
	return box


static func style_primary(button: Button) -> void:
	for state: String in ["normal", "hover", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, primary_box())
	button.add_theme_stylebox_override("pressed", primary_box(true))


## [param text_inset]: left padding for icon rows (0 keeps the default).
static func style_secondary(button: Button, text_inset: float = 0.0) -> void:
	var normal := secondary_box()
	var pressed := secondary_box(true)
	if text_inset > 0.0:
		normal.content_margin_left = text_inset
		pressed.content_margin_left = text_inset
	for state: String in ["normal", "hover", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, normal)
	button.add_theme_stylebox_override("pressed", pressed)


## An icon beside a word (or above it), centred, on a secondary button
## without text.
static func add_icon_label(button: Button, icon: Texture2D, text: String, above: bool = false) -> void:
	var row := BoxContainer.new()
	row.vertical = above
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 2 if above else 16)
	button.add_child(row)
	var picture := TextureRect.new()
	picture.texture = icon
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2.ONE * (46 if above else 38)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(picture)
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"HeadingLabel"
	label.add_theme_font_size_override("font_size", 27 if above else 32)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(label)
	# Both follow light / dark (a switch redraws every node).
	button.draw.connect(func() -> void:
		picture.modulate = Palette.TEXT
		label.add_theme_color_override("font_color", Palette.TEXT))


## Secondary buttons in [param content] (not the gold main one, not text-only
## ones) take the shared secondary style.
static func soften_buttons(content: Node) -> void:
	for node: Node in content.find_children("*", "Button", true, false):
		var button := node as Button
		if button.theme_type_variation != &"":
			continue
		var original := button.get_theme_stylebox("normal")
		var normal := secondary_box()
		# Keep the button's own inner padding (icons stay off the edge).
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			normal.set_content_margin(side, maxf(original.get_content_margin(side), 28.0 if side == SIDE_LEFT or side == SIDE_RIGHT else 0.0) if original != null else 28.0)
		var pressed := normal.duplicate() as StyleBoxFlat
		pressed.bg_color = Palette.SOFT_BUTTON_PRESSED
		for state: String in ["normal", "hover", "focus", "disabled"]:
			button.add_theme_stylebox_override(state, normal)
		button.add_theme_stylebox_override("pressed", pressed)


## Slow gold rays behind the card (added under [param above_of]).
static func add_rays(root: Control, above_of: Control) -> CelebrationFx:
	var rays := CelebrationFx.new()
	rays.name = "PopupRays"
	rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(rays)
	root.move_child(rays, above_of.get_index() + 1)
	return rays


## A band of light sweeping across [param button] now and then.
static func add_shine(button: Button) -> ShineSweep:
	var shine := ShineSweep.new()
	button.clip_contents = true
	button.add_child(shine)
	return shine


## The premium entrance: the pop-up fades in, the card springs up from a
## little below, the rays rise behind it and the contents cascade in.
static func play_open(root: Control, card: Control, content: Container, rays: CelebrationFx = null, shine: ShineSweep = null) -> Tween:
	root.show()
	root.modulate.a = 0.0
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2.ONE * 0.86
	var tween := root.create_tween().set_parallel()
	tween.tween_property(root, "modulate:a", 1.0, 0.22)
	tween.tween_property(card, "scale", Vector2.ONE, OPEN_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var index := 0
	for child: Node in content.get_children():
		var item := child as Control
		if item == null or not item.visible:
			continue
		item.modulate.a = 0.0
		tween.tween_property(item, "modulate:a", 1.0, 0.25).set_delay(CASCADE_START + index * CASCADE_STEP)
		index += 1
	if rays != null:
		rays.rays = 0.0
		tween.tween_callback(func() -> void:
			rays.focus = card.get_global_rect().position + Vector2(card.size.x * 0.5, 120.0) - rays.get_global_rect().position)
		tween.tween_property(rays, "rays", 0.8, 0.6).set_delay(0.1)
	if shine != null:
		shine.start(0.3)
	return tween


## Stops the rays and the shine (the pop-up is closing).
static func stop(rays: CelebrationFx, shine: ShineSweep) -> void:
	if rays != null:
		rays.clear()
	if shine != null:
		shine.stop()


## A button inside [param scroll] that never blocks scrolling: a drag that
## starts on it still scrolls the list (the touch passes through), and
## [param on_tap] runs only for a real tap, when the list did not move
## between press and release.
static func tap_in_scroll(button: BaseButton, scroll: ScrollContainer, on_tap: Callable) -> void:
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.button_down.connect(func() -> void:
		button.set_meta("scroll_at", Vector2i(scroll.scroll_horizontal, scroll.scroll_vertical)))
	button.pressed.connect(func() -> void:
		var at: Vector2i = button.get_meta("scroll_at", Vector2i(scroll.scroll_horizontal, scroll.scroll_vertical))
		button.remove_meta("scroll_at")
		if absi(scroll.scroll_horizontal - at.x) <= 8 and absi(scroll.scroll_vertical - at.y) <= 8:
			on_tap.call())
