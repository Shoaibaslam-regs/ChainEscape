class_name PremiumCard
extends RefCounted
## The premium card look shared by the game's cards (Home, Profile, Level
## finish, Achievements, the Vault card): a soft top-to-bottom fill, a gold
## edge bright at the top and deeper below, and a fine light line inside
## the top edge (art: art_sources/cards/make_cards.py). Two sizes: CARD for
## cards and rows, FRAME (bolder edge, rounder) for pop-up cards, QUIET
## (a soft steel edge) for what is not earned yet. Follows
## light / dark: Palette.apply_to_node swaps the art (see refresh).

enum Kind { CARD, FRAME, QUIET }

const ART := {
	Kind.CARD: [preload("res://assets/cards/card_dark.svg"), preload("res://assets/cards/card_light.svg")],
	Kind.FRAME: [preload("res://assets/cards/frame_dark.svg"), preload("res://assets/cards/frame_light.svg")],
	Kind.QUIET: [preload("res://assets/cards/card_quiet_dark.svg"), preload("res://assets/cards/card_quiet_light.svg")],
}
## The art's corner (+ edge) in px: the 9-patch margins.
const MARGIN := {Kind.CARD: 30.0, Kind.FRAME: 48.0, Kind.QUIET: 30.0}
const META := &"premium_card"


## A card box with [param pad_x] / [param pad_y] padding inside.
static func box(kind: Kind = Kind.CARD, pad_x: float = 28.0, pad_y: float = 22.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.set_meta(META, int(kind))
	var margin: float = MARGIN[kind]
	for side: int in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		style.set_texture_margin(side, margin)
	style.content_margin_left = pad_x
	style.content_margin_right = pad_x
	style.content_margin_top = pad_y
	style.content_margin_bottom = pad_y
	refresh(style)
	return style


## The same card a touch darker (a pressed button).
static func pressed(style: StyleBoxTexture) -> StyleBoxTexture:
	var down := style.duplicate() as StyleBoxTexture
	down.modulate_color = Color(0.86, 0.86, 0.86) if Palette.is_light else Color(0.8, 0.8, 0.8)
	return down


## Every state of [param button] gets the card; pressed is a touch darker.
static func style_button(button: Button, style: StyleBoxTexture) -> void:
	for state: String in ["normal", "hover", "focus", "disabled", "hover_pressed"]:
		button.add_theme_stylebox_override(state, style)
	button.add_theme_stylebox_override("pressed", pressed(style))


## Puts the current mode's art on [param style] (a premium card).
static func refresh(style: StyleBoxTexture) -> void:
	var art: Array = ART[int(style.get_meta(META))]
	style.texture = art[1 if Palette.is_light else 0]


static func is_premium(style: StyleBox) -> bool:
	return style is StyleBoxTexture and style.has_meta(META)
