// Céu do Skyfall: fim de tarde, halo largo do sol, cirros altos e um horizonte de cúmulos. Sem TIME: é calculado uma vez.
shader_type sky;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 zenite : source_color = vec3(0.07, 0.2, 0.52);
uniform vec3 meio : source_color = vec3(0.3, 0.52, 0.82);
uniform vec3 horizonte : source_color = vec3(1.0, 0.76, 0.56);
uniform vec3 oposto : source_color = vec3(0.62, 0.66, 0.86);
uniform vec3 fundo : source_color = vec3(0.52, 0.5, 0.72);
void sky() {
	vec3 d = EYEDIR;
	float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
	float lado = dot(normalize(d.xz + 1e-5), normalize(LIGHT0_DIRECTION.xz)) * 0.5 + 0.5;
	vec3 hor = mix(oposto, horizonte, smoothstep(0.25, 1.0, lado));
	float h = max(d.y, 0.0);
	vec3 c = mix(hor, meio, smoothstep(0.0, 0.26, h));
	c = mix(c, zenite, smoothstep(0.16, 0.85, h));
	// cirros: riscos finos esticados pelo vento
	vec2 q = d.xz / (h + 0.16);
	float a = texture(noise_tex, q * vec2(0.055, 0.2) + 0.3).r;
	float b = texture(noise_tex, q * vec2(0.19, 0.62)).r;
	float ci = smoothstep(0.5, 0.86, a * 0.68 + b * 0.38) * smoothstep(0.03, 0.22, h);
	c = mix(c, mix(vec3(0.86, 0.87, 0.97), vec3(1.15, 0.94, 0.76), lado * 0.8), ci * 0.6);
	// banco de cúmulos no horizonte
	float ang = atan(d.z, d.x) / 6.28318;
	float crista = texture(noise_tex, vec2(ang * 3.0, 0.21)).r * 0.75 + texture(noise_tex, vec2(ang * 11.0, 0.63)).r * 0.32;
	float topo = max(crista - 0.4, 0.0) * 0.36;
	float n = texture(noise_tex, vec2(ang * 13.0, d.y * 3.4)).r;
	float cb = smoothstep(topo + 0.006, topo - 0.012, d.y - (n - 0.5) * 0.05) * step(-0.02, d.y);
	vec3 luz = mix(vec3(0.74, 0.74, 0.92), vec3(1.2, 0.93, 0.74), lado);
	vec3 som = mix(vec3(0.5, 0.54, 0.78), vec3(0.8, 0.6, 0.64), lado);
	c = mix(c, mix(som, luz, smoothstep(0.3, 0.75, n + (d.y - topo) * 5.0 + 0.25)), cb * 0.85);
	c += vec3(1.0, 0.62, 0.32) * (pow(s, 7.0) * 0.3 + pow(s, 60.0) * 0.55);
	if (!AT_CUBEMAP_PASS) c += vec3(1.0, 0.86, 0.62) * smoothstep(0.99925, 0.99965, s) * 14.0;
	c = mix(c, mix(fundo, hor, 0.6), smoothstep(-0.12, -0.5, d.y));
	COLOR = c;
}
