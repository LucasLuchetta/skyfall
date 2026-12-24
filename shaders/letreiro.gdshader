shader_type canvas_item;
// Letreiro do menu: revela com um fio de luz, brilho que corre pelo ouro e faíscas que piscam.
uniform float entra = 1.0;      // 0 escondido, 1 inteiro
uniform float tempo = 0.0;
const vec2 LADO = vec2(1085.0, 378.0);
const vec3 FAISCAS[6] = vec3[](vec3(92.0, 60.0, 0.0), vec3(392.0, 48.0, 1.9), vec3(600.0, 118.0, 3.1), vec3(716.0, 40.0, 4.6), vec3(862.0, 70.0, 2.5), vec3(985.0, 52.0, 5.7));

float estrela(vec2 p, float r) {
	vec2 a = abs(p) / r;
	float cruz = max(0.0, 1.0 - a.x) * max(0.0, 1.0 - a.y * 14.0) + max(0.0, 1.0 - a.y) * max(0.0, 1.0 - a.x * 14.0);
	return cruz + 0.8 * exp(-dot(a, a) * 26.0);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = UV * LADO;
	float ouro = smoothstep(0.32, 0.6, c.r - c.b) * smoothstep(0.5, 0.75, c.g);
	float eixo = p.x + p.y * 0.45;
	float d = eixo - mod(tempo, 5.5) * 1150.0 + 300.0;      // uma passada a cada 5,5 s
	c.rgb += vec3(1.0, 0.93, 0.7) * ouro * (0.75 * exp(-d * d / 1500.0) + 0.3 * exp(-(d + 85.0) * (d + 85.0) / 300.0));
	float f = 0.0;
	for (int i = 0; i < 6; i++) {
		float k = pow(max(0.0, sin(tempo * 1.15 + FAISCAS[i].z)), 14.0);
		f += estrela(p - FAISCAS[i].xy, 34.0) * k;
	}
	c.rgb += vec3(1.0, 0.97, 0.85) * f * c.a;
	float b = eixo - entra * 1420.0;
	c.rgb += vec3(1.0, 0.8, 0.4) * exp(-b * b / 900.0) * 1.4 * step(entra, 0.999);
	c.a *= 1.0 - smoothstep(-18.0, 6.0, b);
	COLOR = c;
}
