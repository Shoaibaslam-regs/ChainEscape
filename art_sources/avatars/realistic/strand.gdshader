shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color; uniform vec3 centre; uniform float width = 0.0062;
varying vec3 tv; varying vec3 nv; varying float rnd; varying float along;
void vertex() { vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 t = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vec3 to = PROJECTION_MATRIX[3][3] > 0.5 ? vec3(0.0, 0.0, 1.0) : normalize(-p);
	vec3 s = normalize(cross(t, to)); p += s * (UV.x - 0.5) * width * (1.0 - 0.75 * UV.y * UV.y); tv = t; rnd = UV2.x; along = UV.y;
	vec3 nn = normalize((MODELVIEW_MATRIX * vec4(normalize(VERTEX - centre), 0.0)).xyz); VERTEX = p; NORMAL = nn; nv = nn; POSITION = PROJECTION_MATRIX * vec4(p, 1.0); }
void fragment() { NORMAL = normalize(nv); ALBEDO = tint * (0.60 + 0.65 * rnd) * mix(0.6, 1.05, smoothstep(0.0, 0.6, along)); ROUGHNESS = 1.0; SPECULAR = 0.0; AO = mix(0.35, 1.0, smoothstep(0.0, 0.6, along)); AO_LIGHT_AFFECT = 0.25; }
void light() { float att = mix(LIGHT.z > 0.0 ? 0.42 : 0.0, 1.0, ATTENUATION); vec3 t = normalize(tv); float tl = dot(t, LIGHT); float tn = mix(0.55, 1.0, sqrt(max(0.0, 1.0 - tl * tl))); float wrap = smoothstep(-0.35, 1.0, dot(NORMAL, LIGHT)) * mix(1.0, 0.10, step(LIGHT.z, 0.0)) * mix(0.55, 1.0, step(LIGHT.x, 0.0)); DIFFUSE_LIGHT += LIGHT_COLOR * att * tn * wrap * 0.20;
	vec3 h = normalize(LIGHT + VIEW); float a = dot(normalize(t + NORMAL * (0.06 + 0.10 * (rnd - 0.5))), h); float b = dot(normalize(t - NORMAL * (0.10 + 0.14 * (rnd - 0.5))), h); float s1 = pow(sqrt(max(0.0, 1.0 - a * a)), 130.0); float s2 = pow(sqrt(max(0.0, 1.0 - b * b)), 36.0);
	SPECULAR_LIGHT += LIGHT_COLOR * att * wrap * (s1 * 0.014 + s2 * 0.16 * ALBEDO * 2.0) * (0.5 + rnd); }
