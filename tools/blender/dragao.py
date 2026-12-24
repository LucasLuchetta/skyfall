"""Dragão da Tempestade: corpo esculpido em pele contínua, cabeça e mandíbula em peças próprias, asa de couro e cauda.
As medidas casam com o esqueleto de scripts/desenho/dragon_rig.gd (coluna, ombro, boca). Saída: dragao.glb"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
reset(); random.seed(8); W = (1, 1, 1)
SC, SC2, BL, HN, TIP = (.115, .11, .13), (.19, .175, .215), (.27, .235, .25), (.17, .145, .15), (.8, .72, .6)
IV, GUM, G = (.93, .87, .74), (.36, .07, .08), 'brilho_roxo'
def var(c, k=.1): return mul(c, 1 + random.uniform(-k, k))
def cat(P, t):
    """Curva suave pelos pontos (cada um com qualquer número de componentes)."""
    f = min(max(t, 0), 1) * (len(P) - 1); i = min(int(f), len(P) - 2); f -= i; a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
    return [.5 * (2 * q + (r - p) * f + (2 * p - 5 * q + 4 * r - s) * f * f + (3 * q - p - 3 * r + s) * f ** 3) for p, q, r, s in zip(a, b, c, d)]
def limb(P, n=16):
    """Pontos (x, y, z, raio lateral, raio vertical) viram elipsoides enfileirados."""
    out = []
    for i in range(n + 1):
        x, y, z, w, h = cat(P, i / n); a, b = cat(P, i / n - .02), cat(P, i / n + .02); d = V([q - p for p, q in zip(a[:3], b[:3])]).normalized()
        s = d.cross(V((0, 1, 0))); s = s.normalized() if s.length > .2 else V((0, 0, 1)); u = s.cross(d).normalized(); L = max(w, h) * .8
        out.append(((x, y, z), (L, h, w), Matrix((d, u, s)).transposed()))
    return out
def pele(o, me, mat, colfn):
    """Como Obj.mesh, mas ignora faces repetidas que a redução de polígonos às vezes deixa."""
    seen, fs = set(), []
    for q in me.polygons:
        k = frozenset(q.vertices)
        if len(k) > 2 and k not in seen: seen.add(k); fs.append(list(q.vertices))
    o.raw([v.co.copy() for v in me.vertices], fs, mat, [colfn(v.co, v.normal) for v in me.vertices])
def ball(c, r, m=None): return (c, r if isinstance(r, tuple) else (r,) * 3, m)
def both(parts): return parts + [((c[0], c[1], -c[2]), r, (Matrix.Diagonal((1, 1, -1)) @ m @ Matrix.Diagonal((1, 1, -1))) if m else None) for c, r, m in parts]
def horn(o, base, d, L, r, bend=(0, 0, 0), c0=HN, c1=TIP, rings=0, seg=9, steps=8, mat='chifre', flat=1.0):
    """Chifre, espinho, dente ou garra: cone curvo e liso, com anéis de crescimento quando rings > 0."""
    base, d = V(base), V(d).normalized(); n = steps if not rings else rings * 3; T = [i / n for i in range(n + 1)]
    rad = [r * (1 - t) ** .75 * (1 + (.13 * (1 - t) * (1 if i % 3 == 1 else -.4) if rings else 0)) + .004 for i, t in enumerate(T)]
    o.tube([base + d * L * t + V(bend) * t * t for t in T], rad, mat, W, seg, True, [mul(mix(c0, c1, smooth(.15, 1, t)), 1 if not rings or i % 3 == 1 else .72) for i, t in enumerate(T)])
def blade(o, base, up, back, h, ln, th, c0=SC, c1=(.42, .36, .46)):
    """Lâmina dorsal: base larga no sentido do corpo, fina de lado, ponta curvada para trás."""
    base, u, b = V(base), V(up).normalized(), V(back).normalized(); s = u.cross(b).normalized(); vs, cs, fs = [], [], []; N = 6
    for i in range(N + 1):
        t = i / N; c = base + u * h * t + b * h * .55 * t * t; l = ln * (1 - t) ** .8 + .004; w = th * (1 - t) ** .6 + .003
        for p, k in ((-b * l * .55, 1.25), (s * w, .8), (b * l * .45, 1.1), (-s * w, .8)): vs.append(c + p); cs.append(mul(mix(c0, c1, t * t), k))
    for i in range(N):
        for j in range(4): fs.append([i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j])
    n0 = len(o.bm.faces); o.raw(vs, fs, 'chifre', cs); o.bm.faces.ensure_lookup_table(); bmesh.ops.recalc_face_normals(o.bm, faces=o.bm.faces[n0:])
def eyeslit(o, p, f, u, w, L, H):
    p, f, u, w = V(p), V(f).normalized(), V(u).normalized(), V(w).normalized()
    q = [p + f * L * .55 - u * H * .5, p + f * L * .05 + u * H * .2, p - f * L * .5 + u * H * .6, p - f * L * .15 - u * H * .4, p + w * H * .3]
    for s in (0, 1): o.raw(q, [([i, (i + 1) % 4, 4] if s else [(i + 1) % 4, i, 4]) for i in range(4)], G, W)

# ---------- corpo ----------
SP = [(-1.80, .10, .27, .27, .25), (-1.2, .22, .40, .37, .36), (-.6, .28, .42, .40, .40), (0, .32, .55, .50, .60), (.55, .42, .60, .50, .68), (.95, .72, .42, .40, .50), (1.22, 1.12, .29, .31, .33), (1.45, 1.52, .235, .26, .26), (1.78, 1.82, .23, .24, .23), (2.10, 1.88, .24, .22, .2)]
def spine(t):
    x, y, w, u, d = cat(SP, t); a, b = cat(SP, t - .01), cat(SP, t + .01); t2 = V((b[0] - a[0], b[1] - a[1], 0)).normalized(); return V((x, y, 0)), w, u, d, t2, V((-t2.y, t2.x, 0))
trunk = []
for i in range(49):
    c, w, u, d, t, n = spine(i / 48); m = Matrix((t, n, V((0, 0, 1)))).transposed(); trunk.append((tuple(c + n * (u - d) * .5), (max(w, .2) * .7, (u + d) * .5, w), m))
side = [ball((.36, .56, .40), (.40, .30, .24), rot(z=.5)), ball((.62, .16, .30), (.36, .34, .24), rot(z=.3)), ball((.98, .50, .20), (.30, .34, .17), rot(z=1.0)), ball((-.02, .62, .30), (.46, .18, .2))]      # ombro da asa, peitoral, base do pescoço, dorsal
side += [ball((.30 - k * .17, .22 - .015 * k, .50 - .025 * k), (.045, .36 - .02 * k, .07), rot(z=-.22)) for k in range(5)]                                                                                 # costelas
HIND = [(-1.02, .14, .34, .20, .36), (-.82, -.10, .58, .19, .30), (-.55, -.40, .80, .13, .17), (-.80, -.62, .83, .105, .135), (-1.12, -.88, .84, .065, .085), (-.96, -1.06, .85, .065, .08), (-.80, -1.20, .86, .09, .07)]
FORE = [(.52, .22, .42, .20, .30), (.36, -.10, .74, .16, .22), (.18, -.42, .96, .115, .135), (.46, -.62, .95, .10, .125), (.74, -.86, .92, .062, .07), (.86, -1.0, .92, .06, .065), (.98, -1.10, .92, .09, .06)]
side += limb(HIND, 26) + limb(FORE, 26) + [ball((-.86, .06, .50), (.36, .34, .17), rot(z=.6)), ball((.22, -.40, .97), .125), ball((-.57, -.38, .81), .145)]
TOES = []
for foot, k in ((V((-.80, -1.2, .86)), 1.0), (V((.98, -1.10, .92)), .95)):
    for a in (-.75, -.25, .25, .75): d = V((math.cos(a), -.10, math.sin(a))); e = foot + d * .34 * k; TOES.append((e, d, k)); side += limb([(*foot, .07, .06), (*(foot + d * .17 * k + V((0, .055, 0))), .055, .055), (*e, .05, .045)], 7)
    d = V((-1, -.12, .1)); e = foot + d * .17; TOES.append((e, d, .7)); side += limb([(*foot, .06, .05), (*e, .04, .04)], 4)
def near(p):
    best = min(((p - spine(i / 40)[0]).length, i) for i in range(41)); return spine(best[1] / 40)
def skin(p, n):
    c, w, u, d, t, nn = near(p); limbk = smooth(.05, -.35, p.y) if abs(p.z) > .3 else 0; s = n.dot(nn); belly = smooth(-.35, -.8, s) * (1 - limbk) * smooth(-.3, .5, p.x + .9)
    k = noise.noise(p * 2.3) * .5 + .5; return mul(mix(mix(SC2, SC, max(smooth(-.2, .8, s), limbk)), BL, belly * .8), .8 + .4 * k)
o = Obj('dragon_corpo'); pele(o, blob(trunk + both(side), .028, 5, 15000), 'escama', skin)
for k in range(24):      # lâminas dorsais: crescem no ombro, diminuem no pescoço
    t = .03 + k / 24 * .93; c, w, u, d, tg, n = spine(t); h = .16 + .34 * math.sin(k / 23 * math.pi) ** 1.3; blade(o, c + n * (u - .05), n, -tg, h, .13 + h * .22, .03)
    for q in (-1, 1): blade(o, c + n * u * .74 + V((0, 0, q * w * .62)), n * .8 + V((0, 0, q * .7)), -tg, h * .42, .1, .025)
for k in range(30):      # placas do ventre e da garganta, uma cobrindo a outra
    t = .17 + k * .0265; c, w, u, d, tg, n = spine(t); r0, r1 = [], []; M = 9
    for j in range(M):
        a = lerp(-1.02, 1.02, j / (M - 1)); e = V((0, 0, math.sin(a) * w * 1.0)) - n * math.cos(a) * d * 1.0; r0.append(c + e * .96 - tg * .06); r1.append(c + e * (1.055 - .05 * abs(a)) + tg * .085)
    lip = [c + (p - c) * .95 for p in r1]; cc = var(BL, .12); n0 = len(o.bm.faces)
    o.raw(r0 + r1 + lip, [[i * M + j, i * M + j + 1, (i + 1) * M + j + 1, (i + 1) * M + j] for i in (0, 1) for j in range(M - 1)], 'chifre', [mul(cc, .55)] * M + [mul(cc, 1.15)] * M + [mul(cc, .3)] * M)
    o.bm.faces.ensure_lookup_table()
    for f in o.bm.faces[n0:]:
        f.normal_update()
        if f.normal.dot(f.calc_center_median() - c) < 0: f.normal_flip()
for e, d, k in TOES:
    for q in (-1, 1): horn(o, (e.x, e.y + .015, e.z * q), (d.x, d.y + .25, d.z * q), .30 * k, .052 * k, (.02, -.17 * k, 0), (.1, .09, .1), (.55, .48, .42))
for q in (-1, 1):
    horn(o, (.12, -.42, .97 * q), (-1, .45, q * .2), .36, .07, (0, .1, 0)); horn(o, (-.46, -.36, .82 * q), (1, .5, q * .2), .24, .06, (0, .1, 0)); horn(o, (-1.14, -.86, .84 * q), (-1, .3, 0), .28, .05, (0, .1, 0))
    for k in range(4): horn(o, (.42 - k * .17, .74 - .03 * k, q * (.5 - .03 * k)), (-1, .45, q * .5), .26 - .03 * k, .055, (0, .05, 0))
o.finish(.8, .55, 16, 75)

# ---------- cabeça ----------
A = V((2.05, 1.86, 0)); T = lambda p: tuple(A + V(p)); mv = lambda parts: [(T(c), r, m) for c, r, m in parts]
h = [ball((-.02, .04, 0), (.30, .25, .28)), ball((.28, .03, 0), (.34, .20, .25)), *limb([(.45, .0, 0, .2, .15), (.75, -.05, 0, .165, .115), (1.02, -.08, 0, .155, .105), (1.28, -.11, 0, .125, .09)], 14), ball((1.30, -.13, 0), (.09, .09, .1)), *limb([(.35, .17, 0, .05, .05), (.8, .07, 0, .04, .04), (1.16, .0, 0, .04, .04)], 14)]
hs = [*limb([(.70, .06, .15, .05, .05), (.48, .16, .235, .07, .065), (.18, .23, .27, .08, .075), (-.1, .22, .26, .07, .07)], 16), *limb([(-.05, -.10, .25, .08, .11), (.25, -.12, .245, .065, .08), (.6, -.145, .185, .045, .045), (1.0, -.165, .15, .04, .04), (1.27, -.17, .09, .04, .04)], 20), ball((1.24, -.03, .085), (.085, .06, .055)), ball((.0, -.02, .24), (.2, .17, .1))]
def hcol(p, n): q = p - A; k = noise.noise(p * 4) * .5 + .5; return mul(mix(SC2, SC, smooth(-.3, .5, n.y)), (.8 + .4 * k) * (.35 if q.y < -.12 and n.y < -.5 else 1))
o = Obj('dragon_cabeca'); pele(o, blob(mv(h) + both(mv(hs)), .016, 4, 8000), 'escama', hcol)
pele(o, blob(mv([ball((x, -.165, 0), (.12, .045, lerp(.17, .09, x / 1.2))) for x in [i * .1 for i in range(13)]]), .02, 2, 700), 'boca', lambda p, n: var(GUM))
for q in (-1, 1):
    for i in range(12):
        x = 1.25 - i * .088; big = i in (1, 4); horn(o, T((x, -.17, q * lerp(.10, .205, smooth(0, 8, i)))), (.1, -1, q * .1), .27 if big else random.uniform(.10, .15), .034 if big else .024, (-.05 if big else -.02, 0, 0), (.62, .5, .36), IV, seg=7, steps=5)
    horn(o, T((-.02, .22, q * .20)), (-1, .30, q * .36), 1.5, .135, (.12, .62, -.14 * q), rings=9, seg=11); horn(o, T((-.08, .08, q * .27)), (-1, .06, q * .5), .95, .09, (0, .28, -.14 * q), rings=6, seg=9)
    for i in range(4): horn(o, T((-.02 + i * .05, -.06 - i * .055, q * .29)), (-.9, -.15 - i * .16, q * .55), .44 - i * .07, .048, (0, .06, 0))
    for i in range(4): horn(o, T((.12 + i * .15, .285 - i * .055, q * (.275 - i * .03))), (-1, .75, q * .35), .20 - i * .025, .042, (0, .03, 0))
    horn(o, T((1.17, .02, q * .05)), (-.5, 1, q * .25), .13, .035); eyeslit(o, T((.42, .075, q * .272)), (1, -.12, -q * .26), (0, 1, q * .1), (.25, .1, q), .23, .085)
    o.lathe([(0, -.03), (.034, 0), (0, .03)], 'boca', (.03, .01, .01), 8, T((1.285, -.045, q * .115)), rot(x=q * .9, z=-.5))
for k in range(5): blade(o, T((-.12 + k * .13, .275 - k * .012, 0)), (-.2, 1, 0), (-1, 0, 0), .20 - k * .03, .1, .025)
o.finish(.75, .35, 16, 75)

# ---------- mandíbula (modelada aberta; o esqueleto fecha) ----------
r = rot(z=-.55); J = lambda p: T(V((-.02, -.16, 0)) + r @ V(p)); jm = lambda parts: [(J(c), k, r @ (m or Matrix.Identity(3))) for c, k, m in parts]
j = [ball((.6, -.05, 0), (.5, .04, .11)), ball((1.08, -.02, 0), (.10, .07, .085)), *limb([(.7, -.09, 0, .04, .03), (1.1, -.09, 0, .04, .05)], 5)]
js = [*limb([(-.06, .06, .235, .055, .13), (.12, .0, .225, .055, .105), (.45, -.02, .175, .05, .075), (.85, -.01, .125, .045, .06), (1.10, .01, .06, .045, .05)], 22)]
o = Obj('dragon_mandibula'); pele(o, blob(jm(j) + both(jm(js)), .015, 3, 4000), 'escama', lambda p, n: mul(mix(SC2, SC, smooth(-.2, .6, n.y)), 1.0))
tongue = [(.05, .0, 0, .1, .04), (.35, .03, 0, .095, .035), (.65, .07, 0, .07, .028), (.88, .14, 0, .03, .016)]; pele(o, blob(jm(limb(tongue, 18) + [ball((.35, -.02, 0), (.42, .03, .15))]), .014, 3, 1200), 'boca', lambda p, n: var(GUM, .15))
for q in (-1, 1):
    for i in range(11): x = 1.10 - i * .085; horn(o, J((x, .04, q * lerp(.06, .185, smooth(0, 7, i)))), (.05, 1, q * .1), .25 if i == 1 else random.uniform(.09, .13), .034 if i == 1 else .022, (-.04, 0, 0), (.62, .5, .36), IV, seg=7, steps=5)
    for i in range(4): horn(o, J((.02 + i * .2, -.06, q * (.235 - i * .035))), (-.8, -.75, q * .45), .26 - i * .035, .04, (0, .05, 0))
horn(o, J((1.06, -.09, 0)), (-.4, -1, 0), .2, .04, (-.06, 0, 0)); o.finish(.7, .3, 14, 75)

# ---------- asa ----------
o = Obj('dragon_asa'); wr = V((.55, 1.05, 1.5)); el = V((-.25, .62, .75))
arm = limb([(0, -.02, -.08, .17, .22), (-.10, .24, .28, .14, .19), (-.25, .62, .75, .085, .095), (.02, .78, .98, .10, .13), (.32, .93, 1.26, .07, .085), (.55, 1.05, 1.5, .08, .085)], 40)
pele(o, blob(arm + [ball(tuple(el), .105), ball(tuple(wr), .105)], .022, 4, 2600), 'escama', lambda p, n: mul(mix(SC2, SC, smooth(-.4, .6, n.y)), 1))
horn(o, el, (-.8, .6, 0), .38, .07, (0, .1, 0)); horn(o, wr, (.75, .8, .1), .72, .085, (.12, -.3, .1), rings=5); horn(o, wr + V((-.05, .04, 0)), (.2, 1, -.2), .34, .05, (.12, -.05, 0))
tips = [V((.75, 1.15, 4.7)), V((-.55, .8, 4.5)), V((-1.6, .4, 3.75)), V((-2.35, .1, 2.6)), V((-2.4, -.1, 1.25))]; NF = 14; F = [i / NF for i in range(NF + 1)]
bones = [[wr.lerp(t, f) + V((-.16 * math.sin(f * math.pi), .36 * math.sin(f * math.pi) ** .9, 0)) for f in F] for t in tips] + [[V((0, 0, 0)).lerp(V((-1.9, -.05, .25)), f) for f in F]]
for b in bones[:5]:      # dedos com juntas
    rad = [.078 * (1 - .8 * f) + .010 + .022 * math.exp(-((f - .42) / .05) ** 2) + .014 * math.exp(-((f - .74) / .04) ** 2) for f in F]; o.tube(b, rad, 'chifre', SC2, 9, True, [mix(SC2, (.3, .22, .24), f) for f in F]); horn(o, b[-1], b[-1] - b[-2], .3, .028, (0, -.1, 0))
for A_, B_ in zip(bones, bones[1:]):   # couro entre os dedos: barriga funda, borda gasta
    rows, cols = [], []; N = 14; wear = [0] + [random.choice((0, .015, .03, .05, .0, .13)) for _ in range(N - 1)] + [0]; mid = (A_[0] + B_[0]) / 2
    for i in range(N + 1):
        t = i / N; s = math.sin(t * math.pi); row = []
        for a, b, f in zip(A_, B_, F):
            p = a.lerp(b, t).lerp(mid, s * .27 * f * f + wear[i] * smooth(.86, 1, f)); p.y -= s * .26 * f * (1 - .3 * f) + .02 * math.sin(f * 17 + i) * f * s; row.append(p)
            cols.append(mul(mix((.13, .085, .11), (.34, .10, .16), smooth(.1, 1, f) * (.5 + .5 * s)), 1 - .35 * smooth(.9, 1, f)))
        rows.append(row)
    n = NF + 1; o.raw([p for q in rows for p in q], [[i * n + k, i * n + k + 1, (i + 1) * n + k + 1, (i + 1) * n + k] for i in range(N) for k in range(NF)], 'couro', cols)
o.finish(.35, .5, 12, 80)

# ---------- cauda ----------
Q = [(-.42 * k, -.05 * k + .2 * math.sin(k * .7), .2 * math.sin(k * .8), *(r,) * 2) for k, r in enumerate((.275, .25, .225, .2, .175, .15, .125, .105, .085, .068, .05))]
Q0 = [(.18, 0, 0, .27, .27)] + Q; o = Obj('dragon_cauda'); K = 60; P = [cat(Q0, i / K) for i in range(K + 1)]
o.tube([p[:3] for p in P], [p[3] * (1 + .03 * (i % 2)) for i, p in enumerate(P)], 'escama', SC, 14, True, [mix(SC2, SC, .6 + .4 * noise.noise(V(p[:3]) * 3)) for p in P])
for k in range(20):
    p = cat(Q, k / 20); hh = .34 - k * .010; blade(o, V(p[:3]) + V((0, p[3] - .03, 0)), (0, 1, 0), (-1, 0, 0), hh, .12, .025)
    if k % 2: [blade(o, V(p[:3]) + V((0, p[3] * .5, q * p[3] * .8)), (0, .4, q), (-1, 0, 0), hh * .5, .09, .02) for q in (-1, 1)]
e = V(Q[-1][:3])
for a in (-1, -.5, .5, 1): horn(o, e + V((.2 * abs(a), 0, 0)), (-1, .1, a), .95 - abs(a) * .25, .065, (-.25, 0, -a * .35), rings=5)
blade(o, e + V((.05, 0, 0)), (-1, .25, 0), (-.2, -1, 0), .8, .2, .035); o.finish(.5, .4, 12, 75)
export('dragao.glb')
