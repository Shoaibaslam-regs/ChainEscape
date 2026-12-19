shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform vec3 tint : source_color; uniform float dens = 0.1;
void fragment() { if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL; ALBEDO = tint * 0.6; ROUGHNESS = 0.05; SPECULAR = 0.6 * dens; float s = smoothstep(0.02, 0.0, abs(fract((SCREEN_UV.x + SCREEN_UV.y) * 5.0) - 0.5) - 0.06); ALPHA = clamp(dens + s * 0.10, 0.0, 1.0); EMISSION = vec3(1.0) * s; }
