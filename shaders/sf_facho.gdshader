// Facho de luz de baú: some nas pontas e nas bordas, sempre de frente para a câmera em volta do eixo vertical.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 cor : source_color = vec4(1.0);
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 z = normalize(vec3(CAMERA_POSITION_WORLD.x - o.x, 0.001, CAMERA_POSITION_WORLD.z - o.z));
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
	float d = distance(CAMERA_POSITION_WORLD, o);
	vec3 p = o + x * VERTEX.x * length(MODEL_MATRIX[0].xyz) * max(1.0, d / 260.0) + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float x = 1.0 - abs(UV.x * 2.0 - 1.0);
	ALBEDO = cor.rgb * (pow(x, 2.5) * 0.7 + pow(x, 14.0)) * pow(UV.y, 1.4);
}
