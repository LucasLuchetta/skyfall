"""Relevo do dragão (repetível): escamas.png e couro.png. R,G = normal, B = altura (0 = fresta), A = tom por escama."""
import numpy as np, os
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
from PIL import Image
N = 1024; O = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'textures', 'fx')
Y, X = np.mgrid[0:N, 0:N] / N
def save(name, h, tone, k):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k; n = np.sqrt(1 + gx ** 2 + gy ** 2)
    Image.fromarray((np.clip(np.stack([.5 - gx / n / 2, .5 - gy / n / 2, h, tone], -1), 0, 1) * 255).astype('uint8')).save(os.path.join(O, name))
rng = np.random.default_rng(4); C, R = 8, 12          # colunas (sentido do corpo) e fileiras; a ponta aponta para -X
H = np.zeros((N, N)); T = np.zeros((N, N)); Z = np.full((N, N), -1.)
grain = gaussian_filter(rng.normal(size=(N, N)), 2.5, mode='wrap'); grain /= grain.std()
for c in range(-1, C + 2):
    for r in range(-1, R + 1):
        g = np.random.default_rng(((c % C) * 97 + r % R) + 7); s = g.uniform(.92, 1.1)
        u = -(X * C - c - g.uniform(-.06, .06)) ; v = (Y * R - r - .5 * (c % 2) - .5 + g.uniform(-.05, .05))
        w = .56 * s * np.clip(1 - np.clip((u + .1) / 1.0, 0, 1) ** 2.0, 0, 1) ** .7; m = (np.abs(v) < w) & (u > -.75) & (u < .9)
        d = np.where(m, 1 - np.abs(v) / np.maximum(w, 1e-4), 0); z = (u + .75) / 1.65                         # a ponta fica por cima da escama de trás
        h = .30 + .5 * z * np.clip(d * 4, 0, 1) ** .5 + .13 * np.exp(-(v / .07) ** 2) * np.clip(z * 2, 0, 1); q = m & (z > Z)
        H[q] = h[q]; T[q] = g.uniform(.2, 1); Z[q] = z[q]
H = np.clip(gaussian_filter(H, 1.6, mode='wrap') + grain * .008, 0, 1); save('escamas.png', H, gaussian_filter(T, 1, mode='wrap'), 7)
def cells(n, seed):
    p = np.random.default_rng(seed).random((n, 2)); d, _ = cKDTree(p, boxsize=1).query(np.stack([X, Y], -1).reshape(-1, 2) % 1, k=2, workers=4); return ((d[:, 1] - d[:, 0]) * np.sqrt(n)).reshape(N, N)
a, b, c = (np.clip(cells(n, s) / w, 0, 1) for n, s, w in ((26, 1, .12), (170, 2, .3), (1500, 3, .5)))
L = np.clip(.95 - .45 * (1 - a) ** 1.5 * 0 - .2 * (1 - b) - .12 * (1 - c), 0, 1) + .22 * (1 - a) ** 2 - .15; save('couro.png', np.clip(gaussian_filter(L, 1.5, mode='wrap'), 0, 1), np.clip((1 - a) ** 2 + .45 * (1 - b) ** 2, 0, 1), 5)
