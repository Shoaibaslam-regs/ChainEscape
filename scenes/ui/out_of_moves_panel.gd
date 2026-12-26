class_name OutOfMovesPanel
extends Control
## Shown when the level's wrong moves are used up: how much of the board was
## freed, then watch a rewarded ad or spend coins for one more move, open the
## Shop for more coins (the level waits underneath), or go home. No Restart
## here: the player keeps the board they built.
## Also the card for a level lost to a twist: BOOM! (a bomb went off),
## BURNED! (the fire spread too far) and SEALED IN! (a rock's stone walled an
## arrow in) each get their own hero art rising out
## of the card's top, 3D fire lettering, a bar in the fire's colour and a
## gold Restart (art: art_sources/fail/make_fail_heroes.py).

signal restart_requested
signal extra_move_requested
## Spend coins (ShopStore.MOVE_COINS) for one more move.
signal coin_move_requested
signal home_requested
## The Shop, for coins (the plain card only).
signal shop_requested

const RESTART_ICON := preload("res://assets/icons/restart.svg")
const HOME_ICON := preload("res://assets/icons/home_solid.svg")
const SHOP_ICON := preload("res://assets/icons/shop_bag.svg")
## The twist failures' looks: hero art, title lettering, the glow and bar
## colour, the hero's box and how far it sinks into the card. (The art loads
## only when a level is lost.)
const TWIST_LOOKS := {
	"boom": {"hero": "res://assets/fail/boom_hero.png", "title": "res://assets/fail/boom_title.png",
		"accent": Color("FF8A24"), "box": Vector2(500, 475), "sink": 34.0},
	"burned": {"hero": "res://assets/fail/burned_hero.png", "title": "res://assets/fail/burned_title.png",
		"accent": Color("F2541A"), "box": Vector2(540, 513), "sink": 60.0},
	"sealed": {"hero": "res://assets/fail/sealed_hero.png", "title": "res://assets/fail/sealed_title.png",
		"accent": Color("C9B08A"), "box": Vector2(500, 500), "sink": 70.0},
}
## The room the hero takes at the top of the card (it rises above it).
const HERO_SLOT_HEIGHT := 236.0
const HERO_GLOW_SIZE := Vector2(560, 380)
## The title says "so close" only from this much of the board freed.
const CLOSE_SHARE := 0.7

@onready var _card: PanelContainer = %Card
@onready var _title: MetalLabel = %Title
@onready var _progress: ArrowProgress = %Progress
@onready var _caption: Label = %Caption
@onready var _watch_button: WatchButton = %WatchButton
@onready var _restart_button: Button = %RestartButton
@onready var _shop_button: Button = %ShopButton

var _coin_button := CoinMoveButton.new()
var _hero_slot := Control.new()
var _hero := TextureRect.new()
var _hero_glow := TextureRect.new()
var _title_art := TextureRect.new()
var _bar_fill := StyleBoxFlat.new()
var _hero_sink := 0.0
## Restart is the gold main button (a twist failure has no ad to offer).
var _restart_is_main := false
var _hero_pop: Tween
## Restart's own (secondary) styles, put back on the plain card.
var _restart_styles := {}


func _ready() -> void:
	hide()
	_card.add_theme_stylebox_override("panel", PopupStyle.card_box(Palette.GOLD))
	PopupStyle.soften_buttons(_card)
	PopupStyle.add_icon_label(_restart_button, RESTART_ICON, "Restart")
	PopupStyle.add_icon_label(_shop_button, SHOP_ICON, "Shop")
	PopupStyle.add_icon_label(%HomeButton as Button, HOME_ICON, "Home")
	# The key that just broke, small, on top of the card.
	var key := BrokenKeyIcon.new()
	key.name = "BrokenKey"
	key.custom_minimum_size = Vector2(0, 150)
	var content := _card.get_node("Content") as VBoxContainer
	content.add_child(key)
	content.move_child(key, 0)
	_build_twist_look(content)
	# Coins for one more move, under the ad.
	content.add_child(_coin_button)
	content.move_child(_coin_button, _watch_button.get_index() + 1)
	_coin_button.spend_requested.connect(coin_move_requested.emit)
	_watch_button.pressed.connect(extra_move_requested.emit)
	_restart_button.pressed.connect(restart_requested.emit)
	_shop_button.pressed.connect(shop_requested.emit)
	%HomeButton.pressed.connect(home_requested.emit)


## [param progress]: (arrows freed, arrows in the level); [param coins]:
## the player's coins for the coin button (-1: no coin button).
func open(ad_available: bool, progress: Vector2i, coins: int = -1) -> void:
	FramePacer.wake(3.0)
	var share := float(progress.x) / maxi(progress.y, 1)
	var left := progress.y - progress.x
	_title.text = "SO CLOSE!" if share >= CLOSE_SHARE else "OUT OF MOVES"
	_caption.text = "Only %d %s left to free" % [left, "arrow" if left == 1 else "arrows"] if share >= CLOSE_SHARE else "Look for arrows with a clear way out"
	_progress.show_progress(progress)
	_watch_button.offer(ad_available)
	_coin_button.offer(coins)
	# Shop instead of Restart (Shop only where coins exist).
	_restart_button.visible = coins < 0
	_shop_button.visible = coins >= 0
	_set_key_visible(true)
	_set_twist_look("")
	PopupStyle.play_open(self, _card, _card.get_node("Content") as Container, null, _watch_button.get_shine())
	_title.play_glint(0.7, 0.3)


## A bomb went off: no extra move to watch for, just try again.
func open_exploded(progress: Vector2i) -> void:
	FramePacer.wake(3.0)
	_title.text = "BOOM!"
	_caption.text = "The bomb went off. Clear its way faster next time."
	_open_twist_failure("boom", progress)


## The fire spread past the board's limit (Burning Arrows).
func open_burned(progress: Vector2i) -> void:
	FramePacer.wake(3.0)
	_title.text = "BURNED!"
	_caption.text = "The fire spread too far. Free burning arrows sooner."
	_open_twist_failure("burned", progress)


## A rock's stone walled an arrow in: no move can free it, only a restart.
func open_sealed(progress: Vector2i) -> void:
	FramePacer.wake(3.0)
	_title.text = "SEALED IN!"
	_caption.text = "A stone blocked an arrow's only way out. Try a different order."
	_open_twist_failure("sealed", progress)


func _open_twist_failure(look: String, progress: Vector2i) -> void:
	_progress.show_progress(progress)
	_watch_button.visible = false
	_coin_button.visible = false
	# Nothing can save a lost twist level: Restart is the way on.
	_restart_button.visible = true
	_shop_button.visible = false
	_set_key_visible(false)
	_set_twist_look(look)
	PopupStyle.play_open(self, _card, _card.get_node("Content") as Container, null, null)
	_pop_hero()


# --- Twist failure look ----------------------------------------------------------

## The hero slot (art and its glow) above the title, and the lettering
## beside the title; both hidden until a twist failure.
func _build_twist_look(content: VBoxContainer) -> void:
	_hero_slot.name = "HeroSlot"
	_hero_slot.custom_minimum_size = Vector2(0, HERO_SLOT_HEIGHT)
	_hero_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow := Gradient.new()
	glow.set_color(0, Color(1, 1, 1, 0.55))
	glow.set_color(1, Color(1, 1, 1, 0.0))
	var glow_texture := GradientTexture2D.new()
	glow_texture.gradient = glow
	glow_texture.fill = GradientTexture2D.FILL_RADIAL
	glow_texture.fill_from = Vector2(0.5, 0.5)
	glow_texture.fill_to = Vector2(0.5, 1.0)
	_hero_glow.texture = glow_texture
	_hero_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_glow.size = HERO_GLOW_SIZE
	_hero_slot.add_child(_hero_glow)
	_hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_slot.add_child(_hero)
	_hero_slot.resized.connect(_place_hero)
	content.add_child(_hero_slot)
	content.move_child(_hero_slot, 0)
	_title_art.name = "TitleArt"
	_title_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_title_art.custom_minimum_size = Vector2(0, 112)
	_title_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_title_art)
	content.move_child(_title_art, _title.get_index() + 1)
	for state: String in ["normal", "hover", "focus", "disabled", "pressed"]:
		_restart_styles[state] = _restart_button.get_theme_stylebox(state)
	_bar_fill.set_corner_radius_all(9)
	_bar_fill.anti_aliasing = true
	# The Restart label and icon go dark on gold (after add_icon_label's own
	# colouring, which runs first on every redraw).
	_restart_button.draw.connect(func() -> void:
		if not _restart_is_main:
			return
		for node: Node in _restart_button.find_children("*", "", true, false):
			if node is Label:
				(node as Label).add_theme_color_override("font_color", Palette.GOLD_INK)
			elif node is TextureRect:
				(node as TextureRect).modulate = Palette.GOLD_INK)
	_set_twist_look("")


## [param look]: "boom", "burned", or "" for the plain Out of moves card.
func _set_twist_look(look: String) -> void:
	var twist := TWIST_LOOKS.has(look)
	_hero_slot.visible = twist
	_title_art.visible = twist
	_title.visible = not twist
	_restart_is_main = twist
	var bar := _bar()
	if twist:
		var data: Dictionary = TWIST_LOOKS[look]
		var accent: Color = data["accent"]
		_hero.texture = load(data["hero"]) as Texture2D
		_hero.size = data["box"]
		_hero.pivot_offset = _hero.size * Vector2(0.5, 0.6)
		_hero_sink = data["sink"]
		_hero_glow.modulate = accent
		_title_art.texture = load(data["title"]) as Texture2D
		_bar_fill.bg_color = accent
		if bar != null:
			bar.add_theme_stylebox_override("fill", _bar_fill)
		PopupStyle.style_primary(_restart_button)
		_place_hero()
	else:
		if bar != null:
			bar.remove_theme_stylebox_override("fill")
		for state: String in _restart_styles:
			_restart_button.add_theme_stylebox_override(state, _restart_styles[state])
	_restart_button.queue_redraw()


## The hero rises out of the card's top edge, its glow behind it.
func _place_hero() -> void:
	var width := _hero_slot.size.x
	_hero.position = Vector2((width - _hero.size.x) * 0.5, HERO_SLOT_HEIGHT - _hero.size.y + _hero_sink)
	_hero_glow.position = Vector2((width - HERO_GLOW_SIZE.x) * 0.5, HERO_SLOT_HEIGHT - HERO_GLOW_SIZE.y * 0.62)


## The hero bursts in: from small to a little too big, then settles.
func _pop_hero() -> void:
	if _hero_pop != null:
		_hero_pop.kill()
	_hero.scale = Vector2.ONE * 0.4
	_hero.modulate.a = 0.0
	_hero_pop = create_tween()
	_hero_pop.tween_interval(0.08)
	_hero_pop.tween_property(_hero, "modulate:a", 1.0, 0.12)
	_hero_pop.parallel().tween_property(_hero, "scale", Vector2.ONE * 1.12, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hero_pop.tween_property(_hero, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _bar() -> ProgressBar:
	var bars := _progress.find_children("*", "ProgressBar", true, false)
	return bars[0] as ProgressBar if not bars.is_empty() else null


func _set_key_visible(shown: bool) -> void:
	var key := _card.get_node("Content").get_node_or_null("BrokenKey") as Control
	if key != null:
		key.visible = shown


## The ad could not be shown: say so and point to coins or the Shop.
func show_ad_unavailable() -> void:
	_watch_button.visible = false
	if not _coin_button.visible:
		_caption.text = "No ad is available right now. Restart and try again."
	elif _coin_button.disabled:
		_caption.text = "No ad is available right now. Get coins in the Shop."
	else:
		_caption.text = "No ad is available right now. Use coins instead."


## Back from the Shop: the coin button shows the new balance.
func update_coins(coins: int) -> void:
	if _coin_button.visible:
		_coin_button.offer(coins)


func close() -> void:
	PopupStyle.stop(null, _watch_button.get_shine())
	hide()


func get_title_text() -> String:
	return _title.text


func get_watch_button() -> Button:
	return _watch_button


func get_coin_button() -> CoinMoveButton:
	return _coin_button


func get_restart_button() -> Button:
	return _restart_button


func get_shop_button() -> Button:
	return _shop_button
