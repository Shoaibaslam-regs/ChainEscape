// Ember Forge: cooled lava crust seen straight from above.
float heat(vec2 p) { float b = smoothstep(1.62, 2.2, p.y); float c = smoothstep(0.62, 0.0, length(p - vec2(1.0, 0.05))) + 0.8 * smoothstep(0.45, 0.0, length(p - vec2(0.0, 0.3)));
	return clamp(0.1 + b + c * 0.85 + 0.25 * (fbm(p * 2.2 + 3.0, 3) - 0.5), 0.04, 1.0); }
vec2 warp(vec2 p) { return p + 0.09 * vec2(fbm(p * 5.0, 5) - 0.5, fbm(p * 5.0 + 9.0, 5) - 0.5) + 0.02 * vec2(fbm(p * 26.0, 3) - 0.5, fbm(p * 26.0 + 4.0, 3) - 0.5); }
float crack(vec2 p, out float big) { vec2 q = warp(p); big = voro(q * 4.2 + 2.0).x / 4.2; float small = voro(q * 10.5 + 8.0).x / 10.5; return min(big, small + 0.011); }
float height(vec2 p) { float b; float d = crack(p, b); float plate = h21(voro(warp(p) * 4.2 + 2.0).yz);
	return 0.05 * smoothstep(0.0, 0.05, d) + 0.02 * plate + 0.034 * ridged(p * 9.0 + plate * 9.0, 6) + 0.011 * fbm(p * 60.0, 4) + 0.02 * fbm(p * 18.0 + plate * 4.0, 4); }
vec3 ember(float t) { return vec3(1.0, 0.0, 0.0) * smoothstep(0.0, 0.45, t) * 1.5 + vec3(0.0, 0.62, 0.04) * smoothstep(0.22, 0.95, t) * 1.5 + vec3(0.2, 0.4, 0.55) * smoothstep(0.85, 1.35, t); }
vec3 scene(vec2 p) {
	float b; float d = crack(p, b); float H = heat(p); float e = 0.0016;
	float h0 = height(p); vec3 n = normalize(vec3(h0 - height(p + vec2(e, 0)), h0 - height(p + vec2(0, e)), e * 1.1));
	vec3 l = normalize(vec3(-0.5, -0.75, 0.55));
	float dif = max(dot(n, l), 0.0); float sp = pow(max(dot(n, normalize(l + vec3(0, 0, 1))), 0.0), 34.0);
	float grain = fbm(p * 130.0, 3); vec3 rock = mix(vec3(0.03, 0.026, 0.026), vec3(0.095, 0.08, 0.075), grain) * (0.7 + 0.6 * h21(voro(warp(p) * 4.2 + 2.0).yz));
	float ao = smoothstep(0.0, 0.045, d) * 0.75 + 0.25;
	vec3 c = rock * (0.2 + 1.9 * dif) * ao + vec3(0.36, 0.34, 0.36) * sp * 0.16 * ao;
	// The rock's own glow near the cracks, then the lava inside them.
	float near = exp(-d * 62.0) * H + 0.5 * exp(-d * 24.0) * H * H;
	c += vec3(1.0, 0.2, 0.02) * near * (0.35 + 0.9 * max(n.z, 0.0)) * 0.24 * (0.5 + grain);
	float w = mix(0.0012, 0.019, H * H); float core = 1.0 - smoothstep(w * 0.35, w, d + 0.006 * (fbm(p * 50.0, 3) - 0.5));
	float t = H * (0.62 + 0.75 * fbm(p * 24.0 + 5.0, 4)) * (0.45 + 0.75 * (1.0 - d / max(w, 0.0001)));
	float crust = smoothstep(0.52, 0.66, fbm(warp(p) * 38.0, 4)); t *= 1.0 - 0.6 * crust;
	c = mix(c, ember(clamp(t * 0.42 + 0.08, 0.0, 0.48)) * (0.34 + 0.22 * H), core);
	c *= 1.0 - 0.5 * smoothstep(0.75, 0.2, abs(p.y - 1.15)) * (1.0 - core);
	return pow(film(c * 1.0), vec3(0.4545)); }
