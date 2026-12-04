class_name OutOfMovesPanel
extends Control
## Shown when the level's wrong moves are used up: how much of the board was
## freed, then watch a rewarded ad for one more move (only offered when an ad
## is ready), restart for free, or go home.

signal restart_requested
signal extra_move_requested
signal home_requested

const RESTART_ICON := preload("res://assets/icons/restart.svg")
const HOME_ICON := preload("res://assets/icons/home_solid.svg")
## The title says "so close" only from this much of the board freed.
const CLOSE_SHARE := 0.7

@onready var _card: PanelContainer = %Card
@onready var _title: MetalLabel = %Title
@onready var _progress: ArrowProgress = %Progress
@onready var _caption: Label = %Caption
@onready var _watch_button: WatchButton = %WatchButton
@onready var _restart_button: Button = %RestartButton


func _ready() -> void:
	hide()
	_card.add_theme_stylebox_override("panel", PopupStyle.card_box(Palette.GOLD))
	PopupStyle.soften_buttons(_card)
	PopupStyle.add_icon_label(_restart_button, RESTART_ICON, "Restart")
	PopupStyle.add_icon_label(%HomeButton as Button, HOME_ICON, "Home")
	# The key that just broke, small, on top of the card.
	var key := BrokenKeyIcon.new()
	key.name = "BrokenKey"
	key.custom_minimum_size = Vector2(0, 150)
	var content := _card.get_node("Content") as VBoxContainer
	content.add_child(key)
	content.move_child(key, 0)
	_watch_button.pressed.connect(extra_move_requested.emit)
	_restart_button.pressed.connect(restart_requested.emit)
	%HomeButton.pressed.connect(home_requested.emit)


## [param progress]: (arrows freed, arrows in the level).
func open(ad_available: bool, progress: Vector2i) -> void:
	var share := float(progress.x) / maxi(progress.y, 1)
	var left := progress.y - progress.x
	_title.text = "SO CLOSE!" if share >= CLOSE_SHARE else "OUT OF MOVES"
	_caption.text = "Only %d %s left to free" % [left, "arrow" if left == 1 else "arrows"] if share >= CLOSE_SHARE else "Look for arrows with a clear way out"
	_progress.show_progress(progress)
	_watch_button.offer(ad_available)
	PopupStyle.play_open(self, _card, _card.get_node("Content") as Container, null, _watch_button.get_shine())
	_title.play_glint(0.7, 0.3)


## The ad could not be shown: say so and leave Restart.
func show_ad_unavailable() -> void:
	_watch_button.visible = false
	_caption.text = "No ad is available right now. Restart and try again."


func close() -> void:
	PopupStyle.stop(null, _watch_button.get_shine())
	hide()


func get_watch_button() -> Button:
	return _watch_button


func get_restart_button() -> Button:
	return _restart_button
