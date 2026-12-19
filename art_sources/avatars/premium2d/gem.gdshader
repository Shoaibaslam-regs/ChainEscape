shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
uniform bool idp = false; uniform vec3 idc = vec3(0.0); const float edge = -0.4; const float soft = 0.2; const vec3 shade_c = vec3(0.8, 0.75, 0.9); const vec3 warm = vec3(1.0);
uniform vec3 tint : source_color; uniform float glow = 0.6;
void fragment() { if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL; float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); float rimk = smoothstep(0.55, 0.75, fr) * smoothstep(0.0, 0.5, NORMAL.x * 0.9 + NORMAL.y * 0.35); vec3 emi = vec3(0.0); float idg = 0.0;
float y = NORMAL.y * 0.7 - NORMAL.x * 0.7; vec3 c = mix(tint * tint * 0.55, tint, smoothstep(-0.5, 0.2, y)); c = mix(c, mix(tint, vec3(1.0), 0.65), smoothstep(0.35, 0.5, y)); c = mix(c, tint * 1.05, smoothstep(0.93, 0.97, dot(NORMAL, VIEW)) * 0.6); ALBEDO = c * 0.55; emi = c * 0.5;
 if (idp) { ALBEDO = vec3(0.0); EMISSION = vec3(idc.r, idg, idc.b); } else { EMISSION = emi; } }

void light() { float l = dot(NORMAL, LIGHT); float a = smoothstep(0.25, 0.75, ATTENUATION); float k = smoothstep(edge - soft, edge + soft, l) * a; vec3 lit = mix(shade_c, vec3(1.0), k); lit = mix(lit, lit * warm, (1.0 - abs(k * 2.0 - 1.0)) * 0.8); DIFFUSE_LIGHT += lit * step(0.5, LIGHT_COLOR.r); }
