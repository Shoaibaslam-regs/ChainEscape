shader_type spatial;
render_mode blend_add, depth_draw_never;
void fragment() { ALBEDO = vec3(0.0); ROUGHNESS = 0.03; SPECULAR = 0.28; ALPHA = 1.0; }
