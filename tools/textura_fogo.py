"""Fogo realista: simula duas bolas de fogo (fluido 2D com calor, fuligem e turbulência) e grava os quadros numa folha.
Saída: assets/textures/fx/fogo_real.png, 8 x 8 quadros de 256 px (linhas 0-3 = variação A, 4-7 = B, 32 quadros cada).
R = temperatura, G = densidade, B = luz na fumaça. Depois: godot --headless --path . --import"""
import numpy as np, os
from scipy.ndimage import map_coordinates, gaussian_filter, zoom
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
N = 320; FR = 32; SUB = 5; DT = .5
Y, X = np.mgrid[0:N, 0:N].astype(float); C = (N - 1) / 2; R = np.hypot(X - C, Y - C) / N
kx = np.fft.fftfreq(N)[None] * 2 * np.pi; ky = np.fft.fftfreq(N)[:, None] * 2 * np.pi; K2 = kx ** 2 + ky ** 2; K2[0, 0] = 1
def noise(rng, s): n = gaussian_filter(rng.normal(size=(N, N)), s, mode='wrap'); return n / n.std()
def fbm(rng, s): return sum(noise(rng, s / 2 ** i) * .55 ** i for i in range(5))
def adv(f, u, v): return map_coordinates(f, [Y - v * DT, X - u * DT], order=1, mode='nearest')
def curl(u, v): return np.gradient(v, axis=1) - np.gradient(u, axis=0)
def sim(seed):
    rng = np.random.default_rng(seed); th = np.arctan2(Y - C, X - C); n = fbm(rng, 26)
    body = np.clip((.18 + .04 * n - R) / .045, 0, 1); T = body * (1 + .25 * np.clip(fbm(rng, 12), -1.5, 1.5)); D = body * .5
    a, b = fbm(rng, 22), fbm(rng, 22); u = np.gradient(a, axis=0) * 34; v = -np.gradient(a, axis=1) * 34
    out = []
    for f in range(FR):
        for s in range(SUB):
            t = (f + s / SUB) / FR
            sp = np.hypot(u, v); lim = np.minimum(1, 5 / (sp + 1e-6)); u, v = u * lim, v * lim; w = np.clip(curl(u, v), -1.2, 1.2); aw = np.abs(w); gy, gx = np.gradient(gaussian_filter(aw, 1)); L = np.hypot(gx, gy) + 1e-5       # confinamento de vórtices: mantém os rolos
            u += DT * .22 * gy / L * w; v -= DT * .22 * gx / L * w
            if s == 0: q = noise(rng, 7); u += np.gradient(q, axis=0) * 2.6 * T; v -= np.gradient(q, axis=1) * 2.6 * T
            div = T * .07 * (1 - t) ** 1.5          # gás quente se expande
            U, V = np.fft.fft2(u), np.fft.fft2(v); d = 1j * kx * U + 1j * ky * V - np.fft.fft2(div)
            u = np.fft.ifft2(U + 1j * kx * d / K2).real; v = np.fft.ifft2(V + 1j * ky * d / K2).real
            u, v = adv(u, u, v) * .992, adv(v, u, v) * .992; T, D = adv(T, u, v), adv(D, u, v)
            burn = DT * (.011 + .035 * t) * (.35 + .9 * np.clip(1 - gaussian_filter(T, 5), 0, 1)); D += burn * T * .75; T = np.clip(T - burn * (.35 + T), 0, 2); D *= 1 - .012 * DT * (1 + 3 * t)
        edge = np.clip((.49 - R) / .07, 0, 1); d = np.clip(D * 1.25 + T * .5, 0, 1.2) * edge; g = gaussian_filter(d, 2.2)
        lit = np.clip(.55 - 3.2 * np.gradient(g, axis=0) * 6 + .15 * (g - gaussian_filter(d, 9)), 0, 1)
        fade = np.clip((1 - f / (FR - 1)) / .3, 0, 1) ** .8
        out.append(np.stack([np.clip(T * edge / 1.25, 0, 1), np.clip(d, 0, 1) * fade, lit], -1))
    return out
def main():
    with ProcessPoolExecutor(2) as ex: A = [f for fs in ex.map(sim, (5, 23)) for f in fs]
    S = np.zeros((2048, 2048, 3))
    for i, f in enumerate(A): S[i // 8 * 256:i // 8 * 256 + 256, i % 8 * 256:i % 8 * 256 + 256] = np.asarray(Image.fromarray((f * 255).astype('uint8')).resize((256, 256), 3)) / 255
    o = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'textures', 'fx', 'fogo_real.png'); Image.fromarray((S * 255).astype('uint8')).save(o); return S
def ramp(t):
    P = np.array([0, .12, .3, .5, .72, 1]); c = np.array([(0, 0, 0), (.25, .02, 0), (1, .16, .01), (1, .45, .05), (1, .8, .3), (1, .97, .8)]); return np.stack([np.interp(t, P, c[:, i]) for i in range(3)], -1)
if __name__ == '__main__':
    import sys; S = main()
    if len(sys.argv) > 1:
        T, D, L = S[..., :1], S[..., 1:2], S[..., 2:]; bg = np.array([.55, .6, .75]); a = D ** .8; im = bg * (1 - a) + a * L * .28 * np.array([1, .9, .85]) * (1 - np.clip(T * 2, 0, 1)) + ramp(T[..., 0]) * np.clip(T * 4, 0, 1); Image.fromarray((np.clip(im, 0, 1) * 255).astype('uint8')).resize((1024, 1024)).save(sys.argv[1])
