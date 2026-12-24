"""Peças das habilidades: dragão de fogo (cabeça, gomo do corpo e cauda, frente em +X) e muralha de cristal (ao longo de Z)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from estaleiro import *
reset(); random.seed(5)
S2 = (-1, 1)
def ringat(o, c, r, t, mat, R=None, segs=28, col=W):
    o.lathe([(r - t, -t), (r + t, -t), (r + t, t), (r - t, t), (r - t, -t)], mat, col, segs, c, R)
def arc(f, n=8): return [V(f(i / n)) for i in range(n + 1)]
def horn(o, p, d, bend, L, r, mat, col=W, n=6):
    p, d, bend = V(p), V(d).normalized(), V(bend)
    o.tube([p + d * L * t + bend * L * t * t for t in [i / n for i in range(n + 1)]], [max(.012, r * (1 - i / n) ** .8) for i in range(n + 1)], mat, col, 7)

def curve(P, k=5):
    """Curva suave (Catmull-Rom) que passa pelos pontos."""
    P = [V(p) for p in P]; Q = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]; out = []
    for i in range(1, len(Q) - 2):
        a, b, c, d = Q[i - 1:i + 3]
        for j in range(k):
            t = j / k; out.append((b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t * t + (b * 3 - a - c * 3 + d) * t ** 3) * .5)
    return out + [P[-1]]
def stube(o, P, R, mat, col=W, segs=8, k=5):
    n = len(R) - 1; o.tube(curve(P, k), [lerp(R[min(int(i / k), n)], R[min(int(i / k) + 1, n)], (i % k) / k) for i in range(n * k + 1)], mat, col, segs)

def plume(o, *a):
    """Pena/escama com a frente para fora (a de lib.py é feita para material de dois lados)."""
    n = len(o.bm.faces); o.feather(*a); o.bm.faces.ensure_lookup_table(); bmesh.ops.reverse_faces(o.bm, faces=o.bm.faces[n:])
# ---- cabeça: a mesma família do dragão da proa do Junco
o = Obj('dragao_cabeca'); H = V((0, 0, 0))
o.mesh(blob([(H, (.52, .4, .42), None), (H + V((.62, -.02, 0)), (.55, .24, .3), None), (H + V((1.0, .06, 0)), (.24, .2, .29), None), (H + V((.1, .28, .24)), (.3, .13, .13), None), (H + V((.1, .28, -.24)), (.3, .13, .13), None)], .06, 5, 1300), 'ouro', lambda p, n: W)
o.mesh(blob([(H + V((.38, -.5, 0)), (.55, .12, .24), rot(z=-.28)), (H + V((.0, -.32, 0)), (.24, .22, .27), None)], .06, 4, 500), 'ouro', lambda p, n: (.85, .8, .8))
o.box(H + V((.45, -.3, 0)), (.75, .12, .3), 'brilho_brasa', W, rot(z=-.12), .03)
for s in S2:
    o.box(H + V((.36, .17, s * .3)), (.32, .13, .1), 'brilho_ambar', W, rot(z=-.45, y=s * .25), .03); o.box(H + V((.37, .165, s * .345)), (.05, .13, .05), 'ferro', (.1, .1, .1), rot(z=-.3, y=s * .25), .01)
    horn(o, H + V((-.15, .3, s * .2)), (-1, .75, s * .4), (-.1, .45, 0), 1.35, .12, 'osso'); horn(o, H + V((-.55, .85, s * .42)), (.1, 1, s * .3), (-.4, 0, 0), .5, .07, 'osso')
    for i in range(5): horn(o, H + V((.35 + i * .17, -.16, s * .22)), (.1, -1, 0), (0, 0, 0), .2 if i < 4 else .3, .045, 'osso')
    for i in range(4): horn(o, H + V((.35 + i * .16, -.45 - i * .04, s * .18)), (.1, 1, 0), (0, 0, 0), .16, .04, 'osso')
    stube(o, [H + V((1.1, .05, s * .24)), H + V((1.4, .15, s * .7)), H + V((1.1, -.2, s * 1.15)), H + V((.5, -.3, s * 1.35)), H + V((.1, .1, s * 1.5))], [.05, .045, .035, .025, .01], 'ouro', W, 5)
    for i in range(4): horn(o, H + V((-.3, -.1 + i * .1, s * .32)), (-1, .1 + i * .15, s * .55), (0, .2, 0), .75, .1, 'jade')
for s in S2:
    for i in range(6): plume(o, H + V((.15 - i * .12, .36 - abs(i - 2) * .02, s * (.1 + .05 * (i % 2)))), (-1, .22, s * .25), (0, 1, 0), .34, .2, 'jade', (.7, .7, .7), W, 0, .2, 3)
    stube(o, [H + V((.7, .2, s * .24)), H + V((.4, .36, s * .36)), H + V((.05, .42, s * .4)), H + V((-.25, .66, s * .52))], [.05, .1, .09, .02], 'jade', W, 7, 4)      # sobrancelha
    o.lathe([(.08, -.03), (.09, .03), (.04, .06)], 'ouro', W, 8, H + V((1.14, .16, s * .14)), rot(z=-1.0))
stube(o, [H + V((.5, -.32, 0)), H + V((1.0, -.34, 0)), H + V((1.35, -.26, .05)), H + V((1.6, -.42, .1))], [.09, .08, .05, .02], 'papel', W, 6, 4)      # língua
for i in range(12):                                      # juba em chamas
    a = TAU * i / 12; d = V((0, math.cos(a), math.sin(a)))
    horn(o, H + V((-.35, 0, 0)) + d * .3, V((-1, 0, 0)) + d * .75, -d * .35, 1.1 + .35 * (i % 2), .15, 'brilho_brasa' if i % 2 else 'jade')
o.finish(.4, .4)
# ---- gomo do corpo
o = Obj('dragao_gomo')
o.lathe([(.36, -.62), (.44, -.3), (.46, 0), (.44, .3), (.36, .62)], 'ouro', (.7, .45, .4), 14, (0, 0, 0), rot(z=-math.pi / 2))
for i in range(4):
    for j in range(12):
        a = TAU * (j + .5 * (i % 2)) / 12; n = V((0, math.cos(a), math.sin(a)))
        if n.y > -.55: plume(o, V((.5 - i * .3, 0, 0)) + n * .43, V((-1, 0, 0)) + n * .3, n, .42, .3, 'ouro', (.75, .42, .35), (1, .95, .85), 0, .2, 3)
for i in range(4): o.box((.42 - i * .3, -.42, 0), (.24, .12, .5), 'papel', W, None, .04)
for i in range(2): horn(o, (.25 - i * .55, .4, 0), (-.7, 1, 0), (-.4, 0, 0), .75, .15, 'brilho_brasa')
o.finish(.4, .4)
# ---- cauda
o = Obj('dragao_cauda')
o.tube([(.6, 0, 0), (0, 0, 0), (-.8, 0, 0), (-1.5, 0, 0)], [.4, .32, .18, .05], 'ouro', W, 12)
for i in range(7): a = (i - 3) * .32; horn(o, (-1.0, 0, 0), (-math.cos(a), math.sin(a), 0), (0, 0, 0), 1.5 - abs(i - 3) * .18, .16, 'brilho_brasa' if i % 2 else 'jade')
o.finish(.4, .4)
# ---- muralha: leque de cristais grandes no meio e lascas na base
o = Obj('muralha')
for i in range(13):
    t = (i - 6) / 6; h = 8.2 - 3.6 * t * t + random.uniform(-.9, .9)
    o.crystal((random.uniform(-.5, .5), -2.6, t * 11.6), 1.12 + .2 * random.random(), h, 'cristal_time' if i % 3 == 1 else 'cristal', rot(x=t * .16 + random.uniform(-.05, .05), z=random.uniform(-.12, .12)))
for i in range(30):
    z = random.uniform(-12.6, 12.6); s = random.choice(S2)
    o.crystal((s * random.uniform(.7, 1.5), -2.5, z), random.uniform(.25, .55), random.uniform(1.2, 3.2), 'cristal', rot(z=-s * random.uniform(.15, .6), x=random.uniform(-.3, .3)))
for i in range(9): o.lathe([(0, -.5), (.7, -.3), (.9, .1), (.5, .4), (0, .5)], 'marfim', W, 7, (random.uniform(-.6, .6), -2.7, (i - 4) * 2.9), rot(y=i))
o.finish(.4, 2.0)
export('poderes.glb')
