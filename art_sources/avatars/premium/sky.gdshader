shader_type sky;
void sky() { vec3 d = EYEDIR; vec3 c = mix(vec3(0.34, 0.30, 0.28), vec3(0.62, 0.66, 0.74), smoothstep(-0.5, 0.9, d.y));
	vec3 k = normalize(vec3(-0.62, 0.45, 0.72)); c += vec3(5.0, 4.7, 4.3) * smoothstep(0.955, 0.975, dot(d, k));
	c += vec3(1.8, 2.0, 2.4) * smoothstep(0.12, 0.05, abs(d.x - 0.86)) * smoothstep(-0.3, 0.1, d.y) * smoothstep(0.75, 0.5, d.y); COLOR = c; }
