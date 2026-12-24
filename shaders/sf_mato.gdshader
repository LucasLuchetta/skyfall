// Capim e folhas soltas: balançam no vento e pegam a luz do chão, sem escurecer de costas.
shader_type spatial;
render_mode cull_disabled;
uniform float balanco = 0.12;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = smoothstep(0.2, 0.55, COLOR.g);
	VERTEX.xz += vec2(sin(TIME * 1.9 + w.x * 0.25 + w.z * 0.13), cos(TIME * 1.5 + w.z * 0.22)) * balanco * k;
	NORMAL = normalize(NORMAL * 0.35 + vec3(0.0, 1.0, 0.0));
}
void fragment() {
	ALBEDO = COLOR.rgb;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	BACKLIGHT = COLOR.rgb * 0.35;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
