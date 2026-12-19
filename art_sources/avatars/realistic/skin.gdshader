shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform vec3 tint : source_color = vec3(1.0);
uniform float bump = 1.0; uniform float lip_shine = 0.25;
float lum(vec2 u) { return dot(texture(tex, u).rgb, vec3(0.3, 0.5, 0.2)); }
float h(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 q) { vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() { vec3 c = texture(tex, UV).rgb; vec2 e = vec2(1.0 / 2048.0, 0.0);
	float p = 900.0; vec2 q = UV * p; float a = 0.07; float hx = (lum(UV + e.xy) - lum(UV - e.xy)) * 1.3 + a * (n2(q + vec2(0.5, 0)) - n2(q - vec2(0.5, 0))); float hy = (lum(UV + e.yx) - lum(UV - e.yx)) * 1.3 + a * (n2(q + vec2(0, 0.5)) - n2(q - vec2(0, 0.5)));
	NORMAL_MAP = normalize(vec3(-hx * bump, hy * bump, 1.0)) * 0.5 + 0.5; NORMAL_MAP_DEPTH = 1.0;
	ALBEDO = c * tint; float lip = smoothstep(0.10, 0.22, c.r - c.g * 1.12 - 0.02); ROUGHNESS = mix(0.50 + 0.10 * n2(q * 0.4), 0.36, lip * lip_shine * 2.0); SPECULAR = 0.42; SSS_STRENGTH = 0.55; }
