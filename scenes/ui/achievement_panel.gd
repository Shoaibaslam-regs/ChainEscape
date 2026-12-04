class_name AchievementPanel
extends Control
## "Achievement unlocked": the medal lands with a burst of confetti, its name
## and metal, the profile frame it rewards (if any), then the medals the
## player is closest to. Shown after Level complete, only when something
## unlocked.

signal continue_requested

const NEXT_COUNT := 2
## When the medal lands and the confetti flies.
const LAND_AT := 0.3
## By tier: 1 bronze, 2 silver, 3 gold.
const TIER_NAMES: Array[String] = ["", "BRONZE MEDAL", "SILVER MEDAL", "GOLD MEDAL"]
const TIER_COLORS: Array[Color] = [Color.WHITE, Color("C9803F"), Color("9AA6B8"), Color("E8B04A")]

@onready var _badge: TextureRect = %Badge
@onready var _title: MetalLabel = %Title
@onready var _description: Label = %Description
@onready var _tier_chip: PanelContainer = %TierChip
@onready var _tier_label: Label = %TierLabel
@onready var _frame_card: PanelContainer = %FrameCard
@onready var _next_card: PanelContainer = %NextCard
@onready var _next_list: VBoxContainer = %NextList
@onready var _continue_label: Label = %ContinueLevelLabel
@onready var _continue_button: Button = %ContinueButton
var _rays: CelebrationFx
var _shine: ShineSweep


func _ready() -> void:
	hide()
	_continue_button.pressed.connect(continue_requested.emit)
	PopupStyle.style_primary(_continue_button)
	# Just above the screen's own background.
	_rays = PopupStyle.add_rays(self, get_child(0) as Control)
	_shine = PopupStyle.add_shine(_continue_button)
	_next_card.add_theme_stylebox_override("panel", PopupStyle.soft_box())
	var reward := PopupStyle.soft_box()
	reward.border_color = Palette.GOLD
	reward.set_border_width_all(3)
	reward.content_margin_top = 12
	reward.content_margin_bottom = 12
	_frame_card.add_theme_stylebox_override("panel", reward)


## [param continue_caption] is the small line under CONTINUE, e.g. "LEVEL 28".
func open(definition: Dictionary, tracker: AchievementTracker, continue_caption: String) -> void:
	_badge.texture = MedalView.texture_of(definition["id"])
	_title.text = String(definition["title"]).to_upper()
	# The reward has its own card.
	_description.text = String(definition["description"]).get_slice(". Reward", 0)
	_continue_label.text = continue_caption
	_show_tier(definition["tier"])
	_frame_card.visible = definition.has("frame")
	if definition.has("frame"):
		var frame := FrameCatalog.find(definition["frame"])
		(%FramePicture as TextureRect).texture = load(frame["texture"])
		(%FrameName as Label).text = "%s frame" % frame["name"]
	_show_next(definition, tracker)

	var layout := _badge.get_parent() as Container
	var tween := PopupStyle.play_open(self, layout, layout, null, _shine)
	# The medal drops in large and lands with a flash and confetti.
	_badge.pivot_offset = _badge.size * 0.5
	_badge.scale = Vector2.ONE * 1.7
	tween.tween_property(_badge, "scale", Vector2.ONE, LAND_AT + 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_rays.clear()
	tween.tween_callback(func() -> void: _rays.focus = _badge_center()).set_delay(0.05)
	tween.tween_property(_rays, "rays", 1.0, 0.6).set_delay(0.1)
	tween.tween_callback(func() -> void:
		_rays.sparkle(_badge_center())
		_rays.burst(_badge_center(), 110, 2000.0)).set_delay(LAND_AT)
	_title.play_glint(0.7, 0.4)


func close() -> void:
	PopupStyle.stop(_rays, _shine)
	hide()


func get_title_text() -> String:
	return _title.text


func get_continue_button() -> Button:
	return _continue_button


func _badge_center() -> Vector2:
	return _badge.get_global_rect().get_center() - _rays.get_global_rect().position


func _show_tier(tier: int) -> void:
	var chip := StyleBoxFlat.new()
	chip.bg_color = TIER_COLORS[tier]
	chip.set_corner_radius_all(26)
	chip.content_margin_left = 28
	chip.content_margin_right = 28
	chip.content_margin_top = 4
	chip.content_margin_bottom = 4
	_tier_chip.add_theme_stylebox_override("panel", chip)
	_tier_label.text = TIER_NAMES[tier]
	_tier_label.add_theme_color_override("font_color", Color("241803"))


## The next medal of the same kind first, then the closest others.
func _show_next(definition: Dictionary, tracker: AchievementTracker) -> void:
	for child: Node in _next_list.get_children():
		child.queue_free()
	var upcoming: Array[Dictionary] = []
	var next := tracker.next_tier(definition)
	if not next.is_empty():
		upcoming.append(next)
	for other: Dictionary in tracker.closest_locked(NEXT_COUNT + 1):
		if other["stat"] != definition["stat"]:
			upcoming.append(other)
	_next_card.visible = not upcoming.is_empty()
	(%MedalCount as Label).text = "%d / %d" % [tracker.unlocked_count(), AchievementTracker.DEFINITIONS.size()]
	for other: Dictionary in upcoming.slice(0, NEXT_COUNT):
		_next_list.add_child(_make_row(other, tracker))


func _make_row(definition: Dictionary, tracker: AchievementTracker) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.add_child(MedalView.create(definition["id"], false, 84))
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 6)
	row.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var name_label := Label.new()
	name_label.text = definition["title"]
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_override("font", GameTheme.font(800))
	name_label.add_theme_font_size_override("font_size", 28)
	header.add_child(name_label)
	var count_label := Label.new()
	count_label.theme_type_variation = &"CaptionLabel"
	count_label.add_theme_font_size_override("font_size", 25)
	var goal: int = definition["goal"]
	count_label.text = "%s / %s" % [SkinUnlockPanel._thousands(mini(tracker.get_stat(definition["stat"]), goal)), SkinUnlockPanel._thousands(goal)]
	header.add_child(count_label)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 14)
	bar.show_percentage = false
	bar.value = tracker.get_progress(definition) * 100.0
	column.add_child(bar)
	return row
