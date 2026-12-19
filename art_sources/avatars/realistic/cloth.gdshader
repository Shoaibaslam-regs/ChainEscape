shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D aot : filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0); uniform float mono = 0.0; uniform float gain = 1.0; uniform float inner = 1.0; uniform float flat_lum = 0.0;
void fragment() { vec4 c = texture(tex, UV); float l = dot(c.rgb, vec3(0.3, 0.5, 0.2)); vec3 w = textureLod(tex, UV, 5.5).rgb; float inr = smoothstep(0.05, 0.12, (w.r - w.g) / max(w.r, 0.004)) * inner; l = mix(l * gain, 0.8, flat_lum); ALBEDO = mix(c.rgb, tint * l, mono); ALBEDO = mix(ALBEDO, vec3(0.62, 0.62, 0.64), inr); NORMAL_MAP = texture(nor, UV).rgb; NORMAL_MAP_DEPTH = 1.0; ROUGHNESS = 0.85; SPECULAR = 0.25; AO = texture(aot, UV).r; AO_LIGHT_AFFECT = 0.4; RIM = 0.25; RIM_TINT = 0.6; ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.5; }
