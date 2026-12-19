// Ruby: cut rubies on crimson satin. The stones are real polyhedra: the light
// is refracted in, bounced off the facets inside and coloured by the glass.
float folds(vec2 p) { float edge = smoothstep(1.0, 0.1, p.y) + smoothstep(1.3, 2.05, p.y); vec2 q = p + 0.22 * vec2(fbm(p * 1.3, 2), fbm(p * 1.3 + 4.0, 2));
	float a = q.x * 6.4 + q.y * 3.4 + 3.4 * fbm(q * 1.2 + 3.0, 2); float s = 0.5 + 0.5 * sin(a); float b = q.x * 12.5 - q.y * 3.6 + 4.0 * fbm(q * 1.5 + 7.0, 2); float t = 0.5 + 0.5 * sin(b);
	return (0.15 * pow(s, 2.2) + 0.05 * pow(t, 1.6) + 0.016 * pow(0.5 + 0.5 * sin(q.x * 25.0 + q.y * 9.0 + 5.0 * fbm(q * 2.4 + 1.0, 2)), 2.0)) * (0.22 + 0.95 * edge); }
vec3 silkn(vec2 p) { float e = 0.003; float h = folds(p); return normalize(vec3(h - folds(p + vec2(e, 0)), h - folds(p + vec2(0, e)), e)); }
vec3 silk(vec2 p) { vec3 n = silkn(p); vec3 v = vec3(0, 0, 1); vec3 l = normalize(vec3(-0.55, -0.65, 0.7)); vec3 l2 = normalize(vec3(0.8, 0.35, 0.5));
	vec3 tng = normalize(vec3(0.5, 1.0, 0.0) - n * dot(vec3(0.5, 1.0, 0.0), n)); vec3 h = normalize(l + v); vec3 hb = normalize(l2 + v); float th = dot(tng, h); float tb = dot(tng, hb);
	float sp = pow(max(1.0 - th * th, 0.0), 26.0) * smoothstep(0.0, 0.6, dot(n, l)); float nh = pow(max(dot(n, h), 0.0), 18.0); float s2 = pow(max(1.0 - tb * tb, 0.0), 40.0) * max(dot(n, l2), 0.0);
	float dif = max(dot(n, l), 0.0); float weave = 0.93 + 0.14 * vn(p * vec2(900.0, 260.0)); float occ = clamp(0.35 + folds(p) * 7.0, 0.0, 1.0);
	vec3 c = vec3(0.21, 0.004, 0.018) * (0.08 + 0.75 * dif * dif) * occ + vec3(0.95, 0.10, 0.15) * (0.34 * sp * nh + 0.09 * nh) + vec3(0.7, 0.05, 0.1) * s2 * 0.05; return c * weave; }
// Softboxes in a dark studio.
vec3 studio(vec3 d) { float b = smoothstep(0.55, 0.8, dot(d, normalize(vec3(-0.75, -0.75, 0.42)))) * 2.6 + smoothstep(0.86, 0.93, dot(d, normalize(vec3(0.75, 0.2, 0.6)))) * 2.6 + smoothstep(0.93, 0.97, dot(d, normalize(vec3(0.1, 0.8, 0.5)))) * 2.2; return vec3(b) + vec3(0.10, 0.05, 0.06) * (0.5 + 0.5 * d.z); }
// Facet k of a round brilliant: xyz normal, w distance.
vec4 facet(int k) { float i = float(k); float T = 6.2831853; if (k == 0) return vec4(0, 0, 1, 0.36); if (k < 9) { float a = (i - 1.0) * T / 8.0; return vec4(normalize(vec3(cos(a), sin(a), 1.35)), 0.79); } if (k < 17) { float a = (i - 8.5) * T / 8.0; return vec4(normalize(vec3(cos(a), sin(a), 0.80)), 0.852); } if (k < 25) { float a = (i - 17.0) * T / 8.0; return vec4(normalize(vec3(cos(a), sin(a), -1.12)), 0.70); } if (k < 33) { float a = (i - 24.5) * T / 8.0; return vec4(normalize(vec3(cos(a), sin(a), -0.92)), 0.755); } float a = (i - 33.0) * T / 16.0; return vec4(cos(a), sin(a), 0.0, 0.985); }
bool enter(vec3 o, vec3 d, out float t, out vec3 n) { float a = -100.0; float b = 100.0; n = vec3(0, 0, 1); for (int k = 0; k < 49 * one; k++) { vec4 f = facet(k); float dn = dot(d, f.xyz); float q = f.w - dot(o, f.xyz); if (abs(dn) < 0.00001) { if (q < 0.0) return false; continue; } float s = q / dn; if (dn < 0.0) { if (s > a) { a = s; n = f.xyz; } } else b = min(b, s); } t = a; return a < b && b > 0.0; }
float leave(vec3 o, vec3 d, out vec3 n) { float b = 100.0; n = vec3(0, 0, 1); for (int k = 0; k < 49 * one; k++) { vec4 f = facet(k); float dn = dot(d, f.xyz); if (dn > 0.00001) { float s = (f.w - dot(o, f.xyz)) / dn; if (s < b) { b = s; n = f.xyz; } } } return max(b, 0.0); }
vec3 gemcol(vec3 o, vec3 d, vec3 n, vec3 pos) { float fr = 0.08 + 0.92 * pow(1.0 - max(-dot(d, n), 0.0), 5.0); vec3 c = studio(reflect(d, n)) * fr; vec3 r = refract(d, n, 1.0 / 1.77); float path = 0.0; float w = 1.0 - fr;
	for (int i = 0; i < 6 * one; i++) { vec3 m; float s = leave(pos, r, m); pos += r * s; path += s; vec3 out_d = refract(r, -m, 1.77); float f = 1.0; if (dot(out_d, out_d) > 0.1) { float cs = max(dot(out_d, m), 0.0); f = 0.08 + 0.92 * pow(1.0 - cs, 5.0); vec3 e = studio(out_d); if (out_d.z < 0.0) e = vec3(0.30, 0.02, 0.04) * (0.35 - 0.3 * out_d.z); c += w * (1.0 - f) * e * exp(-path * vec3(0.16, 2.7, 1.75)) * 1.15; } w *= f; r = reflect(r, -m); if (w < 0.02) break; }
	return c + vec3(0.07, 0.0, 0.006); }
const int NG = 15;
vec4 stone(int i) { vec4 a[15] = { vec4(0.20, 2.02, 0.098, 0.3), vec4(0.80, 2.04, 0.112, 1.1), vec4(0.50, 2.10, 0.075, 2.0), vec4(0.37, 2.15, 0.052, 0.4), vec4(0.645, 2.17, 0.058, 2.6), vec4(0.06, 2.14, 0.066, 0.9), vec4(0.94, 1.90, 0.05, 1.7), vec4(0.07, 1.87, 0.04, 2.2), vec4(0.345, 2.02, 0.034, 1.3), vec4(0.63, 2.02, 0.032, 0.2), vec4(0.945, 2.17, 0.052, 2.9), vec4(0.245, 2.17, 0.044, 1.9), vec4(0.86, 0.10, 0.06, 0.7), vec4(0.965, 0.19, 0.036, 2.4), vec4(0.745, 0.06, 0.03, 1.5) }; return a[i]; }
vec3 scene(vec2 p) { vec3 c = silk(p); float shade = 1.0; vec3 spill = vec3(0);
	for (int i = 0; i < NG * one; i++) { vec4 s = stone(i); vec2 q = (p - s.xy) / s.z; float d = length(q - vec2(0.16, 0.24)); shade *= 1.0 - 0.82 * smoothstep(1.32, 0.62, d); spill += vec3(1.0, 0.05, 0.1) * exp(-pow(length(q - vec2(0.75, 0.95)) * 2.3, 2.0)) * 0.22 * (0.5 + vn(q * 9.0)); }
	c = c * shade + spill;
	for (int i = 0; i < NG * one; i++) { vec4 s = stone(i); vec2 q = (p - s.xy) / s.z; if (dot(q, q) > 1.3) continue; float ax = h11(float(i) + 2.0) * 0.5 - 0.25; float ay = h11(float(i) + 8.0) * 0.5 - 0.25; mat2 ra = rot(ax); mat2 rb = rot(ay); mat2 rc = rot(s.w); vec3 o = vec3(q, 5.0); vec3 d = vec3(0, 0, -1);
		o.yz = ra * o.yz; d.yz = ra * d.yz; o.xz = rb * o.xz; d.xz = rb * d.xz; o.xy = rc * o.xy; d.xy = rc * d.xy; float t; vec3 n; if (enter(o, d, t, n)) c = gemcol(o, d, n, o + d * t); }
	c *= 1.0 - 0.45 * smoothstep(0.75, 0.2, abs(p.y - 1.15)); return pow(film(c * 0.95), vec3(0.4545)); }
