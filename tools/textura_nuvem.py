"""Textura repetível de nuvem vista de cima (1024). R = luz direta com sombra projetada, G = fendas (oclusão), B = altura."""
import numpy as np, os
from PIL import Image
N = 1024; rng = np.random.default_rng(11)
k = np.fft.fftfreq(N); K2 = k[:, None] ** 2 + k[None, :] ** 2
blur = lambda a, s: np.real(np.fft.ifft2(np.fft.fft2(a) * np.exp(-2 * (np.pi * s) ** 2 * K2)))
def domes(base, n, r0, r1, lift, squash):
    """Cúpulas apoiadas na superfície que já existe: grandes embaixo, pequenas brotando por cima."""
    out = base.copy()
    for _ in range(n):
        cx, cy = rng.integers(0, N, 2); r = rng.uniform(r0, r1); R = int(r) + 1
        yy, xx = np.mgrid[-R:R + 1, -R:R + 1]; q = 1 - (xx ** 2 + yy ** 2) / (r * r); iy, ix = (cy + yy) % N, (cx + xx) % N
        z = base[cy, cx] + lift * r + np.sqrt(np.maximum(q, 0)) * r * squash
        out[iy, ix] = np.where(q > 0, np.maximum(out[iy, ix], z), out[iy, ix])
    return out
h = np.zeros((N, N)); h = domes(h, 60, 90, 190, -.1, .62); h = blur(h, 5); h = domes(h, 260, 34, 78, -.22, .62); h = blur(h, 2.5); h = domes(h, 900, 13, 30, -.3, .6); h = blur(h, 1.6)
gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
L = np.array([-.5, -.62, .62]); L /= np.linalg.norm(L)
diff = (-gx * L[0] - gy * L[1] + L[2]) / np.sqrt(gx ** 2 + gy ** 2 + 1)
occ = np.zeros_like(h)                       # sombra projetada: anda em direção à luz
for s in range(2, 90, 3):
    dx, dy = -L[0] / np.hypot(*L[:2]) * s, -L[1] / np.hypot(*L[:2]) * s; ray = h + s * L[2] / np.hypot(*L[:2])
    occ = np.maximum(occ, np.clip((np.roll(h, (int(round(dy)), int(round(dx))), (0, 1)) - ray) / (5 + s * .12), 0, 1))
lit = np.clip(diff * .5 + .5, 0, 1) * (1 - .55 * blur(occ, 2.5)); ao = sum(np.clip((blur(h, s) - h) / (s * .55), 0, 1) * w for s, w in ((6, .35), (18, .35), (48, .3)))
def nz(a, lo=1, hi=99): p, q = np.percentile(a, (lo, hi)); return np.clip((a - p) / (q - p), 0, 1)
d = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'textures', 'nuvem', 'nuvem.png')
Image.fromarray((np.stack([nz(lit), nz(ao, 2, 98.5), nz(h)], -1) * 255).astype(np.uint8)).save(d)
