// Black: deep space. A golden ringed planet above, a night world below.
const vec2 SAT = vec2(0.60, 0.545); const float SR = 0.118;
vec3 stars(vec2 p) { vec3 c = vec3(0);
	for (int i = 0; i < 4 * one; i++) { float k = 34.0 + 40.0 * float(i); vec2 g = floor(p * k); vec2 r = h22(g + float(i) * 9.0); float s = h21(g + 77.0 + float(i)); vec2 f = fract(p * k) - 0.2 - 0.6 * r;
		float b = step(0.86, s) * (pow(h21(g + 3.0), 9.0) * 2.4 + 0.045); c += mix(vec3(1.0, 0.8, 0.55), vec3(0.7, 0.8, 1.0), r.x) * b * exp(-dot(f, f) * 170.0 / (1.0 + float(i) * 0.7)); }
	return c; }
vec3 nebula(vec2 p) { vec2 q = rot(0.62) * (p - vec2(0.5, 1.1)); vec2 w = q + 0.35 * vec2(fbm(q * 2.4 + 2.0, 6) - 0.5, fbm(q * 2.4 + 8.0, 6) - 0.5);
	float band = exp(-pow(w.x * 2.5, 2.0)); float a = fbm(w * 3.2 + 4.0, 8); float b = fbm(w * 5.5 + vec2(9.0, 2.0) + a, 8); float dust = ridged(w * 3.0 + 1.5 * a, 7);
	vec3 c = vec3(0.15, 0.07, 0.30) * pow(a, 2.0) * 1.5 + vec3(0.55, 0.26, 0.10) * pow(b, 3.4) * 3.2 * smoothstep(0.35, 0.7, a) + vec3(0.06, 0.12, 0.32) * pow(1.0 - a, 3.0) * 0.8;
	c *= band * 1.25 + 0.12; c *= 1.0 - 0.85 * smoothstep(0.42, 0.8, dust) * band; c += vec3(0.5, 0.38, 0.28) * pow(band, 5.0) * pow(a, 3.0) * 0.5; return c; }
float ringd(float r) { float u = (r - 1.28) / 1.05; if (u < 0.0 || u > 1.0) return 0.0; float n = 0.5 + 0.5 * vn(vec2(u * 46.0, 3.0)); n *= 0.6 + 0.4 * vn(vec2(u * 150.0, 9.0));
	return n * smoothstep(0.0, 0.1, u) * smoothstep(1.0, 0.93, u) * (1.0 - 0.93 * smoothstep(0.025, 0.012, abs(u - 0.66))) * (0.55 + 0.45 * smoothstep(0.12, 0.4, u)); }
vec4 saturn(vec2 p) { vec2 q = rot(-0.36) * (p - SAT) / SR; q.y = -q.y; if (dot(q, q) > 7.0) return vec4(0); vec3 L = normalize(vec3(-0.72, 0.42, 0.5)); float tl = 0.30; float ct = cos(tl); float st = sin(tl);
	mat3 M = mat3(vec3(1, 0, 0), vec3(0, ct, st), vec3(0, -st, ct)); vec3 ro = M * vec3(q, 5.0); vec3 rd = M * vec3(0, 0, -1); vec3 l = M * L; vec4 o = vec4(0);
	float r2 = dot(q, q); float ts = 99.0; if (r2 < 1.0) { ts = 5.0 - sqrt(1.0 - r2); vec3 n = ro + rd * ts; float lat = n.y + 0.012 * (fbm(vec2(atan(n.z, n.x) * 5.0, n.y * 22.0), 5) - 0.5);
		float bands = 0.5 * vn(vec2(lat * 9.0, 1.0)) + 0.32 * vn(vec2(lat * 24.0, 4.0)) + 0.18 * vn(vec2(lat * 70.0, 7.0)); vec3 a = mix(vec3(0.42, 0.20, 0.06), vec3(1.0, 0.74, 0.38), smoothstep(0.2, 0.75, bands)); a *= 1.0 - 0.35 * smoothstep(0.75, 1.0, abs(n.y));
		float d = max(dot(n, l), 0.0); float sh = 1.0; float tr = -n.y / l.y; if (tr > 0.0) sh = 1.0 - 0.8 * ringd(length((n + l * tr).xz)); float fres = pow(1.0 - sqrt(1.0 - r2), 3.0);
		o = vec4(a * (0.012 + 1.25 * pow(d, 0.85) * sh) + vec3(0.9, 0.6, 0.3) * fres * d * 0.35, smoothstep(1.0, 0.985, r2)); }
	float tp = -ro.y / rd.y; if (tp > 0.0 && tp < ts) { vec3 h = ro + rd * tp; float a = ringd(length(h.xz)); float b = dot(h, l); float sh = (b < 0.0) ? smoothstep(0.96, 1.03, length(h - l * b)) : 1.0; float f = vn(vec2(length(h.xz) * 30.0, 2.0));
		vec3 rc = mix(vec3(0.62, 0.42, 0.24), vec3(1.0, 0.84, 0.6), f) * (0.02 + 0.85 * sh); o = vec4(mix(o.rgb * o.a, rc, a) / max(a + o.a * (1.0 - a), 0.001), a + o.a * (1.0 - a)); }
	return o; }
const vec2 EC = vec2(0.30, 3.50); const float ER = 1.58;
vec3 world(vec2 p, vec3 c) { vec2 q = (p - EC) / ER; q.y = -q.y; float r = length(q); vec3 L = normalize(vec3(0.80, 0.42, -0.62)); float side = smoothstep(-0.35, 0.75, dot(normalize(q), L.xy));
	if (r < 1.0) { vec3 n = vec3(q, sqrt(1.0 - r * r)); vec3 s = n; s.yz = rot(0.9) * s.yz; vec2 m = s.xy * 5.0; float land = fbm(m * 1.3 + 3.0, 8); float ld = smoothstep(0.47, 0.50, land); float d = dot(n, L);
		float day = smoothstep(-0.06, 0.22, d); float cl = smoothstep(0.46, 0.78, fbm(m * 2.2 + 1.2 * vec2(fbm(m * 2.0, 5), fbm(m * 2.0 + 4.0, 5)), 8));
		vec3 g = mix(vec3(0.004, 0.007, 0.018), vec3(0.014, 0.012, 0.016), ld) + vec3(0.02, 0.03, 0.06) * cl * 0.7;
		float pop = smoothstep(0.44, 0.80, fbm(m * 9.0 + 9.0, 6)); float net = pow(1.0 - abs(vn(m * 15.0 + 2.0 * vec2(fbm(m * 8.0, 3), fbm(m * 8.0 + 5.0, 3))) * 2.0 - 1.0), 14.0); float dots = pow(vn(m * 95.0), 5.0) * 2.6 + pow(vn(m * 190.0), 6.0) * 2.4;
		g += vec3(1.0, 0.56, 0.17) * 1.1 * ld * (1.0 - day) * (1.0 - 0.8 * cl) * (pop * dots * 2.0 + net * (0.25 + pop) * 0.42 + pow(pop, 3.0) * 0.2);
		g += day * max(d, 0.0) * (mix(vec3(0.02, 0.07, 0.2), vec3(0.16, 0.15, 0.1), ld) * (1.0 - cl) + vec3(0.95) * cl) * 1.6;
		float rim = pow(r, 46.0); g = mix(g, vec3(0.10, 0.22, 0.75) * (0.12 + 1.6 * side) + vec3(1.0, 0.55, 0.25) * 0.8 * pow(side, 5.0), clamp(rim * (0.22 + 0.75 * side), 0.0, 1.0)); c = mix(c, g, smoothstep(1.0, 0.9992, r)); }
	else { float h = r - 1.0; c += (vec3(0.14, 0.30, 1.0) * exp(-h * 75.0) * 0.8 + vec3(1.0, 0.72, 0.42) * exp(-h * 330.0) * pow(side, 2.0) * 1.8) * (0.1 + 1.2 * side); c += vec3(0.35, 0.22, 0.5) * exp(-h * 14.0) * 0.06; }
	return c; }
vec3 scene(vec2 p) { vec3 c = vec3(0.0035, 0.003, 0.009) + nebula(p) * 0.20 + stars(p) * (0.75 + 0.6 * exp(-pow(dot(rot(0.62) * (p - vec2(0.5, 1.1)), vec2(1, 0)) * 3.0, 2.0)));
	float md = length(p - SAT); c += vec3(0.8, 0.5, 0.2) * 0.035 * exp(-md * 7.0); vec4 s = saturn(p); c = mix(c, s.rgb, s.a); c = world(p, c); c += (h21(p * 913.0) - 0.5) * 0.003; return pow(film(c * 0.95), vec3(0.4545)); }
