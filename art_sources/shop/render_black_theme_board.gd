extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var lv := int(OS.get_environment("LV"))
	Palette.set_light(true); GameTheme.refresh()
	var vp := SubViewport.new(); vp.size = Vector2i(1080, 2400); vp.size_2d_override = Vector2i(720, 1600); vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.gui_disable_input = true; root.add_child(vp)
	var holder := Control.new(); holder.theme = GameTheme.get_theme(); holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); vp.add_child(holder)
	var game := (load("res://scenes/screens/game_screen.tscn") as PackedScene).instantiate() as GameScreen
	holder.add_child(game); Palette.apply_to_node(game); game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.setup(LevelSequence.new(load("res://levels/level_catalog.tres"), ""), null, AchievementTracker.new("user://blk.cfg"))
	game.set_arrow_theme(ArrowTheme.find(OS.get_environment("THEME") if OS.has_environment("THEME") else "onyx"))
	game.set("reduced_motion", true)
	game.play_level(lv); game.get_board_view().finish_intro()
	if game.get_twist_popup().visible: game.get_twist_popup().close()
	for i in 90: await process_frame
	RenderingServer.force_draw(false)
	var r := game.get_board_view().get_global_rect()
	print("RECT ", r.position.x*1.5, " ", r.position.y*1.5, " ", r.size.x*1.5, " ", r.size.y*1.5)
	vp.get_texture().get_image().save_png(OS.get_environment("OUT"))
	quit()
