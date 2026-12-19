class_name FireArt
extends RefCounted
## The Burning Arrow's art from the Figma page "BURNING ARROW": the arrow
## body (component "BURNING ARROW / Arrow body", in its heat variants) and
## the VFX parts (Flames, Fire spread, Ember sparks, Smoke). Each is a 256
## tile pointing right that lines up with the design's arrow (x 44..216,
## shaft on y 128), so the layers are drawn as whole tiles around it.
##
## The design's state cards set each part's opacity; the game's stages use
## them: Ignition = "Small flames", Burning = "Increasing fire", Critical =
## "Critical burning", about to spread = "Fire spread", leaving = the
## "Successful escape" card (gold head).

const BODY_IGNITION := preload("res://assets/burning/body_ignition.svg")
const BODY_BURNING := preload("res://assets/burning/body_burning.svg")
const BODY_CRITICAL := preload("res://assets/burning/body_critical.svg")
const BODY_ESCAPE := preload("res://assets/burning/body_escape.svg")
const FLAMES := preload("res://assets/burning/flames.svg")
const SPREAD := preload("res://assets/burning/spread.svg")
const EMBERS := preload("res://assets/burning/embers.svg")
const SMOKE := preload("res://assets/burning/smoke.svg")

const TILE := 256.0
## The design arrow's centre in its tile and its length (tip to tail).
const CENTER := Vector2(130.0, 128.0)
const ARROW_LENGTH := 172.0
## The arrow's length in ArrowView's units of [code]half[/code] (the plain
## arrows run -0.6..0.66; the design's arrow is slimmer, so a little longer
## reads the same size).
const LENGTH_IN_HALVES := 1.5

## Opacity of [flames, embers, smoke, fire spread] in the design's state
## cards, by stage (FireSpread.Stage: none, ignition, burning, critical),
## then "Fire spread" and "Successful escape". Flames are never fainter
## than FLAMES_AT_LEAST, so a small fire still reads on a phone's cell.
const LOOKS: Array[Vector4] = [
	Vector4(0.0, 0.0, 0.0, 0.0),
	Vector4(0.3, 0.18, 0.1, 0.0),
	Vector4(0.6, 0.4, 0.25, 0.08),
	Vector4(0.95, 0.8, 0.5, 0.3),
]
const LOOK_SPREAD := Vector4(1.0, 1.0, 0.7, 1.0)
const LOOK_ESCAPE := Vector4(0.7, 0.65, 0.4, 0.6)
const FLAMES_AT_LEAST := 0.55
## The heat glow under the arrow (the design's "Heat glow"), by stage.
const GLOW := [0.0, 0.18, 0.38, 0.5]
const GLOW_COLOR := Color("FF7326")
const ESCAPE_GLOW_COLOR := Color("FFC04D")
## Critical: the warning pulse (a hot red halo) and the faster flicker.
const WARNING_COLOR := Color("FF3B1F")
const WARNING_RATE := 2.6
## How much the flames grow with the stage, and how fast they flicker.
const FLAME_SIZE := [0.0, 0.85, 1.0, 1.14]
const FLICKER_RATE := [0.0, 5.0, 7.0, 11.0]


## Tile units to pixels for an arrow of [param half].
static func unit(half: float) -> float:
	return half * LENGTH_IN_HALVES / ARROW_LENGTH


static func body_for(stage: int, escaping: bool) -> Texture2D:
	if escaping:
		return BODY_ESCAPE
	match stage:
		FireSpread.Stage.CRITICAL:
			return BODY_CRITICAL
		FireSpread.Stage.BURNING:
			return BODY_BURNING
	return BODY_IGNITION


## The opacities to use: the stage's, blended toward "Fire spread" by
## [param spreading] (0..1), or the escape card's.
static func look_for(stage: int, spreading: float, escaping: bool) -> Vector4:
	if escaping:
		return LOOK_ESCAPE
	var look: Vector4 = LOOKS[clampi(stage, 0, LOOKS.size() - 1)]
	look = look.lerp(LOOK_SPREAD, clampf(spreading, 0.0, 1.0))
	look.x = maxf(look.x, FLAMES_AT_LEAST) if stage > 0 else look.x
	return look


## Everything behind the body: the heat glow (and the critical warning),
## the fire-spread light at the tip and the flames, flickering.
## [param look]: "stage", "time", "spreading", "escaping", "pop" (1 -> 0
## as it catches), "alpha".
static func draw_back(canvas: CanvasItem, offset: Vector2, half: float, look: Dictionary) -> void:
	var stage := int(look.get("stage", 0))
	var time := float(look.get("time", 0.0))
	var escaping := bool(look.get("escaping", false))
	var alpha := float(look.get("alpha", 1.0))
	var pop := float(look.get("pop", 0.0))
	var parts := look_for(stage, float(look.get("spreading", 0.0)), escaping)
	var u := unit(half)
	var soft := VaultChest.soft_texture()
	var glow: float = GLOW[clampi(stage, 0, 3)] if not escaping else 0.45
	glow = minf(glow + 0.5 * pop, 1.0)
	if glow > 0.0:
		var reach := Vector2(100.0, 62.0) * u * (1.0 + 0.3 * pop)
		var color := ESCAPE_GLOW_COLOR if escaping else GLOW_COLOR
		canvas.draw_texture_rect(soft, Rect2(offset - reach, reach * 2.0), false, Color(color, glow * alpha))
	if stage == FireSpread.Stage.CRITICAL and not escaping:
		var beat := 0.5 + 0.5 * sin(TAU * WARNING_RATE * time)
		var reach := Vector2(118.0, 84.0) * u * (1.0 + 0.08 * beat)
		canvas.draw_texture_rect(soft, Rect2(offset - reach, reach * 2.0), false, Color(WARNING_COLOR, (0.25 + 0.35 * beat) * alpha))
	var tile := Rect2(offset - CENTER * u, Vector2.ONE * TILE * u)
	if parts.w > 0.0:
		canvas.draw_texture_rect(SPREAD, tile, false, Color(1, 1, 1, parts.w * alpha))
	if parts.x > 0.0:
		# Two passes of the flames, swaying out of step, grow and flicker
		# about the shaft.
		var rate: float = FLICKER_RATE[clampi(stage, 0, 3)] if not escaping else 9.0
		var size: float = FLAME_SIZE[clampi(stage, 0, 3)] if not escaping else 0.9
		size *= 1.0 + 0.3 * pop
		for pass_index: int in 2:
			var phase := time * rate + pass_index * 2.1
			var stretch := size * (1.0 + 0.07 * sin(phase) + 0.03 * sin(phase * 2.3))
			var sway := Vector2(2.0 * sin(phase * 0.7), 0.0) * u
			canvas.draw_set_transform(offset + sway, 0.0, Vector2(size, stretch))
			var flame_tile := Rect2(-CENTER * u, Vector2.ONE * TILE * u)
			canvas.draw_texture_rect(FLAMES, flame_tile, false, Color(1, 1, 1, parts.x * alpha * (0.75 if pass_index == 0 else 0.55)))
		canvas.draw_set_transform(Vector2.ZERO)


## The body itself (its heat variant) and a hot flash as it catches.
static func draw_body(canvas: CanvasItem, offset: Vector2, half: float, look: Dictionary, tint: Color = Color.WHITE) -> void:
	var u := unit(half)
	var tile := Rect2(offset - CENTER * u, Vector2.ONE * TILE * u)
	var body := body_for(int(look.get("stage", 0)), bool(look.get("escaping", false)))
	canvas.draw_texture_rect(body, tile, false, Color(tint, tint.a * float(look.get("alpha", 1.0))))
	var pop := float(look.get("pop", 0.0))
	if pop > 0.0:
		canvas.draw_texture_rect(body, tile, false, Color(1.0, 0.95, 0.75, 0.55 * pop))


## In front: embers and smoke rising up the screen (upright whatever way
## the arrow points: [param turn] undoes the canvas's rotation).
static func draw_front(canvas: CanvasItem, offset: Vector2, half: float, turn: float, look: Dictionary) -> void:
	var stage := int(look.get("stage", 0))
	var time := float(look.get("time", 0.0))
	var alpha := float(look.get("alpha", 1.0))
	var parts := look_for(stage, float(look.get("spreading", 0.0)), bool(look.get("escaping", false)))
	var u := unit(half)
	var speed := 1.0 if stage < FireSpread.Stage.CRITICAL else 1.8
	# Embers: two loops out of step, each rising and fading.
	if parts.y > 0.0:
		for loop: int in 2:
			var t := fposmod(time * 0.45 * speed + loop * 0.5, 1.0)
			var rise := Vector2(4.0 * sin(TAU * t + loop), -46.0 * t) * u
			var fade := sin(PI * t)
			canvas.draw_set_transform(offset, turn)
			canvas.draw_texture_rect(EMBERS, Rect2(-CENTER * u + rise, Vector2.ONE * TILE * u), false, Color(1, 1, 1, parts.y * fade * alpha))
	# Smoke: the two wisps drift up and fade, slower.
	if parts.z > 0.0:
		var t := fposmod(time * 0.22 * speed, 1.0)
		var rise := Vector2(0.0, 18.0 - 40.0 * t) * u
		canvas.draw_set_transform(offset, turn)
		canvas.draw_texture_rect(SMOKE, Rect2(-CENTER * u + Vector2(20.0, 40.0) * u + rise, Vector2.ONE * TILE * u), false, Color(1, 1, 1, minf(parts.z * 1.6, 1.0) * sin(PI * t) * alpha))
	canvas.draw_set_transform(Vector2.ZERO)
