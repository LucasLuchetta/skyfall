"""Texturas dos efeitos (atlas 2x2). fumaca: R luz, G densidade (para corroer), B calor, A silhueta. clarao/jato/glifos: só intensidade."""
import numpy as np, os
from PIL import Image
from scipy.ndimage import gaussian_filter as G
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'textures', 'fx'); C = 256; rng = np.random.default_rng(4)
yy, xx = np.mgrid[0:C, 0:C]; X = (xx + .5) / C * 2 - 1; Y = (yy + .5) / C * 2 - 1; R = np.hypot(X, Y); A = np.arctan2(Y, X)
def fbm(s0=48, o=4, n=C):
    a = sum(G(rng.normal(0, 1, (n, n)), s0 / 2 ** i, mode='wrap') * (s0 / 2 ** i) * .55 ** i for i in range(o)); lo, hi = np.percentile(a, (1, 99)); return np.clip((a - lo) / (hi - lo), 0, 1)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def atlas(f): c = [f(i) for i in range(4)]; return np.vstack([np.hstack(c[:2]), np.hstack(c[2:])])
def save(a, n): Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(os.path.join(D, n))
def puff(_):
    h = np.full((C, C), -1.0)
    def ball(cx, cy, r, z):
        q = r * r - (X - cx) ** 2 - (Y - cy) ** 2; np.maximum(h, np.where(q > 0, z + np.sqrt(np.maximum(q, 0)), -1), out=h)
    for _ in range(9): a = rng.uniform(0, 6.28); d = rng.uniform(0, .36); ball(np.cos(a) * d, np.sin(a) * d, rng.uniform(.28, .42), 0)
    for _ in range(46):
        a = rng.uniform(0, 6.28); d = rng.uniform(.1, .62); cx, cy = np.cos(a) * d, np.sin(a) * d; z = h[int((cy + 1) * C / 2), int((cx + 1) * C / 2)]
        if z > -1: ball(cx, cy, rng.uniform(.09, .19), z - .05)
    al = G((h > -1).astype(float), 2.2); hh = G(np.maximum(h, 0), 1.6); gy, gx = np.gradient(hh * C / 2)
    lit = np.clip((-gx * -.45 - gy * -.72 + .55) / np.sqrt(gx ** 2 + gy ** 2 + 1), 0, 1); ao = np.clip((G(hh, 9) - hh) * 5, 0, 1); lit = np.clip(lit * 1.05 - ao * .5 + .08, 0, 1)
    n = fbm(26); den = np.clip(hh / hh.max() * .62 + n * .38, 0, 1); heat = np.clip((1 - R) * .55 + fbm(20) * .6, 0, 1)
    return np.stack([lit, den, heat, ss(.15, .75, al) * ss(1, .9, R)], -1)
save(atlas(puff), 'fumaca.png')
def star(_):
    n = rng.integers(9, 14); v = np.exp(-(R / .16) ** 2) * 1.3 + np.exp(-(R / .4) ** 2) * .3
    for k in range(n):
        a = k / n * 6.283 + rng.uniform(-.22, .22); L = rng.uniform(.45, .97); w = rng.uniform(.035, .085); u = X * np.cos(a) + Y * np.sin(a); t = np.abs(-X * np.sin(a) + Y * np.cos(a))
        k2 = np.clip(1 - u / L, 0, 1); v = np.maximum(v, np.where(u > 0, ss(1, .35, t / (w * k2 + 1e-4)) * k2 ** .6, 0))
    return v * ss(1, .85, R)
save(atlas(star), 'clarao.png')
def jet(_):      # língua de fogo: sai da base (embaixo) e aponta para cima
    u = (1 - (Y + 1) / 2); n = fbm(22); n2 = fbm(9); prof = .1 + .66 * np.sin(np.clip(u * 1.1, 0, 1) ** .85 * np.pi) ** .8 * (1 - u * .35)
    e = np.abs(X + (n - .5) * .55 * u) / np.maximum(prof * (.62 + .7 * n2), .02); return ss(1.05, .25, e) * ss(1, .62, u + (n - .5) * .5) * ss(0, .03, u)
save(atlas(jet), 'jato.png')
def glyph(i):
    if i == 0: return np.maximum(ss(.24, .19, np.abs(X)) * ss(.72, .67, np.abs(Y)), ss(.24, .19, np.abs(Y)) * ss(.72, .67, np.abs(X)))
    if i == 1: return np.clip(np.exp(-(R / .12) ** 2) + ss(1, .2, (np.sqrt(np.abs(X)) + np.sqrt(np.abs(Y))) / .92), 0, 1)
    if i == 2: return ss(.75, .68, np.abs(X) * 1.7 + np.abs(Y)) * (.55 + .45 * ss(.3, .5, np.abs(X) * 1.7 + np.abs(Y)))
    return np.exp(-(R / .34) ** 2) * ss(1, .8, R)
save(atlas(glyph), 'glifos.png')
n = np.stack([fbm(30), fbm(14), fbm(60)], -1); save(n, 'ruido.png')
