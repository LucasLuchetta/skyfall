// Lascas e cacos: cada um gira em torno de um eixo próprio enquanto cai.
shader_type spatial;
render_mode cull_disabled, shadows_disabled, diffuse_lambert_wrap;
void vertex() {
	float s = INSTANCE_CUSTOM.z * 61.7;
	vec3 ax = normalize(vec3(sin(s), cos(s * 1.7), sin(s * 2.9)) + 0.001);
	float a = s + INSTANCE_CUSTOM.y * (9.0 + 14.0 * fract(s)), c = cos(a), d = sin(a);
	mat3 k = mat3(vec3(0.0, ax.z, -ax.y), vec3(-ax.z, 0.0, ax.x), vec3(ax.y, -ax.x, 0.0));
	mat3 r = mat3(1.0) + d * k + (1.0 - c) * k * k;
	VERTEX = r * VERTEX;
	NORMAL = r * NORMAL;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
