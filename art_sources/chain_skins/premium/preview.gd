extends SceneTree
## Preview pages for the premium chain skins.
## env: OUT=<folder> KIND=m|p|e  MODE=page|gif|film
const NAMES := {"m": ["Butterfly Court", "Jewelled butterflies in gold and stained glass"], "p": ["Phoenix Flight", "Fire feathers set with rubies"], "e": ["Total Eclipse", "Titanium, meteorite iron and deep space"], "i": ["Inferno Energy", "Twisted iron cage around a molten core"]}
const CREAM := Color("FFF4DC")
const NIGHT := Color("1B1730")
var stage: Node2D
var kind := "m"
var time := 0.0
var clock := 0.0
var mode := "gif"
var bold: Font
var plain: Font
var boards: Array[Node2D] = []
var shows: Array = []
var slot := 0


func _initialize() -> void:
	kind = OS.get_environment("KIND")
	mode = OS.get_environment("MODE")
	_run()


func _face(weight: int) -> Font:
	var font := FontVariation.new()
	font.base_font = load("res://assets/fonts/Cairo-Variable.ttf")
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return font


func _run() -> void:
	await process_frame
	bold = _face(700)
	plain = _face(500)
	var size := Vector2i(900, 1180) if mode == "gif" else Vector2i(1440, 2140)
	var view := SubViewport.new()
	view.size = size * 2 # drawn at double size, then shrunk: smooth edges
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	stage = load("res://art_sources/chain_skins/premium/stage.gd").new()
	view.add_child(stage)
	stage.scale = Vector2(2, 2)
	stage.draw.connect(_paint)
	var out := OS.get_environment("OUT")
	if mode == "gif":
		var n := 0
		for f: int in 74:
			time = f * 0.033 - 0.42
			clock = f * 0.033
			stage.queue_redraw()
			await process_frame
			await process_frame
			RenderingServer.force_draw(false)
			_save(view, "%s/%s_%03d.png" % [out, kind, n])
			n += 1
	else:
		clock = 0.5
		stage.queue_redraw()
		await process_frame
		await process_frame
		RenderingServer.force_draw(false)
		_save(view, "%s/%s_page.png" % [out, kind])
	quit()


func _save(view: SubViewport, path: String) -> void:
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.resize(image.get_width() / 2, image.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	image.save_png(path)


func _box(r: Rect2, color: Color, round_by: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(round_by)
	style.corner_detail = 12
	stage.draw_style_box(style, r)


## One piece of board, with everything cut off at its edges.
func _board(r: Rect2, cells: float, cell: float, low: float, t: float, dark: bool) -> void:
	_box(r, NIGHT if dark else CREAM, 30)
	if boards.size() <= slot:
		var window := Control.new()
		window.clip_contents = true
		window.position = r.position
		window.size = r.size
		stage.add_child(window)
		var inner: Node2D = load("res://art_sources/chain_skins/premium/stage.gd").new()
		window.add_child(inner)
		boards.append(inner)
		inner.draw.connect(_inside.bind(boards.size() - 1))
		shows.append([])
	shows[slot] = [r.size, cells, cell, low, t, dark]
	boards[slot].queue_redraw()
	slot += 1


func _inside(index: int) -> void:
	var s: Array = shows[index]
	var r := Rect2(Vector2.ZERO, s[0])
	var cell: float = s[2]
	var a := Vector2(r.size.x * 0.5 - s[1] * cell * 0.5, r.size.y * s[3])
	var at := boards[index]
	var x := fposmod(a.x, cell)
	while x < r.size.x:
		var y := fposmod(a.y, cell)
		while y < r.size.y:
			at.draw_circle(Vector2(x, y), cell * 0.022, Color("FFFFFF", 0.10) if s[5] else Color("C88626", 0.22), true, -1.0, true)
			y += cell
		x += cell
	at.scene(kind, a, a + Vector2(s[1] * cell, 0.0), cell, s[4], clock)


func _paint() -> void:
	slot = 0
	var page := Rect2(Vector2.ZERO, Vector2(900, 1180) if mode == "gif" else Vector2(1440, 2140))
	stage.draw_rect(page, Color("F3EEE2"))
	if mode == "gif":
		_box(Rect2(20, 20, 860, 1140), Color("FFFDF8"), 40)
		stage.draw_string(bold, Vector2(60, 98), NAMES[kind][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 50, Color("1E2230"))
		_board(Rect2(46, 130, 808, 640), 2.0, 290.0, 0.76, time, false)
		_board(Rect2(46, 790, 396, 344), 2.0, 130.0, 0.76, time, false)
		_board(Rect2(458, 790, 396, 344), 2.0, 130.0, 0.76, time, true)
		return
	_box(Rect2(30, 30, 1380, 2080), Color("FFFDF8"), 48)
	stage.draw_string(bold, Vector2(90, 150), NAMES[kind][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 78, Color("1E2230"))
	stage.draw_string(plain, Vector2(92, 212), NAMES[kind][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color("5A6274"))
	_box(Rect2(60, 260, 400, 420), CREAM, 34)
	if kind == "i":
		stage.piece("i_shackle", Vector2(260, 366), 128.0)
		stage.piece("i_case", Vector2(260, 494), 128.0)
	else:
		stage.lock(kind, Vector2(260, 466), 128.0)
	_box(Rect2(480, 260, 900, 420), CREAM, 34)
	_closeup(Rect2(480, 260, 900, 420))
	_board(Rect2(60, 700, 1320, 380), 2.4, 400.0, 0.5, -1.0, false)
	stage.draw_string(bold, Vector2(92, 1150), "How it breaks", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color("1E2230"))
	var moments: Array = {"m": [0.22, 0.46, 0.66, 0.95], "p": [0.24, 0.52, 0.80, 1.18], "e": [0.36, 0.46, 0.80, 1.10], "i": [0.26, 0.44, 0.60, 0.80]}[kind]
	for i: int in 4:
		_board(Rect2(60 + (i % 2) * 670, 1180 + (i / 2) * 390, 650, 370), 2.0, 200.0, 0.74, moments[i], false)
	if kind == "p":
		_box(Rect2(480, 260, 900, 420), CREAM, 34)
		stage.piece("p_plume", Vector2(750, 400), 112.0)
		stage.piece("p_plume", Vector2(614, 400), 112.0)
		stage.piece("p_plume", Vector2(750, 560), 112.0)
		stage.piece("p_plume", Vector2(614, 560), 112.0)
		stage.firebird(Vector2(1130, 473), 480.0, 0.60)
	_board(Rect2(60, 1960, 650, 130), 2.0, 110.0, 0.5, -1.0, false)
	_board(Rect2(730, 1960, 650, 130), 2.0, 110.0, 0.5, -1.0, true)


func _closeup(r: Rect2) -> void:
	var y := r.get_center().y
	match kind:
		"m":
			for i: int in 3:
				stage.butterfly(Vector2(r.position.x + 207 + i * 243, y), 135.0, 0.0, 0.86)
		"p":
			for i: int in range(3, -1, -1):
				stage.piece("p_plume", Vector2(r.position.x + 172 + i * 183, y), 150.0)
		"e":
			for i: int in 4:
				if i % 2 == 1:
					stage.piece("e_joint", Vector2(r.position.x + 187 + i * 180, y), 127.0 * 0.92)
			for i: int in 4:
				if i % 2 == 0:
					stage.piece("e_moon", Vector2(r.position.x + 187 + i * 180, y), 127.0 * 0.96)
		"i":
			for i: int in 4:
				stage.piece("i_link%d" % i, Vector2(r.position.x + 170 + i * 180, y), 180.0)
