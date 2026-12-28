class_name RewardedAds
extends Node
## Interface for rewarded video ads ("watch an ad to get one move").
## The game only talks to this class; the real ad network plugs in behind it
## in the monetisation phase (it needs an SDK, consent and privacy work).
##
## This base implementation is the development stand-in: in debug builds it
## pretends an ad was watched after a short delay so the flow can be tested;
## in release builds it reports no ads available, and the game hides the
## button.

signal finished(rewarded: bool)

## Simulated ad length in debug builds.
const DEBUG_AD_SECONDS := 0.4

## The two kinds the check-in uses: a short rewarded ad (days 1-6, a
## "rewarded interstitial" in AdMob) and a full rewarded video (day 7).
enum Kind { SHORT, VIDEO }
## How long the stand-in shows on screen, by kind (debug builds with a
## display; tests use DEBUG_AD_SECONDS and no picture).
const STAND_IN_SECONDS := {Kind.SHORT: 3, Kind.VIDEO: 5}

var _showing: bool = false


func is_available() -> bool:
	return OS.is_debug_build()


## Shows an ad; emits [signal finished] with whether the reward was earned.
func show_ad() -> void:
	if _showing:
		return
	if not is_available():
		finished.emit(false)
		return
	_showing = true
	await get_tree().create_timer(DEBUG_AD_SECONDS).timeout
	_showing = false
	finished.emit(true)


## Shows an ad of [param kind] (Kind); emits [signal finished] with whether
## the reward was earned. Until the ad network is in, debug builds show a
## plain "Test ad" screen counting down.
func show_ad_of(kind: int) -> void:
	if _showing:
		return
	if not is_available():
		finished.emit(false)
		return
	if DisplayServer.get_name() == "headless":
		show_ad()
		return
	_showing = true
	var layer := CanvasLayer.new()
	layer.name = "TestAd"
	layer.layer = 120
	add_child(layer)
	var back := ColorRect.new()
	back.color = Color("0B0E1A")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(back)
	var words := Label.new()
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.add_theme_font_override("font", GameTheme.font(800))
	words.add_theme_font_size_override("font_size", 40)
	words.add_theme_color_override("font_color", Color.WHITE)
	back.add_child(words)
	var title := "TEST VIDEO AD" if kind == Kind.VIDEO else "TEST AD"
	var left: int = STAND_IN_SECONDS.get(kind, 3)
	while left > 0:
		words.text = "%s\n\nReward in %d" % [title, left]
		FramePacer.wake(1.1)
		await get_tree().create_timer(1.0).timeout
		left -= 1
	layer.queue_free()
	_showing = false
	finished.emit(true)
