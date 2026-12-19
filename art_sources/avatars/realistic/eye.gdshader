shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform vec3 iris : source_color = vec3(1.0);
void fragment() { vec4 c = texture(tex, UV); if (c.a < 0.6) discard; float m = max(c.r, max(c.g, c.b)); float s = (m - min(c.r, min(c.g, c.b))) / max(m, 0.001); ALBEDO = mix(c.rgb * vec3(1.02, 1.03, 1.05), c.rgb * iris * 1.6, smoothstep(0.35, 0.6, s)); ROUGHNESS = 0.4; SPECULAR = 0.2; }
