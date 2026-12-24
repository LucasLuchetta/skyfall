"""Zepelim de carga e balão iluminador. Proa do zepelim em +X, ~24 de comprimento, centro do envelope em y = 3.
Saída: assets/models/zepelim.glb (nós: zepelim, helice, balao)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from estaleiro import *
reset(); random.seed(8)
CREME, RUBI, OCRE = (.96, .88, .7), (.72, .16, .13), (.9, .62, .24)
L, R, CY = 11.5, 3.9, 3.2
def rad(t): return R * (math.sin(math.pi * min(1, max(0, t)) ** .82)) ** .62 if 0 < t < 1 else 0
def pt(t, a, k=0.0):
    r = rad(t) + k; return V((lerp(-L, L, t), CY + math.cos(a) * r, math.sin(a) * r))
# ---------- envelope: 16 gomos estufados, faixas de cor, costuras e aros ----------
o = Obj('zepelim'); G, N, M = 16, 34, 96
def skin(i, j):
    t = i / N; a = TAU * j / M; g = abs(math.sin(a * G / 2)); return pt(t, a, .2 * g * rad(t) / R - .05)
def cor(i, j):
    t = i / N; g = int(j / M * G) % 2; base = CREME if g else (.9, .78, .56)
    if .43 < t < .57: base = RUBI
    if t < .1 or t > .9: base = OCRE
    return mul(base, .72 + .28 * (.5 + .5 * math.cos(TAU * j / M)))
vs = [skin(i, j) for i in range(1, N) for j in range(M)] + [pt(0, 0), pt(1, 0)]; vs[-2] = V((-L, CY, 0)); vs[-1] = V((L, CY, 0))
cs = [cor(i, j) for i in range(1, N) for j in range(M)] + [OCRE, OCRE]; fs = []
for i in range(N - 2):
    for j in range(M): fs.append([i * M + j, i * M + (j + 1) % M, (i + 1) * M + (j + 1) % M, (i + 1) * M + j])
for j in range(M): fs.append([(N - 1) * M, (j + 1) % M, j]); fs.append([(N - 1) * M + 1, (N - 2) * M + j, (N - 2) * M + (j + 1) % M])
oriented(o, vs, fs, 'vela', cs, V((0, CY, 0)))
for j in range(G): o.tube([pt(t / 20, TAU * j / G, .06) for t in range(1, 20)], .055, 'corda', (1, .9, .75), 5)
for t in (.1, .27, .43, .57, .73, .9): o.tube([pt(t, TAU * j / 40, .16) for j in range(41)], .13, 'ouro', W, 6, False)
# rosácea na faixa: moeda com âncora
for s in (-1, 1):
    c = V((0, CY + .35, s * (R + .12))); Rz = rot(x=s * math.pi / 2)
    o.lathe([(0, 0), (1.45, 0), (1.6, .1), (1.45, .2), (1.25, .14), (0, .14)], 'ouro', W, 26, c, Rz)
    q = lambda x, y: c + V((x, y, s * .22))
    o.tube([q(0, .85), q(0, -.8)], .1, 'ferro', W, 6); o.tube([q(-.4, .45), q(.4, .45)], .09, 'ferro', W, 6)
    o.tube([q(math.cos(a) * .75, -.15 + math.sin(a) * .65) for a in [math.pi + math.pi * i / 10 for i in range(11)]], .1, 'ferro', W, 6)
# bico e cauda
o.lathe([(.9, -.2), (.8, .15), (.35, .55), (.12, 1.1), (0, 1.5)], 'ouro', W, 16, (L - .25, CY, 0), rot(z=-math.pi / 2))
for a in (0, math.pi / 2, math.pi, -math.pi / 2):      # lemes em cruz, com nervuras
    d = V((0, math.cos(a), math.sin(a)))
    P = [V((-L + 4.2, CY, 0)) + d * 2.3, V((-L + 1.6, CY, 0)) + d * 5.4, V((-L - 1.6, CY, 0)) + d * 5.6, V((-L - .9, CY, 0)) + d * 2.6, V((-L + .7, CY, 0)) + d * 1.2]
    w = d.cross(V((1, 0, 0))) * .1; vs = [p + w for p in P] + [p - w for p in P]; n = len(P)
    oriented(o, vs, [list(range(n)), list(range(n, 2 * n))] + [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)], 'vela', RUBI, sum(vs, V()) / len(vs))
    o.tube(P + [P[0]], .1, 'ouro', W, 6, False)
    for k in (.33, .66): o.tube([P[0].lerp(P[4], k), P[1].lerp(P[2], k)], .06, 'madeira', BEAM, 5)
# ---------- barca de carga pendurada ----------
h = Hull(10.5, 1.35, 1.5, -5.2, .7, (1.2, .9), .5); n0 = len(o.bm.verts); hull(o, h, (1, .92, .85), (.6, .45, .35))
rail(o, h, .2, .92, 12, .3)
def crate(c, s, r=0, col=DECK):
    Rr = rot(y=r); o.box(V(c), (s, s, s), 'madeira', col, Rr, .03)
    for x in (-1, 1):
        for z in (-1, 1): o.box(V(c) + Rr @ V((x * s * .47, 0, z * s * .47)), (s * .14, s * 1.06, s * .14), 'ouro', W, Rr, .01)
for c, s, r in [((-2.9, .6, .3), 1.0, .2), ((-2.0, .55, -.45), .85, -.3), ((-2.5, 1.5, 0), .8, .6), ((-.9, .55, .4), .9, .1), ((2.9, .5, -.3), .85, .4), ((2.2, .5, .5), .8, -.2)]: crate(c, s, r)
for x, z in [(1.0, -.5), (1.1, .5), (.1, -.55)]:
    o.lathe([(0, .02), (.34, .02), (.44, .5), (.34, .98), (0, .94)], 'madeira', DECK, 12, (x, 0, z)); [o.lathe([(.4, y - .05), (.45, y), (.4, y + .05)], 'ferro', W, 12, (x, 0, z)) for y in (.25, .75)]
# baú de ouro aberto, bem à vista
o.box((-.2, .5, .05), (1.1, .7, .8), 'madeira', (.6, .35, .22), None, .05); o.box((-.75, 1.15, .05), (.14, .75, .84), 'madeira', (.6, .35, .22), rot(z=.4), .04)
for i in range(46): a, q = random.random() * TAU, random.random() ** .5; o.lathe([(0, 0), (.12, 0), (.12, .04), (0, .04)], 'brilho', OCRE, 7, (-.2 + math.cos(a) * q * .45, .84 + .2 * (1 - q) + random.random() * .05, .05 + math.sin(a) * q * .32), rot(x=random.uniform(-.6, .6), z=random.uniform(-.6, .6)))
bpy_low = -2.4
o.bm.verts.ensure_lookup_table()
for v in o.bm.verts[n0:]: v.co.y += bpy_low
# cabos e lanternas
for x in (-3.9, -2.0, 0, 2.0, 3.9):
    for s in (-1, 1):
        t = (x * 1.3 + L) / (2 * L); a = math.pi - s * .95
        o.tube([pt(t, -a if s < 0 else a, .1) if False else V((x * 1.3, CY - math.cos(.95) * rad(t), s * math.sin(.95) * rad(t))), V((x, bpy_low + .35, s * 1.15))], .05, 'corda', (1, .92, .8), 5)
for x in (-4.4, 4.6): 
    c = V((x, bpy_low + 1.5, 0)); o.tube([c - V((0, 1.4, 0)), c + V((0, .1, 0))], .07, 'ouro', W, 6)
    o.lathe([(0, 0), (.32, .05), (.4, .35), (.3, .7), (0, .75)], 'brilho', W, 12, c); o.lathe([(.36, .68), (.42, .74), (.16, .98), (0, 1.15)], 'ouro', W, 12, c)
# motores nas laterais
for s in (-1, 1):
    c = V((-3.2, -.6, s * 3.0)); o.lathe([(0, -1.2), (.45, -1.0), (.62, -.2), (.55, .8), (.25, 1.15), (0, 1.2)], 'cobre', W, 16, c, rot(z=math.pi / 2))
    for y in (-.7, .2, .75): o.lathe([(.5, y - .07), (.68, y), (.5, y + .07)], 'ouro', W, 16, c, rot(z=math.pi / 2))
    o.tube([c, V((-3.2, .9, s * 2.4))], .12, 'ferro', W, 6); o.tube([c, V((-3.0, bpy_low + .3, s * 1.1))], .09, 'ferro', W, 6)
o.finish(.45, 1.4)
# hélice: eixo em X
o = Obj('helice'); o.lathe([(0, -.3), (.2, -.2), (.22, .1), (0, .35)], 'ouro', W, 10, (0, 0, 0), rot(z=math.pi / 2))
for i in range(4):
    a = TAU * i / 4; Rr = rot(x=a); o.box(Rr @ V((0, .85, 0)), (.08, 1.4, .34), 'madeira', DECK, Rr @ rot(y=.5), .03); o.box(Rr @ V((0, 1.5, 0)), (.1, .16, .36), 'ouro', W, Rr @ rot(y=.5), .02)
o.finish(.4, .6)
# ---------- balão iluminador ----------
o = Obj('balao'); G, N, M = 10, 18, 60
def br(t): return 1.75 * math.sin(math.pi * min(.93, t + .05)) ** .7 if t < .9 else .5
vs, cs = [], []
for i in range(N + 1):
    t = i / N; y = lerp(.9, 4.9, t)
    r = [.42, .8][0] if i == 0 else (1.8 * math.sqrt(max(0, 1 - ((t - .58) / .43) ** 2)) if t > .58 else lerp(.42, 1.8, math.sin(t / .58 * math.pi / 2)))
    for j in range(M):
        a = TAU * j / M; k = r * (1 + .07 * abs(math.sin(a * G / 2))); vs.append(V((math.cos(a) * k, y, math.sin(a) * k))); cs.append((1, .93, .78) if int(j / M * G) % 2 else (1, .8, .5))
fs = [[i * M + j, i * M + (j + 1) % M, (i + 1) * M + (j + 1) % M, (i + 1) * M + j] for i in range(N) for j in range(M)]
oriented(o, vs, fs, 'brilho', cs, V((0, 2.9, 0)))
def br2(t): return 1.8 * math.sqrt(max(0, 1 - ((t - .58) / .43) ** 2)) if t > .58 else lerp(.42, 1.8, math.sin(t / .58 * math.pi / 2))
for t in (.5, .66): o.tube([V((math.cos(a) * (br2(t) * 1.05 + .05), lerp(.9, 4.9, t), math.sin(a) * (br2(t) * 1.05 + .05))) for a in [TAU * i / 30 for i in range(31)]], .13, 'time', W, 6, False)
for j in range(G): a = TAU * j / G; o.tube([V((math.cos(a) * (br2(i / 14) + .03), lerp(.9, 4.9, i / 14), math.sin(a) * (br2(i / 14) + .03))) for i in range(14)], .035, 'ouro', W, 4)
o.lathe([(.3, 4.75), (.36, 4.9), (.16, 5.1), (.2, 5.2), (0, 5.5)], 'ouro', W, 12); o.lathe([(.44, .82), (.52, .9), (.44, .98)], 'ouro', W, 14)
for i in range(4): a = TAU * (i + .5) / 4; o.tube([(math.cos(a) * .44, .9, math.sin(a) * .44), (math.cos(a) * .42, -.1, math.sin(a) * .42)], .035, 'corda', W, 4)
o.lathe([(0, -.75), (.36, -.75), (.5, -.1), (.46, -.1), (.34, -.6), (0, -.6)], 'madeira', DECK, 12); o.lathe([(.48, -.16), (.55, -.1), (.48, -.04)], 'time', W, 12); o.lathe([(0, -.55), (.22, -.4), (.2, 0), (0, .25)], 'brilho', W, 8)
o.finish(.35, .8)
export('zepelim.glb')
