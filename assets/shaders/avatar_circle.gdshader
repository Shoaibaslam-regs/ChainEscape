shader_type canvas_item;
// An avatar trimmed to a circle, with nothing behind it (no disc, no rim).
// The avatar (a bust) is zoomed a little so the face fills the circle.

uniform vec4 disc_color : source_color = vec4(0.96, 0.94, 0.89, 1.0);
uniform vec4 rim_color : source_color = vec4(0.91, 0.69, 0.29, 1.0);
uniform float rim = 0.0;
uniform float zoom = 1.12;
uniform vec2 focus = vec2(0.5, 0.47);

void fragment() {
	vec2 from_centre = UV - vec2(0.5);
	float d = length(from_centre) * 2.0;
	vec2 source = focus + from_centre / zoom;
	vec4 picture = texture(TEXTURE, source);
	if (source.x < 0.0 || source.y < 0.0 || source.x > 1.0 || source.y > 1.0) {
		picture = vec4(0.0);
	}
	// No disc behind: only the avatar itself, trimmed to the circle.
	float edge = fwidth(d);
	float inside = 1.0 - smoothstep(1.0 - edge, 1.0, d);
	COLOR = vec4(picture.rgb, picture.a * inside);
}
