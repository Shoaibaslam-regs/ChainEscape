const float PIE = 3.14159265;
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


// Premium Shop chain skins, as separate pieces so each can move on its own.
// PART: 0 moth wing, 1 moth body, 2 moth lock, 3 moth shackle, 4 plume link,
// 5 firebird wing, 6 firebird, 7 phoenix lock, 8 phoenix shackle, 9 eclipse
// moon, 10 eclipse joint, 11 eclipse lock, 12 eclipse shackle.
const float GOLD = 1.0; const float GLASS = 2.0; const float GEM = 3.0; const float FEATHER = 4.0; const float MOON = 5.0; const float DARK = 6.0; const float RIMFIRE = 7.0; const float OPAL = 8.0; const float FLAME = 9.0;
float ell(vec3 p, vec3 r) { float k0 = length(p / r); float k1 = length(p / (r * r)); return k0 * (k0 - 1.0) / max(k1, 0.0001); }
// --- Moth wing: polar lobes round the root. x: distance, y: 0..1 out, z: angle, w: which lobe
vec4 lobe(vec2 q, float dir, float reach, float k, float pw) { float a = atan(q.y, q.x) - dir; a = mod(a + PIE, 2.0 * PIE) - PIE; float r = length(q); float R = reach * pow(max(cos(clamp(a * k, -1.57, 1.57)), 0.0), pw) + 0.02; return vec4((r - R) * 0.55, r / R, a, R); }
float veins(vec2 q, vec4 l, float n, float span) { float r = length(q); float s = span / n; float a = l.z; float k = clamp(floor(a / s + 0.5), -n * 0.5, n * 0.5); float d = r * abs(sin(a - k * s - 0.05 * sin(r * 5.0)));
	d = min(d, abs(l.y - 0.60 - 0.05 * cos(a / s * 2.0 * PIE)) * l.w * 0.8); return d; }
float grow(float a, float c, float w) { a = (a - c) / w; return exp(-a * a); }
vec4 fore(vec2 q) { q -= vec2(0.10, 0.02); float a = atan(q.y, q.x) - 1.02; float r = length(q); float R = 1.10 * pow(max(cos(clamp(a * 1.62, -1.57, 1.57)), 0.0), 0.48) * (1.0 + 0.30 * grow(a, -0.22, 0.30) - 0.06 * grow(a, 0.28, 0.16)) + 0.03; R *= 1.0 + 0.012 * cos(a * 24.0) * smoothstep(0.2, 0.8, r); return vec4((r - R) * 0.5, r / R, a, R); }
vec4 hind(vec2 q) { q -= vec2(-0.04, 0.02); float a = atan(q.y, q.x); a = mod(a, 2.0 * PIE) - 2.28; float r = length(q); float R = 0.86 * pow(max(cos(clamp(a * 1.72, -1.57, 1.57)), 0.0), 0.46) * (1.0 + 0.42 * grow(a, 0.30, 0.085)) + 0.03; R *= 1.0 + 0.020 * cos(a * 19.0) * smoothstep(0.2, 0.7, r); return vec4((r - R) * 0.45, r / R, a, R); }
float vein(vec2 q, vec4 l, float n, float span) { float r = length(q); float st = span / n; float a = l.z + 0.05 * sin(r * 5.0); float k = clamp(floor(a / st + 0.5), -floor(n * 0.5), floor(n * 0.5)); float d = r * abs(sin(clamp(a - k * st, -1.5, 1.5)));
	float ar = abs(l.y - 0.50 - 0.05 * cos(a / st * 2.0 * PIE)) * l.w * 0.8; return min(d, max(ar, abs(a) * r - span * 0.5 * r)); }
vec2 wing(vec3 p) { vec2 q = p.xy; vec2 d = vec2(1e5, 0.0); vec4 f = fore(q); vec4 h = hind(q); float zh = p.z + 0.09; float bow = 0.05 * sin(clamp(f.y, 0.0, 1.0) * PIE); float zf = p.z - bow;
	float vf = vein(q - vec2(0.10, 0.02), f, 6.0, 1.62); float vh = vein(q - vec2(-0.04, 0.02), h, 5.0, 1.55);
	d = U(d, vec2(max(f.x, abs(zf) - 0.018) * 0.8, GLASS)); d = U(d, vec2(max(h.x, abs(zh) - 0.018) * 0.8, GLASS + 0.2));
	float tf = 0.042 - 0.014 * clamp(f.y, 0.0, 1.0); d = U(d, vec2((length(vec2(max(abs(f.x * 1.7) - 0.004, 0.0), zf)) - 0.046) * 0.7, GOLD)); d = U(d, vec2((length(vec2(h.x * 1.8, zh)) - 0.042) * 0.7, GOLD));
	d = U(d, vec2(max(length(vec2(vf, zf)) - tf, f.x) * 0.75, GOLD)); d = U(d, vec2(max(length(vec2(vh, zh)) - 0.032, h.x) * 0.75, GOLD)); return d; }
#if PART == 15
const float BARB = 0.0022; const float QUILL = 0.019;
#else
const float BARB = 0.007; const float QUILL = 0.030;
#endif
// --- One feather from a, along dir, length L, half width w.
vec3 leaf(vec3 p, vec2 a, float dir, float L, float w, float z0, float curl) { vec2 q = rot(-dir) * (p.xy - a); float u = clamp(q.x / L, 0.0, 1.0); q.y -= curl * u * u * L; float W = w * pow(max(sin(PIE * pow(u, 0.72) * 0.985 + 0.02), 0.0), 0.62);
	float y = abs(q.y); float z = p.z - z0 - 0.10 * (1.0 - (y * y) / (W * W + 0.001)) * w * 3.0; float barb = BARB * sin((q.x * 1.0 - y * 1.5) * 62.0);
	float d = max(max(y - W, -q.x), q.x - L); d = max(d, abs(z) - 0.030 - barb); float sh = max(length(vec2(y, z - 0.035)) - QUILL * (1.0 - 0.7 * u), max(-q.x - 0.02, q.x - L * 0.93)); return vec3(d * 0.6, sh * 0.8, u + 0.35 * y / max(w, 0.01)); }
void fea(inout vec2 d, vec3 p, vec2 a, float dir, float L, float w, float z0, float curl) { vec3 f = leaf(p, a, dir, L, w, z0, curl); d = U(d, vec2(f.x, FEATHER + 0.5 * clamp(f.z, 0.0, 0.98))); d = U(d, vec2(f.y, GOLD)); }
float plumage(vec3 p) { vec2 g = vec2(p.x * 15.0, p.y * 11.0); float row = floor(g.y); g.x += 0.5 * mod(row, 2.0); vec2 f = vec2(fract(g.x) - 0.5, fract(g.y)); return 0.030 * smoothstep(0.0, 0.9, f.y + 2.2 * (0.12 - f.x * f.x)) - 0.006; }
float shackle(vec3 p) { vec3 q = p - vec3(0.0, -0.10, 0.0); float s = q.y > 0.0 ? length(vec2(length(q.xy) - 0.56, q.z)) : length(vec2(abs(q.x) - 0.56, q.z)); return max(s, -(q.y + 0.80)); }
float rays(vec2 q, float n, float r0, float r1) { float s = 2.0 * PIE / n; float a = atan(q.y, q.x); a = abs(mod(a + s * 0.5, s) - s * 0.5); float r = length(q); float w = 0.42 * s * r0 * (1.0 - (r - r0) / (r1 - r0)); return max(r * sin(a) - max(w, 0.0), max(r - r1, r0 * 0.9 - r)) * 0.8; }

const float TITAN = 30.0; const float METEOR = 31.0; const float SPACE = 32.0; const float NEB = 33.0; const float BEAM = 34.0;
// Position next to the nearest of n things set round a ring of radius r0.
vec2 bolt(vec2 q, float n, float turn, float r0) { float s = 2.0 * PIE / n; float a = atan(q.y, q.x) - turn; a = mod(a + s * 0.5, s) - s * 0.5; return length(q) * vec2(cos(a), sin(a)) - vec2(r0, 0.0); }
// Moon ground on a unit ball: bowls with raised lips, three sizes.
float craters(vec3 q) { float h = 0.5 * (fbm3(q * 5.0 + 2.0, 4) - 0.5); float sc = 2.3; float am = 1.0;
	for (int i = 0; i < 3 * one; i++) { vec3 c = q * sc + float(i) * 7.3; vec3 ip = floor(c); float best = 9.0; float sz = 0.3; for (int x = 0; x < 8 * one; x++) { vec3 o = vec3(float(x & 1), float((x >> 1) & 1), float((x >> 2) & 1)); vec3 g = floor(c - 0.5) + o; vec3 w = vec3(h31(g + 1.0), h31(g + 5.0), h31(g + 9.0)) * 0.6 + 0.2; float rr = 0.20 + 0.30 * h31(g + 13.0); float dd = length(c - g - w) / rr; if (dd < best) best = dd; }
		h += am * (-1.1 * smoothstep(0.95, 0.35, best) + 0.75 * exp(-pow((best - 1.0) / 0.17, 2.0))); sc *= 2.1; am *= 0.52; }
	return h; }
// Looking out into space: drifting gas and stars.
vec3 gas(vec2 q, float seed) { vec2 w = q + 0.55 * vec2(fbm(q * 1.7 + seed, 4), fbm(q * 1.7 + seed + 9.0, 4)); float a = fbm(w * 2.6 + seed * 3.1, 5); float b = fbm(w * 2.1 + seed * 1.7 + 30.0, 5); float fil = ridged(w * 2.2 + seed, 5);
	vec3 c = vec3(0.006, 0.006, 0.030); c += vec3(0.22, 0.10, 1.25) * smoothstep(0.42, 0.78, a) * 0.75; c += vec3(1.20, 0.07, 0.62) * smoothstep(0.50, 0.80, b) * 0.75; c += vec3(0.04, 0.75, 1.15) * smoothstep(0.54, 0.84, a * 0.6 + fil * 0.55) * 0.6; c += vec3(1.6, 0.75, 0.45) * pow(fil, 3.0) * 0.55 * smoothstep(0.4, 0.6, b);
	for (int i = 0; i < 2 * one; i++) { vec2 g = q * (8.0 + 7.0 * float(i)) + seed; vec2 id = floor(g); float h = h21(id + 3.0); vec2 f = fract(g) - 0.5 - (h22(id) - 0.5) * 0.7; if (h > 0.62) c += vec3(1.9, 2.0, 2.4) * smoothstep(0.10 + 0.07 * h, 0.0, length(f)) * (h - 0.45) * 2.4; }
	return c; }
// Sun rays with a sharp ridge down the middle.
float spike(vec3 p, float n, float r0, float r1, float hw) { float s = 2.0 * PIE / n; float a = atan(p.y, p.x); a = mod(a + s * 0.5, s) - s * 0.5; float r = length(p.xy); float y = r * abs(sin(a)); float x = r * cos(a); float w = hw * clamp((r1 - x) / (r1 - r0), 0.0, 1.0); return max((y * 0.62 + abs(p.z) * 0.95 - w * 0.62), max(r0 - 0.06 - x, x - r1 + 0.015)) * 0.75; }
#if PART == 15
const float EYES = 20.0;
// --- The firebird as one solid model. pose: wing beat, wing-tip lag, yaw, spread
uniform vec4 pose = vec4(0.0, 0.0, 0.4, 1.0);
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
// A body covered in rows of small round feathers.
float down(vec3 p, float rows, float cols) { float y = p.y * rows; float row = floor(y); float a = atan(p.x, p.z) * cols / (2.0 * PIE) + 0.5 * mod(row, 2.0); float f = fract(a) - 0.5; float v = fract(y) - 1.3 * f * f; return 0.034 * smoothstep(1.0, 0.05, v) * smoothstep(-0.34, -0.02, v); }
vec2 bird(vec3 p) { vec2 d = vec2(1e5, 0.0); p.xz = rot(pose.z) * p.xz; p.yz = rot(0.20) * p.yz; vec3 b = vec3(abs(p.x), p.yz);
	// body, neck (an S that leans forward) and head
	float bod = smin(ell(p - vec3(0.0, 0.06, 0.06), vec3(0.37, 0.46, 0.37)), ell(p - vec3(0.0, -0.36, -0.06), vec3(0.22, 0.46, 0.20)), 0.30);
	bod = smin(bod, cone2(p, vec3(0.0, 0.34, 0.08), vec3(0.0, 0.70, -0.05), 0.22, 0.135) / 0.85, 0.28); bod = smin(bod, cone2(p, vec3(0.0, 0.70, -0.05), vec3(0.0, 0.98, 0.06), 0.135, 0.12) / 0.85, 0.10);
	vec3 h = p - vec3(0.0, 1.07, 0.12); bod = smin(bod, ell(h, vec3(0.165, 0.160, 0.195)), 0.10);
	float dn = down(p, 10.0, 18.0) * smoothstep(1.02, 0.80, p.y); d = U(d, vec2((bod - dn) * 0.62, FEATHER + 0.5 * clamp(0.10 + 9.0 * dn + 0.18 * smoothstep(0.2, 1.1, p.y), 0.0, 0.9)));
	d = U(d, vec2(cone2(h, vec3(0.0, -0.01, 0.14), vec3(0.0, -0.05, 0.34), 0.085, 0.045), GOLD)); d = U(d, vec2(cone2(h, vec3(0.0, -0.05, 0.34), vec3(0.0, -0.15, 0.40), 0.045, 0.006), GOLD));
	vec3 hb = vec3(abs(h.x), h.yz); d = U(d, vec2(length(hb - vec3(0.115, 0.035, 0.115)) - 0.046, EYES)); d = U(d, vec2(cone2(hb, vec3(0.06, 0.10, 0.19), vec3(0.15, 0.11, 0.04), 0.022, 0.016), GOLD));
	// crest: five plumes swept back, each ending in a gold bead
	for (int i = 0; i < 3 * one; i++) { float k = float(i); vec3 c = hb; c.x -= 0.02; c.xy = rot(0.30 * k) * (c.xy - vec2(0.0, 0.10)); float u = clamp(c.y / 0.62, 0.0, 1.0); c.z += 0.06 + 0.42 * u * u; float w = 0.012 + 0.055 * sin(PIE * pow(u, 1.6)); d = U(d, vec2((length(vec3(c.x, max(abs(c.y - 0.30) - 0.28, 0.0), c.z * 2.0)) - w) * 0.5, FEATHER + 0.5 * clamp(0.15 + 0.8 * u, 0.0, 0.95))); d = U(d, vec2((length(c - vec3(0.0, 0.62, 0.0)) - 0.036) * 0.6, GOLD)); }
	// collar and ruby on the chest
	vec3 k = p - vec3(0.0, 0.36, 0.04); k.yz = rot(0.35) * k.yz; d = U(d, vec2((length(vec2(length(k.xz * vec2(1.0, 1.05)) - 0.335, k.y)) - 0.042) * 0.9, GOLD)); d = U(d, vec2(ell(p - vec3(0.0, 0.17, 0.445), vec3(0.095, 0.125, 0.07)), GEM)); d = U(d, vec2(length(vec2(length((p.xy - vec2(0.0, 0.17)) * vec2(1.25, 1.0)) - 0.125, p.z - 0.440)) - 0.028, GOLD));
	// wings: turn at the shoulder, then curl toward the tip
	vec3 w = b - vec3(0.20, 0.20, -0.02); if (w.x > -0.5) { w.xz = rot(-pose.x) * w.xz; float bend = max(w.x, 0.0); w.z -= pose.y * bend * bend; w.y -= 0.0; float open = pose.w; vec2 f = vec2(1e5, 0.0);
		for (int i = 0; i < 8 * one; i++) { float j = float(i); float a = mix(0.25 - 0.10 * j, 1.10 - 0.205 * j, open); fea(f, w, vec2(0.98 - 0.045 * j, 0.40 - 0.035 * j), a, 1.42 - 0.055 * j, 0.155, 0.10 - 0.030 * j, -0.10); }
		for (int i = 0; i < 6 * one; i++) { float j = float(i); fea(f, w, vec2(0.74 - 0.125 * j, 0.22 - 0.02 * j), mix(-0.60, -0.52, open) - 0.145 * j, 1.02 - 0.065 * j, 0.145, -0.16 - 0.018 * j, 0.06); }
		for (int i = 0; i < 8 * one; i++) { float j = float(i); fea(f, w, vec2(1.02 - 0.125 * j, 0.42 - 0.030 * j), mix(0.10, 0.80, open) - 0.235 * j, 0.66 - 0.018 * j, 0.115, 0.16 - 0.01 * j, 0.0); }
		for (int i = 0; i < 7 * one; i++) { float j = float(i); fea(f, w, vec2(1.00 - 0.135 * j, 0.44 - 0.032 * j), mix(0.0, 0.55, open) - 0.22 * j, 0.36, 0.085, 0.21, 0.0); }
		float arm = min(cone2(w, vec3(0.0, 0.10, 0.12), vec3(0.62, 0.40, 0.16), 0.135, 0.095), cone2(w, vec3(0.62, 0.40, 0.16), vec3(1.10, 0.47, 0.18), 0.095, 0.055)); f = U(f, vec2(arm, FEATHER + 0.10)); f = U(f, vec2(min(cone2(w, vec3(0.04, 0.20, 0.17), vec3(0.62, 0.49, 0.20), 0.034, 0.030), cone2(w, vec3(0.62, 0.49, 0.20), vec3(1.14, 0.53, 0.21), 0.030, 0.012)), GOLD));
		f = U(f, vec2(ell(w - vec3(0.64, 0.42, 0.27), vec3(0.065, 0.065, 0.05)), GEM)); f.x *= 0.72; d = U(d, f); }
	// tail: long plumes that trail and curl, with a jewel eye at each end
	for (int i = 0; i < 3 * one; i++) { float j = float(i); vec3 t = b - vec3(0.02 + 0.05 * j, -0.58, -0.06); float L = 2.05 - 0.26 * j; float u = clamp(-t.y / L, 0.0, 1.1); t.z += 0.40 * u * u + 0.05 * j; float a = -1.5708 + 0.02 + 0.15 * j; float cu = 0.15 * j + 0.05; vec2 f = vec2(1e5, 0.0); fea(f, t, vec2(0.0), a, L, 0.150 - 0.014 * j, 0.0, cu); vec2 e = rot(a) * vec2(L * 0.86, cu * 0.74 * L); vec3 g = t - vec3(e, 0.05); f = U(f, vec2((length(vec2(length(g.xy) - 0.085, g.z)) - 0.026), GOLD)); f = U(f, vec2(ell(g, vec3(0.072, 0.072, 0.05)), GEM)); f.x *= 0.75; d = U(d, f); }
	for (int i = 0; i < 4 * one; i++) { float j = float(i); vec3 t = b - vec3(0.02 + 0.035 * j, -0.46, -0.02 - 0.02 * j); t.z += 0.10 * t.y * t.y; vec2 f = vec2(1e5, 0.0); fea(f, t, vec2(0.0), -1.50 + 0.24 * j, 0.82 - 0.05 * j, 0.115, 0.05, 0.12); d = U(d, f); }
	return d; }
#endif
vec2 map(vec3 p) { vec2 d = vec2(1e5, 0.0);
#if PART == 15
	d = bird(p);
#elif PART == 0
	d = wing(p);
#elif PART == 1
	d = U(d, vec2(ell(p - vec3(0.12, 0.0, 0.05), vec3(0.30, 0.17, 0.19)), GOLD));
	float seg = 0.018 * cos(p.x * 46.0); d = U(d, vec2((ell(p - vec3(-0.40, 0.0, 0.03), vec3(0.46, 0.125, 0.14)) - seg * 0.7) * 0.8, GOLD));
	d = U(d, vec2(length(p - vec3(0.48, 0.0, 0.05)) - 0.13, GOLD));
	d = U(d, vec2(ell(p - vec3(0.12, 0.0, 0.19), vec3(0.17, 0.11, 0.12)), GEM));
	vec3 b = vec3(p.x, abs(p.y), p.z); d = U(d, vec2(length(b - vec3(0.55, 0.07, 0.12)) - 0.045, GEM));
	d = U(d, vec2(cone2(b, vec3(0.56, 0.04, 0.05), vec3(0.80, 0.16, 0.08), 0.026, 0.020), GOLD)); d = U(d, vec2(cone2(b, vec3(0.80, 0.16, 0.08), vec3(0.96, 0.34, 0.08), 0.020, 0.016), GOLD)); d = U(d, vec2(length(b - vec3(0.97, 0.36, 0.08)) - 0.042, GOLD));
	d = U(d, vec2(length(vec2(length(p.xy - vec2(-0.93, 0.0)) - 0.11, p.z)) - 0.042, GOLD));
#elif PART == 2
	float r = length(p.xy); d = U(d, vec2((max(r - 0.78, abs(p.z) - 0.20) - 0.07), GOLD));
	d = U(d, vec2(length(vec2(r - 0.80, p.z - 0.16)) - 0.085, GOLD));
	float s = 2.0 * PIE / 20.0; float a = atan(p.y, p.x); float k = mod(a + s * 0.5, s) - s * 0.5; d = U(d, vec2(length(vec3(r * vec2(cos(k), sin(k)) - vec2(0.80, 0.0), p.z - 0.24)) - 0.060, GOLD));
	d = U(d, vec2(ell(p - vec3(0.0, 0.0, 0.18), vec3(0.66, 0.66, 0.30)), OPAL));
	float c = max(length(p.xy) - 0.62, 0.50 - length(p.xy - vec2(0.17, 0.10))); d = U(d, vec2(max(c, abs(p.z - 0.36 + 0.28 * r * r) - 0.07) * 0.7 - 0.012, GOLD));
#elif PART == 3 || PART == 8 || PART == 12
	float sh = shackle(p); vec3 q = p - vec3(0.0, -0.10, 0.0); float t = q.y > 0.0 ? atan(q.y, abs(q.x)) * 0.56 : q.y;
#if PART == 12
	float sg = abs(fract(t * 2.45 + 0.845) - 0.5) / 2.45; d = U(d, vec2(sh - 0.112, NEB)); d = U(d, vec2(max(sh - 0.150, 0.062 - sg) * 0.85 - 0.008, TITAN)); d = U(d, vec2(max(sh - 0.168, abs(sg - 0.085) - 0.020) * 0.85 - 0.006, TITAN + 0.2));
#else
	d = U(d, vec2((sh - 0.135 - 0.018 * sin(t * 30.0 + atan(q.z, length(q.xy) - 0.56) * 2.0)) * 0.8, GOLD));
#endif
#elif PART == 4
	vec3 b = vec3(p.x, abs(p.y), p.z);
	fea(d, b, vec2(0.50, 0.02), 2.36, 0.92, 0.17, -0.03, 0.16); fea(d, b, vec2(0.46, 0.02), 2.70, 1.16, 0.16, 0.03, 0.10); fea(d, b, vec2(0.42, 0.0), 3.00, 1.28, 0.13, 0.09, 0.03);
	d = U(d, vec2(ell(p - vec3(0.50, 0.0, 0.10), vec3(0.24, 0.20, 0.17)), GOLD)); d = U(d, vec2(ell(p - vec3(0.50, 0.0, 0.22), vec3(0.15, 0.12, 0.11)), GEM));
	d = U(d, vec2(cone2(p, vec3(0.62, 0.0, 0.08), vec3(0.92, 0.0, 0.04), 0.12, 0.05), GOLD));
#elif PART == 5
	vec2 r0 = vec2(-0.95, -0.55); for (int i = 0; i < 7 * one; i++) { float k = float(i); fea(d, p, r0 + vec2(0.07 * k, 0.05 * k * (1.0 - k * 0.05)), 1.42 - 0.215 * k, 1.42 + 0.50 * sin(k * 0.42) - 0.11 * k, 0.17, 0.02 * k - 0.1, -0.14); }
	for (int i = 0; i < 5 * one; i++) { float k = float(i); fea(d, p, r0 + vec2(0.04 * k, 0.02 * k), 1.30 - 0.25 * k, 0.78 - 0.04 * k, 0.14, 0.10 + 0.02 * k, -0.1); }
#elif PART == 6
	vec3 b = vec3(abs(p.x), p.y, p.z); fea(d, b, vec2(0.0, -0.10), -1.57, 1.02, 0.12, 0.0, 0.0); fea(d, b, vec2(0.04, -0.10), -1.30, 0.98, 0.11, -0.03, 0.20); fea(d, b, vec2(0.07, -0.08), -1.00, 0.84, 0.10, -0.06, 0.30);
	d = U(d, vec2((ell(p - vec3(0.0, 0.12, 0.05), vec3(0.19, 0.36, 0.17)) - plumage(p)) * 0.7, FEATHER + 0.5 * clamp(0.10 + 2.6 * (plumage(p) + 0.006) / 0.035 * 0.18 + 0.28 * (p.y + 0.2), 0.0, 0.95))); d = U(d, vec2((cone2(p, vec3(0.0, 0.34, 0.06), vec3(0.02, 0.62, 0.08), 0.12, 0.085) - plumage(p) * 0.6) * 0.8, FEATHER + 0.20)); d = U(d, vec2(length(p - vec3(0.03, 0.70, 0.08)) - 0.115, GOLD));
	d = U(d, vec2(cone2(p, vec3(0.10, 0.71, 0.09), vec3(0.27, 0.66, 0.09), 0.055, 0.008), GOLD)); d = U(d, vec2(length(p - vec3(0.06, 0.73, 0.18)) - 0.032, GEM));
	fea(d, p, vec2(0.0, 0.76), 1.75, 0.36, 0.05, 0.05, 0.2); fea(d, p, vec2(-0.03, 0.75), 2.15, 0.36, 0.05, 0.06, 0.2); fea(d, p, vec2(-0.05, 0.72), 2.55, 0.32, 0.05, 0.07, 0.2);
	d = U(d, vec2(ell(p - vec3(0.0, 0.14, 0.20), vec3(0.085, 0.12, 0.07)), GEM));
#elif PART == 7
	vec3 b = vec3(abs(p.x), p.y, p.z); fea(d, b, vec2(0.0, -0.45), -1.5708, 0.80, 0.17, -0.02, 0.0); fea(d, b, vec2(0.20, -0.42), -1.22, 0.76, 0.15, -0.07, 0.10); fea(d, b, vec2(0.40, -0.34), -0.86, 0.70, 0.14, -0.12, 0.18);
	float r = length(p.xy); d = U(d, vec2(max(r - 0.66, abs(p.z) - 0.16) - 0.06, GOLD)); d = U(d, vec2(length(vec2(r - 0.69, p.z - 0.15)) - 0.095, GOLD)); d = U(d, vec2(ell(p - vec3(0.0, 0.0, 0.16), vec3(0.60, 0.60, 0.30)), FLAME));
	float s8 = 2.0 * PIE / 8.0; float a8 = atan(p.y, p.x) + PIE / 8.0; float k8 = mod(a8 + s8 * 0.5, s8) - s8 * 0.5; vec3 g8 = vec3(r * vec2(cos(k8), sin(k8)) - vec2(0.69, 0.0), p.z - 0.24); d = U(d, vec2(length(g8) - 0.072, GEM));
	d = U(d, vec2(length(vec2(length(g8.xy) - 0.078, g8.z + 0.01)) - 0.022, GOLD));
#elif PART == 14
	fea(d, p, vec2(-1.0, -0.06), 0.0, 2.0, 0.30, 0.0, 0.10);
#elif PART == 9
	float r = length(p.xy); float mr = length(p);
	d = U(d, vec2((mr - 0.50 - craters(p / 0.50) * 0.017) * 0.7, MOON));
	d = U(d, vec2(max(r - 0.86, abs(p.z + 0.16) - 0.03), SPACE));
	float bz = max(abs(r - 0.885) - 0.105, abs(p.z) - 0.15); bz = max(bz, (abs(r - 0.885) + abs(p.z) * 0.8 - 0.175) * 0.78); float n8 = bolt(p.xy, 8.0, 0.0, 0.89).x;
	d = U(d, vec2(max(bz, -(length(bolt(p.xy, 8.0, 0.3927, 1.02)) - 0.055)) - 0.014, TITAN));
	d = U(d, vec2(max(length(bolt(p.xy, 8.0, 0.0, 0.89)) - 0.040, abs(p.z - 0.15) - 0.025) - 0.010, TITAN + 0.2));
	d = U(d, vec2(length(vec2(r - 0.775, p.z - 0.075)) - 0.022, BEAM));
#elif PART == 10
	float c = max(length(p.xy) - 0.72, 0.52 - length(p.xy - vec2(0.30, 0.0))); float flat_ = max(c + 0.02, abs(p.z) - 0.10); flat_ = max(flat_, (c + abs(p.z) - 0.045) * 0.72); d = U(d, vec2(flat_ * 0.8 - 0.020, METEOR));
	d = U(d, vec2(ell(p - vec3(0.20, 0.0, 0.02), vec3(0.275, 0.275, 0.20)), NEB)); float jr = length(p.xy - vec2(0.20, 0.0)); d = U(d, vec2(max(abs(jr - 0.315) - 0.050, abs(p.z) - 0.10) - 0.016, TITAN)); d = U(d, vec2(length(vec2(jr - 0.315, p.z - 0.115)) - 0.018, BEAM));
#elif PART == 11
	float r = length(p.xy); d = U(d, vec2((length(p - vec3(0.0, 0.0, 0.02)) - 0.46 - craters(p / 0.46 + 3.0) * 0.015) * 0.7, MOON)); d = U(d, vec2(max(r - 0.80, abs(p.z + 0.14) - 0.03), SPACE));
	float bz = max(abs(r - 0.86) - 0.135, abs(p.z) - 0.17); bz = max(bz, (abs(r - 0.86) + abs(p.z) * 0.8 - 0.205) * 0.78); d = U(d, vec2(bz - 0.016, METEOR));
	vec2 k = bolt(p.xy, 6.0, 0.5236, 0.90); vec3 b = vec3(k, p.z); d = U(d, vec2(rbox(b, vec3(0.195, 0.125, 0.235), 0.05), TITAN)); d = U(d, vec2(max(length(b.xy - vec2(0.03, 0.0)) - 0.052, abs(b.z - 0.235) - 0.03) - 0.008, TITAN + 0.2)); d = U(d, vec2(rbox(b - vec3(-0.115, 0.0, 0.235), vec3(0.018, 0.070, 0.014), 0.008), BEAM));
	d = U(d, vec2(max(abs(r - 0.70) - 0.030, abs(p.z) - 0.15) - 0.012, TITAN)); d = U(d, vec2(length(vec2(r - 0.665, p.z - 0.12)) - 0.020, BEAM));
#endif
	return d; }
vec3 nrm(vec3 p) { vec2 h = vec2(0.0012, -0.0012); return normalize(h.xyy * map(p + h.xyy).x + h.yyx * map(p + h.yyx).x + h.yxy * map(p + h.yxy).x + h.xxx * map(p + h.xxx).x); }
const vec3 KEY = vec3(-0.42, 0.66, 0.62);
// A photo studio: big soft light top left, a tall strip on the right, dark floor.
vec3 env(vec3 d) { vec3 c = mix(vec3(0.07, 0.06, 0.08), vec3(0.62, 0.68, 0.80), smoothstep(-0.35, 0.95, d.y));
	c += vec3(3.6, 3.4, 3.1) * smoothstep(0.80, 0.94, dot(d, normalize(KEY)));
	c += vec3(1.3, 1.5, 1.9) * smoothstep(0.10, 0.02, abs(d.x - 0.80)) * smoothstep(-0.6, 0.2, d.y);
	c += vec3(0.55, 0.36, 0.18) * smoothstep(-0.35, -0.95, d.y); c *= 1.0 - 0.55 * smoothstep(0.10, 0.0, abs(d.y + 0.08)) * smoothstep(0.9, 0.3, d.z); c += vec3(0.50, 0.46, 0.42) * smoothstep(0.55, 1.0, d.z) * (0.75 + 0.6 * d.y - 0.5 * d.x); return c; }
float ao(vec3 p, vec3 n) { float o = 0.0; float w = 1.0; for (int i = 1; i <= 5 * one; i++) { float h = 0.05 * float(i); o += w * max(h - map(p + n * h).x, 0.0); w *= 0.72; } return clamp(1.0 - 2.6 * o, 0.0, 1.0); }
float shade(vec3 p, vec3 l) { float t = 0.03; float r = 1.0; for (int i = 0; i < 22 * one; i++) { float h = map(p + l * t).x; r = min(r, 9.0 * h / t); t += clamp(h, 0.02, 0.16); if (r < 0.01 || t > 2.2) break; } return clamp(r, 0.0, 1.0); }

vec3 metal(vec3 f, vec3 n, vec3 v, float a, float s) { vec3 r = reflect(v, n); float fr = pow(1.0 - max(dot(-v, n), 0.0), 5.0); vec3 e = env(r) * 0.72 + env(normalize(r + n * 0.7)) * 0.34; return e * mix(f, vec3(1.0), fr * 0.7) * (0.28 + 0.72 * a) * (0.62 + 0.38 * s); }
vec3 irid(float t) { return 0.5 + 0.5 * cos(6.2831 * (t + vec3(0.0, 0.33, 0.62))); }

float keyhole(vec2 k) { return min(length(k - vec2(0.0, 0.07)) - 0.105, max(abs(k.x) - 0.045 - 0.16 * max(0.03 - k.y, 0.0), abs(k.y + 0.07) - 0.12)); }
#if PART == 13
vec4 scene4(vec2 uv) { vec2 q = uv * 2.6 - 1.3; float r = length(q); float an = atan(q.y, q.x); float sw = an + 1.9 * log(r + 0.05); vec2 c = vec2(cos(sw), sin(sw)); float f = fbm(c * 2.6 + vec2(r * 5.0, 3.0), 5); float f2 = ridged(c * 3.4 + r * 3.0 + 9.0, 4);
	float band = smoothstep(0.36, 0.46, r) * smoothstep(1.22, 0.50, r); float I = band * (0.25 + 1.5 * smoothstep(0.30, 0.75, f) + 0.9 * f2); vec3 k = mix(vec3(2.6, 1.9, 1.0), vec3(1.9, 0.55, 0.05), smoothstep(0.40, 0.66, r)); k = mix(k, vec3(0.75, 0.10, 0.28), smoothstep(0.62, 0.95, r)); k = mix(k, vec3(0.22, 0.05, 0.50), smoothstep(0.85, 1.15, r));
	float ring = exp(-pow((r - 0.40) / 0.022, 2.0)); vec3 col = k * (0.45 + 0.9 * I) + vec3(3.2, 2.5, 1.5) * ring; float al = clamp(I * 1.1 + ring, 0.0, 1.0); float hole = smoothstep(0.40, 0.375, r); col = mix(col, vec3(0.0), hole); al = max(al, hole); return vec4(pow(film(col), vec3(0.72)), al); }
#elif PART == 15
vec3 plume(float u, vec3 n, vec3 v, float df, vec3 amb, float a, float nv) { vec3 k = mix(vec3(0.30, 0.004, 0.030), vec3(0.95, 0.035, 0.015), smoothstep(0.02, 0.40, u)); k = mix(k, vec3(1.75, 0.26, 0.012), smoothstep(0.38, 0.76, u)); k = mix(k, vec3(2.5, 0.88, 0.08), smoothstep(0.76, 1.05, u));
	float back = pow(1.0 - nv, 3.0); return k * (df * 1.55 + amb * 0.95 + 0.10) * (0.16 + 0.84 * a) + k * 0.16 * smoothstep(0.5, 1.0, u) + vec3(1.6, 0.42, 0.05) * back * 0.40 * a + env(reflect(v, n)) * vec3(1.0, 0.58, 0.34) * (0.035 + 0.22 * back) * a; }
vec4 scene4(vec2 uv) { vec3 o = vec3(0.0, 0.0, 10.0); vec3 v = normalize(vec3(uv.x * 6.2 - 3.1, 2.95 - uv.y * 6.2, 0.0) - o); o.y -= 0.0; float t = 6.6; vec2 h = vec2(0.0); bool hit = false;
	for (int i = 0; i < 190 * one; i++) { h = map(o + v * t); if (h.x < 0.0016) { hit = true; break; } t += h.x * 0.85; if (t > 13.2) break; }
	if (!hit) return vec4(0.0);
	vec3 p = o + v * t; vec3 n = nrm(p); if (dot(n, v) > 0.0) n = -n; float a = ao(p, n); a *= 0.55 + 0.45 * smoothstep(0.0, 0.30, map(p + n * 0.30).x); vec3 l = normalize(KEY); float s = shade(p + n * 0.02, l); float df = max(dot(n, l), 0.0) * s; vec3 amb = mix(vec3(0.20, 0.10, 0.10), vec3(0.42, 0.42, 0.50), n.y * 0.5 + 0.5) * a; float nv = max(dot(-v, n), 0.0); float fr = pow(1.0 - nv, 4.0); float sp = max(dot(n, normalize(l - v)), 0.0); vec3 col;
	if (h.y == GOLD) col = metal(vec3(1.22, 0.74, 0.20), n, v, a, s) + vec3(0.20, 0.10, 0.008) * a;
	else if (h.y == GEM) { float thru = pow(max(dot(n, normalize(vec3(0.42, -0.62, 0.55))), 0.0), 2.5); col = vec3(0.50, 0.003, 0.02) * (0.5 + 0.8 * nv) + vec3(2.6, 0.22, 0.10) * thru * 0.75 + env(reflect(v, n)) * (0.07 + 0.75 * fr) + vec3(1.4) * pow(sp, 80.0); }
	else if (h.y == EYES) col = vec3(0.015, 0.006, 0.004) + vec3(1.6, 0.6, 0.05) * smoothstep(0.75, 0.35, nv) * 0.6 + vec3(2.5) * pow(sp, 60.0) + env(reflect(v, n)) * 0.06;
	else col = plume((h.y - FEATHER) * 2.0, n, v, df, amb, a, nv);
	return vec4(pow(film(col * 1.22), vec3(0.74)), 1.0); }
#else
vec4 scene4(vec2 uv) { vec3 v = normalize(vec3(0.0, -0.10, -1.0)); vec3 c = vec3(uv.x * 2.6 - 1.3, 1.3 - uv.y * 2.6, 0.0); vec3 o = c - v * 2.0; float t = 0.6; vec2 h = vec2(0.0); bool hit = false;
	for (int i = 0; i < 170 * one; i++) { h = map(o + v * t); if (h.x < 0.0011) { hit = true; break; } t += h.x * 0.8; if (t > 3.6) break; }
	if (!hit) return vec4(0.0);
	vec3 p = o + v * t; vec3 n = nrm(p); float a = ao(p, n); vec3 l = normalize(KEY); float s = shade(p + n * 0.01, l); float df = max(dot(n, l), 0.0) * s; vec3 amb = mix(vec3(0.16, 0.13, 0.12), vec3(0.42, 0.46, 0.54), n.y * 0.5 + 0.5) * a; float nv = max(dot(-v, n), 0.0); float fr = pow(1.0 - nv, 4.0); vec3 hv = normalize(l - v); float sp = max(dot(n, hv), 0.0); vec3 col = vec3(0.0); float m = h.y; vec3 r = reflect(v, n);
	vec3 gold = metal(vec3(1.22, 0.74, 0.20), n, v, a, s) + vec3(0.20, 0.10, 0.008) * a;
	if (m == GOLD) col = gold;
	else if (m >= GLASS && m < GLASS + 0.5) { vec2 q = p.xy; bool hd = m > GLASS + 0.1; vec4 w = hd ? hind(q) : fore(q); float y = w.y; float g = fbm(q * 4.0, 4); vec3 A = hd ? vec3(0.55, 0.03, 1.10) : vec3(0.20, 0.05, 1.15); vec3 B = hd ? vec3(1.45, 0.16, 1.05) : vec3(0.02, 0.48, 1.65); vec3 D = hd ? vec3(1.70, 0.55, 0.85) : vec3(0.06, 1.35, 1.45);
		vec3 k = mix(A, B, smoothstep(0.14, 0.52, y + 0.22 * (g - 0.45))); k = mix(k, D, smoothstep(0.50, 0.80, y + 0.18 * (g - 0.45))); float fib = 0.82 + 0.36 * vn(vec2(w.z * 46.0, y * 2.0)); k *= fib; float edge = smoothstep(0.785, 0.83, y + 0.02 * cos(w.z * 24.0)); k = mix(k, vec3(0.055, 0.012, 0.20), edge);
		float st = 0.135; float an = mod(w.z + st * 0.5, st) - st * 0.5; float pe = length(vec2(an * w.w * 0.92, (y - 0.895) * w.w)); k += vec3(1.8, 1.7, 2.1) * smoothstep(0.034, 0.022, pe);
		vec3 tw = h22(floor(q * 13.0)).xyx; vec2 sp2 = fract(q * 13.0) - 0.5 - (tw.xy - 0.5) * 0.6; k += vec3(1.3, 1.3, 1.6) * smoothstep(0.13, 0.0, length(sp2)) * step(0.80, h21(floor(q * 13.0) + 3.0)) * (1.0 - edge);
		vec3 fn = normalize(n + vec3(0.10 * (vn(q * 5.0) - 0.5), 0.14 * (vn(q * 5.0 + 9.0) - 0.5), 0.0)); k *= mix(vec3(1.0), irid(y * 0.9 + fn.y * 1.5) * 1.8, 0.16); col = k * (0.50 + 0.22 * df + 0.5 * a) + env(reflect(v, fn)) * (0.05 + 0.5 * fr) + vec3(1.0) * pow(max(dot(fn, hv), 0.0), 60.0) * 0.8; }
	else if (m == GEM) {
#if PART <= 2
		vec3 lo = vec3(0.14, 0.01, 0.42); vec3 hi = vec3(1.5, 0.35, 2.4);
#elif PART <= 8
		vec3 lo = vec3(0.42, 0.003, 0.015); vec3 hi = vec3(2.6, 0.22, 0.08);
#else
		vec3 lo = vec3(0.75, 0.16, 0.005); vec3 hi = vec3(2.8, 1.4, 0.16);
#endif
		float thru = pow(max(dot(n, normalize(vec3(0.42, -0.62, 0.55))), 0.0), 2.5); col = lo * (0.5 + 0.8 * nv) + hi * thru * 0.75 + env(r) * (0.07 + 0.75 * fr) + vec3(1.2) * pow(sp, 80.0); }
	else if (m >= FEATHER && m < FEATHER + 0.5) { float u = (m - FEATHER) * 2.0; float f = vn(p.xy * 26.0); vec3 k = mix(vec3(0.42, 0.006, 0.02), vec3(1.10, 0.07, 0.015), smoothstep(0.08, 0.58, u)); k = mix(k, vec3(1.65, 0.46, 0.03), smoothstep(0.48, 0.88, u)); k = mix(k, vec3(1.9, 0.95, 0.10), smoothstep(0.88, 1.06, u)); col = k * (df * 0.95 + amb * 0.9 + 0.34) * (0.35 + 0.65 * a) * (0.86 + 0.28 * f) + env(r) * vec3(1.0, 0.62, 0.35) * (0.06 + 0.30 * fr) * a + k * 0.28 * smoothstep(0.5, 1.0, u); }
	else if (m == OPAL) { float g = fbm(p.xy * 2.4 + 3.0, 4); vec3 k = mix(vec3(0.62, 0.72, 1.05), irid(g * 2.6 + nv * 0.8), 0.62); k = mix(k, vec3(0.95, 0.92, 1.1), 0.20); col = k * (df * 0.75 + amb * 0.9 + 0.50) + env(r) * (0.05 + 0.6 * fr) + vec3(1.0) * pow(sp, 60.0) * 1.1; vec2 q = p.xy / 1.55; float kh = keyhole(q + vec2(-0.10, 0.02)); col = mix(col, gold, smoothstep(0.060, 0.048, kh)); col = mix(col, vec3(0.02, 0.01, 0.06), smoothstep(0.006, -0.006, kh)); }
	else if (m == FLAME) { vec2 q = p.xy; float g = fbm(vec2(q.x * 3.4, q.y * 2.0 - 1.0) + 0.5 * fbm(q * 4.0, 3), 4); float hgt = smoothstep(-0.5, 0.45, q.y); vec3 k = mix(vec3(2.1, 1.35, 0.30), vec3(1.5, 0.28, 0.02), smoothstep(0.25, 0.62, g + 0.30 * length(q + vec2(0.0, 0.2)))); k = mix(k, vec3(0.62, 0.02, 0.02), smoothstep(0.55, 0.9, g + 0.45 * hgt)); col = k * (0.55 + 0.45 * a) + env(r) * (0.06 + 0.7 * fr) + vec3(1.0) * pow(sp, 60.0) * 0.8; float kh = keyhole((q + vec2(0.0, 0.14)) / 1.35); col = mix(col, gold, smoothstep(0.060, 0.048, kh)); col = mix(col, vec3(0.05, 0.004, 0.0), smoothstep(0.006, -0.006, kh)); }
	else if (m == MOON) {
		float hgt = craters(p / 0.48); float g = fbm3(p * 9.0, 4); vec3 k = mix(vec3(0.030, 0.027, 0.048), vec3(0.170, 0.155, 0.215), smoothstep(-0.7, 0.8, hgt) * 0.7 + 0.35 * (g - 0.3)); float rim = pow(1.0 - nv, 2.6); vec2 dirn = normalize(p.xy + 0.0001); float hot = pow(max(dot(dirn, normalize(vec2(0.66, 0.75))), 0.0), 3.0);
		col = k * (df * 1.35 + amb * 0.75) * (0.35 + 0.65 * a) + mix(vec3(0.55, 0.30, 1.5), vec3(3.0, 2.2, 1.7), hot) * rim * (0.45 + 1.1 * hot);
#if PART == 11
		float kh = keyhole((p.xy + vec2(0.0, 0.01)) / 1.35); col += vec3(0.75, 0.38, 1.7) * exp(-max(kh, 0.0) * 12.0) * 0.9; col = mix(col, mix(vec3(2.6, 2.3, 3.0), vec3(1.7, 0.9, 3.0), smoothstep(-0.02, -0.14, kh)), smoothstep(0.010, -0.008, kh));
#endif
	}
	else if (m == SPACE) { vec2 q = p.xy; float rr = length(q);
#if PART == 11
		float R = 0.46; float seed = 4.7;
#else
		float R = 0.50; float seed = 1.3;
#endif
		float an = atan(q.y, q.x); vec2 dn = vec2(cos(an), sin(an)); float str = 0.45 + 1.1 * fbm(dn * 5.0 + 3.0, 4); float x = max(rr - R, 0.0); col = gas(q * 1.15, seed) * 0.62 + vec3(2.8, 2.2, 2.7) * exp(-x * 42.0) + vec3(0.75, 0.26, 1.60) * exp(-x * 11.0) * str * (0.35 + 0.9 * fbm(dn * 13.0, 3)); float fl = length(q - normalize(vec2(0.66, 0.75)) * (R + 0.015)); col += vec3(3.4, 2.8, 2.2) * exp(-fl * fl * 180.0) + vec3(1.2, 0.55, 0.50) * exp(-fl * 9.0); col *= 0.45 + 0.55 * a; }
	else if (m == NEB) { vec3 b = refract(v, n, 0.70); col = gas((p.xy + b.xy * 0.35) * 1.9, 7.1) * 1.05 + vec3(0.10, 0.04, 0.30) + env(r) * (0.05 + 0.70 * fr) + vec3(1.3) * pow(sp, 70.0); col *= 0.55 + 0.45 * a; }
	else if (m >= TITAN && m < TITAN + 0.5) { float br = fbm(vec2(atan(p.y, p.x) * 3.0, length(p.xy) * 60.0), 3); vec3 f = m > TITAN + 0.1 ? vec3(0.78, 0.80, 0.90) : mix(vec3(0.20, 0.20, 0.30), vec3(0.36, 0.36, 0.50), br); col = metal(f, normalize(n + 0.05 * (br - 0.5)), v, a, s); col = mix(col, col * (0.55 + 1.1 * irid(nv * 0.9 + 0.62)), 0.30) + vec3(0.008, 0.007, 0.02); }
	else if (m == METEOR) { // etched meteorite iron: long crystals crossing at sixty degrees
		vec2 q = p.xy * 11.0 + 0.22 * (fbm(p.xy * 3.0, 3) - 0.5); float lay = 0.0; float edge = 0.0; for (int i = 0; i < 3 * one; i++) { vec2 u = rot(1.0472 * float(i) + 0.35) * q; float row = floor(u.y); float len = floor(u.x * 0.17 + h11(row + 9.0 * float(i)) * 5.0); float on = step(0.50, h21(vec2(row, len) + 17.0 * float(i))); float f = abs(fract(u.y) - 0.5); if (on > 0.5) { lay = 0.30 + 0.70 * h21(vec2(len, row) + 5.0 + float(i)); edge = smoothstep(0.36, 0.48, f); } }
		vec3 f = mix(vec3(0.085, 0.078, 0.135), vec3(0.78, 0.76, 0.92), lay * lay); f = mix(f, vec3(0.10, 0.09, 0.14), edge * 0.8); vec3 tn = normalize(n + vec3(0.30 * (lay - 0.5), 0.22 * (lay - 0.4), 0.0)); col = metal(f, tn, v, a, s) * 1.05 + vec3(0.010, 0.006, 0.022); }
	else if (m == BEAM) col = vec3(0.60, 0.20, 2.1) * (0.75 + 0.5 * nv) + vec3(0.35, 0.40, 0.4) * pow(nv, 8.0);
	else if (m == DARK) { col = metal(vec3(0.17, 0.15, 0.24), n, v, a, s) + vec3(0.008, 0.006, 0.016); }
	else if (m == RIMFIRE) { float an = atan(p.y, p.x); float g = vn(vec2(an * 5.0, 3.0)); col = mix(vec3(1.9, 0.50, 0.03), vec3(2.6, 1.35, 0.22), g); }
	return vec4(pow(film(col * 1.15), vec3(0.72)), 1.0); }
#endif
