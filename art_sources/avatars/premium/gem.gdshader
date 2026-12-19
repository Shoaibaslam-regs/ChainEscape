shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color; uniform float glow = 0.6;
void fragment() { if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL; float f = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5); vec3 t2 = tint * tint * 0.9; ALBEDO = t2 * mix(1.2, 0.35, f); METALLIC = 0.25; ROUGHNESS = 0.04; SPECULAR = 0.9; CLEARCOAT = 1.0; CLEARCOAT_ROUGHNESS = 0.02; EMISSION = t2 * glow * (0.20 + 0.45 * f); RIM = 0.6; RIM_TINT = 0.4; }
