class_name GameScreen
extends Control
## Gameplay: one level of the endless sequence, its counters, and the
## Pause / Level complete / Achievement overlays. Owns the play-state
## machine so overlapping actions (e.g. pausing during the completion) can't
## conflict.

signal home_requested
signal settings_requested
## The player chose USE IT on a newly earned arrow skin.
signal arrow_theme_chosen(theme_id: String)
## A Daily or Weekly puzzle was solved and the player is done with it.
signal challenge_finished

enum State { INTRO, PLAYING, PAUSED, OUT_OF_MOVES, COMPLETE, ACHIEVEMENT, ERROR }

const KEY_FULL := preload("res://assets/icons/key_full.svg")
const KEY_SPENT := preload("res://assets/icons/key_spent.svg")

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
var _hint_glow := HintGlow.new()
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
var _broken_key := BrokenKeyFx.new()
var _out_tween: Tween
@onready var _pause_panel: PausePanel = %PausePanel
@onready var _complete_panel: CompletePanel = %CompletePanel
@onready var _tip_label: Label = %TipLabel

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
var _pending_unlocks: Array[Dictionary] = []
var _release_streak := ReleaseStreak.new()
var _current_level: LevelData
var _master_released: bool = false
## Set while playing a Daily or Weekly puzzle (null for numbered levels).
var _challenge: ChallengeMode
## "New arrow skin" pop-up, shown after Level complete when points earn one.
var _skin_panel := SkinUnlockPanel.new()
## Arrow themes the last clear earned, still to show.
var _pending_skins: Array[Dictionary] = []
## What to do once all pending achievements have been shown.
var _after_achievements: Callable


func _ready() -> void:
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
	_board_view.spinners_turned.connect(_play_sound.bind(Feedback.Sound.SPINNER_TURN, 1.0))
	_board_view.ice_thawed.connect(func(_arrow: Arrow) -> void: _play_sound(Feedback.Sound.ICE_CRACK))
	_board_view.twins_released.connect(func(_first: Arrow, _second: Arrow) -> void: _play_sound(Feedback.Sound.TWINS_RELEASE))
	_board_view.stones_dropped.connect(func(_count: int) -> void: _play_sound(Feedback.Sound.BLOCKED, 0.55))
	_board_view.arrow_blocked.connect(_on_wrong_tap.unbind(2))
	_board_view.arrow_locked.connect(_on_locked_tap.unbind(2))
	_board_view.arrow_retapped.connect(_on_retap.unbind(1))
	_board_view.chain_broken.connect(_on_chain_broken.unbind(2))
	_board_view.board_cleared.connect(_on_board_cleared)
	_board_view.master_released.connect(func(_master: Arrow) -> void: _master_released = true)
	_twist_popup.dismissed.connect(_on_twist_popup_dismissed)
	_out_of_moves_panel.restart_requested.connect(restart)
	_out_of_moves_panel.home_requested.connect(home_requested.emit)
	_out_of_moves_panel.extra_move_requested.connect(_on_extra_move_requested)
	_board_view.intro_finished.connect(_on_board_intro_finished)
	_board_view.add_child(_hand)
	_board_view.resized.connect(func() -> void:
		if _hand.visible:
			_reposition_hand())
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


## [param achievements] and [param feedback] are optional so the screen can
## run on its own in tests.
func setup(levels: LevelSequence, progress: ProgressStore, achievements: AchievementTracker = null, feedback: Feedback = null, reduced_motion: bool = false, ads: RewardedAds = null) -> void:
	_ads = ads
	_levels = levels
	_progress = progress
	_achievements = achievements
	_feedback = feedback
	_skin_panel.set_feedback(feedback)
	_reduced_motion = reduced_motion
	_board_view.idle_animations = not reduced_motion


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


## Plays a Daily or Weekly puzzle: no move limit, its own texts and saving.
func play_challenge(mode: ChallengeMode, level: LevelData) -> void:
	_challenge = mode
	_load(level, mode.title(), mode.missing_message())


## True while playing a Daily or Weekly puzzle (not a numbered level).
func is_daily() -> bool:
	return _challenge != null


func get_challenge() -> ChallengeMode:
	return _challenge


func _load(level: LevelData, title: String, missing_message: String) -> void:
	_close_overlays()
	_wrong_taps = 0
	_chains_broken = 0
	_pending_unlocks.clear()
	_release_streak.reset()
	_master_released = false
	_level_title.text = title
	_hand.hide_hand()
	_hand_request += 1
	_hint_glow.stop()
	_guided_left = 0
	_tip_label.hide()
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
		_overline.add_theme_color_override("font_color", Palette.CORAL)
	else:
		_overline.remove_theme_color_override("font_color")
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
	_update_counters()
	_show_tip(level.tip if not is_daily() else "")
	_guided_left = level.guided_moves if not is_daily() else 0
	# Tutorial levels and the Daily challenge have no wrong-move limit.
	var limited := not is_daily() and _levels != null and _levels.is_generated(_level_number)
	_move_budget.reset(limited, _levels.moves_for(_level_number) if limited else WrongMoveBudget.DEFAULT_LIMIT)
	_update_moves()
	# The board always comes first; a twist pop-up (if any) rises over it once
	# the arrows have landed. Play starts when it is dismissed.
	_unseen_twists = _find_unseen_twists(level)
	_state = State.INTRO if (TwistPopup.is_needed(level) or not _unseen_twists.is_empty()) and not is_daily() else State.PLAYING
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


func _show_tip(tip: String) -> void:
	_tip_label.text = tip
	_tip_label.visible = not tip.is_empty()
	if _tip_label.visible and not _reduced_motion:
		_tip_label.modulate.a = 0.0
		create_tween().tween_property(_tip_label, "modulate:a", 1.0, 0.5).set_delay(0.4)
	else:
		_tip_label.modulate.a = 1.0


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
	return _tip_label.text if _tip_label.visible else ""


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
	if _skin_panel.visible:
		# Back on the new-skin pop-up means LATER.
		_show_next_achievement_or_continue()
		return true
	if _hint_offer.visible:
		_hint_offer.close()
		return true
	match _state:
		State.OUT_OF_MOVES:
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
## The player's hints (numbered levels only; Daily and Weekly stay pure).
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
	_play_sound(Feedback.Sound.BUTTON)


func get_hint_offer() -> HintOfferPanel:
	return _hint_offer


func _on_hint_video_requested() -> void:
	if _ads == null or not _ads.is_available():
		_hint_offer.show_unavailable()
		return
	_ads.finished.connect(_on_hint_video_finished, CONNECT_ONE_SHOT)
	_ads.show_ad()


## Only a fully watched video gives the hint, saved at once.
func _on_hint_video_finished(rewarded: bool) -> void:
	if not rewarded or _hints == null or not _hints.earn_from_ad():
		_hint_offer.show_unavailable()
		return
	_hint_offer.close()
	_play_sound(Feedback.Sound.UNLOCK)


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
	if _hints.get_hints() <= 0:
		_open_hint_offer()
		return
	var id := HintFinder.best_arrow(board)
	if id == -1:
		return
	_hints.use_hint()
	# The light leaves the hint bulb and travels to the arrow.
	var from: Variant = null
	if not _reduced_motion:
		from = _hint_button.get_global_rect().get_center() - _board_view.get_global_rect().position
		_flash_hint_button()
	_hint_glow.show_at(_board_view.cell_to_local(board.get_arrow(id).cell), _board_view.get_cell_size(), id, from)
	_play_sound(Feedback.Sound.UNLOCK)
	_update_hint_button()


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
	tween.parallel().tween_property(_hint_button, "modulate", Color.WHITE, 0.3)


func get_hint_button() -> Button:
	return _hint_button


func _update_hint_button() -> void:
	if _hint_button == null:
		return
	var available := _hints != null and not is_daily()
	_hint_button.visible = available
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
	_hint_glow.stop()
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


func _out_of_moves() -> void:
	_state = State.OUT_OF_MOVES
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
		_out_of_moves_panel.open(_ads != null and _ads.is_available(), _arrow_progress())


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


func get_broken_key() -> BrokenKeyFx:
	return _broken_key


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
	_move_budget.grant_extra(1)
	_out_of_moves_panel.close()
	_end_out_of_moves_moment()
	_board_view.input_locked = false
	_state = State.PLAYING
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
	if level == null or _progress == null or is_daily():
		return unseen
	for twist: String in level.twists:
		if not _progress.has_seen_twist(twist):
			unseen.append(twist)
	return unseen


## Explains the level's twist (its debut), or any twist met for the first
## time, then remembers them as seen.
func _open_twist_popup(level: LevelData) -> void:
	_twist_popup.open(level, _unseen_twists)
	if _progress != null:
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


func get_out_of_moves_panel() -> OutOfMovesPanel:
	return _out_of_moves_panel


func _on_chain_broken() -> void:
	_chains_broken += 1
	_play_sound(Feedback.Sound.CHAIN_BREAK)
	_update_counters()


func _on_board_cleared() -> void:
	_state = State.COMPLETE
	if is_daily():
		_challenge.record_solve(_wrong_taps)
	elif _progress != null:
		_points_earned = ProgressStore.POINTS_PER_LEVEL if _level_number > _progress.get_highest_completed_level() else 0
		var points_before := _progress.get_points()
		_progress.record_level_completed(_level_number)
		_pending_skins = ArrowTheme.newly_earned(points_before, _progress.get_points())
		_progress.record_stars(_level_number, ProgressStore.stars_for(_wrong_taps))
		if _hints != null:
			_hints.on_level_cleared(_level_number)
	var was_challenge := _current_level != null and _current_level.is_challenge and not is_daily()
	if _achievements != null:
		_pending_unlocks = _achievements.record_level_cleared(_chains_broken, _wrong_taps, was_challenge, _master_released, _progress.get_points() if _progress != null and not is_daily() else -1)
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
	if is_daily():
		_complete_panel.open_challenge(_challenge, _chains_broken, _wrong_taps)
	else:
		var upcoming := _levels.next_special_label(_level_number) if _levels != null else ""
		_complete_panel.open(_level_number, _chains_broken, _wrong_taps, was_challenge, _master_released, ProgressStore.stars_for(_wrong_taps), upcoming, _points_earned, _progress.get_points() if _progress != null else -1)


## Points the last clear earned (first clears only).
var _points_earned: int = 0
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
	_after_achievements = action
	_show_next_achievement_or_continue()


func _show_next_achievement_or_continue() -> void:
	# A stray tap after the follow-up already ran (e.g. a double tap) is ignored.
	if not _after_achievements.is_valid():
		return
	# A newly earned arrow skin comes first, then any achievements.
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
	var caption := "HOME"
	if _after_achievements == play_next_level:
		caption = "LEVEL %d" % (_level_number + 1)
	elif _after_achievements == restart:
		caption = "RETRY LEVEL %d" % _level_number
	if is_daily():
		caption = _challenge.done_label() if _after_achievements != home_requested.emit else "HOME"
	_achievement_panel.open(_pending_unlocks.pop_front(), _achievements, caption)
	_play_sound(Feedback.Sound.UNLOCK)


func _update_counters() -> void:
	var board := _board_view.get_board()
	_arrows_label.text = str(board.arrow_count() if board != null else 0)
	_locks_label.text = str(_count_locked(board) if board != null else 0)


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
	_achievement_panel.close()
	_skin_panel.close()


func _show_error(message: String) -> void:
	_state = State.ERROR
	_board_view.set_board(null)
	_overline.text = ""
	_message.text = message
	_message.show()
	_locks_group.hide()
	_locks_divider.hide()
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
	_play_sound(Feedback.Sound.BUTTON)
	arrow_theme_chosen.emit(theme_id)
	_show_next_achievement_or_continue()


func get_skin_panel() -> SkinUnlockPanel:
	return _skin_panel
