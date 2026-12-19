class_name BombArt
extends RefCounted
## The Bomb Arrow's art from the Figma state library ("BOMB ARROW / VFX":
## bomb shell, fuse, fuse sparks, warning energy, explosion). Each piece is
## a 256 tile that lines up with the design's arrow (150 long, centred at
## 128, 128), so they are drawn as whole tiles around the bomb's centre.
## The bomb always stands upright (fuse up), whichever way its arrow points.

const SHELL := preload("res://assets/bomb/shell.svg")
const FUSE := preload("res://assets/bomb/fuse.svg")
const SPARKS := preload("res://assets/bomb/sparks.svg")
const WARNING := preload("res://assets/bomb/warning.svg")
const EXPLOSION := preload("res://assets/bomb/explosion.svg")

const TILE := 256.0
## The design arrow's half length in tile units, and the bomb's centre.
const ARROW_HALF := 75.0
const BOMB_CENTER := Vector2(95.0, 122.0)
## The explosion's centre in its tile.
const BLAST_CENTER := Vector2(84.0, 124.0)
## The arrow's half length in ArrowView's units of [code]half[/code].
const ARROW_HALF_IN_HALVES := 0.66
## Larger than the design's ratio to the arrow, so the countdown on its
## little screen reads on a phone's cell.
const SIZE := 2.4
## The bomb's red screen (design: 78.1..109.9 x 118.1..134.9 in the tile),
## where the countdown shows.
const SCREEN := Rect2(78.1, 118.1, 31.8, 16.8)

## The countdown's colours (design): coral while armed, mint once defused.
const READOUT := Color("FFE1D8")
const SAFE := Color("8BE0B1")
const READOUT_EDGE := Color("E0503F")
## The last seconds: the bomb flashes hard and the countdown ticks.
const CRITICAL_SECONDS := 5.0


## Tile units to pixels for an arrow of [param half].
static func unit(half: float) -> float:
	return half * ARROW_HALF_IN_HALVES / ARROW_HALF


## The bomb's centre in the arrow's own frame (arrow pointing right).
static func anchor(half: float) -> Vector2:
	return (BOMB_CENTER - Vector2.ONE * TILE * 0.5) * unit(half)


## The bomb's radius on screen.
static func radius(half: float) -> float:
	return 34.0 * unit(half) * SIZE


## Draws the bomb at [param center] in [param canvas]'s frame, upright
## ([param turn] undoes the canvas's own rotation). [param look]: "warning",
## "sparks", "glow" (0..1), "shell", "fuse" (alpha), "tilt" (radians),
## "grow" (scale), "glow_color".
static func draw(canvas: CanvasItem, center: Vector2, half: float, turn: float, look: Dictionary) -> void:
	var size := unit(half) * SIZE * float(look.get("grow", 1.0))
	var glow := float(look.get("glow", 0.0))
	canvas.draw_set_transform(center, turn + float(look.get("tilt", 0.0)), Vector2.ONE)
	if glow > 0.0:
		var soft := VaultChest.soft_texture()
		var reach := 70.0 * size * (1.0 + 0.25 * glow)
		canvas.draw_texture_rect(soft, Rect2(-Vector2.ONE * reach, Vector2.ONE * reach * 2.0), false, Color(look.get("glow_color", READOUT_EDGE), 0.75 * glow))
	var tile := Rect2(-BOMB_CENTER * size, Vector2.ONE * TILE * size)
	var warning := float(look.get("warning", 0.0))
	if warning > 0.0:
		canvas.draw_texture_rect(WARNING, tile, false, Color(1, 1, 1, warning))
	canvas.draw_texture_rect(SHELL, tile, false, Color(1, 1, 1, float(look.get("shell", 1.0))))
	canvas.draw_texture_rect(FUSE, tile, false, Color(1, 1, 1, float(look.get("fuse", 1.0))))
	var sparks := float(look.get("sparks", 0.0))
	if sparks > 0.0:
		canvas.draw_texture_rect(SPARKS, tile, false, Color(1, 1, 1, sparks))
	canvas.draw_set_transform(Vector2.ZERO)


## The countdown on the bomb's own red screen (as in the design), upright
## and moving with the bomb ([param look]: its "tilt" and "grow", as given
## to [method draw]). [param pop] (0..1) swells the digits as a second
## ticks over.
static func draw_readout(canvas: CanvasItem, center: Vector2, half: float, turn: float, text: String, color: Color, pop: float = 0.0, look: Dictionary = {}) -> void:
	var size := unit(half) * SIZE * float(look.get("grow", 1.0))
	if size <= 0.0:
		return
	var font := GameTheme.outfit(800)
	var screen := Rect2(SCREEN.position * size, SCREEN.size * size)
	# As big as the screen allows: its height, or its width for the text.
	var font_size := maxi(floori(SCREEN.size.y * size * 1.05), 6)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if wide > screen.size.x * 0.9:
		font_size = maxi(floori(font_size * screen.size.x * 0.9 / wide), 6)
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var mid := screen.get_center() - BOMB_CENTER * size
	# Upright on the bomb (turning with its tilt), the digits swelling on a tick.
	var on_bomb := Transform2D(turn + float(look.get("tilt", 0.0)), center)
	canvas.draw_set_transform_matrix(on_bomb * Transform2D(0.0, Vector2.ONE * (1.0 + 0.18 * pop), 0.0, mid))
	# A soft glow on the screen behind the digits, brighter on a tick.
	var glow := VaultChest.soft_texture()
	var reach := Vector2(screen.size.x * 0.75, screen.size.y * 0.9)
	canvas.draw_texture_rect(glow, Rect2(-reach, reach * 2.0), false, Color(color, (0.25 + 0.35 * pop) * color.a))
	# Digits centred on their cap height.
	var cap := font.get_ascent(font_size) * 0.72
	var baseline := Vector2(-text_size.x * 0.5, cap * 0.5)
	canvas.draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(roundi(font_size * 0.16), 1), Color(0.25, 0.02, 0.05, 0.6 * color.a))
	canvas.draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	canvas.draw_set_transform(Vector2.ZERO)


## "07" style: always two digits, as in the design.
static func digits(seconds: float) -> String:
	return "%02d" % clampi(ceili(seconds), 0, 99)
