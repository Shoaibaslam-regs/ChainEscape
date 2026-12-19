shader_type canvas_item;
// Ember Forge: the lava stands still; only small sparks fly up.
#include "res://assets/shaders/theme_motion.gdshaderinc"

vec3 sparks(vec2 p) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float size = 7.0 + 3.5 * k;
		vec2 q = p * vec2(size, size * 0.55);
		q.y += clock * (0.42 + 0.16 * k);
		vec2 cell = floor(q);
		if (h21(cell + 5.0 + k) < 0.42) {
			continue;
		}
		vec2 r = h22(cell + k * 19.0);
		vec2 at = vec2(0.3 + 0.4 * r.x + 0.2 * sin(clock * (0.9 + r.y) + r.x * 20.0), 0.25 + 0.5 * r.y);
		vec2 d = (fract(q) - at) / vec2(size, size * 0.55);
		float far = length(d * vec2(1.0, 0.72));
		float tiny = 0.0016 + 0.0016 * r.x;
		float flicker = 0.6 + 0.4 * sin(clock * (7.0 + 9.0 * r.y) + r.x * 40.0);
		sum += flicker * (vec3(1.0, 0.78, 0.38) * smoothstep(tiny, tiny * 0.3, far) * 0.85 + vec3(1.0, 0.30, 0.04) * exp(-far * 190.0) * 0.28);
	}
	return sum;
}

void fragment() {
	vec2 p = UV * vec2(1.0, TALL);
	vec3 still = texture(TEXTURE, UV).rgb;
	COLOR.rgb = change(still + sparks(p) * alive, still);
}
