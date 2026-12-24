"""Galeão e Corveta no mesmo kit do cenário. Proa em +X, convés perto de y = 0, ~13 de comprimento.
Nós: <navio>_casco e <navio>_nadadeira (lado +Z, pivô na raiz). Velas, flâmulas e encaixes vão para data/navios.json
(as velas são montadas no jogo, com o shader que infla e rasga)."""
import sys, os, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from estaleiro import *
reset(); random.seed(5)
DATA = {}

# ==================== Galeão ====================
h = Hull(9.6, 1.75, 2.35, -4.6, .9, (.9, 1.15), .9)
o = Obj('galeao_casco'); hull(o, h, (.98, .7, .42), (.72, .42, .26))
c = V((-4.55, 0, 0))        # torreão redondo da popa, em dois andares com cúpula de cobre
o.lathe([(0, -1.9), (.5, -1.75), (1.2, -1.15), (1.72, -.55), (1.78, -.3)], 'casco', (.72, .42, .27), 22, c)
o.lathe([(1.68, -.3), (1.68, 1.2), (1.68, 1.3), (1.98, 1.42), (1.98, 1.55), (0, 1.56)], 'casco', (.86, .55, .36), 22, c)
for y, r in ((-.3, 1.78), (.02, 1.74), (1.24, 1.8)): o.lathe([(r - .1, y - .09), (r + .06, y - .05), (r + .06, y + .05), (r - .1, y + .09)], 'ouro', W, 22, c)
windows(o, c, 1.68, .62, 13, .42, .74, lambda a: math.cos(a) > .72)
for i in range(18):
    a = TAU * i / 18; o.lathe([(.05, 0), (.08, .16), (.04, .28), (.06, .42)], 'madeira', DECK, 6, c + V((math.cos(a) * 1.86, 1.55, math.sin(a) * 1.86)))
o.lathe([(1.76, 1.95), (1.96, 1.95), (1.98, 2.06), (1.76, 2.06), (1.76, 1.95)], 'ouro', W, 22, c)
o.lathe([(1.18, 1.55), (1.18, 2.6), (1.36, 2.72), (1.36, 2.82)], 'casco', (.86, .55, .36), 18, c)
windows(o, c, 1.18, 2.1, 9, .4, .66)
o.lathe([(1.34, 2.72), (1.46, 2.78), (1.34, 2.86)], 'ouro', W, 18, c)
dome = [(1.36, 2.82), (1.36, 3.05), (1.26, 3.4), (1.02, 3.75), (.62, 4.02), (.2, 4.15), (0, 4.17)]
o.lathe(dome, 'cobre', W, 18, c)
for i in range(9):
    a = TAU * i / 9; o.tube([c + V((math.cos(a) * (r + .02), y + .01, math.sin(a) * (r + .02))) for r, y in dome[:6]], .055, 'ouro', W, 5)
o.lathe([(.28, 4.1), (.32, 4.2), (.12, 4.3), (.2, 4.45), (.07, 4.6), (0, 5.1)], 'ouro', W, 8, c)
for u in (.3, .42, .54, .66):
    for s in (-1, 1): gun(o, h, u, s, -.62)
rail(o, h, .2, .36, 5); rail(o, h, .78, .95, 5, .34)
M = [(-2.3, 6.2, None), (.2, 8.0, 5.1), (2.7, 6.9, None)]
for x, y, nest in M: mast(o, x, -.6, y, .19, nest)
sails = []
for (x, y, nest), specs in zip(M, ([(1.4, 3.5, 3.0, 2.5), (3.8, 5.4, 2.3, 1.9)], [(1.2, 4.2, 4.1, 3.4), (5.6, 7.3, 3.0, 2.3)], [(1.5, 3.9, 3.5, 2.9), (4.2, 6.0, 2.6, 2.0)])):
    for i, (a, b, w0, w1) in enumerate(specs):
        yard(o, x + .22, b, w1 + .5)
        X = x + .3; main = x == .2 and i == 0
        sails.append({'p': [[X, b, -w1 / 2], [X, b, w1 / 2], [X + .25, a, w0 / 2], [X + .25, a, -w0 / 2]], 'emblem': main, 'gain': 1.0})
        for s in (-1, 1): o.tube([(X + .2, a, s * w0 / 2), h.p(max(.05, (x - 1.2 - h.x0) / h.L), 0, s)], .02, 'corda', W, 3, False)
for x, y, u in ((-2.3, 5.5, .2), (.2, 5.0, .46), (2.7, 6.1, .72)):
    for s in (-1, 1): shroud(o, (x, y, 0), h, u - .045, u + .045, s)
o.tube([(4.4, .75, 0), (5.9, 1.75, 0), (7.3, 2.6, 0)], [.2, .15, .07], 'madeira', BEAM, 8)
o.lathe([(.08, 0), (.1, .06), (0, .2)], 'ouro', W, 6, (7.3, 2.6, 0), rot(z=-1.0))
sails.append({'p': [[3.0, 6.3, 0], [3.0, 6.3, 0], [3.9, 1.7, 0], [7.0, 2.55, 0]], 'emblem': False, 'gain': .45})
for a, b in (((-2.3, 6.1, 0), (.2, 7.0, 0)), ((.2, 7.8, 0), (2.7, 6.0, 0)), ((2.7, 6.8, 0), (7.2, 2.6, 0)), ((-2.3, 6.1, 0), (-4.3, 4.0, 0))): o.tube([a, V(a).lerp(V(b), .5) - V((0, .2, 0)), b], .025, 'corda', W, 4, False)
leao(o, (6.15, .95, 0), .95); costado(o, h)
for s in (-1, 1):
    ancora(o, h.p(.83, .3, s, .16) + V((0, -.2, 0)), .8, s); o.tube([h.p(.83, .12, s, .14), h.p(.83, .02, s, .1)], .04, 'ferro', W, 5)
    stube(o, [h.p(.86, .16, s, .1), h.p(.93, .1, s, .12), (5.4, .55, s * .22), (5.9, .5, s * .1)], [.05, .1, .09, .04], 'ouro', W, 7)
for i in range(3): a = math.pi + (i - 1) * .75; lanterna_popa(o, c + V((math.cos(a) * 1.95, 2.35 + (.35 if i == 1 else 0), math.sin(a) * 1.95)), 1.15 if i == 1 else .95)
coil(o, (1.0, -.42, -.8)); coil(o, (-1.6, -.42, .7), .22); barrel(o, (2.0, -.42, -.75), .9)
o.box((1.45, -.42, 0), (1.0, .16, .9), 'madeira', BEAM, None, .04)          # escotilha
for z in (-.25, 0, .25): o.box((1.45, -.32, z), (.9, .06, .09), 'ferro', W, None, 0)
for x in (-1.2, 1.9): o.lathe([(.2, 0), (.27, .28), (.2, .56), (0, .56)], 'madeira', DECK, 9, (x, -.42, .75))
o.box((-5.6, -1.9, 0), (1.0, 1.9, .16), 'madeira', BEAM, rot(z=-.12), .05); o.box((-5.65, -1.3, 0), (1.06, .16, .22), 'ouro', W, rot(z=-.12), .03)
o.lathe([(.3, 0), (.42, .15), (.34, .9), (.2, 1.1), (0, 1.1)], 'ouro', W, 12, (-4.5, -2.25, 0), rot(z=math.pi / 2))
for x in (1.8, -.9): lantern(o, (x, -3.1, 0), 1.0)
o.finish(.7, 1.6)
DATA['galeao'] = {'sails': sails, 'flags': [[x, y - .3, .6] for x, y, _ in M], 'fin': [.9, -.55, 1.7], 'glow': [-4.5, 1.2, 0], 'keel': -3.3}
fin('galeao_nadadeira', 3.6, 2.1)

# ==================== Corveta ====================
h = Hull(9.2, 1.55, 2.0, -4.9, .8, (.85, .95), 1.1)
o = Obj('corveta_casco'); hull(o, h, (.9, .58, .36), (.62, .36, .24))
o.box((-4.0, .5, 0), (1.5, .12, 2.1), 'madeira', DECK, None, .03)               # tombadilho
rail(o, h, .0, .26, 7, .44)
o.tube([h.p(0, 0, -1) + V((0, .44, 0)), h.p(0, 0, 0) + V((-.25, .46, 0)), h.p(0, 0, 1) + V((0, .44, 0))], .075, 'ouro', W, 6)
windows(o, (-3.75, 0, 0), 1.25, -.2, 9, .34, .42, lambda a: math.cos(a) > -.8)
o.box((-3.6, .9, 0), (.2, .8, .26), 'madeira', BEAM, None, .04)                  # timão
R = rot(z=math.pi / 2)
o.lathe([(.36, -.04), (.44, -.04), (.44, .04), (.36, .04), (.36, -.04)], 'ouro', W, 14, (-3.42, 1.25, 0), R)
for i in range(4):
    a = math.pi * i / 4; d = V((0, math.cos(a), math.sin(a))) * .56
    o.tube([V((-3.42, 1.25, 0)) - d, V((-3.42, 1.25, 0)) + d], .035, 'madeira', DECK, 5)
for u in (.36, .5, .64):
    for s in (-1, 1): gun(o, h, u, s, -.55, .92)
mast(o, .6, -.6, 7.4, .2)
yard(o, .85, 3.9, 3.7)
o.tube([(1.0, 3.3, .22), (-1.7, 5.4, .22), (-4.0, 7.3, .22)], [.07, .12, .05], 'madeira', BEAM, 7)      # carangueja inclinada
o.tube([(.6, 1.05, .2), (-4.6, 1.75, .2)], [.12, .07], 'madeira', BEAM, 7)                               # retranca
for q in ((1.0, 3.3, .22), (-4.0, 7.3, .22), (-4.6, 1.75, .2)): o.lathe([(0, -.1), (.1, 0), (0, .1)], 'ouro', W, 6, q)
sails = [{'p': [[-3.9, 7.1, .22], [.35, 3.7, .22], [.35, 1.2, .2], [-4.4, 1.9, .2]], 'emblem': True, 'gain': .6},
         {'p': [[.95, 3.85, -1.6], [.95, 3.85, 1.6], [1.25, 1.15, 1.85], [1.25, 1.15, -1.85]], 'emblem': False, 'gain': .9},
         {'p': [[1.0, 6.4, 0], [1.0, 6.4, 0], [2.9, 1.7, 0], [6.7, 2.35, 0]], 'emblem': False, 'gain': .5}]
for s in (-1, 1): shroud(o, (.6, 5.6, 0), h, .52, .64, s, 3, 8)
o.tube([(4.3, .6, 0), (5.6, 1.6, 0), (7.0, 2.45, 0)], [.18, .14, .06], 'madeira', BEAM, 8)
for a, b in (((.6, 7.2, 0), (6.9, 2.4, 0)), ((.6, 7.2, 0), (-3.9, 7.2, .2)), ((-4.0, 7.2, .2), (-4.6, 1.9, .2))): o.tube([a, b], .025, 'corda', W, 4, False)
falcao(o, h, (5.75, .85, 0), .95); costado(o, h, (.12, .3))
for s in (-1, 1): lanterna_popa(o, h.p(.0, 0, s) + V((-.1, .75, 0)), .9)
coil(o, (1.6, -.42, .5)); barrel(o, (-2.2, -.42, .7), .85)
for s in (-1, 1): stube(o, [h.p(.0, .1, s, .05), h.p(0, .3, s, .3) + V((-.5, .1, 0)), h.p(0, .3, s, .5) + V((-1.2, .5, 0)), h.p(0, .3, s, .35) + V((-1.7, 1.1, 0))], [.08, .12, .08, .01], 'ouro', W, 7)
o.box((-1.4, -.4, 0), (1.1, .14, .9), 'madeira', BEAM, None, .04)
for z in (-.25, 0, .25): o.box((-1.4, -.31, z), (.95, .06, .09), 'ferro', W, None, 0)
o.box((2.6, -.2, .4), (.55, .5, .5), 'madeira', DECK, rot(y=.3), .04); o.lathe([(.2, 0), (.26, .26), (.2, .52), (0, .52)], 'madeira', DECK, 9, (2.4, -.42, -.45))
o.box((-5.25, -1.3, 0), (.9, 1.7, .14), 'madeira', BEAM, rot(z=-.2), .05); o.box((-5.2, -.8, 0), (.95, .14, .2), 'ouro', W, rot(z=-.2), .03)
lantern(o, (.4, -2.7, 0), 1.15)
o.finish(.7, 1.6)
DATA['corveta'] = {'sails': sails, 'flags': [[.6, 6.9, .75]], 'fin': [.1, -.5, 1.5], 'glow': [-3.9, 1.0, 0], 'keel': -2.9}
fin('corveta_nadadeira', 3.3, 1.8)
json.dump(DATA, open(os.path.join(ROOT, 'data', 'navios.json'), 'w'), indent=1)
export('navios.glb')
