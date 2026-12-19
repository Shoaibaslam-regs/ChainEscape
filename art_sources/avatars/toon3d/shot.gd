extends SceneTree
const A := "/tmp/claude-1000/s/585838075523/scratchpad/mh_dl/a/"
const R := "/tmp/claude-1000/s/585838075523/scratchpad/mt/"
var who: Dictionary

func _initialize() -> void:
	_run()

func tex(path: String) -> ImageTexture:
	var i := Image.load_from_file(path)
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)

func mesh(name: String, shader: String, params: Dictionary) -> MeshInstance3D:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(R + "data/" + name + ".json"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in d.u.size() / 2:
		st.set_normal(Vector3(d.n[i * 3], d.n[i * 3 + 1], d.n[i * 3 + 2]))
		st.set_uv(Vector2(d.u[i * 2], d.u[i * 2 + 1]))
		st.add_vertex(Vector3(d.v[i * 3], d.v[i * 3 + 1], d.v[i * 3 + 2]))
	for i in d.i:
		st.add_index(int(i))
	st.generate_tangents()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = FileAccess.get_file_as_string(R + shader + ".gdshader")
	mat.shader = sh
	for k: String in params:
		mat.set_shader_parameter(k, params[k])
	m.material_override = mat
	return m

func strands(n: String) -> MeshInstance3D:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(R + "data/" + n + "_strands.json"))
	var f := FileAccess.get_file_as_bytes(R + "data/" + n + "_strands.bin").to_float32_array()
	var seg := int(info.seg)
	var count := int(info.n)
	var v := PackedVector3Array()
	var t := PackedVector3Array()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for s: int in count:
		for k: int in seg:
			var o := (s * seg + k) * 8
			for side: float in [0.0, 1.0]:
				v.append(Vector3(f[o], f[o + 1], f[o + 2]))
				t.append(Vector3(f[o + 3], f[o + 4], f[o + 5]))
				u.append(Vector2(side, f[o + 6]))
				u2.append(Vector2(f[o + 7], 0.0))
			if k < seg - 1:
				var b := (s * seg + k) * 2
				ix.append_array(PackedInt32Array([b, b + 1, b + 2, b + 1, b + 3, b + 2]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = t
	arr[Mesh.ARRAY_TEX_UV] = u
	arr[Mesh.ARRAY_TEX_UV2] = u2
	arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := MeshInstance3D.new()
	m.mesh = am
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = FileAccess.get_file_as_string(R + "strand.gdshader")
	mat.shader = sh
	mat.set_shader_parameter("tint", Color(who.hair_tint))
	mat.set_shader_parameter("centre", Vector3(info.c[0], info.c[1], info.c[2]))
	m.material_override = mat
	return m

func _run() -> void:
	await process_frame
	who = JSON.parse_string(FileAccess.get_file_as_string(R + OS.get_environment("WHO") + ".cfg"))
	var size := int(OS.get_environment("SIZE"))
	var passes := int(OS.get_environment("PASSES"))
	var view := SubViewport.new()
	view.size = Vector2i(size, size)
	view.msaa_3d = Viewport.MSAA_8X
	view.transparent_bg = true
	view.own_world_3d = true
	view.positional_shadow_atlas_size = 8192
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var n: String = who.name
	var rig := Node3D.new()
	view.add_child(rig)
	rig.add_child(mesh(n + "_body", "skin", {"tex": tex(A + who.skin), "tint": Color(who.skin_tint), "eye": Vector3(0.32, JSON.parse_string(FileAccess.get_file_as_string(R + "data/" + n + "_info.json")).eye[1], 1.3)}))
	rig.add_child(mesh(n + "_eyes", "eye", {"tex": tex(A + "eyes/materials/" + who.eyes), "iris": Color(who.iris), "gaze": Vector2(who.gaze[0], who.gaze[1])}))
	var cornea := mesh(n + "_eyes", "cornea", {})
	cornea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(cornea)
	rig.add_child(strands(n))
	rig.add_child(mesh(n + "_brow", "card", {"tex": tex(A + who.brow), "tint": Color(who.brow_tint), "gain": 1.0, "contrast": 0.0, "shine": 0.0, "dense": 1.8}))
	if not who.get("nolash", false):
		rig.add_child(mesh(n + "_lash", "card", {"tex": tex(A + who.lash), "tint": Color("#1a1210"), "gain": 1.0, "contrast": 0.0, "shine": 0.0, "dense": 3.5}))
	if who.has("cloth"):
		var c: String = A + who.cloth
		rig.add_child(mesh(n + "_cloth", "cloth", {"nor": tex(c + "_normal.png"), "tint": Color(who.cloth_tint)}))
	for part: String in ["hood", "string"]:
		if FileAccess.file_exists(R + "data/" + n + "_" + part + ".json"):
			rig.add_child(mesh(n + "_" + part, "cloth", {"usenor": 0.0, "scale": 60.0, "tint": Color(who.cloth_tint if part == "hood" else "#f4f2ee")}))
	for m: MeshInstance3D in rig.get_children():
		if m.name.contains("lash") or m.name.contains("brow"):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var eye: Array = JSON.parse_string(FileAccess.get_file_as_string(R + "data/" + n + "_info.json")).eye
	var mid := Vector3(0, float(eye[1]) - float(who.get("drop", 0.5)), 0.5)
	rig.position = -mid
	var turn := Node3D.new()
	view.add_child(turn)
	rig.reparent(turn)
	turn.rotation_degrees = Vector3(who.get("nod", 0.0), who.turn, who.get("roll", 0.0))
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.fov = who.fov
	cam.position = Vector3(0, 0.1, 14)
	cam.look_at(Vector3(0, who.get("look", -0.1), 0))
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	var ss := Shader.new()
	ss.code = FileAccess.get_file_as_string(R + "sky.gdshader")
	sm.shader = ss
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_512
	env.sky = sky
	env.background_mode = Environment.BG_SKY if OS.has_environment("SKY") else Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_AGX if who.get("agx", false) else Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.tonemap_exposure = who.exposure
	env.ssao_enabled = true
	env.ssao_radius = 0.5
	env.ssao_intensity = 2.0
	cam.environment = env
	var lights: Array = []
	for l: Array in [[Vector3(-6, 5.5, 8), Color("#fff0e0"), 4.6, 1.8], [Vector3(7, 1.5, 7), Color("#dfe8ff"), 1.3, 2.2], [Vector3(6, 5, -7), Color("#ffffff"), 4.5, 1.2], [Vector3(-7, 4, -6), Color("#ffe6cc"), 4.0, 1.2]]:
		var s := SpotLight3D.new()
		s.light_color = l[1]
		s.light_energy = l[2]
		s.spot_range = 40
		s.spot_angle = 22
		s.spot_attenuation = 0.5
		s.light_specular = 0.6
		s.shadow_enabled = true
		s.shadow_bias = 0.02
		s.shadow_normal_bias = 0.6
		s.shadow_blur = 1.0
		view.add_child(s)
		lights.append([s, l[0], l[3]])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for p: int in passes:
		for l: Array in lights:
			var j := Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * float(l[2]) * 0.5 if passes > 1 else Vector3.ZERO
			(l[0] as SpotLight3D).look_at_from_position(l[1] + j, Vector3.ZERO)
		for f in (4 if p == 0 else 2):
			await process_frame
			RenderingServer.force_draw(false)
		view.get_texture().get_image().save_png(R + "out/p%02d.png" % p)
	quit()
