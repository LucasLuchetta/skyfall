// Penhasco das ilhas esculpidas: rocha projetada pelos três lados, camadas de cor, musgo nos degraus. COLOR = oclusão.
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
instance uniform vec3 tom = vec3(1.0);
instance uniform float neve = 0.0;
varying vec3 wp;
varying vec3 wn;
varying float ly;
varying float nz;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	ly = VERTEX.y;
	nz = textureLod(noise_tex, wp.xz * 0.011 + wp.y * 0.004, 0.0).r;
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	float s = 0.085;
	vec3 r = texture(tex, wp.zy * s).rgb * w.x + texture(tex, wp.xz * s).rgb * w.y + texture(tex, wp.xy * s).rgb * w.z;
	float l = dot(r, vec3(0.333));
	float h = clamp(-ly / 52.0, 0.0, 1.0);
	float faixa = texture(noise_tex, vec2(wp.y * 0.021 + nz * 0.12, 0.37)).r;
	vec3 c = mix(vec3(0.74, 0.56, 0.41), vec3(0.5, 0.41, 0.4), smoothstep(0.0, 0.5, h));
	c = mix(c, vec3(0.45, 0.38, 0.38), smoothstep(0.35, 1.0, h));
	c *= mix(0.72, 1.22, smoothstep(0.3, 0.7, faixa));
	c *= mix(0.42, 1.3, smoothstep(0.07, 0.25, l));
	float musgo = smoothstep(0.35, 0.75, n.y + (nz - 0.5) * 0.9) * smoothstep(-34.0, -4.0, ly) * smoothstep(26.0, 8.0, ly);
	vec3 g = mix(vec3(0.1, 0.2, 0.06), vec3(0.3, 0.42, 0.13), smoothstep(0.07, 0.25, l));
	c = mix(c, g, musgo * 0.9);
	c *= tom;
	c = mix(c, vec3(0.58, 0.65, 0.76) * mix(0.78, 1.1, smoothstep(0.07, 0.25, l)), neve * smoothstep(0.3, 0.46, n.y + (nz - 0.5) * 0.5 + (l - 0.15) + clamp((ly - 45.0) * 0.006, -0.2, 0.25)) * smoothstep(9.0, 26.0, ly + nz * 10.0));
	float ao = COLOR.r;
	ALBEDO = c * mix(vec3(0.5, 0.42, 0.42), vec3(1.0), ao);
	AO = ao;
	AO_LIGHT_AFFECT = 0.25;
	// relevo: só nas duas projeções de lado
	vec2 t = (texture(nor, wp.zy * s).xy * 2.0 - 1.0) * w.x + (texture(nor, wp.xy * s).xy * 2.0 - 1.0) * w.z;
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.001), n));
	NORMAL = normalize((VIEW_MATRIX * vec4(n + (lado * t.x + vec3(0.0, 1.0, 0.0) * t.y) * 0.9, 0.0)).xyz);
	ROUGHNESS = 0.93;
	SPECULAR = 0.25;
}
