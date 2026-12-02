class_name HomeScreen
extends Control
## The lobby, kept simple: rank and stars at the top (the rank opens
## Achievements; Settings, with the themes, is the gear), the hero on a
## living backdrop (slow light rays, drifting gold dust), a big Play button
## with a shine, and the Daily and Weekly cards. Elements
## arrive in a short cascade. There is no level select; play only moves
## forward. Reduce motion makes it all still.

signal play_requested
signal settings_requested
signal daily_requested
signal profile_requested
signal weekly_requested

## The hero art "breathes" very slowly: a calm sign of life, not a distraction.
const BREATH_SECONDS := 3.2
const BREATH_SCALE := 1.025
const CASCADE_STEP := 0.07
const CASCADE_SECONDS := 0.45
const TITLE_GLINT_EVERY := 7.0

@onready var _title: MetalLabel = %Title
@onready var _play_button: Button = %PlayButton
@onready var _level_label: Label = %LevelLabel
@onready var _logo: TextureRect = %Logo
@onready var _backdrop: HomeBackdrop = %Backdrop
@onready var _shine: ShineSweep = %Shine

var _breath: Tween
var _glint_timer: Timer
var _reduced_motion: bool = false
var _points_text: String = "0 POINTS"
var _achievements_text: String = ""
## The rank (shown on Profile; Home keeps just name, points and stars).
var _rank_name: String = ""


func _ready() -> void:
	_play_button.pressed.connect(play_requested.emit)
	%SettingsButton.pressed.connect(settings_requested.emit)
	%DailyButton.pressed.connect(daily_requested.emit)
	%WeeklyButton.pressed.connect(weekly_requested.emit)
	%RankButton.pressed.connect(profile_requested.emit)
	_logo.resized.connect(_on_logo_moved)
	_logo.item_rect_changed.connect(_on_logo_moved)
	_glint_timer = Timer.new()
	_glint_timer.wait_time = TITLE_GLINT_EVERY
	_glint_timer.timeout.connect(func() -> void: _title.play_glint(0.8))
	add_child(_glint_timer)
	_dress_mode_cards()
	set_reduced_motion(false)


## Reduce motion: no backdrop drift, breathing, shine or cascade.
func set_reduced_motion(reduced: bool) -> void:
	_reduced_motion = reduced
	_medallion.animate = not reduced
	for shine: ShineSweep in _mode_shines:
		if reduced:
			shine.stop()
		elif not shine.is_running():
			shine.start.call_deferred()
	if _breath != null and _breath.is_valid():
		_breath.kill()
	_logo.scale = Vector2.ONE
	_logo.modulate = Color.WHITE
	_backdrop.animated = not reduced
	if reduced:
		_shine.stop()
		_glint_timer.stop()
		for node: CanvasItem in _cascade_nodes():
			node.modulate.a = 1.0
		return
	_breath = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_breath.tween_property(_logo, "scale", Vector2.ONE * BREATH_SCALE, BREATH_SECONDS)
	_breath.parallel().tween_property(_logo, "modulate", Color(1.06, 1.04, 1.0), BREATH_SECONDS)
	_breath.tween_property(_logo, "scale", Vector2.ONE, BREATH_SECONDS)
	_breath.parallel().tween_property(_logo, "modulate", Color.WHITE, BREATH_SECONDS)
	_glint_timer.start()
	_play_cascade()
	# The shine needs the button's final size.
	_shine.start.call_deferred()


func is_breathing() -> bool:
	return _breath != null and _breath.is_valid()


func is_shining() -> bool:
	return _shine.is_running()


## [param upcoming] is e.g. "VAULT IN 8" or "VAULT CHALLENGE" (optional).
func set_next_level(level_number: int, upcoming: String = "") -> void:
	_level_label.text = "LEVEL %d" % level_number
	if not upcoming.is_empty():
		_level_label.text += "  ·  " + upcoming


## Rank title, progress to the next one, and points.
func set_points(points: int) -> void:
	var rank := Rank.for_points(points)
	_rank_name = String(rank["name"]).to_upper()
	_points_text = "%d %s" % [points, "POINT" if points == 1 else "POINTS"]
	_refresh_rank_line()
	if rank["next_points"] >= 0:
		%RankButton.tooltip_text = "%d points to %s" % [int(rank["next_points"]) - points, rank["next_name"]]


## The player card's name.
func set_profile(player_name: String) -> void:
	%PlayerName.text = player_name


## The premium animated frame around the badge (FrameCatalog id).
func set_frame(frame_id: String) -> void:
	var emblem := %RankButton.find_child("Emblem", true, false) as Control
	var frame := emblem.get_node_or_null("Frame") as AnimatedFrame
	if frame == null:
		frame = AnimatedFrame.new()
		frame.name = "Frame"
		emblem.add_child(frame)
	frame.frame_id = frame_id
	frame.visible = frame_id != FrameCatalog.NONE
	# A framed badge gets a wider slot, so the frame clears the name.
	emblem.custom_minimum_size = Vector2(136 if frame.visible else 84, 84)
	# Slightly snug, so the frame stays inside the top bar.
	frame.fit_around(emblem, 0.92)


func get_frame() -> AnimatedFrame:
	return %RankButton.find_child("Frame", true, false) as AnimatedFrame


# --- Daily and Weekly cards ------------------------------------------------

## The Daily icon's gold medallion (with the "new puzzle" dot).
var _medallion := ModeMedallion.new()
var _mode_shines: Array[ShineSweep] = []


## A simple premium look for the Daily and Weekly cards: a faint warm card,
## the Daily icon set in a gold-rimmed medallion like the Weekly ring, a gold
## chevron, and a soft band of light sweeping across now and then.
func _dress_mode_cards() -> void:
	for button: Button in [%DailyButton as Button, %WeeklyButton as Button]:
		var card := StyleBoxFlat.new()
		card.bg_color = Color(Palette.GOLD, 0.07)
		card.set_corner_radius_all(26)
		card.anti_aliasing = true
		var pressed := card.duplicate() as StyleBoxFlat
		pressed.bg_color = Color(Palette.GOLD, 0.14)
		for state: String in ["normal", "hover"]:
			button.add_theme_stylebox_override(state, card)
		button.add_theme_stylebox_override("pressed", pressed)
		button.clip_contents = true
		button.custom_minimum_size.y = 88
		var chevron := Label.new()
		chevron.name = "Chevron"
		chevron.text = "›"
		chevron.add_theme_font_override("font", GameTheme.font(700))
		chevron.add_theme_font_size_override("font_size", 40)
		chevron.add_theme_color_override("font_color", Color(Palette.GOLD, 0.8))
		chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chevron.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		chevron.offset_left = -30
		chevron.offset_right = -12
		chevron.offset_top = -30
		chevron.offset_bottom = 24
		button.add_child(chevron)
		var shine := ShineSweep.new()
		shine.modulate.a = 0.45
		button.add_child(shine)
		_mode_shines.append(shine)
	# Daily takes Weekly's shape: the medallion on the left, the title and
	# status stacked beside it.
	var icon := %DailyButton.find_child("Icon", true, false) as TextureRect
	var head := icon.get_parent() as HBoxContainer
	var kind := head.find_child("Kind", false, false) as Label
	var card_box := head.get_parent() as BoxContainer
	head.add_theme_constant_override("separation", 14)
	head.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_medallion.custom_minimum_size = Vector2(56, 56)
	_medallion.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_medallion)
	head.move_child(_medallion, 0)
	icon.reparent(_medallion)
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 2)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(text)
	kind.reparent(text)
	(%DailyStatus as Label).reparent(text)
	card_box.alignment = BoxContainer.ALIGNMENT_CENTER
	icon.custom_minimum_size = Vector2.ZERO
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 14
	icon.offset_top = 14
	icon.offset_right = -14
	icon.offset_bottom = -14


func get_daily_medallion() -> ModeMedallion:
	return _medallion


func get_mode_shines() -> Array[ShineSweep]:
	return _mode_shines


func get_player_name_text() -> String:
	return %PlayerName.text


func set_stars(stars: int) -> void:
	%StarsLabel.text = str(stars)


## [param status] e.g. "New puzzle", "Solved", "5-day streak".
func set_daily_status(status: String) -> void:
	%DailyStatus.text = status
	_medallion.has_news = status == "New puzzle"


func set_weekly_progress(solved: int, total: int) -> void:
	%Ring.segments = total
	%Ring.filled = solved
	%RingLabel.text = "%d/%d" % [solved, total]
	%WeeklyStatus.text = "Week complete" if solved >= total else "%d of %d solved" % [solved, total]


## Achievements unlocked, shown in the dock.
func set_rewards(tracker: AchievementTracker) -> void:
	_achievements_text = "%d/%d" % [tracker.unlocked_count(), AchievementTracker.DEFINITIONS.size()]
	_refresh_rank_line()


func get_points_text() -> String:
	return _points_text


## Home's player card: the name, and under it points and stars.
func _refresh_rank_line() -> void:
	%PointsLabel.text = _points_text


func get_rank_text() -> String:
	return _rank_name


func get_stats_line_text() -> String:
	return "%s ★ %s" % [%PointsLabel.text, %StarsLabel.text]


func get_stars_text() -> String:
	return %StarsLabel.text


func get_rewards_text() -> String:
	return _achievements_text


func get_daily_status() -> String:
	return %DailyStatus.text


func get_weekly_text() -> String:
	return %RingLabel.text


func get_daily_button() -> Button:
	return %DailyButton


func get_weekly_button() -> Button:
	return %WeeklyButton


## The rank opens Achievements (the only way in from Home).
func get_view_all_button() -> Button:
	return %RankButton


func get_play_button() -> Button:
	return _play_button


func get_level_text() -> String:
	return _level_label.text


## Android back on Home is not handled here, so Main exits the app.
func handle_back() -> bool:
	return false


func _cascade_nodes() -> Array[CanvasItem]:
	return [%TopBar, %Hero, _play_button, %ModeRow]


## Each block fades in a beat after the one above it.
func _play_cascade() -> void:
	var nodes := _cascade_nodes()
	for index: int in nodes.size():
		var node := nodes[index]
		node.modulate.a = 0.0
		create_tween().tween_property(node, "modulate:a", 1.0, CASCADE_SECONDS) \
			.set_delay(0.05 + index * CASCADE_STEP).set_trans(Tween.TRANS_SINE)


func _on_logo_moved() -> void:
	_logo.pivot_offset = _logo.size * 0.5
	_backdrop.focus = _logo.get_global_rect().get_center() - _backdrop.get_global_rect().position
