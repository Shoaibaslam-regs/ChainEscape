class_name PopupStyle
extends RefCounted
## The premium look shared by every pop-up (Out of moves, New twist, Out of
## hints, Pause, Achievement): a clean deep card with no border, outline,
## corner marks or shadow, softly filled secondary buttons so
## only the gold main button stands out, slow gold rays behind, a shine
## across the main button, and an entrance where the card springs up and its
## contents cascade in.

const CARD_COLOR := Color("161A22")
const CORNER_RADIUS := 44
const OPEN_SECONDS := 0.45
const CASCADE_START := 0.1
const CASCADE_STEP := 0.05
const SOFT_BUTTON := Color("1F2430")
const SOFT_BUTTON_PRESSED := Color("2A3140")


## The card's panel: deep surface, no border, no shadow.
static func card_box(accent: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = CARD_COLOR
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = 44
	box.content_margin_right = 44
	box.content_margin_top = 48
	box.content_margin_bottom = 44
	box.anti_aliasing = true
	return box


## An inner box (stat or progress card) without an outline: a soft fill.
static func soft_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = SOFT_BUTTON
	box.set_corner_radius_all(28)
	box.content_margin_left = 32
	box.content_margin_right = 32
	box.content_margin_top = 24
	box.content_margin_bottom = 24
	box.anti_aliasing = true
	return box


## Secondary buttons in [param content] (not the gold main one, not text-only
## ones) become softly filled, with no outline.
static func soften_buttons(content: Node) -> void:
	for node: Node in content.find_children("*", "Button", true, false):
		var button := node as Button
		if button.theme_type_variation != &"":
			continue
		var original := button.get_theme_stylebox("normal")
		var normal := StyleBoxFlat.new()
		normal.bg_color = SOFT_BUTTON
		normal.set_corner_radius_all(30)
		normal.anti_aliasing = true
		# Keep the button's own inner padding (icons stay off the edge).
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			normal.set_content_margin(side, maxf(original.get_content_margin(side), 28.0 if side == SIDE_LEFT or side == SIDE_RIGHT else 0.0) if original != null else 28.0)
		var pressed := normal.duplicate() as StyleBoxFlat
		pressed.bg_color = SOFT_BUTTON_PRESSED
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
		shine.start()
	return tween


## Stops the rays and the shine (the pop-up is closing).
static func stop(rays: CelebrationFx, shine: ShineSweep) -> void:
	if rays != null:
		rays.clear()
	if shine != null:
		shine.stop()
