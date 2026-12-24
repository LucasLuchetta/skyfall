"""Monstros da selva e covis. Regra de estilo: silhueta pontuda, corpo escuro, olho em fenda acesa (nunca globo com pupila),
boca aberta com presas e magia acesa por dentro."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
reset(); random.seed(21)
W = (1, 1, 1)
def var(c, k=.12): return mul(c, 1 + random.uniform(-k, k))
def polar(r, y, a): return V((math.cos(a) * r, y, math.sin(a) * r))
def flat(o, n0):
    o.bm.faces.ensure_lookup_table()
    for f in o.bm.faces[n0:]: f.smooth = False
def outward(o, n0):
    o.bm.faces.ensure_lookup_table(); bmesh.ops.recalc_face_normals(o.bm, faces=o.bm.faces[n0:])
def loft(o, secs, mat, colfn, n=14, p=2.3, facet=False):
    """Pele por seções [(centro, meia largura, para cima, para baixo)] ao longo de uma curva no plano XY."""
    vs, cs, fs = [], [], []; n0 = len(o.bm.faces); C = [V(s[0]) for s in secs]
    for k, (c, hw, up, dn) in enumerate(secs):
        t = (C[min(k + 1, len(C) - 1)] - C[max(k - 1, 0)]).normalized(); side = V((0, 0, 1)) if abs(t.z) < .9 else V((1, 0, 0)); u = side.cross(t).normalized(); u = -u if u.y < -.05 else u; side = t.cross(u)
        for i in range(n):
            a = TAU * i / n; ca, sa = math.cos(a), math.sin(a); e = 2 / p
            q = C[k] + side * hw * math.copysign(abs(ca) ** e, ca) + u * (up if sa > 0 else dn) * math.copysign(abs(sa) ** e, sa)
            vs.append(q); cs.append(colfn(k / (len(secs) - 1), sa, q))
    for k in range(len(secs) - 1):
        for i in range(n): fs.append([k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i])
    fs += [list(range(n)), list(range((len(secs) - 1) * n, len(secs) * n))]
    o.raw(vs, fs, mat, cs); outward(o, n0)
    if facet: flat(o, n0)
def spike(o, base, d, L, r, c0, c1, bend=(0, 0, 0), mat='pena', seg=6, facet=True, steps=6):
    base, d = V(base), V(d).normalized(); T = [i / steps for i in range(steps + 1)]; n0 = len(o.bm.faces)
    o.tube([base + d * L * t + V(bend) * t * t for t in T], [r * (1 - t) ** .8 + .006 for t in T], mat, W, seg, True, [mix(c0, c1, t) for t in T])
    if facet: flat(o, n0)
def slit(o, p, fwd, up, out, L, H, mat):
    """Olho em fenda: amêndoa inclinada, canto de dentro baixo (cara de raiva)."""
    p, f, u, w = V(p), V(fwd).normalized(), V(up).normalized(), V(out).normalized()
    q = [p + f * L * .55 - u * H * .55, p + f * L * .1 + u * H * .12, p - f * L * .5 + u * H * .75, p - f * L * .2 - u * H * .25, p + w * H * .3]
    for s in (0, 1): o.raw(q, [([i, (i + 1) % 4, 4] if s else [(i + 1) % 4, i, 4]) for i in range(4)], mat, W)
def rock(o, c, size, col, r=None, mat='pena', jit=.22, sub=1):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1); r = r or rot(random.random() * 6, random.random() * 6, random.random() * 6)
    pts = []
    for v in bm.verts:
        q = v.co * random.uniform(1 - jit, 1 + jit); m = max(abs(q.x), abs(q.y), abs(q.z)); q = q.lerp(q / m * .8, .45)
        pts.append(V(c) + r @ V((q.x * size[0], q.y * size[1], q.z * size[2])))
    bm.verts.index_update(); n0 = len(o.bm.faces)
    o.raw(pts, [[v.index for v in f.verts] for f in bm.faces], mat, [var(col, .16) for _ in pts]); bm.free(); outward(o, n0); flat(o, n0)
def grid(o, rows, mat, cols):
    n = len(rows[0]); o.raw([p for r in rows for p in r], [[i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j] for i in range(len(rows) - 1) for j in range(n - 1)], mat, cols)
def vein(o, pts, r, mat): o.tube(pts, [r * (1 - .7 * i / (len(pts) - 1)) for i in range(len(pts))], mat, W, 5)

# ==================== dragão da tempestade ====================
SC, SC2, BL, HN = (.13, .1, .2), (.26, .17, .4), (.3, .24, .36), (.2, .17, .2)
TIP = (.85, .78, .66)
def dcol(k, sa, q): return var(mix(BL, mix(SC2, SC, smooth(.2, 1, sa)), smooth(-.75, -.2, sa)), .14)
def skull(o, at, s, skin, jaw_open, glow, bone=False, horn=HN, tip=TIP):
    """Cabeça de dragão olhando para +X; serve também como caveira do covil."""
    T = lambda p: V(at) + V(p) * s
    c = (lambda k, sa, q: var((.78, .7, .56), .1)) if bone else skin
    loft(o, [(T(p), w * s, u * s, d * s) for p, w, u, d in [((-.12, 0, 0), .26, .26, .2), ((.12, .06, 0), .38, .27, .16), ((.36, .05, 0), .36, .23, .14), ((.56, -.02, 0), .24, .16, .13), ((.86, -.08, 0), .21, .13, .12), ((1.16, -.1, 0), .2, .15, .12), ((1.34, -.15, 0), .1, .08, .08)]], 'pena', c, 12, 2.8, True)
    r = rot(z=-jaw_open); J = lambda p: T(V((-.02, -.16, 0)) + r @ V(p))
    loft(o, [(J(p), w * s, u * s, d * s) for p, w, u, d in [((0, 0, 0), .27, .06, .15), ((.4, -.02, 0), .22, .04, .12), ((.85, 0, 0), .16, .04, .1), ((1.16, .03, 0), .07, .04, .06)]], 'pena', c, 10, 2.6, True)
    if glow: o.lathe([(0, -.13 * s), (.17 * s, 0), (0, .16 * s)], glow, W, 8, T((.12, -.17, 0)), rot(z=1.4))
    if glow and not bone: vein(o, [J((.05, .06, 0)), J((.45, .06, 0)), J((.8, .1, 0)), J((1.02, .22, 0))], .055 * s, glow)
    tooth = (.95, .9, .8)
    for q in (-1, 1):
        for i in range(8):
            x = 1.2 - i * .115; L = (.3 if i in (0, 3) else .15) * s; spike(o, T((x, -.18, q * (.17 + .035 * max(0, i - 4)))), (.12, -1, q * .12), L, .036 * s, tooth, W, (-.05 * s, 0, 0), steps=3)
            if i < 7: spike(o, J((1.04 - i * .115, .03, q * (.09 + .02 * i))), (.05, 1, q * .1), (.26 if i == 0 else .13) * s, .032 * s, tooth, W, steps=3)
        # crista de chifres: o par maior varre para trás e para cima
        spike(o, T((.02, .2, q * .22)), (-1, .42, q * .34), 1.25 * s, .13 * s, horn, tip, (.1 * s, .5 * s, -.1 * s), seg=7, steps=9)
        spike(o, T((-.02, .06, q * .3)), (-1, .1, q * .55), .85 * s, .09 * s, horn, tip, (0, .22 * s, -.12 * s), steps=7)
        for i in range(3): spike(o, T((.02 - i * .02, -.06 - i * .1, q * (.3 - i * .03))), (-.8, -.25 - i * .2, q * .6), (.42 - i * .08) * s, .06 * s, horn, tip)
        for i in range(3): spike(o, J((.25 + i * .24, -.08, q * .12)), (-.5, -1, q * .4), .2 * s, .04 * s, horn, tip, steps=3)
        # sobrancelha óssea pesada cobrindo o olho
        spike(o, T((.62, .1, q * .2)), (-1, .5, q * .32), .62 * s, .085 * s, mul(horn, 1.3), tip, (0, .1 * s, 0))
        spike(o, T((1.18, .02, q * .09)), (-.3, 1, q * .3), .17 * s, .05 * s, horn, tip, steps=3)
        if bone: o.lathe([(0, -.1 * s), (.11 * s, 0), (0, .1 * s)], glow, W, 7, T((.4, .06, q * .29)))
        else: slit(o, T((.44, .075, q * .345)), (1, -.1, -q * .32), (0, 1, 0), (.3, .2, q), .27 * s, .12 * s, glow)
o = Obj('dragon_corpo'); G = 'brilho_roxo'
spine = [((-1.75, .12, 0), .3, .3, .26), ((-1.2, .24, 0), .5, .44, .4), ((-.6, .26, 0), .54, .46, .42), ((0, .3, 0), .64, .52, .56), ((.55, .42, 0), .7, .54, .66), ((.95, .72, 0), .5, .44, .52), ((1.22, 1.12, 0), .34, .32, .36), ((1.45, 1.52, 0), .28, .27, .28), ((1.78, 1.82, 0), .27, .26, .24), ((2.08, 1.86, 0), .26, .24, .2)]
loft(o, spine, 'pena', dcol, 16, 2.2)
skull(o, (2.05, 1.86, 0), 1.0, dcol, .55, G)
def on_spine(t):
    f = t * (len(spine) - 1); i = min(int(f), len(spine) - 2); f -= i; a, b = spine[i], spine[i + 1]
    return V(a[0]).lerp(V(b[0]), f), lerp(a[1], b[1], f), lerp(a[2], b[2], f), (V(b[0]) - V(a[0])).normalized()
for k in range(15):      # dorso: lâminas altas com magia acesa entre elas
    c, w, u, t = on_spine(k / 15.5 + .02); n = V((-t.y, t.x, 0)); h = .34 + .46 * math.sin(k / 14 * math.pi)
    spike(o, c + n * u * .85, n * 1.0 - t * .75, h, .13, SC, (.6, .42, .85), -t * .12, seg=4)
    if k < 14: o.crystal(c + n * u * .9 + t * .11, .045, .16, G, rot(z=math.atan2(t.y, t.x)), W, 5)
    for q in (-1, 1): spike(o, c + n * u * .62 + V((0, 0, q * w * .72)), n * .7 - t * .8 + V((0, 0, q * .6)), h * .5, .08, SC, (.42, .28, .6), seg=4, steps=3)
for k in range(13):      # placas do peito, com fresta acesa
    c, w, u, t = on_spine(.32 + k * .045); n = V((-t.y, t.x, 0)); d = lerp(.5, .24, smooth(4, 11, k))
    o.box(c - n * d * .98, (.17, .1, w * 1.15), 'pena', var(BL, .2), rot(z=math.atan2(t.y, t.x)), .04)
    if k % 2: o.box(c - n * d * 1.0 + t * .1, (.05, .1, w * 1.0), G, W, rot(z=math.atan2(t.y, t.x)), 0)
for q in (-1, 1):
    for k in range(34):  # escamas grandes
        f = random.uniform(.04, .86); a = random.uniform(-.3, 1.0); c, w, u, t = on_spine(f); n = V((-t.y, t.x, 0)); out = V((0, 0, q)) * math.cos(a) + n * math.sin(a)
        p = c + V((0, 0, q * w * math.cos(a) * .97)) + n * u * math.sin(a) * .97; o.feather(p, -t + out * .22, out, .32, .3, 'pena', SC, var((.34, .22, .52), .25), .05, .4, 3)
    for hip, knee, ank, foot, r in (((-1.05, .1, .42), (-.55, -.4, .86), (-1.12, -.88, .84), (-.78, -1.22, .86), .3), ((.55, .15, .52), (.2, -.42, .98), (.72, -.82, .92), (.98, -1.12, .92), .25)):
        P = [V((p[0], p[1], p[2] * q)) for p in (hip, knee, ank, foot)]
        o.tube([P[0], P[0].lerp(P[1], .55), P[1], P[1].lerp(P[2], .5), P[2], P[3]], [r * 1.25, r * 1.05, r * .72, r * .58, r * .42, r * .5], 'pena', W, 8, True, [SC2, SC2, SC, SC, SC, HN])
        spike(o, P[1], (P[1] - P[2]) + V((0, .2, q * .3)), .42, .1, HN, TIP); spike(o, P[2], (-1, .2, 0), .32, .07, HN, TIP)
        for a in (-.62, 0, .62): spike(o, P[3], (1, -.25, a), .52, .1, SC, TIP, (0, -.16, 0))
o.finish(.55, .7, 16)
o = Obj('dragon_asa'); wr = V((.55, 1.05, 1.5)); el = V((-.25, .62, .75)); MB, MB2 = (.13, .07, .2), (.42, .12, .5)
o.tube([(0, 0, 0), el, wr], [.2, .15, .12], 'pena', SC, 8); spike(o, el, (-.8, .6, 0), .4, .09, HN, TIP); spike(o, wr, (.75, .8, .1), .75, .11, HN, TIP, (.1, -.25, .1))
tips = [V((.75, 1.15, 4.7)), V((-.55, .8, 4.5)), V((-1.6, .4, 3.75)), V((-2.35, .1, 2.6)), V((-2.4, -.1, 1.25))]
F = [i / 6 for i in range(7)]
bones = [[wr.lerp(t, f) + V((-.12 * math.sin(f * math.pi), .34 * math.sin(f * math.pi), 0)) for f in F] for t in tips] + [[V((0, 0, 0)).lerp(V((-1.9, -.05, .25)), f) for f in F]]
for b in bones[:5]:
    o.tube(b, [.105 * (1 - .8 * f) + .012 for f in F], 'pena', SC2, 6); spike(o, b[-1], b[-1] - b[-2], .32, .035, HN, TIP, (0, -.1, 0), steps=3)
    vein(o, [p + V((0, .1 * (1 - .7 * f), 0)) for p, f in zip(b, F)][1:6], .034, G)
for i, (A, B) in enumerate(zip(bones, bones[1:])):   # membrana rasgada
    rows, cols = [], []; N = 8; tear = [0] + [random.choice((.04, .1, .26, .14)) for _ in range(N - 1)] + [0]
    for j in range(N + 1):
        t = j / N; row = []
        for k, f in enumerate(F):
            p = V(A[k]).lerp(V(B[k]), t); s = math.sin(t * math.pi); m = (V(A[0]) + V(B[0])) / 2; p = p.lerp(m, s * .24 * f * f + tear[j] * (f > .95)); p.y -= s * .2 * f; row.append(p)
            cols.append(var(mix(MB, MB2, f * .75 * (1 - .3 * s) + .1), .1))
        rows.append(row)
    grid(o, rows, 'pena', cols)
o.finish(.2, .5, 12)
o = Obj('dragon_cauda'); q = [V((-.42 * k, -.05 * k + .2 * math.sin(k * .7), .2 * math.sin(k * .8))) for k in range(11)]
loft(o, [(p, r, r, r * .9) for p, r in zip(q, (.31, .28, .25, .22, .19, .16, .135, .11, .09, .07, .05))], 'pena', dcol, 10)
for k in range(10): spike(o, q[k] + V((0, .26 - k * .02, 0)), (-.75, 1, 0), .4 - k * .02, .09, SC, (.6, .42, .85), seg=4)
for a in (-1, -.45, .45, 1): spike(o, q[-1] + V((.15 * abs(a), 0, 0)), (-1, .1, a), .85 - abs(a) * .2, .08, HN, TIP, (-.25, 0, -a * .3))
o.crystal(q[-1] + V((-.05, 0, 0)), .1, .75, G, rot(z=math.pi / 2)); o.finish(.3, .4, 12)

# ==================== arraia (caçadora do abismo) ====================
RD, RB, G = (.07, .1, .17), (.2, .33, .46), 'brilho_gelo'
rc = lambda k, sa, q: var(mix((.3, .34, .4), mix(RB, RD, smooth(.1, .9, sa)), smooth(-.6, .1, sa)), .12)
o = Obj('ray_corpo'); loft(o, [((-1.05, .02, 0), .1, .08, .06), ((-.6, .05, 0), .34, .2, .12), ((0, .08, 0), .52, .3, .2), ((.5, .1, 0), .56, .3, .24), ((.82, .1, 0), .52, .22, .1), ((.98, .13, 0), .44, .12, .03)], 'pena', rc, 14, 2.4, True)
loft(o, [((.3, -.13, 0), .46, .08, .13), ((.65, -.24, 0), .44, .06, .1), ((.92, -.27, 0), .34, .05, .06)], 'pena', rc, 12, 2.4, True)       # mandíbula aberta
o.lathe([(0, -.2), (.34, 0), (0, .2)], G, W, 10, (.52, -.07, 0), rot(x=math.pi / 2) @ Matrix.Diagonal((1, .3 / .2, .28)))
for k in range(9):
    a = lerp(-.42, .42, k / 8); big = .3 if k in (1, 7) else .19
    spike(o, (.98 - a * a * .5, .1, a), (.15, -1, 0), big, .04, W, W, steps=3)
    if k < 8: spike(o, (.9 - a * a * .5, -.24, a + .05), (.15, 1, 0), .17, .035, W, W, steps=3)
for q in (-1, 1):
    slit(o, (.7, .29, q * .36), (1, -.25, -q * .35), (0, .8, -q * .3), (.3, 1, q * .5), .36, .14, G); slit(o, (.38, .35, q * .33), (1, -.1, -q * .4), (0, .8, -q * .3), (.1, 1, q * .4), .2, .08, G)
    spike(o, (.82, .24, q * .22), (-1, .45, q * .55), .55, .07, RD, (.6, .75, .85), (0, .1, 0)); spike(o, (.9, .02, q * .47), (1, .05, q * .25), .8, .11, RD, (.7, .85, .95), (0, -.05, -q * .42), steps=8)
for k in range(8): spike(o, (.35 - k * .18, .36 - .03 * k, 0), (-.7, 1, 0), .42 - .03 * k, .07, RD, (.5, .75, .9), seg=4)
o.finish(.5, .4, 14)
o = Obj('ray_asa'); rows, cols = [], []; N = 14
for i in range(N + 1):
    t = i / N; z = 2.35 * t; lead = .55 + .38 * math.sin(t * 2.4) - 1.25 * t ** 2.2; c = lerp(1.35, .06, t ** 1.15); trail = lead - c - (.2 if i % 2 else 0) * (1 - t * .6)
    rows.append([V((lerp(lead, trail, f), .26 * math.sin(t * 2.6) + .12 * math.sin(f * math.pi) * (1 - t), z)) for f in [j / 6 for j in range(7)]])
    cols += [var(mix(mix(RD, RB, .6 * t), (.35, .75, .95), smooth(.8, 1, f) * .6 + smooth(.75, 1, t) * .5), .1) for f in [j / 6 for j in range(7)]]
grid(o, rows, 'pena', cols)
for i in range(1, N, 2): spike(o, rows[i][6], (-1, 0, .25), .34 * (1 - i / N * .5), .045, RD, (.6, .8, .9), steps=3)
for j, m in ((1, 13), (2, 11), (4, 8)): vein(o, [rows[i][j] + V((.06 * math.sin(i * 2), .035, 0)) for i in range(0, m)], .036, G)
for i in (3, 6, 9): vein(o, [rows[i][j] + V((0, .035, .05 * math.sin(j * 2))) for j in (1, 2, 3, 4, 5)], .024, G)
spike(o, rows[-1][2], (-.6, .2, 1), .5, .05, RD, (.7, .9, 1), (-.25, 0, 0)); o.finish(.15, .4, 12)
o = Obj('ray_cauda'); q = [V((-.36 * k, .03 * k + .1 * math.sin(k * .9), .1 * math.sin(k * .8))) for k in range(9)]
o.tube(q, [.1 - .008 * k for k in range(9)], 'pena', RD, 7)
for k in range(1, 8): spike(o, q[k], (-.8, 1, 0), .24, .045, RD, (.5, .75, .9), steps=3)
o.crystal(q[-1], .1, .8, G, rot(z=1.45)); [spike(o, q[-1], (-.5, .1, s), .5, .06, RD, (.7, .9, 1), (-.3, 0, 0)) for s in (-1, 1)]; o.finish(0)

# ==================== golem de âmbar ====================
BS, G, X = (.2, .18, .23), 'brilho_ambar', 'cristal_ambar'
o = Obj('golem_corpo')
o.crystal((.1, .15, 0), .52, 1.75, X, None, W, 6); [o.crystal((.2, .55, q * .2), .22, 1.05, X, rot(z=-.7, x=q * .6), W, 5) for q in (-1, 1)]      # coração
for q in (-1, 1):
    rock(o, (.42, 1.42, q * .62), (.42, .52, .42), BS, rot(z=.3, x=q * .3)); rock(o, (.35, .62, q * .62), (.34, .34, .34), BS); rock(o, (-.5, 1.15, q * .55), (.42, .85, .52), BS)
    rock(o, (0, 2.0, q * 1.15), (.68, .5, .62), mul(BS, 1.15), rot(x=q * .35), sub=2)
    for a, h, p in ((.5, 1.25, (-.1, 2.2, 1.2)), (.85, .95, (.25, 2.15, 1.45)), (.25, .85, (-.35, 2.25, .9)), (1.1, .6, (-.2, 2.0, 1.6))): o.crystal((p[0], p[1], p[2] * q), .17, h, X, rot(x=q * a, z=.2), W, 5)
    vein(o, [(.75, 1.75, q * .35), (.82, 1.45, q * .5), (.8, 1.2, q * .42), (.7, 1.0, q * .55)], .04, G)
rock(o, (-.45, 1.9, 0), (.5, .5, .85), BS); rock(o, (.15, .1, 0), (.55, .32, .6), BS)
# elmo: rosto em cunha com viseira acesa
loft(o, [((.12, 2.45, 0), .4, .42, .3), ((.5, 2.42, 0), .42, .36, .34), ((.86, 2.3, 0), .26, .2, .34), ((1.02, 2.2, 0), .1, .08, .22)], 'pena', lambda k, sa, q: var(mul(BS, 1.25), .15), 8, 3, True)
for q in (-1, 1):
    slit(o, (.8, 2.36, q * .29), (1, -.35, -q * .8), (0, 1, 0), (.8, .2, q * .7), .36, .17, G); spike(o, (.98, 2.42, q * .05), (-.8, .55, q * .75), .75, .11, mul(BS, .8), mul(BS, 1.5), (0, .12, 0))
    spike(o, (.35, 2.6, q * .32), (-.35, 1, q * .55), 1.05, .15, W, W, (.1, .3, -q * .25), X, 5)
    for i in range(3): spike(o, (.95 - i * .13, 2.02 - i * .02, q * (.07 + i * .09)), (.2, -1, q * .1), .25, .05, mul(BS, 1.6), mul(BS, 2.2), steps=3)
o.crystal((.12, 2.7, 0), .17, 1.15, X, rot(z=.25), W, 5)
for k in range(9):       # sem pernas: espiral de lascas suspensas pela magia
    a = k * 2.4; r = .62 * (1 - k / 11); rock(o, polar(r, -.28 - k * .2, a), (.34 - k * .025,) * 3, BS)
    if k % 2: o.crystal(polar(r * .6, -.4 - k * .2, a + 1.5), .09, .42, X, rot(x=math.pi), W, 5)
o.crystal((0, -.1, 0), .2, 2.1, X, rot(x=math.pi), W, 6)
def runering(o, c, r, m, mat):     # anel partido com runas
    for k in range(20):
        if k % 5 == 4: continue
        p = polar(r, 0, TAU * k / 20); o.box(V(c) + m @ p, (.07, .07, TAU * r / 20 * .97), mat, W, m @ rot(y=-TAU * k / 20), 0)
        if k % 5 == 1: o.box(V(c) + m @ (p * 1.12), (.22, .06, .07), mat, W, m @ rot(y=-TAU * k / 20 + .5), 0); o.box(V(c) + m @ (p * 1.12), (.22, .06, .07), mat, W, m @ rot(y=-TAU * k / 20 - .6), 0)
runering(o, (0, .1, 0), 1.35, rot(z=.18), G); runering(o, (-.75, 2.35, 0), 1.25, rot(z=math.pi / 2 + .15), G)
o.finish(.45, .8, 14)
o = Obj('golem_asa')
rock(o, (.1, -.45, .35), (.3, .42, .3), BS); o.crystal((.1, -.55, .35), .16, .75, X, rot(x=math.pi)); rock(o, (.25, -1.25, .42), (.46, .58, .44), mul(BS, 1.15), sub=2)
for a, y in ((.5, -.95), (.9, -1.2), (1.2, -1.45)): o.crystal((.1, y, .75), .13, .75, X, rot(x=a), W, 5)
rock(o, (.42, -2.0, .4), (.5, .4, .46), BS, sub=2)
for k in range(4): spike(o, (.62, -2.12, .12 + k * .19), (.7, -.8, (k - 1.5) * .14), .75, .15, mul(BS, 1.2), mul(BS, 2), (-.12, -.15, 0), seg=5)
vein(o, [(.7, -1.0, .35), (.74, -1.25, .5), (.7, -1.45, .38), (.78, -1.85, .45)], .045, G); o.finish(.45, .7, 14)

# ==================== kraken ====================
KD, KM, KB, G = (.06, .1, .13), (.14, .3, .33), (.55, .3, .34), 'brilho_brasa'
kcol = lambda k, sa, q: var(mix(KB, mix(KM, KD, smooth(0, .95, sa)), max(smooth(-.8, -.25, sa), 1 - smooth(.05, .7, q.x))), .18)
def tentacle(o, P, r, hooks=True, n=26):
    """Tentáculo por pontos de controle (Catmull-Rom) com ventosas e ganchos."""
    P = [V(p) for p in P]; P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]; pts = []
    for k in range(n):
        f = k / (n - 1) * (len(P) - 3); i = min(int(f), len(P) - 4); f -= i; a, b, c, d = P[i:i + 4]
        pts.append(.5 * ((2 * b) + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    rad = [r * (1 - k / n) ** .75 + .012 for k in range(n)]
    o.tube(pts, rad, 'pena', W, 9, True, [var(mix(KD, KM, .25 + .6 * k / n), .2) for k in range(n)])
    for k in range(2, n - 2):
        t = (pts[k + 1] - pts[k - 1]).normalized(); ben = (pts[k + 1] + pts[k - 1] - 2 * pts[k]); up = V((0, 1, 0)); s = t.cross(up)
        s = s.normalized() if s.length > .1 else V((0, 0, 1)); dn = s.cross(t).normalized(); dn = dn if dn.y < 0 else -dn
        if ben.length > .012: dn = (ben - t * ben.dot(t)).normalized()
        for q in (-1, 1): o.lathe([(0, .02), (rad[k] * .3, 0), (rad[k] * .34, .05), (rad[k] * .16, .07), (0, .03)], 'pena', KB, 7, pts[k] + (dn * .86 + t.cross(dn) * q * .42) * rad[k], dn.to_track_quat('Y', 'Z').to_matrix())
        if k % 3 == 0: spike(o, pts[k] - dn * rad[k] * .8, -dn + t * .6, rad[k] * 1.5, rad[k] * .28, KD, (.7, .75, .7), steps=3)
    if hooks: spike(o, pts[-3], pts[-1] - pts[-4], r * 1.9, r * .3, KD, (.9, .85, .75), (0, -r * .5, 0))
o = Obj('kraken_corpo')
loft(o, [((.62, .72, 0), .82, .5, .62), ((.2, 1.0, 0), 1.08, .78, .82), ((-.35, 1.45, 0), 1.1, .92, .8), ((-.95, 2.05, 0), .95, .85, .72), ((-1.55, 2.75, 0), .72, .62, .55), ((-2.1, 3.35, 0), .42, .36, .34), ((-2.5, 3.7, 0), .1, .1, .1)], 'pena', kcol, 18, 2.2)
loft(o, [((0, .7, 0), .95, .5, .5), ((0, .1, 0), 1.0, .6, .6), ((0, -.45, 0), .7, .4, .4)], 'pena', kcol, 14)
o.bm.normal_update(); ktree = BVHTree.FromBMesh(o.bm)
for k in range(70):       # couraça de placas no manto
    h = ktree.ray_cast(V((random.uniform(-2.2, .3) + 1.2, 6, random.uniform(-1, 1))), V((-.35, -1, 0)).normalized())
    if h[0]: n = h[1] if h[1].y > 0 else -h[1]; o.feather(h[0] - n * .02, V((-.7, .9, 0)) - n * V((-.7, .9, 0)).dot(n) + n * .15, n, .5, .44, 'pena', KD, var((.2, .46, .48), .3), .05, .4, 3)
# bocarra redonda, virada para a frente e para cima
mr = rot(z=-1.05); mc = V((1.12, .62, 0)); o.lathe([(.5, -.3), (.86, -.12), (.88, .1), (.74, .2), (.6, .12), (.5, -.12)], 'pena', KB, 20, mc, mr, .04)
o.lathe([(.62, -.02), (.3, -.18), (0, -.24)], G, W, 14, mc, mr)
for ring, n, L, y in ((.68, 18, .46, .16), (.52, 13, .32, .02)):
    for k in range(n): a = TAU * k / n + ring; spike(o, mc + mr @ polar(ring, y, a), mr @ (polar(-1, 0, a) + V((0, .75, 0))), L * (1.35 if k % 3 == 0 else 1), .075, (.85, .78, .62), W, mr @ polar(-.1, 0, a), steps=4)
for q in (-1, 1):
    # olhos: fileira de fendas subindo pelo manto, voltadas para a frente e para cima
    for (y, z, L) in ((1.75, .42, .78), (2.3, .5, .5), (1.62, .84, .42), (2.75, .36, .34)):
        h = ktree.ray_cast(V((4, y + 1.6, z * q)), V((-1, -.42, 0)).normalized())
        if h[0]:
            n = h[1] if h[1].x > 0 else -h[1]; f = V((.55, -1, -q * .75)); f = (f - n * f.dot(n)).normalized(); up = n.cross(f).normalized(); up = up if up.z * q > 0 else -up
            c0 = h[0] + n * .05; slit(o, c0, f, up, n, L * 1.35, L * .62, 'pena_negra'); slit(o, c0 + n * .05, f, up, n, L, L * .42, G)
            spike(o, c0 + up * L * .3 + f * L * .5, -f + n * .35, L * 1.5, L * .14, KD, KM, steps=4)
    spike(o, (.75, 1.35, q * .75), (-.5, .8, q * 1.1), 1.2, .16, KD, (.65, .72, .66), (0, .25, 0), seg=7)
    for k in range(6): spike(o, (.05 - k * .4, 1.75 + k * .4, q * (.72 - k * .09)), (-.4, .8, q * .9), .75 - k * .07, .13, KD, (.65, .72, .66), (-.2, .15, 0))
    vein(o, [(-.1, 1.75, q * .95), (-.5, 2.1, q * 1.0), (-.8, 2.2, q * .95), (-1.2, 2.75, q * .8), (-1.6, 3.0, q * .66)], .05, G)
for k in range(8): spike(o, (.1 - k * .32, 1.82 + k * .29, 0), (-.35, 1, 0), 1.0 - k * .07, .15, KD, (.65, .72, .66), (-.3, 0, 0), seg=5)
for k in range(8):
    a = TAU * k / 8 + .39; e = polar(1, 0, a); s = V((-e.z, 0, e.x)) * (1 if k % 2 else -1); L = 2.9 + .5 * (k % 3); hi = 1.7 if k in (2, 3, 4, 5) else .3      # os da frente ficam baixos para mostrar a boca
    tentacle(o, [e * .45 + V((0, -.1, 0)), e * 1.3 + V((0, -.65, 0)), e * L * .75 + V((0, -.75, 0)) + s * .5, e * L + V((0, hi * .4, 0)) + s * .2, e * L * .93 + V((0, hi, 0)) - s * .5, e * L * .72 + V((0, hi * .95, 0)) - s * .55], .4)
o.finish(.55, .9, 14)
o = Obj('kraken_asa'); tentacle(o, [(0, 0, 0), (.9, -.2, 1.2), (1.4, 1.2, 2.3), (1.1, 3.0, 2.5), (2.0, 4.1, 2.0), (2.9, 3.5, 1.7), (2.7, 2.8, 1.6)], .42, True, 34); o.finish(.35, .6, 12)

# ==================== pedra com runas ====================
o = Obj('menir'); ST = (.3, .29, .36); m = rot(z=.05, x=-.04); G = 'brilho_ambar'
def glyph(o, c, m, h, strokes, face):
    for a, b in strokes:
        a, b = V((a[0] * h, a[1] * h, 0)), V((b[0] * h, b[1] * h, 0)); d = b - a; o.box(V(c) + m @ (face @ ((a + b) / 2)), (.1 * h + .03, d.length + .07, .09), G, W, m @ face @ rot(z=-math.atan2(d.x, d.y)), 0)
RUNES = [[((0, -.5), (0, .5)), ((0, .5), (.32, .2)), ((0, .15), (.32, -.15))], [((-.25, -.5), (-.25, .5)), ((.25, -.5), (.25, .5)), ((-.25, .2), (.25, -.2))], [((0, -.5), (0, .5)), ((0, .05), (.3, .4)), ((0, .05), (-.3, .4))], [((0, .5), (.3, 0)), ((.3, 0), (0, -.5)), ((0, -.5), (-.3, 0)), ((-.3, 0), (0, .5))]]
for (y, h, w, d, dx) in ((1.5, 2.7, 1.35, .95, 0), (3.75, 1.35, 1.05, .74, .12)):
    n0 = len(o.bm.faces); o.box(m @ V((dx, y, 0)), (w, h, d), 'pena', ST, m, .16, .07, .84); flat(o, n0)
n0 = len(o.bm.faces); spike(o, m @ V((.12, 4.35, 0)), (.08, 1, .05), 1.0, .5, mul(ST, 1.1), mul(ST, 1.6), seg=4, steps=2); o.crystal((.05, 2.82, 0), .3, .45, 'cristal_ambar', None, W, 6)
for s, fc in ((1, rot()), (-1, rot(y=math.pi))):
    for k, (y, h) in enumerate(((3.75, .6), (2.25, .66), (1.4, .66))): glyph(o, m @ V((.1 if k == 0 else 0, y, s * ((.37 if k == 0 else .475) - (.02 if k == 1 else 0)))), m, h, RUNES[(k * (2 if s > 0 else 3)) % 4], fc)
for k in range(7): a = TAU * k / 7; rock(o, polar(1.15, .16, a), (.36, .26, .32), mul(ST, .85))
for k in range(6): a = TAU * k / 6 + .3; rock(o, polar(1.15, 2.85 + .25 * math.sin(k * 2), a), (.13, .17, .13), ST); o.crystal(polar(1.05, 3.2 - .2 * math.sin(k * 2), a + .5), .05, .28, 'cristal_ambar', None, W, 5)
for s in (-1, 1): o.crystal((.75 * s, .05, .55), .16, .85, 'cristal_ambar', rot(z=-.45 * s, x=.3), W, 5)
o.finish(.5, 1.0, 14, ground=0)

# ==================== covis (raio ~17, abertos para +Z) ====================
OB = (.11, .09, .15)
def cracks(o, R, mat, n, w=.2, y=.12):
    for k in range(n):
        a = TAU * k / n + random.uniform(-.2, .2); r = 2.2; p = polar(r, y, a); i = 0
        while r < R:
            a += random.uniform(-.2, .2); r += random.uniform(1.2, 2.2); q = polar(r, y, a); d = q - p; ww = w * (1 - r / R * .6); o.box((p + q) / 2, (d.length + .1, .1, ww), mat, W, rot(y=-math.atan2(d.z, d.x)), 0)
            if i % 2: e = polar(r + 1.4, y, a + random.choice((-.35, .35))); f = e - q; o.box((q + e) / 2, (f.length, .1, ww * .6), mat, W, rot(y=-math.atan2(f.z, f.x)), 0)
            p = q; i += 1
def claw(o, a, r, h, lean, mat_tip): spike(o, polar(r, -.6, a), polar(.25, 1, a), h, h * .13, OB, mat_tip, polar(-lean, 0, a), seg=6, steps=8)
o = Obj('covil_dragao'); G = 'brilho_roxo'
for k in range(15):      # garras de obsidiana fechando o covil por trás
    a = -math.pi / 2 + lerp(-2.05, 2.05, k / 14); back = 1 - abs(k - 7) / 7
    claw(o, a, 14.6, 4.5 + 7.5 * back + random.uniform(-1, 1), 3 + 3 * back, (.36, .24, .52)); claw(o, a + .12, 15.8, 3 + 4 * back, 1, (.3, .2, .42))
    if k % 2: o.crystal(polar(12.9, 0, a + .07), .42, 2.2 + 1.8 * back, 'cristal_roxo', rot(x=-.25 * math.sin(a), z=.25 * math.cos(a)), W, 6); o.crystal(polar(12.4, 0, a + .16), .28, 1.4, 'cristal_roxo', rot(x=-.5 * math.sin(a), z=.5 * math.cos(a)), W, 5)
    rock(o, polar(13.6, .3, a + .1), (1.5, 1.2, 1.5), OB)
sk = Obj('tmp'); skull(sk, (0, 0, 0), 5.2, None, .42, G, True, (.5, .42, .34), (.86, .8, .68)); M = rot(y=-math.pi / 2); base = V((0, 3.3, -11.6))   # caveira ancestral
o.bm.verts.ensure_lookup_table(); ids = {}
sk.bm.verts.ensure_lookup_table(); sk.bm.faces.ensure_lookup_table(); lay = sk.col
for i, name in enumerate(sk.mats):
    fs = [f for f in sk.bm.faces if f.material_index == i]; vs = sorted({v.index if v.index >= 0 else -1 for f in fs for v in f.verts}) if False else list({v for f in fs for v in f.verts}); ix = {v: k for k, v in enumerate(vs)}
    n0 = len(o.bm.faces); new = o.raw([base + M @ v.co for v in vs], [[ix[v] for v in f.verts] for f in fs], name, W)
    for v, n in zip(vs, new): n[o.col] = v[lay]
    flat(o, n0)
cracks(o, 13.5, G, 11, .3)
for r, n in ((5.6, 15), (3.6, 10)):
    for i in range(n):
        if random.random() < .25: continue
        a = TAU * i / n; o.box(polar(r, .12, a), (1.7, .5, TAU * r / n * .9), 'pena', var((.22, .19, .28), .2), rot(y=-a, x=random.uniform(-.08, .08), z=random.uniform(-.08, .08)), .1, .08)
bone = (.72, .64, .5)
for k in range(5):       # costelas dos que tentaram
    for q in (-1, 1): h = 3.4 - abs(k - 2) * .5; o.tube([(8.2 + q * 1.9 * math.sin(t * 2.2), .1 + h * math.sin(t * 1.9), 2.2 + k * 1.05) for t in [i / 7 for i in range(8)]], [.2 * (1 - .8 * i / 7) for i in range(8)], 'pena', bone, 6)
o.tube([(8.2, .25, 1.6), (8.2, .3, 7.2)], .26, 'pena', bone, 6)
for k in range(10): a = random.uniform(.2, 2.9); p = polar(random.uniform(7, 12), .2, a); o.tube([p, p + polar(1.3, .1, random.random() * TAU)], [.14, .1], 'pena', bone, 5)
o.finish(.5, 2.5, 14, ground=0)
o = Obj('covil_kraken'); G = 'brilho_gelo'
o.lathe([(0, .16), (7.2, .16), (7.6, .1)], 'pena', (.02, .05, .08), 36); [rock(o, polar(8.1, .2, TAU * k / 26), (1.0, .7, 1.0), (.13, .16, .19)) for k in range(26)]
for arm in range(4):     # redemoinho aceso no poço
    P = [polar(.6 + 6.3 * t, .24, arm * TAU / 4 + t * 4.2) for t in [i / 22 for i in range(23)]]
    for a, b, t in zip(P, P[1:], range(22)): d = b - a; o.box((a + b) / 2, (d.length * 1.1, .08, .16 + .3 * math.sin(t / 21 * math.pi)), G, W, rot(y=-math.atan2(d.z, d.x)), 0)
for k in range(7):       # tentáculos saindo da borda da ilha
    a = -math.pi / 2 + lerp(-1.9, 1.9, k / 6); e = polar(1, 0, a); s = V((-e.z, 0, e.x)) * (1 if k % 2 else -1); h = 6 + 4.5 * (1 - abs(k - 3) / 3); tentacle(o, [e * 17.5 + V((0, -4, 0)), e * 16.4 + V((0, 1, 0)), e * 14.6 + V((0, h * .6, 0)) + s, e * 12.8 + V((0, h, 0)) - s, e * 10.8 + V((0, h * .92, 0)), e * 10.6 + V((0, h * .72, 0)) + s], 1.15, True, 26)
    c = polar(12.2, 0, a + .22)
    for j in range(5): spike(o, c, (random.uniform(-.8, .8), 1, random.uniform(-.8, .8)), random.uniform(1.4, 3.2), .26, (.12, .2, .24), (.35, .75, .8), (random.uniform(-.6, .6), 0, random.uniform(-.6, .6)))
wd = (.3, .2, .13)       # naufrágio partido
for k in range(7):
    x = -13.5 + k * 1.0; h = 3.0 - abs(k - 3) * .3
    for q in (-1, 1): o.tube([(x, .2 + h * t ** 1.4, 6.5 + q * 1.9 * math.sin(t * 1.6)) for t in [i / 6 for i in range(7)]], .16, 'pena', var(wd), 5)
    if k < 5: [o.box((x + .5, .7 + j * .62, 6.5 - 1.9 * math.sin(min(1, ((.5 + j * .62) / h)) ** .71 * 1.6)), (1.15, .5, .14), 'pena', var(wd, .3), rot(x=.35 - j * .1), .03) for j in range(4 - k % 2)]
o.tube([(-14, .3, 6.5), (-6.8, .3, 6.5)], .24, 'pena', wd, 6); o.tube([(-10.5, .3, 6.5), (-8.6, 6.8, 5.6)], [.26, .16], 'pena', wd, 7); o.tube([(-10.4, 4.6, 3.8), (-8.2, 5.2, 7.6)], .12, 'pena', wd, 6)
rows = [[V((-10.3 + 2.2 * u - .4 * t, 4.6 - 2.9 * t * (1 - .35 * (j % 2)) + .55 * u, 3.9 + 3.6 * u + .5 * math.sin(t * 3))) for j, u in enumerate([i / 8 for i in range(9)])] for t in (0, .33, .66, 1)]; grid(o, rows, 'pena', [mul((.6, .56, .48), 1 - .2 * i) for i in range(4) for _ in range(9)])
cracks(o, 14, G, 0); o.finish(.5, 2.2, 14, ground=0)
export('monstros.glb')
