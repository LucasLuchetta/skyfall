// Elo de corrente assombrada: ferro escuro, borda verde acesa e um pulso de luz correndo de elo em elo.
shader_type spatial;
render_mode shadows_disabled;
varying flat float elo;
void vertex() { elo = float(INSTANCE_ID); }
void fragment() {
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float p = pow(0.5 + 0.5 * sin(elo * 0.35 - TIME * 14.0), 6.0);
	ALBEDO = vec3(0.07, 0.11, 0.1);
	METALLIC = 0.4;
	ROUGHNESS = 0.35;
	EMISSION = vec3(0.1, 1.0, 0.5) * (r * 0.9 + p * 1.1 + 0.06) + vec3(0.6, 1.0, 0.8) * p * r;
}
