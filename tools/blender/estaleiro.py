"""Peças de navio usadas por navios.py e barquinhos.py: casco, canhão, mastro, verga, nadadeira, janelas."""
from lib import *
W = (1, 1, 1); BEAM = (.62, .42, .3); DECK = (.95, .74, .54)

class Hull:
    """Casco paramétrico. u: popa 0 → proa 1; v: borda 0 → quilha 1; s: lado."""
    def __init__(h, L, B, D, x0, stern=.82, sheer=(.9, 1.1), bow=1.0):
        h.L, h.B, h.D, h.x0, h.stern, h.sh, h.bow = L, B, D, x0, stern, sheer, bow
    def top(h, u): return h.sh[0] * max(0, 1 - u / .4) ** 2 + h.sh[1] * max(0, (u - .5) / .5) ** 2
    def w(h, u): return h.B * (h.stern + (1 - h.stern) * smooth(0, .35, u)) * (1 - max(0, (u - .45) / .55) ** 2.6 * .97)
    def p(h, u, v, s, out=0.0):
        a = v * math.pi / 2
        dep = (h.D + h.top(u)) * (1 - .45 * max(0, (u - .6) / .4) ** 2 - .15 * max(0, .25 - u) / .25)
        w = (h.w(u) + out) * max(.0, math.cos(a)) ** .62 * (1 + .1 * math.sin(v * math.pi))
        x = h.x0 + h.L * u + h.bow * (1 - v) ** 1.5 * smooth(.6, 1, u) - .5 * v * (1 - smooth(0, .25, u))
        return V((x, h.top(u) - dep * math.sin(a) ** 1.15 - out * math.sin(a), s * w))

def oriented(o, vs, fs, mat, cols, ref):
    """Vira cada face para longe (ou, com ref callable, na direção dada) antes de criar."""
    out = []
    for f in fs:
        a, b, c = (V(vs[f[i]]) for i in (0, 1, 2))
        n = (b - a).cross(c - a)
        m = sum((V(vs[i]) for i in f), V()) / len(f)
        d = ref(m) if callable(ref) else m - V(ref)
        out.append(f if n.dot(d) >= 0 else f[::-1])
    o.raw(vs, out, mat, cols)

def grid(o, rows, mat, cols, ref):
    n = len(rows[0]); vs = [p for r in rows for p in r]
    oriented(o, vs, [[i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j] for i in range(len(rows) - 1) for j in range(n - 1)], mat, cols, ref)

def hull(o, h, light, dark, bands=(1, 2), n=22, strakes=9, deck=-.5, ribs=17, mat='casco', hole=None, wood=(1, 1, 1), grime=0.0):
    tint = lambda c: tuple(x * y for x, y in zip(c, wood))
    us = [i / n for i in range(n + 1)]
    away = lambda m: V((0, -.25, m.z))
    for s in (-1, 1):
        for k in range(strakes):
            v0, v1 = (k / strakes) ** .92, ((k + 1) / strakes) ** .92
            band = k in bands
            c = W if band and not grime else (mul(W, random.uniform(1 - grime, 1)) if band else None) or mul(mix(light, dark, k / strakes), random.uniform(.88, 1.08))
            rows = [[h.p(u, v0, s, .0) for u in us], [h.p(u, v1, s, .055) for u in us], [h.p(u, v1, s, -.02) for u in us]]
            for a, b in (hole(k, s, n) if hole else [(0, n)]): grid(o, [r[a:b + 1] for r in rows], 'time' if band else mat, [mul(c, random.uniform(.94 - grime, 1.05)) for _ in us[a:b + 1]] * 2 + [mul(c, .5)] * (b + 1 - a), away)
        for v, r in ((0, .1), (bands[0] / strakes * .97, .055), (((bands[-1] + 1) / strakes) ** .92, .065)):
            o.tube([h.p(u, v, s, .05) for u in us], r, 'ouro' if v else 'madeira', W if v else tint(BEAM), 6)
        # parede interna, trincaniz e convés em tábuas
        inn = lambda u, y: V((h.p(u, 0, s).x - .1 * u, y, s * max(.02, h.w(u) - .13)))
        grid(o, [[inn(u, h.top(u)) for u in us], [inn(u, h.top(u) * .75 + deck) for u in us]], 'madeira', mul(tint(DECK), .7), lambda m: V((0, 0, -m.z)))
        pl = 5
        for j in range(pl):
            a, b = j / pl, (j + .94) / pl
            rows = [[V((inn(u, 0).x, h.top(u) * .75 + deck, inn(u, 0).z * t)) for u in us] for t in (a, b)]
            grid(o, rows, 'madeira', mul(tint(DECK), random.uniform(.8, 1.08)), lambda m: V((0, 1, 0)))
        grid(o, [[V((inn(u, 0).x, h.top(u) * .75 + deck - .04, inn(u, 0).z * t)) for u in us] for t in (0, 1.03)], 'madeira', mul(tint(DECK), .28), lambda m: V((0, 1, 0)))      # fundo escuro: sem céu nas frestas
        for u in [i / ribs for i in range(1, ribs)]:     # cavernas por dentro
            q = inn(u, h.top(u)); o.box(q + V((0, -.22, -s * .04)), (.1, .5, .1), 'madeira', tint(BEAM), None, .015)
    # espelho de popa e quilha
    ring = [h.p(0, k / 10, 1) for k in range(11)] + [h.p(0, 1 - k / 10, -1) for k in range(1, 11)]
    m = sum(ring, V()) / len(ring)
    oriented(o, ring + [m], [[i, i + 1, len(ring)] for i in range(len(ring) - 1)] + [[len(ring) - 1, 0, len(ring)]], mat, mul(dark, .9), lambda q: V((-1, 0, 0)))
    keel = [h.p(u, 1, 1) + V((0, -.08, 0)) for u in us] + [h.p(1, v, 0) + V((.06, 0, 0)) for v in (.75, .5, .25, 0)]
    o.tube(keel, .13, 'madeira', tint(BEAM), 6)

def gun(o, h, u, s, y=-.35, sc=1.0):
    c = V((h.p(u, .28, s).x, h.top(u) + y, h.p(u, .28, s, .06).z)); R = rot(x=s * math.pi / 2)
    o.box(c, (.62 * sc, .56 * sc, .1), 'ouro', W, None, .04); o.box(c + V((0, 0, s * .03)), (.44 * sc, .4 * sc, .1), 'ferro', (.3, .3, .3), None, .02)
    o.box(c + V((0, .42 * sc, s * .2)), (.6 * sc, .07, .42), 'time', W, rot(x=-s * .45), .02)
    o.lathe([(q * sc, y * sc) for q, y in ((.15, -.2), (.13, .55), (.18, .62), (.18, .74), (.1, .75), (.09, .5), (0, .5))], 'ferro', W, 10, c, R)
    o.lathe([(.14 * sc, .28 * sc), (.18 * sc, .33 * sc), (.14 * sc, .38 * sc)], 'ouro', W, 10, c, R)

def lantern(o, p, k=1.0):
    p = V(p)
    o.tube([p + V((0, .75 * k, 0)), p + V((0, .3 * k, 0))], .05 * k, 'ferro', W, 5)
    o.lathe([(.3 * k, .1 * k), (.36 * k, .16 * k), (.12 * k, .36 * k), (0, .4 * k)], 'ouro', W, 8, p)
    o.crystal(p + V((0, .12 * k, 0)), .25 * k, 1.05 * k, 'cristal', rot(x=math.pi))
    for i in range(6):
        a = TAU * i / 6; f = lambda r, y: p + V((math.cos(a) * r * k, y * k, math.sin(a) * r * k))
        o.tube([f(.33, .12), f(.37, -.3), f(.22, -.68)], .03 * k, 'ouro', W, 4)
    o.lathe([(.2 * k, -.74 * k), (.25 * k, -.68 * k), (.2 * k, -.62 * k)], 'ouro', W, 8, p)

def mast(o, x, y0, y1, r, nest=None):
    o.tube([(x, y0, 0), (x, lerp(y0, y1, .6), 0), (x, y1, 0)], [r, r * .8, r * .45], 'madeira', BEAM, 9)
    for t in (.12, .3, .52): o.lathe([(r * .9, -.06), (r * 1.15, 0), (r * .9, .06)], 'ferro', W, 9, (x, lerp(y0, y1, t), 0))
    o.lathe([(r * .7, -.04), (r * .85, .06), (0, .24)], 'ouro', W, 8, (x, y1, 0))
    if nest:
        o.lathe([(r, nest - .28), (.5, nest), (.58, nest + .34), (.5, nest + .34), (.44, nest + .05), (r, nest + .05)], 'madeira', DECK, 12, (x, 0, 0))
        o.lathe([(.55, nest + .3), (.62, nest + .36), (.52, nest + .4)], 'ouro', W, 12, (x, 0, 0))

def yard(o, x, y, w, r=.085):
    o.tube([(x, y - .05, -w / 2), (x + .03, y, 0), (x, y - .05, w / 2)], [r * .55, r, r * .55], 'madeira', BEAM, 7)
    for s in (-1, 1): o.lathe([(r * .8, 0), (r * .9, .1), (0, .16)], 'ouro', W, 6, (x, y - .05, s * w / 2), rot(x=s * math.pi / 2))
    o.box((x - .1, y, 0), (.3, .22, .26), 'ferro', W, None, .04)

def shroud(o, top, h, u0, u1, s, n=3, rungs=6):
    """Enxárcia: cabos do mastro à borda com degraus."""
    top = V(top); f = [h.p(lerp(u0, u1, i / (n - 1)), 0, s, .08) for i in range(n)]
    for q in f: o.tube([top, q], .03, 'corda', W, 4, False)
    for k in range(1, rungs + 1):
        t = k / (rungs + 1) * .85 + .15
        o.tube([top.lerp(f[0], t), top.lerp(f[-1], t)], .022, 'corda', W, 3, False)

def rail(o, h, u0, u1, n, ht=.42):
    for s in (-1, 1):
        pts = [h.p(lerp(u0, u1, i / n), 0, s) for i in range(n + 1)]
        for q in pts: o.lathe([(.05, 0), (.075, ht * .35), (.04, ht * .6), (.055, ht)], 'madeira', DECK, 6, q)
        o.tube([q + V((0, ht, 0)) for q in pts], .075, 'ouro', W, 6)

def fin(name, span, ch):
    """Nadadeira: membrana do time recortada entre nervuras douradas em leque."""
    o = Obj(name)
    lead = [V((.35 * ch * math.sin(t * 2.2) - ch * .55 * t ** 2, -.18 * span * t ** 1.6, span * t)) for t in (0, .2, .4, .6, .8, 1)]
    o.tube(lead, [.16, .15, .12, .1, .07, .03], 'ouro', W, 7)
    n = 5; root = V((-.35 * ch, -.05, .08)); ribs = []
    for k in range(n):
        t = k / (n - 1); a = lead[int(round(lerp(0, 4, t)))]
        e = V((-ch * lerp(.95, 1.12, t), -.12 * span * t - .1, span * lerp(.12, .86, t)))
        rib = [a.lerp(e, q) + V((0, .13 * math.sin(q * math.pi), 0)) for q in (0, .25, .5, .75, 1)]
        ribs.append(rib); o.tube(rib, [.09, .075, .06, .045, .02], 'ouro', W, 5)
    ribs.append([lead[5]] * 5)
    for A, B in zip(ribs, ribs[1:]):
        rows = []
        for j in range(5):
            t = j / 4; r = []
            for q in range(5):
                f = q / 4
                m = A[q].lerp(B[q], t); sag = math.sin(t * math.pi)
                r.append(m + V((sag * f * .28 * ch * .5, -.07 * sag, 0)))
            rows.append(r)
        cols = [mul(W, lerp(1, .62, q / 4) if 0 < j < 4 else .7) for j in range(5) for q in range(5)]
        grid(o, rows, 'time', cols, lambda m: V((0, 1, 0)))
    o.lathe([(0, -.16), (.24, -.12), (.3, 0), (.24, .12), (0, .16)], 'ouro', W, 10, (0, 0, 0))
    o.finish(.35, .5, 14, 50)

def windows(o, c, r, y, n, w, ht, skip=lambda a: False):
    for i in range(n):
        a = TAU * (i + .5) / n
        if skip(a): continue
        R = rot(y=-a); p = V(c) + V((math.cos(a) * r, y, math.sin(a) * r))
        o.box(p, (.08, ht, w), 'brilho', W, R, .01)
        for s in (-1, 1): o.box(p + R @ V((.03, 0, s * (w / 2 + .04))), (.13, ht + .12, .09), 'ouro', W, R, .02)
        for s in (-1, 1): o.box(p + R @ V((.03, s * (ht / 2 + .03), 0)), (.13, .08, w + .16), 'ouro', W, R, .02)
        o.box(p + R @ V((.04, 0, 0)), (.05, ht, .04), 'madeira', BEAM, R, 0); o.box(p + R @ V((.04, .02, 0)), (.05, .04, w), 'madeira', BEAM, R, 0)

def figurehead(o, p, k=1.0):
    p = V(p)
    o.tube([p + V((-.5, -.35, 0)) * k, p + V((.05, -.1, 0)) * k, p + V((.35, .25, 0)) * k, p + V((.2, .55, 0)) * k, p + V((-.05, .45, 0)) * k, p + V((.02, .28, 0)) * k], [x * k for x in (.2, .19, .15, .11, .08, .04)], 'ouro', W, 8)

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
def swirl(o, h, u, v, s, k, mat='ouro', r=.04, flip=1):
    """Voluta entalhada no casco."""
    pts = []
    for i in range(17):
        t = i / 16; a = t * 5.2; q = k * (1 - t * .85); pts.append(h.p(u + flip * (math.cos(a) * q - k) / h.L, min(1, max(0, v - math.sin(a) * q * .5)), s, .09))
    o.tube(pts, [r * (1 - .5 * i / 16) for i in range(17)], mat, W, 5)
    o.tube([h.p(u + flip * (i / 6 * k * 1.7) / h.L, min(1, v + .1 * k * math.sin(i / 6 * 3)), s, .08) for i in range(7)], [r * .9, r, r, r * .9, r * .7, r * .4, .01], mat, W, 5)
def rivets(o, pts, n=(0, 1, 0), r=.05, mat='ferro', col=(1.0, .95, .9)):
    R = V((0, 1, 0)).rotation_difference(V(n)).to_matrix()
    for q in pts: o.lathe([(r, -.02), (r * .8, r * .55), (0, r * .8)], mat, col, 6, q, R)
def line(a, b, n): return [V(a).lerp(V(b), i / (n - 1)) for i in range(n)]
def barrel(o, p, k=1.0, col=DECK):
    o.lathe([(0, 0), (.2 * k, 0), (.27 * k, .28 * k), (.2 * k, .56 * k), (.17 * k, .56 * k), (0, .53 * k)], 'madeira', col, 10, p)
    for y in (.12, .44): o.lathe([(.24 * k, (y - .03) * k), (.27 * k, y * k), (.24 * k, (y + .03) * k)], 'ferro', W, 10, p)
def coil(o, p, r=.26):
    for i in range(3): o.tube([V(p) + V((math.cos(a) * (r - i * .03), .05 + i * .07, math.sin(a) * (r - i * .03))) for a in [TAU * k / 12 for k in range(13)]], .04, 'corda', (1, .95, .85), 5, False)

def ancora(o, p, k=1.0, s=1):
    """Âncora de ferro pendurada no costado, com argola dourada."""
    p = V(p); f = lambda x, y, z=0: p + V((x * k, y * k, z * k + s * .06))
    o.tube([f(0, .75), f(0, -.6)], .06 * k, 'ferro', W, 7); o.tube([f(-.3, .55), f(.3, .55)], .05 * k, 'madeira', BEAM, 6)
    o.tube([f(-.5, -.18), f(-.36, -.48), f(0, -.66), f(.36, -.48), f(.5, -.18)], [.03 * k, .07 * k, .09 * k, .07 * k, .03 * k], 'ferro', W, 7)
    for q in (-1, 1): o.box(f(q * .48, -.2), (.2 * k, .2 * k, .06), 'ferro', W, rot(z=q * .7), .02)
    ringat(o, f(0, .86), .12 * k, .03 * k, 'ouro', rot(x=math.pi / 2), 12)
def leao(o, p, k=1.0):
    """Leão coroado rugindo: crânio e mandíbula separados, presas, juba em mechas que ondulam para trás."""
    p = V(p); P = lambda x, y, z: p + V((x, y, z)) * k; E = lambda c, r, m=None: (P(*c), tuple(q * k for q in r), m)
    o.mesh(blob([E((0, .06, 0), (.4, .36, .36)), E((.3, .1, 0), (.34, .17, .2)), E((.52, .07, .09), (.15, .13, .13)), E((.52, .07, -.09), (.15, .13, .13)), E((.24, .27, .15), (.2, .08, .1), rot(z=-.3)), E((.24, .27, -.15), (.2, .08, .1), rot(z=-.3)),
        E((.45, .19, 0), (.26, .08, .09)), E((.08, .0, .27), (.2, .22, .12)), E((.08, .0, -.27), (.2, .22, .12)), E((-.45, -.3, 0), (.6, .55, .4))], .04 * k, 3, 2600), 'ouro', lambda q, n: W)
    o.mesh(blob([E((.18, -.33, 0), (.36, .1, .17), rot(z=-.42)), E((.4, -.44, 0), (.13, .12, .13)), E((-.05, -.2, 0), (.25, .2, .24))], .04 * k, 3, 700), 'ouro', lambda q, n: W)
    o.box(P(.24, -.14, 0), (.5 * k, .16 * k, .24 * k), 'papel', (.45, .2, .2), rot(z=-.25), .05); o.box(P(.3, -.22, 0), (.4 * k, .06 * k, .15 * k), 'papel', (1, .55, .5), rot(z=-.4), .03)
    o.box(P(.66, .17, 0), (.1 * k, .09 * k, .17 * k), 'ferro', (.35, .22, .2), rot(z=.3), .03)
    for s in (-1, 1):
        o.lathe([(0, -.05 * k), (.055 * k, 0), (0, .05 * k)], 'gema_time', W, 7, P(.36, .19, s * .15)); horn(o, P(.55, -.02, s * .1), (.05, -1, 0), (0, 0, 0), .2 * k, .045 * k, 'marfim', W, 3); horn(o, P(.42, -.36, s * .09), (.1, 1, 0), (0, 0, 0), .17 * k, .04 * k, 'marfim', W, 3)
        o.mesh(blob([E((-.1, .38, s * .27), (.08, .15, .11))], .04 * k, 2, 200), 'ouro', lambda q, n: W)
        for i in range(2): stube(o, [P(-.7 + i * .15, -.6 - i * .12, s * .25), P(-.25, -.78 - i * .1, s * .3), P(.05, -.72 - i * .1, s * .28)], [.12 * k, .13 * k, .1 * k], 'ouro', W, 7, 4)
        for i in range(3): horn(o, P(.08, -.76 - (i % 2) * .08, s * .28 + (i - 1) * .06), (1, -.3, 0), (0, -.3, 0), .13 * k, .03 * k, 'marfim', W, 3)
    for r, (x, R0, L, n) in enumerate(((-.02, .36, .42, 14), (-.2, .4, .55, 13), (-.42, .42, .7, 12), (-.66, .38, .8, 10))):
        for i in range(n):
            a = TAU * (i + r * .5) / n; sa, ca = math.sin(a), math.cos(a); q = P(x, .02 + sa * R0, ca * R0 * .95); t = V((0, ca, -sa)); d = V((-.55, sa * .75, ca * .75)); g = V((-.35, -.35, 0)); c = mix((.62, .42, .32), W, .5 + .5 * math.sin(i * 2.4 + r))
            stube(o, [q, q + (d * .4 + t * .1) * L * k, q + (d * .75 - t * .08 + g * .3) * L * k, q + (d * 1.0 + t * .1 + g * .75) * L * k], [.11 * k, .13 * k, .09 * k, .01], 'ouro', c, 6, 3)
    stube(o, [P(.36, -.5, 0), P(.36, -.72, 0), P(.26, -.92, 0)], [.1 * k, .08 * k, .01], 'ouro', W, 6, 3)
    o.lathe([(.24 * k, 0), (.28 * k, .04 * k), (.25 * k, .13 * k), (.3 * k, .18 * k), (.25 * k, .2 * k), (.22 * k, .06 * k)], 'ouro', W, 14, P(-.04, .38, 0), rot(z=.12))
    for i in range(7): a = TAU * i / 7; b = P(-.06 + math.cos(a) * .27, .55 + math.cos(a) * .03, math.sin(a) * .27); horn(o, b, (math.cos(a) * .25, 1, math.sin(a) * .25), (0, 0, 0), .26 * k, .07 * k, 'ouro', W, 3); ball_ = b + V((math.cos(a) * .06, .26, math.sin(a) * .06)) * k; o.lathe([(0, -.045 * k), (.045 * k, 0), (0, .045 * k)], 'gema_time' if i == 0 else 'marfim', W, 6, ball_)
def falcao(o, h, p, k=1.0):
    """Falcão mergulhando: cabeça na proa e asas de penas coladas ao costado."""
    p = V(p); P = lambda x, y, z: p + V((x, y, z)) * k
    o.mesh(blob([(P(0, 0, 0), (.4 * k, .3 * k, .29 * k), None), (P(-.4, -.2, 0), (.55 * k, .36 * k, .34 * k), None), (P(.25, .0, 0), (.2 * k, .17 * k, .18 * k), None)], .05 * k, 4, 1300), 'marfim', lambda q, n: W)
    stube(o, [P(.32, .08, 0), P(.62, .06, 0), P(.76, -.12, 0), P(.7, -.3, 0)], [.17 * k, .13 * k, .075 * k, .01], 'ouro', W, 8, 4)
    for s in (-1, 1):
        ringat(o, P(.18, .08, s * .235), .085 * k, .03 * k, 'ouro', rot(x=math.pi / 2), 10); o.lathe([(0, -.05 * k), (.07 * k, 0), (0, .05 * k)], 'gema_time', W, 7, P(.18, .08, s * .235)); o.box(P(.2, .19, s * .2), (.34 * k, .06 * k, .13 * k), 'ouro', W, rot(z=-.25, x=s * .3), .02)
        def pena(u0, v0, L, v1, wd, out, mat, c):       # pena entalhada: acompanha a curva do casco, com raque alta
            n_ = 9; R_ = [[], [], []]
            for q in range(n_ + 1):
                t = q / n_; w_ = wd * (.45 + .55 * math.sin(min(1, t * 1.7) * math.pi / 2)) * (1 - smooth(.7, 1.02, t) * .95); u = u0 - L * t; v = lerp(v0, v1, t ** .8)
                R_[0].append(h.p(u, max(0, v - w_), s, out)); R_[1].append(h.p(u, v, s, out + .07)); R_[2].append(h.p(u, v + w_, s, out))
            for a, b in ((0, 1), (1, 2)): grid(o, [R_[a], R_[b]], mat, [mul(c, .72 if a == 0 else 1)] * (n_ + 1) + [mul(c, 1 if a == 0 else .72)] * (n_ + 1), lambda m: V((0, 0, m.z)))
            o.tube(R_[1], [.026 * (1 - .8 * q / n_) for q in range(n_ + 1)], 'ouro', W, 4)
        for i in range(6): t = i / 5; pena(.93, .1 + .03 * i, lerp(.34, .17, t), .06 + .1 * i, .05, .1 + .012 * i, 'marfim', W)
        for i in range(5): t = i / 4; pena(.945, .11 + .03 * i, lerp(.19, .1, t), .1 + .09 * i, .045, .19 + .01 * i, 'ouro', (1, .85, .7))
        for i in range(4): t = i / 3; pena(.955, .12 + .03 * i, lerp(.11, .07, t), .13 + .08 * i, .042, .26, 'marfim', W)
    for i in range(5): horn(o, P(-.12 - i * .16, .27 + i * .02, 0), (-1, .55, 0), (0, .1, 0), (.5 + i * .06) * k, .075 * k, 'ouro', W, 4)
def lanterna_popa(o, p, k=1.0):
    p = V(p); o.tube([p + V((0, -.55 * k, 0)), p], .05 * k, 'ferro', W, 6); o.lathe([(.1 * k, 0), (.2 * k, .05 * k), (.2 * k, .1 * k), (.1 * k, .12 * k)], 'ouro', W, 8, p)
    o.lathe([(.12 * k, .1 * k), (.2 * k, .5 * k), (.0, .5 * k)], 'brilho', W, 8, p); o.lathe([(.24 * k, .5 * k), (.26 * k, .56 * k), (.1 * k, .74 * k), (.05 * k, .9 * k), (0, .95 * k)], 'ouro', W, 8, p)
    for i in range(4): a = TAU * i / 4 + .4; o.tube([p + V((math.cos(a) * .15 * k, .1 * k, math.sin(a) * .15 * k)), p + V((math.cos(a) * .23 * k, .52 * k, math.sin(a) * .23 * k))], .022 * k, 'ouro', W, 4)
def costado(o, h, us=(.12, .3, .48, .66), k=.3):
    """Cintas verticais com cabeças de cravo e volutas douradas: quebra a parede lisa do casco."""
    for s in (-1, 1):
        for i in range(12):
            u = .06 + i * .075; o.tube([h.p(u, v, s, .06) for v in (.36, .5, .64, .8, .93)], [.05, .06, .06, .055, .04], 'madeira', mul(BEAM, .85), 5)
        for u in us: swirl(o, h, u, .4, s, k)
