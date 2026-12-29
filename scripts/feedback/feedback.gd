class_name Feedback
extends Node
## Plays sound effects and vibration, respecting the player's settings.
## Created once by Main and handed to the screens that need it.

enum Sound { EXIT, BLOCKED, CHAIN_BREAK, UNLOCK, LEVEL_COMPLETE, BUTTON, LEVEL_START, PRAISE, LINK_JOIN, SPLASH_RISE, CHAIN_SLIDE, LOCK_SNAP, TITLE_CHIME, SPINNER_TURN, ICE_CRACK, TWINS_RELEASE, TWIST_ARRIVE, BOMB_TICK, BOMB_DEFUSE, BOMB_EXPLODE, FIRE_CATCH, FIRE_OUT, FIRE_WARNING, CHEST_OPEN, PURCHASE, TICK, COIN_LAND, GEM_LAND, COIN_TICK, COIN_SPEND, COLLECT, NOTICE, CROWN_EARNED, STREAK_SAVED, TWIST_NEW, EQUIP, COIN_POP, GEM_POP }

const STREAMS: Dictionary[Sound, AudioStream] = {
	Sound.EXIT: preload("res://assets/audio/exit.wav"),
	Sound.BLOCKED: preload("res://assets/audio/blocked.wav"),
	Sound.CHAIN_BREAK: preload("res://assets/audio/chain_break.wav"),
	Sound.UNLOCK: preload("res://assets/audio/unlock.wav"),
	Sound.LEVEL_COMPLETE: preload("res://assets/audio/level_complete.wav"),
	# Button taps: a soft kalimba pluck (art_sources/click_sounds/make_v3.py,
	# F, chosen 2026-12-26); switches, tabs and small picks tick (make.py).
	Sound.BUTTON: preload("res://assets/audio/button.wav"),
	Sound.TICK: preload("res://assets/audio/tick.wav"),
	Sound.LEVEL_START: preload("res://assets/audio/level_start.wav"),
	Sound.PRAISE: preload("res://assets/audio/praise.wav"),
	Sound.LINK_JOIN: preload("res://assets/audio/link_join.wav"),
	Sound.SPLASH_RISE: preload("res://assets/audio/splash_rise.wav"),
	Sound.CHAIN_SLIDE: preload("res://assets/audio/chain_slide.wav"),
	Sound.LOCK_SNAP: preload("res://assets/audio/lock_snap.wav"),
	Sound.TITLE_CHIME: preload("res://assets/audio/title_chime.wav"),
	Sound.SPINNER_TURN: preload("res://assets/audio/spinner_turn.wav"),
	Sound.ICE_CRACK: preload("res://assets/audio/ice_crack.wav"),
	Sound.TWINS_RELEASE: preload("res://assets/audio/twins_release.wav"),
	Sound.BOMB_TICK: preload("res://assets/audio/bomb_tick.wav"),
	Sound.BOMB_DEFUSE: preload("res://assets/audio/bomb_defuse.wav"),
	Sound.BOMB_EXPLODE: preload("res://assets/audio/bomb_explode.wav"),
	Sound.FIRE_CATCH: preload("res://assets/audio/fire_catch.wav"),
	Sound.FIRE_OUT: preload("res://assets/audio/fire_out.wav"),
	Sound.FIRE_WARNING: preload("res://assets/audio/fire_warning.wav"),
	# The Vault chest opening, in step with its animation
	# (tools/generate_chest_sound.py).
	Sound.CHEST_OPEN: preload("res://assets/audio/chest_open.wav"),
	# A Shop item bought: two soft paper poppers, the paper rustling down and
	# an airy shimmer (art_sources/purchase_sounds/make.py, sound A).
	Sound.PURCHASE: preload("res://assets/audio/purchase.wav"),
	# Coins and diamonds (art_sources/coin_sounds/make.py, approved
	# 2026-12-29): a coin or diamond landing in its counter (pitch rising coin
	# by coin), the level card's coins counting up, coins spent, the daily
	# gift collected, and a soft knock for "not enough" and short messages.
	Sound.COIN_LAND: preload("res://assets/audio/coin_land.wav"),
	Sound.GEM_LAND: preload("res://assets/audio/gem_land.wav"),
	Sound.COIN_TICK: preload("res://assets/audio/coin_tick.wav"),
	Sound.COIN_SPEND: preload("res://assets/audio/coin_spend.wav"),
	Sound.COLLECT: preload("res://assets/audio/collect.wav"),
	Sound.NOTICE: preload("res://assets/audio/notice.wav"),
	# The Daily 100-day Crown page, a Streak Freeze used, a new twist's
	# card and something put on in Customize (art_sources/coin_sounds/
	# make_more.py, approved 2026-12-29).
	Sound.CROWN_EARNED: preload("res://assets/audio/crown_earned.wav"),
	Sound.STREAK_SAVED: preload("res://assets/audio/streak_saved.wav"),
	Sound.TWIST_NEW: preload("res://assets/audio/twist_new.wav"),
	Sound.EQUIP: preload("res://assets/audio/equip.wav"),
	# Coins or diamonds popping out where they are won, before they fly to
	# the counter (so the start of a flight is heard, not only the landings).
	Sound.COIN_POP: preload("res://assets/audio/coin_pop.wav"),
	Sound.GEM_POP: preload("res://assets/audio/gem_pop.wav"),
}
## The premium themes' own level start and twist arrival sounds
## (tools/generate_theme_sounds.py, generate_ember_sounds.py). Arrows leave with the same sound in
## every theme (the user's choice), and other themes have no twist sound.
const THEME_STREAMS: Dictionary[String, Dictionary] = {
	"ruby": {
		Sound.LEVEL_START: preload("res://assets/audio/ruby_start.wav"),
		Sound.TWIST_ARRIVE: preload("res://assets/audio/ruby_twist.wav"),
	},
	"onyx": {
		Sound.LEVEL_START: preload("res://assets/audio/onyx_start.wav"),
		Sound.TWIST_ARRIVE: preload("res://assets/audio/onyx_twist.wav"),
	},
	"ember_forge": {
		Sound.LEVEL_START: preload("res://assets/audio/ember_start.wav"),
		Sound.TWIST_ARRIVE: preload("res://assets/audio/ember_twist.wav"),
	},
	"snowflake": {
		Sound.LEVEL_START: preload("res://assets/audio/snowflake_start.wav"),
		Sound.TWIST_ARRIVE: preload("res://assets/audio/snowflake_twist.wav"),
	},
}
## The premium chains' own breaks: [the chain, the lock]. Real recordings,
## timed to PremiumChain's animations and levelled to stay light
## (art_sources/chain_sounds/make7.py, install.py).
const BREAK_STREAMS: Dictionary[String, Array] = {
	ChainSkin.BUTTERFLY: [preload("res://assets/audio/break_butterfly_chain.wav"), preload("res://assets/audio/break_butterfly_lock.wav")],
	ChainSkin.PHOENIX: [preload("res://assets/audio/break_phoenix_chain.wav"), preload("res://assets/audio/break_phoenix_lock.wav")],
	ChainSkin.ECLIPSE: [preload("res://assets/audio/break_eclipse_chain.wav"), preload("res://assets/audio/break_eclipse_lock.wav")],
	ChainSkin.INFERNO: [preload("res://assets/audio/break_inferno_chain.wav"), preload("res://assets/audio/break_inferno_lock.wav")],
}
## They last up to two seconds, so they have voices of their own: quick taps
## never cut them, or the other sounds, off.
const BREAK_VOICES := 4
## Each break still sounding makes the next one this much softer.
const BREAK_SOFTER_DB := -4.0
## Several chains broken by one arrow sound once.
const BREAK_GAP_MS := 80
## Sounds that repeat quickly get a small random pitch change each time so a
## run of taps doesn't sound mechanical.
const PITCH_VARIATION: Dictionary[Sound, float] = {
	Sound.CHAIN_BREAK: 0.04,
	Sound.SPINNER_TURN: 0.05,
}
## Enough voices for quick taps to overlap without cutting each other off.
const VOICE_COUNT := 8
## Two clicks closer than this are one tap: the second stays silent.
const CLICK_GAP_MS := 120

var _last_click_msec := -100000
## Settings → Click (inside Sound effects: both must be on).
var button_sounds_enabled := true

var sound_enabled: bool = true
var vibration_enabled: bool = true
## The arrow theme in play (see THEME_STREAMS).
var arrow_theme: String = ""

var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
## Last sound and pitch requested, for tests.
var last_sound: int = -1
var last_pitch: float = 1.0
## Last premium break played, for tests: "style chain" or "style lock".
var last_break: String = ""
var _break_voices: Array[AudioStreamPlayer] = []
var _break_times: Dictionary[String, int] = {}
## The sound of a tier show; loaded only when one is played.
var last_tier: String = ""
var _tier_voice := AudioStreamPlayer.new()
var _tier_fade: Tween


func _ready() -> void:
	for index: int in VOICE_COUNT:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	for index: int in BREAK_VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_break_voices.append(voice)
	add_child(_tier_voice)
	_tier_voice.finished.connect(func() -> void: _tier_voice.stream = null)


## Stop every voice before going away so the audio server releases its
## playbacks cleanly (e.g. leaving the game while a sound is still playing).
func _exit_tree() -> void:
	for voice: AudioStreamPlayer in _voices + _break_voices + [_tier_voice]:
		voice.stop()
		# Let go of the sound too, so nothing is still in use when the app closes.
		voice.stream = null


func apply_settings(settings: SettingsStore) -> void:
	sound_enabled = settings.sound_enabled
	vibration_enabled = settings.vibration_enabled
	button_sounds_enabled = settings.button_sounds_enabled


## The pitch of the [param index]th of [param count] coins landing: a
## gentle rise, about a fifth over the whole flight.
static func rise(index: int, count: int) -> float:
	return pow(2.0, 7.0 * index / maxf(count - 1, 1) / 12.0)


## Plays [param sound]. [param pitch] scales it (the release sound climbs a
## scale during quick streaks); some sounds also get a little random variation.
func play(sound: Sound, pitch: float = 1.0) -> void:
	var stream := stream_for(sound)
	if not sound_enabled or _voices.is_empty() or stream == null:
		return
	# One tap clicks once, even when the button and its screen both ask.
	if sound == Sound.BUTTON or sound == Sound.TICK:
		if not button_sounds_enabled:
			return
		var now := Time.get_ticks_msec()
		if now - _last_click_msec < CLICK_GAP_MS:
			return
		_last_click_msec = now
	var variation: float = PITCH_VARIATION.get(sound, 0.0)
	last_sound = sound
	last_pitch = pitch
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	voice.stream = stream
	voice.pitch_scale = pitch * (1.0 + randf_range(-variation, variation))
	voice.play()


## A premium chain of [param style], or its lock, breaks.
func play_break(style: String, is_lock: bool) -> void:
	if not sound_enabled or _break_voices.is_empty() or not BREAK_STREAMS.has(style):
		return
	var id := "%s %s" % [style, "lock" if is_lock else "chain"]
	var now := Time.get_ticks_msec()
	if _break_times.has(id) and now - _break_times[id] < BREAK_GAP_MS:
		return
	_break_times[id] = now
	last_break = id
	# The voice that is free, or else the one that has played longest.
	var voice := _break_voices[0]
	var busy := 0
	for other: AudioStreamPlayer in _break_voices:
		if other.playing:
			busy += 1
		if voice.playing and (not other.playing or other.get_playback_position() > voice.get_playback_position()):
			voice = other
	voice.stream = BREAK_STREAMS[style][1 if is_lock else 0]
	voice.volume_db = BREAK_SOFTER_DB * busy
	voice.play()


## Falling back a tier: one soft sound for every tier (assets/audio/tier_down.wav).
const TIER_DOWN := "down"


## Moving up to a tier ([param id] of Tiers.IDS), or falling back
## (TIER_DOWN); timed to TierMoveShow.
func play_tier(id: String) -> void:
	var path := "res://assets/audio/tier_%s.wav" % id
	if not sound_enabled or not ResourceLoader.exists(path):
		return
	if _tier_fade != null:
		_tier_fade.kill()
	last_tier = id
	_tier_voice.stream = load(path)
	_tier_voice.volume_db = 0.0
	_tier_voice.play()


## The Sovereign Crown's Shop reveal: one stereo track in step with the
## whole show (tools/generate_crown_reveal_sound.py). On the long voice, so
## taps during it do not cut it; fade_tier() ends it if the show is left.
const CROWN_REVEAL := preload("res://assets/audio/crown_reveal.wav")
var crown_reveal_played := false


func play_crown_reveal() -> void:
	crown_reveal_played = true
	if not sound_enabled:
		return
	if _tier_fade != null:
		_tier_fade.kill()
	_tier_voice.stream = CROWN_REVEAL
	_tier_voice.volume_db = 0.0
	_tier_voice.play()


func is_tier_sounding() -> bool:
	return _tier_voice.playing


## The show was skipped or left: its sound goes softly with it.
func fade_tier() -> void:
	if not _tier_voice.playing:
		return
	if _tier_fade != null:
		_tier_fade.kill()
	_tier_fade = create_tween()
	_tier_fade.tween_property(_tier_voice, "volume_db", -50.0, 0.45)
	_tier_fade.tween_callback(func() -> void:
		_tier_voice.stop()
		_tier_voice.stream = null)


## The theme's own sound if it has one, else the usual one (null: silent).
func stream_for(sound: Sound) -> AudioStream:
	var themed: Dictionary = THEME_STREAMS.get(arrow_theme, {})
	return themed.get(sound, STREAMS.get(sound))


## Short haptic pulse on phones; does nothing on desktop.
func vibrate(duration_ms: int) -> void:
	if vibration_enabled and OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms)
