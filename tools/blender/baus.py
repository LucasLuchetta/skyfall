"""Baús do Skyfall: bau_1 (madeira e ferro), bau_2 (cobre e aço), bau_3 (laca e ouro, com gemas). ~10 m de largura.
Tampa entreaberta com brilho e moedas dentro. blender -b -P tools/blender/baus.py"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
reset(); random.seed(8); W = (1, 1, 1)
def arco(o, x0, x1, r, z0, y0, mat, cor, R, esp=.35, n=9, a0=0.0, a1=math.pi):
    """Faixa curva da tampa, de x0 a x1; R gira em volta da dobradiça."""
    vs = []
    for i in range(n + 1):
        a = lerp(a0, a1, i / n)
        for q in (r, r - esp):
            for x in (x0, x1): vs.append(R(V((x, y0 + math.sin(a) * q * .82, z0 + math.cos(a) * q))))
    fs = []
    for i in range(n):
        k = i * 4; fs += [[k, k + 1, k + 5, k + 4], [k + 2, k + 6, k + 7, k + 3], [k, k + 4, k + 6, k + 2], [k + 1, k + 3, k + 7, k + 5]]
    fs += [[0, 2, 3, 1], [n * 4, n * 4 + 1, n * 4 + 3, n * 4 + 2]]
    o.raw(vs, fs, mat, cor)
def bau(nome, tab, aro, cor_tab, luz, gemas):
    o = Obj(nome); L, D, H = 9.6, 6.2, 4.2
    for s in (-1, 1):      # tábuas
        for j in range(4): o.box((0, .55 + j * 1.0, s * D / 2), (L - .3, .96, .5), tab, mul(cor_tab, random.uniform(.8, 1.05)), None, .08, .02)
        for j in range(4): o.box((s * (L / 2 - .1), .55 + j * 1.0, 0), (.5, .96, D - .2), tab, mul(cor_tab, random.uniform(.8, 1.05)), None, .08, .02)
    o.box((0, .25, 0), (L - .4, .4, D - .4), tab, mul(cor_tab, .7), None, 0)
    for sx in (-1, 1):
        for sz in (-1, 1):
            o.box((sx * (L / 2 - .05), H / 2, sz * (D / 2)), (1.0, H + .15, 1.0), aro, W, None, .14); o.box((sx * (L / 2 - .1), .2, sz * (D / 2)), (1.5, .8, 1.5), aro, W, None, .2)
        for y in (.95, 2.0, 3.0): o.lathe([(0, .16), (.2, .1), (.26, 0)][::-1], aro, W, 6, (sx * 2.45, y, D / 2 + .42), rot(x=math.pi / 2))
        o.box((sx * 2.45, H / 2, 0), (.85, H + .1, D + .75), aro, W, None, .1)
        o.tube([(sx * (L / 2 + .3), 2.7, -1.1), (sx * (L / 2 + .95), 2.2, -.8), (sx * (L / 2 + .95), 2.2, .8), (sx * (L / 2 + .3), 2.7, 1.1)], .2, aro, W, 6)
    for z in (-1, 1): o.box((0, H, z * D / 2), (L + .1, .5, .8), aro, W, None, .1)
    for x in (-1, 1): o.box((x * L / 2, H, 0), (.8, .5, D), aro, W, None, .1)
    t = -.5; c, s = math.cos(t), math.sin(t)      # tampa girada em volta da dobradiça de trás
    def R(p): y, z = p.y - H - .3, p.z + D / 2; return V((p.x, H + .3 + y * c - z * s, -D / 2 + y * s + z * c))
    y0 = H + .3
    for k in range(6): a, b = -L / 2 + .1 + k * (L - .2) / 6, -L / 2 + .1 + (k + 1) * (L - .2) / 6; arco(o, a + .03, b - .03, D / 2, 0, y0, tab, mul(cor_tab, random.uniform(.85, 1.08)), R)
    for x in (-L / 2, -2.45, 2.45, L / 2): arco(o, x - .45, x + .45, D / 2 + .22, 0, y0, aro, W, R, .5)
    for x in (-L / 2 + .15, L / 2 - .15):      # laterais da tampa
        n = 9; o.raw([R(V((x, y0, 0)))] + [R(V((x, y0 + math.sin(math.pi * i / n) * D / 2 * .8, math.cos(math.pi * i / n) * D / 2 * .97))) for i in range(n + 1)], [[0, i + 1, i + 2] if x < 0 else [0, i + 2, i + 1] for i in range(n)], tab, mul(cor_tab, .8))
    q = R(V((0, y0 - .3, D / 2 + .25))); o.box(q, (1.9, 2.0, .6), aro, W, rot(x=t), .2); o.lathe([(0, .3), (.42, .26), (.5, 0)][::-1], luz, W, 10, q + V((0, .1, .35)), rot(x=math.pi / 2 + t))
    o.box((0, 3.1, D / 2 + .4), (1.7, 1.6, .5), aro, W, None, .16)
    o.lathe([(0, 3.4), (4.2, 3.4), (3.1, 3.75), (1.4, 4.15), (0, 4.3)][1:], luz, W, 14, (0, 0, 0), Matrix.Diagonal((1, 1, .64)))
    for k in range(60):      # moedas e joias
        a, r = random.random() * TAU, math.sqrt(random.random()); x, z = math.cos(a) * r * 4.1, math.sin(a) * r * 2.5
        o.lathe([(.34, 0), (.34, .1), (0, .1)], 'ouro', W, 7, (x, 3.75 + .55 * (1 - r) + random.uniform(0, .12), z), rot(x=random.uniform(-.7, .7), z=random.uniform(-.7, .7)))
    for k in range(gemas): x = random.uniform(-3.4, 3.4); o.crystal((x, 3.9, random.uniform(-1.2, 1.9)), .38, 1.0, random.choice(('cristal_sf', 'cristal_ambar')), rot(x=random.uniform(-.8, .8), z=random.uniform(-.8, .8)))
    if gemas:
        for x in (-2.45, 2.45): o.crystal((x, 1.9, D / 2 + .4), .42, .7, 'cristal_ambar', rot(x=math.pi / 2))
    o.finish(.7, 2.4, ground=0)
bau('bau_1', 'madeira', 'ferro', (.95, .68, .46), 'brilho', 0)
bau('bau_2', 'madeira', 'cobre', (.6, .62, .72), 'brilho', 3)
bau('bau_3', 'laca', 'ouro', (1, .8, .8), 'brilho_ambar', 9)
export('baus.glb')
