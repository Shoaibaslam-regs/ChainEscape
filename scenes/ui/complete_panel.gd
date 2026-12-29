class_name CompletePanel
extends Control
## Level Finish: a cut-corner card with a gold rim over the dimmed game (Figma
## "LEVEL FINISH · NEW CARD"), in the worn arrow theme's colours. Three stars
## stand on its top edge and land one by one; under them the level, the
## praise on a curved satin ribbon (CurvedRibbon), a line saying how far the
## next Vault is, the time, chains broken and points as icons with numbers,
## how close the next arrow theme is, the gold NEXT LEVEL button, and Home
## (with a replay beside it while a star is missing). A solved Daily shows on
## the same card, with the way to its Streak Treasure.
## The card is built afresh each time it opens.

signal next_requested
signal home_requested
## Replay the level just finished, to earn the stars still missing.
signal retry_requested
## A star just landed (0, 1, 2): the screen plays a rising chime.
signal star_landed(index: int)

const OPEN_SECONDS := 0.2
const POP_SECONDS := 0.4
const STAR_FIRST_DELAY := 0.35
const STAR_STEP := 0.24
## The confetti flies as the last star lands; the points and the theme
## bar fill right after.
const BURST_AT := STAR_FIRST_DELAY + STAR_STEP * 2.0
const FILL_AT := BURST_AT + 0.1
const FILL_SECONDS := 0.6
## Everything has settled.
const SETTLE_SECONDS := FILL_AT + FILL_SECONDS + 0.3
const PULSE_SCALE := 1.02

## The solid gold stars, left to right: the side ones lean out and show their
## inner sides. Still to earn they are grey, tinted by the card's look.
const STARS: Array[Texture2D] = [
	preload("res://assets/icons/finish_star_left.png"),
	preload("res://assets/icons/finish_star_middle.png"),
	preload("res://assets/icons/finish_star_right.png"),
]
const STARS_EMPTY: Array[Texture2D] = [
	preload("res://assets/icons/finish_star_left_empty.png"),
	preload("res://assets/icons/finish_star_middle_empty.png"),
	preload("res://assets/icons/finish_star_right_empty.png"),
]
const TIME_ICON := preload("res://assets/icons/clock.svg")
const CHAINS_ICON := preload("res://assets/icons/chain_link.svg")
## Points wear the trophy, as on the Profile.
const POINTS_ICON := preload("res://assets/icons/trophy_cup.svg")
const COIN_ICON := preload("res://assets/coins/coin.png")
const HOME_ICON := preload("res://assets/icons/home_solid.svg")
const RETRY_ICON := preload("res://assets/icons/restart.svg")
## Each star: its place over the card's top edge (x from the card's centre,
## y from the edge) and its picture's size (design px).
const STAR_SPOTS: Array[Dictionary] = [
	{"at": Vector2(-98.0, 2.0), "side": 112.0},
	{"at": Vector2(0.0, -13.0), "side": 160.0},
	{"at": Vector2(98.0, 2.0), "side": 112.0},
]
const STARS_ABOVE := 73.0
const CARD_WIDTH := 345.0
const INNER_WIDTH := 297.0
const GEM := Color("8456DD")
## The card on the plain light and dark screens (theme scenes bring their own).
const LIGHT := {
	"dim": Color(Color("F3ECDD"), 0.86), "card": [Color("FFFEFA"), Color("FFF3DC")], "line": Color(Color("D9B767"), 0.7),
	"level": Color("8A5E12"), "caption": Color("6F6047"), "value": Color("5B4E3A"), "text": Color("3A2A12"),
	"tray": Color(1, 1, 1, 0.85), "tray_edge": Color("E3C98F"), "track": Color("E9DDC3"), "star_empty": Color(1.08, 1.02, 0.91), "steel": Color.WHITE,
}
const DARK := {
	"dim": Color(0, 0, 0, 0.62), "card": [Color("222838"), Color("141923")], "line": Color(Color("7A6436"), 0.7),
	"level": Color("F0C768"), "caption": Color("AEB6C6"), "value": Color("C6CDDA"), "text": Color("EDF0F6"),
	"tray": Color(Color("0D111A"), 0.6), "tray_edge": Color("4A4436"), "track": Color("333A49"), "star_empty": Color("59627A"), "steel": Color(1.7, 1.7, 1.7),
}
const CONFETTI: Array[Color] = [Color("E8B04A"), Color("F28C4A"), Color("45C2B1"), Color("8B5CF6"), Color("E8695C")]

## The arrow theme worn (its scene colours the card).
var arrow_theme: Dictionary = {}
var reduced_motion: bool = false

@onready var _dim: ColorRect = %Dim
var _fx := CelebrationFx.new()
var _stage: Control
var _card: PanelContainer
var _column: VBoxContainer
var _look: Dictionary
var _star_nodes: Array[TextureRect] = []
var _stars: int = 0
var _level_text: String = ""
var _ribbon: CurvedRibbon
var _caption: Label
var _cells: Dictionary[String, Label] = {}
## The bar filling toward the next theme (or the Streak Treasure).
var _bar: GradientCard
var _bar_share := Vector2.ZERO
var _theme_shown: bool = false
var _points: int = 0
## Ticks while the coins count up.
const COIN_TICKS := 10
## Plays the coins' count-up, if set (GameScreen).
var feedback: Feedback
## Coins this clear earned (set before opening; 0 hides them).
var coins: int = 0
var _level_number: int = 0
var _next_button: Button
var _retry_button: Button
var _home_button: Button
var _shine: ShineSweep
var _tweens: Array[Tween] = []


func _ready() -> void:
	hide()
	_fx.confetti_colors = CONFETTI
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fx)
	resized.connect(_layout)
	_begin()
	_add_buttons("NEXT LEVEL", "", false)


## [param was_challenge]: a Vault's level; [param master_released]: a Master
## level. [param stars] (1-3) land one by one. [param upcoming]: what is
## ahead, e.g. "MASTER LEVEL NEXT" (said under NEXT LEVEL).
## [param total_points]: the player's points now (-1 hides the next theme).
## [param seconds]: how long the level took (-1 hides the time).
func open(level_number: int, chains_broken: int, wrong_taps: int, was_challenge: bool = false, master_released: bool = false, stars: int = 0, upcoming: String = "", points: int = 0, total_points: int = -1, seconds: float = -1.0) -> void:
	FramePacer.wake(6.0)
	_begin()
	_level_number = level_number
	_points = points
	_stars = clampi(stars, 0, ProgressStore.MAX_STARS)
	_add_stars()
	_add_heading("LEVEL %s" % SkinUnlockPanel._thousands(level_number),
		"MASTER CLEAR!" if master_released else praise_for(_stars),
		_level_caption(wrong_taps, was_challenge, master_released))
	_add_results(seconds, chains_broken)
	_add_next_theme(total_points)
	var next := "Level %s" % SkinUnlockPanel._thousands(level_number + 1)
	_add_buttons("NEXT LEVEL", next + " · Master level" if upcoming.begins_with("MASTER LEVEL NEXT") else next, _stars > 0 and _stars < ProgressStore.MAX_STARS)
	_play_entrance()


## A Daily puzzle solved: its result, then back to its screen.
func open_challenge(mode: ChallengeMode, chains_broken: int, wrong_taps: int, seconds: float = -1.0) -> void:
	FramePacer.wake(6.0)
	_begin()
	_add_heading(mode.result_title(), praise_for(ProgressStore.stars_for(wrong_taps)), mode.result_caption(wrong_taps))
	_add_results(seconds, chains_broken)
	var days := mode.treasure_progress()
	if days.y > 0:
		_add_goal(null, mode.seal_text() if not mode.seal_text().is_empty() else "Daily streak", "Treasure %d / %d days" % [days.x, days.y], Vector2(days.x - 1, days.x) / days.y, Color("E8B04A"), Color("F8D480"))
	_add_buttons("DONE", mode.done_label(), false)
	_play_entrance()


## After open(): how far the next Vault is. [param highest]: the highest level
## cleared; [param chest_won]: the Vault just reached for the first time (0 if
## none): its chest waits on the button.
func set_vault_progress(highest: int, chest_won: int = 0) -> void:
	if chest_won > 0:
		_caption.text = "Your Vault chest is ready"
		(_next_button.find_child("MainLabel", true, false) as Label).text = "OPEN THE CHEST"
		(_next_button.find_child("UnderLabel", true, false) as Label).text = "Then on to Level %s" % SkinUnlockPanel._thousands(_level_number + 1)
		return
	var left := VaultTrack.vault_level(VaultTrack.vaults_up_to(highest) + 1) - highest
	var vault := "Vault in the next level" if left <= 1 else "Vault in %d levels" % left
	_caption.text = vault if _caption.text.is_empty() else "%s  ·  %s" % [_caption.text, vault]


func close() -> void:
	_stop()
	hide()


## "PERFECT!" for three stars, "GREAT!" for two, else "WELL DONE!".
static func praise_for(stars: int) -> String:
	return "PERFECT!" if stars >= 3 else ("GREAT!" if stars == 2 else "WELL DONE!")


## 42 -> "0:42", 754 -> "12:34", 3723 -> "1:02:03".
static func format_time(seconds: float) -> String:
	var total := int(seconds)
	if total >= 3600:
		return "%d:%02d:%02d" % [total / 3600, total / 60 % 60, total % 60]
	return "%d:%02d" % [total / 60, total % 60]


# --- Building the card -------------------------------------------------------------

## A fresh, empty card in the current colours.
func _begin() -> void:
	_stop()
	if _stage != null:
		_stage.hide()
		_stage.queue_free()
	_look = _look_for(arrow_theme)
	_dim.color = _look["dim"]
	_star_nodes.clear()
	_cells.clear()
	_stars = 0
	_points = 0
	_bar = null
	_theme_shown = false
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_stage)
	_card = CardLook.cut_card(CutCard.new().setup(_look["card"], _look["line"], GEM), CARD_WIDTH, INNER_WIDTH, 22.0, 9.0)
	_stage.add_child(_card)
	_column = _card.find_child("Column", true, false) as VBoxContainer
	_card.minimum_size_changed.connect(_layout)


## The card's colours: its own on the plain screens, the scene's in a theme
## that has one.
static func _look_for(theme: Dictionary) -> Dictionary:
	var look := CardLook.of(theme).duplicate()
	if ThemeScreen.of(theme).is_empty():
		look.merge(LIGHT if Palette.is_light else DARK, true)
	else:
		look.merge({"line": look["edge"], "level": look["heading"], "tray": look["inner"][0], "tray_edge": look["inner_edge"]}, true)
	return look


func _add_stars() -> void:
	if _stars == 0:
		return
	# Room for the stars' lower halves.
	CardLook.add_row(_column, Control.new(), 44.0)
	for index: int in STAR_SPOTS.size():
		var spot := STAR_SPOTS[index]
		var star := CardLook.image(STARS_EMPTY[index], spot["side"])
		star.modulate = _look["star_empty"]
		star.size = star.custom_minimum_size
		star.pivot_offset = star.size * 0.5
		_stage.add_child(star)
		_star_nodes.append(star)


func _add_heading(level: String, praise: String, caption: String) -> void:
	_level_text = level
	var name_line := CardLook.line(level, 14, 700, _look["level"])
	name_line.add_theme_font_override("font", CardLook.font(700, roundi(CardLook.px(14)), roundi(CardLook.px(1.7))))
	name_line.custom_minimum_size.y = CardLook.px(20.0)
	CardLook.add_row(_column, name_line, 0.0)
	_ribbon = CurvedRibbon.new()
	_ribbon.text = praise
	CardLook.add_row(_column, _ribbon, 0.0)
	_caption = CardLook.line(caption, 13, 600, _look["caption"])
	_caption.custom_minimum_size.y = CardLook.px(20.0)
	CardLook.add_row(_column, _caption, 0.0)


func _level_caption(wrong_taps: int, was_challenge: bool, master_released: bool) -> String:
	if master_released:
		return "You freed the Master arrow"
	if was_challenge:
		return "Vault level cleared"
	if _stars == 2:
		return "One more star"
	if _stars == 1:
		return "Two more stars"
	return "No wrong taps" if wrong_taps == 0 else ""


## Time | chains broken | points: only what there is, a rule between them.
func _add_results(seconds: float, chains_broken: int) -> void:
	var items: Array[Array] = []
	if seconds >= 0.0:
		items.append(["time", TIME_ICON, format_time(seconds)])
	if chains_broken > 0:
		items.append(["chains", CHAINS_ICON, SkinUnlockPanel._thousands(chains_broken)])
	if _points > 0:
		items.append(["points", POINTS_ICON, "+%d" % _points])
	if coins > 0:
		items.append(["coins", COIN_ICON, "+%d" % coins])
	if items.is_empty():
		return
	var results := CardLook.box([_look["tray"]], _look["tray_edge"], 16.0, Vector4(8, 11, 8, 11))
	results.name = "Results"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	results.get_node("Body").add_child(row)
	for item: Array in items:
		if row.get_child_count() > 0:
			var divider := ColorRect.new()
			divider.color = _look["tray_edge"]
			divider.custom_minimum_size = Vector2(CardLook.px(1.0), CardLook.px(22.0))
			divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(divider)
		var cell := HBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_theme_constant_override("separation", roundi(CardLook.px(6.0)))
		var icon := CardLook.image(item[1], 22.0)
		if item[0] == "chains":
			icon.modulate = _look["steel"]
		cell.add_child(icon)
		var value := CardLook.text(item[2], 16, 700, _look["value"])
		cell.add_child(value)
		row.add_child(cell)
		_cells[item[0]] = value
	CardLook.add_row(_column, results, 16.0)


## The arrow theme the player is working toward. One reached by this very
## clear still shows, full; none once every theme is open.
func _add_next_theme(total_points: int) -> void:
	var next := ArrowTheme.next_locked(total_points - _points) if total_points >= 0 else {}
	if next.is_empty():
		return
	var goal := int(next["points"])
	var colors := ArrowTheme.colors_of(next)
	_add_goal(load(next["icon"]), "Next: %s theme" % next["name"], "%s / %s" % [SkinUnlockPanel._thousands(total_points), SkinUnlockPanel._thousands(goal)], Vector2(total_points - _points, total_points) / goal, colors[1], colors[1].lerp(colors[0], 0.5))
	_theme_shown = true


## A tray with something to reach: its picture, name and numbers over a bar
## that fills from [param share].x to .y.
func _add_goal(picture: Texture2D, words: String, numbers: String, share: Vector2, from: Color, to: Color) -> void:
	var box := CardLook.box([_look["tray"]], _look["tray_edge"], 16.0, Vector4(8 if picture != null else 16, 5, 16, 5))
	box.name = "Goal"
	box.custom_minimum_size.y = CardLook.px(50.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(CardLook.px(5.0)))
	box.get_node("Body").add_child(row)
	if picture != null:
		row.add_child(CardLook.image(picture, 38.0))
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", roundi(CardLook.px(6.0)))
	row.add_child(column)
	var line := HBoxContainer.new()
	column.add_child(line)
	var name_label := CardLook.text(words, 13, 600, _look["text"])
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(name_label)
	line.add_child(CardLook.text(numbers, 12, 600, _look["caption"]))
	_bar = CardLook.bar(_look)
	_bar.custom_minimum_size.y = CardLook.px(8.0)
	var level := _bar.get_node("Fill") as GradientCard
	level.vertical = false
	level.setup(from, to, Color.TRANSPARENT, level.radius, 0.0)
	_bar_share = share
	CardLook.set_bar(_bar, share.y)
	column.add_child(_bar)
	CardLook.add_row(_column, box, 8.0)


func _add_buttons(next: String, under: String, with_retry: bool) -> void:
	_next_button = CardLook.gold_button(next, under, true)
	_next_button.pressed.connect(next_requested.emit)
	_shine = CardLook.add_shine(_next_button)
	CardLook.add_row(_column, _next_button, 14.0)
	# Home and the replay: plain words with an icon, a rule between them.
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", roundi(CardLook.px(8.0)))
	_home_button = _link("Home", HOME_ICON, _look["text"], _look["text"])
	_home_button.pressed.connect(home_requested.emit)
	row.add_child(_home_button)
	var rule := ColorRect.new()
	rule.color = _look["tray_edge"]
	rule.custom_minimum_size = Vector2(CardLook.px(1.0), CardLook.px(18.0))
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(rule)
	_retry_button = _link("Replay for 3 stars", RETRY_ICON, Color.WHITE, _look["level"])
	_retry_button.visibility_changed.connect(func() -> void: rule.visible = _retry_button.visible)
	_retry_button.visible = with_retry
	rule.visible = with_retry
	_retry_button.pressed.connect(retry_requested.emit)
	row.add_child(_retry_button)
	CardLook.add_row(_column, row, 4.0)


## A button with no box: an icon and a word, with room round them to tap.
func _link(words: String, icon: Texture2D, icon_color: Color, color: Color) -> Button:
	var look := _look.duplicate()
	look.merge({"soft": Color.TRANSPARENT, "soft_edge": Color.TRANSPARENT, "text": color}, true)
	var button := CardLook.soft_button(words, icon, icon_color, look)
	# As wide as its words (known once it is on screen), and tall to tap.
	var row := button.get_child(1) as Control
	var fit := func() -> void: button.custom_minimum_size = Vector2(row.get_combined_minimum_size().x + CardLook.px(20.0), CardLook.px(40.0))
	row.minimum_size_changed.connect(fit)
	button.ready.connect(fit)
	return button


## The card in the middle of the screen with the stars on its top edge.
func _layout() -> void:
	if _card == null or size.x <= 0.0:
		return
	CardLook.place(_card, size, STARS_ABOVE if not _star_nodes.is_empty() else 0.0)
	var top := _card.position + Vector2(_card.size.x * 0.5 * _card.scale.x, 0.0)
	for index: int in _star_nodes.size():
		var star := _star_nodes[index]
		star.position = top + STAR_SPOTS[index]["at"] * CardLook.K * _card.scale.x - star.size * 0.5
		star.set_meta("fit", _card.scale.x)
		star.scale = Vector2.ONE * _card.scale.x
	_stage.pivot_offset = size * 0.5


# --- Motion ------------------------------------------------------------------------

## The card pops in, the stars land one by one, confetti flies once, and the
## points and the bar fill. Reduced motion: all in place.
func _play_entrance() -> void:
	show()
	_layout()
	if reduced_motion:
		modulate.a = 1.0
		for index: int in _stars:
			_set_star(index)
		if _stars > 0:
			star_landed.emit(_stars - 1)
		return
	modulate.a = 0.0
	_stage.scale = Vector2.ONE * 0.88
	var tween := _new_tween().set_parallel()
	tween.tween_property(self, "modulate:a", 1.0, OPEN_SECONDS)
	tween.tween_property(_stage, "scale", Vector2.ONE, POP_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for index: int in _stars:
		var at := STAR_FIRST_DELAY + STAR_STEP * index
		tween.tween_callback(_land_star.bind(index)).set_delay(at)
	tween.tween_callback(_burst).set_delay(BURST_AT)
	if _points > 0:
		var points := _cells["points"]
		points.text = "+0"
		tween.tween_method(func(value: int) -> void: points.text = "+%d" % value, 0, _points, FILL_SECONDS).set_delay(FILL_AT)
	if coins > 0:
		var coin_cell := _cells["coins"]
		coin_cell.text = "+0"
		var ticked := [0]
		tween.tween_method(func(value: int) -> void:
			coin_cell.text = "+%d" % value
			# A tiny tick as it counts (about ten in all), a clink at the end.
			var step := mini(value * COIN_TICKS / maxi(coins, 1), COIN_TICKS)
			if feedback != null and step > ticked[0]:
				ticked[0] = step
				if value >= coins:
					feedback.play(Feedback.Sound.COIN_LAND, 1.5)
				else:
					feedback.play(Feedback.Sound.COIN_TICK, Feedback.rise(step, COIN_TICKS)), 0, coins, FILL_SECONDS).set_delay(FILL_AT)
	if _bar != null:
		CardLook.set_bar(_bar, _bar_share.x)
		tween.tween_method(_fill_bar, _bar_share.x, _bar_share.y, FILL_SECONDS).set_delay(FILL_AT)
	_shine.start(FILL_AT + FILL_SECONDS)
	_next_button.pivot_offset = _next_button.custom_minimum_size * Vector2(0, 0.5) + Vector2(CardLook.px(INNER_WIDTH) * 0.5, 0)
	var pulse := _new_tween().set_loops()
	pulse.tween_interval(2.2)
	pulse.tween_property(_next_button, "scale", Vector2.ONE * PULSE_SCALE, 0.5).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_next_button, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)


func _fill_bar(share: float) -> void:
	CardLook.set_bar(_bar, share)


func _set_star(index: int) -> void:
	_star_nodes[index].texture = STARS[index]
	_star_nodes[index].modulate = Color.WHITE


func _land_star(index: int) -> void:
	_set_star(index)
	var star := _star_nodes[index]
	var fit: float = star.get_meta("fit", 1.0)
	star.scale = Vector2.ONE * fit * 1.6
	_new_tween().tween_property(star, "scale", Vector2.ONE * fit, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	star_landed.emit(index)


func _burst() -> void:
	_fx.burst(_card.position + Vector2(_card.size.x * 0.5 * _card.scale.x, 0.0), 70, 1500.0)


func _new_tween() -> Tween:
	var tween := create_tween()
	_tweens.append(tween)
	return tween


func _stop() -> void:
	for tween: Tween in _tweens:
		if tween.is_valid():
			tween.kill()
	_tweens.clear()
	_fx.clear()
	if _shine != null and is_instance_valid(_shine):
		_shine.stop()


# --- What it shows (also for tests) --------------------------------------------------

## The word of praise: PERFECT!, MASTER CLEAR!...
func get_title_text() -> String:
	return _ribbon.text


## "LEVEL 56", or a Daily's "DAILY SOLVED".
func get_level_text() -> String:
	return _level_text


func get_caption_text() -> String:
	return _caption.text


## "0:48", or "" when no time is shown.
func get_time_text() -> String:
	return _cell_text("time")


## "+5", or "" when the clear earned none.
func get_coins_text() -> String:
	return _cell_text("coins")


func get_points_text() -> String:
	return _cell_text("points")


func _cell_text(cell: String) -> String:
	return _cells[cell].text if _cells.has(cell) else ""


func is_theme_shown() -> bool:
	return _theme_shown


## Stars earned in the shown result (0 for a Daily).
func get_stars() -> int:
	return _stars


## Stars that have landed so far.
func get_landed_stars() -> int:
	return _star_nodes.filter(func(star: TextureRect) -> bool: return star.texture in STARS).size()


## The share of the goal bar filled by this result (0..1).
func get_goal_share() -> float:
	return _bar_share.y if _bar != null else 0.0


func get_card() -> Control:
	return _card


func get_fx() -> CelebrationFx:
	return _fx


func get_next_button() -> Button:
	return _next_button


func get_home_button() -> Button:
	return _home_button


func get_retry_button() -> Button:
	return _retry_button
