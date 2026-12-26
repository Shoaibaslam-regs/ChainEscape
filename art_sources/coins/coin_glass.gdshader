shader_type canvas_item;
render_mode blend_premul_alpha;
// The coin as a lit relief: heights -> normals -> polished gold in a studio.
uniform float px = 0.002; // one output pixel in p units
const vec2 FACE_C = vec2(0.0, -0.035);
const float FA = 0.9;
const float FB = 0.865;
const float THICK = 0.075;

vec2 rot(vec2 v, float a) { return vec2(cos(a) * v.x - sin(a) * v.y, sin(a) * v.x + cos(a) * v.y); }

vec2 arrow_v(int i) {
	vec2 v[7] = vec2[7](vec2(-22.0, -8.5), vec2(3.0, -8.5), vec2(3.0, -20.0), vec2(27.0, 0.0), vec2(3.0, 20.0), vec2(3.0, 8.5), vec2(-22.0, 8.5));
	return rot((v[i] - vec2(2.5, 0.0)) / 50.0, -0.785398) + vec2(0.0, 0.01);
}

float sd_arrow(vec2 p) {
	vec2 v0 = arrow_v(0);
	float d = dot(p - v0, p - v0);
	float s = 1.0;
	for (int i = 0; i < 7; i++) {
		int j = (i + 6) % 7;
		vec2 vi = arrow_v(i);
		vec2 vj = arrow_v(j);
		vec2 e = vj - vi;
		vec2 w = p - vi;
		vec2 b = w - e * clamp(dot(w, e) / dot(e, e), 0.0, 1.0);
		d = min(d, dot(b, b));
		bool c1 = p.y >= vi.y;
		bool c2 = p.y < vj.y;
		bool c3 = e.x * w.y > e.y * w.x;
		if ((c1 && c2 && c3) || (!c1 && !c2 && !c3)) s *= -1.0;
	}
	return s * sqrt(d);
}

float sd_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// One link of the chain ring: face-on ovals and edge-on bars, interlocked.
float chain(vec2 q) {
	float r = length(q);
	float ang = atan(q.y, q.x) + 0.19635;
	const float N = 16.0;
	const float RC = 0.70;
	float step_a = 6.2831853 / N;
	float k = floor(ang / step_a + 0.5);
	float u = (ang - k * step_a) * RC;
	float v = r - RC;
	float h = 0.0;
	bool face_on = mod(k, 2.0) < 0.5;
	// This slot's link.
	if (face_on) {
		float sd = length(vec2(max(abs(u) - 0.105, 0.0), v)) - 0.04;
		float tt = abs(sd) / 0.019;
		if (tt < 1.0) h = max(h, 0.036 * sqrt(1.0 - tt * tt));
	} else {
		float sd = length(vec2(max(abs(u) - 0.165, 0.0), v)) - 0.017;
		float t = clamp(-sd / 0.017, 0.0, 1.0);
		h = max(h, 0.04 * sqrt(t * (2.0 - t)));
	}
	// The neighbours' ends reach into this slot.
	for (int side = -1; side <= 1; side += 2) {
		float kk = k + float(side);
		float uu = (ang - kk * step_a) * RC;
		if (mod(kk, 2.0) < 0.5) {
			float sd = length(vec2(max(abs(uu) - 0.105, 0.0), v)) - 0.04;
			float tt = abs(sd) / 0.019;
			if (tt < 1.0) h = max(h, 0.036 * sqrt(1.0 - tt * tt));
		} else {
			float sd = length(vec2(max(abs(uu) - 0.165, 0.0), v)) - 0.017;
			float t = clamp(-sd / 0.017, 0.0, 1.0);
			h = max(h, 0.04 * sqrt(t * (2.0 - t)));
		}
	}
	return h;
}

// Height of the face at q (face units, rim edge at r = 1).
float height(vec2 q) {
	float r = length(q);
	float ang = atan(q.y, q.x);
	// The field: a shallow mirror dish rising toward the rim.
	float h = 0.06 * r * r;
	// The rim: rises steeply from the field, flat top, rolls off at the edge.
	float up = smoothstep(0.815, 0.865, r);
	float roll = 1.0 - pow(smoothstep(0.93, 1.0, r), 1.6);
	h += 0.085 * up * roll;
	// Pearls along the rim's top.
	float pa = 6.2831853 / 48.0;
	float pk = floor(ang / pa + 0.5);
	vec2 pc = vec2(cos(pk * pa), sin(pk * pa)) * 0.91;
	float pd = length(q - pc) / 0.026;
	if (pd < 1.0) h += 0.016 * sqrt(1.0 - pd * pd);
	// A fine beaded ring inside the rim.
	float ring = r - 0.79;
	h += 0.010 * exp(-ring * ring / 0.00005) * (0.75 + 0.25 * sin(ang * 110.0));
	// The arrow: raised plateau with a chamfered, slightly rounded edge.
	float d = sd_arrow(q);
	float t = clamp(-d / 0.05, 0.0, 1.0);
	float rise = smoothstep(0.0, 1.0, t);
	rise = mix(rise, 1.0 - pow(1.0 - t, 3.0), 0.55);
	float fillet = 0.006 * (1.0 - smoothstep(0.0, 0.03, max(d, 0.0))) * step(0.0, d);
	h += 0.058 * rise + 0.012 * smoothstep(0.0, 0.18, -d) + fillet;
	return h;
}

vec3 env(vec3 R) {
	// Studio: warm ceiling, dark floor, a big soft box top-left and a strip right.
	float sky = smoothstep(0.35, -0.75, R.y);
	vec3 c = mix(vec3(0.23, 0.15, 0.06), vec3(1.26, 1.18, 1.0), sky);
	vec3 box = normalize(vec3(-0.5, -0.62, 0.6));
	c += vec3(2.4, 2.25, 1.9) * exp(-dot(R - box, R - box) * 9.0);
	vec3 strip = normalize(vec3(0.85, -0.05, 0.52));
	c += vec3(0.55, 0.5, 0.42) * exp(-dot(R - strip, R - strip) * 10.0);
	// A front fill so the flat field reads as bright polished gold.
	c += vec3(0.58, 0.54, 0.47) * smoothstep(0.55, 1.0, R.z);
	return c;
}

vec3 frost(vec3 n, float ao) {
	vec3 L = normalize(vec3(-0.5, -0.65, 0.58));
	vec3 F0 = vec3(1.0, 0.86, 0.45);
	float lit = 0.62 + 0.62 * max(dot(n, L), 0.0) + 0.12 * n.z;
	return F0 * lit * ao;
}

vec3 gold(vec3 n, float ao) {
	vec3 V = vec3(0.0, 0.0, 1.0);
	vec3 R = reflect(-V, n);
	vec3 F0 = vec3(1.0, 0.80, 0.36);
	float fres = pow(1.0 - max(dot(n, V), 0.0), 5.0);
	vec3 F = F0 + (vec3(1.0) - F0) * fres;
	vec3 L = normalize(vec3(-0.5, -0.65, 0.58));
	vec3 col = F * env(R) * 0.95;
	col += F0 * 0.16 * max(dot(n, L), 0.0);
	col += vec3(1.0, 0.97, 0.88) * 0.9 * pow(max(dot(R, L), 0.0), 140.0);
	vec3 L2 = normalize(vec3(0.7, 0.35, 0.62));
	col += vec3(1.0, 0.92, 0.7) * 0.35 * pow(max(dot(R, L2), 0.0), 60.0);
	return col * ao;
}

void fragment() {
	float glass_alpha = 1.0;
	vec2 p = (UV - 0.5) * 2.0;
	vec2 f = (p - FACE_C) / vec2(FA, FB);
	float r = length(f);
	float face_a = 1.0 - smoothstep(1.0 - px * 1.2, 1.0 + px * 1.2, r);
	// The side band below the face (the coin's thickness).
	float x = p.x / FA;
	float side_a = 0.0;
	vec3 side_col = vec3(0.0);
	if (abs(x) < 1.0) {
		float hh = FB * sqrt(1.0 - x * x);
		float top = FACE_C.y - hh;
		float low = FACE_C.y + hh + THICK;
		side_a = smoothstep(top - px, top + px, p.y) * (1.0 - smoothstep(low - px * 1.5, low + px * 1.5, p.y));
		float th = asin(clamp(x, -1.0, 1.0));
		float reed = sin(th * 150.0);
		vec3 n = normalize(vec3(sin(th) + 0.22 * reed * cos(th), 0.62, cos(th) * 0.78));
		float shade = 0.78 + 0.22 * smoothstep(0.0, 1.0, (low - p.y) / THICK);
		side_col = gold(n, shade) * 0.95;
	}
	vec3 col = side_col;
	float a = max(side_a, face_a);
	if (face_a > 0.0) {
		float e = 0.0025;
		float hx = (height(f + vec2(e, 0.0)) - height(f - vec2(e, 0.0))) / (2.0 * e);
		float hy = (height(f + vec2(0.0, e)) - height(f - vec2(0.0, e))) / (2.0 * e);
		vec3 n = normalize(vec3(-hx, -hy, 1.0));
		// Soft shadow where the relief meets the field.
		float d = sd_arrow(f);
		float ao = 1.0 - 0.16 * exp(-max(d, 0.0) / 0.022) * step(0.0, d);
		ao *= 1.0 - 0.25 * exp(-max(0.815 - r, 0.0) / 0.02) * step(r, 0.815);
		// The cast shadow of the arrow toward the lower right.
		float ds = sd_arrow(f - vec2(0.022, 0.03));
		ao *= 1.0 - 0.10 * (1.0 - smoothstep(-0.01, 0.04, ds)) * step(0.0, d);
		vec3 fc = gold(n, ao);
		// The arrow's top and the rim's flat are frosted (satin), the field polished.
		float relief = smoothstep(0.0, -0.012, d);
		float rimtop = smoothstep(0.87, 0.9, r) * (1.0 - smoothstep(0.95, 0.975, r));
		float fr = rimtop * 0.45;
		vec3 grain = vec3(0.035 * (hash(floor(f * 700.0)) - 0.5));
		fc = mix(fc, frost(n, ao) + grain, fr);
		// Golden liquid glass inside the gold rim.
		float inner_glass = 1.0 - smoothstep(0.80, 0.83, r);
		vec3 V = vec3(0.0, 0.0, 1.0);
		vec3 R = reflect(-V, n);
		float fres = 0.10 + 0.75 * pow(1.0 - max(n.z, 0.0), 2.5);
		float thick = smoothstep(0.1, 0.8, r);
		vec3 honey_lo = vec3(1.0, 0.84, 0.40);
		vec3 honey_hi = vec3(0.78, 0.40, 0.04);
		vec3 glass = mix(honey_lo, honey_hi, thick * 0.75 + 0.15 * (1.0 - n.z) * 4.0);
		// The arrow is clearer, brighter glass.
		glass = mix(glass, vec3(1.0, 0.96, 0.80), relief * 0.75);
		// Crisp arrow edge: a dark amber line where the glass bends.
		float aedge = smoothstep(0.0, -0.006, d) * (1.0 - smoothstep(-0.006, -0.02, d));
		glass = mix(glass, vec3(0.55, 0.26, 0.02), aedge * 0.8);
		// Light passing through: a soft caustic glow low-right, opposite the light.
		glass += vec3(1.0, 0.8, 0.35) * 0.35 * exp(-dot(f - vec2(0.28, 0.34), f - vec2(0.28, 0.34)) * 6.0);
		glass *= mix(1.0, ao, 0.6);
		glass += env(R) * fres * 0.55;
		vec3 L = normalize(vec3(-0.5, -0.65, 0.58));
		glass += vec3(1.0) * 0.9 * pow(max(dot(R, L), 0.0), 160.0);
		fc = mix(fc, glass, inner_glass);
		glass_alpha = mix(1.0, 0.86 + 0.14 * relief, inner_glass);
		col = mix(col, fc, face_a);
	}
	// A small star glint on the rim, top right.
	vec2 g = (f - vec2(0.62, -0.68)) * vec2(1.0, 1.0);
	float glint = exp(-abs(g.x) * 70.0) * exp(-abs(g.y) * 9.0) + exp(-abs(g.y) * 70.0) * exp(-abs(g.x) * 9.0);
	glint += exp(-dot(g, g) * 900.0);
	col += vec3(1.0, 0.97, 0.88) * glint * 0.9 * face_a;
	col = col / (1.0 + col * 0.10);
	a *= mix(1.0, glass_alpha, face_a);
	COLOR = vec4(col * a, a);
}
