// Shared by the moving theme backgrounds (theme_*.gdshader). Each one moves
// parts of a still picture; ThemeScene sets the clock, 30 times a second.
// p is the picture's own space: x 0..1 across, y 0 (top) .. 2.222 (bottom).
uniform float clock = 0.0;
// 0 with Reduced motion: the picture stays still and nothing flies by.
uniform float alive = 1.0;
const float TALL = 2.2222;

float h11(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h21(vec2 q) { q = fract(q * vec2(123.34, 456.21)); q += dot(q, q + 45.32); return fract(q.x * q.y); }
vec2 h22(vec2 q) { float n = h21(q); return vec2(n, h21(q + n + 17.3)); }
// Smooth noise, 0..1, read from a small picture of random dots (made by
// ThemeScreen.noise): one look-up, where working it out took four hashes for
// every point of the screen.
uniform sampler2D noise_map : repeat_enable, filter_linear;
const float NOISE_SIDE = 64.0;
float vn(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	return textureLod(noise_map, (i + f * f * (3.0 - 2.0 * f) + 0.5) / NOISE_SIDE, 0.0).r;
}
mat2 turn(float a) { float c = cos(a); float s = sin(a); return mat2(vec2(c, s), vec2(-s, c)); }

// What these shaders paint is not the scene but how far it differs from the
// still picture (theme_scene.gdshader adds it back). No change is exactly 128.
vec3 change(vec3 moved, vec3 still) { return (moved - still) * 0.5 + 128.0 / 255.0; }

// Slides the picture along [move] for ever: two copies half a step apart, each
// faded out at the moment it jumps back.
// (A macro, as Godot can't hand TEXTURE to a function.)
#define DRIFT(uv, move, rate) mix(texture(TEXTURE, (uv) - (move) * (fract(clock * (rate)) - 0.5)).rgb, texture(TEXTURE, (uv) - (move) * (fract(clock * (rate) + 0.5) - 0.5)).rgb, abs(2.0 * fract(clock * (rate)) - 1.0))
