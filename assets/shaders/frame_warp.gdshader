shader_type canvas_item;
// Brings a flat painted frame to life: up to four soft round regions of the
// picture (a head, a tail, a body) are nudged by their own offset, fading
// to nothing at the region's edge, so the rest of the painting stays still.
// Each region: xy = centre, z = radius (all in 0..1 picture space);
// its offset is in picture space too.

uniform vec3 region_0 = vec3(0.0, 0.0, 0.0);
uniform vec2 offset_0 = vec2(0.0);
uniform vec3 region_1 = vec3(0.0, 0.0, 0.0);
uniform vec2 offset_1 = vec2(0.0);
uniform vec3 region_2 = vec3(0.0, 0.0, 0.0);
uniform vec2 offset_2 = vec2(0.0);
uniform vec3 region_3 = vec3(0.0, 0.0, 0.0);
uniform vec2 offset_3 = vec2(0.0);

vec2 pull(vec2 uv, vec3 region, vec2 offset) {
	if (region.z <= 0.0) {
		return vec2(0.0);
	}
	float weight = 1.0 - smoothstep(0.0, 1.0, distance(uv, region.xy) / region.z);
	return offset * weight;
}

void fragment() {
	vec2 uv = UV;
	vec2 shift = pull(uv, region_0, offset_0) + pull(uv, region_1, offset_1) + pull(uv, region_2, offset_2) + pull(uv, region_3, offset_3);
	COLOR = texture(TEXTURE, uv - shift) * COLOR;
}
