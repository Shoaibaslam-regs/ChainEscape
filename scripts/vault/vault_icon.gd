class_name VaultIcon
extends Control
## Vault art drawn in code: a treasure chest (closed, open or still locked
## away) or a chest's prize (title badge, exit trail, chain & lock skin,
## board background, free hints or bonus points). Drawn in a 100 x 100 box, scaled to fit.

enum Show { CHEST, PRIZE }
## CLOSED: a plain closed chest; NEXT: one waiting, glowing.
enum ChestState { LOCKED, NEXT, OPEN, CLOSED }

var show: Show = Show.PRIZE:
	set(value):
		show = value
		queue_redraw()
## A VaultTrack chest entry (for PRIZE).
var entry: Dictionary = {}:
	set(value):
		entry = value
		# A crest frame's painting is loaded here, not while drawing (a
		# texture first loaded mid-draw shows blank).
		var frame := FrameCatalog.find(String(value.get("id", ""))) if value.get("kind", "") == VaultTrack.KIND_FRAME else {}
		_frame_texture = load(String(frame["texture"])) as Texture2D if frame.has("texture") else null
		var art := PRIZE_ART % String(value.get("id", ""))
		# Rendered art (a .png) comes before the drawn one.
		var rendered := art.replace(".svg", ".png")
		if ResourceLoader.exists(rendered):
			art = rendered
		_prize_texture = load(art) as Texture2D if ResourceLoader.exists(art) else null
		queue_redraw()
var _frame_texture: Texture2D
## The prize's painted icon (assets/vault/prizes, designed on the Figma page
## "VAULT PRIZES"); prizes without one are drawn in code below.
var _prize_texture: Texture2D
## The Daily Streak Treasure's prize (not a Vault prize).
const KIND_STREAK_TREASURE := "streak_treasure"
const FREEZE_CRYSTAL := preload("res://assets/daily/freeze_crystal.svg")
const PRIZE_ART := "res://assets/vault/prizes/%s.svg"
var chest_state: ChestState = ChestState.NEXT:
	set(value):
		chest_state = value
		queue_redraw()

const GOLD := Color("F2C14E")
const GOLD_DARK := Color("A8701C")
const GOLD_LIGHT := Color("FFE7A3")
const TIERS: Array[Color] = [Color("D08A4E"), Color("C9D2DC"), Color("F2C14E")]
const TIER_DARK: Array[Color] = [Color("7A4320"), Color("6E7A88"), Color("A8701C")]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var side := minf(size.x, size.y)
	if side <= 0.0:
		return
	if show == Show.CHEST:
		_draw_chest()
		return
	draw_set_transform((size - Vector2.ONE * side) * 0.5, 0.0, Vector2.ONE * side / 100.0)
	_draw_prize()
	draw_set_transform(Vector2.ZERO)


# --- Chest -------------------------------------------------------------------

## The Vault chest (VaultChest's art): closed and glowing when it is next,
## dimmed when still locked away, open with light inside once opened.
func _draw_chest() -> void:
	var open := chest_state == ChestState.OPEN
	var region := VaultChest.OPEN_BOX if open else VaultChest.CLOSED_BOX
	var state := {
		"lid": VaultChest.LID_OPEN if open else VaultChest.LID_CLOSED,
		"gem_glow": 0.7 if chest_state == ChestState.NEXT else 0.0,
		"bloom": 0.55 if open else 0.0,
		"aura": 0.6 if chest_state == ChestState.NEXT else 0.0,
	}
	if chest_state == ChestState.LOCKED:
		state["tint"] = Color(0.5, 0.5, 0.56)
	VaultChest.paint(self, state, VaultChest.fit_transform(region, size))
	if open:
		# Opened: a green tick on the front.
		var side := minf(size.x, size.y)
		draw_set_transform((size - Vector2.ONE * side) * 0.5, 0.0, Vector2.ONE * side / 100.0)
		draw_circle(Vector2(82, 82), 13.0, Color("1F8A4C"))
		draw_circle(Vector2(82, 82), 10.5, Color("34C26F"))
		draw_polyline(PackedVector2Array([Vector2(76, 82), Vector2(80.5, 86.5), Vector2(88, 77)]), Color.WHITE, 3.2)
		draw_set_transform(Vector2.ZERO)


# --- Prizes ------------------------------------------------------------------

func _draw_prize() -> void:
	if _prize_texture != null:
		draw_texture_rect(_prize_texture, Rect2(0, 0, 100, 100), false)
		return
	match String(entry.get("kind", "")):
		VaultTrack.KIND_TITLE:
			_draw_badge(int(entry.get("tier", 1)))
		VaultTrack.KIND_TRAIL:
			_draw_trail(String(entry.get("id", "")))
		VaultTrack.KIND_SKIN:
			_draw_skin(String(entry.get("id", "")))
		VaultTrack.KIND_BACKGROUND:
			_draw_background(String(entry.get("id", "")))
		VaultTrack.KIND_HINTS:
			_draw_hints()
		VaultTrack.KIND_WALLET:
			_draw_wallet()
		KIND_STREAK_TREASURE:
			_draw_streak_treasure()
		VaultTrack.KIND_FRAME:
			_draw_frame()
		VaultTrack.KIND_PLATE:
			_draw_plate(String(entry.get("id", "")))
		VaultTrack.KIND_BREAK:
			# The padlock caught mid-break.
			draw_circle(Vector2(50, 50), 44, Color(1.0, 0.85, 0.4, 0.14))
			LockBreak.paint(self, Vector2(50, 54), 0.38, String(entry.get("id", "")), 1.5)
		_:
			_draw_coin()


## A shield badge in bronze, silver or gold with a key on it.
func _draw_badge(tier: int) -> void:
	var face: Color = TIERS[clampi(tier - 1, 0, 2)]
	var edge: Color = TIER_DARK[clampi(tier - 1, 0, 2)]
	var shield := PackedVector2Array([Vector2(50, 6), Vector2(86, 18), Vector2(82, 56), Vector2(50, 94), Vector2(18, 56), Vector2(14, 18)])
	draw_colored_polygon(shield, edge)
	var inner := PackedVector2Array()
	for point: Vector2 in shield:
		inner.append(Vector2(50, 50) + (point - Vector2(50, 50)) * 0.84)
	draw_colored_polygon(inner, face)
	var light := PackedVector2Array([inner[0], inner[1], inner[2], Vector2(50, 52)])
	draw_colored_polygon(light, Color(1, 1, 1, 0.18))
	# The key.
	draw_circle(Vector2(50, 34), 10.0, edge)
	draw_circle(Vector2(50, 34), 4.5, face)
	draw_line(Vector2(50, 43), Vector2(50, 72), edge, 6.0)
	draw_line(Vector2(50, 62), Vector2(58, 62), edge, 5.0)
	draw_line(Vector2(50, 70), Vector2(56, 70), edge, 5.0)
	# Stars for the tier.
	for star: int in tier:
		var x := 50.0 + (star - (tier - 1) * 0.5) * 13.0
		_star(Vector2(x, 84 - 3.0 * float(tier == 3 and star == 1)), 4.5, Color.WHITE if tier > 1 else GOLD_LIGHT)


## A gold arrow flying up-right, leaving the trail behind it.
func _draw_trail(id: String) -> void:
	match id:
		"sparks":
			for index: int in 9:
				var t := index / 8.0
				var point := Vector2(10, 90).lerp(Vector2(46, 54), t) + Vector2(sin(index * 2.3) * 10.0, cos(index * 1.7) * 10.0)
				_star(point, 3.0 + 5.0 * t, Color(1.0, 0.75 + 0.25 * t, 0.3 + 0.5 * t))
		"petals":
			for index: int in 7:
				var t := index / 6.0
				var point := Vector2(10, 90).lerp(Vector2(46, 54), t) + Vector2(sin(index * 2.1) * 11.0, cos(index * 1.3) * 9.0)
				_petal(point, 5.0 + 5.0 * t, index * 0.9, Color("F7A1C4").lerp(Color("FFD6E6"), t))
		"lightning":
			var bolt := PackedVector2Array([Vector2(8, 94), Vector2(22, 76), Vector2(14, 74), Vector2(32, 62), Vector2(26, 60), Vector2(48, 52)])
			draw_polyline(bolt, Color(0.55, 0.85, 1.0, 0.35), 9.0)
			draw_polyline(bolt, Color("9FE3FF"), 4.0)
			draw_polyline(bolt, Color.WHITE, 1.6)
	_arrow(Vector2(76, 24), -PI * 0.25, 42.0)


## Three links of the skin's chain, ending in its padlock.
func _draw_skin(id: String) -> void:
	var colors: Array[Color]
	match id:
		"rope":
			colors = [Color("6B4A26"), Color("C8975A"), Color("E9C48D")]
		"crystal":
			colors = [Color("2F7FA8"), Color("8EE3FF"), Color("E6FBFF")]
		_:
			colors = [GOLD_DARK, GOLD, GOLD_LIGHT]
	for index: int in 3:
		var center := Vector2(18 + index * 17.0, 30 + index * 13.0)
		var along := index % 2 == 1
		_link(center, -0.6 if not along else 0.97, colors, id == "rope")
	# The padlock.
	var body := Rect2(56, 58, 30, 26)
	draw_arc(Vector2(71, 58), 9.0, PI, TAU, 16, colors[0], 6.0)
	draw_arc(Vector2(71, 58), 9.0, PI, TAU, 16, colors[1], 3.0)
	var plate := Color("7A4A22") if id == "rope" else colors[1]
	_rounded(body, 5.0, colors[0])
	_rounded(body.grow(-2.5), 4.0, plate)
	draw_rect(Rect2(body.position + Vector2(3, 3), Vector2(body.size.x - 6, 5)), Color(1, 1, 1, 0.22))
	if id == "royal_gold":
		draw_colored_polygon(PackedVector2Array([Vector2(71, 64), Vector2(77, 70), Vector2(71, 77), Vector2(65, 70)]), Color("D0263A"))
		draw_colored_polygon(PackedVector2Array([Vector2(71, 65.5), Vector2(74, 69), Vector2(71, 69), Vector2(68, 69)]), Color(1, 0.7, 0.75, 0.8))
	else:
		draw_circle(Vector2(71, 69), 3.0, Color(0.1, 0.07, 0.04, 0.85))
		draw_rect(Rect2(69.8, 69, 2.4, 7), Color(0.1, 0.07, 0.04, 0.85))
	if id == "crystal":
		_star(Vector2(84, 50), 5.0, Color.WHITE)


func _link(center: Vector2, angle: float, colors: Array[Color], rope: bool) -> void:
	var points := PackedVector2Array()
	for step: int in 25:
		var a := TAU * step / 24.0
		points.append(center + Vector2(cos(a) * 12.0, sin(a) * 6.5).rotated(angle))
	draw_polyline(points, colors[0], 7.0, true)
	draw_polyline(points, colors[1], 4.5, true)
	if rope:
		# Twisted strands.
		for step: int in range(0, 24, 3):
			var a := TAU * step / 24.0
			var p := center + Vector2(cos(a) * 12.0, sin(a) * 6.5).rotated(angle)
			draw_line(p + Vector2(-1.6, -1.6).rotated(a + angle), p + Vector2(1.6, 1.6).rotated(a + angle), colors[0], 1.3)
	else:
		draw_polyline(points.slice(14, 22), colors[2], 1.8, true)


## A board-shaped swatch of the background with a small 3 x 3 board on it.
func _draw_background(id: String) -> void:
	var frame := Rect2(8, 8, 84, 84)
	var top: Color
	var bottom: Color
	match id:
		"starry_night":
			top = Color("1A2150")
			bottom = Color("070A1E")
		"deep_ocean":
			top = Color("0F6E86")
			bottom = Color("06243A")
		_:
			top = Color("A89478")
			bottom = Color("6C5A44")
	_rounded(frame, 5.0, GOLD_DARK)
	var inner := frame.grow(-3.0)
	for row: int in 20:
		var t := row / 19.0
		draw_rect(Rect2(inner.position.x, inner.position.y + inner.size.y * t, inner.size.x, inner.size.y / 19.0 + 0.6), top.lerp(bottom, t))
	match id:
		"starry_night":
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			for star: int in 22:
				var p := Vector2(rng.randf_range(14, 86), rng.randf_range(14, 86))
				draw_circle(p, rng.randf_range(0.6, 1.6), Color(1, 1, 0.9, rng.randf_range(0.5, 1.0)))
			_star(Vector2(72, 24), 4.5, Color("FFF3C4"))
			draw_circle(Vector2(26, 26), 8.0, Color("F6E7B0"))
			draw_circle(Vector2(30, 23), 7.0, top)
		"deep_ocean":
			for wave: int in 4:
				var y := 26.0 + wave * 16.0
				var line := PackedVector2Array()
				for step: int in 17:
					line.append(Vector2(12 + step * 4.75, y + sin(step * 0.9 + wave) * 2.5))
				draw_polyline(line, Color(0.6, 0.95, 1.0, 0.22 - wave * 0.03), 2.0)
			for bubble: Vector2 in [Vector2(76, 70), Vector2(80, 58), Vector2(74, 48)]:
				draw_arc(bubble, 2.6, 0, TAU, 12, Color(0.8, 1, 1, 0.6), 1.2)
		_:
			for row: int in 6:
				var y := 11.0 + row * 13.5
				draw_line(Vector2(11, y), Vector2(89, y), Color(0.25, 0.2, 0.14, 0.45), 1.4)
				var offset := 0.0 if row % 2 == 0 else 13.0
				for col: int in 4:
					var x := 11.0 + offset + col * 26.0
					if x < 89:
						draw_line(Vector2(x, y), Vector2(x, y + 13.5), Color(0.25, 0.2, 0.14, 0.45), 1.4)
	# A hint of the board on top.
	for gy: int in 3:
		for gx: int in 3:
			draw_circle(Vector2(30 + gx * 20, 34 + gy * 20), 1.6, Color(1, 1, 1, 0.3))
	_arrow(Vector2(50, 54), -PI * 0.5, 22.0)


const HINT_BULB := preload("res://assets/icons/hint_bulb.svg")
const COIN_ART := preload("res://assets/coins/coin.png")
const DIAMOND_ART := preload("res://assets/coins/diamond.png")


## A crest frame: its painting alone.
## A name plate: the plate on a soft glow, with a gold sparkle.
func _draw_plate(id: String) -> void:
	draw_circle(Vector2(50, 50), 44, Color(1.0, 0.85, 0.4, 0.14))
	NamePlate.draw(self, Rect2(2, 34, 96, 32), id)
	_star(Vector2(80, 30), 7.0, GOLD_LIGHT)


func _draw_frame() -> void:
	if _frame_texture == null:
		return
	var box := Rect2(4, 4, 92, 92)
	draw_texture_rect(_frame_texture, box, false)


## Coins and diamonds: a gold coin with the diamond in front, over a glow.
func _draw_wallet() -> void:
	draw_circle(Vector2(50, 50), 44, Color(1.0, 0.85, 0.4, 0.16))
	draw_circle(Vector2(50, 50), 34, Color(1.0, 0.88, 0.5, 0.22))
	draw_texture_rect(COIN_ART, Rect2(8, 10, 62, 62), false)
	draw_texture_rect(DIAMOND_ART, Rect2(42, 40, 52, 52), false)


## Free hints: the game's glowing hint bulb with a "+2" badge.
func _draw_hints() -> void:
	draw_circle(Vector2(50, 50), 44, Color(1.0, 0.85, 0.4, 0.16))
	draw_circle(Vector2(50, 50), 34, Color(1.0, 0.88, 0.5, 0.22))
	var bulb := Rect2(14, 10, 72, 70)
	draw_texture_rect(HINT_BULB, bulb, false)
	var font := GameTheme.font(900)
	var text := "+%d" % int(entry.get("hints", VaultTrack.HINTS_PER_CHEST))
	var center := Vector2(72, 76)
	draw_circle(center + Vector2(0, 2), 19, GOLD_DARK)
	draw_circle(center, 19, Color("2A8C5A"))
	draw_arc(center, 19, 0.0, TAU, 32, Color("FFF4CF"), 2.5)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_string(font, center + Vector2(-width * 0.5, 8), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)


## The Daily Streak Treasure: a Streak Freeze crystal with the hints badge
## (hints alone when the player already holds the most freezes).
func _draw_streak_treasure() -> void:
	if not bool(entry.get("freeze", true)):
		_draw_hints()
		return
	draw_circle(Vector2(50, 50), 46, Color(0.56, 0.83, 1.0, 0.16))
	draw_texture_rect(FREEZE_CRYSTAL, Rect2(4, 2, 92, 92), false)
	var center := Vector2(78, 76)
	draw_circle(center + Vector2(0, 2), 17, GOLD_DARK)
	draw_circle(center, 17, Color("1A1F35"))
	draw_arc(center, 16, 0.0, TAU, 32, GOLD, 2.5)
	draw_texture_rect(HINT_BULB, Rect2(center - Vector2(12, 13), Vector2(24, 24)), false)


## A gold coin with "+20".
func _draw_coin() -> void:
	draw_circle(Vector2(50, 52), 40, GOLD_DARK)
	draw_circle(Vector2(50, 50), 38, GOLD)
	draw_circle(Vector2(50, 50), 31, GOLD_DARK)
	draw_circle(Vector2(50, 50), 29.5, Color("F7CF62"))
	draw_arc(Vector2(50, 50), 34, PI * 1.1, PI * 1.6, 12, Color(1, 1, 1, 0.5), 3.0)
	var font := GameTheme.font(900)
	var text := "+%d" % int(entry.get("points", VaultTrack.BONUS_POINTS))
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	draw_string(font, Vector2(50 - width * 0.5, 60), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("6B3F0A"))


# --- Shapes ------------------------------------------------------------------

func _arrow(tip: Vector2, angle: float, length: float) -> void:
	var dir := Vector2.RIGHT.rotated(angle)
	var normal := dir.orthogonal()
	var head := length * 0.42
	var tail := tip - dir * length
	var neck := tip - dir * head
	var shape := PackedVector2Array([tip, neck + normal * head * 0.62, neck + normal * head * 0.24, tail + normal * head * 0.24, tail - normal * head * 0.24, neck - normal * head * 0.24, neck - normal * head * 0.62])
	var outline := PackedVector2Array()
	var center := tip - dir * length * 0.5
	for point: Vector2 in shape:
		outline.append(center + (point - center) * 1.14)
	draw_colored_polygon(outline, GOLD_DARK)
	draw_colored_polygon(shape, GOLD)
	draw_line(tail + normal * 1.5 + dir * 2.0, tip - dir * 3.0 + normal * 1.5, Color(GOLD_LIGHT, 0.9), 2.0)


func _star(center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for index: int in 10:
		var r := radius if index % 2 == 0 else radius * 0.42
		var a := -PI * 0.5 + PI * index / 5.0
		points.append(center + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(points, color)


func _petal(center: Vector2, length: float, angle: float, color: Color) -> void:
	var points := PackedVector2Array()
	for step: int in 12:
		var a := TAU * step / 12.0
		points.append(center + Vector2(cos(a) * length, sin(a) * length * 0.5).rotated(angle))
	draw_colored_polygon(points, color)
	draw_line(center - Vector2(length * 0.7, 0).rotated(angle), center + Vector2(length * 0.7, 0).rotated(angle), Color(1, 1, 1, 0.35), 1.0)


func _rounded(rect: Rect2, radius: float, color: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(radius))
	box.anti_aliasing = true
	draw_style_box(box, rect)
