shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The Smoke Puff lock break, one moment of it (t 0..1): a real volume of
// smoke, marched and lit from the upper left. make_smoke.gd bakes the sheet.
uniform float t = 0.0;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.17, 0.13));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 hash3(vec3 p) {
	return vec3(hash(p), hash(p + 37.2), hash(p + 71.9));
}
// Turned between octaves, so no grid shows.
const mat3 TURN = mat3(vec3(0.0, 0.8, 0.6), vec3(-0.8, 0.36, -0.48), vec3(-0.6, -0.48, 0.64));
// Round bumps: high in the middle of each cell.
float bumps(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float near = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 g = vec3(float(x), float(y), float(z));
				vec3 to = g + hash3(i + g) - f;
				// Softly joined, so the bumps have no creases.
				near = min(near, dot(to, to));
			}
		}
	}
	return 1.0 - clamp(near, 0.0, 1.0);
}
// Cauliflower billows on billows.
float billow(vec3 p) {
	p = TURN * p;
	float sum = 0.6 * bumps(p);
	p = TURN * p * 2.15 + 3.7;
	sum += 0.27 * bumps(p);
	p = TURN * p * 2.2 + 1.9;
	return sum + 0.13 * bumps(p);
}
float fbm(vec3 p) {
	p = TURN * p;
	float sum = 0.55 * noise(p);
	p = TURN * p * 2.1 + 4.0;
	sum += 0.28 * noise(p);
	return sum + 0.17 * noise(TURN * p * 2.1 + 9.0);
}
float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}
float density(vec3 p) {
	float out_ = 1.0 - pow(1.0 - t, 2.5);
	float grow = mix(0.22, 1.0, out_);
	vec3 rise = vec3(0.0, 0.2 * t * t + 0.04 * t, 0.0);
	vec3 q = p - rise;
	float d = 10.0;
	for (int i = 0; i < 11; i++) {
		float n = float(i);
		float a = n * 2.39996 + 0.4;
		float z = fract(n * 0.618) * 1.4 - 0.7;
		float away = (0.42 + 0.16 * fract(n * 0.37)) * grow;
		vec3 c = vec3(cos(a), sin(a), z * 0.6) * away;
		// Each cloud curls upward on its own.
		c.y += 0.1 * t * fract(n * 0.73);
		float r = (0.17 + 0.09 * fract(n * 0.53)) * mix(0.75, 1.15, out_);
		d = smin(d, length(q - c) - r, 0.13);
	}
	d = smin(d, length(q) - 0.3 * grow * (1.0 - smoothstep(0.15, 0.5, t)), 0.14);
	vec3 w = q / mix(0.45, 1.0, out_);
	d += 0.2 - 0.32 * billow(w * 2.5 + vec3(0.0, -t * 1.3, t * 1.2)) * mix(0.6, 1.0, out_);
	// It opens in the middle: the freed arrow shows through.
	float hole = 0.34 * smoothstep(0.3, 0.95, t);
	if (hole > 0.0) {
		d = max(d, hole - length(q.xy) + (0.1 + 0.14 * hole) * (fbm(w * 3.0) - 0.5) - 0.07 * (1.0 - hole / 0.34));
	}
	float body = smoothstep(0.02, -0.1, d);
	// Wisps: the thin parts go first.
	float gone = smoothstep(0.3, 1.0, t);
	body -= gone * 2.0 * fbm(w * 4.2 + vec3(0.0, -t * 1.6, 2.0));
	return max(body, 0.0) * mix(1.0, 0.55, gone);
}
void fragment() {
	vec2 xy = (UV * 2.0 - 1.0) * vec2(1.0, -1.0);
	vec3 sun = normalize(vec3(-0.55, 0.75, 0.6));
	float through = 1.0;
	vec3 color = vec3(0.0);
	float flash = exp(-t / 0.13);
	const int STEPS = 72;
	float step_ = 2.0 / float(STEPS);
	float jitter = hash(vec3(UV * 731.0, 1.0)) * step_;
	for (int i = 0; i < STEPS; i++) {
		vec3 p = vec3(xy, 1.0 - float(i) * step_ - jitter);
		float here = density(p);
		if (here <= 0.004) { continue; }
		float shade = 0.0;
		for (int s = 1; s <= 6; s++) {
			shade += density(p + sun * 0.055 * float(s));
		}
		float lit = exp(-shade * 0.62);
		float powder = 1.0 - exp(-here * 5.0);
		vec3 tone = mix(vec3(0.33, 0.31, 0.47), vec3(0.62, 0.61, 0.74), smoothstep(0.0, 0.35, lit));
		tone = mix(tone, vec3(1.0, 0.985, 0.96), smoothstep(0.25, 0.85, lit) * mix(0.75, 1.0, powder));
		// A breath of gold along the sunny edge.
		tone += vec3(0.16, 0.09, -0.04) * smoothstep(0.6, 0.95, lit) * (1.0 - powder);
		// The flash that breaks the lock glows from inside.
		tone = mix(tone, vec3(1.0, 0.8, 0.36), clamp(1.5 * flash * exp(-dot(p, p) * 5.0), 0.0, 0.92));
		float take = 1.0 - exp(-here * step_ * 17.0);
		color += through * take * tone;
		through *= 1.0 - take;
		if (through < 0.01) { break; }
	}
	float alpha = 1.0 - through;
	alpha *= 1.0 - smoothstep(0.82, 1.0, t);
	// Nothing reaches the frame's edge.
	alpha *= 1.0 - smoothstep(0.9, 0.99, max(abs(xy.x), abs(xy.y)) );
	COLOR = vec4(alpha > 0.001 ? clamp(color / max(1.0 - through, 0.001), 0.0, 1.0) : vec3(0.8), alpha);
}
