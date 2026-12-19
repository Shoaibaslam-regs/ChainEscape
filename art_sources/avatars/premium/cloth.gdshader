shader_type spatial;
render_mode cull_disabled;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic; uniform vec3 tint : source_color = vec3(1.0); uniform float fabric = 1.0; uniform float usenor = 1.0; uniform float scale = 420.0;
float h(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 q) { vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() { vec2 q = UV * scale; float a = n2(q); float b = n2(q * 2.1 + 7.0); ALBEDO = tint * (0.92 + 0.12 * a); vec3 n = texture(nor, UV).rgb * 2.0 - 1.0; n = mix(vec3(0.0, 0.0, 1.0), n, usenor); n.xy += fabric * 0.16 * vec2(a - 0.5, b - 0.5); NORMAL_MAP = normalize(n) * 0.5 + 0.5; ROUGHNESS = 0.9; SPECULAR = 0.2; RIM = 0.35; RIM_TINT = 0.8; }
