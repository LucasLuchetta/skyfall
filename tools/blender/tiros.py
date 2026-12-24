"""Balas especiais dos navios: caveira, foguete e balas encadeadas. Frente em +Y (eixo do voo), raio ~1."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from estaleiro import *
reset(); random.seed(3)
# caveira esculpida: olha para +Y, topo em -Z; órbitas e nariz afundados na malha e escurecidos na cor
def _lis(a, b, x): x = max(0, min(1, (x - a) / (b - a))); return x * x * (3 - 2 * x)
o = Obj('cranio'); K = 1.45; P = lambda x, y, z: V((x, z, -y)) * K + V((0, 0, .1))
me = blob([(V((0, .26, -.08)), (.56, .5, .62), None), (V((0, .1, .2)), (.46, .36, .36), None), (V((0, -.24, .26)), (.3, .24, .28), None), (V((.33, -.06, .22)), (.17, .13, .2), None), (V((-.33, -.06, .22)), (.17, .13, .2), None)], .04, 4, 2600)
vs, cs = [], []
for v in me.vertices:
    p = v.co.copy(); cava = lambda q, r, f: f * (1 - _lis(.55, 1.05, V(((p.x - q[0]) / r[0], (p.y - q[1]) / r[1], (p.z - q[2]) / r[2])).length)); e = 0
    for s in (-1, 1): e += cava((s * .21, .06, .52), (.19, .17, .3), .34); p.x -= s * cava((s * .56, .1, .12), (.2, .22, .26), .09)
    nz = cava((0, -.13, .52), (.085, .13, .2), .16); p.z -= e + nz; p.z += cava((0, .23, .56), (.42, .07, .2), .07); q = 1 - .93 * min(1, e * 4.5 + nz * 6); vs.append(P(*p)); cs.append((q, q, q))
o.raw(vs, [list(f.vertices) for f in me.polygons], 'osso', cs)
jw = blob([(V((0, -.62, .3)), (.2, .1, .14), None), (V((.2, -.52, .18)), (.09, .14, .2), None), (V((-.2, -.52, .18)), (.09, .14, .2), None)], .05, 3, 400); o.raw([P(*v.co) for v in jw.vertices], [list(f.vertices) for f in jw.polygons], 'osso', (.85, .85, .85))
for y, q in ((-.45, 1), (-.55, .92)):
    for i in range(6): a = (i - 2.5) * .27; o.box(P(math.sin(a) * .27 * q, y, .24 + math.cos(a) * .27), (.08 * K, .07 * K, .1 * K), 'osso', W, rot(z=-a), .02)
for s in (-1, 1): o.mesh(blob([(P(s * .2, .04, .2), (.065, .05, .065), None)], .03, 1, 60), 'espectro', lambda p, n: W)
o.finish(.5, .5)
# foguete de papel
o = Obj('foguete')
o.lathe([(0, -1.5), (.42, -1.5), (.46, -1.35), (.46, .8), (.42, .86)], 'papel', W, 14)
for y in (-1.25, -.3, .7): o.lathe([(.46, y - .1), (.52, y - .06), (.52, y + .06), (.46, y + .1)], 'ouro', W, 14)
o.lathe([(.44, .8), (.66, .84), (.4, 1.4), (.14, 1.95), (0, 2.1)], 'jade', W, 14)
o.lathe([(.44, .78), (.68, .8), (.68, .88), (.5, .92)], 'ouro', W, 14)
for i in range(4):
    a = TAU * i / 4; d = V((math.cos(a), 0, math.sin(a))); q = [d * .44 + V((0, -.5, 0)), d * 1.15 + V((0, -1.75, 0)), d * 1.05 + V((0, -2.0, 0)), d * .44 + V((0, -1.45, 0))]; w = d.cross(V((0, 1, 0))) * .05
    vs = [p + w for p in q] + [p - w for p in q]
    oriented(o, vs, [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6]], 'ouro', W, sum(vs, V()) / 8)
o.finish(.4, .5)
# duas balas presas por corrente
o = Obj('corrente')
for s in (-1, 1):
    o.lathe([(math.sin(t * math.pi / 8) * .62, -math.cos(t * math.pi / 8) * .62) if 0 < t < 8 else (0, (-1 if t == 0 else 1) * .62) for t in range(9)], 'ferro', (1.0, 1.0, 1.0), 16, (s * 1.75, 0, 0))
    o.lathe([(.64, -.1), (.68, 0), (.64, .1)], 'time', W, 16, (s * 1.75, 0, 0), rot(z=math.pi / 2))
for i in range(7):
    c = V((-1.05 + i * .35, 0, 0)); R = rot(x=math.pi / 2 * (i % 2))
    pts = [c + R @ V((math.cos(a) * .27, 0, math.sin(a) * .15)) for a in [TAU * k / 10 for k in range(11)]]; o.tube(pts, .06, 'ouro', W, 6, False)
o.finish(.35, .5)
# arpão forjado: lâmina com aresta, farpas curvas, luva de latão, cabo enrolado em corda e fitas do time
AC = (1.0, 1.02, 1.08)
def lamina(o, pts, t, R):      # contorno com aresta central alta e fio claro
    n = len(pts)
    for s in (-1, 1):
        for i in range(n - 1):
            (x0, y0), (x1, y1) = pts[i], pts[i + 1]
            for q in (-1, 1):
                a, b = R @ V((x0 * q, y0, 0)), R @ V((x1 * q, y1, 0)); c, d = R @ V((x0 * q * .62, y0, s * t * .8)), R @ V((x1 * q * .62, y1, s * t * .8)); e, f = R @ V((0, y0, s * t * 1.5)), R @ V((0, y1, s * t * 1.5))
                m = R @ V((0, (y0 + y1) / 2, 0))
                oriented(o, [a, b, d, c], [[0, 1, 2, 3]], 'aco', (1.5, 1.5, 1.55), m); oriented(o, [c, d, f, e], [[0, 1, 2, 3]], 'aco', (.72, .74, .82), m)
o = Obj('arpao')
lamina(o, [(.16, .95), (.3, 1.25), (.78, 1.75), (.62, 2.35), (.3, 3.1), (0, 3.9)], .17, rot(y=0))
for s in (-1, 1):
    horn(o, V((s * .3, 1.95, 0)), V((s * .75, -.55, 0)), V((-s * .1, -1.0, 0)), 1.75, .21, 'aco', AC, 8)
    horn(o, V((0, 1.25, s * .2)), V((0, -.5, s * .7)), V((0, -1.0, -s * .1)), 1.0, .14, 'aco', AC, 8)
o.lathe([(0, 1.3), (.2, 1.25), (.27, 1.05), (.25, .5), (.33, .42), (.33, .28), (.25, .2), (.25, -.05), (.36, -.12), (.36, -.32), (.22, -.4)], 'ouro', W, 18)
o.lathe([(.345, .39), (.385, .35), (.345, .31)], 'time', W, 18)
o.lathe([(.19, -.3), (.2, -1.6), (.18, -2.9)], 'madeira', (.95, .85, .75), 14)
o.tube([V((math.cos(a) * .215, -.5 - a * .021, math.sin(a) * .215)) for a in [k * .5 for k in range(76)]], .05, 'corda', (1.5, 1.4, 1.2), 6, False)
o.lathe([(.2, -2.6), (.3, -2.66), (.3, -2.9), (.24, -3.05), (0, -3.1)], 'ouro', W, 16)
ringat(o, V((0, -3.35, 0)), .32, .085, 'ferro', rot(x=math.pi / 2))
for s in (-1, 1):      # fitas presas na luva
    rows = []
    for i in range(9):
        u = i / 8; c = V((s * (.3 + .55 * u + .16 * math.sin(u * 7)), -.25 - 2.3 * u, .22 * math.sin(u * 8 + s))); w = .2 * (1 - .25 * u); rows.append([c + V((-w, 0, .05)), c + V((w, -.25 * u, -.05))])
    vs = [p for r in rows for p in r]; o.raw(vs, [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(8)], 'time', W)
o.finish(.45, .6)
# elo de corrente forjado, comprido em Y, com travessa
o = Obj('elo')
oval = [V((math.sin(a) * .42, math.cos(a) * .5 + (.36 if math.cos(a) > 0 else -.36), 0)) for a in [TAU * k / 18 for k in range(19)]]
o.tube(oval, .155, 'ferro', (1.35, 1.35, 1.4), 9, False); o.tube([V((-.4, 0, 0)), V((.4, 0, 0))], .1, 'ferro', (1.1, 1.1, 1.15), 8, False)
o.finish(.35, .5)
export('tiros.glb')
