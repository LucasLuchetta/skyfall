"""Sons do Skyfall, sintetizados (nada de terceiros). python tools/sons.py -> assets/sons/*.wav"""
import numpy as np, wave, os
F = 32000; r = np.random.default_rng(7); os.makedirs('assets/sons', exist_ok=True)
t_ = lambda s: np.arange(int(F * s)) / F
rui = lambda s: r.standard_normal(int(F * s))
def filtro(x, lo, hi):
    f = np.fft.rfftfreq(len(x), 1 / F); w = 1 / (1 + (f / max(hi, 1)) ** 4) * (1 - 1 / (1 + (f / max(lo, 1)) ** 4) if lo else 1)
    return np.fft.irfft(np.fft.rfft(x) * w, len(x))
def env(s, a, d): t = t_(s); return np.minimum(t / a, 1) * np.exp(-t / d)
def tom(s, f0, f1, d): t = t_(s); return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t / d)) / F)
def eco(x, sobra=.6, g=.28):
    y = np.concatenate([x, np.zeros(int(F * sobra))]); z = y.copy()
    for d, k in ((.061, 1), (.097, .8), (.149, .65), (.233, .5), (.351, .35)): n = int(F * d); z[n:] += filtro(y, 60, 1800)[:-n] * g * k
    return z
def grava(nome, x, pico=.9, loop=False):
    x = np.tanh(x / np.abs(x).max() * 1.5); x = x / np.abs(x).max() * pico
    if not loop: k = min(len(x), int(F * .04)); x[-k:] *= np.linspace(1, 0, k)
    w = wave.open(f'assets/sons/{nome}.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(F); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
def laco(x, s=1.0):      # cruza o fim com o começo
    n = int(F * s); y = x[:-n].copy(); k = np.sqrt(np.linspace(0, 1, n)); y[:n] = y[:n] * k + x[-n:] * k[::-1]; return y
for i in range(3):
    s = 1.0; k = 1 + i * .09
    x = tom(s, 210 / k, 42 / k, .05) * env(s, .001, .2) * 1.5 + filtro(rui(s), 60, 1500 / k) * env(s, .001, .13) * 3 + filtro(rui(s), 1800, 9000) * env(s, .0005, .018) * 1.6
    grava(f'canhao{i}', eco(x, .7, .34))
for i in range(3):      # bala na madeira: pancada, estalo e lascas
    s = .7; x = tom(s, 170 - i * 18, 60, .03) * env(s, .001, .09) * 1.4 + filtro(rui(s), 250, 2600) * env(s, .001, .06) * 2
    for _ in range(9): p = int(F * r.uniform(.01, .32)); n = int(F * .03); x[p:p + n] += filtro(r.standard_normal(n), 900, 5200) * np.exp(-np.arange(n) / F / .006) * r.uniform(.3, 1.1)
    grava(f'impacto{i}', eco(x, .2, .15), .8)
s = 3.2; x = tom(s, 120, 28, .12) * env(s, .002, .7) * 2 + filtro(rui(s), 25, 700) * env(s, .003, .8) * 5 + filtro(rui(s), 700, 6000) * env(s, .001, .1) * 1.6
for _ in range(26): p = int(F * r.uniform(.1, 1.7)); n = int(F * .05); x[p:p + n] += filtro(r.standard_normal(n), 500, 4000) * np.exp(-np.arange(n) / F / .012) * r.uniform(.2, .9)
grava('explosao', eco(x, .8, .3))
for i in range(2):
    s = 5.0; m = np.clip(filtro(rui(s), 0, 5) * 6 + .6, 0, 2); grava(f'trovao{i}', filtro(rui(s), 22, 240 + i * 120) * m * env(s, .05 + i * .3, 1.5) * 5 + filtro(rui(s), 400, 3000) * env(s, .002, .12) * (1 - i))
_g = r; r = np.random.default_rng(21)      # vento próprio: não muda os outros sons
def rosa(s, lo, hi): x = np.fft.rfft(rui(s)); f = np.fft.rfftfreq(int(F * s), 1 / F); return filtro(np.fft.irfft(x / np.maximum(f, 40) ** .8, int(F * s)), lo, hi)      # grave e macio, sem chiado
def lento(s, hz): m = filtro(rui(s), 0, hz); m -= m.min(); return m / m.max()
a = rosa(16, 90, 260); b = rosa(16, 240, 620); a /= np.abs(a).max(); b /= np.abs(b).max()
grava('vento', laco(a * (.55 + .45 * lento(16, .25)) + b * .8 * lento(16, .18) ** 2, 3), .6, True); r = _g; [rui(9) for _ in range(3)]
m = filtro(rui(9), 0, .8); m = .6 + .4 * m / np.abs(m).max(); grava('tempestade', laco(filtro(rui(9), 25, 260) * m + filtro(rui(9), 300, 900) * .1, 1.5), .8, True)
def sino(fs, s, d): t = t_(s); return sum(np.sin(2 * np.pi * f * t) * np.exp(-t / (d / (1 + i * .5))) / (1 + i * .6) for i, f in enumerate(fs)) * np.minimum(t / .002, 1)
x = np.zeros(int(F * 1.3))
for i, f in enumerate((784, 988, 1175, 1568)): n = int(F * .08 * i); y = sino((f, f * 2.01, f * 3.02), .9, .3); x[n:n + len(y)] += y[:len(x) - n]
x[:int(F * .3)] += filtro(rui(.3), 300, 1800) * env(.3, .01, .06); grava('bau', eco(x, .3, .2), .6)
grava('melhoria', eco(np.concatenate([sino((523, 1046, 1570), .13, .3), sino((784, 1568, 2352), .8, .3)]), .3, .2), .55)
s = 1.4; x = tom(s, 130, 52, .05) * env(s, .002, .4) * 2 + filtro(rui(s), 80, 700) * env(s, .001, .07) * 2; grava('tambor', eco(x, .8, .4))
s = 2.6; t = t_(s); w = np.minimum((t / 1.9) ** 2, 1) * np.where(t > 1.9, np.exp(-(t - 1.9) / .15), 1); x = rui(s); grava('queda', (filtro(x, 200, 900) * (1 - t / s) + filtro(x, 700, 3500) * t / s) * w, .85)
s = 1.6; t = t_(s); x = sum(np.sign(np.sin(2 * np.pi * f * t + .3 * np.sin(2 * np.pi * 5 * t))) * .3 + np.sin(2 * np.pi * f * t) for f in (174.6, 220, 261.6)) * np.minimum(t / .06, 1) * np.where(t > 1.1, np.exp(-(t - 1.1) / .15), 1); grava('trombeta', eco(filtro(x, 100, 1900), .9, .35), .75)
s = .09; grava('acerto', sino((1900, 2850), s, .02), .5)
s = .8; x = filtro(rui(s), 500, 4500) * env(s, .03, .25); grava('foguete', x, .7)
