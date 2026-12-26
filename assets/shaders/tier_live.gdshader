shader_type canvas_item;
// A resting tier badge's sheen (Tiers.shine): a soft band of light crosses
// it now and then, and it breathes a little in its tier's colour. Stronger
// by tier: 1 Amethyst, 2 Diamond, 3 Legend.

uniform float strength = 1.0;
uniform vec4 tint : source_color = vec4(0.75, 0.55, 1.0, 1.0);
uniform float period = 4.5;
// Preview films step time themselves; below 0 the shader uses TIME.
uniform float clock = -1.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.333));
	float t = clock >= 0.0 ? clock : TIME;
	float breath = 0.5 + 0.5 * sin(t * 1.3);
	c.rgb += tint.rgb * breath * (0.03 + 0.03 * (strength - 1.0)) * (0.4 + l);
	float phase = fract(t / period);
	float at = mix(-0.4, 1.6, smoothstep(0.0, 0.3, phase));
	float s = abs(UV.x + UV.y * 0.5 - at);
	float band = (1.0 - smoothstep(0.0, 0.1 + 0.03 * strength, s)) * (0.2 + 0.12 * strength) + (1.0 - smoothstep(0.0, 0.025, s)) * (0.12 + 0.1 * strength);
	c.rgb += band * (0.4 + l);
	COLOR = vec4(c.rgb, c.a * COLOR.a);
}
