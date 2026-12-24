// Fogo na boca do canhão: leque de línguas em tons chapados que avança e se rasga em 0,2 s.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
#include "res://shaders/fx_comum.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz, ax = MODEL_MATRIX[1].xyz;
	vec3 sd = normalize(cross(ax, CAMERA_POSITION_WORLD - o) + vec3(0.0001));
	VERTEX = o + ax * (1.0 - UV.y) + sd * (UV.x - 0.5) * length(MODEL_MATRIX[0].xyz);
}
void fragment() {
	float u = 1.0 - UV.y, x = UV.x * 2.0 - 1.0;
	float grow = 1.0 - pow(1.0 - min(prog * 2.2, 1.0), 3.0);
	float ang = x / (u + 0.16);                                  // línguas saem em leque
	float t = texture(noise_tex, vec2(ang * 0.22 + seed, u * 0.12 - prog * 0.35)).g;
	float t2 = texture(noise_tex, vec2(ang * 0.5 + seed * 3.0, u * 0.3 - prog * 0.8)).g;
	float reach = grow * (0.5 + 0.62 * t) * (1.0 - 0.45 * abs(ang));
	float wid = 0.1 + 0.8 * pow(u, 0.75);
	float d = min(reach - u, (wid - abs(x)) * 0.55) - (t2 - 0.3) * 0.16;
	d -= smoothstep(0.35, 1.0, prog) * (0.12 + u * 0.35 + t * 0.35);      // rasga
	vec3 hotc = mix(tint.rgb, vec3(1.0, 0.85, 0.3), 0.7) * 1.3;
	vec3 c = tint.rgb * tint.rgb * vec3(0.45, 0.35, 0.4);
	c = mix(c, tint.rgb * 1.1, smoothstep(0.025, 0.04, d));
	c = mix(c, hotc, smoothstep(0.1, 0.12, d));
	c = mix(c, vec3(1.6, 1.5, 1.2), smoothstep(0.2, 0.23, d - prog * 0.2));
	ALBEDO = c;
	ALPHA = smoothstep(0.0, 0.015, d);
}
