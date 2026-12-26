shader_type canvas_item;
// Frosted dark glass: what is behind, blurred and tinted, from top_color to
// low_color (their alpha: how much tint covers the blur).

uniform sampler2D screen : hint_screen_texture, filter_linear;
// How far the blur reaches, in screen pixels.
uniform float reach = 18.0;
uniform vec4 top_color : source_color = vec4(0.035, 0.04, 0.085, 0.82);
uniform vec4 low_color : source_color = vec4(0.015, 0.015, 0.035, 0.93);

void fragment() {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 16; i++) {
		float a = float(i) * 2.39996;
		float r = sqrt((float(i) + 0.5) / 16.0);
		sum += texture(screen, SCREEN_UV + vec2(cos(a), sin(a)) * r * reach * SCREEN_PIXEL_SIZE).rgb;
	}
	sum /= 16.0;
	vec4 tint = mix(top_color, low_color, UV.y);
	COLOR = vec4(mix(sum, tint.rgb, tint.a), COLOR.a);
}
