// Moonlit: a long-exposure night photograph over a lake.
const vec2 MOON = vec2(0.5, 0.515); const float MR = 0.112;
float craters(vec2 q) { float s = 0.0; float a = 1.0; for (int i = 0; i < 5 * one; i++) { vec2 n = floor(q); vec2 f = fract(q); for (int y = -1; y <= 1 * one; y++) for (int x = -1; x <= 1 * one; x++) { vec2 g = vec2(float(x), float(y)); vec2 r = h22(n + g + float(i) * 31.0); float rad = 0.12 + 0.3 * r.x * r.x; float d = length(g + r - f) / rad; if (h21(n + g + 5.0) > 0.45) s += a * (smoothstep(1.35, 1.0, d) * smoothstep(0.75, 1.0, d) * 0.6 - smoothstep(1.0, 0.3, d) * 0.5) * rad; } q = q * 1.9 + 3.3; a *= 0.6; } return s; }
float mh(vec2 q) { return craters(q * 3.0 + 1.0) * 0.2 + 0.05 * fbm(q * 14.0, 5); }
vec3 moon(vec2 q) { float r2 = dot(q, q); if (r2 > 1.0) return vec3(0); float z = sqrt(1.0 - r2); vec3 s = vec3(q, z); vec2 m = q / (0.62 + 0.38 * z) ; float e = 0.012; float h = mh(m);
	vec3 n = normalize(s + 0.55 * vec3(h - mh(m + vec2(e, 0)), h - mh(m + vec2(0, e)), 0.0) / e * 0.25);
	float maria = smoothstep(0.44, 0.62, fbm(m * 1.5 + vec2(4.3, 1.2), 5) + 0.12 * m.x * -1.0); float alb = mix(0.95, 0.5, maria) * (0.82 + 0.36 * fbm(m * 9.0, 5));
	vec2 ray = m - vec2(0.12, 0.62); alb += 0.16 * exp(-length(ray) * 5.0) + 0.1 * smoothstep(0.55, 0.9, vn(vec2(atan(ray.y, ray.x) * 7.0, 2.0))) * exp(-length(ray) * 1.8);
	float l = max(dot(n, normalize(vec3(-0.42, -0.4, 0.9))), 0.0); return vec3(1.0, 0.985, 0.94) * alb * pow(l, 0.75) * smoothstep(1.0, 0.975, r2); }
float cloud(vec2 p) { vec2 q = vec2(p.x * 1.5, p.y * 4.6); q += 0.55 * vec2(fbm(q * 1.4, 4), fbm(q * 1.4 + 5.0, 4)); return fbm(q * 1.7 + vec2(2.2, 0.6), 7); }
vec3 sky(vec2 p) {
	vec3 c = mix(vec3(0.006, 0.013, 0.045), vec3(0.03, 0.06, 0.15), smoothstep(0.1, 1.85, p.y));
	float milky = fbm(rot(0.7) * p * vec2(2.2, 5.0), 6); c += vec3(0.02, 0.026, 0.055) * smoothstep(0.42, 0.75, milky);
	float md = length(p - MOON); float lit = exp(-md * 3.4);
	for (int i = 0; i < 3 * one; i++) { float k = 42.0 + 46.0 * float(i); vec2 g = floor(p * k); vec2 r = h22(g + float(i) * 9.0); float s = h21(g + 77.0 + float(i)); vec2 f = fract(p * k) - 0.2 - 0.6 * r; float b = step(0.9, s) * pow(h21(g + 3.0), 9.0) * 1.6 + step(0.95, s) * 0.06; c += mix(vec3(1.0, 0.85, 0.7), vec3(0.7, 0.82, 1.0), r.x) * b * exp(-dot(f, f) * 190.0 / (1.0 + float(i))) * (1.0 - 0.75 * lit); }
	c += moon((p - MOON) / MR) * 0.85;
	c += vec3(0.42, 0.56, 0.95) * (0.13 * exp(-md * 7.0) + 0.1 * exp(-md * 2.6)) + vec3(0.8, 0.86, 1.0) * 0.2 * exp(-max(md - MR, 0.0) * 34.0) * smoothstep(MR * 0.98, MR * 1.01, md);
	float k = smoothstep(0.46, 0.74, cloud(p)); float band = smoothstep(0.35, 0.6, p.y) * smoothstep(1.0, 0.68, p.y) + 0.35;
	vec3 cc = vec3(0.028, 0.045, 0.1) + vec3(0.6, 0.7, 0.95) * (0.55 * exp(-md * 5.5) + 0.05); float edge = smoothstep(0.46, 0.6, cloud(p)) - smoothstep(0.6, 0.8, cloud(p + (MOON - p) * 0.04));
	return mix(c, cc * (0.75 + 0.6 * edge), k * band * 0.82 * (0.12 + 0.88 * smoothstep(MR * 0.9, MR * 2.1, md))); }
const float SHORE = 1.985;
float ridge(float x, float k) { return ridged(vec2(x * (1.1 + 0.5 * k) + k * 13.7, k * 3.1), 8); }
float pines(vec2 p, float scale, float base, float seed) { float m = 0.0; for (int o = -1; o <= 1 * one; o++) { float id = floor(p.x * scale) + float(o); float r = h11(id + seed); float cx = (id + 0.5 + 0.7 * (h11(id * 1.7 + seed) - 0.5)) / scale; float ht = (0.9 + 1.7 * r * r) / scale * 1.9; float top = base - ht; float v = (p.y - top) / ht; if (v > 0.0) { float tier = fract(v * (9.0 + 4.0 * r) + 0.4 * h11(id)); float w = ht * 0.2 * pow(v, 0.8) * (0.45 + 0.75 * tier) * (0.75 + 0.6 * vn(vec2(p.y * scale * 22.0, id * 5.0 + sign(p.x - cx)))); m = max(m, smoothstep(w, w * 0.8, abs(p.x - cx))); } } return max(m, smoothstep(base - 0.004, base, p.y)); }
vec3 land(vec2 p) { vec3 c = sky(p);
	for (int i = 0; i < 4 * one; i++) { float k = float(i); float y = 1.80 + 0.035 * k - ridge(p.x, k) * (0.27 - 0.045 * k); if (p.y > y) { float dep = p.y - y; float e = 0.004; float sl = (ridge(p.x + e, k) - ridge(p.x - e, k)) / e * exp(-dep * 26.0); vec2 q = vec2(p.x * 8.0 + k * 5.0, p.y * 9.0); float tex = ridged(q + 0.6 * vec2(fbm(q, 3), fbm(q + 5.0, 3)), 7); float lit = clamp(0.5 - sl * 0.06 + (tex - 0.45) * 1.1, 0.0, 1.0); float snow = smoothstep(0.36, 0.6, tex + 0.5 * exp(-dep * 18.0) - 0.07 * k) * (1.0 - k * 0.3);
		vec3 m = mix(vec3(0.013, 0.02, 0.05), vec3(0.04, 0.055, 0.11), lit) + vec3(0.28, 0.36, 0.56) * max(snow, 0.0) * lit * 0.5; float fog = (0.74 - 0.17 * k) * (0.35 + 0.65 * smoothstep(0.0, 0.17, dep)); m = mix(m, vec3(0.07, 0.105, 0.21), fog); c = mix(c, m, smoothstep(0.0, 0.0012, dep)); } }
	float mist = exp(-pow((p.y - 1.915) * 17.0, 2.0)) * (0.35 + 0.9 * fbm(vec2(p.x * 2.6, p.y * 16.0), 5)); c = mix(c, vec3(0.16, 0.21, 0.36), clamp(mist * 0.62, 0.0, 0.8));
	c = mix(c, vec3(0.012, 0.02, 0.045), pines(p, 46.0, SHORE, 3.0) * 0.92); return c; }
vec3 scene(vec2 p) { vec3 c;
	if (p.y < SHORE) c = land(p);
	else { float d = p.y - SHORE; float z = 1.0 / (d + 0.02); float rip = fbm(vec2(p.x * 9.0 * (0.4 + 0.02 * z), z * 5.0), 5) - 0.5; float rip2 = fbm(vec2(p.x * 40.0, z * 16.0), 3) - 0.5;
		vec2 q = vec2(p.x + rip * 0.02, SHORE - d * 1.1 - abs(rip) * 0.09 * smoothstep(0.0, 0.1, d)); c = land(q) * vec3(0.6, 0.68, 0.8) * 0.85;
		float path = exp(-pow((p.x - 0.5 + rip * 0.06) / (0.05 + d * 0.3), 2.0)); float gl = smoothstep(0.05, 0.3, rip2 + rip * 0.55); c += vec3(0.75, 0.83, 1.0) * path * (0.1 + 1.1 * gl) * smoothstep(0.0, 0.03, d) * 0.7; c = mix(vec3(0.11, 0.15, 0.27), c, smoothstep(0.0, 0.02, d) * 0.6 + 0.4); }
	// Nearer trees frame the corners.
	float side = min(p.x, 1.0 - p.x); float ground = 2.17 + 0.5 * smoothstep(0.04, 0.42, side); c = mix(c, vec3(0.002, 0.0035, 0.009), pines(p, 11.0, ground, 21.0));
	c += (h21(p * 913.0) - 0.5) * 0.004; return pow(film(c * 0.62), vec3(0.4545)); }
