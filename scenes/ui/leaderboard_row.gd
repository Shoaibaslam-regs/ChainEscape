class_name LeaderboardRow
extends Button
## One place of the leaderboard's list: rank, look, country over the name,
## points and places climbed. A handful of rows serve the whole list.

const HEIGHT := 52.0
const WIDTH := 362.0

var player: Dictionary = {}

var _card := Panel.new()
var _disc := Panel.new()
var _look := PlayerLook.new()
var _words := Control.new()


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	# Drags go on to the list.
	mouse_filter = Control.MOUSE_FILTER_PASS
	DesignKit.dress(self, StyleBoxEmpty.new())
	size = Vector2(WIDTH, HEIGHT) * DesignKit.K
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	DesignKit.place(_card, 0, 0, WIDTH, HEIGHT, self)
	_disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_disc.add_theme_stylebox_override("panel", DesignKit.box(LeaderboardKit.RANK_DISC, Color.TRANSPARENT, 16))
	DesignKit.place(_disc, 11, 10, 32, 32, self)
	DesignKit.place(_look, 52, 2, 48, 48, self)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	DesignKit.place(_words, 0, 0, WIDTH, HEIGHT, self)
	LeaderboardKit.press_feel(self, _card)


## [param badge]: with the small badge of the player's tier.
func show_player(p_player: Dictionary, badge: bool = true) -> void:
	player = p_player
	var mine: bool = player.get("me", false)
	_card.add_theme_stylebox_override("panel", DesignKit.box(LeaderboardKit.CHIP if mine else LeaderboardKit.CARD, Color("E8B04C") if mine else LeaderboardKit.LINE, 17, 1.5 if mine else 1.0))
	_look.dress(String(player["avatar"]), String(player["frame"]), player)
	for old: Node in _words.get_children():
		_words.remove_child(old)
		old.queue_free()
	LeaderboardKit.fitted(str(int(player["rank"])), 800, 15, 10, LeaderboardKit.GOLD_TEXT, 12, 10, 30, 32, _words)
	LeaderboardKit.country(String(player["country"]), 12, LeaderboardKit.SOFT, 111, 5, 132 if badge else 150, _words, false)
	if NamePlate.exists(String(player["plate"])):
		LeaderboardKit.name_plate(player, 109, 24, 108, 23, _words, LeaderboardKit.INK)
	else:
		LeaderboardKit.name_plate(player, 111, 24, 132, 23, _words, LeaderboardKit.INK, false)
	var move := int(player.get("move", 0))
	if badge:
		DesignKit.place(Tiers.shine(DesignKit.picture(Tiers.small_badge(int(player.get("tier", 0)))), int(player.get("tier", 0))), 245.5, 12.5, 27, 27, _words).name = "TierBadge"
	LeaderboardKit.fitted(LeaderboardKit.points_text(int(player["points"])), 800, 15, 10, LeaderboardKit.INK, 274, 6, 77, 24, _words, HORIZONTAL_ALIGNMENT_RIGHT)
	var climbed := "–" if move == 0 else "▲ %d" % move if move > 0 else "▼ %d" % -move
	LeaderboardKit.text(climbed, 700, 11, LeaderboardKit.FAINT if move == 0 else LeaderboardKit.UP if move > 0 else LeaderboardKit.DOWN, 280, 30, 71, 16, _words, HORIZONTAL_ALIGNMENT_RIGHT)
