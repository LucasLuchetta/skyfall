"""Relevo do mar de nuvens: gomos sobre gomos, emendável. R,G = inclinação x,z; B = altura; A = claridade (vale escuro).
python tools/nuvem_mar.py -> assets/textures/nuvem/mar.png"""
import numpy as np
from PIL import Image
N = 1024; M = 1400.0; px = M / N      # um ladrilho = 1400 m
r = np.random.default_rng(4); H = np.zeros((N, N), np.float32)
def borra(a, s):
    f = np.fft.fftfreq(N)[:, None] ** 2 + np.fft.fftfreq(N)[None, :] ** 2
    return np.fft.ifft2(np.fft.fft2(a) * np.exp(-2 * np.pi ** 2 * s ** 2 * f)).real.astype(np.float32)
def gomos(n, r0, r1, afunda, onde=None):
    global H
    base = H.copy()
    for _ in range(n):
        while True:
            x, z = r.integers(0, N, 2)
            if onde is None or r.random() < onde[z, x]: break
        R = r.uniform(r0, r1); k = int(R / px) + 1; g = np.arange(-k, k + 1) * px
        d2 = g[:, None] ** 2 + g[None, :] ** 2; y = np.where(d2 < R * R, np.sqrt(np.maximum(R * R - d2, 0)) * .82 - R * afunda, -1e9) + base[z, x]
        iz, ix = np.ix_((z + np.arange(-k, k + 1)) % N, (x + np.arange(-k, k + 1)) % N); H[iz, ix] = np.maximum(H[iz, ix], y)
gomos(46, 90, 210, .35); H = borra(H, 7)
m = (H - H.min()) / np.ptp(H); gomos(420, 34, 78, .5, .12 + m); H = borra(H, 2.2)
gomos(2600, 13, 30, .55, .15 + m); H = borra(H, 1.1)
gomos(9000, 5, 11, .6, .1 + m); H = borra(H, .8)
gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) / (2 * px); gz = (np.roll(H, -1, 0) - np.roll(H, 1, 0)) / (2 * px)
ao = sum(np.clip((H - borra(H, s)) / a, -1, 1) for s, a in ((5, 9), (16, 26), (50, 70))) / 3
h = (H - H.min()) / np.ptp(H); print('altura', np.ptp(H))
o = np.stack([np.clip(gx * .4 + .5, 0, 1), np.clip(gz * .4 + .5, 0, 1), h, np.clip(ao * .8 + .5, 0, 1)], -1)
Image.fromarray((o * 255 + .5).astype(np.uint8), 'RGBA').save('assets/textures/nuvem/mar.png')
