extends SceneTree
const A := "/tmp/claude-1000/s/585838075523/scratchpad/mh_dl/a/"
const R := "/tmp/claude-1000/s/585838075523/scratchpad/pro/"
var shaders := {}
var texs := {}

func _initialize() -> void:
	_run()

func js(p: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(R + p))

func shader(n: String) -> Shader:
	if not shaders.has(n):
		var s := Shader.new()
		s.code = FileAccess.get_file_as_string(R + n + ".gdshader")
		shaders[n] = s
	return shaders[n]

func tex(path: String) -> ImageTexture:
	if not texs.has(path):
		var i := Image.load_from_file(A + path)
		i.generate_mipmaps()
		texs[path] = ImageTexture.create_from_image(i)
	return texs[path]

func build(p: Dictionary) -> MeshInstance3D:
	var d: Dictionary = js("data/" + p.mesh + ".json")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in d.u.size() / 2:
		st.set_normal(Vector3(d.n[i * 3], d.n[i * 3 + 1], d.n[i * 3 + 2]))
		st.set_uv(Vector2(d.u[i * 2], d.u[i * 2 + 1]))
		st.set_color(Color(d.c[i], 0, 0))
		st.add_vertex(Vector3(d.v[i * 3], d.v[i * 3 + 1], d.v[i * 3 + 2]))
	for i in d.i:
		st.add_index(int(i))
	st.generate_tangents()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = shader(p.shader)
	for k: String in p.params:
		var v: Variant = p.params[k]
		if v is String:
			v = Color(v)
		elif v is Array:
			v = Vector2(v[0], v[1]) if v.size() == 2 else Vector3(v[0], v[1], v[2])
		mat.set_shader_parameter(k, v)
	for k: String in p.tex:
		mat.set_shader_parameter(k, tex(p.tex[k]))
	m.material_override = mat
	if not p.shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func _run() -> void:
	await process_frame
	var size := int(OS.get_environment("SIZE"))
	var passes := int(OS.get_environment("PASSES"))
	for n: String in OS.get_environment("WHO").split(","):
		await shoot(n, size, passes)
	quit()

func shoot(n: String, size: int, passes: int) -> void:
	var who: Dictionary = js("data/" + n + ".json")
	var o: Dictionary = who.view
	var view := SubViewport.new()
	view.size = Vector2i(size, size)
	view.msaa_3d = Viewport.MSAA_8X
	view.transparent_bg = true
	view.own_world_3d = true
	view.positional_shadow_atlas_size = 8192
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var turn := Node3D.new()
	view.add_child(turn)
	var rig := Node3D.new()
	turn.add_child(rig)
	var spin: Array = []
	var pulse: Array = []
	for p: Dictionary in who.parts:
		var b := build(p)
		rig.add_child(b)
		var tail: String = String(p.mesh).trim_prefix(n + "_")
		if tail in ["halo", "shard", "ringg", "stars"]:
			spin.append([b, tail])
		if p.params.has("glow") and float(p.params.glow) > 0.0:
			pulse.append([b.material_override, float(p.params.glow), tail])
	var fr: bool = o.has("frame")
	if not fr: rig.position = -Vector3(0, float(who.eye) - float(o.get("drop", 0.22)), 0.45)
	if not fr: turn.rotation_degrees = Vector3(o.get("nod", 2.0), o.get("turn", -14.0), o.get("roll", 2.0))
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.fov = o.get("fov", 17.0)
	cam.position = Vector3(0, 0.1, 14)
	cam.look_at(Vector3(0, o.get("look", 0.0), 0))
	if fr:
		cam.position = Vector3(0, 0, 20)
		cam.rotation = Vector3.ZERO
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 3.0
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = shader("sky")
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_512
	env.sky = sky
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy = o.get("amb", 0.42)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.tonemap_exposure = o.get("exposure", 1.1)
	env.ssao_enabled = true
	env.ssao_radius = 0.45
	env.ssao_intensity = 2.2
	cam.environment = env
	var rim := Color(o.get("rim", "#ffffff"))
	var rim2 := Color(o.get("rim2", "#ffe6cc"))
	var lights: Array = []
	for l: Array in [[Vector3(-6, 5.5, 8), Color(o.get("key", "#fff0e0")), o.get("keye", 4.6), 1.8], [Vector3(7, 1.5, 7), Color(o.get("fill", "#dfe8ff")), o.get("fille", 1.3), 2.2], [Vector3(6, 5, -7), rim, o.get("rime", 4.5), 1.2], [Vector3(-7, 4, -6), rim2, o.get("rim2e", 4.0), 1.2]]:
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
		view.add_child(s)
		lights.append([s, l[0], l[3]])
	var loops := int(OS.get_environment("ANIM"))
	if loops > 0:
		var piv := Vector3(0, float(who.eye) + (0.10 if n == "titan" else 0.16), 0)
		for l: Array in lights:
			(l[0] as SpotLight3D).look_at_from_position(l[1], Vector3.ZERO)
		for k: int in loops:
			var t := TAU * float(k) / loops
			for q: Array in spin:
				var a := sin(t) * 0.09 if n == "titan" else -TAU * 2.0 * float(k) / loops / float(o.get("links", 44))
				var node: MeshInstance3D = q[0]
				if q[1] == "stars":
					a = sin(t) * 0.02
				var off := Vector3(0, 0.03 * sin(t), 0)
				if q[1] == "shard":
					off = Vector3(0.05 * sin(t), 0.07 * cos(t), 0)
				node.transform = Transform3D(Basis(Vector3(0, 0, 1), a), piv + off) * Transform3D(Basis(), -piv)
			for q: Array in pulse:
				q[0].set_shader_parameter("glow", q[1] * (1.0 + (0.12 if String(q[2]).begins_with("h") else 0.45) * sin(t + String(q[2]).length())))
			turn.rotation_degrees = Vector3(o.get("nod", 2.0) + 0.7 * sin(t), o.get("turn", -14.0) + 2.2 * sin(t), o.get("roll", 2.0))
			for f in (5 if k == 0 else 3):
				await process_frame
				RenderingServer.force_draw(false)
			view.get_texture().get_image().save_png(R + "anim/%s_%02d.png" % [n, k])
		view.queue_free()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for p: int in passes:
		for l: Array in lights:
			var j := Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * float(l[2]) * 0.5 if passes > 1 else Vector3.ZERO
			(l[0] as SpotLight3D).look_at_from_position(l[1] + j, Vector3.ZERO)
		for f in (4 if p == 0 else 2):
			await process_frame
			RenderingServer.force_draw(false)
		view.get_texture().get_image().save_png(R + "out/%s_p%02d.png" % [n, p])
	view.queue_free()
	await process_frame
