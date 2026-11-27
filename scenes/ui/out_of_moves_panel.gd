class_name OutOfMovesPanel
extends Control
## Shown when the level's wrong moves are used up: restart for free, or
## watch a rewarded ad for one more move (only offered when an ad is ready).

signal restart_requested
signal extra_move_requested
signal home_requested

@onready var _card: PanelContainer = %Card
@onready var _caption: Label = %Caption
@onready var _watch_button: Button = %WatchButton
@onready var _restart_button: Button = %RestartButton
var _rays: CelebrationFx
var _shine: ShineSweep


func _ready() -> void:
	hide()
	_card.add_theme_stylebox_override("panel", PopupStyle.card_box(Palette.GOLD))
	PopupStyle.soften_buttons(_card)
	_rays = PopupStyle.add_rays(self, $Dim)
	_shine = PopupStyle.add_shine(_watch_button)
	# The padlock that just slammed shut, small, on top of the card.
	var lock := PadlockIcon.new()
	lock.name = "Padlock"
	lock.custom_minimum_size = Vector2(0, 120)
	var content := _card.get_node("Content") as VBoxContainer
	content.add_child(lock)
	content.move_child(lock, 0)
	_watch_button.pressed.connect(_on_watch)
	_restart_button.pressed.connect(restart_requested.emit)
	%HomeButton.pressed.connect(home_requested.emit)


func open(limit: int, ad_available: bool) -> void:
	_caption.text = "You used all %d wrong moves on this level." % limit
	_watch_button.visible = ad_available
	_watch_button.disabled = false
	_watch_button.text = "WATCH AD · +1 MOVE"
	PopupStyle.play_open(self, _card, _card.get_node("Content") as Container, _rays, _shine)


## The ad could not be shown: say so and leave Restart.
func show_ad_unavailable() -> void:
	_watch_button.visible = false
	_caption.text = "No ad is available right now. Restart and try again."


func close() -> void:
	PopupStyle.stop(_rays, _shine)
	hide()


func get_watch_button() -> Button:
	return _watch_button


func get_restart_button() -> Button:
	return _restart_button


func _on_watch() -> void:
	_watch_button.disabled = true
	_watch_button.text = "LOADING AD…"
	extra_move_requested.emit()
