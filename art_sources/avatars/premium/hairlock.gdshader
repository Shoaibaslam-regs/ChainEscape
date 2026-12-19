shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color; uniform vec3 tip : source_color; uniform float gloss = 0.5; uniform float cap = 0.0; uniform float glow = 0.0; uniform float metal = 0.0;
varying float rnd; varying vec3 tv; varying vec3 mp;
float h1(float x) { return fract(sin(x * 91.7) * 4375.5); }
float nn(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h1(i), h1(i + 1.0), f); }
void vertex() { rnd = COLOR.r; mp = VERTEX; tv = (MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz; }
void fragment() { float u = UV.x; float s = rnd * 37.0; float a = nn(u * 34.0 + s) * 0.55 + nn(u * 71.0 + s * 2.0) * 0.45; float e = 0.01; float b = nn((u + e) * 34.0 + s) * 0.55 + nn((u + e) * 71.0 + s * 2.0) * 0.45; float k = 1.0 - cap;
	float edge = fwidth(u) * 34.0; float fade = 1.0 - smoothstep(0.4, 1.2, edge); vec3 tt = normalize(tv); vec3 n = NORMAL; n = normalize(n + normalize(cross(n, normalize(BINORMAL))) * (b - a) * 0.9 * k * fade); NORMAL = n;
	vec3 c = mix(tint, tip, smoothstep(0.25, 1.0, UV.y)); ALBEDO = c * mix(1.0, (0.72 + 0.5 * rnd) * (0.78 + 0.45 * a * fade + 0.22 * (1.0 - fade)), k) * mix(1.0, 0.55 + 0.45 * smoothstep(0.0, 0.25, UV.y), k) * (cap > 0.5 ? 0.55 : 1.0);
	if (cap > 0.5) { float jag = nn(atan(mp.x, mp.z - 0.6) * 70.0) * 0.6 + nn(atan(mp.x, mp.z - 0.6) * 160.0 + mp.y * 6.0) * 0.4; if (UV.y < jag * 0.05) discard; vec2 q = vec2(atan(mp.x, mp.z - 0.5) * 60.0, mp.y * 14.0); float g = nn(q.x + 3.0 * nn(q.y)) * 0.6 + nn(q.x * 2.3 + 9.0 + 2.0 * nn(q.y * 1.7)) * 0.4; ALBEDO = c * (0.45 + 0.55 * g); NORMAL = normalize(NORMAL + vec3((g - 0.5) * 0.5, 0.0, 0.0)); }
	ROUGHNESS = mix(0.62, 0.36, gloss); SPECULAR = gloss * 0.8; ANISOTROPY = 0.75 * k; RIM = 0.25; RIM_TINT = 0.8; EMISSION = c * glow * (0.35 + smoothstep(0.2, 1.0, UV.y)); }
