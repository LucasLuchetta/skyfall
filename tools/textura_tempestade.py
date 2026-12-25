"""Muralha da tempestade: simula um volume de nuvem e grava a luz que chega em cada ponto. python tools/textura_tempestade.py
R = sol de cima e de lado, G = céu (fendas escuras), B = luz vinda de dentro (relâmpago), A = o quanto tapa.
Emenda na horizontal; na vertical vai do pé (embaixo) ao céu limpo (em cima)."""
import numpy as np, sys
from scipy.ndimage import map_coordinates, gaussian_filter
from scipy.spatial import cKDTree
from PIL import Image
NX, NY, NZ = 1024, 512, 56
LX, LY, LZ = 1280., 800., 300.      # metros; y vai de -90 a 710
r = np.random.default_rng(5); f4 = np.float32
def worley(n=8, q=96):
    g = np.stack(np.meshgrid(*[np.arange(n)] * 3, indexing='ij'), -1).reshape(-1, 3)
    d, _ = cKDTree((g + r.random(g.shape)) / n % 1, boxsize=1).query(np.stack(np.meshgrid(*[np.arange(q) / q] * 3, indexing='ij'), -1).reshape(-1, 3), workers=4)
    return np.clip(1 - d.reshape(q, q, q) * n * 1.05, 0, 1).astype(f4)
def suave(q=96, b=2.2):
    k = np.fft.fftfreq(q) * q; k = np.sqrt(k[:, None, None] ** 2 + k[None, :, None] ** 2 + k[None, None, :] ** 2); k[0, 0, 0] = 1e9
    x = np.real(np.fft.ifftn(np.fft.fftn(r.standard_normal((q,) * 3)) / k ** b * (k < 30))); return (x / x.std()).astype(f4)
W, P = worley(), suave()
def pega(v, x, y, z, per): q = v.shape[0]; return map_coordinates(v, [x / per * q, y / per * q, z / per * q], order=1, mode='grid-wrap', output=f4)
x, y, z = np.meshgrid(np.arange(NX, dtype=f4) * LX / NX, np.arange(NY, dtype=f4) * LY / NY - 90, np.arange(NZ, dtype=f4) * LZ / NZ, indexing='ij')
a = pega(P, x, y, z, 1280.); b = pega(P, x, y * 2.2, z + 300, 640.)
# o vento estica o meio em pratos quase deitados; a copa ferve em couve-flor; o pé rola para a frente
copa = np.clip((y - 250) / 230, 0, 1); copa = copa * copa * (3 - 2 * copa)
est = 1 + (1 - copa) * 1.0
wx, wy, wz = x + 26 * b, (y + 24 * a + .16 * LY / 2 * np.sin(x / LX * 2 * np.pi)) * est, z + 20 * a
inch = 78 * pega(W, wx, wy, wz, 1280.) + 46 * pega(W, wx, wy, wz + 70, 640.) + 25 * pega(W, wx, wy * 1.1, wz, 320.) + 12 * pega(W, wx, wy, wz, 160.) + 6 * pega(W, x, y, z, 80.)
del wx, wy, wz, est
frente = 150 + 60 * np.clip(y / 640, 0, 1) ** 1.6 - 75 * np.exp(-((y - 15) / 60) ** 2) - 34 * np.exp(-((y - 215 - 30 * a) / 38) ** 2) + 18 * np.sin(y / 30 + 1.5 * a) * (1 - copa)
topo = 520 + 62 * a - (z - 170) * .1
d = np.clip((z - frente + inch) / 15, 0, 1) * np.clip((topo - y + inch * .9) / 22, 0, 1)
del frente, topo, inch
d *= np.clip(.8 + .3 * b, .25, 1.3); d = d.astype(f4)
dz = LZ / NZ; T = np.exp(-(np.cumsum(d, 2) - d) * dz * .055)      # o que ainda se vê, da frente para o fundo
peso = T * (1 - np.exp(-d * dz * .055)); A = peso.sum(2)
def luz(passo_x, passo_z, k):      # caminho até a luz: soma a densidade de cima para baixo, com o raio inclinado
    s = np.zeros((NX, NZ), f4); o = np.empty_like(d)
    for j in range(NY - 1, -1, -1):
        s = np.roll(s, passo_x, 0)      # o raio entra pela frente e pelo lado
        if passo_z: s = s * .5 + np.concatenate([s[:, :1] * 0, s[:, :-1]], 1) * .5
        o[:, j] = np.exp(-s * k); s = s * .996 + d[:, j]
    return o
A_ = np.maximum(A, .02)
sol = (peso * (luz(1, -1, .045) * .8 + luz(1, -1, .008) * .2)).sum(2) / A_
ceu = (peso * (luz(0, 0, .012) * .5 + np.exp(-gaussian_filter(d, (9, 9, 2), mode=('wrap', 'nearest', 'nearest')) * 1.9) * .75)).sum(2) / A_
tras = np.exp(-(np.cumsum(d[:, :, ::-1], 2)[:, :, ::-1]) * dz * .006); dentro = (peso * tras).sum(2) / A_
def n(v, lo, hi): p, q = np.percentile(v[A > .9], (lo, hi)); return np.clip((v - p) / (q - p), 0, 1)
o = np.stack([n(sol, 1, 99.5), n(ceu, 1, 99), n(dentro, 2, 99), np.clip(A * 1.02, 0, 1)], -1)
o = (o.transpose(1, 0, 2)[::-1] * 255 + .5).astype('uint8'); Image.fromarray(o, 'RGBA').save(sys.argv[1] if len(sys.argv) > 1 else 'assets/textures/nuvem/tempestade.png')
