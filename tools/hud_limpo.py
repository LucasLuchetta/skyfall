"""Peças do HUD limpo (nogueira escura com fio de latão), geradas por contas de distância: borda sempre nítida.
Saída: assets/ui/h_<nome>.png, com 2 px de textura por px de tela. Depois: godot --headless --path . --import"""
import numpy as np, os
from PIL import Image, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'ui'); K = 2; M = 10      # M = margem da sombra, em px de tela
rng = np.random.default_rng(3)
WOOD = ((98, 60, 33), (46, 25, 14)); G_HI, G_MID, G_LO = (250, 232, 184), (200, 160, 88), (92, 66, 34)
T = 304      # lado do ladrilho de madeira, em px de tela; repete sem emenda
def noise(fx, fy, seed):
    n = T * K; u = np.fft.fftfreq(n)[None] * n; v = np.fft.fftfreq(n)[:, None] * n
    f = np.fft.ifft2(np.fft.fft2(np.random.default_rng(seed).normal(size=(n, n))) * np.exp(-(u / fx) ** 2 - (v / fy) ** 2)).real
    return f / f.std()
def make_wood():
    """Veio comprido na horizontal, quatro tábuas por ladrilho com emenda escura e filete claro."""
    n = T * K; y = np.arange(n)[:, None] / K; g = .055 * noise(5, 60, 1) + .05 * noise(14, 230, 2) + .05 * np.sin(noise(3, 7, 4) * 5 + 2 * np.pi * y / 19) * .7
    b = np.floor(y / 76).astype(int); g = g + np.array([0, -.07, .05, -.03])[b]; e = y % 76
    return 1 + g - .5 * np.exp(-(e / 1.1) ** 2) + .16 * np.exp(-((e - 2.6) / 1.0) ** 2)
WOODT = make_wood()
def grain(x, y): return WOODT[(np.floor((y - 28) * K).astype(int)) % (T * K), (np.floor((x - 28) * K).astype(int)) % (T * K)]
def grid(w, h): y, x = np.mgrid[0:int((h + 2 * M) * K), 0:int((w + 2 * M) * K)]; return (x + .5) / K - M, (y + .5) / K - M
def poly(pts, x, y):
    P = np.array(pts, float); d = np.full(x.shape, 1e9); s = np.ones(x.shape)
    for i in range(len(P)):
        a, b = P[i], P[i - 1]; e = b - a; wx, wy = x - a[0], y - a[1]; t = np.clip((wx * e[0] + wy * e[1]) / (e @ e), 0, 1); d = np.minimum(d, (wx - e[0] * t) ** 2 + (wy - e[1] * t) ** 2)
        c1, c2, c3 = y >= a[1], y < b[1], e[0] * wy > e[1] * wx; s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
    return s * np.sqrt(d)
def circ(cx, cy, r, x, y): return np.hypot(x - cx, y - cy) - r
def cham(w, h, c): c = c if isinstance(c, tuple) else (c,) * 4; a, b, e, f = c; return [p for p in dict.fromkeys([(a, 0), (w - b, 0), (w, b), (w, h - e), (w - e, h), (f, h), (0, h - f), (0, a)])]
def cov(d): return np.clip(.5 - d * K, 0, 1)
def mix3(a, b, t): return np.array(a)[None, None] * (1 - t[..., None]) + np.array(b)[None, None] * t[..., None]
class Art:
    def __init__(s, w, h): s.w, s.h = w, h; s.x, s.y = grid(w, h); s.c = np.zeros(s.x.shape + (3,)); s.a = np.zeros(s.x.shape)
    def put(s, col, a):
        col = np.broadcast_to(np.array(col, float), s.c.shape); na = a + s.a * (1 - a); s.c = np.where(na[..., None] > 1e-5, (col * a[..., None] + s.c * (s.a * (1 - a))[..., None]) / np.maximum(na, 1e-5)[..., None], col); s.a = na
    def shadow(s, d, r=7, k=.55): s.put((12, 5, 1), k * np.clip(1 - d / r, 0, 1) ** 2 * (d > -1))
    def gold(s, d, w=1.6, at=0, k=1.0, flat=False):
        """Fio de latão: claro em cima, escuro embaixo, com risco escuro dos dois lados."""
        t = np.clip(s.y / s.h, 0, 1)
        if flat: t = np.where(s.y < 28, .5 * np.clip(s.y / 28, 0, 1), np.where(s.y > s.h - 28, 1 - .5 * np.clip((s.h - s.y) / 28, 0, 1), .5))      # miolo ladrilhado: cor constante nas laterais
        band = lambda o, i: cov(d + o) * (1 - cov(d + i))
        s.put((20, 9, 4), band(at - 1, at + w + 1.2) * .95 * k); g = mix3(G_HI, G_MID, np.clip(t * 2, 0, 1)); g = np.where((t > .5)[..., None], mix3(G_MID, G_LO, np.clip(t * 2 - 1, 0, 1)), g)
        s.put(g * (1 + (0 if flat else .16) * np.sin(s.x * .045 + 1) [..., None]), band(at, at + w) * k)
    def fill(s, d, top=WOOD[0], bot=WOOD[1], a=1.0, wood=1.0):
        t = np.clip(s.y / s.h, 0, 1) ** .8; c = mix3(top, bot, t) + 7 * np.exp(-((s.x - s.w / 2) / (s.w * .4)) ** 2 - (s.y / (s.h * .5)) ** 2)[..., None] + 0; c = c * (1 + (grain(s.x, s.y + 14)[..., None] - 1) * wood); s.put(np.clip(c, 0, 255), cov(d) * a)
        s.put((0, 0, 0), cov(d) * .45 * np.clip(1 + d / 7, 0, 1) ** 2)
    def save(s, n): Image.fromarray(np.dstack([np.clip(s.c, 0, 255), s.a * 255]).round().astype('uint8'), 'RGBA').save(os.path.join(OUT, f'h_{n}.png'))
# painel central: corpo com degrau; origem no canto de cima à esquerda, 620 x 134
a = Art(620, 134); P = [(54, 12), (112, 12), (124, 0), (380, 0), (392, 12), (598, 12), (620, 34), (620, 150), (30, 150), (30, 36)]; d = poly(P, a.x, a.y); a.shadow(d); a.fill(d, a=.96); a.gold(d, 1.8); a.gold(d, .7, 5, .4)
for x in (396,): q = np.abs(a.x - x); v = np.clip(1 - np.abs(a.y - 76) / 52, 0, 1); a.put(G_MID, np.clip(1.1 - q * K / 1.4, 0, 1) * v * .8)
q = np.abs(a.x - 252) + np.abs(a.y) - 7; a.put((26, 13, 6), cov(q - 2)); a.put(G_MID, cov(q)); a.put((236, 92, 46), cov(q + 3)); a.save('painel')
# retrato
a = Art(108, 108); d = circ(54, 54, 53, a.x, a.y); a.shadow(d, 8, .7); a.put((28, 14, 7), cov(d)); e = circ(54, 54, 43, a.x, a.y); a.fill(e, (176, 126, 74), (58, 32, 18), wood=0); a.gold(d, 1.6); a.gold(circ(54, 54, 45, a.x, a.y), 1.6); a.save('retrato')
a = Art(30, 22); d = poly([(7, 0), (23, 0), (30, 11), (23, 22), (7, 22), (0, 11)], a.x, a.y); a.shadow(d, 4); a.fill(d); a.gold(d, 1.4); a.save('nivel')
# quadros: fundo do ícone (com cor) e aro separado, para o jogo clarear só o aro
def tile(n, s, top, bot, c=5): a = Art(s, s); d = poly(cham(s, s, c), a.x, a.y); a.shadow(d, 5, .6); a.fill(d, top, bot, wood=.35); r = np.hypot(a.x - s / 2, a.y - s * .42) / s; a.put(np.clip(np.array(top) * 1.9, 0, 255), cov(d) * np.clip(1 - r * 2.1, 0, 1) * .55); a.save(n)
tile('fundo', 62, (112, 72, 40), (36, 19, 11)); tile('fundo_r', 72, (140, 46, 28), (44, 12, 9), 7); tile('vazio', 42, (48, 28, 16), (24, 13, 8), 4); tile('item', 42, (92, 58, 33), (34, 18, 11), 4)
def frame(n, s, c, w): a = Art(s, s); d = poly(cham(s, s, c), a.x, a.y); a.put((0, 0, 0), cov(d) * .6 * np.clip(1 + (d + w) / 7, 0, 1) ** 2); a.gold(d, w); a.save(n)
frame('aro', 62, 5, 1.8); frame('aro_r', 72, 7, 2.2); frame('aro_item', 42, 4, 1.3)
a = Art(20, 17); d = poly(cham(20, 17, 3), a.x, a.y); a.fill(d, (58, 33, 18), (26, 13, 7)); a.gold(d, 1.0, 0, .85); a.save('tecla')
# trilho de barra, esticado em três pedaços no jogo
a = Art(40, 18); d = poly(cham(40, 18, 2), a.x, a.y); a.put((22, 11, 6), cov(d)); a.gold(d, 1.0, 0, .75); a.save('trilho')
# altitude
a = Art(36, 66); d = poly(cham(36, 66, 5), a.x, a.y); a.shadow(d, 5, .5); a.fill(d, (54, 31, 17), (26, 14, 8)); a.gold(d, 1.3); a.save('altura')
# placar
a = Art(380, 48); d = poly([(-20, -12), (400, -12), (374, 34), (252, 34), (240, 48), (140, 48), (128, 34), (6, 34)], a.x, a.y); d = np.maximum(d, -(a.x + 12) * .87 + 0 * a.y - 0) if False else d; a.shadow(d); a.fill(d, a=.95); a.gold(d, 1.7); a.gold(d, .6, 4.5, .4); a.save('placar')
a = Art(12, 12); d = np.abs(a.x - 6) + np.abs(a.y - 6) - 6; a.put((20, 9, 4), cov(d - 1.5)); a.put((255, 255, 255), cov(d)); a.put((255, 255, 255), cov(d + 3)); a.save('gema')
# mapa
a = Art(312, 244); d = poly(cham(312, 244, (12, 4, 12, 4)), a.x, a.y); a.shadow(d, 9, .6); a.fill(d, (74, 45, 25), (44, 25, 14), .98); a.gold(d, 1.8); a.gold(d, .6, 4.5, .4); a.save('mapa')
# vento
a = Art(58, 58); d = circ(29, 29, 28.5, a.x, a.y); a.shadow(d, 6); a.fill(d); a.gold(d, 1.6); an = np.degrees(np.arctan2(a.y - 29, a.x - 29)); r = np.hypot(a.x - 29, a.y - 29)
for k in range(8): q = np.abs((an - k * 45 + 180) % 360 - 180) * np.pi / 180 * r; a.put(G_MID, np.clip(1.2 - q * K / (1.6 if k % 2 == 0 else 1), 0, 1) * ((r > (20 if k % 2 == 0 else 22)) & (r < 25)) * .9)
a.save('vento')
a = Art(44, 24); d = poly([(42, 12), (20, 22), (25, 14.5), (3, 14.5), (3, 9.5), (25, 9.5), (20, 2)], a.x, a.y); a.put((20, 9, 4), cov(d - 1.6)); a.put(mix3((255, 240, 205), (226, 176, 96), np.clip(a.y / 24, 0, 1)), cov(d)); a.save('seta')
# ficha (cantos fixos, miolo ladrilhado) e aviso
a = Art(360, 360); d = poly(cham(360, 360, 7), a.x, a.y); a.shadow(d, 9, .7); a.put(np.array((62, 36, 20)) * grain(a.x, a.y)[..., None], cov(d) * .985); a.put((14, 6, 2), cov(d) * .5 * np.clip(1 + d / 16, 0, 1) ** 2); a.gold(d, 1.5, flat=True); a.gold(d, .6, 4.5, .4, flat=True); a.save('ficha')
a = Art(230, 34); d = poly([(12, 0), (218, 0), (230, 17), (218, 34), (12, 34), (0, 17)], a.x, a.y); a.shadow(d, 6, .5); a.fill(d, a=.94); a.gold(d, 1.4); a.save('aviso')
# cadeado
a = Art(30, 36); b = poly(cham(26, 19, 3), a.x - 2, a.y - 16); sh = np.maximum(np.abs(np.hypot(a.x - 15, np.minimum(a.y - 12, 0)) - 8) - 1.8, a.y - 18); a.put((20, 9, 4), cov(np.minimum(b, sh) - 1.5)); a.put(mix3((220, 228, 238), (130, 145, 165), np.clip(a.y / 18, 0, 1)), cov(sh)); a.put(mix3(G_HI, (150, 108, 52), np.clip((a.y - 16) / 19, 0, 1)), cov(b)); a.put((20, 14, 8), cov(np.minimum(circ(15, 23.5, 2.6, a.x, a.y), poly([(14, 24), (16, 24), (17, 31), (13, 31)], a.x, a.y)))); a.save('cadeado')
# botão grande e aba
def btn(n, w, h, c, top, bot): a = Art(w, h); d = poly([(c, 0), (w - c, 0), (w, h / 2), (w - c, h), (c, h), (0, h / 2)], a.x, a.y); a.shadow(d); a.fill(d, top, bot); a.gold(d, 1.8); a.gold(d, .6, 4.5, .4); a.save(n)
btn('botao', 290, 56, 20, (150, 72, 36), (72, 28, 14))
a = Art(108, 34); d = poly(cham(108, 34, 5), a.x, a.y); a.fill(d); a.gold(d, 1.3); a.save('aba')
print('ok')
