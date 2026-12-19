shader_type canvas_item;
// Glacier: a snow wolf walks away up the forest path and fades into the mist,
// then comes by again. Snow falls, mist drifts and the trees stir. HOR and
// way() match art_sources/theme_screens/realistic/forest.glsl: a spot at depth
// z lies at y = HOR + EYE / z.
#include "res://assets/shaders/theme_motion.gdshaderinc"
// 24 steps of one stride, 6 across and 4 down.
uniform sampler2D wolf : filter_linear_mipmap, repeat_disable, hint_default_transparent;
const float HOR = 1.80;
const float EYE = 0.42;
// How wide one step picture is at depth 1.
const float WOLF_SIZE = 0.45;
// Depth per second, and strides per unit of depth: together they keep the paws
// from sliding on the snow.
const float PACE = 0.080;
const float STRIDES = 10.5;
const float NEAR = 0.82;
const float FAR = 4.2;
// Where the walk stands when a level opens: already in view.
const float HEAD_START = 2.5;

float way(float z) { return 0.5 + 0.030 * sin(z * 1.5 - 1.5) * smoothstep(0.9, 2.5, z); }
float cloudy(vec2 q) { return 0.6 * vn(q) + 0.4 * vn(q * 2.3 + 5.0); }

vec4 step_picture(vec2 q, float number, vec2 across, vec2 down) {
	vec2 cell = vec2(mod(number, 6.0), floor(number / 6.0));
	return textureGrad(wolf, (cell + q) / vec2(6.0, 4.0), across, down);
}

float snow(vec2 p) {
	float sum = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float size = 6.0 + 5.0 * k;
		vec2 q = p * size;
		q.y -= clock * (0.75 + 0.12 * k);
		q.x += 0.35 * sin(clock * 0.5 + p.y * 3.0 + k * 2.0);
		vec2 cell = floor(q);
		vec2 r = h22(cell + k * 13.0);
		float far = length(fract(q) - 0.25 - 0.5 * r);
		float wide = 0.030 + 0.035 * r.x;
		sum += smoothstep(wide, wide * 0.25, far) * (0.9 - 0.18 * k);
	}
	return min(sum, 1.0);
}

void fragment() {
	vec2 p = UV * vec2(1.0, TALL);
	// The treetops stir, the trunks stand still.
	float trees = smoothstep(0.10, 0.28, abs(p.x - 0.5)) * smoothstep(1.75, 0.9, p.y) * smoothstep(0.0, 0.03, min(p.x, 1.0 - p.x));
	float stir = (sin(clock * 0.9 + p.x * 9.0) + 0.5 * sin(clock * 1.9 + p.x * 21.0 + p.y * 3.0)) * 0.0022 * trees * alive;
	vec3 c = texture(TEXTURE, UV + vec2(stir, 0.0)).rgb;
	float walk = mod(clock * PACE + HEAD_START * PACE, FAR - NEAR + 0.12);
	float z = NEAR + walk;
	float shown = smoothstep(FAR, FAR - 1.0, z);
	vec2 feet = vec2(way(z), HOR + EYE / z);
	vec2 q = (p - feet) * z / WOLF_SIZE;
	// Its shadow falls to the right, away from the low sun.
	vec2 d = (q - vec2(0.09, -0.035)) / vec2(0.25, 0.060);
	c *= mix(vec3(1.0), vec3(0.50, 0.60, 0.80), exp(-dot(d, d) * 1.4) * shown);
	q += vec2(0.47, 0.90);
	// Measured out here: inside the if, the edge pixels would get it wrong.
	vec2 across = dFdx(q) / vec2(6.0, 4.0);
	vec2 down = dFdy(q) / vec2(6.0, 4.0);
	if (q.x > 0.04 && q.x < 0.96 && q.y > 0.03 && q.y < 0.97) {
		float stride = fract(z * STRIDES) * 24.0;
		float now = floor(stride);
		vec4 w = mix(step_picture(q, now, across, down), step_picture(q, mod(now + 1.0, 24.0), across, down), stride - now);
		vec3 coat = mix(w.rgb, vec3(0.80, 0.85, 0.90), 1.0 - exp(-max(z - 1.6, 0.0) * 0.16));
		c = mix(c, coat, w.a * shown);
	}
	// Mist drifts between the trees and low over the snow.
	float low = exp(-pow((p.y - 1.82) * 9.0, 2.0)) + 0.30 * smoothstep(0.9, 0.5, p.y);
	float mist = low * smoothstep(0.38, 0.85, cloudy(vec2(p.x * 2.6 + clock * 0.10, p.y * 6.0 + 0.3 * sin(clock * 0.2))));
	c = mix(c, vec3(0.90, 0.94, 0.98), mist * 0.50 * alive);
	COLOR.rgb = mix(c, vec3(1.0), snow(p) * 0.92 * alive);
}
