class_name SovereignFrame
extends Control
## The Sovereign Crown (Mythic) avatar frame, played from the artist's pack
## (art_sources/sovereign/original_pack, spec.json), packed into sheets by
## art_sources/sovereign (make_sheets.py, pack_sheets.gd):
## - idle, always on while visible: 01 golden energy flow (4 s), 02 crown
##   glow (2 s), 03 gemstone shimmer (3 s), 05 magical particles (4 s), all
##   24 fps loops added over the frame, and 04 metallic reflection (2 s) once
##   every 6-10 s;
## - [method play_reveal]: 06 legendary reveal, all 72 frames once after a
##   purchase, retimed to [constant REVEAL_SECONDS]: it eases in (light seed,
##   golden ring), runs the crown flare at about normal speed, then eases out
##   in slow motion (gems, reflection). Neighbouring frames cross-fade so the
##   slow parts stay smooth. The avatar sits in the frame's square opening
##   on dark velvet.

signal revealed

const FPS := 24.0
const FRAME := preload("res://assets/frames/sovereign/frame.png")
const DIR := "res://assets/frames/sovereign/"
## The square opening on the 1400 canvas: (300, 362), 800 across, corner 40.
const OPENING := Rect2(300.0 / 1400.0, 362.0 / 1400.0, 800.0 / 1400.0, 800.0 / 1400.0)
const OPENING_CORNER := 40.0 / 1400.0
## The round avatar fills this much of the opening.
const AVATAR_SHARE := 0.84
const VELVET := Color("1A1014")
## Sheet layout per sequence (printed by make_sheets.py). box: where the
## sequence draws, in 0..1 of the canvas.
const SHEETS: Dictionary[String, Dictionary] = {
	"01_golden_energy_flow": {"frames": 96, "cols": 17, "per_sheet": 289, "cell": Vector2(232, 232), "box": Rect2(0.1807, 0.225, 0.6386, 0.6386), "sheets": ["01_golden_energy_flow_0.res"]},
	"02_crown_glow": {"frames": 48, "cols": 21, "per_sheet": 1008, "cell": Vector2(194, 84), "box": Rect2(0.2329, 0.0, 0.5343, 0.2321), "sheets": ["02_crown_glow_0.res"]},
	"03_gemstone_shimmer": {"frames": 72, "cols": 11, "per_sheet": 121, "cell": Vector2(364, 364), "box": Rect2(0.0, 0.0, 1.0, 1.0), "sheets": ["03_gemstone_shimmer_0.res"]},
	"04_metallic_reflection": {"frames": 48, "cols": 14, "per_sheet": 154, "cell": Vector2(283, 356), "box": Rect2(0.1107, 0.0079, 0.7786, 0.9786), "sheets": ["04_metallic_reflection_0.res"]},
	"05_magical_particles": {"frames": 96, "cols": 11, "per_sheet": 121, "cell": Vector2(342, 343), "box": Rect2(0.0321, 0.0579, 0.9407, 0.9421), "sheets": ["05_magical_particles_0.res"]},
	"06_legendary_reveal": {"frames": 72, "cols": 8, "per_sheet": 64, "cell": Vector2(504, 504), "box": Rect2(0.0, 0.0, 1.0, 1.0), "sheets": ["06_legendary_reveal_0.res", "06_legendary_reveal_1.res"]},
}
const LOOPS: Array[String] = ["01_golden_energy_flow", "02_crown_glow", "03_gemstone_shimmer", "05_magical_particles"]
const REFLECTION := "04_metallic_reflection"
const REVEAL := "06_legendary_reveal"
## Reveal frame where the frame has formed (1.0 s): the avatar fades in.
const AVATAR_IN_FRAME := 24
## Length of the retimed reveal.
const REVEAL_SECONDS := 5.0
## The reveal's ease: an ease-in square up to EASE_SPLIT of the time, then an
## ease-out cube to the end (both meet with the same speed).
const EASE_SPLIT := 0.3
## The Shop's cinematic reveal (after buying the crown): the artist's 72
## frames at their own speed (24 fps, no slow motion); the Shop adds the
## summoning before it and the impact on the crown's flare.
const CINEMATIC_SECONDS := 3.0
const CINEMATIC_SPLIT := 1.0
const CINEMATIC_POWER := 1.0
## The frame where the crown flares (brightest): the Shop's impact.
const FLARE_FRAME := 46

## The idle sheets, kept once loaded: Home, Profile and Customize all wear
## the crown, and reloading them on each screen would stutter (45 MB, kept
## for the whole session).
static var _kept: Dictionary[String, Array] = {}

## False draws only the frame and its light: the avatar is someone else's
## (AnimatedFrame, worn over a badge).
var shows_avatar := true:
	set(value):
		shows_avatar = value
		_velvet.visible = value
		_avatar.visible = value

## True loads the idle sheets in the background, the still frame showing
## meanwhile (a screen must not stall for them).
var load_in_background := false
var _waiting := false

## False keeps the frame still (reduced motion).
var animate := true:
	set(value):
		animate = value
		if is_node_ready() and _reveal_time < 0.0:
			_start_idle()

var _velvet := Panel.new()
var _avatar := TextureRect.new()
var _frame := TextureRect.new()
var _layers: Dictionary[String, TextureRect] = {}
var _sheets: Dictionary[String, Array] = {}
var _time := 0.0
var _reflection_at := 0.0
var _reflection_wait := 7.0
var _reveal_time := -1.0
## This crown's reveal: its length, and its ease (see reveal_ease).
var reveal_seconds := REVEAL_SECONDS
var reveal_split := EASE_SPLIT
var reveal_power := 2.0
## The next reveal frame, faded in over the current one.
var _reveal_next := TextureRect.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velvet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_velvet)
	_avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_avatar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_avatar)
	_frame.texture = FRAME
	_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for sequence: String in LOOPS + [REFLECTION, REVEAL]:
		var layer := TextureRect.new()
		layer.name = sequence
		layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		layer.stretch_mode = TextureRect.STRETCH_SCALE
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.texture = AtlasTexture.new()
		if sequence != REVEAL:
			layer.material = add
		layer.visible = false
		add_child(layer)
		_layers[sequence] = layer
	_reveal_next.name = REVEAL + "_next"
	_reveal_next.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_reveal_next.stretch_mode = TextureRect.STRETCH_SCALE
	_reveal_next.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_reveal_next.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reveal_next.texture = AtlasTexture.new()
	_reveal_next.visible = false
	add_child(_reveal_next)
	resized.connect(_layout)


func _ready() -> void:
	_reflection_wait = randf_range(6.0, 10.0)
	_layout()
	_start_idle()


## Shows [param avatar_id] (AvatarCatalog) in the opening.
func set_avatar(avatar_id: String) -> void:
	AvatarCatalog.apply_to(_avatar, avatar_id)


## The cinematic reveal (the Shop's, after a purchase): real speed.
func use_cinematic() -> SovereignFrame:
	reveal_seconds = CINEMATIC_SECONDS
	reveal_split = CINEMATIC_SPLIT
	reveal_power = CINEMATIC_POWER
	return self


## Plays the legendary reveal once ([constant REVEAL_SECONDS]), then the
## idle loops.
func play_reveal() -> void:
	if not animate:
		revealed.emit.call_deferred()
		return
	FramePacer.wake(reveal_seconds + 1.0)
	_load(REVEAL)
	for sequence: String in LOOPS + [REFLECTION]:
		_layers[sequence].visible = false
	_frame.visible = false
	_velvet.modulate.a = 0.0
	_avatar.modulate.a = 0.0
	_layers[REVEAL].visible = true
	_reveal_next.visible = true
	_reveal_time = 0.0
	_show_reveal(0.0)
	set_process(true)


## The reveal plays once: its sheets (24 MB) are let go right after.
func _drop_reveal() -> void:
	(_layers[REVEAL].texture as AtlasTexture).atlas = null
	(_reveal_next.texture as AtlasTexture).atlas = null
	_layers[REVEAL].remove_meta("frame")
	_sheets.erase(REVEAL)


func is_revealing() -> bool:
	return _reveal_time >= 0.0


## How far through the reveal's frames (0..1) the eased clock is at
## [param progress] (0..1 of [constant REVEAL_SECONDS]).
## An ease-in of [param power] up to [param split] of the time, then an
## ease-out cube; both meet at the same speed.
static func reveal_ease(progress: float, split: float = EASE_SPLIT, power: float = 2.0) -> float:
	var p := clampf(progress, 0.0, 1.0)
	# No ease: frames at their own speed.
	if split >= 1.0:
		return p
	var a := split
	var n := power
	var k_in := 1.0 / (pow(a, n) + n * pow(a, n - 1.0) * (1.0 - a) / 3.0)
	if p < a:
		return k_in * pow(p, n)
	var k_out := n * k_in * pow(a, n - 1.0) / (3.0 * (1.0 - a) * (1.0 - a))
	return 1.0 - k_out * pow(1.0 - p, 3.0)


## Seconds into the reveal when it reaches frame [param index].
static func reveal_time_of(index: int, seconds: float = REVEAL_SECONDS, split: float = EASE_SPLIT, power: float = 2.0) -> float:
	var total: float = SHEETS[REVEAL]["frames"] - 1
	var target := index / total
	var low := 0.0
	var high := 1.0
	for step: int in 24:
		var mid := (low + high) * 0.5
		if reveal_ease(mid, split, power) < target:
			low = mid
		else:
			high = mid
	return high * seconds


## The sequence frame [param sequence] is showing, or -1 when hidden.
func get_frame_index(sequence: String) -> int:
	var layer := _layers[sequence]
	return layer.get_meta("frame", -1) if layer.visible else -1


func _start_idle() -> void:
	_frame.visible = true
	_velvet.modulate.a = 1.0
	_avatar.modulate.a = 1.0
	if not animate:
		for sequence: String in _layers:
			_layers[sequence].visible = false
		set_process(false)
		return
	if load_in_background and not _idle_ready():
		_waiting = true
		set_process(true)
		return
	_waiting = false
	for sequence: String in LOOPS:
		_load(sequence)
		_layers[sequence].visible = true
	_load(REFLECTION)
	_reflection_at = _time + _reflection_wait
	_step_idle()
	set_process(true)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _reveal_time >= 0.0:
		_reveal_time += delta
		if _reveal_time >= reveal_seconds:
			_reveal_time = -1.0
			_layers[REVEAL].visible = false
			_reveal_next.visible = false
			_drop_reveal()
			_start_idle()
			revealed.emit()
			return
		var position_in_frames := _show_reveal(_reveal_time / reveal_seconds)
		var fade := clampf((position_in_frames - AVATAR_IN_FRAME) / (FPS * 0.4), 0.0, 1.0)
		_velvet.modulate.a = fade
		_avatar.modulate.a = fade
		return
	if _waiting:
		if _idle_ready():
			_start_idle()
		return
	_time += delta
	_step_idle()


## True once every idle sheet is loaded; asks for the missing ones.
func _idle_ready() -> bool:
	var ready := true
	for sequence: String in LOOPS + [REFLECTION]:
		if _kept.has(sequence):
			continue
		for file: String in SHEETS[sequence]["sheets"]:
			var path: String = DIR + file
			match ResourceLoader.load_threaded_get_status(path):
				ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
					if ResourceLoader.load_threaded_request(path) != OK:
						return true
					ready = false
				ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					ready = false
	if ready:
		# One sheet a frame: they are big, and all at once would stop the screen.
		for sequence: String in LOOPS + [REFLECTION]:
			if not _kept.has(sequence):
				_kept[sequence] = SHEETS[sequence]["sheets"].map(func(file: String) -> Texture2D: return _texture(ResourceLoader.load_threaded_get(DIR + file)))
				return false
	return ready


func _step_idle() -> void:
	for sequence: String in LOOPS:
		var total: int = SHEETS[sequence]["frames"]
		_show_frame(sequence, int(_time * FPS) % total)
	# The reflection sweeps once, then waits 6-10 s.
	var reflection := _layers[REFLECTION]
	var since := _time - _reflection_at
	var frames: int = SHEETS[REFLECTION]["frames"]
	if since >= 0.0 and since * FPS < frames:
		reflection.visible = true
		_show_frame(REFLECTION, int(since * FPS))
	elif since >= 0.0:
		reflection.visible = false
		_reflection_wait = randf_range(6.0, 10.0)
		_reflection_at = _time + _reflection_wait


## Shows the eased reveal at [param progress] (0..1): the frame it is on,
## with the next one faded in by how far it is towards it. Returns the
## position in frames.
func _show_reveal(progress: float) -> float:
	var last: int = SHEETS[REVEAL]["frames"] - 1
	var position_in_frames := reveal_ease(progress, reveal_split, reveal_power) * last
	var index := mini(int(position_in_frames), last)
	_show_frame(REVEAL, index)
	var next := mini(index + 1, last)
	var next_atlas := _reveal_next.texture as AtlasTexture
	var info: Dictionary = SHEETS[REVEAL]
	var per_sheet: int = info["per_sheet"]
	var cols: int = info["cols"]
	var cell: Vector2 = info["cell"]
	next_atlas.atlas = _sheets[REVEAL][next / per_sheet]
	var local := next % per_sheet
	next_atlas.region = Rect2(Vector2(local % cols, local / cols) * cell, cell)
	_reveal_next.modulate.a = position_in_frames - index
	return position_in_frames


func _load(sequence: String) -> void:
	if _sheets.has(sequence):
		return
	if _kept.has(sequence):
		_sheets[sequence] = _kept[sequence]
		return
	var textures: Array = []
	for file: String in SHEETS[sequence]["sheets"]:
		textures.append(_texture(load(DIR + file)))
	_sheets[sequence] = textures
	if sequence != REVEAL:
		_kept[sequence] = textures


static func _texture(image: Resource) -> Texture2D:
	return ImageTexture.create_from_image(image as Image)


func _show_frame(sequence: String, index: int) -> void:
	# The sequences run at 24 frames a second: nothing to do in between.
	if int(_layers[sequence].get_meta("frame", -1)) == index:
		return
	var info: Dictionary = SHEETS[sequence]
	var per_sheet: int = info["per_sheet"]
	var cols: int = info["cols"]
	var cell: Vector2 = info["cell"]
	var local := index % per_sheet
	var atlas := _layers[sequence].texture as AtlasTexture
	atlas.atlas = _sheets[sequence][index / per_sheet]
	atlas.region = Rect2(Vector2(local % cols, local / cols) * cell, cell)
	_layers[sequence].set_meta("frame", index)


func _layout() -> void:
	var side := minf(size.x, size.y)
	var origin := (size - Vector2(side, side)) * 0.5
	_frame.position = origin
	_frame.size = Vector2(side, side)
	for sequence: String in _layers:
		var box: Rect2 = SHEETS[sequence]["box"]
		_layers[sequence].position = origin + box.position * side
		_layers[sequence].size = box.size * side
	_reveal_next.position = _layers[REVEAL].position
	_reveal_next.size = _layers[REVEAL].size
	var hole := Rect2(origin + OPENING.position * side, OPENING.size * side)
	_velvet.position = hole.position
	_velvet.size = hole.size
	var box := StyleBoxFlat.new()
	box.bg_color = VELVET
	box.set_corner_radius_all(roundi(OPENING_CORNER * side))
	box.anti_aliasing = true
	_velvet.add_theme_stylebox_override("panel", box)
	var avatar_side := hole.size.x * AVATAR_SHARE
	_avatar.size = Vector2(avatar_side, avatar_side)
	_avatar.position = hole.get_center() - _avatar.size * 0.5
