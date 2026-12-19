// The Vault's chain skins as solid 3D shapes. +x along the chain, +y up, +z to
// the eye; one link is one unit and the pattern repeats every 8 units.
// SKIN 0 rope, 1 crystal, 2 royal gold, 3 galaxy, 4 dragon, 5 pearl, 6 reactor. PART 0 chain, 1 lock.
const float PIE = 3.14159265;
const float GOLD = 1.0; const float SILVER = 2.0; const float RUBY = 3.0; const float ICE = 4.0; const float ROPE = 5.0;
const float WOOD = 6.0; const float IRON = 7.0; const float ORB = 8.0; const float SCALE = 9.0; const float EYE = 10.0; const float LID = 11.0;
const float PEARL = 12.0; const float SHELL = 13.0; const float CORE = 14.0; const float GUN = 15.0; const float NEON = 16.0;

vec2 U(vec2 a, vec2 b) { return a.x < b.x ? a : b; }
float cone2(vec3 p, vec3 a, vec3 b, float r1, float r2) { vec3 ba = b - a; float t = clamp(dot(p - a, ba) / dot(ba, ba), 0.0, 1.0); return (length(p - a - ba * t) - mix(r1, r2, t)) * 0.85; }
float lnk(vec3 p, float le, float r1, float r2) { vec3 q = vec3(max(abs(p.x) - le, 0.0), p.y, p.z); return length(vec2(length(q.xy) - r1, q.z)) - r2; }
float rbox(vec3 p, vec3 b, float r) { vec3 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r; }
// Nearest of n sectors: distance outwards in that sector.
float sect(vec2 q, float n, float turn) { float a = atan(q.y, q.x) + turn; float s = 2.0 * PIE / n; a = mod(a + s * 0.5, s) - s * 0.5; return length(q) * cos(a); }
// A cut stone facing +z.
float brilliant(vec3 p, float r, float h) {
	float a = sect(p.xy, 8.0, 0.0); float b = sect(p.xy, 8.0, PIE / 8.0); float z = abs(p.z);
	float d = max(a - r, z - h);
	d = max(d, a * 0.62 + z * 0.785 - (r * 0.62 + h * 0.36));
	return max(d, b * 0.40 + z * 0.916 - (r * 0.40 + h * 0.60)); }
// A long stone lying along x, pointed at both ends.
float longgem(vec3 p) { float x = abs(p.x); float a = sect(p.yz, 8.0, 0.0); float b = sect(p.yz, 8.0, PIE / 8.0);
	float d = max(a - 0.64, b * 0.930 + x * 0.368 - 0.690); d = max(d, a * 0.800 + x * 0.600 - 0.740); d = max(d, b * 0.600 + x * 0.800 - 0.800); return max(d, x - 0.93); }
float gemd(vec3 p) {
#if PART == 0
	return longgem(vec3(mod(p.x + 1.0, 2.0) - 1.0, p.y, p.z));
#else
	return brilliant(p - vec3(0.0, -0.42, 0.0), 0.94, 0.50);
#endif
}
float seg(vec3 p, float k) {
	// One armour ring: its lip is cut into scales and flares over the next.
	float a = atan(p.z, p.y); float x = p.x - k; float s = abs(fract(a * 10.0 / (2.0 * PIE) + 0.5 * mod(k, 2.0)) - 0.5) * 2.0;
	float lip = 0.46 * s * s; float u = x + lip;
	float r = 0.37 + 0.25 * clamp(u, -0.2, 1.1) - 0.085 * s * s + 0.028 * smoothstep(0.22, 0.0, s);
	return max(length(vec2(p.y, p.z)) - r, abs(u - 0.42) - 0.60) * 0.55; }

// A scallop shell: hinge at the origin, fanning out along +x, facing +z.
float fanr(float a) { return 1.25 * cos(a * 0.62) + 0.035 * cos(a * 27.0); }
float scallop(vec3 q) { float a = atan(q.y, q.x); float r = length(q.xy); float t = clamp(r / fanr(a), 0.0, 1.0);
	float h = 0.07 + 0.30 * sin(PIE * (0.12 + 0.80 * t)) + 0.032 * cos(a * 27.0) * smoothstep(0.05, 0.5, t) - 0.012 * smoothstep(0.75, 1.0, cos(t * 34.0));
	return max(max(r - fanr(a), abs(q.z) - h), sin(clamp(abs(a) - 1.08, -1.5, 1.5)) * r) * 0.5; }
float hexa(vec2 q, float r) { return sect(q, 6.0, PIE / 6.0) - r; }

vec2 map(vec3 p) {
	vec2 d = vec2(1e5, 0.0);
#if PART == 0
	float ev = mod(p.x + 1.0, 2.0) - 1.0; vec3 e = vec3(ev, p.yz); vec3 o = vec3(mod(p.x, 2.0) - 1.0, p.yz);
#if SKIN == 0
	for (int i = 0; i < 3 * one; i++) { float t = p.x * PIE + float(i) * 2.0944; vec2 q = p.yz - 0.27 * vec2(cos(t), sin(t));
		float a = atan(q.y, q.x); float v = length(q) - 0.29 - 0.022 * sin(a * 6.0 - p.x * PIE * 5.0) - 0.006 * sin(a * 24.0 - p.x * PIE * 22.0);
		d = U(d, vec2(v * 0.62, ROPE)); }
	vec3 b = vec3(mod(p.x + 2.0, 4.0) - 2.0, p.yz); float rr = length(p.yz); float an = atan(p.z, p.y);
	d = U(d, vec2(max(rr - 0.64, abs(b.x) - 0.30) - 0.02 + 0.018 * smoothstep(0.2, 0.9, cos(an * 10.0) * cos(b.x * 11.0)), GOLD));
	d = U(d, vec2(length(vec2(rr - 0.66, abs(b.x) - 0.31)) - 0.075, GOLD));
#endif
#if SKIN == 1
	d = U(d, vec2(longgem(e), ICE));
	d = U(d, vec2(length(vec2(length(o.yz) - 0.24, abs(o.x) - 0.20)) - 0.075, SILVER));
	d = U(d, vec2(length(o) - 0.25, SILVER));
	for (int i = 0; i < 4 * one; i++) { vec3 c = o; c.x = abs(c.x); c.yz = rot(float(i) * PIE * 0.5 + PIE * 0.25) * c.yz; d = U(d, vec2(cone2(c, vec3(0.20, 0.24, 0.0), vec3(0.62, 0.53, 0.0), 0.075, 0.03), SILVER)); }
#endif
#if SKIN == 2
	float r = length(e.xy); float a = atan(e.y, e.x);
	float edge = 0.80 + 0.045 * cos(a * 12.0);
	d = U(d, vec2((max(r - edge, abs(e.z) - 0.15) - 0.03) * 0.85, GOLD));
	d = U(d, vec2(length(vec2(r - 0.50, abs(e.z) - 0.19)) - 0.07, GOLD));
	float s = 2.0 * PIE / 12.0; float k = mod(a + s * 0.5, s) - s * 0.5; vec2 q = r * vec2(cos(k), sin(k));
	d = U(d, vec2(length(vec3(q - vec2(0.67, 0.0), abs(e.z) - 0.20)) - 0.082, GOLD));
	d = U(d, vec2(brilliant(e - vec3(0.0, 0.0, 0.20), 0.43, 0.26), RUBY));
	d = U(d, vec2(lnk(o, 0.20, 0.30, 0.115), GOLD));
#endif
#if SKIN == 3
	d = U(d, vec2(length(e) - 0.70, ORB));
	d = U(d, vec2(length(vec2(length(e.yz) - 0.44, abs(e.x) - 0.56)) - 0.075, GOLD));
	vec3 t = e; t.yz = rot(0.0) * t.yz; t.xy = rot(0.5) * t.xy;
	d = U(d, vec2(max(abs(length(t.xz) - 0.79) - 0.055, abs(t.y) - 0.030) - 0.012, GOLD));
	d = U(d, vec2(lnk(o, 0.16, 0.17, 0.075), GOLD));
	d = U(d, vec2(length(vec3(abs(o.x) - 0.36, o.y, o.z)) - 0.15, GOLD));
#endif
#if SKIN == 4
	float k = floor(p.x);
	for (int i = -1; i <= 1 * one; i++) d = U(d, vec2(seg(p, k + float(i)), SCALE));
	for (int i = -1; i <= 1 * one; i++) { vec3 h = vec3(p.x - k - float(i), abs(p.y), p.z);
		d = U(d, vec2(min(cone2(h, vec3(0.62, 0.46, 0.05), vec3(0.30, 0.86, 0.10), 0.15, 0.085), cone2(h, vec3(0.30, 0.86, 0.10), vec3(-0.12, 1.02, 0.12), 0.085, 0.012)), GOLD)); }
#endif
#if SKIN == 5
	d = U(d, vec2(scallop(e + vec3(0.60, 0.0, 0.0)), SHELL));
	d = U(d, vec2(length(vec3(e.x + 0.56, abs(e.y) - 0.15, e.z)) - 0.15, GOLD));
	d = U(d, vec2(length(o - vec3(-0.06, 0.0, 0.04)) - 0.30, PEARL));
	d = U(d, vec2(length(vec3(e.xy - vec2(0.18, 0.0), e.z - 0.36)) - 0.20, PEARL));
	d = U(d, vec2(length(vec2(length(e.xy - vec2(0.18, 0.0)) - 0.20, e.z - 0.37)) - 0.045, GOLD));
	d = U(d, vec2(length(vec2(length(o.yz) - 0.17, o.x - 0.24)) - 0.06, GOLD)); d = U(d, vec2(length(vec2(length(o.yz) - 0.17, o.x + 0.36)) - 0.06, GOLD));
#endif
#if SKIN == 6
	float r6 = length(e.yz); float x6 = abs(e.x);
	d = U(d, vec2(max(r6 - 0.46, x6 - 0.50), CORE));
	d = U(d, vec2((length(max(vec2(r6 - 0.52 + 0.045 * smoothstep(0.035, 0.015, abs(x6 - 0.60)), abs(x6 - 0.60) - 0.09), 0.0)) - 0.075) * 0.8, GUN));
	d = U(d, vec2(length(vec2(r6 - 0.49, x6 - 0.44)) - 0.045, NEON));
	for (int i = 0; i < 3 * one; i++) { vec2 c = rot(float(i) * 2.0944 + PIE * 0.5) * e.yz; d = U(d, vec2(max(length(c - vec2(0.58, 0.0)) - 0.065, x6 - 0.62), GUN)); }
	d = U(d, vec2(max(length(o.yz) - 0.20, abs(o.x) - 0.36), GUN));
	d = U(d, vec2(length(vec2(length(o.yz) - 0.25, abs(o.x) - 0.11)) - 0.065, GUN)); d = U(d, vec2(max(length(o.yz) - 0.24, abs(o.x) - 0.05), NEON));
#endif
#else
	vec3 q = p - vec3(0.0, 0.42, 0.0);
	float sh = q.y > 0.0 ? length(vec2(length(q.xy) - 0.52, q.z)) : length(vec2(abs(q.x) - 0.52, q.z)); sh = max(sh, -(q.y + 0.75));
	vec3 b = p - vec3(0.0, -0.42, 0.0); float body = 1e5;
#if SKIN == 0
	float t = atan(q.y, abs(q.x)); float tw = q.y > 0.0 ? t * 2.2 : q.y * 4.2; float ca = q.y > 0.0 ? atan(q.z, length(q.xy) - 0.52) : atan(q.z, abs(q.x) - 0.52);
	d = U(d, vec2((sh - 0.17 - 0.035 * sin(ca * 3.0 + tw * 7.0)) * 0.7, ROPE));
	float rad = 0.88 - 0.30 * b.y * b.y; float an = atan(b.z, b.x); float pl = abs(fract(an * 14.0 / (2.0 * PIE)) - 0.5) * 2.0;
	d = U(d, vec2((max(length(b.xz) - rad + 0.035 * smoothstep(0.86, 1.0, pl), abs(b.y) - 0.68) - 0.03) * 0.8, WOOD));
	float hy = abs(abs(b.y) - 0.42); d = U(d, vec2((max(abs(length(b.xz) - rad - 0.02) - 0.045, hy - 0.10) - 0.015) * 0.8, GOLD));
	d = U(d, vec2(max(length(b.xy) - 0.29, abs(b.z - 0.90) - 0.04) - 0.02, GOLD));
#endif
#if SKIN == 1
	d = U(d, vec2(sh - 0.15, SILVER)); d = U(d, vec2(gemd(p), ICE));
	d = U(d, vec2(length(vec3(abs(b.x) - 0.52, b.y - 0.72, b.z)) - 0.22, SILVER));
	for (int i = 0; i < 4 * one; i++) { vec3 c = b; c.xy = rot(float(i) * PIE * 0.5 + PIE * 0.25) * c.xy; d = U(d, vec2(cone2(c, vec3(1.0, 0.0, 0.0), vec3(0.72, 0.0, 0.40), 0.10, 0.06), SILVER)); }
#endif
#if SKIN == 2
	d = U(d, vec2(sh - 0.155, GOLD));
	float gb = rbox(b, vec3(0.90, 0.72, 0.34), 0.22); d = U(d, vec2(gb, GOLD));
	vec2 f = abs(b.xy) - vec2(0.76, 0.58); float fr = length(max(f + 0.14, 0.0)) + min(max(f.x, f.y) + 0.14, 0.0) - 0.14;
	d = U(d, vec2(length(vec2(fr, b.z - 0.33)) - 0.055, GOLD));
	float r = length(b.xy); d = U(d, vec2(length(vec2(r - 0.49, b.z - 0.34)) - 0.075, GOLD));
	d = U(d, vec2(brilliant(b - vec3(0.0, 0.0, 0.36), 0.44, 0.30), RUBY));
	vec3 c = vec3(abs(b.x), b.yz); d = U(d, vec2(cone2(c, vec3(0.72, 0.60, 0.0), vec3(0.93, 1.02, 0.0), 0.24, 0.07), GOLD)); d = U(d, vec2(length(c - vec3(0.94, 1.08, 0.0)) - 0.115, RUBY)); d = U(d, vec2(cone2(vec3(p.x, p.y, abs(p.z)), vec3(0.0, 0.25, 0.22), vec3(0.0, 0.62, 0.30), 0.20, 0.07), GOLD)); d = U(d, vec2(length(p - vec3(0.0, 0.68, 0.31)) - 0.115, RUBY));
#endif
#if SKIN == 3
	d = U(d, vec2(sh - 0.145, GOLD)); d = U(d, vec2(length(b) - 0.88, ORB));
	d = U(d, vec2(length(vec2(length(b.xy) - 0.92, b.z)) - 0.10, GOLD));
	vec3 t = b; t.yz = rot(0.35) * t.yz; t.xy = rot(0.45) * t.xy; d = U(d, vec2(max(abs(length(t.xz) - 1.08) - 0.07, abs(t.y) - 0.025) - 0.012, GOLD));
#endif
#if SKIN == 4
	d = U(d, vec2((sh - 0.15 - 0.03 * sin((q.y > 0.0 ? atan(q.y, q.x) * 0.52 : q.y) * 34.0)) * 0.8, IRON));
	float al = 0.44 * (1.0 - pow(abs(b.x) / 0.80, 2.2)); d = U(d, vec2(length(b) - 0.82, EYE));
	float ra = length(b); float row = 0.03 * smoothstep(0.0, 1.0, abs(sin((abs(b.y) - al) * 13.0))); float cs = 0.025 * abs(sin(atan(b.x, 0.9) * 11.0 + step(0.5, fract((abs(b.y) - al) * 13.0 / (2.0 * PIE))) * 1.57));
	float lid = max(ra - 0.93 - row - cs, (al - abs(b.y)) * 0.75); d = U(d, vec2(lid * 0.7, LID));
	vec3 c = vec3(abs(b.x), b.yz); d = U(d, vec2(min(cone2(c, vec3(0.74, 0.42, 0.10), vec3(1.14, 0.72, 0.12), 0.17, 0.10), cone2(c, vec3(1.14, 0.72, 0.12), vec3(1.20, 1.25, 0.08), 0.10, 0.012)), GOLD));
	d = U(d, vec2(cone2(c, vec3(0.80, -0.30, 0.05), vec3(1.20, -0.62, 0.05), 0.13, 0.012), GOLD)); d = U(d, vec2(cone2(c, vec3(0.34, -0.80, 0.05), vec3(0.46, -1.10, 0.05), 0.11, 0.012), GOLD));
#endif
#if SKIN == 5
	d = U(d, vec2(sh - 0.135, GOLD));
	vec3 f5 = vec3(b.y + 0.92, b.x, b.z) / 1.32; d = U(d, vec2(scallop(f5) * 1.32, SHELL));
	d = U(d, vec2(length(b - vec3(0.0, 0.02, 0.50)) - 0.42, PEARL));
	d = U(d, vec2(length(vec2(length(b.xy - vec2(0.0, 0.02)) - 0.44, b.z - 0.52)) - 0.075, GOLD));
	for (int i = -1; i <= 1 * one; i++) d = U(d, vec2(length(b - vec3(float(i) * 0.27, -0.92 + 0.05 * abs(float(i)), 0.16)) - 0.16, GOLD));
#endif
#if SKIN == 6
	d = U(d, vec2(sh - 0.155, GUN));
	d = U(d, vec2(max(sh - 0.185, min(abs(abs(atan(q.y, q.x) - PIE * 0.5) - 0.62) - 0.07, abs(q.y - 5.0))), NEON));
	d = U(d, vec2((max(hexa(b.xy, 0.86), abs(b.z) - 0.30) - 0.05) * 0.9, GUN));
	d = U(d, vec2((max(abs(hexa(b.xy, 0.78)) - 0.030, abs(b.z) - 0.385)) * 0.9, NEON));
	d = U(d, vec2(length(vec2(length(b.xy) - 0.60, b.z - 0.34)) - 0.095, GUN));
	d = U(d, vec2(length(vec3(b.xy, b.z * 1.6 - 0.20)) * 0.62 - 0.60 * 0.62, CORE));
	for (int i = 0; i < 6 * one; i++) { vec2 c = rot(float(i) * PIE / 3.0 + PIE / 6.0) * b.xy; d = U(d, vec2(length(vec3(c - vec2(0.88, 0.0), b.z - 0.33)) - 0.075, GUN)); }
#endif
#endif
	return d; }

vec3 nrm(vec3 p) { vec2 h = vec2(0.0012, -0.0012); return normalize(h.xyy * map(p + h.xyy).x + h.yyx * map(p + h.yyx).x + h.yxy * map(p + h.yxy).x + h.xxx * map(p + h.xxx).x); }
vec3 gnrm(vec3 p) { vec2 h = vec2(0.0012, -0.0012); return normalize(h.xyy * gemd(p + h.xyy) + h.yyx * gemd(p + h.yyx) + h.yxy * gemd(p + h.yxy) + h.xxx * gemd(p + h.xxx)); }
const vec3 KEY = vec3(-0.42, 0.66, 0.62);
// A photo studio: big soft light top left, a tall strip on the right, dark floor.
vec3 env(vec3 d) { vec3 c = mix(vec3(0.07, 0.06, 0.08), vec3(0.62, 0.68, 0.80), smoothstep(-0.35, 0.95, d.y));
	c += vec3(3.6, 3.4, 3.1) * smoothstep(0.80, 0.94, dot(d, normalize(KEY)));
	c += vec3(1.3, 1.5, 1.9) * smoothstep(0.10, 0.02, abs(d.x - 0.80)) * smoothstep(-0.6, 0.2, d.y);
	c += vec3(0.55, 0.36, 0.18) * smoothstep(-0.35, -0.95, d.y); c *= 1.0 - 0.55 * smoothstep(0.10, 0.0, abs(d.y + 0.08)) * smoothstep(0.9, 0.3, d.z); c += vec3(0.50, 0.46, 0.42) * smoothstep(0.55, 1.0, d.z) * (0.75 + 0.6 * d.y - 0.5 * d.x); return c; }
vec3 spark(vec3 d) { vec3 q = sin(d * vec3(11.0, 9.0, 7.0) + vec3(0.6, 1.9, 0.3)); return env(d) * 0.85 + vec3(3.4, 3.5, 3.7) * smoothstep(0.30, 0.62, q.x * q.y + 0.35 * q.z) - vec3(0.10); }
float ao(vec3 p, vec3 n) { float o = 0.0; float w = 1.0; for (int i = 1; i <= 5 * one; i++) { float h = 0.05 * float(i); o += w * max(h - map(p + n * h).x, 0.0); w *= 0.72; } return clamp(1.0 - 2.6 * o, 0.0, 1.0); }
float shade(vec3 p, vec3 l) { float t = 0.03; float r = 1.0; for (int i = 0; i < 22 * one; i++) { float h = map(p + l * t).x; r = min(r, 9.0 * h / t); t += clamp(h, 0.02, 0.16); if (r < 0.01 || t > 2.2) break; } return clamp(r, 0.0, 1.0); }

vec3 metal(vec3 f, vec3 n, vec3 v, float a, float s) { vec3 r = reflect(v, n); float fr = pow(1.0 - max(dot(-v, n), 0.0), 5.0); vec3 e = env(r) * 0.72 + env(normalize(r + n * 0.7)) * 0.34; return e * mix(f, vec3(1.0), fr * 0.7) * (0.28 + 0.72 * a) * (0.62 + 0.38 * s); }
vec3 nebula(vec3 c, vec3 v, float r, float seed) {
	// Light gathered along the way through the glass ball.
	float b = dot(c, v); float len = -b + sqrt(max(b * b - dot(c, c) + r * r, 0.0)); vec3 sum = vec3(0.010, 0.012, 0.06); float st = len / 20.0;
	for (int i = 0; i < 20 * one; i++) { vec3 q = (c + v * st * (float(i) + 0.5)) / r; vec3 w = q; w.xy = rot(seed * 1.7 + length(q.xy) * 2.6) * w.xy;
		float g = fbm3(w * vec3(2.2, 3.4, 2.6) + seed * 9.1, 4); float g2 = fbm3(w.zxy * 3.1 + seed * 4.3 + 20.0, 3); float m = smoothstep(0.46, 0.80, g);
		vec3 col = mix(vec3(0.10, 0.25, 1.5), vec3(1.5, 0.22, 1.1), smoothstep(0.35, 0.62, g2)); col = mix(col, vec3(0.2, 1.3, 1.4), smoothstep(0.60, 0.74, g2)); sum += col * m * st / r * 1.55 * smoothstep(1.05, 0.5, length(q));
		sum += vec3(1.5, 0.9, 0.8) * exp(-26.0 * dot(q, q)) * st / r * 1.6; }
	for (int k = 0; k < 3 * one; k++) { float z = 0.25 + 0.3 * float(k); vec3 q = (c + v * len * z) / r * (5.0 + 3.0 * float(k)) + seed * 3.0; vec3 id = floor(q); float h = h31(id + 5.0); vec2 o = fract(q.xy) - 0.5 - (vec2(h31(id + 1.0), h31(id + 2.0)) - 0.5) * 0.6; if (h > 0.62) sum += vec3(1.5, 1.6, 2.0) * smoothstep(0.13, 0.0, length(o)) * (h - 0.5) * 3.2; }
	return sum; }
vec3 stone(vec3 p, vec3 n, vec3 v, vec3 tint, vec3 deep) {
	vec3 r = reflect(v, n); float fr = 0.06 + 0.94 * pow(1.0 - max(dot(-v, n), 0.0), 4.0); vec3 sum = vec3(0.0);
	vec3 d = refract(v, n, 1.0 / 1.55); vec3 q = p - n * 0.01; float path = 0.0; vec3 c = vec3(1.0);
	for (int b = 0; b < 3 * one; b++) { float t = 0.0;
		for (int i = 0; i < 26 * one; i++) { float h = -gemd(q + d * t); if (h < 0.002) break; t += max(h, 0.006); }
		q += d * t; path += t; vec3 m = -gnrm(q); vec3 x = refract(d, m, 1.55); vec3 ab = exp(-deep * path);
		if (dot(x, x) > 0.1) { vec3 x2 = normalize(x + vec3(0.06, -0.03, 0.0)); sum += c * ab * vec3(spark(x).r, spark(normalize(x + x2)).g, spark(x2).b) * 0.80; c *= 0.42; } else c *= 0.95;
		d = reflect(d, m); q += m * 0.01; }
	sum += c * exp(-deep * path) * spark(d) * 0.4; return sum * tint + env(r) * fr; }

vec3 irid(float t) { return 0.5 + 0.5 * cos(6.2831 * (t + vec3(0.0, 0.33, 0.62))); }
// Green lightning in a tube: q.x along it (-1..1), q.y across it.
vec3 plasma(vec2 q, float seed) { vec3 c = vec3(0.0, 0.035, 0.028) + vec3(0.01, 0.36, 0.15) * exp(-4.5 * q.y * q.y) * (0.45 + 0.75 * fbm(q * 3.0 + seed * 7.0, 4));
	for (int i = 0; i < 3 * one; i++) { float k = float(i); float y = 0.95 * (fbm(vec2(q.x * 2.4 + seed * 5.0 + k * 9.0, k * 3.7), 4) - 0.47) * (1.6 - 0.5 * k) + 0.15 * sin(q.x * 5.0 + k * 2.1 + seed); float w = abs(q.y - y); c += vec3(0.10, 1.2, 0.45) * 0.022 / (w + 0.03) + vec3(1.6, 2.0, 1.5) * smoothstep(0.050, 0.012, w); }
	return c; }

vec4 scene4(vec2 uv) {
#if PART == 0
	vec3 v = normalize(vec3(0.0, -0.20, -1.0)); vec3 c = vec3(uv.x * 8.0, 1.2 - uv.y * 8.0, 0.0);
#else
	vec3 v = normalize(vec3(0.0, -0.16, -1.0)); vec3 c = vec3(uv.x * 3.2 - 1.6, 1.42 - uv.y * 3.2, 0.0);
#endif
	vec3 o = c - v * 3.0; float t = 0.6; vec2 h = vec2(0.0); bool hit = false;
	for (int i = 0; i < 150 * one; i++) { h = map(o + v * t); if (h.x < 0.0012) { hit = true; break; } t += h.x * 0.85; if (t > 5.4) break; }
	if (!hit) return vec4(0.0);
	vec3 p = o + v * t; vec3 n = nrm(p); float a = ao(p, n); vec3 l = normalize(KEY); float s = shade(p + n * 0.01, l); float df = max(dot(n, l), 0.0) * s; vec3 amb = mix(vec3(0.16, 0.13, 0.12), vec3(0.42, 0.46, 0.54), n.y * 0.5 + 0.5) * a; vec3 col = vec3(0.0); float m = h.y;
	float fr = pow(1.0 - max(dot(-v, n), 0.0), 4.0); vec3 hv = normalize(l - v); float sp = max(dot(n, hv), 0.0);
	if (m == GOLD) { col = metal(vec3(1.22, 0.74, 0.20), n, v, a, s) + vec3(0.20, 0.10, 0.008) * a; }
	else if (m == SILVER) col = metal(vec3(0.92, 0.95, 1.0), n, v, a, s);
	else if (m == IRON) col = metal(vec3(0.30, 0.17, 0.17), n, v, a, s) + vec3(0.03, 0.006, 0.006);
	else if (m == ROPE) { float f = vn3(p * vec3(34.0, 60.0, 60.0)); float f2 = vn3(p * 9.0); vec3 k = mix(vec3(0.34, 0.16, 0.045), vec3(0.86, 0.52, 0.20), 0.35 + 0.45 * f + 0.25 * f2); col = k * (df * 1.75 + amb * 1.2) * (0.35 + 0.65 * a) + k * fr * 0.15; }
	else if (m == WOOD) { vec3 w = p * vec3(5.0, 1.1, 5.0); float g = fbm3(w, 4); float ring = 0.5 + 0.5 * sin(g * 34.0 + p.x * 9.0); vec3 k = mix(vec3(0.22, 0.085, 0.028), vec3(0.62, 0.31, 0.12), 0.25 + 0.6 * ring * g + 0.35 * g); col = k * (df * 1.8 + amb * 1.2) * (0.3 + 0.7 * a) + vec3(0.5) * pow(sp, 40.0) * s * 0.5 + env(reflect(v, n)) * (0.02 + 0.16 * fr); }
	else if (m == ICE) col = stone(p, n, v, vec3(0.62, 0.98, 1.22), vec3(1.15, 0.30, 0.05)) + vec3(0.0, 0.07, 0.15);
	else if (m == RUBY) { vec3 r = reflect(v, n); vec3 b = refract(v, n, 0.62); float k = 0.5 + 0.5 * sin(dot(b, vec3(19.0, 23.0, 11.0)) + dot(p.xy, vec2(7.0, 5.0))); col = vec3(0.46, 0.003, 0.018) * (0.25 + 1.5 * k) + vec3(1.2, 0.06, 0.10) * pow(k, 5.0) * 0.9 + env(r) * (0.06 + 0.75 * fr); col *= 0.45 + 0.55 * a; }
#if SKIN == 5
	else if (m == PEARL) { float nv = max(dot(-v, n), 0.0); vec3 k = mix(vec3(1.0, 0.93, 0.88), irid(nv * 1.3 + n.y * 0.35), 0.22); col = k * (df * 0.95 + amb * 1.3 + 0.38) * (0.5 + 0.5 * a) + env(reflect(v, n)) * (0.05 + 0.5 * fr) + vec3(1.0) * pow(sp, 60.0) * s * 1.2 + vec3(0.9, 0.5, 0.6) * fr * 0.25;
#if PART == 1
		vec2 k2 = (p.xy - vec2(0.0, -0.40)) / 1.15; float kh = min(length(k2 - vec2(0.0, 0.07)) - 0.105, max(abs(k2.x) - 0.045 - 0.16 * max(0.03 - k2.y, 0.0), abs(k2.y + 0.07) - 0.12)); if (p.z > 0.3) { col = mix(col, metal(vec3(1.22, 0.74, 0.20), normalize(n + vec3(k2 * 1.6, 0.0)), v, 1.0, 1.0), smoothstep(0.055, 0.045, kh)); col = mix(col, vec3(0.02, 0.008, 0.012), smoothstep(0.006, -0.006, kh)); }
#endif
	}
	else if (m == SHELL) {
#if PART == 0
		vec2 q = vec2(mod(p.x + 1.0, 2.0) - 1.0 + 0.60, p.y);
#else
		vec2 q = vec2(p.y + 0.42 + 0.92, p.x) / 1.32;
#endif
		float an = atan(q.y, q.x); float t = length(q) / fanr(an); float band = 0.5 + 0.5 * sin(t * 24.0 + 1.5 * vn(vec2(an * 5.0, t * 3.0))); float rib = 0.5 + 0.5 * cos(an * 27.0);
		vec3 k = mix(vec3(1.0, 0.72, 0.60), vec3(1.0, 0.17, 0.24), smoothstep(0.15, 0.95, t)); k = mix(k, vec3(1.0, 0.80, 0.74), 0.42 * band * smoothstep(0.1, 0.5, t)); k *= mix(vec3(0.86, 0.62, 0.62), vec3(1.08), rib); k = mix(k, vec3(1.0, 0.90, 0.84), smoothstep(0.93, 0.99, t) * 0.8);
		float nv = max(dot(-v, n), 0.0); k = mix(k, irid(nv * 1.6 + t), 0.10); col = k * (df * 1.15 + amb * 1.2 + 0.42) * (0.55 + 0.45 * a) + env(reflect(v, n)) * (0.025 + 0.25 * fr) * (0.4 + 0.6 * a) + vec3(1.0, 0.9, 0.85) * pow(sp, 50.0) * s * 0.5; }
#endif
#if SKIN == 6
	else if (m == GUN) col = metal(vec3(0.34, 0.39, 0.47), n, v, a, s) + vec3(0.012, 0.016, 0.022);
	else if (m == NEON) col = vec3(0.10, 1.5, 0.55) * (0.7 + 0.5 * max(dot(-v, n), 0.0)) + vec3(0.5, 0.6, 0.5) * pow(max(dot(-v, n), 0.0), 6.0);
	else if (m == CORE) {
#if PART == 0
		float id = mod(floor((p.x + 1.0) / 2.0), 4.0); vec2 q = vec2((mod(p.x + 1.0, 2.0) - 1.0) / 0.46, p.y / 0.46); col = plasma(q, id + 1.0);
#else
		vec2 q = (p.xy - vec2(0.0, -0.42)) / 0.60; float an = atan(q.y, q.x); float rr = length(q); col = vec3(0.0, 0.04, 0.03) + vec3(0.01, 0.40, 0.17) * exp(-2.4 * rr * rr) * (0.5 + 0.8 * fbm(q * 3.2, 4));
		for (int i = 0; i < 7 * one; i++) { float k = float(i); float ta = k * 0.8976 + 1.7 * (fbm(vec2(rr * 2.6, k * 5.3), 4) - 0.47) + 0.2; float w = abs(sin((an - ta) * 0.5)) * 2.0 * rr; if (cos(an - ta) > 0.0) col += vec3(0.10, 1.2, 0.45) * 0.022 / (w + 0.03) + vec3(1.5, 1.9, 1.4) * smoothstep(0.045, 0.010, w); }
		vec2 k2 = q * 0.60 / 1.45; float kh = min(length(k2 - vec2(0.0, 0.07)) - 0.105, max(abs(k2.x) - 0.045 - 0.16 * max(0.03 - k2.y, 0.0), abs(k2.y + 0.07) - 0.12)); col = mix(col, metal(vec3(0.62, 0.68, 0.78), normalize(n + vec3(k2 * 1.6, 0.0)), v, 1.0, 1.0), smoothstep(0.055, 0.045, kh)); col = mix(col, vec3(0.004, 0.02, 0.014), smoothstep(0.006, -0.006, kh));
#endif
		col = col * (0.6 + 0.4 * a) + env(reflect(v, n)) * (0.05 + 0.6 * fr); }
#endif
#if SKIN == 3
	else if (m == ORB) {
#if PART == 0
		float id = floor((p.x + 1.0) / 2.0); vec3 q = vec3(mod(p.x + 1.0, 2.0) - 1.0, p.yz); float rr = 0.70; float seed = mod(id, 4.0) + 1.0;
#else
		vec3 q = p - vec3(0.0, -0.42, 0.0); float rr = 0.88; float seed = 2.4;
#endif
		vec3 d = refract(v, n, 0.75); col = nebula(q, d, rr, seed); col += env(reflect(v, n)) * (0.05 + 0.85 * fr) * (0.5 + 0.5 * a) + vec3(0.25, 0.35, 1.0) * fr * 0.7;
#if PART == 1
		vec2 k = q.xy; float kh = min(length(k - vec2(0.0, 0.10)) - 0.17, max(abs(k.x) - 0.07 - 0.10 * max(0.05 - k.y, 0.0), abs(k.y + 0.13) - 0.24)); col = mix(col, metal(vec3(1.22, 0.74, 0.20), normalize(n + vec3(k * 1.2, 0.0)), v, 1.0, 1.0), smoothstep(0.075, 0.065, kh)); col = mix(col, vec3(0.012, 0.01, 0.03), smoothstep(0.005, -0.005, kh));
#endif
	}
#endif
#if SKIN == 4
	else if (m == SCALE || m == LID) { float f = vn3(p * 12.0); vec3 k = mix(vec3(0.30, 0.012, 0.018), vec3(0.75, 0.05, 0.03), f);
		float hot = 0.0;
#if PART == 0
		float an = atan(p.z, p.y); float kk = floor(p.x); float best = 9.0; for (int i = -1; i <= 1 * one; i++) { float sk = kk + float(i); float q = abs(fract(an * 10.0 / (2.0 * PIE) + 0.5 * mod(sk, 2.0)) - 0.5) * 2.0; float dd = p.x - sk + 0.46 * q * q + 0.18; best = min(best, abs(dd)); } hot = (1.0 - smoothstep(0.0, 0.5, a)) * smoothstep(0.25, 0.0, best);
#endif
		col = k * (df * 1.05 + amb) * (0.35 + 0.65 * a) + env(reflect(v, n)) * vec3(1.0, 0.42, 0.30) * (0.022 + 0.40 * fr) * (0.4 + 0.6 * a) + vec3(1.0, 0.45, 0.22) * pow(sp, 40.0) * s * 0.30 + vec3(3.2, 0.75, 0.08) * hot; }
	else if (m == EYE) { vec2 q = p.xy - vec2(0.0, -0.42); float r = length(q); float an = atan(q.y, q.x); float f = fbm(vec2(an * 9.0, r * 4.0), 4); float g = vn(vec2(an * 26.0 / PIE, r * 2.5)); vec3 k = mix(vec3(1.9, 1.25, 0.18), vec3(1.5, 0.28, 0.02), smoothstep(0.08, 0.46, r + 0.16 * f)); k *= 0.55 + 0.95 * g; k = mix(k, vec3(0.16, 0.02, 0.0), smoothstep(0.42, 0.54, r)); k = mix(k, vec3(0.35, 0.05, 0.02), smoothstep(0.55, 0.75, r));
		float sl = abs(q.x) - 0.115 * pow(max(1.0 - abs(q.y) / 0.46, 0.0), 0.75); k = mix(k, vec3(2.2, 1.7, 0.4), smoothstep(0.06, 0.0, sl) * 0.55); k = mix(vec3(0.004), k, smoothstep(-0.006, 0.012, sl)); col = k * (0.35 + 0.65 * a) + env(reflect(v, n)) * (0.05 + 0.6 * fr); }
#endif
#if PART == 1 && SKIN < 2
	{ vec2 k = p.xy - vec2(0.0, -0.42 + (SKIN == 1 ? 0.05 : 0.02)); float z = SKIN == 1 ? 1.35 : 1.0; k /= z; float kh = min(length(k - vec2(0.0, 0.07)) - 0.105, max(abs(k.x) - 0.045 - 0.16 * max(0.03 - k.y, 0.0), abs(k.y + 0.07) - 0.12)); if (p.z > 0.3) { if (SKIN == 1) col = mix(col, metal(vec3(0.92, 0.95, 1.0), normalize(n + vec3(k * 1.6, 0.0)), v, 1.0, 1.0), smoothstep(0.065, 0.055, kh)); col = mix(col, vec3(0.012), smoothstep(0.006, -0.006, kh)); } }
#endif
	return vec4(pow(film(col * 1.18), vec3(0.70)), 1.0); }
