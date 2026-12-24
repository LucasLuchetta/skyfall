// Cristal lapidado: cada face tem um tom, com miolo aceso.
shader_type spatial;
render_mode unshaded;
uniform vec4 color : source_color = vec4(1.0);
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float l = clamp(dot(n, normalize(vec3(-0.45, 0.8, 0.35))) * 0.6 + 0.4, 0.0, 1.0);
	vec3 c = mix(color.rgb * color.rgb * 0.5, color.rgb * 1.15, smoothstep(0.1, 0.55, l));
	ALPHA = 1.0;      // vai para a fila transparente, por cima da linha de mira
	ALBEDO = mix(c, vec3(1.45), smoothstep(0.8, 1.0, l) * 0.7);
}
