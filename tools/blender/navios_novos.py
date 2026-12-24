"""Junco, Fornalha, Assombração e Aurora. Mesmas regras de navios.py: proa em +X, convés perto de y = 0, ~13 de comprimento.
Saída: assets/models/navios_novos.glb e data/navios_novos.json (velas, flâmulas e encaixes)."""
import sys, os, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from estaleiro import *
reset(); random.seed(11)
DATA = {}
S2 = (-1, 1)
def lamp(o, p, k=1.0, mat='papel'):
    p = V(p); o.lathe([(.05, .2), (.1, .16), (.17, .08), (.19, 0), (.17, -.08), (.1, -.16), (.05, -.2)], mat, W, 10, p) if k == 1 else o.lathe([(.05 * k, .2 * k), (.17 * k, .08 * k), (.19 * k, 0), (.17 * k, -.08 * k), (.05 * k, -.2 * k)], mat, W, 9, p)
    for y in (.2, -.2): o.lathe([(0, (y - .03) * k), (.08 * k, (y - .03) * k), (.08 * k, (y + .03) * k), (0, (y + .03) * k)], 'ouro', W, 8, p)
    o.tube([p + V((0, -.22 * k, 0)), p + V((0, -.42 * k, 0))], .025 * k, 'ouro', W, 4)

# ==================== Junco: velas em leque, pagode na popa, dragão na proa ====================
h = Hull(9.8, 1.75, 1.75, -4.9, .98, (1.9, 1.0), .7)
o = Obj('junco_casco'); hull(o, h, (1, .95, 1), (.55, .5, .6), mat='laca')
def roof(c, w, l, ht, mat='jade'):
    """Telhado de pagode: água côncava, beiral largo e cantos virados para cima."""
    c = V(c); n = 8
    def pt(t, a):          # t: cume 0 → beiral 1; a: volta em torno do quadrado
        k = a * 4; q = int(k) % 4; f = k - int(k)
        A = [(1, -1), (1, 1), (-1, 1), (-1, -1)]; x = lerp(A[q][0], A[(q + 1) % 4][0], f); z = lerp(A[q][1], A[(q + 1) % 4][1], f)
        corner = abs(2 * f - 1) ** 5
        return c + V((x * l * (t * (1 + .1 * corner)), ht * (1 - t) ** 1.7 + .5 * corner * t ** 4, z * w * (t * (1 + .1 * corner))))
    m = 40
    grid(o, [[pt(t, i / m) for i in range(m + 1)] for t in [j / n for j in range(n + 1)]], mat, [mul(W, .7 + .3 * (i % 2)) for _ in range(n + 1) for i in range(m + 1)], lambda q: V((0, 1, 0)) + (q - c) * .1)
    grid(o, [[pt(t, i / m) - V((0, .1, 0)) for i in range(m + 1)] for t in (.35, 1)], 'madeira', mul(BEAM, .7), lambda q: V((0, -1, 0)))
    o.tube([pt(1, i / m) - V((0, .03, 0)) for i in range(m + 1)], .065, 'ouro', W, 6, False)
    for q in range(4):
        o.tube([pt(t, q / 4) + V((0, .05, 0)) for t in (.05, .3, .55, .8, 1)], [.08, .08, .07, .07, .05], 'ouro', W, 6)
        e = pt(1, q / 4); horn(o, e, e - c - V((0, (e - c).y, 0)), (0, .9, 0), .5, .07, 'ouro')
        o.tube([e, e - V((0, .35, 0))], .015, 'corda', W, 3, False)
        o.lathe([(0, -.36), (.13, -.3), (.17, -.14), (.13, 0), (0, .05)], 'brilho', W, 8, e - V((0, .38, 0)))
c = V((-3.7, 1.15, 0))
o.box(c + V((0, .1, 0)), (2.5, .2, 2.9), 'madeira', DECK, None, .04)
for x in (-1, 1):
    for z in (-1, 1): o.tube([c + V((x * 1.02, .1, z * 1.15)), c + V((x * 1.02, 1.6, z * 1.15))], .1, 'laca', (1, .9, 1), 8)
o.box(c + V((0, .85, 0)), (1.7, 1.4, 1.9), 'laca', (1, .8, .9), None, .05)
for s in S2:
    for x in (-.5, .5):
        o.box(c + V((x, .9, s * .97)), (.62, .85, .06), 'brilho', W, None, .01)
        for q in (-.2, 0, .2): o.box(c + V((x + q, .9, s * 1.0)), (.04, .9, .06), 'madeira', BEAM, None, 0)
        for q in (-.42, -.1, .2, .44): o.box(c + V((x, .9 + q, s * 1.0)), (.68, .05, .07), 'ouro' if abs(q) > .4 else 'madeira', W, None, 0)
o.box(c + V((-.88, .9, 0)), (.06, .9, 1.1), 'brilho', W, None, .01)
for q in (-.36, -.12, .12, .36): o.box(c + V((-.92, .9, q)), (.06, .95, .05), 'madeira', BEAM, None, 0)
roof(c + V((0, 1.6, 0)), 1.85, 1.65, .95)
o.box(c + V((0, 2.45, 0)), (.95, .8, 1.05), 'laca', (1, .8, .9), None, .04)
for s in S2: o.box(c + V((0, 2.4, s * .54)), (.55, .4, .05), 'brilho', W, None, .01)
roof(c + V((0, 2.8, 0)), 1.2, 1.1, 1.0)
o.lathe([(.16, 0), (.2, .12), (.08, .22), (.15, .38), (.05, .52), (0, .95)], 'ouro', W, 8, c + V((0, 3.72, 0)))
rail(o, h, .28, .9, 9, .34)
for u in (.36, .5, .64):
    for s in S2: gun(o, h, u, s, -.5, .9)
sails = []
def fanmast(x, top, w, base, z=.16):
    """Vela de junco: cinco panos entre varas de bambu, com a ponta de fora em curva."""
    mast(o, x, -.6, top, .17)
    n = 5; L = []
    for i in range(n + 1):
        t = i / n; y = lerp(base, top - .35, t)
        fore = .22 * w * (1 - t * .7); aft = w * (.78 - .5 * t ** 2.6)
        L.append((V((x + fore, y + .1 * t, z)), V((x - aft, y + w * .30 * t + .06, z))))
        a, b = L[-1]; o.tube([a + V((.12, -.02, .05)), a.lerp(b, .5) + V((0, 0, .06)), b + V((-.14, .03, .05))], [.06, .055, .035], 'madeira', DECK, 6)
        for q in (a + V((.12, -.02, .05)), b + V((-.14, .03, .05))): o.lathe([(0, -.08), (.07, 0), (0, .08)], 'ouro', W, 6, q)
    for i, ((a0, b0), (a1, b1)) in enumerate(zip(L, L[1:])):
        sails.append({'p': [list(b1), list(a1), list(a0), list(b0)], 'emblem': False, 'gain': .16, 'motif': 1, 'row': n - 1 - i, 'rows': n})
    for i in (0, 2, 4): o.tube([L[i][1], V((x - w * 1.0, base - .7, z))], .018, 'corda', W, 3, False)
fanmast(.35, 8.3, 4.1, 1.25); fanmast(3.35, 6.3, 2.7, 1.45, .14)
# cabeça de dragão
P = V((5.5, 1.35, 0))
neck = [V((4.0, .1, 0)), V((4.9, .5, 0)), V((5.6, 1.1, 0)), V((5.75, 1.85, 0)), V((5.95, 2.35, 0))]
stube(o, neck, [.5, .46, .4, .36, .36], 'ouro', W, 12)
for i in range(9):                                       # crista do pescoço
    t = i / 8 * 3.999; q = neck[int(t)].lerp(neck[int(t) + 1], t % 1); horn(o, q + V((-.2, .2, 0)), (-1, .9, 0), (-.3, .1, 0), .55, .11, 'jade')
H = V((6.15, 2.5, 0))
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
nk = curve(neck, 6)              # escamas do pescoço
for i in range(2, len(nk) - 3):
    d = (nk[i + 1] - nk[i - 1]).normalized(); R = lerp(.5, .37, i / len(nk)); sd = V((0, 0, 1)); fr = sd.cross(d).normalized()
    for j in range(11):
        a = TAU * (j + .5 * (i % 2)) / 11; nrm = sd * math.cos(a) + fr * math.sin(a)
        plume(o, nk[i] + nrm * (R + .01), -d + nrm * .28, nrm, .34, .3, 'ouro', (.62, .5, .42), (1, 1, 1), 0, .2, 3)
for s in S2:
    for i in range(6): plume(o, H + V((.15 - i * .12, .36 - abs(i - 2) * .02, s * (.1 + .05 * (i % 2)))), (-1, .22, s * .25), (0, 1, 0), .34, .2, 'jade', (.7, .7, .7), W, 0, .2, 3)
    stube(o, [H + V((.7, .2, s * .24)), H + V((.4, .36, s * .36)), H + V((.05, .42, s * .4)), H + V((-.25, .66, s * .52))], [.05, .1, .09, .02], 'jade', W, 7, 4)      # sobrancelha
    o.lathe([(.08, -.03), (.09, .03), (.04, .06)], 'ouro', W, 8, H + V((1.14, .16, s * .14)), rot(z=-1.0))
stube(o, [H + V((.5, -.32, 0)), H + V((1.0, -.34, 0)), H + V((1.35, -.26, .05)), H + V((1.6, -.42, .1))], [.09, .08, .05, .02], 'papel', W, 6, 4)      # língua
for s in S2:
    for i in range(5): swirl(o, h, .22 + i * .14, .56, s, .36, flip=1 if i % 2 else -1)
    for i in range(8): u = .1 + i * .1; q = h.p(u, 0, s, .12); o.lathe([(.13, -.06), (.16, 0), (.13, .06), (0, .08)], 'ouro', W, 10, q + V((0, -.22, 0)), rot(x=s * math.pi / 2)); o.lathe([(0, .1), (.08, .09), (.0, .14)], 'papel', W, 8, q + V((0, -.22, 0)), rot(x=s * math.pi / 2))
# convés: bateria de foguetes, barris, cordas e varal de lanternas
c = V((1.75, -.42, 0)); o.box(c + V((0, .1, 0)), (1.5, .16, 1.5), 'laca', W, None, .04)
R = rot(z=.42)
for i in range(3):
    for j in range(3):
        q = c + V((-.45 + i * .45, .2, -.48 + j * .48)); o.tube([q, q + R @ V((0, .55, 0))], .17, 'madeira', DECK, 8); o.tube([q + R @ V((0, .3, 0)), q + R @ V((0, .38, 0))], .19, 'ouro', W, 8)
        o.lathe([(.12, .5), (.12, .85), (.19, .87), (.02, 1.25), (0, 1.26)], 'papel' if (i + j) % 2 else 'jade', W, 8, q, R)
for x, z in ((-1.2, .95), (-1.0, .5), (-1.55, .7)): barrel(o, (x, -.42, z))
coil(o, (-1.2, -.42, -.8)); coil(o, (3.0, -.3, .4), .22)
A, B, C2 = V((-3.6, 4.9, 0)), V((.35, 7.9, 0)), V((3.35, 6.1, 0))
for a, b, n in ((A, B, 5), (B, C2, 4), (C2, H + V((-.2, .5, 0)), 5)):
    f = lambda t: a.lerp(b, t) - V((0, 1.1 * math.sin(t * math.pi), 0)); o.tube([f(i / 10) for i in range(11)], .02, 'corda', W, 3, False)
    for i in range(1, n + 1): lamp(o, f(i / (n + 1)) - V((0, .2, 0)), .9)
o.box((-5.5, -1.1, 0), (1.2, 2.3, .16), 'laca', W, rot(z=-.1), .05)
for x in (1.8, -1.2): lantern(o, (x, -2.35, 0), 1.0)
o.finish(.7, 1.6)
DATA['junco'] = {'sails': sails, 'cloth': [.93, .74, .42], 'flags': [[.35, 8.0, .7], [3.35, 6.0, .55]], 'fin': [.4, -.5, 1.7], 'keel': -2.8}
fin('junco_nadadeira', 3.2, 2.0)

# ==================== Fornalha: encouraçado a vapor ====================
h = Hull(10.6, 1.9, 2.1, -5.2, .86, (.3, .55), 1.1)
o = Obj('fornalha_casco'); hull(o, h, (1, 1, 1), (.62, .6, .62), strakes=7, mat='aco')
for v in (.44, .72):                                     # rebites
    for i in range(1, 27):
        for s in S2:
            q = h.p(i / 27.5, v, s, .07); o.lathe([(.055, -.02), (.045, .03), (0, .05)], 'ferro', (.9, .9, .9), 5, q, rot(x=s * math.pi / 2))
for u in (.12, .3, .48, .66, .82):                       # cintas verticais das chapas
    for s in S2: o.tube([h.p(u, v, s, .06) for v in (.36, .5, .65, .8, .95)], .06, 'ferro', W, 5)
# esporão
o.lathe([(.62, 0), (.5, .45), (.3, 1.1), (.1, 1.75), (0, 1.95)], 'ferro', (1.0, 1.0, 1.0), 10, (5.2, -.75, 0), rot(z=-math.pi / 2 + .08))
for x, r in ((5.25, .64), (5.7, .5)): ringat(o, (x, -.75 + (x - 5.2) * .08, 0), r, .07, 'ouro', rot(z=math.pi / 2), 16)
# casamata blindada
def case(c, l, w, ht, mat='aco', col=W):
    c = V(c); b = [(-1, -1), (.8, -1), (1.15, 0), (.8, 1), (-1, 1)]
    rows = [[c + V((x * l * k, y, z * w * k)) for x, z in b + b[:1]] for y, k in ((0, 1), (ht, .82))]
    grid(o, rows, mat, col, c + V((0, ht * .4, 0))); m = [c + V((x * l * .82, ht, z * w * .82)) for x, z in b]
    oriented(o, m, [[0, 1, 2, 3, 4]], mat, mul(col, .85), lambda q: V((0, 1, 0)))
    o.tube(rows[1], .07, 'ouro', W, 6); o.tube(rows[0], .06, 'ferro', W, 6)
case((-.9, -.45, 0), 3.0, 1.45, 1.55); case((-1.8, 1.05, 0), 1.5, 1.0, .95, 'aco', (.85, .85, .9))
for s in S2:
    for x in (-3.0, -2.35, .55):
        o.box((x, .35, s * 1.36), (.4, .3, .1), 'brilho_brasa', W, rot(x=-s * .16), .02); o.box((x, .53, s * 1.36), (.52, .08, .2), 'ouro', W, None, .02)
    for x in (-2.5, -1.9, -1.3): o.box((x, 1.6, s * .93), (.36, .22, .08), 'brilho', W, rot(x=-s * .16), .02)
# grelha da fornalha na frente
for z in (-.42, -.14, .14, .42): o.box((-.15 - abs(z) * .45, 1.52, z), (.1, .5, .16), 'brilho_brasa', W, None, .02)
# chaminés
for x, z, ht, r in ((-2.5, .0, 4.7, .58), (-1.0, .0, 3.9, .5)):
    R = rot(z=.1); c = V((x, 1.9, z))
    o.lathe([(r * 1.35, 0), (r * 1.3, .25), (r, .45), (r * .94, ht * .8), (r * 1.25, ht * .9), (r * 1.3, ht), (r * 1.05, ht), (r * .8, ht * .86), (r * .7, ht * .8)], 'aco', (.62, .6, .64), 16, c, R)
    o.lathe([(0, ht * .84), (r * .8, ht * .85)], 'brilho_brasa', W, 16, c, R)
    o.lathe([(r * 1.0, ht * .52), (r * 1.0, ht * .72)], 'time', W, 16, c, R); 
    for y in (.5, .74, .9): ringat(o, c + R @ V((0, ht * y, 0)), r * (1.02 if y < .8 else 1.24), .06, 'ouro', R, 16)
    for s in S2: o.tube([c + R @ V((0, ht * .74, s * r)), h.p((x + 5.2 - .6) / 10.6, 0, s)], .025, 'corda', W, 4, False)
# canhão de proa giratório
c = V((2.55, -.1, 0)); o.lathe([(1.0, -.4), (1.0, .1), (.82, .3), (.8, .42), (0, .42)], 'aco', W, 18, c); ringat(o, c + V((0, .16, 0)), .98, .07, 'ouro')
o.mesh(blob([(c + V((-.1, .75, 0)), (.75, .52, .66), None)], .1, 4, 260), 'aco', lambda p, n: W)
o.lathe([(.8, .4), (.82, .5), (.74, .62), (.7, .62)], 'time', W, 20, c)
for i in range(10): a = TAU * i / 10; o.lathe([(.07, -.02), (.05, .04), (0, .06)], 'ouro', W, 6, c + V((math.cos(a) * .9, .36, math.sin(a) * .9)))
for z in (-.42, 0, .42): o.tube([c + V((-.1 + math.cos(a) * .77 * math.sqrt(1 - (z / .7) ** 2), .72 + math.sin(a) * .54 * math.sqrt(1 - (z / .7) ** 2), z)) for a in [math.pi * k / 12 for k in range(13)]], .045, 'ouro', W, 5)
R = rot(z=-math.pi / 2 + .22)
o.lathe([(.36, 0), (.36, .9), (.3, 1.0), (.27, 2.2), (.38, 2.35), (.4, 2.75), (.24, 2.78), (.22, 2.2), (0, 2.2)], 'ferro', W, 14, c + V((.2, .8, 0)), R)
for y in (.95, 2.32): ringat(o, c + V((.2, .8, 0)) + R @ V((0, y, 0)), .37, .055, 'ouro', R, 14)
o.lathe([(0, 2.24), (.21, 2.25)], 'brilho_brasa', W, 12, c + V((.2, .8, 0)), R)
for u in (.42, .7):
    for s in S2: gun(o, h, u, s, -.45, 1.15)
# blindagem com vida: rebites, portas, manômetros, escadas, caldeira, engrenagens
for s in S2:
    f = lambda x, y, k=0: V((x, y, s * (1.45 - .168 * (y + .45) + .03 + k)))
    for x0, x1 in ((-3.6, -2.75), (-2.65, -.2), (-.1, 1.1)):
        for y in (-.3, 1.0): rivets(o, line(f(x0, y), f(x1, y), max(3, int((x1 - x0) / .28))), (0, .17, s), .05, 'ouro', W)
    for x in (-2.7, -.15): o.box(f(x, .35), (.12, 1.5, .08), 'ferro', W, rot(x=-s * .166), .02)
    o.box(f(-1.45, .18, .02), (.66, 1.05, .1), 'cobre', (.8, .8, .8), rot(x=-s * .166), .06); rivets(o, [f(-1.45 + a, .18 + b, .08) for a in (-.25, .25) for b in (-.42, 0, .42)], (0, .17, s), .045, 'ouro', W)
    o.lathe([(.15, 0), (.18, .04), (.12, .07), (.12, .03), (0, .03)], 'ouro', W, 12, f(-1.45, .35, .08), rot(x=s * (math.pi / 2 - .16))); o.lathe([(0, .035), (.11, .036)], 'brilho', W, 12, f(-1.45, .35, .08), rot(x=s * (math.pi / 2 - .16)))
    for x, r in ((-.55, .3), (.02, .22)):          # manômetros
        R = rot(x=s * (math.pi / 2 - .16)); c = f(x, .55, .04); o.lathe([(r, 0), (r * 1.12, .06), (r * .9, .1), (r * .85, .05), (0, .05)], 'ouro', W, 16, c, R); o.lathe([(0, .055), (r * .82, .056)], 'marfim', W, 16, c, R)
        o.box(c + R @ V((0, .08, -.3 * r)), (.03, .02, r * .8), 'papel', W, R @ rot(y=.7), 0)
    for i in range(12): a = TAU * i / 12; o.box(V((1.0, .25, s * 1.33)) + V((math.cos(a) * .42, math.sin(a) * .42, 0)), (.15, .13, .14), 'ouro', W, rot(z=a), .02)      # engrenagem
    ringat(o, (1.0, .25, s * 1.33), .32, .08, 'ouro', rot(x=math.pi / 2), 18)
    for i in range(4): a = math.pi * i / 4; o.tube([V((1.0, .25, s * 1.33)) - V((math.cos(a), math.sin(a), 0)) * .3, V((1.0, .25, s * 1.33)) + V((math.cos(a), math.sin(a), 0)) * .3], .035, 'cobre', W, 5)
    for u in (.2, .34, .5, .78, .9): rivets(o, [h.p(u + .012 * k, .3, s, .09) for k in range(-3, 4)], (0, 0, s), .045, 'ouro', W)
    pr = [V((x, 1.12, s * 1.12)) for x in (-3.25, -2.6, -.6, .1, .8)]      # guarda-corpo
    for q in pr: o.tube([q, q + V((0, .5, 0))], .035, 'ouro', W, 5)
    for a, b in ((0, 1), (2, 4)): o.tube([pr[a] + V((0, .5, 0)), pr[b] + V((0, .5, 0))], .04, 'ouro', W, 5); o.tube([pr[a] + V((0, .27, 0)), pr[b] + V((0, .27, 0))], .025, 'ouro', W, 5)
    q = h.p(.9, .35, s, .16); o.tube([q + V((0, .5, 0)), q + V((0, -.45, 0))], .06, 'ferro', W, 6); stube(o, [q + V((-.4, -.1, 0)), q + V((-.2, -.42, 0)), q + V((.2, -.42, 0)), q + V((.4, -.1, 0))], [.02, .07, .07, .02], 'ferro', W, 6, 4); o.tube([q + V((-.2, .3, 0)), q + V((.2, .3, 0))], .045, 'ferro', W, 5)
for i in range(13): y = .75 + i * .27; c = V((-1.0, 1.9, 0)) + rot(z=.1) @ V((.53, y, 0)); o.box(c, (.04, .035, .3), 'ouro', W, None, 0) if y < 3.3 else None      # escada da chaminé
o.lathe([(0, -.75), (.42, -.7), (.5, -.5), (.5, .5), (.42, .7), (0, .75)], 'cobre', W, 14, (.35, 1.42, 0), rot(z=math.pi / 2)); [ringat(o, (.35 + x, 1.42, 0), .5, .05, 'ouro', rot(z=math.pi / 2), 14) for x in (-.4, 0, .4)]
stube(o, [(.6, 1.9, 0), (.65, 2.25, 0), (.3, 2.4, 0), (-.1, 2.3, 0)], [.09, .09, .09, .09], 'cobre', W, 7, 4); o.lathe([(.05, 0), (.16, .04), (.16, .09), (0, .1)], 'papel', W, 10, (.66, 2.33, 0))
o.box((-4.1, -.05, 0), (.9, .5, 1.3), 'ferro', (1, 1, 1), None, .05)      # carvoeira em brasa
for i in range(26): o.box((-4.1 + random.uniform(-.34, .34), .25 + random.uniform(0, .1), random.uniform(-.52, .52)), (.22, .18, .2), 'brilho_brasa' if i % 4 == 0 else 'ferro', (.35, .32, .32) if i % 4 else W, rot(random.random() * 3, random.random() * 3), .04)
for x, z in ((3.6, .55), (3.75, .15), (1.3, -1.0)): barrel(o, (x, -.3, z), .9)
coil(o, (3.7, -.28, -.45), .22)
# canos de cobre e caixas das rodas
for s in S2:
    o.tube([(-3.4, .2, s * 1.2), (-3.9, .9, s * 1.05), (-3.6, 1.7, s * .8), (-2.8, 1.95, s * .5)], .13, 'cobre', W, 8); o.tube([(.9, -.2, s * 1.1), (.6, .7, s * 1.35), (-.2, 1.25, s * 1.15), (-.7, 1.9, s * .5)], .11, 'cobre', W, 8)
    zc = s * 2.3; cx, cy = -1.0, -.75
    f = lambda t, r, z: V((cx + math.cos(t) * r, cy + math.sin(t) * r, z)); ang = [lerp(-.15, math.pi + .15, i / 14) for i in range(15)]
    grid(o, [[f(t, 2.0, zc - .48) for t in ang], [f(t, 2.0, zc + .48) for t in ang]], 'time', W, V((cx, cy, zc)))
    grid(o, [[f(t, 1.93, zc - .48) for t in ang], [f(t, 1.93, zc + .48) for t in ang]], 'ferro', (.5, .5, .5), lambda m: V((cx, cy, zc)) - m)
    for z in (-.48, .48): o.tube([f(t, 1.98, zc + z) for t in ang], .08, 'ouro', W, 6)
    o.tube([f(math.pi / 2, 2.0, zc - .5), V((cx, .6, s * 1.3))], .1, 'ferro', W, 6)
    o.tube([(cx, cy, s * 1.4), (cx, cy, s * 2.9)], .17, 'ferro', W, 9)
o.box((-5.6, -1.2, 0), (1.0, 2.0, .2), 'aco', W, rot(z=-.08), .05)
o.tube([(-4.4, -.4, 0), (-4.4, 2.9, 0)], [.09, .05], 'ferro', W, 7)
for x in (2.2, -3.4): lantern(o, (x, -2.7, 0), 1.0)
o.finish(.7, 1.6)
DATA['fornalha'] = {'sails': [], 'flags': [[-4.4, 2.6, .7]], 'fin': [-1.0, -.75, 2.3], 'keel': -2.9, 'wheel': True, 'smoke': [[-2.97, 6.6, 0], [-1.4, 5.8, 0]]}
o = Obj('fornalha_nadadeira')
for z in (-.36, .36):
    ringat(o, (0, 0, z), 1.62, .06, 'ouro', rot(x=math.pi / 2), 24); ringat(o, (0, 0, z), 1.0, .05, 'ferro', rot(x=math.pi / 2), 20)
    for i in range(10):
        a = TAU * i / 10; o.tube([(0, 0, z), (math.cos(a) * 1.6, math.sin(a) * 1.6, z)], .05, 'ferro', W, 5)
for i in range(10):
    a = TAU * i / 10; o.box((math.cos(a) * 1.5, math.sin(a) * 1.5, 0), (.62, .09, .82), 'madeira', DECK, rot(z=a), .02)
o.lathe([(0, -.55), (.26, -.5), (.3, 0), (.26, .5), (0, .55)], 'ouro', W, 12, (0, 0, 0), rot(x=math.pi / 2))
o.finish(.35, .6)

# ==================== Assombração: casco podre, costelas, caveira ====================
h = Hull(9.9, 1.6, 2.2, -5.0, .82, (1.5, 1.2), 1.1)
def rot_holes(k, s, n):          # rombos: cada fiada perde um ou dois trechos
    if k in (1, 2): return [(0, 7), (9, 15), (16, n)] if (k + s) % 2 else [(0, 12), (13, n)]
    cuts = sorted(random.sample(range(2, n - 3), 2)); out = []; a = 0
    for c in cuts:
        if c > a: out.append((a, c))
        a = c + random.choice((2, 3, 3))
    if a < n: out.append((a, n))
    return out
o = Obj('fantasma_casco'); hull(o, h, (.44, .46, .46), (.2, .24, .27), hole=rot_holes, wood=(.42, .55, .72), grime=.42)
o.mesh(blob([(V((-1.6, -1.15, 0)), (2.6, .55, .62), None), (V((1.6, -1.0, 0)), (2.2, .45, .5), None)], .16, 6, 500), 'espectro', lambda p, n: W)      # luz de dentro
for i in range(9):               # costelas por fora do casco
    u = lerp(.16, .84, i / 8)
    for s in S2:
        pts = [h.p(u, v, s, .16 + .1 * math.sin(v * 3)) for v in (1, .85, .7, .55, .4, .25)]; tip = pts[-1] + V((-.12, .55, s * .22))
        o.tube(pts + [tip, tip + V((-.12, .5, -s * .12))], [.15, .14, .13, .12, .11, .1, .07, .015], 'osso', W, 7)
for i in range(16):              # espinha na quilha
    u = i / 15; q = h.p(u, 1, 1, .12); o.lathe([(.12, -.16), (.2, -.08), (.13, 0), (.2, .08), (.12, .16)], 'osso', W, 8, q, rot(z=math.pi / 2)); horn(o, q, (-.35, -1, 0), (-.3, 0, 0), .48, .09, 'osso')
# caveira com chifres na proa
H = V((5.75, 1.15, 0))
o.mesh(blob([(H + V((-.15, .3, 0)), (.8, .66, .68), None), (H + V((.5, .02, 0)), (.42, .42, .5), None), (H + V((.72, -.3, 0)), (.36, .24, .4), None), (H + V((.38, .42, .36)), (.4, .13, .27), rot(z=-.55, x=-.35)), (H + V((.38, .42, -.36)), (.4, .13, .27), rot(z=-.55, x=.35))], .07, 4, 1700), 'osso', lambda p, n: W)
o.mesh(blob([(H + V((.42, -1.02, 0)), (.62, .13, .36), rot(z=-.2)), (H + V((-.2, -.72, .4)), (.16, .42, .1), rot(z=.3)), (H + V((-.2, -.72, -.4)), (.16, .42, .1), rot(z=.3))], .06, 3, 700), 'osso', lambda p, n: (.85, .85, .85))
for s in S2:
    o.mesh(blob([(H + V((.64, .16, s * .34)), (.27, .22, .24), None)], .05, 2, 200), 'ferro', lambda p, n: (.03, .04, .04)); o.box(H + V((.85, .16, s * .36)), (.06, .09, .24), 'espectro', W, rot(x=-s * .55, y=-s * .35), .03)
    horn(o, H + V((-.3, .75, s * .42)), (-.5, .7, s * .9), (.35, .75, -.1 * s), 1.6, .2, 'osso', (.6, .55, .5), 9)
    for i in range(5):
        horn(o, H + V((.98 - i * .13, -.44, s * (.08 + i * .075))), (.05, -1, 0), (0, 0, 0), .34 if i != 2 else .48, .06, 'osso'); horn(o, H + V((.9 - i * .13, -.98, s * (.07 + i * .065))), (.05, 1, 0), (0, 0, 0), .25, .05, 'osso')
o.box(H + V((.95, -.02, 0)), (.1, .2, .16), 'ferro', (.05, .06, .06), None, .03)
o.mesh(blob([(H + V((.1, -.68, 0)), (.3, .12, .2), None)], .08, 3, 160), 'espectro', lambda p, n: W)
for s in S2:                     # rachaduras, brasas nos olhos e sobrancelha
    stube(o, [H + V((.1, 1.02, s * .12)), H + V((.3, .86, s * .2)), H + V((.36, .7, s * .12)), H + V((.55, .6, s * .2))], [.01, .025, .025, .01], 'ferro', (.05, .06, .06), 5, 3)
    o.mesh(blob([(H + V((.84, .15, s * .36)), (.11, .1, .13), None)], .035, 2, 120), 'espectro', lambda p, n: W)
    stube(o, [H + V((.98, .16, s * .12)), H + V((.86, .4, s * .3)), H + V((.62, .56, s * .55)), H + V((.3, .62, s * .72))], [.06, .11, .11, .03], 'osso', (.9, .88, .82), 7, 4)
    for i in range(4): horn(o, H + V((-.55 - i * .1, .55 - i * .32, s * (.5 - i * .04))), (-1, .4 - i * .2, s * .7), (0, .2, 0), .7 - i * .1, .09, 'osso', (.7, .66, .58))
for i in range(60):              # cracas agarradas no casco
    u, v, s = random.uniform(.08, .85), random.uniform(.5, .97), random.choice(S2); q = h.p(u, v, s, .07); k = random.uniform(.05, .12); n = (q - V((q.x, 0, 0))).normalized(); o.lathe([(k * 1.3, -.03), (k * .7, k * 1.3), (k * .45, k * 1.3), (k * .3, k * .6), (0, k * .6)], 'osso', random.choice([(.62, .7, .66), (.5, .62, .6), (.75, .74, .66)]), 7, q, V((0, 1, 0)).rotation_difference(n).to_matrix())
for i in range(22):              # algas e trapos pendurados
    u, s = random.uniform(.05, .9), random.choice(S2); q = h.p(u, random.uniform(.0, .55), s, .12); L = random.uniform(.6, 1.7); o.feather(q, (random.uniform(-.25, .05), -1, s * .12), (0, 0, s), L, random.uniform(.12, .24), 'vela', (.2, .34, .3), (.1, .2, .19), 0, .1, 4)
R = rot(z=math.pi / 2)           # timão com esqueleto agarrado
o.lathe([(.4, -.04), (.48, -.04), (.48, .04), (.4, .04), (.4, -.04)], 'casco', (.4, .42, .44), 14, (-3.3, 1.35, 0), R); o.box((-3.38, .7, 0), (.2, 1.3, .24), 'casco', (.4, .42, .44), None, .03)
for i in range(4): a = math.pi * i / 4; d = V((0, math.cos(a), math.sin(a))) * .62; o.tube([V((-3.3, 1.35, 0)) - d, V((-3.3, 1.35, 0)) + d], .035, 'osso', W, 5)
K = V((-3.95, .55, 0)); stube(o, [K, K + V((-.05, .5, 0)), K + V((.02, 1.0, 0)), K + V((.1, 1.3, 0))], [.1, .07, .07, .06], 'osso', W, 6, 3)
for i in range(4): o.tube([K + V((math.cos(a) * .2, .55 + i * .15, math.sin(a) * (.22 + .03 * i))) for a in [TAU * k / 10 for k in range(11)]], .03, 'osso', W, 4, False)
o.mesh(blob([(K + V((.15, 1.52, 0)), (.21, .22, .2), None), (K + V((.25, 1.36, 0)), (.13, .12, .13), None)], .04, 3, 300), 'osso', lambda p, n: W)
for s in S2: o.box(K + V((.34, 1.52, s * .08)), (.05, .08, .08), 'espectro', W, None, .01); stube(o, [K + V((.02, 1.1, s * .26)), K + V((.2, .8, s * .42)), V((-3.32, 1.35 + .15 * s, s * .4))], [.05, .045, .04], 'osso', W, 5, 3)
for x, z in ((1.6, .7), (1.85, -.6)): barrel(o, (x, -.42, z), 1, (.45, .52, .58))
o.box((1.2, -.2, -.1), (.8, .5, .55), 'casco', (.5, .5, .5), rot(y=.3), .04); o.box((1.2, .06, -.1), (.7, .06, .45), 'espectro', W, rot(y=.3), .02)
# castelo de popa quebrado
for s in S2:
    for i in range(7):
        x = -4.7 + i * .42; ht = random.uniform(.8, 1.9); q = h.p((x + 5.0) / 9.9, 0, s); o.box(q + V((0, ht / 2 - .1, -s * .05)), (.34, ht, .12), 'casco', mul((.42, .44, .45), random.uniform(.7, 1.1)), rot(z=random.uniform(-.09, .09), x=-s * .05), .02)
for i in range(7): o.box((-4.85, 1.7 + .2 * math.sin(i * 2.1), -1.05 + i * .35), (.12, 1.8 + .5 * math.sin(i * 3.3), .3), 'casco', mul((.4, .42, .44), random.uniform(.7, 1.1)), None, .02)
for z in (-.55, .55): o.box((-4.93, 1.75, z), (.08, .62, .42), 'espectro', W, rot(x=.12 * z), .02); o.box((-4.96, 1.75, z), (.08, .68, .05), 'ferro', W, None, 0); o.box((-4.96, 1.75, z), (.08, .05, .46), 'ferro', W, None, 0)
sails = []
def dead(x, y, lean, zl, tiers, broken=0):
    top = V((x + lean, y, zl)); f = lambda t: V((x, -.6, 0)).lerp(top, t) + V((.15 * math.sin(t * 5), 0, .1 * math.sin(t * 4)))
    o.tube([f(t) for t in (0, .25, .5, .75, 1)], [.2, .18, .15, .12, .05], 'casco', (.33, .34, .36), 7)
    for i in range(4): a = i * 1.7; horn(o, f(.8 + i * .06), (math.cos(a), .9, math.sin(a)), (0, .2, 0), .6, .05, 'casco', (.33, .34, .36))
    for a, b, w0, w1, tilt in tiers:
        p = f((b + .6) / (y + .6)); X = p.x + .25; d = V((0, tilt, 1)).normalized()
        o.tube([V((X, b, p.z)) - d * (w1 / 2 + .35), V((X, b, p.z)), V((X, b, p.z)) + d * (w1 / 2 + .35)], [.03, .1, .04], 'casco', (.33, .34, .36), 6)
        for s in S2: o.tube([V((X, b, p.z)) + d * s * (w1 / 2 + .2), V((X + .1, b - 1.6 - .4 * s, p.z + s * (w1 / 2 + .5)))], .02, 'corda', W, 3, False)
        sails.append({'p': [list(V((X, b, p.z)) - d * w1 / 2), list(V((X, b, p.z)) + d * w1 / 2), [X + .3, a + tilt * w0 / 2, p.z + w0 / 2], [X + .3, a - tilt * w0 / 2, p.z - w0 / 2]], 'emblem': False, 'gain': .8, 'motif': 2 if x == .3 and a < 2 else 0})
dead(-2.4, 6.3, -.5, .25, [(1.9, 4.6, 3.1, 2.7, .1)]); dead(.3, 8.6, -.3, -.3, [(1.3, 4.5, 4.0, 3.5, -.08), (5.0, 7.3, 2.9, 2.2, .14)]); dead(2.9, 6.0, .35, .2, [(1.6, 4.6, 3.1, 2.4, -.13)])
for u in (.36, .5, .64):
    for s in S2: gun(o, h, u, s, -.62, .9)
for s in S2:                     # correntes penduradas
    for u, n in ((.24, 7), (.72, 9)):
        q = h.p(u, .2, s, .15)
        for i in range(n): ringat(o, q + V((.1 * math.sin(i), -.24 * i, .05 * s * i)), .1, .03, 'ferro', rot(x=(i % 2) * math.pi / 2, z=math.pi / 2), 8)
o.box((-5.5, -1.3, 0), (.8, 2.1, .14), 'casco', (.3, .32, .34), rot(z=-.2), .05)
for x in (1.8, -1.4):            # lanternas de fogo-fátuo
    q = V((x, -3.05, 0)); o.tube([q + V((0, .7, 0)), q + V((0, .25, 0))], .05, 'ferro', W, 5); o.lathe([(0, -.75), (.24, -.35), (.3, 0), (.1, .3), (0, .32)], 'espectro', W, 8, q)
    for i in range(5): a = TAU * i / 5; o.tube([q + V((math.cos(a) * .32, .12, math.sin(a) * .32)), q + V((math.cos(a) * .36, -.25, math.sin(a) * .36)), q + V((0, -.85, 0))], .035, 'ferro', W, 4)
o.finish(.65, 1.6)
DATA['fantasma'] = {'sails': sails, 'cloth': [.50, .53, .58], 'rag': 1.0, 'flags': [[.0, 8.3, .7]], 'fin': [.2, -.5, 1.6], 'keel': -3.2, 'mist': [-2.2, 1.6]}
o = Obj('fantasma_nadadeira')    # asa de osso com membrana rasgada
sh = V((.3, 0, 0)); el = V((.7, .5, 1.5)); o.tube([sh, V((.6, .35, .8)), el], [.17, .12, .14], 'osso', W, 8)
tips = [V((.5, -.35, 4.0)), V((-1.0, -.7, 3.6)), V((-2.0, -.8, 2.7)), V((-2.1, -.6, 1.4))]
for t in tips: m = el.lerp(t, .5) + V((.1, .3, 0)); o.tube([el, m, t, t + (t - m) * .16], [.1, .075, .045, .01], 'osso', W, 6)
fan = [[el.lerp(t, q) + V((.1, .3, 0)) * (4 * q * (1 - q)) for q in (0, .25, .5, .75, .95)] for t in tips] + [[sh.lerp(V((-1.5, -.4, .3)), q) for q in (0, .25, .5, .75, 1)]]
for A, B in zip(fan, fan[1:]):
    rows = []
    for j in range(5):
        t = j / 4; sg = math.sin(t * math.pi); rows.append([A[q].lerp(B[q], t).lerp(el, .34 * sg * (q / 4) ** 2) - V((0, .1 * sg, 0)) for q in range(5)])
    grid(o, rows, 'time', [mul(W, lerp(.95, .45, q / 4)) for j in range(5) for q in range(5)], lambda m: V((0, 1, 0)))
o.finish(.35, .5, 14, 50)

# ==================== Aurora: marfim, ouro e um cristal suspenso ====================
h = Hull(10.4, 1.35, 1.75, -5.1, .55, (1.5, 1.7), 1.7)
o = Obj('aurora_casco'); hull(o, h, (1, 1, 1), (.72, .72, .88), mat='marfim', wood=(1.25, 1.35, 1.5))
stube(o, [(-4.7, 1.2, 0), (-5.5, 1.8, 0), (-6.1, 2.9, 0), (-5.8, 3.9, 0), (-5.1, 4.1, 0), (-4.9, 3.6, 0), (-5.2, 3.35, 0)], [.24, .22, .19, .16, .12, .08, .03], 'ouro', W, 9)      # voluta da popa
stube(o, [(4.5, .9, 0), (5.7, 1.5, 0), (6.35, 2.6, 0), (6.0, 3.6, 0), (5.45, 4.3, 0), (5.75, 4.72, 0)], [.42, .36, .27, .21, .19, .2], 'marfim', W, 10)      # pescoço de cisne
o.mesh(blob([(V((5.75, 4.68, 0)), (.36, .27, .24), None), (V((6.15, 4.55, 0)), (.3, .13, .13), rot(z=-.3))], .06, 5, 420), 'marfim', lambda p, n: W)
o.lathe([(.13, 0), (.09, .3), (0, .55)], 'ouro', W, 7, (6.32, 4.48, 0), rot(z=-math.pi / 2 - .35))
for s in S2:
    o.box((5.92, 4.75, s * .19), (.15, .06, .05), 'cristal', W, rot(z=-.3), .01)
    for i in range(3): horn(o, (5.55 - i * .1, 4.82 - i * .06, s * .1), (-1, .75 - i * .3, s * .3), (0, .35, 0), .85 - i * .12, .055, 'ouro')
    o.tube([(4.0, .9, s * .6), (5.0, 1.1, s * .42), (5.9, 1.7, s * .36), (6.35, 2.6, s * .28)], [.08, .07, .055, .02], 'ouro', W, 6)
rail(o, h, .08, .88, 14, .3)
sw = curve([(4.5, .9, 0), (5.7, 1.5, 0), (6.35, 2.6, 0), (6.0, 3.6, 0), (5.45, 4.3, 0), (5.75, 4.72, 0)], 5)      # penas do pescoço
for i in range(1, 19):
    d = (sw[i + 1] - sw[i - 1]).normalized(); R = lerp(.42, .19, min(1, i / 17)); sd = V((0, 0, 1)); fr = sd.cross(d).normalized()
    for j in range(9):
        a = TAU * (j + .5 * (i % 2)) / 9; nrm = sd * math.cos(a) + fr * math.sin(a); plume(o, sw[i] + nrm * R, -d + nrm * .22, nrm, .5 * R + .2, .55 * R + .08, 'marfim', (.72, .76, .9), W, 0, .14, 3)
for s in S2:                     # asas dobradas nas bochechas da proa
    for r_, (n, L) in enumerate(((7, 2.5), (6, 1.8), (5, 1.15))):
        for i in range(n):
            t = i / (n - 1); q = h.p(.93 - r_ * .008, .06 + t * .30, s, .14 + r_ * .07); plume(o, q, (-1, .32 - t * .5, s * .10), (0, .25, s), L * (1 - .3 * t), .34, 'marfim', (.86, .9, 1), W, .02, .14, 5, (.62, .82, 1.0) if r_ == 0 else None)
    for i in range(6): swirl(o, h, .16 + i * .105, .55, s, .32, flip=-1 if i % 2 else 1, r=.036)
    for i in range(7): q = h.p(.12 + i * .1, .24, s, .1); o.lathe([(.15, -.03), (.17, .03), (.1, .07)], 'ouro', W, 10, q, rot(x=s * math.pi / 2)); o.crystal(q, .09, .22, 'cristal', rot(x=s * math.pi / 2))
    for x in (-2.6, -1.4, 1.6): o.lathe([(.16, 0), (.12, .1), (.05, .2), (.05, .6), (.12, .68), (0, .7)], 'ouro', W, 8, (x, -.42, s * .75)); o.crystal((x, .2, s * .75), .11, .5, 'cristal')
o.box((-.1, -.41, 0), (6.4, .05, .72), 'time', (.8, .8, .8), None, .01); [o.box((-.1, -.40, z), (6.4, .06, .06), 'ouro', W, None, .01) for z in (-.38, .38)]      # tapete
C = V((.2, 3.6, 0))              # anel do cristal
Rx = rot(z=math.pi / 2)
ringat(o, C, 2.05, .13, 'ouro', Rx, 40); ringat(o, C, 2.3, .05, 'ouro', Rx, 40)
for i in range(12):
    a = TAU * i / 12; d = V((0, math.cos(a), math.sin(a))); horn(o, C + d * 2.15, d, (0, 0, 0), .75 if i % 3 == 0 else .4, .09, 'ouro')
    if i % 3 == 0: o.crystal(C + d * 1.8, .1, .35, 'cristal', Matrix.Rotation(a, 3, 'X') @ rot(z=0))
for s in S2: o.tube([h.p(.5, 0, s), V((.2, 1.0, s * 1.5)), C + V((0, -1.6, s * 1.45))], [.16, .13, .1], 'ouro', W, 8)
o.lathe([(.75, -.5), (.7, .1), (.45, .35), (.5, .6), (0, .62)], 'marfim', W, 16, (.2, 0, 0)); ringat(o, (.2, .12, 0), .7, .06, 'ouro')
for x, k in ((-3.6, 1.0), (3.0, .75)):      # pináculos de cristal no convés
    o.lathe([(.55 * k, -.4), (.5 * k, .2), (.3 * k, .4), (.36 * k, .55), (0, .56)], 'marfim', W, 12, (x, .35 if x < 0 else -.1, 0))
    b = V((x, .85 if x < 0 else .35, 0)); o.crystal(b, .28 * k, 2.1 * k, 'cristal')
    for i in range(5): a = TAU * i / 5; d = V((math.cos(a), 1.6, math.sin(a))).normalized(); o.crystal(b + V((math.cos(a), 0, math.sin(a))) * .2 * k, .15 * k, 1.0 * k, 'cristal', V((0, 1, 0)).rotation_difference(d).to_matrix())
sails = []
for s in S2:                     # quatro velas-asa presas ao anel
    for (root, tip, low) in ((V((.5, 4.9, s * 1.2)), V((-1.6, 9.0, s * 4.6)), V((-3.2, 4.0, s * 3.2))), (V((.0, 2.9, s * 1.75)), V((-3.6, 4.4, s * 5.2)), V((-4.0, 1.7, s * 2.2)))):
        m = root.lerp(tip, .5) + V((.75, .5, 0)); o.tube([root, root.lerp(m, .55) + V((.12, .1, 0)), m, m.lerp(tip, .55) + V((.12, .12, 0)), tip, tip + (tip - m) * .1], [.13, .11, .09, .065, .04, .01], 'ouro', W, 7)
        for q in (.35, .7): e = tip.lerp(low, q); o.tube([root, root.lerp(e, .5) + V((.1, .1, 0)), e], [.05, .04, .015], 'ouro', W, 5)
        o.crystal(tip, .11, .5, 'cristal')
        sails.append({'p': [list(m), list(tip), list(low), list(root)], 'emblem': False, 'gain': .35, 'motif': 3})
for u in (.4, .52, .64):
    for s in S2: gun(o, h, u, s, -.5, .85)
for x, k in ((1.9, 1.0), (.2, 1.5), (-1.6, 1.0)): lantern(o, (x, -2.0 - .3 * k, 0), k)
o.finish(.55, 1.4)
DATA['aurora'] = {'sails': sails, 'cloth': [.86, .90, 1.0], 'flags': [], 'fin': [.2, -.35, 1.3], 'keel': -3.0, 'spin': [.2, 3.6, 0]}
fin('aurora_nadadeira', 3.7, 1.7)
o = Obj('aurora_giro')
o.crystal((0, -.75, 0), .74, 2.2, 'cristal_time'); o.crystal((0, -.72, 0), .54, .85, 'cristal_time', rot(x=math.pi))
for i in range(6):               # lascas em órbita
    a = TAU * i / 6; o.crystal((math.cos(a) * 1.15, math.sin(i * 2.0) * .5 - .2, math.sin(a) * 1.15), .1, .5, 'cristal', rot(z=math.cos(a) * .4, x=math.sin(a) * .4))
ringat(o, (0, .15, 0), .95, .03, 'ouro', rot(z=.3), 30)
o.finish(.1, .5)
for k in DATA: DATA[k]['file'] = 'navios_novos'; DATA[k].setdefault('glow', [-4, 1.2, 0])
json.dump(DATA, open(os.path.join(ROOT, 'data', 'navios_novos.json'), 'w'), indent=1)
export('navios_novos.glb')
