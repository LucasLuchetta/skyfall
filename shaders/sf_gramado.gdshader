// Gramado das ilhas esculpidas. COLOR.r = calçamento, g = sombra ao pé das construções, b = franja que cai na beirada.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D relva : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D pedra : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
instance uniform vec3 tom = vec3(1.0);
instance uniform float neve = 0.0;
instance uniform vec4 chao = vec4(1.0, 1.0, 1.0, 0.0);      // cor do calçamento; a = 1: areia no lugar da pedra
varying vec3 wp;
varying vec2 man;      // manchas grandes: lidas por vértice, a malha é fina o bastante
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	man = vec2(textureLod(noise_tex, wp.xz * 0.009, 0.0).r, textureLod(noise_tex, wp.xz * 0.043 + 0.3, 0.0).r);
}
void fragment() {
	vec2 u = mix(wp.xz, wp.xz + wp.y * vec2(0.7, 0.5), COLOR.b);
	vec3 t = texture(relva, u * 0.11).rgb;
	float l = smoothstep(0.022, 0.075, dot(t, vec3(0.333)) * 0.4 + dot(texture(relva, u.yx * 0.31).rgb, vec3(0.333)) * 0.6);
	float a = man.x;
	float b = man.y;
	vec3 g = mix(vec3(0.07, 0.17, 0.05), vec3(0.4, 0.55, 0.16), clamp(l + (b - 0.5) * 1.1, 0.0, 1.0));
	g = mix(g, vec3(0.5, 0.5, 0.17), smoothstep(0.52, 0.72, a) * 0.5);
	g = mix(g, vec3(0.36, 0.27, 0.17) * (0.45 + l * 0.9), smoothstep(0.66, 0.8, b) * 0.55);
	g *= tom;
	g = mix(g, vec3(0.56, 0.63, 0.74) * (0.85 + l * 0.25), neve * smoothstep(0.44, 0.6, a * 0.5 + b * 0.5 + l * 0.1) * 0.9);
	vec3 p = texture(pedra, wp.xz * 0.13).rgb;
	float lp = dot(p, vec3(0.333));
	float rua = smoothstep(0.35, 0.6, COLOR.r + (lp * 1.6 - 0.35) * 0.7 + (b - 0.5) * 0.7);
	g = mix(g, mix(vec3(0.86, 0.78, 0.66) * (0.16 + lp * 1.35), vec3(0.78, 0.76, 0.72) * (0.85 + l * 0.2), chao.a) * chao.rgb, rua);
	g *= mix(1.0, 0.62, COLOR.b) * mix(vec3(0.42, 0.45, 0.5), vec3(1.0), COLOR.g);
	ALBEDO = g;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
