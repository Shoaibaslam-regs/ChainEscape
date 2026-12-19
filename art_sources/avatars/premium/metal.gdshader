shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color; uniform float rough = 0.28; uniform float metal = 1.0; uniform float glow = 0.0; uniform vec3 glowc : source_color = vec3(1.0); uniform float hammer = 0.0; uniform float clear = 0.0; uniform float engrave = 0.0; uniform vec3 dark : source_color = vec3(0.1);
varying vec3 mp;
float h(vec3 q) { return fract(sin(dot(q, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float n3(vec3 q) { vec3 i = floor(q); vec3 f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y), mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() { mp = VERTEX; }
void fragment() { float a = n3(mp * 26.0); float b = n3(mp * 26.0 + vec3(0.35, 0.0, 0.0)); float c = n3(mp * 26.0 + vec3(0.0, 0.35, 0.0)); if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL; NORMAL = normalize(NORMAL + hammer * vec3(a - b, a - c, 0.0));
	float w = sin(UV.x * 75.0 + 2.6 * sin(UV.y * 9.0)) * sin(UV.y * 22.0 + 2.0 * sin(UV.x * 38.0)); float g = engrave * smoothstep(0.12, 0.0, abs(w)); ALBEDO = mix(tint * (0.92 + 0.12 * n3(mp * 5.0)), dark, g * 0.75); METALLIC = metal; ROUGHNESS = rough + 0.10 * n3(mp * 9.0) + 0.2 * g; SPECULAR = 0.6; CLEARCOAT = clear; CLEARCOAT_ROUGHNESS = 0.05; EMISSION = glowc * glow * mix(1.0, g, step(0.01, engrave)); RIM = 0.2; }
