shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform vec2 gaze; uniform vec3 iris : source_color = vec3(1.0);
void fragment() { if (texture(tex, UV).a < 0.6) discard; vec2 c1 = vec2(0.7067, 0.298); vec2 c2 = vec2(0.2917, 0.7108); vec2 c = distance(UV, c1) < distance(UV, c2) ? c1 : c2; vec2 q = (UV - c - gaze) / 0.1135 / 1.42; float r = length(q); float a = atan(q.y, q.x);
	float f = 0.5 + 0.5 * sin(a * 23.0 + 3.0 * sin(a * 7.0)); float f2 = 0.5 + 0.5 * sin(a * 41.0 + 2.0 * sin(a * 11.0)); vec3 k = iris * (0.75 + 0.5 * f * f2 + 0.9 * smoothstep(0.35, 0.95, r) * smoothstep(-0.9, 0.9, q.y)); k = mix(k, iris * 0.10, smoothstep(0.74, 0.97, r)); k = mix(vec3(0.004), k, smoothstep(0.44, 0.50, r));
	vec3 w = vec3(0.86, 0.87, 0.89); ALBEDO = mix(k, w, smoothstep(0.97, 1.05, r)); ROUGHNESS = 0.4; SPECULAR = 0.2; vec2 hl = q - vec2(-0.34, -0.40); float g1 = smoothstep(0.22, 0.17, length(hl)); float g2 = smoothstep(0.12, 0.07, length(q - vec2(0.36, 0.40))); EMISSION = vec3(1.0) * g1 + vec3(0.35) * g2 + k * 0.10 * (1.0 - smoothstep(0.97, 1.05, r)); }
