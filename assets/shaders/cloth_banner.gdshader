shader_type canvas_item;
render_mode blend_premul_alpha;
// A cloth banner: the mesh follows the net's points (ClothNet) along smooth
// curves, with light and shade on its folds. The picture on it is painted
// once into a window of its own, so its colours arrive premultiplied.

const int COLS = 7;
const int ROWS = 11;
uniform vec3 points[77];
// Net units to pixels, and the net's size.
uniform float unit = 1.846;
uniform vec2 cloth_size = vec2(120.0, 258.0);
uniform float eye = 700.0;

varying vec3 facing;

vec3 net(int c, int r) {
	return points[clamp(r, 0, ROWS - 1) * COLS + clamp(c, 0, COLS - 1)];
}

// Past the edges the cloth goes on straight.
vec3 column(int c, int r) {
	if (r < 0) {
		return net(c, 0) * 2.0 - net(c, 1);
	}
	if (r > ROWS - 1) {
		return net(c, ROWS - 1) * 2.0 - net(c, ROWS - 2);
	}
	return net(c, r);
}

vec3 spot(int c, int r) {
	if (c < 0) {
		return column(0, r) * 2.0 - column(1, r);
	}
	if (c > COLS - 1) {
		return column(COLS - 1, r) * 2.0 - column(COLS - 2, r);
	}
	return column(c, r);
}

vec4 weights(float t) {
	float t2 = t * t;
	float t3 = t2 * t;
	return 0.5 * vec4(-t3 + 2.0 * t2 - t, 3.0 * t3 - 5.0 * t2 + 2.0, -3.0 * t3 + 4.0 * t2 + t, t3 - t2);
}

vec4 slopes(float t) {
	float t2 = t * t;
	return 0.5 * vec4(-3.0 * t2 + 4.0 * t - 1.0, 9.0 * t2 - 10.0 * t, -9.0 * t2 + 8.0 * t + 1.0, 3.0 * t2 - 2.0 * t);
}

void vertex() {
	vec2 at = UV * vec2(float(COLS - 1), float(ROWS - 1));
	vec2 from = min(floor(at), vec2(float(COLS - 2), float(ROWS - 2)));
	vec2 t = at - from;
	vec4 wx = weights(t.x);
	vec4 wy = weights(t.y);
	vec4 sx = slopes(t.x);
	vec4 sy = slopes(t.y);
	vec3 place = vec3(0.0);
	vec3 across = vec3(0.0);
	vec3 down = vec3(0.0);
	for (int r = 0; r < 4; r++) {
		vec3 row = vec3(0.0);
		vec3 row_slope = vec3(0.0);
		for (int c = 0; c < 4; c++) {
			vec3 p = spot(int(from.x) + c - 1, int(from.y) + r - 1);
			row += p * wx[c];
			row_slope += p * sx[c];
		}
		place += row * wy[r];
		across += row_slope * wy[r];
		down += row * sy[r];
	}
	facing = cross(across, down);
	// Nearer parts look a little bigger.
	vec2 middle = cloth_size * vec2(0.5, 0.4);
	float k = eye / (eye - clamp(place.z, -300.0, 300.0));
	VERTEX = (middle + (place.xy - middle) * k) * unit;
}

void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	vec3 n = normalize(facing);
	if (n.z < 0.0) {
		n = -n;
	}
	float lit = dot(n, normalize(vec3(-0.55, -0.38, 0.74))) / 0.74;
	float shade = clamp(mix(1.0, lit, 0.85), 0.42, 1.22);
	float satin = pow(max(dot(n, normalize(vec3(-0.42, -0.2, 0.88))), 0.0), 22.0);
	vec3 colour = paint.rgb * shade + paint.a * vec3(1.0, 0.96, 0.86) * max(satin - 0.096, 0.0) * 0.2;
	COLOR = vec4(min(colour, vec3(paint.a)), paint.a);
}
