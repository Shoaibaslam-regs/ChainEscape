shader_type canvas_item;
render_mode blend_add;
// A name plate's shimmer (PlateShimmer): light drawn over the plate, only
// where the plate is (its picture's alpha), added on top.
// [sweep]: the light's position along [direction] in plate space (0..1 of the
// plate's width and height; < -5 = none). [plate_origin], [plate_size]: the
// plate's rect in this node's space, so the light runs across the whole
// plate even though it is drawn in three slices.
// Style 0 (Obsidian): glass. A sharp bright streak with a soft, wide
// reflection trailing it, like light sliding over polished black glass.
// Style 1 (Diamond): facets. A prism band whose colour runs through the
// rainbow, caught mostly by the brightest facets, with a white core.

uniform float sweep = -10.0;
uniform vec2 direction = vec2(1.0, 0.35);
uniform float width = 0.06;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.6);
uniform int style = 0;
uniform vec2 plate_origin = vec2(0.0);
uniform vec2 plate_size = vec2(1.0);

varying vec2 plate_uv;

void vertex() {
	plate_uv = (VERTEX - plate_origin) / plate_size;
}

vec3 rainbow(float t) {
	return clamp(abs(fract(t + vec3(0.0, 0.333, 0.667)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	vec4 picture = texture(TEXTURE, UV);
	float light = 0.0;
	vec3 colour = tint.rgb;
	if (sweep > -5.0) {
		float along = dot(plate_uv, direction) - sweep;
		if (style == 1) {
			float band = 1.0 - smoothstep(0.0, width * 2.2, abs(along));
			float core = 1.0 - smoothstep(0.0, width * 0.35, abs(along));
			float lum = dot(picture.rgb, vec3(0.299, 0.587, 0.114));
			band *= 0.35 + 1.1 * smoothstep(0.45, 0.9, lum);
			colour = mix(rainbow(along * 2.5 + plate_uv.y * 0.6), vec3(1.0), 0.45);
			colour = mix(colour, vec3(1.0), core);
			light = max(band, core);
		} else {
			float streak = 1.0 - smoothstep(0.0, width, abs(along));
			// The soft reflection trails behind the streak.
			float behind = clamp(-along, 0.0, 1.0);
			float glow = (1.0 - smoothstep(0.0, width * 5.0, behind)) * step(along, 0.0) * 0.35;
			light = max(streak, glow);
		}
	}
	COLOR = vec4(colour, light * tint.a * picture.a);
}
