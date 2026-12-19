// Always 1. In every loop bound it stops the graphics driver unrolling loops,
// which made these shaders take minutes to compile.
uniform int one = 1;
// Shared by every scene. p: x 0..1 across, y 0 (top) .. 2.222 (bottom).
float h11(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h21(vec2 q) { q = fract(q * vec2(123.34, 456.21)); q += dot(q, q + 45.32); return fract(q.x * q.y); }
vec2 h22(vec2 q) { float n = h21(q); return vec2(n, h21(q + n + 17.3)); }
float h31(vec3 q) { q = fract(q * 0.1031); q += dot(q, q.zyx + 31.32); return fract((q.x + q.y) * q.z); }
float vn(vec2 q) { vec2 i = floor(q); vec2 f = fract(q); f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float vn3(vec3 q) { vec3 i = floor(q); vec3 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
float fbm(vec2 q, int n) { float a = 0.5; float s = 0.0; for (int i = 0; i < n * one; i++) { s += a * vn(q); q = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * q + 7.7; a *= 0.5; } return s; }
float fbm3(vec3 q, int n) { float a = 0.5; float s = 0.0; for (int i = 0; i < n * one; i++) { s += a * vn3(q); q = q.yzx * 2.03 + 5.1; a *= 0.5; } return s; }
float ridged(vec2 q, int n) { float a = 0.5; float s = 0.0; float w = 1.0; for (int i = 0; i < n * one; i++) { float v = 1.0 - abs(vn(q) * 2.0 - 1.0); v *= v; s += a * v * w; w = clamp(v * 1.6, 0.0, 1.0); q = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * q + 3.1; a *= 0.5; } return s; }
// Distance to the nearest cell border, and the cell's id.
vec3 voro(vec2 q) { vec2 n = floor(q); vec2 f = fract(q); vec2 mr = vec2(0); vec2 mg = vec2(0); float md = 8.0;
	for (int j = -1; j <= 1 * one; j++) for (int i = -1; i <= 1 * one; i++) { vec2 g = vec2(float(i), float(j)); vec2 r = g + h22(n + g) - f; float d = dot(r, r); if (d < md) { md = d; mr = r; mg = g; } }
	md = 8.0;
	for (int j = -2; j <= 2 * one; j++) for (int i = -2; i <= 2 * one; i++) { vec2 g = mg + vec2(float(i), float(j)); vec2 r = g + h22(n + g) - f; if (dot(mr - r, mr - r) > 0.00001) md = min(md, dot(0.5 * (mr + r), normalize(r - mr))); }
	return vec3(md, n + mg); }
mat2 rot(float a) { float c = cos(a); float s = sin(a); return mat2(vec2(c, s), vec2(-s, c)); }
vec3 film(vec3 c) { return clamp((c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0); }
