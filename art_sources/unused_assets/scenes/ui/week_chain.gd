class_name WeekChain
extends Control
## The last seven days of the Daily challenge as one chain: solved days are
## gold with a tick and join up in gold, today waits as a glowing padlock.

const CHECK := preload("res://assets/icons/check.svg")
const LETTER_HEIGHT := 34.0
## The gold chain metal between solved days.
const GOLD_CHAIN: Array[Color] = [Color("E8B04A"), Color("FFF0BF"), Color("9C6B1C")]

## DailyStore.week(): {key, letter, solved, is_today}.
var days: Array[Dictionary] = []:
	set(value):
		days = value
		queue_redraw()
var _time: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 108)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	if AnimatedFrame.animate and not days.is_empty() and not days.back()["solved"] and is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	if days.is_empty():
		return
	var step := size.x / days.size()
	var radius := minf(step * 0.36, (size.y - LETTER_HEIGHT) * 0.44)
	var y := (size.y - LETTER_HEIGHT) * 0.5
	for index: int in days.size() - 1:
		var joined: bool = days[index]["solved"] and days[index + 1]["solved"]
		_draw_links(Vector2(step * (index + 0.5), y), Vector2(step * (index + 1.5), y), joined)
	var font := GameTheme.font(800)
	for index: int in days.size():
		var day := days[index]
		var center := Vector2(step * (index + 0.5), y)
		_draw_day(center, radius, day["solved"], day["is_today"])
		var color := Palette.TEXT if day["is_today"] else Palette.TEXT_TERTIARY
		draw_string(font, Vector2(step * index, size.y - 6.0), day["letter"], HORIZONTAL_ALIGNMENT_CENTER, step, 22, color)


func _draw_links(from: Vector2, to: Vector2, gold: bool) -> void:
	var metal := PackedColorArray(GOLD_CHAIN) if gold else PackedColorArray()
	for link: int in 5:
		var texture := Stamp.link(link % 2 == 1, metal)
		draw_set_transform(from.lerp(to, (link + 0.5) / 5.0), 0.0, Vector2.ONE * 0.5)
		draw_texture(texture, -texture.get_size() * 0.5, Color(1, 1, 1, 1.0 if gold else 0.55))
	draw_set_transform(Vector2.ZERO)


func _draw_day(center: Vector2, radius: float, solved: bool, today: bool) -> void:
	if solved:
		Stamp.draw_disc(self, center, radius, Palette.GOLD_DARK)
		Stamp.draw_disc(self, center - Vector2(0, 1.5), radius - 2.0, Palette.GOLD)
		var side := radius * 1.15
		draw_texture_rect(CHECK, Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)
	elif today:
		var pulse := 0.5 + 0.5 * sin(_time * 3.0)
		Stamp.draw_disc(self, center, radius * (1.16 + 0.1 * pulse), Color(Palette.GOLD, 0.2 + 0.14 * pulse))
		Stamp.draw_disc(self, center, radius, Palette.GOLD)
		Stamp.draw_disc(self, center, radius - 3.0, Palette.CARD)
		LockIcon.draw_lock(self, center, radius * 0.95, false)
	else:
		Stamp.draw_disc(self, center, radius * 0.8, Palette.TILE)
		Stamp.draw_disc(self, center, radius * 0.8 - 3.0, Palette.CELL)
