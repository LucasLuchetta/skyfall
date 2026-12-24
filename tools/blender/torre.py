"""Torre de vigia: nós torre, canhao (pivô na plataforma), bandeira (pivô no mastro) e ruina."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
reset(); random.seed(7)
W = (1, 1, 1)
def stone():
    k = random.uniform(.74, 1.0)
    return mix(mul((1, .97, .9), k), mul((.86, .93, 1), k), random.random() ** 2)
def polar(r, y, a): return V((math.cos(a) * r, y, math.sin(a) * r))

def base(o):
    for ring, (r, y, n, s) in enumerate([(4.05, .35, 15, 1.0), (3.5, 1.0, 13, .85)]):
        for i in range(n):
            a = TAU * (i + .5 * ring) / n
            o.box(polar(r - .35, y, a), (1.3 * s, .8, TAU * r / n * .96), 'pedra', stone(), rot(y=-a), .12, .05, .95)
    o.lathe([(3.3, 0), (3.3, 1.2), (0, 1.25)], 'pedra', (.8, .8, .8))

def courses(o, y0, y1, rad, keep=lambda a, y: True):
    """Pedras salientes espalhadas sobre o fuste, em fiadas."""
    y, k = y0, 0
    while y < y1:
        n = 14
        for i in range(n):
            a = TAU * (i + .5 * (k % 2)) / n
            if random.random() < .66 and keep(a, y):
                r = rad(y)
                o.box(polar(r - .08, y, a), (.38, .48, TAU * r / n * .9), 'pedra', stone(), rot(y=-a), .08, .025)
        y += .56; k += 1

rad = lambda y: lerp(2.75, 2.28, smooth(1.0, 6.5, y))
o = Obj('torre')
base(o)
o.lathe([(rad(y), y) for y in [1.1, 2, 3, 4, 5, 6, 7, 8, 9.2]], 'pedra', (.93, .92, .9), 24)
wins = [TAU * k / 3 + .5 for k in range(3)]
door = math.pi / 2 + .1
def free(a, y):
    near = lambda b, w: abs((a - b + math.pi) % TAU - math.pi) < w
    return not (any(near(w, .38) for w in wins) and 3.2 < y < 5.9) and not (near(door, .45) and y < 4)
courses(o, 1.5, 6.0, rad, free)
# contrafortes
for k in range(4):
    a = TAU * k / 4 + .95
    o.box(polar(2.95, 2.1, a), (1.1, 2.6, .8), 'pedra', stone(), rot(y=-a), .1, .03, .72)
    o.box(polar(2.72, 3.5, a), (.8, .3, .95), 'pedra', (1, .97, .9), rot(y=-a), .07)
# porta em arco
R = rot(y=-door)
o.box(polar(2.62, 2.1, door), (.3, 1.9, 1.1), 'madeira', (.75, .6, .5), R, .05)
for s in (-1, 1):
    o.box(polar(2.72, 2.0, door) + R @ V((0, 0, s * .72)), (.5, 1.9, .32), 'pedra', (1, .96, .88), R, .06)
for k in range(5):
    t = math.pi * (k + .5) / 5
    o.box(polar(2.66, 2.95, door) + R @ V((0, math.sin(t) * .62, math.cos(t) * .72)), (.5, .34, .42), 'pedra', (1, .96, .88), R @ rot(x=math.pi/2 - t), .05)
for y in (1.6, 2.5):
    o.box(polar(2.8, y, door), (.05, .1, 1.05), 'ferro', W, R, .01)
for k, r in enumerate((3.6, 4.2, 4.8)):
    o.box(polar(r, .95 - k * .32, door), (.75, .34, 1.7 + k * .25), 'pedra', stone(), R, .07, .02)
# janelas acesas com moldura
for a in wins:
    R = rot(y=-a); q = rad(4.5)
    o.box(polar(q, 4.5, a), (.12, 1.25, .56), 'brilho', W, R, .02)
    for s in (-1, 1):
        o.box(polar(q + .05, 4.5, a) + R @ V((0, 0, s * .4)), (.34, 1.35, .22), 'pedra', (1, .96, .88), R, .05)
    o.box(polar(q + .08, 3.75, a), (.5, .2, 1.15), 'pedra', (1, .96, .88), R, .05)
    o.box(polar(q + .08, 5.27, a), (.46, .3, 1.05), 'pedra', (1, .96, .88), R, .07, 0, .8)
    o.box(polar(q + .09, 4.5, a), (.05, 1.25, .06), 'ferro', W, R, 0)
    o.box(polar(q + .09, 4.55, a), (.05, .06, .56), 'ferro', W, R, 0)
# faixa do time entre dois frisos dourados com rebites
o.lathe([(2.34, 6.3), (2.52, 6.35), (2.56, 6.8), (2.52, 7.25), (2.34, 7.3)], 'time', W, 28)
for y in (6.25, 7.35):
    o.lathe([(2.3, y - .13), (2.6, y - .1), (2.68, y), (2.6, y + .1), (2.3, y + .13)], 'ouro', W, 28)
for k in range(14):
    p = polar(2.6, 6.8, TAU * k / 14)
    o.lathe([(.13, -.06), (.1, .06), (0, .1)], 'ouro', W, 6, p, rot(y=-TAU * k / 14) @ rot(z=-math.pi / 2))
# mísulas e coroa
for k in range(16):
    a = TAU * k / 16; R = rot(y=-a)
    o.box(polar(2.55, 8.35, a), (.55, .45, .42), 'pedra', stone(), R, .06)
    o.box(polar(2.8, 8.8, a), (1.0, .5, .42), 'pedra', stone(), R, .06)
o.lathe([(2.3, 8.9), (3.3, 9.0), (3.42, 9.1), (3.42, 9.35), (3.3, 9.45), (3.3, 10.15), (2.75, 10.15), (2.75, 9.9)], 'pedra', (.95, .93, .9), 28)
o.lathe([(2.8, 10.05), (0, 10.1)], 'madeira', (.9, .8, .7), 24)
for k in range(11):
    a = TAU * k / 11; R = rot(y=-a)
    o.box(polar(3.03, 10.6, a), (.62, .95, 1.05), 'pedra', stone(), R, .08, .025, .96)
    o.box(polar(3.03, 11.12, a), (.82, .2, 1.22), 'pedra', (1, .97, .9), R, .07)
# guaritas penduradas com telhado do time, como as cúpulas dos navios
for a in (2.35, -.75):
    c = polar(3.45, 0, a)
    o.lathe([(0, 5.6), (.25, 5.75), (.5, 6.3), (.95, 7.0), (.95, 9.1)], 'pedra', (.98, .95, .9), 14, c)
    o.lathe([(1.0, 7.0), (1.12, 7.08), (1.0, 7.18)], 'ouro', W, 14, c)
    for s in (-.8, 0, .8):
        p = c + polar(.95, 8.1, a + s)
        o.box(p, (.1, .8, .34), 'brilho', W, rot(y=-(a + s)), .02)
        o.box(p - V((0, .47, 0)), (.24, .13, .5), 'pedra', (1, .96, .88), rot(y=-(a + s)), .03)
    n = 6      # fiadas de telha sobrepostas
    for k in range(n):
        r0, r1 = 1.4 * (1 - k / n) ** .85, 1.4 * (1 - (k + 1) / n) ** .85
        y = 9.05 + k * .42
        o.lathe([(r0 + .02, y - .07), (r0 + .07, y), (max(r1, .06), y + .44)], 'telha_time', mul(W, .86 + .14 * (k % 2)), 14, c, None, .02)
    o.lathe([(.16, 11.45), (.2, 11.6), (.07, 11.75), (.15, 11.9), (0, 12.35)], 'ouro', W, 8, c)
# estandartes com dobras, varão e franja
for a in (.95, math.pi + .75):
    R = rot(y=-a); vs, cs, fs = [], [], []
    nx, ny = 8, 7
    for j in range(ny + 1):
        for i in range(nx + 1):
            u, t = i / nx - .5, j / ny
            tail = .55 * (1 - abs(u) * 2) * smooth(.8, 1, t)
            fold = .09 * math.sin(u * 15 + 1) * (.35 + t)
            vs.append(polar(2.85, 6.1, a) + R @ V((fold + .1 * t, -3.0 * t + tail, u * 1.5)))
            edge = abs(u) > .42 or t > .9
            cs.append((1, 1, 1) if not edge else (.55, .55, .55))
    for j in range(ny):
        for i in range(nx):
            q = j * (nx + 1) + i
            fs.append([q, q + 1, q + nx + 2, q + nx + 1])
    o.raw(vs, fs, 'tecido_time', cs)
    p = polar(2.88, 6.12, a)
    o.tube([p + R @ V((0, 0, -.95)), p + R @ V((0, 0, .95))], .07, 'ouro', W, 6)
    o.lathe([(0, -.05), (.38, 0), (.3, .09), (0, .12)], 'ouro', W, 6, polar(3.02, 5.0, a), R @ rot(z=-math.pi / 2))
# mastro e cristais de energia na base
o.tube([(1.95, 9.9, 1.95), (1.95, 14.3, 1.95)], [.12, .07], 'madeira', (.8, .65, .5), 7)
o.lathe([(.14, 14.25), (.18, 14.4), (0, 14.7)], 'ouro', W, 8, (1.95, 0, 1.95))
for x, z, r, h, tx, tz in [(3.75, -1.6, .5, 2.7, .1, -.28), (3.25, -2.35, .33, 1.8, -.35, -.1), (4.25, -1.0, .28, 1.4, .3, -.5),
                           (-3.7, 1.7, .42, 2.1, 0, .3), (-4.1, 1.0, .25, 1.2, -.3, .5)]:
    o.crystal((x, .35, z), r, h, 'cristal_time', rot(x=tx, z=tz))
o.finish(.8, 2.2, ground=0)

# canhão: aponta para -Z, pivô em (0, 10.1, 0) da torre
o = Obj('canhao')
o.lathe([(1.35, 0), (1.35, .16), (1.2, .22), (0, .22)], 'ferro', (1, 1, 1), 20)
for s in (-1, 1):
    pts = [(-1.0, .25), (1.35, .25), (1.35, .75), (.75, .8), (.7, 1.15), (.1, 1.2), (-.95, 1.55), (-1.2, 1.2)]
    n = len(pts)      # talabardão em degraus
    vs = [(s * .62 + dx, y, z) for dx in (-.13, .13) for z, y in pts]
    o.raw(vs, [list(range(n)), list(range(n, 2 * n))[::-1]] + [[i, i + n, (i + 1) % n + n, (i + 1) % n] for i in range(n)], 'madeira', (.95, .72, .55))
    for z in (-.7, .85):
        q = rot(z=-s * math.pi / 2)
        o.lathe([(0, 0), (.44, 0), (.48, .05), (.48, .19), (.4, .24), (.16, .2), (.14, .3), (0, .32)], 'madeira', (.75, .55, .42), 14, (s * .78, .46, z), q)
        o.lathe([(.49, .06), (.51, .12), (.49, .18)], 'ferro', W, 14, (s * .78, .46, z), q)
o.box((0, .5, .2), (1.2, .25, 1.6), 'madeira', (.8, .6, .45), None, .04)
R = rot(x=-math.pi / 2 + .12)
prof = [(0, -1.42), (.12, -1.38), (.17, -1.25), (.08, -1.12), (.2, -1.08), (.5, -.95), (.56, -.8), (.52, -.7), (.52, .2), (.46, .28), (.42, 1.2), (.36, 2.3),
        (.34, 2.7), (.44, 2.85), (.5, 2.98), (.44, 3.1), (.3, 3.12), (.27, 3.05), (.25, 2.2), (0, 2.2)]
o.lathe(prof, 'ferro', W, 18, (0, 1.42, -.2), R)
for y, r in ((-.72, .56), (.24, .52), (1.25, .455), (2.68, .39)):
    o.lathe([(r - .04, y - .1), (r + .04, y - .06), (r + .04, y + .06), (r - .04, y + .1)], 'ouro', W, 18, (0, 1.42, -.2), R)
o.tube([(-.95, 1.42, -.25), (.95, 1.42, -.25)], .13, 'ferro', W, 8)
for p in [(1.75, .2, .9), (2.05, .2, .55), (1.68, .2, .42), (1.83, .5, .63)]:
    o.lathe([(0, -.2), (.14, -.14), (.2, 0), (.14, .14), (0, .2)], 'ferro', W, 8, p)
o.finish(.7, 1.2, ground=0)

# bandeira em rabo de andorinha, sai para +X
o = Obj('bandeira'); vs, fs, cs = [], [], []
nx, ny = 12, 4
for i in range(nx + 1):
    for j in range(ny + 1):
        u, v = i / nx, j / ny - .5
        vs.append((u * 2.9 - (1 - abs(v) * 2) * .7 * smooth(.55, 1, u), v * lerp(1.5, 1.0, u), math.sin(u * 7) * .2 * u))
        cs.append((.55, .55, .55) if abs(v) > .4 or u < .08 else W)
for i in range(nx):
    for j in range(ny):
        q = i * (ny + 1) + j
        fs.append([q, q + 1, q + ny + 2, q + ny + 1])
o.raw(vs, fs, 'tecido_time', cs)
o.finish(0)

# ruína: fuste partido, blocos caídos, vigas e cristais apagados
random.seed(21)
o = Obj('ruina'); base(o)
n = 20; top = [2.2 + 1.7 * math.sin(i * .9) * math.sin(i * .37 + 1) + random.uniform(-.35, .5) for i in range(n)]
vs, fs = [], []
for i in range(n):
    a = TAU * i / n
    vs += [polar(2.72, 1, a), polar(2.6, 1.2 + top[i], a), polar(2.0, 1.1 + top[i], a), polar(2.0, 1, a)]
for i in range(n):
    for k in range(3):
        a, b = i * 4 + k, ((i + 1) % n) * 4 + k
        fs.append([a, a + 1, b + 1, b])
o.raw(vs, fs, 'pedra', [mul(W, .95 if k % 4 < 2 else .55) for k in range(len(vs))])
for k in range(30):
    a, r = random.random() * TAU, random.choice([random.uniform(0, 1.8), random.uniform(3.4, 5.4)])
    s = random.uniform(.45, 1.15)
    o.box(polar(r, (1.3 if r < 2 else .15) + s * .25, a), (s, s * .7, s * 1.2), 'pedra', mul(stone(), .85), rot(*[random.uniform(-.6, .6) for _ in range(3)]), .1, .06)
for a, t in ((.4, .7), (2.2, .9), (4.0, .55)):
    o.box(polar(1.8, 2.3, a), (3.6, .28, .28), 'madeira', (.45, .33, .26), rot(y=-a, z=-t), .04)
o.lathe(prof, 'ferro', (.8, .8, .8), 14, (3.6, .75, 1.6), rot(y=.7) @ rot(z=1.45))
o.crystal((3.3, .5, -2.2), .45, 1.3, 'cristal_apagado', rot(z=-.9))
o.crystal((-3.2, .5, 1.9), .35, 1.0, 'cristal_apagado', rot(z=.8))
o.finish(.8, 2.0, ground=0)
export('torre.glb')
