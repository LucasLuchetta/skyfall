// Peças comuns dos efeitos: cor por instância, progresso 0..1 e quadros presos a um eixo ou virados para a câmera.
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float prog = 0.0;
instance uniform float seed = 0.0;
vec2 cell(vec2 uv, float s) { float k = floor(fract(s) * 4.0); return (uv + vec2(mod(k, 2.0), floor(k * 0.5))) * 0.5; }
// intensidade -> cor: miolo quase branco, corpo na cor, borda mais escura
vec3 hot(vec3 c, float v) { return mix(c * mix(c, vec3(1.0), 0.35), mix(c * 1.25, vec3(1.8, 1.7, 1.45), smoothstep(0.62, 1.0, v)), smoothstep(0.05, 0.5, v)); }
