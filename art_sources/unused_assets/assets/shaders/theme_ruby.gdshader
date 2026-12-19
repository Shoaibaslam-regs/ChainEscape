shader_type canvas_item;
// Ruby: the garden sways in a breeze, petals fall, fireflies glow and a
// butterfly passes.
#include "res://assets/shaders/theme_motion.gdshaderinc"

vec4 petals(vec2 p) {
	vec4 sum = vec4(0.0);
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float size = 3.1 + 1.5 * k;
		vec2 q = p * size;
		float column = floor(q.x);
		q.y -= clock * (0.34 + 0.10 * k) * (0.8 + 0.4 * h11(column + k * 7.0)) - h11(column + k * 3.0) * 9.0;
		vec2 cell = vec2(column, floor(q.y));
		vec2 r = h22(cell + k * 31.0);
		if (h21(cell + 4.0 + k) < 0.45) {
			continue;
		}
		float t = clock * (0.7 + 0.6 * r.x) + r.y * 20.0;
		vec2 d = fract(q) - vec2(0.5 + 0.16 * sin(t), 0.35 + 0.3 * r.y);
		d = turn(0.9 * sin(t * 0.8) + r.x * 6.0) * d;
		// It tumbles: thin when seen from the side.
		d.y /= 0.32 + 0.68 * abs(cos(t * 1.3));
		d /= 0.088 + 0.022 * r.x;
		float wide = 0.62 * sqrt(clamp(1.0 - d.x * d.x, 0.0, 1.0)) * (1.0 + 0.35 * d.x);
		float shape = smoothstep(wide, wide - 0.14, abs(d.y)) * step(abs(d.x), 1.0) * smoothstep(0.0, 0.12, 1.02 - d.x - 0.22 * exp(-d.y * d.y * 40.0));
		vec3 tone = mix(vec3(0.62, 0.02, 0.07), vec3(0.98, 0.42, 0.52), step(0.62, r.y));
		tone *= 0.60 + 0.28 * d.x + 0.32 * (0.5 + 0.5 * cos(t * 1.3)) - 0.16 * abs(d.y);
		sum = mix(sum, vec4(tone, 1.0), shape * (1.0 - 0.12 * k));
	}
	return sum;
}

vec3 fireflies(vec2 p) {
	vec2 q = p * 4.6 + vec2(0.0, clock * 0.07);
	vec2 cell = floor(q);
	vec2 r = h22(cell + 51.0);
	vec2 at = 0.5 + 0.24 * vec2(sin(clock * (0.5 + r.x) + r.y * 9.0), cos(clock * (0.4 + r.y) + r.x * 9.0));
	float far = length(fract(q) - at) / 4.6;
	float beat = max(sin(clock * (0.9 + r.x) + r.y * 30.0), 0.0);
	return step(0.5, r.y) * beat * (vec3(1.0, 0.86, 0.45) * exp(-far * 420.0) * 1.4 + vec3(1.0, 0.55, 0.16) * exp(-far * 75.0) * 0.38) * smoothstep(0.24, 0.14, far);
}

vec4 butterfly(vec2 p) {
	float t = clock * 0.33;
	vec2 at = vec2(0.5 + 0.30 * sin(t), 0.545 + 0.075 * sin(t * 2.3) + 0.010 * sin(clock * 5.0));
	vec2 d = (p - at) / 0.052;
	if (dot(d, d) > 2.2) {
		return vec4(0.0);
	}
	float lean = 0.55 * cos(t);
	d = turn(-lean) * d;
	float beat = 0.30 + 0.70 * abs(cos(clock * 6.5 + 1.2 * sin(clock * 0.9)));
	vec2 w = vec2(abs(d.x) / beat, -d.y);
	vec2 up = turn(-0.62) * (w - vec2(0.50, 0.36)) / vec2(0.62, 0.36);
	vec2 low = turn(0.55) * (w - vec2(0.36, -0.34)) / vec2(0.42, 0.33);
	float u = length(up);
	float l = length(low);
	float edge = min(u, l);
	if (edge > 1.0) {
		float feeler = abs(w.x - 0.10 - 0.35 * max(w.y - 0.3, 0.0)) ;
		return vec4(vec3(0.03, 0.015, 0.015), smoothstep(0.035, 0.015, feeler) * step(0.28, w.y) * step(w.y, 0.72));
	}
	float ray_lines = abs(fract(atan(w.y + 0.05, w.x) * 3.4) - 0.5);
	vec3 tone = mix(vec3(1.0, 0.72, 0.24), vec3(0.88, 0.26, 0.04), smoothstep(0.1, 0.95, length(w)));
	tone = mix(tone, vec3(0.035, 0.015, 0.015), max(smoothstep(0.70, 0.84, edge), smoothstep(0.10, 0.04, ray_lines) * 0.8));
	tone += vec3(0.95, 0.9, 0.8) * smoothstep(0.35, 0.15, length(fract(w * 7.0) - 0.5)) * smoothstep(0.80, 0.88, edge) * smoothstep(0.98, 0.92, edge);
	tone *= 0.62 + 0.5 * beat;
	tone = mix(tone, vec3(0.04, 0.02, 0.02), smoothstep(0.11, 0.07, length(vec2(d.x, d.y * 0.2))));
	return vec4(tone, smoothstep(1.0, 0.93, edge));
}

void fragment() {
	vec2 p = UV * vec2(1.0, TALL);
	float side = min(p.x, 1.0 - p.x);
	float bed = smoothstep(1.45, 1.80, p.y);
	float climbers = smoothstep(1.0, 0.6, p.y) * smoothstep(0.26, 0.12, side);
	float gust = 0.65 + 0.35 * sin(clock * 0.45);
	vec2 sway = vec2(sin(clock * 1.25 + p.x * 7.0 + p.y * 4.0) + 0.45 * sin(clock * 2.6 + p.x * 17.0), 0.45 * sin(clock * 1.6 + p.x * 9.0)) * gust;
	sway *= 0.0062 * (bed + climbers) * smoothstep(0.0, 0.03, side) * smoothstep(TALL, TALL - 0.03, p.y) * alive;
	vec3 c = texture(TEXTURE, (p + sway) / vec2(1.0, TALL)).rgb;
	c += fireflies(p) * alive;
	vec4 leaf = petals(p);
	c = mix(c, leaf.rgb, leaf.a * alive);
	vec4 wings = butterfly(p);
	COLOR.rgb = mix(c, wings.rgb, wings.a * alive);
}
