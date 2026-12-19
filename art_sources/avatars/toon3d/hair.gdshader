shader_type spatial;
render_mode cull_disabled, diffuse_burley, depth_prepass_alpha;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform vec3 tint : source_color = vec3(1.0); uniform float gain = 1.0; uniform float contrast = 1.0; uniform float dense = 1.25; uniform float shine = 0.5;
void fragment() { vec4 c = texture(tex, UV); float l = dot(c.rgb, vec3(0.35, 0.45, 0.2)); ALBEDO = tint * pow(max(l * gain, 0.001), contrast); ALPHA = clamp(c.a * dense, 0.0, 1.0); vec2 e = vec2(1.0 / 1024.0, 0.0);
	float hx = dot(texture(tex, UV + e.xy).rgb - texture(tex, UV - e.xy).rgb, vec3(0.33)); float hy = dot(texture(tex, UV + e.yx).rgb - texture(tex, UV - e.yx).rgb, vec3(0.33)); NORMAL_MAP = normalize(vec3(-hx * 5.0, hy * 5.0, 1.0)) * 0.5 + 0.5;
	ROUGHNESS = 0.48; SPECULAR = shine; ANISOTROPY = 0.6; if (!FRONT_FACING) NORMAL = -NORMAL; }
