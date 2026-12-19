// Black: a polished slab of black marble with real gold veins.
float vein(vec2 q, float f, float sharp, float seed) { vec2 w = q + 0.34 * vec2(fbm(q * 1.7 + seed, 6), fbm(q * 1.7 + seed + 8.0, 6)) + 0.05 * vec2(fbm(q * 9.0 + seed, 4), fbm(q * 9.0 + 3.0 + seed, 4)); float v = abs(vn(w * f + seed) * 2.0 - 1.0); return pow(1.0 - min(v, 1.0), sharp); }
vec3 gold(vec2 p, out float g) { vec2 q = rot(-0.62) * p * vec2(1.0, 1.0); q.x *= 0.62;
	float diag = (p.x - 0.5) * 0.9 + (1.11 - p.y) * 0.55; float corner = smoothstep(0.5, 1.15, diag) + smoothstep(-0.48, -1.1, diag);
	float band = clamp(corner, 0.0, 1.0); float breakup = smoothstep(0.3, 0.6, fbm(p * 5.0 + 2.0, 5));
	float a = smoothstep(0.80, 0.93, vein(q, 2.6, 2.0, 1.0)) * (0.1 + band) * breakup * 1.5; float b = smoothstep(0.90, 0.985, vein(q * 1.5, 3.4, 1.2, 5.0)) * (0.2 + 0.9 * band); float c = smoothstep(0.965, 0.998, vein(q * 2.3 + 3.0, 4.6, 1.0, 9.0)) * (0.5 + 0.6 * band) * smoothstep(0.42, 0.6, fbm(p * 3.0 + 7.0, 4));
	float crush = smoothstep(0.02, 0.0, voro((p + 0.06 * vec2(fbm(p * 9.0, 4), fbm(p * 9.0 + 4.0, 4))) * 15.0).x) * smoothstep(0.55, 0.95, vein(q, 2.6, 2.0, 1.0)) * band;
	g = clamp(max(max(a, b), max(c, crush * 0.85)), 0.0, 1.0); return vec3(a, b, c); }
vec3 scene(vec2 p) {
	float cloudy = fbm(p * 3.0 + 2.0 * fbm(p * 2.0, 5), 7); float fine = fbm(p * 42.0, 4);
	vec3 base = mix(vec3(0.006, 0.005, 0.011), vec3(0.016, 0.0125, 0.026), smoothstep(0.35, 0.75, cloudy)); base *= 0.8 + 0.5 * fine;
	float smoke = smoothstep(0.7, 1.0, vein(rot(-0.62) * p, 1.9, 1.5, 14.0)) * 0.6; base += vec3(0.014, 0.012, 0.02) * smoke;
	float g; gold(p, g); float e = 0.0015; float gx; float gy; gold(p + vec2(e, 0), gx); gold(p + vec2(0, e), gy);
	float flake = fbm(p * 170.0, 3); vec3 n = normalize(vec3((g - gx) * 0.35, (g - gy) * 0.35, e * 34.0) + vec3(fbm(p * 70.0, 3) - 0.45, fbm(p * 70.0 + 6.0, 3) - 0.45, 0.0) * 0.55 * e * 34.0);
	vec3 l = normalize(vec3(-0.35, -0.6, 0.75)); float sp = pow(max(dot(n, normalize(l + vec3(0, 0, 1))), 0.0), 14.0); float env = 0.5 + 0.5 * sin((n.x * 2.2 + n.y * 3.0) * 2.4 + p.y * 3.4 + p.x * 2.0);
	vec3 au = mix(vec3(0.20, 0.095, 0.018), vec3(0.95, 0.60, 0.20), clamp(0.22 + 0.55 * env + 0.5 * (flake - 0.45), 0.0, 1.0)) + vec3(1.0, 0.82, 0.48) * sp * 0.75 * smoothstep(0.3, 0.65, flake);
	vec3 c = mix(base, au * 0.85, smoothstep(0.18, 0.62, g)); c += vec3(0.15, 0.08, 0.02) * smoothstep(0.0, 0.3, g) * 0.12;
	// The polish: a very soft window reflection sliding over the slab.
	vec2 r = rot(0.35) * (p - vec2(0.25, 0.35)); float gloss = smoothstep(0.42, 0.0, abs(r.x)) * smoothstep(0.8, 0.1, abs(r.y)); c += vec3(0.05, 0.045, 0.075) * gloss * 0.3;
	return pow(film(c * 1.05), vec3(0.4545)); }
