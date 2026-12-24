"""Cenário: casa_a, casa_b, boia (lanterna das rotas), arvore_a, arvore_b, pinheiro e cristal."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
reset(); random.seed(11)
W = (1, 1, 1); BEAM = (.62, .42, .3); FRAME = (1, .96, .88)

def roof(o, L, wd, y, h, c=(0, 0, 0), sag=.1):
    """Telhado de duas águas ao longo de X: fiadas de telhas sobrepostas, cumeeira arqueada e tábuas de beiral."""
    c = V(c); rows, n = 6, max(4, int(L / .32))
    sg = lambda x: -sag * (1 - (2 * x / L) ** 2)
    for s in (-1, 1):
        sl = V((0, -h, s * wd)); nrm = V((0, wd, s * h)).normalized()
        for r in range(rows):
            t0, t1 = r / rows, (r + 1.25) / rows
            for i in range(n):
                x0 = -L / 2 + L * i / n; x1 = x0 + L / n * .95
                k = random.uniform(.72, 1.05); dy = random.uniform(-.015, .02)
                a = [c + V((x, y + h + sg(x), 0)) + sl * t for t, x in ((t0, x0), (t0, x1), (t1, x1), (t1, x0))]
                lift = [.03, .03, .1 + dy, .1 + dy]
                vs = [p + nrm * q for p, q in zip(a, lift)] + [a[2] + nrm * .02, a[3] + nrm * .02]
                fs = [[0, 1, 2, 3], [3, 2, 4, 5]]
                o.raw(vs, fs if s < 0 else [f[::-1] for f in fs], 'telha', mul(W, k))
        for x in (-L / 2 + .02, L / 2 - .02):
            a = c + V((x, y + h + sg(x), 0))
            o.tube([a, a + sl * 1.27], .07, 'madeira', BEAM, 4)
    o.tube([c + V((x, y + h + .1 + sg(x), 0)) for x in [L * (k / 6 - .5) * 1.03 for k in range(7)]], .1, 'telha', (.75, .75, .75), 6)

def gable(o, x, w, y, h):
    s = 1 if x > 0 else -1
    o.raw([(x, y, -w), (x, y, w), (x, y + h, 0)], [[0, 1, 2] if s < 0 else [2, 1, 0]], 'reboco', W)
    o.tube([(x + s * .03, y, 0), (x + s * .03, y + h, 0)], .07, 'madeira', BEAM, 4)

def window(o, p, a, w=.5, h=.6, shut=True):
    R = rot(y=-a); p = V(p)
    o.box(p, (.06, h, w), 'brilho', W, R, 0)
    for s in (-1, 1):
        o.box(p + R @ V((.03, 0, s * (w / 2 + .04))), (.12, h + .16, .08), 'madeira', BEAM, R, .015)
        if shut:
            o.box(p + R @ V((.05, 0, s * (w / 2 + .23))), (.06, h + .04, .27), 'madeira', (.95, .6, .42), R @ rot(y=s * .25), .015)
        o.box(p + R @ V((.03, s * (h / 2 + .04), 0)), (.14, .09, w + .2), 'madeira', BEAM, R, .015)
    o.box(p + R @ V((.04, 0, 0)), (.05, h, .04), 'madeira', BEAM, R, 0)

def walls(o, L, D, y0, y1):
    o.box((0, (y0 + y1) / 2, 0), (L, y1 - y0, D), 'reboco', W, None, .03)
    for x in (-L / 2, L / 2):
        for z in (-D / 2, D / 2):
            o.box((x, (y0 + y1) / 2, z), (.17, y1 - y0, .17), 'madeira', BEAM, None, .025, .01)
    for y in (y0 + .06, y1 - .05):
        for z in (-D / 2, D / 2): o.box((0, y, z), (L, .14, .13), 'madeira', BEAM, None, .02)
        for x in (-L / 2, L / 2): o.box((x, y, 0), (.13, .14, D), 'madeira', BEAM, None, .02)

def found(o, L, D):
    for z in (-D / 2, D / 2):
        for i in range(7): o.box((-L / 2 + L * i / 6, .1, z), (L / 6 * .97, .45, .32), 'pedra', mul(W, random.uniform(.75, 1.05)), None, .06, .025)
    for x in (-L / 2, L / 2):
        for i in range(5): o.box((x, .1, -D / 2 + D * i / 4), (.32, .45, D / 4 * .97), 'pedra', mul(W, random.uniform(.75, 1.05)), None, .06, .025)

def chimney(o, x, z, y0, y1):
    y = y0
    while y < y1:
        o.box((x, y, z), (.5, .26, .46), 'pedra', mul(W, random.uniform(.7, 1.05)), rot(y=random.uniform(-.05, .05)), .04, .015); y += .25
    o.box((x, y1 + .03, z), (.64, .13, .6), 'pedra', W, None, .04)
    o.lathe([(.13, 0), (.16, .25), (.11, .25), (.1, .1)], 'telha', (.8, .8, .8), 8, (x, y1 + .1, z))

def door(o, x, z):
    o.box((x, .85, z), (.62, 1.25, .1), 'madeira', (.8, .5, .36), None, .02)
    for s in (-1, 1): o.box((x + s * .37, .87, z + .02), (.12, 1.4, .16), 'madeira', BEAM, None, .02)
    o.box((x, 1.56, z + .02), (.95, .14, .18), 'madeira', BEAM, None, .02)
    o.box((x, .14, z + .3), (.95, .26, .5), 'pedra', FRAME, None, .06)
    o.lathe([(.045, 0), (0, .05)], 'ouro', W, 6, (x + .2, .85, z + .05), rot(x=math.pi / 2))

o = Obj('casa_a'); found(o, 2.7, 2.1); walls(o, 2.6, 2.0, .2, 2.0)
for x in (-1.3, 1.3): gable(o, x, 1.0, 2.0, 1.25)
roof(o, 3.2, 1.05, 2.02, 1.3)
door(o, -.55, 1.02); window(o, (.6, 1.15, 1.02), math.pi / 2); window(o, (-.5, 1.15, -1.02), -math.pi / 2); window(o, (.6, 1.15, -1.02), -math.pi / 2)
window(o, (1.32, 1.1, 0), 0, .45, .55); window(o, (1.33, 2.5, 0), 0, .3, .36, False)
chimney(o, -.75, -.45, 2.4, 3.75)
o.finish(.7, 1.0, ground=0)

o = Obj('casa_b'); found(o, 2.5, 2.1); walls(o, 2.4, 2.0, .2, 1.75)      # sobrado em balanço com torreão
walls(o, 2.7, 2.3, 1.75, 3.2) ; 
for x in (-1.35, 1.35): gable(o, x, 1.15, 3.2, 1.3)
for s in (-1, 1):
    for x in (-1.05, 0, 1.05): o.box((x, 1.62, s * 1.08), (.14, .22, .3), 'madeira', BEAM, None, .03)
    for x in (-.95, .95): o.tube([(x - .3, 1.85, s * 1.17), (x + .3, 3.1, s * 1.17)], .055, 'madeira', BEAM, 4)
roof(o, 3.3, 1.2, 3.22, 1.35)
door(o, .3, 1.02); window(o, (-.65, 1.05, 1.02), math.pi / 2, .42, .5); window(o, (0, 2.5, 1.17), math.pi / 2, .6, .6); window(o, (0, 2.5, -1.17), -math.pi / 2, .6, .6)
window(o, (1.37, 2.5, 0), 0, .5, .6); window(o, (1.22, 1.05, 0), 0, .4, .5)
c = (-1.35, 0, .75)
o.lathe([(.72, 0), (.72, .35), (.62, .4), (.62, 3.6)], 'reboco', W, 12, c)
o.lathe([(.66, 3.45), (.74, 3.55), (.66, 3.65)], 'madeira', BEAM, 12, c)
for k in range(5):
    r0, r1 = 1.0 * (1 - k / 5) ** .9, 1.0 * (1 - (k + 1) / 5) ** .9
    o.lathe([(r0, 3.52 + k * .34), (r0 + .05, 3.58 + k * .34), (max(.04, r1), 3.92 + k * .34)], 'telha', mul(W, .8 + .15 * (k % 2)), 12, c, None, .025)
o.lathe([(.1, 5.2), (.05, 5.35), (0, 5.7)], 'ouro', W, 6, c)
for a in (math.pi, math.pi / 2 + .35): window(o, (c[0] + math.cos(a) * .62, 2.8, c[2] + math.sin(a) * .62), a, .26, .5, False)
chimney(o, .75, -.5, 3.7, 5.0)
o.finish(.7, 1.0, ground=0)

# boia: lanterna de latão com casco de barquinho invertido, vela de cotonete e cristal levitador
o = Obj('boia')
o.tube([(0, -.95, 0), (0, .2, .02), (.05, 1.6, 0), (.02, 3.1, 0)], [.13, .15, .11, .05], 'madeira', BEAM, 7)
o.tube([(-.55, 1.0, 0), (.3, .82, 0), (1.35, 1.05, 0)], [.05, .08, .045], 'madeira', BEAM, 6)
vs, fs, cs = [], [], []; n = 7       # vela latina inflada
for i in range(n + 1):
    for j in range(n + 1):
        u, t = i / n, j / n
        vs.append((.08 + u * 1.2 * (1 - t), lerp(1.05 + .08 * u, 3.0, t), .32 * math.sin(math.pi * min(1, u + .08)) * math.sin(math.pi * (t * .85 + .1)) * (1 - t * .5)))
        cs.append((.72, .55, .38) if j == 0 or i == n else (mul((1, .95, .85), .9 + .1 * (i % 2))))
for i in range(n):
    for j in range(n):
        a = i * (n + 1) + j; fs.append([a, a + 1, a + n + 2, a + n + 1])
o.raw(vs, fs, 'vela', cs)
for s in (-1, 1):       # barbatanas como as dos navios
    o.raw([(.25, .1, s * .1), (-.35, .1, s * .1), (.05, .0, s * .75), (-.5, -.2, s * 1.15)], [[0, 1, 3, 2]], 'vela', [(.3, .72, .72)] * 2 + [(.2, .62, .66)] * 2)
    o.tube([(.27, .1, s * .1), (.07, .02, s * .77), (-.52, -.2, s * 1.18)], [.05, .04, .015], 'ouro', W, 5)
o.lathe([(.1, -.72), (.17, -.82), (.12, -.9), (.62, -1.18), (.66, -1.26), (.5, -1.28)][::-1], 'ouro', W, 8)
o.lathe([(.3, -2.1), (.4, -1.9), (.43, -1.6), (.38, -1.28)], 'brilho', W, 8)
for k in range(8):
    a = TAU * (k + .5) / 8; f = lambda r, y: V((math.cos(a) * r, y, math.sin(a) * r))
    o.tube([f(.33, -2.15), f(.45, -1.9), f(.48, -1.6), f(.43, -1.25)], .035, 'ouro', W, 4)
o.lathe([(0, -2.62), (.07, -2.5), (.05, -2.38), (.36, -2.26), (.42, -2.16), (.36, -2.08), (0, -2.08)], 'ouro', W, 8)
o.finish(.5, .8)

# ---------------- árvores ----------------
def tree(name, blobs, trunk, greens, leaves, size):
    """Copa: massas arredondadas (núcleo escuro) cobertas de folhas grandes voltadas para fora; luz de cima para baixo."""
    o = Obj(name)
    for pts, rad in trunk: o.tube(pts, rad, 'tronco', W, 7)
    y0 = min(c[1] - r for c, r in blobs); y1 = max(c[1] + r for c, r in blobs)
    def shade(p, n): return mix(greens[0], greens[1], smooth(0, 1, (p.y - y0) / (y1 - y0) * .55 + .45 * (n.y * .5 + .5)))
    me = blob([(c, (r, r * .82, r), None) for c, r in blobs], .22, 4, 420)
    o.mesh(me, 'folha', lambda p, n: mul(shade(p, n), .72))
    faces = [(p.center.copy(), p.normal.copy()) for p in me.polygons]
    for c, n in random.choices(faces, [p.area * (1.6 if p.normal.y > -.2 else .5) for p in me.polygons], k=leaves):
        c = c + V([random.uniform(-.14, .14) for _ in range(3)])
        d = (n * .55 + V([random.gauss(0, .55) for _ in range(3)]) + V((0, -.25, 0)))
        t = d - n * d.dot(n) * .55
        s = size * random.uniform(.75, 1.3); g = var2(shade(c, n))
        side = t.cross(n).normalized(); t = t.normalized()
        b = c - t * s * .4 + n * .03
        o.raw([b, b + (t * .5 + side * .34) * s + n * .05, b + t * s - n * .08 * s, b + (t * .5 - side * .34) * s + n * .05], [[0, 1, 2, 3]], 'folha', [mul(g, .8), g, mul(g, 1.15), g])
    ob = o.finish(.45, 1.2, 14, 180)
def var2(c): k = random.uniform(.82, 1.18); return (min(1, c[0] * k * random.uniform(.92, 1.12)), min(1, c[1] * k), c[2] * k)

tree('arvore_a', [((0, 3.3, 0), 1.3), ((1.0, 2.9, .3), .9), ((-.95, 3.0, .45), .95), ((.2, 2.8, -1.0), .9), ((.15, 4.2, .1), .85)],
     [([(0, -.3, 0), (.08, .9, .04), (-.04, 1.8, 0), (0, 3, 0)], [.36, .23, .19, .1]), ([(0, 1.5, 0), (.6, 2.2, .2), (.95, 2.8, .3)], [.13, .1, .05]), ([(0, 1.7, 0), (-.5, 2.3, .3), (-.9, 2.9, .4)], [.12, .09, .05])],
     ((.1, .26, .12), (.52, .7, .22)), 420, .46)
tree('arvore_b', [((.35, 2.5, 0), 1.05), ((-.7, 3.2, .1), 1.0), ((.9, 3.5, -.35), .8), ((.1, 2.4, .9), .75)],
     [([(0, -.3, 0), (-.15, .8, 0), (.1, 1.6, .05), (.2, 2.4, 0)], [.32, .21, .17, .1]), ([(0, 1.3, 0), (-.45, 2.2, .05), (-.7, 3, .1)], [.13, .1, .05]), ([(.15, 1.9, 0), (.6, 2.8, -.2), (.9, 3.3, -.3)], [.1, .08, .04])],
     ((.1, .3, .19), (.6, .74, .3)), 360, .44)

o = Obj('pinheiro')
o.tube([(0, -.3, 0), (.03, 2.5, 0), (0, 5.4, 0)], [.27, .16, .04], 'tronco', W, 7)
for k in range(9):       # saias de galhos caídos
    t = k / 8; y = lerp(1.0, 5.0, t); r = lerp(1.6, .35, t ** .85); n = int(lerp(13, 6, t))
    for i in range(n):
        a = TAU * (i + .5 * (k % 2) + random.uniform(-.15, .15)) / n
        g = var2(mix((.08, .27, .19), (.26, .5, .28), t))
        o.feather((0, y + .32, 0), (math.cos(a), -.32, math.sin(a)), (0, 1, 0), r * random.uniform(.88, 1.12), r * .62, 'folha', mul(g, .55), mul(g, 1.2), .22, .5, 4)
o.lathe([(.2, 5.1), (0, 5.8)], 'folha', (.28, .52, .3), 6)
o.finish(.5, .9, 14, 180)

o = Obj('cristal')      # cacho de cristais, ponta para +Y
for x, z, r, h, a, b in [(0, 0, .42, 2.4, 0, 0), (.35, .15, .27, 1.6, .15, -.4), (-.3, .2, .24, 1.35, .3, .4), (.05, -.35, .22, 1.1, -.45, 0), (-.35, -.2, .16, .8, -.3, .6)]:
    o.crystal((x, 0, z), r, h, 'cristal', rot(x=a, z=b))
o.finish(.35, .8)
export('cenario.glb')
