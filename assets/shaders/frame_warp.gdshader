shader_type canvas_item;
// A premium frame's shimmer (AnimatedFrame): light moving over the painted
// frame, only on the frame itself (the picture's alpha).
// The glass shimmer: its position along [shimmer_dir] (-1 = hidden), its
// half width, colour (alpha = strength) and, if > 0, the gap to a second band.
uniform float shimmer = -1.0;
uniform vec2 shimmer_dir = vec2(0.8, 0.6);
uniform float shimmer_width = 0.07;
uniform vec4 shimmer_color : source_color = vec4(1.0, 1.0, 1.0, 0.45);
uniform float shimmer_gap = 0.0;
// How the light moves: 0 a straight band gliding across; 1 a ring of light
// spreading out from [shimmer_center]; 2 a comet of light running round the
// frame (shimmer = 0..1 of the way round, from the top, clockwise);
// 3 a band that only catches the brightest metal (a specular glint).
uniform int shimmer_style = 0;
uniform vec2 shimmer_center = vec2(0.5, 0.5);

// The node's tint alone (in fragment(), COLOR already holds the picture).
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 uv = UV;
	vec4 picture = texture(TEXTURE, uv);
	// Light moves over the frame, only on the frame itself.
	float band = 0.0;
	if (shimmer > -5.0) {
		if (shimmer_style == 2) {
			vec2 d = uv - shimmer_center;
			float round_at = fract(atan(d.y, d.x) / 6.28318 + 0.25);
			// 0 at the comet's head, growing along its tail.
			float behind = fract(shimmer - round_at);
			band = pow(1.0 - clamp(behind / shimmer_width, 0.0, 1.0), 2.0) + (1.0 - smoothstep(0.0, 0.01, 1.0 - behind));
		} else {
			float along = shimmer_style == 1 ? distance(uv, shimmer_center) : dot(uv, shimmer_dir);
			band = 1.0 - smoothstep(0.0, shimmer_width, abs(along - shimmer));
			if (shimmer_gap > 0.0) {
				band = max(band, 0.7 * (1.0 - smoothstep(0.0, shimmer_width, abs(along - shimmer + shimmer_gap))));
			}
		}
		if (shimmer_style >= 2) {
			// The bright metal and stones catch it most (the comet still
			// lights the dark enamel a little as it passes).
			float lum = dot(picture.rgb, vec3(0.299, 0.587, 0.114));
			float shine = smoothstep(0.3, 0.75, lum);
			band *= (shimmer_style == 2 ? 0.45 + 1.4 * shine : 1.6 * shine);
		}
	}
	picture.rgb += shimmer_color.rgb * band * shimmer_color.a * picture.a;
	COLOR = picture * tint;
}
