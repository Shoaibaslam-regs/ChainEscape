shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform vec3 tint : source_color = vec3(1.0); uniform vec3 lip : source_color = vec3(0.75, 0.36, 0.33);
uniform vec3 eye = vec3(0.32, 6.08, 1.3); varying vec3 mp;
void vertex() { mp = VERTEX; }
void fragment() { vec3 b = textureLod(tex, UV, 6.5).rgb; vec3 m = textureLod(tex, UV, 9.0).rgb; vec3 s = textureLod(tex, UV, 1.5).rgb; vec3 c = tint * mix(vec3(1.0), b / vec3(0.62, 0.42, 0.32), 0.30);
	float red = (s.r - s.g) / max(s.r, 0.01); float l = smoothstep(0.44, 0.60, red) * smoothstep(0.50, 0.60, eye.y - mp.y) * step(abs(mp.x), 0.5); vec3 q = vec3(abs(mp.x) - 0.60, (mp.y - eye.y + 0.50) * 1.15, (mp.z - 1.25) * 0.5); c *= mix(vec3(1.0), vec3(1.04, 0.74, 0.70), 1.0 * exp(-dot(q, q) * 9.0)); vec3 q2 = vec3(mp.x, mp.y - eye.y + 0.50, (mp.z - 1.75) * 0.8); c *= mix(vec3(1.0), vec3(1.03, 0.82, 0.78), 0.6 * exp(-dot(q2, q2) * 30.0)); ALBEDO = mix(c, lip, l * 0.65); ROUGHNESS = mix(0.46, 0.30, l); SPECULAR = 0.40; SSS_STRENGTH = 0.7; RIM = 0.12; RIM_TINT = 0.7; }
