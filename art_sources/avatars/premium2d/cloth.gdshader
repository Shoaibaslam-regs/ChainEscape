shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
uniform bool idp = false; uniform vec3 idc = vec3(0.0); const float edge = 0.12; const float soft = 0.1; const vec3 shade_c = vec3(0.56, 0.46, 0.66); const vec3 warm = vec3(1.0);
uniform vec3 tint : source_color; uniform sampler2D nor; uniform float usenor = 1.0; uniform float scale = 60.0; varying vec3 mp; void vertex() { mp = VERTEX; }
void fragment() { if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL; float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); float rimk = smoothstep(0.55, 0.75, fr) * smoothstep(0.0, 0.5, NORMAL.x * 0.9 + NORMAL.y * 0.35); vec3 emi = vec3(0.0); float idg = 0.0;
vec3 c = tint * 1.12; if (usenor > 0.5) { vec3 nn = textureLod(nor, UV, 2.0).rgb * 2.0 - 1.0; NORMAL = normalize(NORMAL + (TANGENT * nn.x + BINORMAL * nn.y) * 0.5); } ALBEDO = c; emi = (c * 0.5 + 0.06) * rimk;
 if (idp) { ALBEDO = vec3(0.0); EMISSION = vec3(idc.r, idg, idc.b); } else { EMISSION = emi; } }

void light() { float l = dot(NORMAL, LIGHT); float a = smoothstep(0.25, 0.75, ATTENUATION); float k = smoothstep(edge - soft, edge + soft, l) * a; vec3 lit = mix(shade_c, vec3(1.0), k); lit = mix(lit, lit * warm, (1.0 - abs(k * 2.0 - 1.0)) * 0.8); DIFFUSE_LIGHT += lit * step(0.5, LIGHT_COLOR.r); }
