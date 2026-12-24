// Ferro forjado que esquenta: metal claro no frio; em brasa, o miolo acende e as bordas e frestas ficam escuras, então a forma continua legível.
shader_type spatial;
uniform vec4 base : source_color = vec4(0.7, 0.66, 0.6, 1.0);
uniform float heat = 0.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	float n = texture(noise_tex, op.xy * 0.21 + op.z * 0.17).g;
	float ao = COLOR.g;
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float h = clamp(heat, 0.0, 1.5) * smoothstep(0.15, 0.85, face * 0.75 + (n - 0.5) * 0.9 + 0.15);
	vec3 c = base.rgb * mix(0.35, 1.0, clamp(ao, 0.0, 1.0)) * (0.8 + 0.4 * n);
	ALBEDO = mix(c, vec3(0.12, 0.035, 0.0), clamp(heat * 1.8, 0.0, 0.95));
	METALLIC = 0.35 * (1.0 - clamp(heat * 2.0, 0.0, 1.0));
	SPECULAR = 0.5 * (1.0 - clamp(heat, 0.0, 0.8));
	ROUGHNESS = 0.36;
	EMISSION = mix(vec3(0.8, 0.12, 0.0), vec3(1.0, 0.52, 0.06), smoothstep(0.2, 0.95, h)) * h * 1.3;
	float r = pow(1.0 - face, 3.0);
	EMISSION += vec3(0.75, 0.85, 1.0) * r * 0.22 * (1.0 - clamp(heat, 0.0, 1.0));
}
