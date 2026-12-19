shader_type canvas_item;
// Black: stars twinkle and drift, both planets turn, a shooting star now and
// then. Planet places match art_sources/theme_screens/realistic/space.glsl.
#include "res://assets/shaders/theme_motion.gdshaderinc"
const vec2 RINGED = vec2(0.60, 0.545);
const float RINGED_SIZE = 0.118;
const vec2 WORLD = vec2(0.30, 3.50);
const float WORLD_SIZE = 1.58;
const float SHOOT_EVERY = 5.5;

vec3 near_stars(vec2 p) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		float k = float(i);
		float size = 9.0 + 6.0 * k;
		vec2 q = p * size + vec2(clock * (0.10 + 0.05 * k), clock * 0.03);
		vec2 cell = floor(q);
		if (h21(cell + 3.0 + k) < 0.55) {
			continue;
		}
		vec2 r = h22(cell + k * 23.0);
		vec2 d = (fract(q) - 0.2 - 0.6 * r) / size;
		float far = dot(d, d);
		float blink = 0.45 + 0.55 * sin(clock * (1.2 + 2.6 * r.x) + r.y * 40.0);
		float cross_glow = exp(-abs(d.x) * 420.0 - abs(d.y) * 2600.0) + exp(-abs(d.y) * 420.0 - abs(d.x) * 2600.0);
		sum += blink * mix(vec3(1.0, 0.82, 0.55), vec3(0.75, 0.85, 1.0), r.x) * (exp(-far * 380000.0) + 0.5 * cross_glow * r.y);
	}
	return sum;
}

float shooting(vec2 p) {
	float turn_no = floor(clock / SHOOT_EVERY);
	float t = fract(clock / SHOOT_EVERY) * SHOOT_EVERY / 0.95;
	if (t > 1.0) {
		return 0.0;
	}
	float r = h11(turn_no + 2.0);
	// One in the upper sky, the next one low, where the board leaves room.
	vec2 from = mod(turn_no, 2.0) < 0.5 ? vec2(0.05 + 0.35 * r, 0.34 + 0.06 * r) : vec2(0.55 + 0.40 * r, 1.62);
	vec2 dir = normalize(vec2(mod(turn_no, 2.0) < 0.5 ? 1.0 : -1.0, 0.36 + 0.2 * r));
	vec2 d = p - from - dir * t * 0.62;
	float along = -dot(d, dir);
	float side = abs(dot(d, vec2(-dir.y, dir.x)));
	float tail = 0.20 * sin(3.1416 * t) + 0.001;
	float body = smoothstep(0.0, 0.004, along) * smoothstep(tail, 0.0, along);
	return sin(3.1416 * t) * (body * body * exp(-side * 900.0) + 0.8 * exp(-dot(d, d) * 90000.0));
}

void fragment() {
	vec2 p = UV * vec2(1.0, TALL);
	vec3 still = texture(TEXTURE, UV).rgb;
	vec3 c = still;
	vec2 ball = p - RINGED;
	vec2 down = p - WORLD;
	float ground = length(down);
	float light = max(c.r, max(c.g, c.b));
	if (ground < WORLD_SIZE) {
		// The world turns about its own middle, so its edge stays put.
		float a = fract(clock * 0.045);
		float b = fract(a + 0.5);
		float reach = 0.030 * alive;
		vec2 one = (WORLD + turn(reach * (a - 0.5)) * down) / vec2(1.0, TALL);
		vec2 two = (WORLD + turn(reach * (b - 0.5)) * down) / vec2(1.0, TALL);
		vec3 turned = mix(texture(TEXTURE, one).rgb, texture(TEXTURE, two).rgb, abs(2.0 * a - 1.0));
		c = mix(c, turned, smoothstep(WORLD_SIZE, WORLD_SIZE - 0.012, ground));
		float city = smoothstep(0.12, 0.4, c.r - c.b);
		c *= 1.0 + alive * city * 0.5 * (vn(p * 130.0 + vec2(clock * 1.5, 0.0)) - 0.5);
	} else if (length(ball) < RINGED_SIZE) {
		vec2 belt = vec2(cos(0.36), sin(0.36)) * 0.030 * alive;
		vec3 turned = DRIFT(UV, belt / vec2(1.0, TALL), 0.10);
		// Only the ball turns, not the ring lying across it.
		vec2 q = turn(-0.36) * ball;
		c = mix(c, turned, smoothstep(RINGED_SIZE, RINGED_SIZE * 0.72, length(ball)) * smoothstep(0.30, 0.45, abs(q.y / RINGED_SIZE + 0.12)));
	} else {
		// A star is brighter than what is around it; a glow is not.
		vec2 gap = vec2(0.007, 0.007 / TALL);
		float around = 0.25 * (texture(TEXTURE, UV + gap).g + texture(TEXTURE, UV - gap).g + texture(TEXTURE, UV + vec2(gap.x, -gap.y)).g + texture(TEXTURE, UV - vec2(gap.x, -gap.y)).g);
		float star = smoothstep(0.15, 0.40, light - around - 0.06) * smoothstep(WORLD_SIZE + 0.05, WORLD_SIZE + 0.09, ground) * smoothstep(RINGED_SIZE * 2.3, RINGED_SIZE * 2.5, length(ball));
		float beat = sin(clock * 2.6 + 30.0 * vn(p * 19.0));
		c *= 1.0 + alive * star * 0.75 * beat;
		// The gas clouds breathe.
		c *= 1.0 + alive * 0.45 * (vn(p * 2.6 + vec2(clock * 0.16, -clock * 0.10)) - 0.5);
		c += alive * (near_stars(p) * smoothstep(0.22, 0.30, length(ball)) + vec3(0.95, 0.93, 1.0) * shooting(p));
	}
	COLOR.rgb = change(c, still);
}
