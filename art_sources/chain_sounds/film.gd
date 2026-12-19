extends SceneTree
## One 2.8 s cycle of each premium chain breaking, 60 pictures a second.
const CELL := 250.0
const START := 0.6
var art: Node2D
var style := ""
var t := 0.0
var dark := false

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	var view := SubViewport.new()
	view.size = Vector2i(720, 720)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	art = Node2D.new()
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	view.add_child(art)
	art.draw.connect(_paint)
	var names := {"butterfly": ChainSkin.BUTTERFLY, "phoenix": ChainSkin.PHOENIX, "eclipse": ChainSkin.ECLIPSE, "inferno": ChainSkin.INFERNO}
	for id: String in names:
		style = names[id]
		dark = id in ["eclipse", "inferno"]
		DirAccess.make_dir_recursive_absolute(OS.get_environment("OUT") + "/" + id)
		for f: int in 168:
			t = f / 60.0 - START
			art.queue_redraw()
			await process_frame
			RenderingServer.force_draw(false)
			var image := view.get_texture().get_image()
			image.convert(Image.FORMAT_RGB8)
			image.save_png("%s/%s/%03d.png" % [OS.get_environment("OUT"), id, f])
	quit()

func _paint() -> void:
	art.draw_rect(Rect2(0, 0, 720, 720), Color("1B1730") if dark else Color("FFF4DC"))
	var lock := Vector2(110, 500)
	var key := Vector2(610, 500)
	if t < 0.0:
		PremiumChain.draw_chain(art, style, lock, key, CELL)
		PremiumChain.draw_lock(art, style, lock, CELL, 0.0)
		return
	var links := PremiumChain.links_of(style, lock, key, CELL)
	var lean := PremiumChain.lean_of(style, lock, key)
	if PremiumChain.swallows(style):
		if t < PremiumChain.lock_seconds(style, links.size()):
			PremiumChain.draw_hole(art, lock, [links], PackedFloat32Array([lean]), CELL, t)
		return
	if t < PremiumChain.chain_seconds(style, links.size()):
		PremiumChain.draw_chain_break(art, style, links, lean, CELL, t)
	if t < PremiumChain.lock_seconds(style):
		PremiumChain.draw_lock_break(art, style, lock, CELL, t)
