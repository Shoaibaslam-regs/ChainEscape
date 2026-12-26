shader_type canvas_item;
render_mode blend_premul_alpha;
// A brilliant-cut blue diamond seen from the side, lit in a studio.
uniform float px = 0.002;
const float TABLE_Y = -0.50;   // crown top (table edge)
const float GIRDLE_Y = -0.06;
const float GIRDLE_H = 0.022;
const float CULET_Y = 0.98;
const float TABLE_W = 0.52;
const float SX = 0.94;
const float CROWN_A = 0.62;   // crown slope (rad)
const float PAV_A = 0.78;     // pavilion slope (rad)

float hash1(float n) { return fract(sin(n * 91.345) * 43758.5453); }

vec3 env(vec3 R) {
	// High-contrast studio: dark room, bright soft boxes. Diamonds live on contrast.
	vec3 c = vec3(0.02, 0.03, 0.06) + vec3(0.10, 0.12, 0.16) * smoothstep(0.2, -0.9, R.y);
	vec3 b1 = normalize(vec3(-0.55, -0.6, 0.58));
	c += vec3(2.2) * exp(-dot(R - b1, R - b1) * 6.0);
	vec3 b2 = normalize(vec3(0.7, -0.35, 0.6));
	c += vec3(1.3) * exp(-dot(R - b2, R - b2) * 9.0);
	vec3 b3 = normalize(vec3(0.0, 0.2, 1.0));
	c += vec3(0.75) * exp(-dot(R - b3, R - b3) * 5.0);
	vec3 b4 = normalize(vec3(-0.2, 0.75, 0.6));
	c += vec3(0.5) * exp(-dot(R - b4, R - b4) * 10.0);
	return c;
}

vec3 rainbow(float h) { return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0); }

// Facet normal and an id for the side view. region: 0 crown, 1 girdle, 2 pavilion.
vec4 facet(vec2 q, out float edge, out float region) {
	edge = 1.0;
	region = -1.0;
	const float N = 8.0;
	if (q.y >= TABLE_Y && q.y < GIRDLE_Y - GIRDLE_H) {
		region = 0.0;
		float t = (q.y - TABLE_Y) / (GIRDLE_Y - GIRDLE_H - TABLE_Y);
		float half_w = mix(TABLE_W, 1.0, t);
		float u = q.x / half_w;
		float s = (u + 1.0) * 0.5 * N;
		float col = floor(s);
		float f = fract(s);
		float flip = mod(col, 2.0);
		float g = mix(f, 1.0 - f, flip);
		float tri = step(t, g);
		float id = col * 2.0 + tri;
		float th = asin(clamp(((col + 0.5) / N) * 2.0 - 1.0, -0.98, 0.98));
		th += (tri - 0.5) * 0.16 * (flip * 2.0 - 1.0);
		float a = CROWN_A + (tri - 0.5) * 0.22;
		vec3 n = normalize(vec3(sin(th) * cos(a), -sin(a), cos(th) * cos(a)));
		float w = 1.0 / (half_w * N);
		edge = min(min(f, 1.0 - f) * half_w * 2.0 / N, abs(t - g) * 0.36);
		return vec4(n, id);
	}
	if (abs(q.y - GIRDLE_Y) <= GIRDLE_H) {
		region = 1.0;
		float u = clamp(q.x, -0.999, 0.999);
		float s = (u + 1.0) * 0.5 * 24.0;
		float th = asin(clamp(((floor(s) + 0.5) / 24.0) * 2.0 - 1.0, -0.99, 0.99));
		edge = min(fract(s), 1.0 - fract(s)) * 2.0 / 24.0;
		return vec4(normalize(vec3(sin(th), 0.0, cos(th))), 40.0 + floor(s));
	}
	if (q.y > GIRDLE_Y + GIRDLE_H && q.y <= CULET_Y) {
		region = 2.0;
		float t = (q.y - GIRDLE_Y - GIRDLE_H) / (CULET_Y - GIRDLE_Y - GIRDLE_H);
		float half_w = max(1.0 - t, 0.001);
		float u = q.x / half_w;
		float s = (u + 1.0) * 0.5 * N;
		float col = floor(s);
		float f = fract(s);
		// Long pavilion mains with short girdle facets near the top.
		float upper = step(t, 0.38 * (1.0 - abs(f - 0.5) * 2.0));
		float id = 80.0 + col * 2.0 + upper;
		float th = asin(clamp(((col + 0.5) / N) * 2.0 - 1.0, -0.98, 0.98));
		th += (upper - 0.5) * 0.2 * (mod(col, 2.0) * 2.0 - 1.0);
		float a = PAV_A - upper * 0.18;
		vec3 n = normalize(vec3(sin(th) * cos(a), sin(a), cos(th) * cos(a)));
		edge = min(min(f, 1.0 - f) * half_w * 2.0 / N, abs(t - 0.38 * (1.0 - abs(f - 0.5) * 2.0)) * 0.5);
		return vec4(n, id);
	}
	return vec4(0.0, 0.0, 1.0, -1.0);
}

const float TABLE_H = 0.07;
float table_d(vec2 q) {
	vec2 e = vec2(q.x / TABLE_W, (q.y - TABLE_Y) / TABLE_H);
	return (1.0 - length(e)) * TABLE_H;
}

float inside(vec2 q) {
	float tb = table_d(q);
	if (tb > 0.0) return tb;
	// Signed-ish coverage of the silhouette (positive inside).
	if (q.y < TABLE_Y || q.y > CULET_Y) return -1.0;
	float half_w;
	if (q.y < GIRDLE_Y - GIRDLE_H) half_w = mix(TABLE_W, 1.0, (q.y - TABLE_Y) / (GIRDLE_Y - GIRDLE_H - TABLE_Y));
	else if (q.y <= GIRDLE_Y + GIRDLE_H) half_w = 1.0;
	else half_w = 1.0 - (q.y - GIRDLE_Y - GIRDLE_H) / (CULET_Y - GIRDLE_Y - GIRDLE_H);
	return min(min(half_w - abs(q.x), q.y - TABLE_Y), CULET_Y - q.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	vec2 q = vec2(p.x / SX, p.y + 0.02);
	float d = inside(q);
	float a = smoothstep(-px, px, d);
	vec3 col = vec3(0.0);
	if (d > -px * 2.0) {
		float edge;
		float region;
		vec4 f = facet(q, edge, region);
		float tb = table_d(q);
		if (tb > -px) {
			// The table, looking slightly down onto it: star facets around a bright centre.
			region = 3.0;
			vec2 e = vec2(q.x / TABLE_W, (q.y - TABLE_Y) / TABLE_H);
			float ang = atan(e.y, e.x);
			float k = floor((ang + 3.14159) / 0.7854);
			float rr = length(e);
			float star = step(0.55, rr);
			f.w = 200.0 + k + star * 8.0;
			float th = (k + 0.5) * 0.7854 - 3.14159;
			f.xyz = normalize(vec3(cos(th) * 0.25 * star, -0.85, 0.5));
			edge = min(abs(fract((ang + 3.14159) / 0.7854) - 0.5) * 0.7854 * rr * TABLE_W, abs(rr - 0.55) * TABLE_H);
			edge = min(edge, tb);
		}
		vec3 n = f.xyz;
		vec3 V = vec3(0.0, 0.0, 1.0);
		vec3 R = reflect(-V, n);
		// Light that comes back out through the stone (brilliance) + surface reflection.
		vec3 inner = env(normalize(vec3(-R.x, R.y * 0.6 + 0.3, R.z)));
		float hv = hash1(f.w);
		// Each facet returns light differently: a bright / dark mosaic (brilliance).
		float lum = (0.22 + 1.75 * hv * hv * hv) * (0.7 + 0.5 * clamp(dot(inner, vec3(0.33)), 0.0, 1.5));
		if (region == 3.0) lum = 0.55 + 0.95 * hv * (0.6 + 0.4 * mod(f.w, 2.0));
		if (region == 0.0) lum *= 1.15;
		// Clear glass: slate shadows, icy body, white light.
		vec3 deep = vec3(0.20, 0.31, 0.46);
		vec3 body = vec3(0.84, 0.95, 1.0);
		vec3 lite = vec3(1.0, 1.0, 1.0);
		// Liquid: light flows smoothly across each facet instead of flat fills.
		lum += 0.15 + 0.35 * (hash1(f.w + 11.0) - 0.5) + 0.28 * sin(q.x * 3.0 + q.y * 5.0 + hv * 6.0);
		vec3 col2 = mix(deep, body, smoothstep(0.15, 0.75, lum));
		col2 = mix(col2, lite, smoothstep(0.85, 1.3, lum));
		col2 = mix(col2, vec3(0.70, 0.93, 1.0), 0.18 * (1.0 - smoothstep(0.9, 1.4, lum)));
		col = col2;
		// Fire: a few facets flash a soft rainbow.
		float fire = smoothstep(0.72, 0.95, hash1(f.w + 7.0));
		col = mix(col, col * 0.5 + rainbow(hash1(f.w + 3.0) + q.y * 0.4) * 0.75, fire * 0.7);
		// Surface glint.
		float fres = 0.04 + 0.5 * pow(1.0 - max(n.z, 0.0), 3.0);
		col += env(R) * fres * 0.8;
		if (region == 1.0) col = mix(col, vec3(0.92, 0.97, 1.0), 0.5);
		// Crisp facet edges: thin bright lines, like a real cut.
		float e = 1.0 - smoothstep(px * 0.4, px * 1.8, edge);
		col = mix(col, vec3(1.0), e * 0.7);
		// Outline.
		float o = 1.0 - smoothstep(px * 1.0, px * 3.5, d);
		col = mix(col, vec3(0.30, 0.42, 0.58), o * 0.9);
		float clear = 0.80 + 0.20 * smoothstep(0.2, 1.1, lum);
		a *= mix(clear, 1.0, max(e, o));
	}
	// Star glints.
	for (int i = 0; i < 2; i++) {
		vec2 c = i == 0 ? vec2(-0.40, -0.46) : vec2(0.36, -0.30);
		float s = i == 0 ? 1.0 : 0.6;
		vec2 g = (p - c) / s;
		float glint = exp(-abs(g.x) * 90.0) * exp(-abs(g.y) * 16.0) + exp(-abs(g.y) * 90.0) * exp(-abs(g.x) * 16.0) + exp(-dot(g, g) * 900.0);
		col += vec3(1.0) * glint * 1.1;
		a = max(a, clamp(glint, 0.0, 1.0));
	}
	col = col / (1.0 + col * 0.15);
	COLOR = vec4(col * a, a);
}
