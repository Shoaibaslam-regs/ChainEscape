shader_type canvas_item;
// Brings a flat painted frame to life: up to four soft round regions of the
// picture (a head, a tail, a body) are nudged by their own offset, fading
// to nothing at the region's edge, so the rest of the painting stays still.
// Each region: xy = centre, z = radius (all in 0..1 picture space);
// its offset is in picture space too. Where [still_mask] is white (a ring's
// metal) the picture never moves, so only the creature around it does.

uniform vec3 region_0 = vec3(0.0, 0.0, 0.0);
uniform vec2 offset_0 = vec2(0.0);
uniform vec3 region_1 = vec3(0.0, 0.0, 0.0);
uniform vec2 offset_1 = vec2(0.0);
uniform vec3 region_2 = vec3(0.0, 0.0, 0.0);
uniform vec2 offset_2 = vec2(0.0);
uniform vec3 region_3 = vec3(0.0, 0.0, 0.0);
uniform vec2 offset_3 = vec2(0.0);
uniform vec3 region_4 = vec3(0.0, 0.0, 0.0);
uniform vec2 offset_4 = vec2(0.0);
uniform vec3 region_5 = vec3(0.0, 0.0, 0.0);
uniform vec2 offset_5 = vec2(0.0);
uniform bool use_still = false;
uniform sampler2D still_mask : filter_linear;
// The glass shimmer: its position along [shimmer_dir] (-1 = hidden), its
// half width, colour (alpha = strength) and, if > 0, the gap to a second band.
uniform float shimmer = -1.0;
uniform vec2 shimmer_dir = vec2(0.8, 0.6);
uniform float shimmer_width = 0.07;
uniform vec4 shimmer_color : source_color = vec4(1.0, 1.0, 1.0, 0.45);
uniform float shimmer_gap = 0.0;

// The node's tint alone (in fragment(), COLOR already holds the picture).
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

vec2 pull(vec2 uv, vec3 region, vec2 offset) {
	if (region.z <= 0.0) {
		return vec2(0.0);
	}
	float weight = 1.0 - smoothstep(0.0, 1.0, distance(uv, region.xy) / region.z);
	return offset * weight;
}

void fragment() {
	vec2 uv = UV;
	vec2 shift = pull(uv, region_0, offset_0) + pull(uv, region_1, offset_1) + pull(uv, region_2, offset_2) + pull(uv, region_3, offset_3) + pull(uv, region_4, offset_4) + pull(uv, region_5, offset_5);
	if (use_still) {
		shift *= 1.0 - texture(still_mask, uv).r;
	}
	vec4 picture = texture(TEXTURE, uv - shift);
	// A band of light glides across the frame, only on the frame itself.
	float along = dot(uv, shimmer_dir);
	float band = 1.0 - smoothstep(0.0, shimmer_width, abs(along - shimmer));
	if (shimmer_gap > 0.0) {
		band = max(band, 0.7 * (1.0 - smoothstep(0.0, shimmer_width, abs(along - shimmer + shimmer_gap))));
	}
	picture.rgb += shimmer_color.rgb * band * shimmer_color.a * picture.a;
	COLOR = picture * tint;
}
