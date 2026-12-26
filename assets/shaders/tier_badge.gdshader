shader_type canvas_item;
// The tier badge in its show: a band of light across it, heat (or frost)
// climbing up from below, and all white at the moment it breaks or lands.

uniform float shine = -1.0;
uniform float white = 0.0;
uniform vec4 hot : source_color = vec4(1.0, 0.35, 0.05, 1.0);
uniform float heat = 0.0;
uniform float line = 1.2;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.333));
	float e = smoothstep(line - 0.35, line + 0.05, UV.y);
	c.rgb = mix(c.rgb, hot.rgb * (0.45 + 1.5 * l), heat * e * 0.85);
	c.rgb += hot.rgb * heat * (1.0 - smoothstep(0.0, 0.10, abs(UV.y - line + 0.12))) * 0.9;
	float s = abs(UV.x + UV.y * 0.45 - shine);
	c.rgb += vec3(1.0, 0.97, 0.9) * ((1.0 - smoothstep(0.0, 0.13, s)) * 0.55 + (1.0 - smoothstep(0.0, 0.03, s)) * 0.4) * (0.35 + l);
	c.rgb = mix(c.rgb, vec3(1.0), white);
	COLOR = vec4(c.rgb, c.a * COLOR.a);
}
