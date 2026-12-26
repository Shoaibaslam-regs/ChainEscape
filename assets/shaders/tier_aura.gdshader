shader_type canvas_item;
// Round a resting high-tier badge (Tiers.shine), on a square half as big
// again as the badge. back: a soft glow in the tier's colour that breathes
// (Legend's flickers like fire). front: sparkles twinkling in turn (Diamond,
// Legend) and, for Legend, warm embers drifting up. Stronger by tier:
// 1 Amethyst, 2 Diamond, 3 Legend.

uniform float strength = 1.0;
uniform bool front = false;
uniform vec4 tint : source_color = vec4(0.75, 0.55, 1.0, 1.0);
uniform vec4 spark_color : source_color = vec4(0.9, 0.95, 1.0, 1.0);
uniform float clock = -1.0;

float star(vec2 d, float size) {
	d /= size;
	float core = exp(-dot(d, d) * 14.0);
	float arms = exp(-abs(d.y) * 30.0) * exp(-abs(d.x) * 3.2) + exp(-abs(d.x) * 30.0) * exp(-abs(d.y) * 3.2);
	return core + 0.9 * arms;
}

float twinkle(float t, float offset) {
	return pow(max(sin(t * 1.7 + offset), 0.0), 5.0);
}

void fragment() {
	float t = clock >= 0.0 ? clock : TIME;
	vec2 p = UV - vec2(0.5);
	if (!front) {
		float d = length(p * vec2(1.0, 1.08)) * 2.0;
		float glow = exp(-d * d * 3.2) * (1.0 - smoothstep(0.75, 1.0, d));
		float breath = 0.78 + 0.22 * sin(t * 1.3);
		if (strength > 2.5) {
			breath *= 0.85 + 0.15 * sin(t * 6.1) * sin(t * 3.7 + 1.0);
		}
		COLOR = vec4(tint.rgb, glow * (0.27 + 0.15 * (strength - 1.0)) * breath * COLOR.a);
	} else {
		float sparkle = 0.0;
		if (strength > 1.5) {
			float size = 0.05 + 0.01 * strength;
			sparkle += star(p - vec2(-0.27, -0.2), size) * twinkle(t, 0.0);
			sparkle += star(p - vec2(0.25, -0.05), size * 0.8) * twinkle(t, 2.1);
			sparkle += star(p - vec2(-0.08, 0.27), size * 0.7) * twinkle(t, 4.2);
			if (strength > 2.5) {
				sparkle += star(p - vec2(0.12, -0.3), size * 0.9) * twinkle(t * 1.25, 1.0);
			}
		}
		float embers = 0.0;
		if (strength > 2.5) {
			for (int k = 0; k < 7; k++) {
				float f = float(k);
				float life = fract(t * (0.22 + 0.04 * mod(f, 3.0)) + f * 0.37);
				vec2 at = vec2(sin(f * 12.9898) * 0.28 + sin(t * 1.3 + f) * 0.03, 0.34 - life * 0.62);
				float r = 0.012 + 0.006 * mod(f, 2.0);
				embers += exp(-dot(p - at, p - at) / (r * r)) * sin(3.14159 * life);
			}
		}
		vec3 rgb = mix(spark_color.rgb, vec3(1.0, 0.72, 0.3), clamp(embers * 1.5, 0.0, 1.0) * step(2.5, strength));
		COLOR = vec4(rgb, clamp(sparkle * 0.9 + embers * 0.9, 0.0, 1.0) * COLOR.a);
	}
}
