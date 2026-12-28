class_name GiftBadge
extends Control
## The crystal-gold gift box that marks the way to a new Vault prize (the
## Figma "GIFT BOX NOTIFY" page; art: art_sources/gift_badge).
##
## On a step of the path (Home's emblem, Profile's Customize card, a tab) it
## shows how many new prizes lie further down, the number on the box's
## front. On the new prize itself it is the plain gift with its ribbon
## ([member plain]). Every SHAKE_EVERY seconds it gives a little shake.

const PLAIN_ART := preload("res://assets/gift/gift_badge.svg")
const COUNT_ART := preload("res://assets/gift/gift_counter.svg")
## The number's ink (a deeper gold; the box has no brown). Gold stays:
## ruby and violet were tried on 2026-12-28 and the user went back to gold.
const INK := Color("B8862A")
const SHAKE_EVERY := 2.2
## All badges are drawn this much of the size their screens ask for.
const SIZE_SCALE := 0.85
const SHAKE_SECONDS := 0.56
## The shake: [seconds, degrees] (left, right, smaller each time).
const SHAKE: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.08, -16.0), Vector2(0.16, 14.0), Vector2(0.24, -12.0), Vector2(0.32, 9.0), Vector2(0.4, -5.0), Vector2(0.48, 2.0), Vector2(0.56, 0.0)]
## Off with reduced motion: the badges stay still.
static var calm: bool = false
## Where new prizes are kept (Main sets it); none: no badges anywhere.
static var store: ProgressStore = null

## New prizes down this path (0 hides a counting badge).
var count: int = 0:
	set(value):
		count = maxi(value, 0)
		_refresh()
## The new prize itself: the plain gift, no number.
var plain: bool = false:
	set(value):
		plain = value
		_refresh()
var _time: float = 0.0


## A badge of [param side] pixels on [param host]'s top-right corner,
## hanging a little outside it ([param inside]: just within it, for cards
## that clip their contents).
static func attach(host: Control, side: float, is_plain: bool = false, inside: bool = false) -> GiftBadge:
	# Every badge a size smaller (asked 2026-12-28): tiny, still readable.
	side *= SIZE_SCALE
	var badge := GiftBadge.new()
	badge.name = "GiftBadge"
	badge.plain = is_plain
	badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	var out := 0.28 if not inside else -0.2
	badge.offset_left = -side * (1.0 - out)
	badge.offset_right = side * out
	badge.offset_top = -side * out - (0.02 * side if not inside else 0.0)
	badge.offset_bottom = side * (1.0 - out)
	host.add_child(badge)
	return badge


## New prizes of [param kinds] (VaultTrack KIND_*), 0 with no store.
static func count_of(kinds: Array) -> int:
	return store.new_prize_count(kinds) if store != null else 0


static func is_new(id: String) -> bool:
	return store != null and not id.is_empty() and store.is_new_prize(id)


## Prize [param id] has been seen: its badges go.
static func seen(id: String) -> void:
	if store != null and not id.is_empty():
		store.mark_prize_seen(id)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_refresh()


func _ready() -> void:
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	pivot_offset = size * 0.5


## The count as written on the box ("9+" past nine).
func get_label() -> String:
	return "" if plain else ("9+" if count > 9 else str(count))


func _refresh() -> void:
	visible = plain or count > 0
	set_process(visible)
	if not visible:
		rotation = 0.0
		scale = Vector2.ONE
	queue_redraw()


func _process(delta: float) -> void:
	if calm:
		rotation = 0.0
		scale = Vector2.ONE
		return
	_time = fmod(_time + delta, SHAKE_EVERY)
	var t := _time - (SHAKE_EVERY - SHAKE_SECONDS)
	if t < 0.0:
		rotation = 0.0
		scale = Vector2.ONE
		return
	var degrees := 0.0
	for index: int in SHAKE.size() - 1:
		var from := SHAKE[index]
		var to := SHAKE[index + 1]
		if t >= from.x and t <= to.x:
			var p := (t - from.x) / (to.x - from.x)
			degrees = lerpf(from.y, to.y, 0.5 - 0.5 * cos(PI * p))
	rotation = deg_to_rad(degrees)
	# A small pop: up quickly, back down over the rest of the shake.
	var pop := t / 0.12 if t < 0.12 else 0.5 + 0.5 * cos(PI * (t - 0.12) / (SHAKE_SECONDS - 0.12))
	scale = Vector2.ONE * (1.0 + 0.18 * clampf(pop, 0.0, 1.0))


func _draw() -> void:
	if not visible:
		return
	draw_texture_rect(PLAIN_ART if plain else COUNT_ART, Rect2(Vector2.ZERO, size), false)
	if plain:
		return
	# The number on the box's front (the art's 48 grid: the face's middle is
	# at 24, 32.5).
	var label := get_label()
	var font := GameTheme.outfit(800)
	var font_size := maxi(int(size.y * (0.3 if label.length() > 1 else 0.38)), 6)
	var middle := Vector2(size.x * 0.5, size.y * 32.5 / 48.0)
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := middle.y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2(middle.x - width * 0.5, baseline), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, INK)
