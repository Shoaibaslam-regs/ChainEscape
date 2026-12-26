shader_type canvas_item;
render_mode blend_add;
// The flames that rise as a player becomes a Legend.

uniform sampler2D noise : repeat_enable, filter_linear;
uniform float time = 0.0;
uniform float power = 0.0;

void fragment() {
	float y = 1.0 - UV.y;
	float a = texture(noise, vec2(UV.x * 0.9, UV.y * 0.55 + time * 0.42)).r;
	float b = texture(noise, vec2(UV.x * 2.1 + 0.3, UV.y * 1.2 + time * 0.85)).r;
	float f = (a * 0.62 + b * 0.38) * 1.35 * power - y * 1.15 + 0.24 * abs(UV.x - 0.5) * power - 0.05;
	float k = smoothstep(0.0, 0.38, f);
	vec3 c = mix(vec3(0.75, 0.04, 0.01), vec3(1.0, 0.36, 0.04), smoothstep(0.05, 0.40, f));
	c = mix(c, vec3(1.0, 0.82, 0.36), smoothstep(0.34, 0.75, f));
	COLOR = vec4(c * k * (0.55 + 0.45 * k), 1.0);
}
