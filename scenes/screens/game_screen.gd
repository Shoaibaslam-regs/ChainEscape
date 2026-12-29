class_name GameScreen
extends Control
## Gameplay: one level of the endless sequence, its counters, and the
## Pause / Level complete / Achievement overlays. Owns the play-state
## machine so overlapping actions (e.g. pausing during the completion) can't
## conflict.

signal home_requested
## Out of moves → Shop (Main opens it over this screen; the level waits).
signal shop_requested
signal settings_requested
## The player chose USE IT on a newly earned arrow skin.
signal arrow_theme_chosen(theme_id: String)
## A Daily puzzle was solved and the player is done with it.
signal challenge_finished
## The Vault countdown on Level finish was tapped (Main opens the Vault).
signal vault_requested

enum State { INTRO, PLAYING, PAUSED, OUT_OF_MOVES, COMPLETE, ACHIEVEMENT, ERROR, EXPLODED }

const KEY_FULL := preload("res://assets/icons/key_full.svg")
const KEY_SPENT := preload("res://assets/icons/key_spent.svg")
const STAT_ARROW := preload("res://assets/icons/stat_arrow.svg")
const STAT_LOCK := preload("res://assets/icons/stat_lock.svg")
const PAUSE_ICONS: Array[Texture2D] = [preload("res://assets/icons/pause.svg"), preload("res://assets/icons/pause_white.svg")]
const RESTART_ICONS: Array[Texture2D] = [preload("res://assets/icons/restart.svg"), preload("res://assets/icons/restart_white.svg")]
## The counters' grey on the plain screen (the scene file's dark colour).
const COUNTER_COLOR := Color("C9D0DC")
## The whole screen's theme look (ThemeScreen.of), {} for the plain screen.
var _look: Dictionary = {}
var _theme_scene := ThemeScene.new()

## Lets the last arrow finish leaving before the completion panel appears.
const COMPLETE_DELAY_SECONDS := 0.45
const BLOCKED_VIBRATION_MS := 25
const COMPLETE_VIBRATION_MS := 45

@onready var _board_view: BoardView = %BoardView
@onready var _overline: Label = %Overline
@onready var _level_title: Label = %LevelTitle
@onready var _arrows_label: Label = %ArrowsLabel
@onready var _locks_group: Control = %LocksGroup
@onready var _locks_divider: Control = %LocksDivider
@onready var _moves_divider: Control = %MovesDivider
@onready var _locks_label: Label = %LocksLabel
@onready var _message: Label = %Message
@onready var _pause_button: Button = %PauseButton
@onready var _restart_button: Button = %RestartButton
@onready var _hint_button: Button = %HintButton
@onready var _hint_count: Label = %HintCount
var _hints: HintStore
var _shop: ShopStore
var _hint_glow := HintGlow.new()
## The arrow of the hint being shown, until it is released (-1: none). One
## hint at a time: the button rests meanwhile, so no hint is wasted.
var _hinted_id: int = -1
const HINT_RESTING := Color(1, 1, 1, 0.45)
var _hint_offer := HintOfferPanel.new()
## A soft red wash over the whole screen when a wrong move is counted.
var _wrong_flash := ColorRect.new()
var _wrong_flash_tween: Tween
const WRONG_FLASH_PEAK := 0.18
const WRONG_FLASH_SECONDS := 0.35
## A lost key pops, shakes and drops away.
const KEY_DROP_SECONDS := 0.6
## Out of moves: the board dims and a sad face shows this long before the
## Out of moves card (watch an ad for +1 move, or restart) rises.
const BOARD_DIMMED := Color(0.4, 0.4, 0.45)
## A bomb went off: how long the blast plays before the card rises, and
## the screen shake.
const BLAST_CARD_DELAY := 1.15
const SHAKE_SECONDS := 0.45
const SHAKE_PIXELS := 18.0
const BLAST_VIBRATION_MS := 140
## Burning arrows: a short buzz as an arrow catches, a stronger one at the
## critical warning; the HUD's fire counter (burning / limit) pulses red
## while the board is at its limit.
const CATCH_VIBRATION_MS := 18
const CRITICAL_VIBRATION_MS := 90
const FIRE_CRITICAL_COLOR := Color("FF5A3C")
var _fire_group := HBoxContainer.new()
var _fire_divider := ColorRect.new()
var _fire_label := Label.new()
var _fire_pulse: Tween
const TICK_VIBRATION_MS := 12
var _broken_key := BrokenKeyFx.new()
var _out_tween: Tween
@onready var _pause_panel: PausePanel = %PausePanel
@onready var _complete_panel: CompletePanel = %CompletePanel

## Delay before the hand appears (after the fly-in, or after a move).
const HAND_DELAY_SECONDS := 0.7
var _hand := TutorialHand.new()
var _guided_left: int = 0
## Bumped when the hand is rescheduled, so stale timers do nothing.
var _hand_request: int = 0
@onready var _achievement_panel: AchievementPanel = %AchievementPanel
@onready var _praise_popup: PraisePopup = %PraisePopup
@onready var _twist_popup: TwistPopup = %TwistPopup
@onready var _out_of_moves_panel: OutOfMovesPanel = %OutOfMovesPanel
@onready var _pips: HBoxContainer = %Pips

var _levels: LevelSequence
var _progress: ProgressStore
var _achievements: AchievementTracker
var _feedback: Feedback
var _ads: RewardedAds
var _reduced_motion: bool = false
var _move_budget := WrongMoveBudget.new()

var _level_number: int = 0
var _state: State = State.PLAYING
var _wrong_taps: int = 0
var _chains_broken: int = 0
## This level's How to play tip (the first levels), shown in a pop-up.
var _tip: String = ""
## Seconds spent actually playing this level: not during the intro, a
## pop-up, the pause card or Out of moves (shown on Level complete).
var _play_seconds: float = 0.0
## The longest step one frame may add (e.g. the first frame back after the
## phone slept).
const MAX_FRAME_SECONDS := 0.5
var _pending_unlocks: Array[Dictionary] = []
var _release_streak := ReleaseStreak.new()
var _current_level: LevelData
var _master_released: bool = false
## Set while playing the Daily puzzle (null for numbered levels).
var _challenge: ChallengeMode
## "New arrow skin" pop-up, shown after Level complete when points earn one.
var _skin_panel := SkinUnlockPanel.new()
## Arrow themes the last clear earned, still to show.
var _pending_skins: Array[Dictionary] = []
## TEMPORARY (the Test screen): a sandbox level. Nothing is saved: no
## progress, stars, points, achievements, chests or hints used, and every
## twist on the level is explained as if new (and stays unseen).
var test_mode: bool = false
## The Vault chest to open after Level finish (its number), or 0.
var _pending_chest: int = 0
var _vault_chest := VaultChestPanel.new()
## A Vault's first clear: its own finish card, in place of Level Finish.
var _vault_cleared := VaultClearedPanel.new()
## What to do once all pending achievements have been shown.
var _after_achievements: Callable


func _ready() -> void:
	_theme_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_theme_scene)
	move_child(_theme_scene, $ScreenBackground.get_index() + 1)
	_pause_button.pressed.connect(pause)
	_restart_button.pressed.connect(restart)
	_hint_button.pressed.connect(use_hint)
	_wrong_flash.color = Palette.CORAL
	_wrong_flash.modulate.a = 0.0
	_wrong_flash.visible = false
	_wrong_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wrong_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_wrong_flash)
	_broken_key.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_broken_key)
	# Under the Out of moves card.
	move_child(_broken_key, _out_of_moves_panel.get_index())
	_broken_key.arrived.connect(_play_sound.bind(Feedback.Sound.EXIT, 0.7))
	_broken_key.snapped.connect(_on_key_snapped)
	_broken_key.finished.connect(_open_out_of_moves_panel)
	add_child(_hint_offer)
	_hint_offer.watch_requested.connect(_on_hint_video_requested)
	_hint_offer.closed.connect(_on_hint_offer_closed)
	_hint_count.add_theme_stylebox_override("normal", _badge_style())
	_board_view.arrow_exited.connect(_on_arrow_exited)
	_board_view.twist_arriving.connect(_play_sound.bind(Feedback.Sound.TWIST_ARRIVE, 1.0))
	_board_view.winds_turned.connect(_play_sound.bind(Feedback.Sound.SPINNER_TURN, 1.0))
	_board_view.ice_thawed.connect(func(_arrow: Arrow) -> void: _play_sound(Feedback.Sound.ICE_CRACK))
	# Magnets: the pulled arrow slides; electric arrows: a sharp snap as
	# the chains they crossed break.
	_board_view.magnet_pulled.connect(func(_arrow: Arrow) -> void: _play_sound(Feedback.Sound.CHAIN_SLIDE, 1.2))
	_board_view.chains_zapped.connect(func(_count: int) -> void: _play_sound(Feedback.Sound.LOCK_SNAP, 1.35))
	_board_view.twins_released.connect(func(_first: Arrow, _second: Arrow) -> void: _play_sound(Feedback.Sound.TWINS_RELEASE))
	_board_view.stones_dropped.connect(func(_count: int) -> void: _play_sound(Feedback.Sound.BLOCKED, 0.55))
	# Heavy arrows: stone cracks as a brace falls, a deep snap when it is
	# free, and a low thud (with a short buzz) as it pushes off.
	_board_view.heavy_weakened.connect(func(_arrow: Arrow) -> void: _play_sound(Feedback.Sound.ICE_CRACK, 0.7))
	_board_view.heavy_released.connect(func(_arrow: Arrow) -> void: _play_sound(Feedback.Sound.LOCK_SNAP, 0.6))
	_board_view.heavy_escaped.connect(func(_arrow: Arrow) -> void:
		_play_sound(Feedback.Sound.BLOCKED, 0.45)
		if _feedback != null:
			_feedback.vibrate(25))
	_board_view.arrow_blocked.connect(_on_wrong_tap.unbind(2))
	_board_view.arrow_locked.connect(_on_locked_tap.unbind(2))
	_board_view.arrow_retapped.connect(_on_retap.unbind(1))
	_board_view.chain_broken.connect(_on_chain_broken.unbind(2))
	_board_view.plain_chain_broken.connect(_play_sound.bind(Feedback.Sound.CHAIN_BREAK))
	_board_view.premium_broken.connect(func(style: String, is_lock: bool) -> void:
		if _feedback != null:
			_feedback.play_break(style, is_lock))
	_board_view.board_cleared.connect(_on_board_cleared)
	_board_view.master_released.connect(func(_master: Arrow) -> void: _master_released = true)
	_board_view.bomb_ticked.connect(_on_bomb_ticked)
	_board_view.bomb_defused.connect(func(_arrow: Arrow) -> void: _play_sound(Feedback.Sound.BOMB_DEFUSE))
	_board_view.bomb_exploded.connect(_on_bomb_exploded)
	_board_view.fire_spread.connect(_on_fire_spread.unbind(2))
	_board_view.fire_extinguished.connect(_on_fire_extinguished.unbind(1))
	_board_view.fire_critical.connect(_on_fire_critical.unbind(2))
	_board_view.fire_calmed.connect(func(_count: int, _limit: int) -> void: _update_fire_counter())
	_board_view.fire_failed.connect(_on_fire_failed.unbind(1))
	_build_fire_counter()
	_twist_popup.dismissed.connect(_on_twist_popup_dismissed)
	_out_of_moves_panel.restart_requested.connect(restart)
	_out_of_moves_panel.home_requested.connect(home_requested.emit)
	_out_of_moves_panel.shop_requested.connect(shop_requested.emit)
	_out_of_moves_panel.extra_move_requested.connect(_on_extra_move_requested)
	_out_of_moves_panel.coin_move_requested.connect(_on_coin_move_requested)
	_board_view.intro_finished.connect(_on_board_intro_finished)
	_board_view.add_child(_hand)
	_board_view.resized.connect(func() -> void:
		if _hand.visible:
			_reposition_hand()
		if _hint_glow.visible:
			_reshow_hint())
	_pause_panel.resume_requested.connect(resume)
	_pause_panel.restart_requested.connect(restart)
	_pause_panel.settings_requested.connect(settings_requested.emit)
	_pause_panel.home_requested.connect(home_requested.emit)
	_complete_panel.next_requested.connect(_on_complete_next)
	_complete_panel.star_landed.connect(_on_star_landed)
	_complete_panel.home_requested.connect(_leave_complete.bind(home_requested.emit))
	_complete_panel.retry_requested.connect(_leave_complete.bind(restart))
	_achievement_panel.continue_requested.connect(_show_next_achievement_or_continue)
	# On top of everything, like the achievement pop-up.
	add_child(_skin_panel)
	_skin_panel.use_requested.connect(_on_skin_use)
	_skin_panel.later_requested.connect(func() -> void:
		_play_sound(Feedback.Sound.BUTTON)
		_show_next_achievement_or_continue())
	add_child(_vault_cleared)
	_vault_cleared.open_chest_requested.connect(_on_complete_next)
	_vault_cleared.home_requested.connect(_leave_complete.bind(home_requested.emit))
	add_child(_vault_chest)
	_vault_chest.collected.connect(_show_next_achievement_or_continue)
	_vault_chest.open_requested.connect(_open_found_chest)
	# The result cards name the level; on short screens their stars and
	# trophy stand where the header's title is.
	for panel: Control in [_complete_panel, _achievement_panel, _vault_cleared]:
		panel.visibility_changed.connect(func() -> void:
			var shown := 0.0 if _complete_panel.visible or _achievement_panel.visible or _vault_cleared.visible else 1.0
			_level_title.modulate.a = shown
			_overline.modulate.a = shown)


## [param achievements] and [param feedback] are optional so the screen can
## run on its own in tests.
func setup(levels: LevelSequence, progress: ProgressStore, achievements: AchievementTracker = null, feedback: Feedback = null, reduced_motion: bool = false, ads: RewardedAds = null) -> void:
	_ads = ads
	_levels = levels
	_progress = progress
	_achievements = achievements
	_feedback = feedback
	_skin_panel.set_feedback(feedback)
	_complete_panel.feedback = feedback
	_skin_panel.reduced_motion = reduced_motion
	_vault_chest.set_feedback(feedback)
	_reduced_motion = reduced_motion
	_complete_panel.reduced_motion = reduced_motion
	_vault_cleared.reduced_motion = reduced_motion
	_achievement_panel.reduced_motion = reduced_motion
	_board_view.idle_animations = not reduced_motion
	_theme_scene.set_calm(reduced_motion)


## Loads and shows level [param level_number] (1-based). Shows an error
## message instead of the board if the level is missing or invalid.
func play_level(level_number: int) -> void:
	_challenge = null
	_level_number = level_number
	var level := _levels.get_level(level_number) if _levels != null else null
	_load(level, "LEVEL %d" % level_number, "Level %d is not available." % level_number)


## Plays the Daily challenge for [param date_key].
func play_daily(date_key: String, level: LevelData, store: DailyStore) -> void:
	play_challenge(DailyMode.new(date_key, store), level)


## Plays the Daily puzzle: no move limit, its own texts and saving.
func play_challenge(mode: ChallengeMode, level: LevelData) -> void:
	_challenge = mode
	_load(level, mode.title(), mode.missing_message())


## True while playing the Daily puzzle (not a numbered level).
func is_daily() -> bool:
	return _challenge != null


func _load(level: LevelData, title: String, missing_message: String) -> void:
	_close_overlays()
	_wrong_taps = 0
	_chains_broken = 0
	_play_seconds = 0.0
	_pending_unlocks.clear()
	_release_streak.reset()
	_master_released = false
	_level_title.text = title
	_hand.hide_hand()
	_hand_request += 1
	_hint_glow.stop()
	_hinted_id = -1
	_guided_left = 0
	if level == null:
		_show_error(missing_message)
		return
	var errors := PackedStringArray()
	var board := level.build_board(errors)
	if board == null:
		for message: String in errors:
			push_error(message)
		_show_error("This level could not be loaded.")
		return
	_current_level = level
	_message.hide()
	# Prepare the next level while this one is played.
	if not is_daily() and _levels != null:
		_levels.prefetch(_level_number + 1)
	_overline.text = _overline_for(level)
	# EXTREME levels warn in coral; everything else stays gold.
	if level.is_extreme:
		_overline.add_theme_color_override("font_color", _warning_color())
	else:
		_set_font_color(_overline, _look.get("accent"))
	_restart_button.disabled = false
	_pause_button.disabled = false
	_hint_button.disabled = false
	_update_hint_button()
	_board_view.hide_links = level.has_twist(LevelData.TWIST_HIDDEN_LINKS)
	_board_view.set_board(board)
	# New arrow views were just added; keep the hint glow and hand above them.
	if _hint_glow.get_parent() == null:
		_board_view.add_child(_hint_glow)
	_board_view.move_child(_hint_glow, -1)
	_board_view.move_child(_hand, -1)
	var has_locks := _count_locked(board) > 0
	_locks_group.visible = has_locks
	_locks_divider.visible = has_locks
	_fire_group.visible = _board_view.has_fire()
	_fire_divider.visible = _fire_group.visible
	_update_counters()
	_tip = level.tip if not is_daily() else ""
	_guided_left = level.guided_moves if not is_daily() else 0
	# Tutorial levels and the Daily challenge have no wrong-move limit.
	var limited := not is_daily() and _levels != null and _levels.is_generated(_level_number)
	_move_budget.reset(limited, _levels.moves_for(_level_number) if limited else WrongMoveBudget.DEFAULT_LIMIT)
	_update_moves()
	# The board always comes first; a twist pop-up (if any) rises over it once
	# the arrows have landed. Play starts when it is dismissed.
	_unseen_twists = _find_unseen_twists(level)
	if not test_mode:
		Analytics.event("level_start", {"level": _analytics_level(), "mode": _analytics_mode(), "twists": ",".join(level.twists), "extreme": level.is_extreme, "tutorial": not is_daily() and _levels != null and not _levels.is_generated(_level_number)})
		Analytics.note("level %s %d" % [_analytics_mode(), _analytics_level()])
	_state = State.INTRO if (TwistPopup.is_needed(level) or not _unseen_twists.is_empty() or not _tip.is_empty()) and not is_daily() else State.PLAYING
	_play_sound(Feedback.Sound.LEVEL_START)
	if not _reduced_motion:
		_board_view.play_intro()
		_play_counters_intro()
	else:
		if _state == State.INTRO:
			_open_twist_popup(level)
		else:
			_announce_moves()
		_schedule_hand()


func _on_board_intro_finished() -> void:
	if _state == State.INTRO and not _twist_popup.visible:
		_open_twist_popup(_current_level)
	elif _state == State.PLAYING:
		_announce_moves()
	_schedule_hand()


## The arrow a beginner should tap now: one that can leave, preferring one
## that holds a key for a locked arrow. -1 if none.
static func hint_arrow(board: BoardState) -> int:
	var fallback := -1
	for arrow: Arrow in board.get_arrows():
		if not board.can_exit(arrow.id):
			continue
		if fallback == -1:
			fallback = arrow.id
		for other: Arrow in board.get_arrows():
			if other.id != arrow.id and board.get_pending_requirements(other.id).has(arrow):
				return arrow.id
	return fallback


## Shows the hand after a short pause, if this level still guides moves.
func _schedule_hand() -> void:
	_hand.hide_hand()
	_hand_request += 1
	if _guided_left <= 0:
		return
	var request := _hand_request
	await get_tree().create_timer(HAND_DELAY_SECONDS).timeout
	if not is_inside_tree() or request != _hand_request or _state != State.PLAYING:
		return
	_reposition_hand()


func _reposition_hand() -> void:
	if _guided_left <= 0 or _board_view.get_board() == null or _board_view.get_cell_size() <= 0.0:
		return
	var board := _board_view.get_board()
	var id := hint_arrow(board)
	if id == -1:
		_hand.hide_hand()
		return
	_hand.point_at(_board_view.cell_to_local(board.get_arrow(id).cell), _board_view.get_cell_size(), id, not _reduced_motion)


## The arrow the hand points at, or -1 when it is hidden.
func get_hand_target() -> int:
	return _hand.get_target_id()


func get_tip_text() -> String:
	return _tip


func _on_twist_popup_dismissed() -> void:
	if _state == State.INTRO:
		_state = State.PLAYING
		_announce_moves()
		_schedule_hand()
		_play_sound(Feedback.Sound.BUTTON)


func _overline_for(level: LevelData) -> String:
	if is_daily():
		return _challenge.overline()
	if level.master_cell != LevelData.NO_CELL:
		return "MASTER LEVEL"
	if level.is_challenge:
		return "VAULT CHALLENGE"
	if level.is_extreme:
		return "INSANE LEVEL"
	return level.title.to_upper()


func restart() -> void:
	if not test_mode and _state in [State.PLAYING, State.INTRO, State.PAUSED]:
		Analytics.event("level_restart", {"level": _analytics_level(), "mode": _analytics_mode()})
	if is_daily():
		play_challenge(_challenge, _current_level)
	else:
		play_level(_level_number)


func play_next_level() -> void:
	play_level(_level_number + 1)


func pause() -> void:
	if _state != State.PLAYING:
		return
	_state = State.PAUSED
	_release_streak.reset()
	_board_view.finish_intro()
	_play_sound(Feedback.Sound.BUTTON)
	var title := _challenge.pause_title() if is_daily() else "Level %d" % _level_number
	_pause_panel.open(title, _arrow_progress(), _move_budget.remaining(), _move_budget.limit if _move_budget.enabled else 0)


func resume() -> void:
	if _state != State.PAUSED:
		return
	_state = State.PLAYING
	_pause_panel.close()


## Android back button. Returns true when handled here.
func handle_back() -> bool:
	if _vault_chest.visible:
		# Back on the found chest keeps it for later.
		_vault_chest.close()
		_show_next_achievement_or_continue()
		return true
	if _skin_panel.visible:
		# Back on the new-skin pop-up means LATER.
		_show_next_achievement_or_continue()
		return true
	if _hint_offer.visible:
		_hint_offer.close()
		return true
	match _state:
		State.OUT_OF_MOVES, State.EXPLODED:
			restart()
		State.INTRO:
			_board_view.finish_intro()
			if _twist_popup.visible:
				_twist_popup.close()
				_on_twist_popup_dismissed()
		State.PLAYING:
			pause()
		State.PAUSED:
			resume()
		_:
			home_requested.emit()
	return true


func get_state() -> State:
	return _state


func get_level_number() -> int:
	return _level_number


func get_board_view() -> BoardView:
	return _board_view


func set_arrow_theme(theme: Dictionary) -> void:
	if _feedback != null:
		_feedback.arrow_theme = theme["id"]
	_board_view.apply_theme(theme)
	_twist_popup.set_arrow_theme(theme)
	_complete_panel.arrow_theme = theme
	_vault_cleared.arrow_theme = theme
	_achievement_panel.arrow_theme = theme
	_dress_screen(theme)


## The scene, header, counters and board card follow the theme (ThemeScreen).
func _dress_screen(theme: Dictionary) -> void:
	_look = ThemeScreen.of(theme)
	var themed := not _look.is_empty()
	_theme_scene.show_theme(String(theme["id"]) if themed else "")
	# The scene covers it all: don't paint the plain background under it.
	$ScreenBackground.visible = not themed
	_board_view.screen_look = _look
	_set_font_color(_level_title, _look.get("title"))
	_set_font_color(_message, _look.get("title"))
	var extreme := _current_level != null and _current_level.is_extreme
	_set_font_color(_overline, _warning_color() if extreme else _look.get("accent"))
	for label: Label in [_arrows_label, _locks_label, _fire_label]:
		label.add_theme_color_override("font_color", _look["text"] if themed else Palette.for_mode(COUNTER_COLOR))
	for divider: ColorRect in [_locks_divider, _fire_divider]:
		divider.color = Color(_look["line"], 0.4) if themed else Color(1, 1, 1, 0.12)
	_dress_button(_pause_button, PAUSE_ICONS)
	_dress_button(_restart_button, RESTART_ICONS)
	(%ArrowsIcon as TextureRect).texture = ArrowView.SKIN_ART.get(ArrowTheme.style_of(theme), STAT_ARROW) if themed else STAT_ARROW
	(%LocksIcon as TextureRect).texture = Stamp.padlock_icon(ArrowTheme.padlock_of(theme), ArrowTheme.chain_of(theme)) if themed else STAT_LOCK
	for icon: TextureRect in [%ArrowsIcon, %LocksIcon]:
		# The board's own art, shrunk smoothly and a little bigger.
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if themed else CanvasItem.TEXTURE_FILTER_PARENT_NODE
		icon.custom_minimum_size = Vector2.ONE * (40.0 if themed else 30.0)
	var key_tint: ShaderMaterial = ThemeScreen.tint(_look["key"][0], _look["key"][1], _look["key"][2]) if themed else null
	for key: Node in _pips.get_children():
		(key as CanvasItem).material = key_tint
	# Its style boxes are empty: only the bulb is recoloured.
	_hint_button.material = ThemeScreen.tint(_look["accent"], _look["accent"], _look["accent"]) if themed else null
	var badge := _badge_style()
	if themed:
		badge.bg_color = _look["badge"]
	_hint_count.add_theme_stylebox_override("normal", badge)
	_hint_count.add_theme_color_override("font_color", _look["ink"] if themed else Palette.GOLD_INK)


## EXTREME levels' coral, clear on the theme's scene.
func _warning_color() -> Color:
	if _look.is_empty():
		return Palette.CORAL
	return Color("FFA79B") if Color(_look["title"]).get_luminance() > 0.5 else Color("B93A2C")


func _dress_button(button: Button, icons: Array[Texture2D]) -> void:
	var themed := not _look.is_empty()
	button.icon = icons[1 if themed else 0]
	for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		if themed:
			button.add_theme_color_override(state, _look["accent"])
		else:
			button.remove_theme_color_override(state)
	for state: String in ["normal", "hover", "pressed"]:
		button.remove_theme_stylebox_override(state)
		if not themed:
			continue
		var box := (button.get_theme_stylebox(state) as StyleBoxFlat).duplicate() as StyleBoxFlat
		var fill := Color(_look["button"], 0.86)
		box.bg_color = fill if state == "normal" else (fill.lightened(0.06) if state == "hover" else fill.darkened(0.12))
		box.border_color = Color(_look["line"], 0.75)
		button.add_theme_stylebox_override(state, box)


## [param color] null: back to the label's own style.
static func _set_font_color(label: Label, color: Variant) -> void:
	if color == null:
		label.remove_theme_color_override("font_color")
	else:
		label.add_theme_color_override("font_color", color)


func get_theme_scene() -> ThemeScene:
	return _theme_scene


func get_arrow_metal() -> PackedColorArray:
	return _board_view.arrow_metal


func get_complete_panel() -> CompletePanel:
	return _complete_panel


func get_achievement_panel() -> AchievementPanel:
	return _achievement_panel


func get_pause_panel() -> PausePanel:
	return _pause_panel


func get_twist_popup() -> TwistPopup:
	return _twist_popup


func get_current_level() -> LevelData:
	return _current_level


func was_master_released() -> bool:
	return _master_released


func get_wrong_taps() -> int:
	return _wrong_taps


func get_chains_broken() -> int:
	return _chains_broken


func get_praise_popup() -> PraisePopup:
	return _praise_popup


func get_release_streak() -> ReleaseStreak:
	return _release_streak


func get_status_text() -> String:
	return _message.text if _message.visible else _arrows_label.text


## Quick releases build a streak: each one plays the release note a step
## higher, and milestones show a praise word with a sparkle.
## The player's coins (one more move when out of moves).
func set_shop_store(store: ShopStore) -> void:
	_shop = store


## The player's hints (numbered levels only; the Daily stays pure).
func set_hint_store(store: HintStore) -> void:
	if _hints != null and _hints.changed.is_connected(_on_hints_changed):
		_hints.changed.disconnect(_on_hints_changed)
	_hints = store
	if _hints != null:
		_hints.changed.connect(_on_hints_changed)
	_update_hint_button()


## The screen washes light red for a moment: a counted wrong move.
func _flash_wrong() -> void:
	if _wrong_flash_tween != null and _wrong_flash_tween.is_valid():
		_wrong_flash_tween.kill()
	_wrong_flash.color = Palette.CORAL
	_wrong_flash.modulate.a = 0.0
	_wrong_flash.visible = true
	_wrong_flash_tween = create_tween()
	_wrong_flash_tween.tween_property(_wrong_flash, "modulate:a", WRONG_FLASH_PEAK, WRONG_FLASH_SECONDS * 0.3).set_trans(Tween.TRANS_SINE)
	_wrong_flash_tween.tween_property(_wrong_flash, "modulate:a", 0.0, WRONG_FLASH_SECONDS * 0.7).set_trans(Tween.TRANS_SINE)
	# Off when idle: no full-screen layer to draw every frame.
	_wrong_flash_tween.tween_callback(_wrong_flash.hide)


func get_wrong_flash() -> ColorRect:
	return _wrong_flash


## Out of hints: offer one for a short video (pauses play while open).
func _open_hint_offer() -> void:
	_state = State.PAUSED
	_hint_offer.open(_hints.ad_hints_left(), _ads != null and _ads.is_available())
	_play_sound(Feedback.Sound.NOTICE)
	_play_sound(Feedback.Sound.BUTTON)


func get_hint_offer() -> HintOfferPanel:
	return _hint_offer


func _on_hint_video_requested() -> void:
	if _ads == null or not _ads.is_available():
		_hint_offer.show_unavailable()
		_play_sound(Feedback.Sound.NOTICE)
		return
	_ads.finished.connect(_on_hint_video_finished, CONNECT_ONE_SHOT)
	_ads.show_ad()


## Only a fully watched video gives the hint, saved at once.
func _on_hint_video_finished(rewarded: bool) -> void:
	if not rewarded or _hints == null or not _hints.earn_from_ad():
		_hint_offer.show_unavailable()
		_play_sound(Feedback.Sound.NOTICE)
		return
	_hint_offer.close()
	_play_sound(Feedback.Sound.UNLOCK)
	Analytics.event("ad_reward", {"placement": "hint", "level": _level_number})


func _on_hint_offer_closed() -> void:
	if _state == State.PAUSED and not _pause_panel.visible:
		_state = State.PLAYING


func _on_hints_changed(_count: int) -> void:
	_update_hint_button()


func _exit_tree() -> void:
	# The store outlives this screen: stop listening to it.
	if _hints != null and _hints.changed.is_connected(_on_hints_changed):
		_hints.changed.disconnect(_on_hints_changed)


func get_hint_count_text() -> String:
	return _hint_count.text


## Shows one playable arrow with a pulsing glow, using one hint. With none
## left, says when the next free hint arrives instead.
func use_hint() -> void:
	if _state != State.PLAYING or _hints == null or is_daily():
		return
	var board := _board_view.get_board()
	if board == null:
		return
	# The last hint is still on the board: release its arrow first.
	if is_hint_active():
		return
	if _hints.get_hints() <= 0:
		_open_hint_offer()
		return
	var id := HintFinder.best_arrow(board)
	if id == -1:
		return
	if not test_mode:
		_hints.use_hint()
		Analytics.event("hint_used", {"level": _level_number, "left": _hints.get_hints()})
	_hinted_id = id
	# The light leaves the hint bulb and travels to the arrow.
	var from: Variant = null
	if not _reduced_motion:
		from = _hint_button.get_global_rect().get_center() - _board_view.get_global_rect().position
		_flash_hint_button()
	_hint_glow.show_at(_board_view.cell_to_local(board.get_arrow(id).cell), _board_view.get_cell_size(), id, from)
	_play_sound(Feedback.Sound.UNLOCK)
	_update_hint_button()


## True while a hinted arrow still waits on the board.
func is_hint_active() -> bool:
	var board := _board_view.get_board()
	return _hinted_id != -1 and board != null and board.get_arrow(_hinted_id) != null


## Puts the glow back on the hinted arrow (after a resize or a +1 move).
func _reshow_hint() -> void:
	if is_hint_active():
		_hint_glow.show_at(_board_view.cell_to_local(_board_view.get_board().get_arrow(_hinted_id).cell), _board_view.get_cell_size(), _hinted_id)


## An arrow left. The hinted one: the hint is used up and the button wakes.
## Another: the hint stays, or moves (free) to a new arrow when the board
## changed so that its arrow is no longer a good move.
func _follow_hint() -> void:
	if _hinted_id == -1:
		return
	if is_hint_active() and not _hint_still_good():
		_hinted_id = HintFinder.best_arrow(_board_view.get_board())
	if is_hint_active():
		_reshow_hint()
	else:
		_hinted_id = -1
		_hint_glow.stop()
	_update_hint_button()


func _hint_still_good() -> bool:
	var board := _board_view.get_board()
	if not board.can_exit(_hinted_id):
		return false
	if not board.has_specials():
		return true
	# Special arrows: the order matters, so the rest must still be solvable.
	var after := board.duplicate_state()
	after.try_exit(_hinted_id)
	return after.is_cleared() or not BoardSolver.solve_sequence(after).is_empty()


## The arrow the hint glow is showing, or -1.
func get_hint_target() -> int:
	return _hint_glow.get_target_id()


## The bulb lights up as it lets the hint go.
func _flash_hint_button() -> void:
	_hint_button.pivot_offset = _hint_button.size * 0.5
	var tween := _hint_button.create_tween()
	tween.tween_property(_hint_button, "scale", Vector2.ONE * 1.3, 0.08)
	tween.parallel().tween_property(_hint_button, "modulate", Color(1.6, 1.4, 0.8), 0.08)
	tween.tween_property(_hint_button, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_hint_button, "modulate", HINT_RESTING, 0.3)
	# The arrow may already be gone by now.
	tween.tween_callback(_update_hint_button)


func get_hint_button() -> Button:
	return _hint_button


func _update_hint_button() -> void:
	if _hint_button == null:
		return
	var available := _hints != null and not is_daily()
	_hint_button.visible = available
	_hint_button.modulate = HINT_RESTING if is_hint_active() else Color.WHITE
	if available:
		# Out of hints: "AD" (watch an ad for one) instead of a dead "0".
		_hint_count.text = str(_hints.get_hints()) if _hints.get_hints() > 0 else "AD"
		_hint_count.modulate.a = 1.0


static func _badge_style() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.GOLD
	box.set_corner_radius_all(20)
	# A little room each side, so "AD" sits in a small pill.
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.anti_aliasing = true
	return box


func _on_arrow_exited(arrow: Arrow) -> void:
	_follow_hint()
	if _guided_left > 0:
		_guided_left -= 1
		_schedule_hand()
	var streak := _release_streak.register_release(Time.get_ticks_msec() / 1000.0)
	_play_sound(Feedback.Sound.EXIT, ReleaseStreak.pitch_for(streak))
	var praise := ReleaseStreak.praise_for(streak)
	if not praise.is_empty():
		_praise_popup.show_praise(praise, _praise_point(arrow))
		_play_sound(Feedback.Sound.PRAISE)
	_update_counters()
	_check_sealed()


## A rock's stone may have walled an arrow in for good. If no release order
## can finish the level now, the stone lands, the sealed arrows turn red
## (ringed, a dashed line to the stone) and the SEALED IN! card offers a
## restart: no extra move could help, so it doesn't wait for moves to run out.
func _check_sealed() -> void:
	var board := _board_view.get_board()
	if _state != State.PLAYING or board == null or board.last_stones().is_empty() or board.is_cleared():
		return
	var sealed := _board_view.sealed_arrows()
	if sealed.is_empty() or not BoardSolver.solve_sequence(board).is_empty():
		return
	_state = State.EXPLODED
	_board_view.input_locked = true
	var landing := create_tween()
	landing.tween_interval(BoardView.STONE_DROP_SECONDS)
	landing.tween_callback(func() -> void:
		if _state != State.EXPLODED:
			return
		_board_view.show_sealed(sealed)
		_fail_with_shake(Feedback.Sound.BLOCKED, func() -> void: _out_of_moves_panel.open_sealed(_arrow_progress())))


func _on_wrong_tap() -> void:
	_wrong_taps += 1
	_flash_wrong()
	_release_streak.reset()
	_play_sound(Feedback.Sound.BLOCKED)
	if _feedback != null:
		_feedback.vibrate(BLOCKED_VIBRATION_MS)
	if _state == State.PLAYING and _move_budget.use_one():
		_out_of_moves()
	_update_moves()


## On hidden-links levels, tapping a padlock is how its chain is revealed,
## so it doesn't cost a move there.
## Tapping a locked arrow is a wrong move (on hidden-links levels too; there
## it also reveals the hidden chains).
func _on_locked_tap() -> void:
	_on_wrong_tap()


## Tapping a red arrow again only reminds: it is still stuck, no move spent.
func _on_retap() -> void:
	_release_streak.reset()
	_play_sound(Feedback.Sound.BLOCKED, 0.85)


## Where the released arrow stood, in this screen's coordinates.
func _praise_point(arrow: Arrow) -> Vector2:
	var on_board := _board_view.cell_to_local(arrow.cell)
	return get_global_transform().affine_inverse() * (_board_view.get_global_transform() * on_board)


# --- Analytics ---------------------------------------------------------------

## "level", "daily" or "vault" (a Vault's special level).
func _analytics_mode() -> String:
	if is_daily():
		return "daily"
	return "vault" if VaultTrack.vault_number_at(_level_number) > 0 else "level"


## The level's number (the Daily: its date as 20261229).
func _analytics_level() -> int:
	if is_daily():
		var daily := _challenge as DailyMode
		return int(daily.date_key.replace("-", "")) if daily != null else 0
	return _level_number


## Google's level_end: [param success], why it ended, and how it went.
func _note_level_end(success: bool, reason: String, first_clear: bool = false) -> void:
	if test_mode:
		return
	var params := {"level": _analytics_level(), "mode": _analytics_mode(), "success": success, "seconds": int(_play_seconds), "wrong_moves": _wrong_taps}
	if success:
		params["stars"] = ProgressStore.stars_for(_wrong_taps)
		params["first_clear"] = first_clear
		if first_clear:
			Analytics.set_property("level_reached", str(_level_number))
	else:
		params["reason"] = reason
		var board := _board_view.get_board()
		params["arrows_left"] = board.arrow_count() if board != null else 0
	Analytics.event("level_end", params)


func _out_of_moves() -> void:
	_state = State.OUT_OF_MOVES
	_note_level_end(false, "out_of_moves")
	# No more taps on the board until a restart or +1 move.
	_board_view.input_locked = true
	_release_streak.reset()
	_hint_glow.stop()
	_end_out_of_moves_moment()
	_out_tween = create_tween()
	_out_tween.tween_property(_board_view, "modulate", BOARD_DIMMED, 0.4)
	if _reduced_motion:
		_out_tween.tween_callback(_open_out_of_moves_panel)
		return
	# The last key (moves are keys) flies from the key row to the middle and
	# snaps in two; the card rises after.
	var slot := (_pips.get_child(0) as Control).get_global_rect().get_center() - _broken_key.get_global_rect().position
	_broken_key.play(slot)


func _open_out_of_moves_panel() -> void:
	if _state == State.OUT_OF_MOVES:
		_out_of_moves_panel.open(_ads != null and _ads.is_available(), _arrow_progress(), _shop.coins() if _shop != null else -1)


## (Arrows freed, arrows in the level).
func _arrow_progress() -> Vector2i:
	var left := _board_view.get_board().arrow_count()
	var total := maxi(_current_level.build_board().arrow_count(), left) if _current_level != null else left
	return Vector2i(total - left, total)


func _on_key_snapped() -> void:
	_play_sound(Feedback.Sound.CHAIN_BREAK, 0.7)
	_play_sound(Feedback.Sound.LOCK_SNAP, 0.6)
	if _feedback != null:
		_feedback.vibrate(BLOCKED_VIBRATION_MS * 2)
	# A short, sharp shake.
	var shake := create_tween()
	for offset: Vector2 in [Vector2(10, -6), Vector2(-9, 5), Vector2(6, 4), Vector2(-3, -2), Vector2.ZERO]:
		shake.tween_property(self, "position", offset, 0.035)


## Stops the out-of-moves moment and brings the board back to full colour.
func _end_out_of_moves_moment() -> void:
	if _out_tween != null and _out_tween.is_valid():
		_out_tween.kill()
	_broken_key.stop()
	position = Vector2.ZERO
	_board_view.modulate = Color.WHITE


func _on_extra_move_requested() -> void:
	if _ads == null:
		_out_of_moves_panel.show_ad_unavailable()
		return
	_ads.finished.connect(_on_ad_finished, CONNECT_ONE_SHOT)
	_ads.show_ad()


func _on_ad_finished(rewarded: bool) -> void:
	if _state != State.OUT_OF_MOVES:
		return
	if not rewarded:
		_out_of_moves_panel.show_ad_unavailable()
		return
	Analytics.event("ad_reward", {"placement": "extra_move", "level": _level_number})
	Analytics.event("extra_move", {"level": _analytics_level(), "mode": _analytics_mode(), "source": "ad"})
	_continue_with_one_more_move()


## Coins for one more move (the button already asked the player).
func _on_coin_move_requested() -> void:
	if _state != State.OUT_OF_MOVES or _shop == null or not _shop.spend_coins(ShopStore.MOVE_COINS, "extra_move"):
		return
	Analytics.event("extra_move", {"level": _analytics_level(), "mode": _analytics_mode(), "source": "coins"})
	_play_sound(Feedback.Sound.COIN_SPEND)
	_continue_with_one_more_move()


func _continue_with_one_more_move() -> void:
	_move_budget.grant_extra(1)
	_out_of_moves_panel.close()
	_end_out_of_moves_moment()
	_board_view.input_locked = false
	_state = State.PLAYING
	_reshow_hint()
	_update_moves()


## Gold keys for the wrong moves left; a key that was just used shrinks
## into a dim outline.
func _update_moves() -> void:
	_pips.visible = _move_budget.enabled
	# Only a spacer now (pushes moves and the hint to the right): always on.
	_moves_divider.visible = true
	var remaining := _move_budget.remaining()
	# Only this level's keys are shown (1 to 3, more after a +1 video).
	var shown := maxi(_move_budget.limit, remaining)
	for index: int in _pips.get_child_count():
		var key := _pips.get_child(index) as TextureRect
		key.visible = index < shown
		var spent := index >= remaining
		if spent and key.texture == KEY_FULL:
			# The slot becomes a dim outline while the gold key drops away.
			key.texture = KEY_SPENT
			key.modulate.a = 0.0
			key.create_tween().tween_property(key, "modulate:a", 1.0, 0.3).set_delay(KEY_DROP_SECONDS * 0.6)
			if not _reduced_motion and _state != State.OUT_OF_MOVES:
				_drop_key(key)
		elif not spent:
			key.texture = KEY_FULL
			key.scale = Vector2.ONE
			key.modulate.a = 1.0


## Levels with fewer than 3 wrong moves say so as play begins.
func _announce_moves() -> void:
	if not _move_budget.enabled or _move_budget.limit >= WrongMoveBudget.DEFAULT_LIMIT:
		return
	var count := _move_budget.limit
	_praise_popup.show_praise("Only %d %s!" % [count, "move" if count == 1 else "moves"])


## Keys shown in the counters row.
func get_status_key_count() -> int:
	return _pips.get_children().filter(func(key: Node) -> bool: return (key as CanvasItem).visible).size()


## Twists on this level the player has never had explained.
var _unseen_twists: PackedStringArray = PackedStringArray()


func _find_unseen_twists(level: LevelData) -> PackedStringArray:
	var unseen := PackedStringArray()
	if test_mode and level != null:
		return level.twists.duplicate()
	if level == null or _progress == null or is_daily():
		return unseen
	for twist: String in level.twists:
		if not _progress.has_seen_twist(twist):
			unseen.append(twist)
	return unseen


## Explains the level's twist (its debut), or any twist met for the first
## time, then remembers them as seen.
func _open_twist_popup(level: LevelData) -> void:
	_play_sound(Feedback.Sound.TWIST_NEW)
	# The first levels: How to play (they bring no twists).
	if not _tip.is_empty() and not TwistPopup.is_needed(level) and _unseen_twists.is_empty():
		_twist_popup.open_tip(_tip)
		return
	if not _unseen_twists.is_empty():
		Analytics.event("twist_seen", {"twists": ",".join(_unseen_twists), "level": _level_number})
	_twist_popup.open(level, _unseen_twists)
	if _progress != null and not test_mode:
		_progress.mark_twists_seen(level.twists)
	_unseen_twists = PackedStringArray()


## Level start: the arrow and lock counts tick up from zero while the
## keys pop in one by one.
const COUNTERS_INTRO_SECONDS := 0.9
var _counters_tween: Tween


func _play_counters_intro() -> void:
	var board := _board_view.get_board()
	if board == null:
		return
	var arrows := board.arrow_count()
	var locks := _count_locked(board)
	if _counters_tween != null and _counters_tween.is_valid():
		_counters_tween.kill()
	_counters_tween = create_tween().set_parallel()
	_counters_tween.tween_method(func(value: float) -> void:
		_arrows_label.text = str(roundi(value * arrows))
		_locks_label.text = str(roundi(value * locks)), 0.0, 1.0, COUNTERS_INTRO_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var shown := 0
	for key: Node in _pips.get_children():
		var icon := key as Control
		if not icon.visible:
			continue
		icon.pivot_offset = icon.size * 0.5
		icon.scale = Vector2.ZERO
		_counters_tween.tween_property(icon, "scale", Vector2.ONE, 0.3).set_delay(0.25 + shown * 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		shown += 1
	# Ends on the true values (a release during the count-up wins).
	_counters_tween.chain().tween_callback(_update_counters)


## A gold copy of the lost key pops up, flashes red, shakes, then falls
## away spinning and fades out.
func _drop_key(slot: TextureRect) -> void:
	var lost := TextureRect.new()
	lost.texture = KEY_FULL
	lost.material = slot.material
	lost.expand_mode = slot.expand_mode
	lost.stretch_mode = slot.stretch_mode
	lost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lost.size = slot.size
	lost.position = slot.get_global_rect().position - get_global_rect().position
	lost.pivot_offset = slot.size * 0.5
	add_child(lost)
	var tween := lost.create_tween()
	tween.tween_property(lost, "scale", Vector2.ONE * 1.45, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(lost, "modulate", Color(1.0, 0.45, 0.4), 0.1)
	for angle: float in [-0.3, 0.3, -0.15]:
		tween.tween_property(lost, "rotation", angle, 0.05)
	var fall := KEY_DROP_SECONDS - 0.25
	tween.tween_property(lost, "position:y", lost.position.y + slot.size.y * 2.6, fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(lost, "rotation", 1.4, fall)
	tween.parallel().tween_property(lost, "scale", Vector2.ONE * 0.8, fall)
	tween.parallel().tween_property(lost, "modulate:a", 0.0, fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(lost.queue_free)


func get_move_budget() -> WrongMoveBudget:
	return _move_budget


## Back from the Shop: the Out of moves card shows the new coins.
func refresh_coins() -> void:
	if _shop != null and _out_of_moves_panel.visible:
		_out_of_moves_panel.update_coins(_shop.coins())


func get_out_of_moves_panel() -> OutOfMovesPanel:
	return _out_of_moves_panel


func _on_chain_broken() -> void:
	_chains_broken += 1
	_update_counters()


func _process(delta: float) -> void:
	# The clock starts once the arrows have landed.
	if _state == State.PLAYING and not _board_view.is_intro_playing():
		_play_seconds += minf(delta, MAX_FRAME_SECONDS)
	# Bombs count down only while the level is really being played: never
	# paused, during the intro or a pop-up, or behind the hint offer.
	_board_view.bomb_clock_running = _state == State.PLAYING and not _hint_offer.visible and not _twist_popup.visible
	# The fire spreads on the same clock.
	_board_view.fire_clock_running = _board_view.bomb_clock_running


# --- Bomb arrows -----------------------------------------------------------

## The last seconds tick audibly (and with a tiny buzz).
func _on_bomb_ticked(_arrow: Arrow, seconds_left: int) -> void:
	if seconds_left <= int(BombArt.CRITICAL_SECONDS):
		_play_sound(Feedback.Sound.BOMB_TICK, 1.0 + 0.06 * (int(BombArt.CRITICAL_SECONDS) - seconds_left))
		if _feedback != null:
			_feedback.vibrate(TICK_VIBRATION_MS)


## Time ran out: boom, a shake, then the board dims and the card offers a
## restart (the same failure flow as running out of moves).
func _on_bomb_exploded(_arrow: Arrow) -> void:
	if _state != State.PLAYING:
		return
	_fail_with_shake(Feedback.Sound.BOMB_EXPLODE, func() -> void: _out_of_moves_panel.open_exploded(_arrow_progress()))


## The level is lost to a twist (a bomb or the fire): [param sound], a buzz
## and a screen shake, then the board dims and [param open_card] shows the
## failure card (with Restart).
func _fail_with_shake(sound: Feedback.Sound, open_card: Callable) -> void:
	_state = State.EXPLODED
	_note_level_end(false, "fire" if sound == Feedback.Sound.FIRE_WARNING else "bomb")
	_release_streak.reset()
	_hint_glow.stop()
	_hand.hide_hand()
	_hand_request += 1
	_play_sound(sound)
	if _feedback != null:
		_feedback.vibrate(BLAST_VIBRATION_MS)
	_end_out_of_moves_moment()
	_out_tween = create_tween()
	if not _reduced_motion:
		var steps := 9
		for step: int in steps:
			var strength := SHAKE_PIXELS * (1.0 - float(step) / steps)
			var jolt := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized() * strength
			_out_tween.tween_property(self, "position", jolt, SHAKE_SECONDS / steps)
		_out_tween.tween_property(self, "position", Vector2.ZERO, 0.05)
		_out_tween.tween_interval(maxf(BLAST_CARD_DELAY - SHAKE_SECONDS, 0.0))
	_out_tween.tween_property(_board_view, "modulate", BOARD_DIMMED, 0.35)
	_out_tween.tween_callback(func() -> void:
		if _state == State.EXPLODED:
			open_card.call())


# --- Burning arrows --------------------------------------------------------

## The HUD's fire counter (next to the locks): a flame from the design and
## "burning / limit". Shown on Burning Arrow levels only.
func _build_fire_counter() -> void:
	var row := _locks_group.get_parent()
	_fire_divider.custom_minimum_size = Vector2(2, 28)
	_fire_divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fire_divider.color = Color(1, 1, 1, 0.12)
	_fire_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fire_group.name = "FireGroup"
	_fire_group.tooltip_text = "Burning arrows"
	_fire_group.add_theme_constant_override("separation", 8)
	var icon := TextureRect.new()
	var flame := AtlasTexture.new()
	flame.atlas = FireArt.FLAMES
	# The upper flames of the design's "Flames" part.
	flame.region = Rect2(42.0 * 2.0, 40.0 * 2.0, 128.0 * 2.0, 72.0 * 2.0)
	icon.texture = flame
	icon.custom_minimum_size = Vector2(36, 30)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fire_group.add_child(icon)
	_fire_label.theme_type_variation = &"HeadingLabel"
	_fire_label.add_theme_font_size_override("font_size", 30)
	_fire_label.name = "FireLabel"
	_fire_group.add_child(_fire_label)
	row.add_child(_fire_divider)
	row.move_child(_fire_divider, _locks_group.get_index() + 1)
	row.add_child(_fire_group)
	row.move_child(_fire_group, _fire_divider.get_index() + 1)
	_fire_group.hide()
	_fire_divider.hide()


func _update_fire_counter() -> void:
	var fire := _board_view.get_fire()
	if fire == null:
		return
	_fire_label.text = "%d/%d" % [fire.burning_count(), fire.limit]
	var critical := fire.is_critical() or fire.has_failed()
	# Light or dark: the same colour as the arrows counter, red when critical.
	_fire_label.add_theme_color_override("font_color", FIRE_CRITICAL_COLOR if critical else _arrows_label.get_theme_color("font_color"))
	if _fire_pulse != null and _fire_pulse.is_valid():
		_fire_pulse.kill()
	_fire_group.scale = Vector2.ONE
	if critical and not _reduced_motion:
		_fire_group.pivot_offset = _fire_group.size * 0.5
		_fire_pulse = create_tween().set_loops()
		_fire_pulse.tween_property(_fire_group, "scale", Vector2.ONE * 1.12, 0.35).set_trans(Tween.TRANS_SINE)
		_fire_pulse.tween_property(_fire_group, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_SINE)


func get_fire_label() -> Label:
	return _fire_label


func get_fire_group() -> Control:
	return _fire_group


func _on_fire_spread() -> void:
	_play_sound(Feedback.Sound.FIRE_CATCH)
	if _feedback != null:
		_feedback.vibrate(CATCH_VIBRATION_MS)
	_update_fire_counter()


func _on_fire_extinguished() -> void:
	_play_sound(Feedback.Sound.FIRE_OUT)
	_update_fire_counter()


## The board reached its limit: a warning (alarm, buzz, a red flash and
## the counter pulsing). One more catching fire loses the level.
func _on_fire_critical() -> void:
	_play_sound(Feedback.Sound.FIRE_WARNING)
	if _feedback != null:
		_feedback.vibrate(CRITICAL_VIBRATION_MS)
	_flash_warning(FIRE_CRITICAL_COLOR)
	_update_fire_counter()


## One too many caught fire: the critical flare, a warning flash and a
## shake, then the board dims and the failure card offers a restart (the
## same flow as a bomb going off).
func _on_fire_failed() -> void:
	if _state != State.PLAYING:
		return
	_update_fire_counter()
	_flash_warning(FIRE_CRITICAL_COLOR)
	_fail_with_shake(Feedback.Sound.FIRE_WARNING, func() -> void: _out_of_moves_panel.open_burned(_arrow_progress()))


## A quick wash of [param color] over the screen (the wrong-move flash).
func _flash_warning(color: Color) -> void:
	_flash_wrong()
	_wrong_flash.color = color


## Leaving the app (or locking the phone) pauses a bomb level, so no bomb
## goes off unseen.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if _state == State.PLAYING and _board_view != null and (_board_view.has_bombs() or _board_view.has_fire()):
			pause()


func get_play_seconds() -> float:
	return _play_seconds


func _on_board_cleared() -> void:
	_state = State.COMPLETE
	var seconds := _play_seconds
	var first_clear_now := _progress != null and not is_daily() and _level_number > _progress.get_highest_completed_level()
	_note_level_end(true, "", first_clear_now)
	# The last hand-made (teaching) level, cleared for the first time.
	if first_clear_now and _levels != null and not _levels.is_generated(_level_number) and _levels.is_generated(_level_number + 1):
		Analytics.event("tutorial_complete", {"level": _level_number})
	_coins_earned = 0
	if test_mode:
		_pending_chest = 0
		_points_earned = 0
		_pending_skins = []
	elif is_daily():
		var daily := _challenge as DailyMode
		var first_today := daily != null and daily.store != null and not daily.store.is_solved(daily.date_key)
		_challenge.record_solve(_wrong_taps)
		# Coins: the day's first solve, plus a streak milestone's bonus.
		if first_today and _shop != null:
			_coins_earned = ShopStore.daily_coins(daily.store.current_streak(daily.date_key))
			_shop.add_coins(_coins_earned, "daily")
	elif _progress != null:
		var first_clear := _level_number > _progress.get_highest_completed_level()
		var points_before := _progress.get_points()
		_progress.record_level_completed(_level_number)
		# A Vault's first clear wins a treasure chest (opened in the Vault).
		_pending_chest = VaultTrack.vault_number_at(_level_number) if first_clear else 0
		_points_earned = ProgressStore.POINTS_PER_LEVEL if first_clear else 0
		_pending_skins = ArrowTheme.newly_earned(points_before, _progress.get_points())
		_progress.record_stars(_level_number, ProgressStore.stars_for(_wrong_taps))
		# Coins for a first clear: 5 / 10 / 15 by stars.
		if first_clear and _shop != null:
			_coins_earned = ShopStore.level_coins(ProgressStore.stars_for(_wrong_taps))
			_shop.add_coins(_coins_earned, "level")
		if _hints != null:
			_hints.on_level_cleared(_level_number)
	var was_challenge := _current_level != null and _current_level.is_challenge and not is_daily()
	if _achievements != null and not test_mode:
		_pending_unlocks = _achievements.record_level_cleared(_chains_broken, _wrong_taps, was_challenge, _master_released, _progress.get_points() if _progress != null and not is_daily() else -1, -1 if is_daily() else _level_number)
	_pause_button.disabled = true
	_restart_button.disabled = true
	_hint_button.disabled = true
	_hint_glow.stop()
	var level_number := _level_number
	var challenge := _challenge
	await get_tree().create_timer(COMPLETE_DELAY_SECONDS).timeout
	# The player may have left or restarted during the delay.
	if not is_inside_tree() or _state != State.COMPLETE or _level_number != level_number or _challenge != challenge:
		return
	_play_sound(Feedback.Sound.LEVEL_COMPLETE)
	if _feedback != null:
		_feedback.vibrate(COMPLETE_VIBRATION_MS)
	_complete_panel.coins = _coins_earned
	_vault_cleared.coins = _coins_earned
	if is_daily():
		_complete_panel.open_challenge(_challenge, _chains_broken, _wrong_taps, seconds)
	else:
		if _pending_chest > 0:
			_vault_cleared.open(_level_number, _pending_chest, ProgressStore.stars_for(_wrong_taps), seconds, _chains_broken, _points_earned)
			return
		var upcoming := _levels.next_special_label(_level_number) if _levels != null else ""
		_complete_panel.open(_level_number, _chains_broken, _wrong_taps, was_challenge, _master_released, ProgressStore.stars_for(_wrong_taps), upcoming, _points_earned, _progress.get_points() if _progress != null else -1, seconds)
		if _progress != null and not test_mode:
			_complete_panel.set_vault_progress(_progress.get_highest_completed_level(), _pending_chest)


## Points the last clear earned (first clears only).
var _points_earned: int = 0
## Coins the last clear earned (first clears, the day's first Daily solve).
var _coins_earned: int = 0
## Star chimes climb: do, re, mi.
const STAR_PITCHES: Array[float] = [1.0, 1.122, 1.26]


func _on_star_landed(index: int) -> void:
	_play_sound(Feedback.Sound.PRAISE, STAR_PITCHES[clampi(index, 0, STAR_PITCHES.size() - 1)])


func _on_complete_next() -> void:
	_leave_complete(challenge_finished.emit if is_daily() else play_next_level)


## Leaving the completion panel shows any new achievements first, then
## runs [param action] (next level or replay).
func _leave_complete(action: Callable) -> void:
	_play_sound(Feedback.Sound.BUTTON)
	_complete_panel.close()
	_vault_cleared.close()
	_after_achievements = action
	_show_next_achievement_or_continue()


func _show_next_achievement_or_continue() -> void:
	# A stray tap after the follow-up already ran (e.g. a double tap) is ignored.
	if not _after_achievements.is_valid():
		return
	# A Vault chest comes first, then a newly earned arrow skin, then any
	# achievements.
	if _pending_chest > 0:
		_state = State.ACHIEVEMENT
		_achievement_panel.close()
		_skin_panel.close()
		_vault_chest.found(_pending_chest, _reduced_motion)
		_pending_chest = 0
		return
	_vault_chest.close()
	if not _pending_skins.is_empty():
		_state = State.ACHIEVEMENT
		_achievement_panel.close()
		_skin_panel.open(_pending_skins.pop_front())
		return
	_skin_panel.close()
	if _pending_unlocks.is_empty():
		_achievement_panel.close()
		_state = State.COMPLETE
		# Run the follow-up exactly once, so a double tap on Continue can't
		# navigate twice.
		var action := _after_achievements
		_after_achievements = Callable()
		if action.is_valid():
			action.call()
		return
	_state = State.ACHIEVEMENT
	var caption := "Home"
	if _after_achievements == play_next_level:
		caption = "Level %s" % SkinUnlockPanel._thousands(_level_number + 1)
	elif _after_achievements == restart:
		caption = "Retry Level %s" % SkinUnlockPanel._thousands(_level_number)
	if is_daily():
		caption = _challenge.done_label() if _after_achievements != home_requested.emit else "Home"
	# Up to two medals share one card; any more come on the next.
	var batch: Array[Dictionary] = []
	while not _pending_unlocks.is_empty() and batch.size() < AchievementPanel.MAX_PER_CARD:
		batch.append(_pending_unlocks.pop_front())
	_achievement_panel.open(batch, _achievements, caption)
	_play_sound(Feedback.Sound.UNLOCK)


func _update_counters() -> void:
	var board := _board_view.get_board()
	_arrows_label.text = str(board.arrow_count() if board != null else 0)
	_locks_label.text = str(_count_locked(board) if board != null else 0)
	_update_fire_counter()


func _count_locked(board: BoardState) -> int:
	var count := 0
	for arrow: Arrow in board.get_arrows():
		if board.is_locked(arrow.id):
			count += 1
	return count


func _close_overlays() -> void:
	_end_out_of_moves_moment()
	# A new attempt (load or restart): the board takes touches again.
	_board_view.input_locked = false
	_hint_offer.hide()
	_twist_popup.close()
	_out_of_moves_panel.close()
	_board_view.visible = true
	_pause_panel.close()
	_complete_panel.close()
	_vault_cleared.close()
	_achievement_panel.close()
	_skin_panel.close()
	_vault_chest.close()
	_pending_chest = 0


func _show_error(message: String) -> void:
	_state = State.ERROR
	_board_view.set_board(null)
	_overline.text = ""
	_message.text = message
	_message.show()
	_locks_group.hide()
	_locks_divider.hide()
	_fire_group.hide()
	_fire_divider.hide()
	_pips.hide()
	_moves_divider.hide()
	_arrows_label.text = ""
	_restart_button.disabled = true
	_hint_button.disabled = true
	_pause_button.disabled = true


func _play_sound(sound: Feedback.Sound, pitch: float = 1.0) -> void:
	if _feedback != null:
		_feedback.play(sound, pitch)


## USE IT: the new skin goes on right away (main saves the choice).
func _on_skin_use(theme_id: String) -> void:
	_play_sound(Feedback.Sound.EQUIP)
	arrow_theme_chosen.emit(theme_id)
	_show_next_achievement_or_continue()


## OPEN on the "YOU GOT" chest: the prize is drawn and saved, then the
## chest opens right there (COLLECT then carries on as before).
func _open_found_chest() -> void:
	var prize := _progress.open_vault_chest() if _progress != null else {}
	if prize.get("kind", "") == VaultTrack.KIND_HINTS and _hints != null:
		_hints.add_hints(int(prize["hints"]), "vault_chest")
	elif prize.get("kind", "") == VaultTrack.KIND_WALLET and _shop != null:
		_shop.add_coins(int(prize["coins"]), "vault_chest")
		_shop.add_diamonds(int(prize["diamonds"]), "vault_chest")
	if prize.is_empty():
		_vault_chest.close()
		vault_requested.emit()
		return
	_vault_chest.reveal(prize, _reduced_motion)


func get_vault_cleared() -> VaultClearedPanel:
	return _vault_cleared


func get_vault_chest() -> VaultChestPanel:
	return _vault_chest


func get_skin_panel() -> SkinUnlockPanel:
	return _skin_panel
