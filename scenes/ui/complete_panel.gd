class_name CompletePanel
extends Control
## Level cleared: the padlock seal breaks open, stars land, the title, a
## REWARD card (chains broken | +points), the next-vault countdown between
## two gold rules, then a square gold NEXT LEVEL button and a square Home.

signal next_requested
signal home_requested
## Replay the level just finished, to earn the stars still missing.
signal retry_requested
## A star just landed (0, 1, 2): the screen plays a rising chime.
signal star_landed(index: int)

const OPEN_SECONDS := 0.25
const STAR_FULL := preload("res://assets/icons/star_full.svg")
const STAR_EMPTY := preload("res://assets/icons/star_empty.svg")
## Stars start once the lock has opened and the chain is falling.
const STAR_FIRST_DELAY := 0.75
const STAR_STEP := 0.22

@onready var _padlock: UnlockSeal = %Padlock
@onready var _title: MetalLabel = %Title
@onready var _caption: Label = %Caption
@onready var _chains_chip: Control = %ChainsChip
@onready var _chains_label: Label = %ChainsLabel
@onready var _reward_box: Control = %RewardBox
@onready var _points_chip: Control = %PointsCell
@onready var _points_label: Label = %PointsLabel
@onready var _divider: Control = %Divider
@onready var _seal_chip: Control = %SealChip
@onready var _seal_label: Label = %SealLabel
@onready var _next_label: Label = %NextLabel
@onready var _next_level_label: Label = %NextLevelLabel
@onready var _next_button: Button = %NextButton
@onready var _stars_row: HBoxContainer = %Stars
@onready var _upcoming: Label = %Upcoming
@onready var _upcoming_row: Control = %UpcomingRow

var _stars: int = 0
var _stars_tween: Tween
## Premium touches: rays and confetti behind, a points pill, a shining,
## gently pulsing Next button.
const BURST_AT := 0.42
const PULSE_SCALE := 1.03
var _fx := CelebrationFx.new()
var _shine := ShineSweep.new()
var _fx_tween: Tween
var _pulse_tween: Tween
var _points: int = 0


func _ready() -> void:
	hide()
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fx)
	move_child(_fx, 1)
	_style_reward_card()
	_style_buttons()
	_next_button.clip_contents = true
	_next_button.add_child(_shine)
	_next_button.pressed.connect(next_requested.emit)
	%HomeButton.pressed.connect(home_requested.emit)
	%RetryButton.pressed.connect(retry_requested.emit)


## [param was_challenge] / [param master_released] add the Vault seal and
## the "Master clear" title. [param stars] (1-3) fill in one by one;
## [param upcoming] is the countdown line, e.g. "NEXT VAULT IN 8".
func open(level_number: int, chains_broken: int, wrong_taps: int, was_challenge: bool = false, master_released: bool = false, stars: int = 0, upcoming: String = "", points: int = 0) -> void:
	_points = points
	_stars = clampi(stars, 0, ProgressStore.MAX_STARS)
	_stars_row.visible = _stars > 0
	%RetryButton.visible = _stars > 0 and _stars < ProgressStore.MAX_STARS
	_upcoming.text = upcoming
	_upcoming_row.visible = not upcoming.is_empty()
	_title.text = "MASTER CLEAR" if master_released else "LEVEL %d CLEARED" % level_number
	# Only a master clear says more; a plain clear lets the reward speak.
	_caption.visible = master_released
	_caption.text = "Level %d · the master arrow set every arrow free." % level_number
	_seal_chip.visible = was_challenge or master_released
	_seal_label.text = "MASTER SEAL" if master_released else "VAULT SEAL"
	_set_chains(chains_broken)
	_next_label.text = "NEXT LEVEL"
	_next_level_label.text = "LEVEL %d" % (level_number + 1)
	_play_entrance()


## A Daily or Weekly puzzle solved: its result, then back to its screen.
func open_challenge(mode: ChallengeMode, chains_broken: int, wrong_taps: int) -> void:
	_points = 0
	_stars = 0
	_stars_row.visible = false
	%RetryButton.visible = false
	_upcoming_row.visible = false
	_title.text = mode.result_title()
	_caption.visible = true
	_caption.text = mode.result_caption(wrong_taps)
	_set_chains(chains_broken)
	var seal := mode.seal_text()
	_seal_chip.visible = not seal.is_empty()
	_seal_label.text = seal
	_next_label.text = "DONE"
	_next_level_label.text = mode.done_label()
	_play_entrance()


func _play_entrance() -> void:
	show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, OPEN_SECONDS)
	_padlock.play()
	_title.play_glint(0.7, 0.25)
	_play_stars()
	_play_celebration()


## Rays fade in behind the padlock; confetti bursts as the lock breaks; the
## points count up; the Next button starts to shine and pulse.
func _play_celebration() -> void:
	_kill_celebration()
	_fx.clear()
	_points_chip.visible = _points > 0
	_points_label.text = "+0\nPOINTS"
	_points_chip.modulate.a = 0.0
	_refresh_reward_card()
	_fx_tween = create_tween().set_parallel()
	_fx_tween.tween_callback(func() -> void:
		_fx.focus = _padlock.get_global_rect().get_center() - _fx.get_global_rect().position)
	_fx_tween.tween_property(_fx, "rays", 1.0, 0.6).set_delay(0.1)
	_fx_tween.tween_callback(func() -> void:
		_fx.burst(_padlock.get_global_rect().get_center() - _fx.get_global_rect().position)).set_delay(BURST_AT)
	if _points > 0:
		_points_chip.pivot_offset = _points_chip.size * 0.5
		_fx_tween.tween_property(_points_chip, "modulate:a", 1.0, 0.25).set_delay(STAR_FIRST_DELAY + STAR_STEP * 3.0 - 0.1)
		_fx_tween.tween_method(func(value: int) -> void: _points_label.text = "+%d\nPOINTS" % value, 0, _points, 0.6).set_delay(STAR_FIRST_DELAY + STAR_STEP * 3.0)
		_fx_tween.tween_property(_points_chip, "scale", Vector2.ONE * 1.12, 0.12).set_delay(STAR_FIRST_DELAY + STAR_STEP * 3.0 + 0.6)
		_fx_tween.tween_property(_points_chip, "scale", Vector2.ONE, 0.2).set_delay(STAR_FIRST_DELAY + STAR_STEP * 3.0 + 0.72)
	# The first sweep right as the screen appears.
	_shine.start(0.3)
	_next_button.pivot_offset = _next_button.size * 0.5
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_interval(1.6)
	_pulse_tween.tween_property(_next_button, "scale", Vector2.ONE * PULSE_SCALE, 0.5).set_trans(Tween.TRANS_SINE)
	_pulse_tween.tween_property(_next_button, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)


func _kill_celebration() -> void:
	for tween: Tween in [_fx_tween, _pulse_tween]:
		if tween != null and tween.is_valid():
			tween.kill()
	_next_button.scale = Vector2.ONE
	_shine.stop()


func get_points_text() -> String:
	return _points_label.text.replace("\n", " ") if _points_chip.visible else ""


func get_chains_text() -> String:
	return _chains_label.text.replace("\n", " ") if _chains_chip.visible else ""


func is_reward_shown() -> bool:
	return _reward_box.visible


func _set_chains(chains_broken: int) -> void:
	_chains_chip.visible = chains_broken > 0
	_chains_label.text = "%d %s\nBROKEN" % [chains_broken, "CHAIN" if chains_broken == 1 else "CHAINS"]
	_refresh_reward_card()


## The REWARD card shows what there is: chains broken | points (the rule
## between them only when both are there); none at all hides the card.
func _refresh_reward_card() -> void:
	_divider.visible = _chains_chip.visible and _points_chip.visible
	_reward_box.visible = _chains_chip.visible or _points_chip.visible


## A cream card with a thin gold edge, and a gold REWARD tab with a gift
## sitting on its top edge.
func _style_reward_card() -> void:
	var card := StyleBoxFlat.new()
	card.bg_color = Palette.CARD
	card.border_color = Color(Palette.GOLD, 0.75)
	card.set_border_width_all(3)
	card.set_corner_radius_all(26)
	card.content_margin_left = 28
	card.content_margin_right = 28
	card.content_margin_top = 44
	card.content_margin_bottom = 26
	card.shadow_color = Color(Palette.GOLD_DARK, 0.18)
	card.shadow_size = 10
	card.shadow_offset = Vector2(0, 4)
	card.anti_aliasing = true
	(%RewardCard as PanelContainer).add_theme_stylebox_override("panel", card)
	var tab := StyleBoxFlat.new()
	tab.bg_color = Palette.GOLD
	tab.border_color = Palette.GOLD_DARK
	tab.border_width_bottom = 3
	tab.set_corner_radius_all(30)
	tab.content_margin_left = 34
	tab.content_margin_right = 38
	tab.content_margin_top = 8
	tab.content_margin_bottom = 8
	tab.anti_aliasing = true
	(%RewardTab as PanelContainer).add_theme_stylebox_override("panel", tab)


## NEXT LEVEL and Home in the shared button style (the Pause card's).
func _style_buttons() -> void:
	PopupStyle.style_primary(_next_button)
	var home := %HomeButton as Button
	PopupStyle.style_secondary(home)
	# The house icon sits beside the word, both centred (it takes the
	# text's colour: see _draw).
	(%HomeIcon as TextureRect).modulate = Palette.TEXT


## Switching light / dark redraws every node: the house icon follows the text.
func _draw() -> void:
	(%HomeIcon as TextureRect).modulate = Palette.TEXT


func get_fx() -> CelebrationFx:
	return _fx


## Empty stars appear first, then the earned ones pop in gold one by one.
func _play_stars() -> void:
	if _stars_tween != null and _stars_tween.is_valid():
		_stars_tween.kill()
	var star_nodes := _stars_row.get_children()
	for star: TextureRect in star_nodes:
		star.texture = STAR_EMPTY
		star.pivot_offset = star.custom_minimum_size * 0.5
		star.scale = Vector2.ONE
	if _stars == 0:
		return
	_stars_tween = create_tween()
	for i in _stars:
		var star := star_nodes[i] as TextureRect
		_stars_tween.tween_callback(func() -> void:
			star.texture = STAR_FULL
			star.scale = Vector2.ONE * 1.6
			_fx.sparkle(star.get_global_rect().get_center() - _fx.get_global_rect().position)
			star_landed.emit(i)).set_delay(STAR_FIRST_DELAY if i == 0 else STAR_STEP)
		_stars_tween.tween_property(star, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func close() -> void:
	if _stars_tween != null and _stars_tween.is_valid():
		_stars_tween.kill()
	_kill_celebration()
	_fx.clear()
	hide()


## Stars earned in the shown result (0 for a Daily).
func get_stars() -> int:
	return _stars if _stars_row.visible else 0


func get_retry_button() -> Button:
	return %RetryButton


func get_seal() -> UnlockSeal:
	return _padlock


func get_upcoming_text() -> String:
	return _upcoming.text if _upcoming_row.visible else ""


func get_next_button() -> Button:
	return _next_button


func get_title_text() -> String:
	return _title.text


func get_seal_text() -> String:
	return _seal_label.text if _seal_chip.visible else ""
