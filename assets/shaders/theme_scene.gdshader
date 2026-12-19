shader_type canvas_item;
// The still picture, sharp, plus what moves in it: ThemeScene works that out
// at half size (theme_ember_forge, theme_onyx), which a phone can afford.
uniform sampler2D change_map : filter_linear;

void fragment() {
	COLOR.rgb = texture(TEXTURE, UV).rgb + (texture(change_map, UV).rgb - 128.0 / 255.0) * 2.0;
}
