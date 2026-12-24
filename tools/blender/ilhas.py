"""Ilhas do Skyfall. blender -b -P tools/blender/ilhas.py -- NOME   (nomes: fim do arquivo)
Cada uma gera assets/models/NOME.glb e data/ilhas/NOME.json. Depois: Godot --headless --import (tools/testes/ilha.sh faz tudo)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ilha_base as B
from lib import *

def cidade(nome, sem):
    B.conf(60.0, sem, fa=2.25 + sem * .5, ruas=[q + sem * .23 for q in (.35, 1.75, 3.55, 4.75)], anel=24.5, praca=10.5, rua_ate=54); globals().update(vars(B))
    rocha()
    random.seed(31 + sem)
    lotear((((15.6, 17.8), 60, (5.0, 7.0)), ((31, 34), 150, (6.0, 9.0)), ((41, 47), 160, (5.5, 8.0))), 25, lambda i: (2 if i % 3 == 0 else 1, (0.05, .2, .9, .25, .75)[i % 5]))
    if sem == 0:
        torre(V((0, 0, 0)), 5.6, 31, 3, .62); torre(pol(41, .95), 3.3, 17, 8, .7); torre(pol(42, 5.35), 3.3, 20, 12, .45); torre(pol(39, 3.05), 3.0, 14, 15, .75)
        for k in range(3):      # contrafortes da torre central
            a = .5 + TAU * k / 3; o.box(pol(6.8, a, 4.0), (2.4, 8.5, 1.5), 'parede_sf', ped(), rot(y=-a, z=.13), .15)
    else:      # no lugar da torre, um domo de colunas em volta da fonte seca
        for k in range(10): coluna(pol(8.2, TAU * k / 10), 6.5, .75, 1.0 if k % 4 else .45)
        for k in range(10):
            if k % 4 and (k + 1) % 4 and k + 1 < 10: a = TAU * (k + .5) / 10; o.box(pol(7.9, a, alto(0, 8) + 7.6), (1.3, .9, 5.4), 'parede_sf', ped(1.04), rot(y=-a), .08)
        o.lathe([(3.6, 0), (3.8, .3), (3.7, 1.3), (3.1, 1.3), (3.0, .5), (.9, .5), (.7, 3.4), (1.7, 3.8), (1.6, 4.2), (0, 3.9)], 'parede_sf', ped(), 18, (0, alto(0, 0) - .2, 0))
        torre(pol(43, 1.9), 3.6, 24, 21, .5); torre(pol(41, 5.6), 3.2, 15, 25, .75); torre(pol(40, 3.75), 3.0, 18, 29, .6)
    gramado()
    # muralha quebrada na beirada, com arcos
    random.seed(17)
    for k in range(66):
        a = TAU * k / 66; r = borda(a) - 5.0; p = pol(r, a)
        if any(abs((a - b + math.pi) % TAU - math.pi) < .1 for b in RAD) or abs(fenda(p.x, p.z)) < 6: continue
        m = n3(math.cos(a) * 3, math.sin(a) * 3, 9)
        if m < -.02: continue
        b = pol(borda(a + TAU / 66) - 5.0, a + TAU / 66); d = b - p; h = (1.4 + 5.5 * smooth(0, .4, m)) * random.uniform(.75, 1.05); y = alto(p.x, p.z) - .7
        o.box((p + b) / 2 + V((0, y + h / 2, 0)), (d.length * 1.03, h, 1.5), 'parede_sf', ped(), rot(y=math.atan2(-d.z, d.x)), 0)
        if h > 4 and k % 2: o.box((p + b) / 2 + V((0, y + h + .4, 0)), (d.length * .5, .95, 1.5), 'parede_sf', ped(1.05), rot(y=math.atan2(-d.z, d.x)), 0)
        if random.random() < .45: folhas((p + b) / 2 + V((0, y + h * .7, 0)), pol(-1, a), 20, .9, .6)
    for b in RAD:           # portais das ruas
        p = pol(29.5, b); y = alto(p.x, p.z) - .4; M = rot(y=-b); u = 9
        if abs(fenda(p.x, p.z)) < 6: continue
        for s in (-1, 1): o.box(p + V((0, y + 2.6, 0)) + M @ V((0, 0, s * 3.3)), (1.7, 5.4, 1.5), 'parede_sf', ped(), M, .12)
        for i in range(u):
            t = math.pi * (i + .5) / u
            if b == RAD[2] and i in (3, 4, 5): continue
            o.box(p + V((0, y + 5.2, 0)) + M @ V((0, math.sin(t) * 3.2, math.cos(t) * 3.2)), (1.6, 1.25, 1.35), 'parede_sf', ped(1.03), M @ rot(x=-t + math.pi / 2), .06)
        folhas(p + V((0, y + 7, 0)), (0, 1, 0), 40, 1.4, .6)


    # ponte sobre a fenda
    c = FN * 35; c = c - FN * (fenda(c.x, c.z)); y0, y1 = alto(*(c - FN * 5).xz), alto(*(c + FN * 5).xz); M = rot(y=-FA)
    for i in range(13):
        t = i / 12; p = c + FN * lerp(-5.5, 5.5, t); y = lerp(y0, y1, t) + 1.3 * math.sin(t * math.pi)
        o.box(p + V((0, y - .35, 0)), (.98, .75, 4.4), 'parede_sf', ped(), M, .05)
        for s in (-1, 1):
            if not (s == 1 and 4 < i < 9): o.box(p + V((0, y + .4, 0)) + FT * s * 2.0, (.95, 1.0, .5), 'parede_sf', ped(1.05), M, .05)

    pier(RAD[0]); random.seed(3); entulho(150); random.seed(23); cipos(95)
    salvar(nome, [(9, 26, .5), (34, 50, 0)], 34, (0, 1, 2))

def fortaleza(nome, sem):
    """A Fortaleza do Céu: castelo vertical sobre um penhasco, com cidade murada em volta e quatro cais.
    De baixo para cima: muralha com torres, cidade, escadarias, penhasco, muro alto, salões, torres desiguais e a torre-mestra."""
    CR = [0.0, math.pi / 2, math.pi, -math.pi / 2]; HP = 21.0
    def penha(x, z):
        r, a = math.hypot(x, z), math.atan2(z, x); c, t = math.cos(a), math.sin(a)
        n = 2.6 * B.n3(c * 2.2, t * 2.2, 14) + 1.3 * B.n3(c * 6, t * 6, 15)
        return HP * (.42 * smooth(39.5 + n, 36.5 + n, r) + .58 * smooth(36.0 + n, 32.5 + n * .5, r))      # dois lances, com um degrau no meio
    B.conf(92.0, 7, ruas=CR, anel=47, praca=0, rua_ate=86, fp=1.35, tris=44000, chato=2.4, rel=penha, pedra=(.68, .74, .9), telhas=[(.2, .25, .36), (.26, .27, .36), (.34, .2, .2)]); globals().update(vars(B))
    rocha(); random.seed(12); ARD, VERM = (.17, .22, .34), (.6, .09, .08)
    y = alto(0, 0); solido(V((0, 0, 0)), 34.0, y + 1)
    o.lathe([(31.5, -3), (32.0, -.4), (31.6, .25), (0, .3)], 'parede_sf', ped(.92), 64, (0, y, 0)); y += .3
    def estandarte(p, a, alt_, larg):      # pano comprido, preso no alto
        M = rot(y=-a); q = [V(p) + M @ V((.25 + .35 * math.sin(k * 1.1), -alt_ * k / 7, z * larg / 2)) for k in range(8) for z in (-1, 1)] + [V(p) + M @ V((.2, -alt_ * 1.12, 0))]
        o.raw(q, [[2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2] for k in range(7)] + [[14, 15, 16]], 'telha_sf', [mul(VERM, 1.15 - .05 * (k // 2)) for k in range(17)])
        o.box(V(p) + M @ V((.3, .1, 0)), (.3, .3, larg * 1.25), 'ouro', W, M, 0)
    def ponte(a, b, larg=2.6, flecha=5.0):      # passarela com arco por baixo
        a, b = V(a), V(b); d = b - a; L = math.hypot(d.x, d.z); n = max(5, int(L / 1.6)); M = rot(y=math.atan2(-d.z, d.x))
        for k in range(n):
            f = (k + .5) / n; p = a + d * f; baixo = 1.0 + flecha * (2 * f - 1) ** 2
            o.box(p - V((0, baixo / 2, 0)), (L / n * 1.02, baixo, larg), 'parede_sf', ped(), M, 0)
            for s in (-1, 1): o.box(p + M @ V((0, .5 if k % 2 else .8, s * (larg / 2 - .15))), (L / n * 1.02, 1.0 if k % 2 else 1.6, .4), 'parede_sf', ped(1.05), M, 0)
    # torre-mestra: base com contrafortes, corpo, coroa e agulha
    O = V((0, 0, 0)); a1 = torreao(O, 11.5, 27, y, 2.1); a2 = torreao(O, 8.6, 25, a1 - .3, 1.9); a3 = torreao(O, 5.9, 15, a2 - .3, 1.6, (25, ARD))
    for k in range(8):
        a = TAU * (k + .5) / 8; M = rot(y=-a)
        for j, (rr, hh) in enumerate(((15.4, 11), (13.9, 19), (12.7, 25))): o.box(pol(rr, a, y + hh / 2), (1.7, hh, 2.0), 'parede_sf', ped(), M, .06)
        o.box(pol(15.4, a, y + 11.8), (1.3, 1.6, 1.3), 'parede_sf', ped(1.05), M, 0, 0, .1)
    for k in range(4):      # torrinhas penduradas nos cantos
        a = TAU * (k + .5) / 4
        for r, h0, rr, hh, tt in ((9.6, a1 + 15, 2.1, 13, 10), (6.9, a2 + 7, 1.45, 9, 8)):
            o.lathe([(0, -3.4), (rr * .55, -1.8), (rr * 1.1, 0)], 'parede_sf', ped(.95), 12, pol(r, a, h0)); torreao(pol(r, a), rr, hh, h0, 1.25, (tt, ARD), ameias=False, solida=False)
        estandarte(pol(8.9, TAU * k / 4, a1 + 21), TAU * k / 4, 15, 3.2); estandarte(pol(12.0, TAU * (k + .0) / 4, a1 - 3), TAU * k / 4, 12, 4.0)
    bandeira((0, a3 + 26.5, 0), 8, 3.0)
    # torres irmãs, cada uma de um tamanho, ligadas à mestra por pontes
    for a, r, rr, hh, tt, hp in ((.62, 20.5, 4.3, 47, 18, 31), (2.25, 20.0, 3.9, 36, 16, 22), (3.85, 20.5, 4.6, 58, 21, 40), (5.35, 20.0, 3.7, 41, 15, 26)):
        torreao(pol(r, a), rr, hh, y, 1.75, (tt, ARD), ameias=False); bandeira(pol(r, a, y + hh + tt + 1.2), 4.5, 1.6, a=a); q = 11.0 if hp < 27 else 8.2
        ponte(pol(q, a, y + hp), pol(r - rr + .4, a, y + hp)); estandarte(pol(r + rr + .3, a, y + hh - 5), a, 13, 2.8)
    # salões de telhado íngreme entre as torres
    for a, L, wd, hh, ht in ((1.45, 14.5, 9.5, 17, 11), (3.05, 13.5, 8.5, 14, 10), (4.6, 14.5, 9.5, 19, 11), (6.1, 13.5, 8.5, 13, 9)):
        M = rot(y=-a); c = pol(12.5 + L / 2, a, y); nb = 9
        for lado in (-1, 1):
            for k in range(nb):
                x = -L / 2 + L * (k + .5) / nb
                for j in range(6): 
                    if k % 2 and j in (2, 3): continue
                    o.box(c + M @ V((x, hh * (j + .5) / 6, lado * wd / 2)), (L / nb * 1.02, hh / 6, .9), 'parede_sf', ped(), M, 0)
                if k % 2 == 0: o.box(c + M @ V((x, hh * .36, lado * (wd / 2 + .8))), (.9, hh * .72, 1.3), 'parede_sf', ped(.95), M, 0)
        o.box(c + V((0, hh / 2, 0)), (L - .8, hh - .4, wd - .7), 'brilho', W, M, 0)
        for j in range(9):      # frontão com rosácea
            f = (j + .5) / 9; o.box(c + M @ V((L / 2, hh * f, 0)), (1.0, hh / 9, wd + .8), 'parede_sf', ped(), M, 0); o.box(c + M @ V((L / 2, hh + ht * f, 0)), (1.0, ht / 9 * 1.02, (wd + .6) * (1 - f)), 'parede_sf', ped(), M, 0)
        R0 = c + M @ V((L / 2 + .55, hh * .82, 0)); o.lathe([(0, 0), (wd * .2, 0), (0, .06)], 'brilho', W, 16, R0, M @ rot(z=-math.pi / 2)); o.lathe([(wd * .2, -.1), (wd * .27, -.1), (wd * .27, .3), (wd * .2, .3)], 'parede_sf', ped(1.1), 16, R0, M @ rot(z=-math.pi / 2))
        telhado(M, c + V((0, 0, 0)), L + 1.4, wd / 2 + .8, hh, ht, 0); solido(pol(12.5 + L / 2, a), wd * .72, y + hh + ht * .6)
    # muro alto na beira do penhasco, com oito torres esguias
    RI, ni = 30.2, 104
    for k in range(ni):
        a = TAU * k / ni; w = TAU * RI / ni * 1.02
        if min(abs((a - b + math.pi) % TAU - math.pi) for b in CR) < .1: continue
        for j in range(4): o.box(pol(RI, a, y - 1.2 + (j + .5) * 2.4), (1.9, 2.4, w), 'parede_sf', ped(), rot(y=-a), 0)
        o.box(pol(RI + .3, a, y + 8.7), (2.6, .5, w), 'parede_sf', ped(1.05), rot(y=-a), 0)
        if k % 2: o.box(pol(RI + 1.2, a, y + 9.5), (.6, 1.2, w), 'parede_sf', ped(1.05), rot(y=-a), 0)
    for k in range(8):
        a = CR[k // 2] + (.15 if k % 2 else -.15) if k < 8 else 0
        torreao(pol(RI + .6, a), 2.5, 21, y - 6, 1.5, (11, ARD), ameias=False)
        if k % 2: continue
        am = CR[k // 2] + math.pi / 4; torreao(pol(RI + .8, am), 3.3, 25, y - 9, 1.6, (13, ARD), ameias=False)
    for b in CR:         # portão do alto e escadaria que sobe o penhasco
        M = rot(y=-b); o.box(pol(RI - .4, b, y + 3.6), (1.6, 7.4, 5.2), 'escuro_sf', W, M, 0); arco(pol(RI + .3, b), b, 5.2, 4.6, y=y, esp=2.2); o.box(pol(RI + .3, b, y + 10.0), (2.4, 3.4, 8.0), 'parede_sf', ped(), M, .05)
        estandarte(pol(RI + 1.7, b, y + 11.4), b, 3.6, 2.6)
        r1 = 50.5; yb = alto(*pol(r1, b).xz) - .4; n = 30
        for j in range(n):
            f = (j + .5) / n; yy = lerp(y, yb + .4, f); hh = min(yy - yb + 1.5, 11.0); o.box(pol(lerp(RI + 1.6, r1, f), b, yy - hh / 2), ((r1 - RI - 1.6) / n * 1.06, hh, 7.4), 'parede_sf', ped(), M, 0)
            for s in (-1, 1):
                q = pol(lerp(RI + 1.6, r1, f), b, 0) + M @ V((0, 0, s * 3.9)); o.box(q + V((0, yy + .1, 0)), ((r1 - RI - 1.6) / n * 1.06, 2.0, .7), 'parede_sf', ped(1.05), M, 0)
                if j % 10 == 9: o.box(q + V((0, yy + 1.2, 0)), (1.3, 3.4, 1.3), 'parede_sf', ped(1.05), M, .05); o.lathe([(.3, 0), (.5, .6), (.25, 1.1), (0, 1.3)], 'brilho', W, 6, q + V((0, yy + 2.9, 0)))
        ocup.append((pol(43, b), 5.0))
    # muralha de fora: mais alta, com torres grandes
    RM = 60.0; ns = 180; HM = 11.0
    for k in range(ns):
        a = TAU * k / ns; p = pol(RM, a)
        if min(abs((a - b + math.pi) % TAU - math.pi) for b in CR) < .085: continue
        yb = alto(p.x, p.z) - .8; w = TAU * RM / ns * 1.02
        for j in range(4): o.box(p + V((0, yb + HM * (j + .5) / 4, 0)), (3.4 - j * .3, HM / 4, w), 'parede_sf', ped(), rot(y=-a), 0)
        o.box(pol(RM, a, yb + HM + .2), (3.5, .5, w), 'parede_sf', ped(1.04), rot(y=-a), 0)
        if k % 2: o.box(pol(RM + 1.4, a, yb + HM + 1.1), (.7, 1.4, w), 'parede_sf', ped(1.04), rot(y=-a), 0)
        if k % 5 == 0: casas.append([round(p.x, 2), round(p.z, 2), 4.0, round(yb + HM + 1.5, 2)])
    for k in range(8):
        a = CR[k // 2] + (.5 if k % 2 else -.5); torreao(pol(RM, a), 4.4, 21, None, 1.8, (11, ARD), ameias=False); estandarte(pol(RM + 4.8, a, alto(*pol(RM, a).xz) + 17), a, 9, 2.6)
    for b in CR:
        for s in (-1, 1): t = torreao(pol(RM, b + s * .108), 4.4, 22, None, 1.7); bandeira(pol(RM, b + s * .108, t), 6, 1.6, a=b); estandarte(pol(RM + 4.8, b + s * .108, t - 5), b, 9, 2.4)
        arco(pol(RM, b), b, 6.4, 8.0, esp=3.4); o.box(pol(RM, b, alto(*pol(RM, b).xz) + 14.6), (3.4, 4.6, 9.6), 'parede_sf', ped(), rot(y=-b), .06)
        pier(b, 20, 7.0, ())
    lotear((((42, 55), 420, (6.0, 8.5)),), 18, lambda i: (2 if i % 2 else 1, .05))
    gramado(); entulho(60); cipos(130)
    salvar(nome, [(43, 55, 0), (68, 83, 0)], 95, (2, 2, 0, 2, 1), (1.1, 2.1), {'rocha': [.8, .84, .96]}, pico=round(a3 + 26, 1), pico_k=.13)

def montanha(nome, sem):
    """Pico nevado com um segundo cume, cabanas de mineiros e torre de vigia."""
    R0 = 63.0; a2 = 1.1 + sem * 2.1; H = 85.0; c2 = V((math.cos(a2) * 37, 0, math.sin(a2) * 37)); h2, r2 = 36.0, 15.0
    def cume(x, z, h, r, s):
        q, a = math.hypot(x, z), math.atan2(z, x); c, t = math.cos(a), math.sin(a)
        if q > r * 1.5: return 0.0
        n = lambda x_, y_, z_: noise.noise(V((x_ + s * 9.1, y_, z_)))
        torce = a + q * .018      # cristas que descem em curva, com valas entre elas
        c, t = math.cos(torce), math.sin(torce); cr = 1 - 2.4 * abs(n(c * 1.9, t * 1.9, 2)); cr2 = 1 - 2.4 * abs(n(c * 4.6, t * 4.6, 7 + q * .04))
        f = max(0.0, 1 - q / (r * (.86 + .24 * cr + .09 * cr2)))
        return h * f ** 1.28 + (5.5 * (1 - 3 * abs(n(x * .085, z * .085, 3))) + 2.2 * (1 - 3 * abs(n(x * .2, z * .2, 5)))) * smooth(0, .25, f) * smooth(1, .7, f) * h / 85
    def serra(x, z):
        v = cume(x, z, H, 31.0, sem + 1)
        for k in range(3): b = a2 + 1.2 + k * 2.1; v = max(v, cume(x - math.cos(b) * 13, z - math.sin(b) * 13, (52, 40, 30)[k], 20.0, sem + 8 + k))
        return max(v, cume(x - c2.x, z - c2.z, h2, r2, sem + 5))
    B.conf(R0, 11 + sem * 4, ruas=(), fp=1.15, tris=38000, rel=serra, pedra=(.9, .94, 1), telhas=[(.36, .4, .46), (.42, .3, .24)], verde_tom=(.8, .95, 1.0)); globals().update(vars(B))
    rocha(); random.seed(40 + sem)
    for j in range(4): solido(c2, r2 * (1 - (j + .35) / 4), h2 * (j + 1) / 4)
    torre(pol(48, a2 + 2.4), 3.0, 15, 33 + sem, .4)
    lotear((((40, 54), 400, (5.0, 7.0)),), 7, lambda i: (1, .05 if i % 3 else .2))
    b = a2 + 3.6; M = rot(y=-b); p = pol(34, b); y = alto(*pol(38, b).xz)      # boca de mina com trilhos
    o.box(pol(32, b, y + 2.2), (9, 5, 4.4), 'escuro_sf', W, M, 0)
    for j in range(3):
        for s in (-1, 1): o.box(pol(36.8 - j * 1.6, b, y + 2.2) + M @ V((0, 0, s * 2.4)), (.6, 5.4, .6), 'madeira_sf', mad(), M, .05)
        o.box(pol(36.8 - j * 1.6, b, y + 5.0), (.7, .7, 6.0), 'madeira_sf', mad(), M, .05)
    e = borda(b)
    for j in range(int((e - 36) / 1.1)): q = pol(36 + j * 1.1, b); o.box(q + V((0, alto(q.x, q.z) + .1, 0)), (.35, .2, 3.0), 'madeira_sf', mad(), M, 0)
    for s in (-1, 1): o.tube([pol(r, b, alto(*pol(r, b).xz) + .3) + M @ V((0, 0, s * .95)) for r in (36, 41, 46, e - 2)], .1, 'ferro', W, 4)
    pier(b, 13)
    gramado(); entulho(110); cipos(50)
    salvar(nome, [(39, 55, -1)], 52, (2,), (1.3, 2.6), {'rocha': [.72, .8, .95], 'relva': [.8, .95, 1.05], 'neve': 1.0}, pico=H, pico_k=.47)

def ruinas(nome, sem):
    """Templo em degraus, avenida de colunas e um anel de pedra que dá para atravessar voando."""
    CR = [.5 + sem * .7 + TAU * k / 4 for k in range(4)]
    B.conf(52.0, 21 + sem * 3, fa=None, ruas=CR, anel=25, praca=0, rua_ate=47, pedra=(1, .84, .6), verde_tom=(1.45, 1.1, .85)); globals().update(vars(B))
    rocha(); random.seed(60 + sem); M = rot(y=-CR[0]); y = alto(0, 0) - .6
    deg = (16.5, 13.2, 9.9, 6.6) if sem == 0 else (14.5, 10.5, 6.5); hd = 3.3
    for j, q in enumerate(deg):
        n = round(q * 2 / 2.2); w = 2 * q / n
        for lado in range(4):
            Q = M @ rot(y=lado * math.pi / 2)
            for i in range(n):
                for v in (0, 1):
                    if random.random() < (.05 if v == 0 else .16): continue
                    o.box(Q @ V((q - .8, 0, -q + (i + .5) * w)) + V((0, y + j * hd + (v + .5) * hd / 2, 0)), (1.7, hd / 2 * 1.0, w), 'parede_sf', ped(), Q @ rot(y=random.uniform(-.03, .03)), .07, .03)
        o.box((0, y + j * hd + hd / 2 - .1, 0), (2 * q - 1.8, hd, 2 * q - 1.8), 'parede_sf', ped(.85), M, 0)
        if j < 2: casas.append([0, 0, round(q * 1.15, 2), round(y + (j + 1) * hd, 2)])
        else: solido(V((0, 0, 0)), q * 1.15, y + (j + 1) * hd)
    yt = y + len(deg) * hd
    for lado in (0, 2):      # escadarias
        Q = M @ rot(y=lado * math.pi / 2); ns = len(deg) * 5
        for i in range(ns): f = (i + .5) / ns; x = lerp(deg[0] + 3.4, deg[-1] - .6, f); hh = f * len(deg) * hd; o.box(Q @ V((x, 0, 0)) + V((0, y + hh / 2, 0)), ((deg[0] + 4 - deg[-1]) / ns * 1.05, hh + .3, 4.6), 'parede_sf', ped(), Q, 0)
    for k in range(8 if sem == 0 else 6):      # santuário no alto
        n = 8 if sem == 0 else 6; a = CR[0] + TAU * (k + .5) / n; coluna(pol(deg[-1] * .7, a), 5.2, .6, 1.0 if k not in (2, 5) else .5, yt - .3)
    solido(V((0, 0, 0)), deg[-1] * .85, yt + 6.5); o.lathe([(deg[-1] * .92, yt + 6.0), (deg[-1] * .95, yt + 6.9), (deg[-1] * .5, yt + 7.4), (deg[-1] * .5, yt + 6.0)], 'parede_sf', ped(), 8 if sem == 0 else 6)
    o.lathe([(1.5, 0), (1.6, .4), (1.0, .6), (.9, 1.5), (1.3, 1.8), (0, 1.8)], 'parede_sf', ped(), 10, (0, yt, 0)); o.crystal((0, yt + 1.7, 0), .8, 3.0, 'cristal_ambar')
    for b in CR[1::2]:       # avenida
        for r in (22, 28, 34, 40):
            for s in (-1, 1): p = pol(r, b) + rot(y=-b) @ V((0, 0, s * 4.2)); coluna(p, 7.5, .85, random.choice((1, 1, .7, .35)))
    b = CR[0] if sem == 0 else CR[2]; p = pol(39, b); y2 = alto(p.x, p.z); Q = rot(y=-b); ra = 11.0      # anel
    for i in range(30):
        t = TAU * (i + .5) / 30
        if i in (4, 5, 6): continue
        o.box(p + V((0, y2 + 9.0, 0)) + Q @ V((0, math.sin(t) * ra, math.cos(t) * ra)), (2.2, 1.9, TAU * (ra + .95) / 30 * 1.01), 'parede_sf', ped(), Q @ rot(x=-t + math.pi / 2), .08)
        if i % 3 == 0: o.box(p + V((0, y2 + 9.0, 0)) + Q @ V((0, math.sin(t) * ra, math.cos(t) * ra)), (2.4, .7, .7), 'brilho_ambar', W, Q @ rot(x=-t + math.pi / 2), .05)
    ocup.append((p, 5.0))
    for k in range(4):       # obeliscos
        a = CR[0] + TAU * (k + .5) / 4; q = pol(27, a); yq = alto(q.x, q.z) - .5; hh = (15, 9, 15, 12)[k]
        o.box(q + V((0, yq + .6, 0)), (4.2, 1.6, 4.2), 'parede_sf', ped(), rot(y=-a), .12); o.box(q + V((0, yq + 1 + hh / 2, 0)), (2.5, hh, 2.5), 'parede_sf', ped(), rot(y=-a), .08, 0, .62)
        if hh > 12: o.lathe([(1.12, 0), (0, 1.8)], 'ouro', W, 4, q + V((0, yq + 1 + hh, 0)), rot(y=-a + math.pi / 4))
        solido(q, 1.9, yq + hh + 2)
    lotear((((31, 42), 200, (6.0, 8.5)),), 6, lambda i: (1, .9))
    gramado(); entulho(230)
    for k in range(26):
        q = pol(random.uniform(20, 44), random.random() * TAU)
        if dentro(q.x, q.z): folhas(q + V((0, alto(q.x, q.z) + .3, 0)), (0, 1, 0), 34, .8, .6)
    cipos(60)
    salvar(nome, [(20, 30, .2), (32, 45, 0)], 14, (1,), (1.0, 1.7), {'rocha': [1.25, .98, .74], 'relva': [1.45, 1.08, .8], 'chao': [1.08, .9, .66, 0]})

def praia(nome, sem):
    """Ilhota tropical: areia na beirada, coqueiros e cabanas de palha."""
    def areia(x, z): r = math.hypot(x, z) / B.borda(math.atan2(z, x)); return smooth(.68, .8, r + .09 * B.n3(x * .13, z * .13, 4))
    B.conf(29.0, 31 + sem * 3, fp=1.05, tris=14000, mascara=areia, telhas=[(.78, .62, .34), (.7, .54, .3)], verde_tom=(.95, 1.12, .9)); globals().update(vars(B))
    rocha(); random.seed(80 + sem)
    if sem: torre(V((3, 0, -2)), 2.7, 13, 44, .6)
    lotear((((8, 17), 200, (4.6, 5.8)),), 2 if sem else 4, lambda i: (1, .05))
    pier(1.2 + sem * 2, 13, 3.6, (7,) if sem else ())
    for k in range(15 if sem == 0 else 19):
        for _ in range(40):
            p = pol(random.uniform(.55, .93) * R, random.random() * TAU)
            if dentro(p.x * 1.05, p.z * 1.05) and all((p - q).length > s + 1.2 for q, s in ocup): ocup.append((p, .9)); palmeira(p, random.uniform(6, 10.5)); break
    for k in range(9):       # pedras na areia
        p = pol(random.uniform(.75, .95) * R, random.random() * TAU); s = random.uniform(.7, 1.9)
        if dentro(p.x, p.z): o.box(p + V((0, alto(p.x, p.z) + s * .2, 0)), (s * 1.3, s, s), 'parede_sf', mul((.8, .74, .7), random.uniform(.8, 1)), rot(*[random.random() * 3 for _ in range(3)]), s * .25, s * .12)
    gramado(); cipos(34)
    salvar(nome, [(6, 16, -1), (19, 25, .3)], 5, (0, 1), (.9, 1.4), beira=.25, tons={'rocha': [1.12, 1.0, .88], 'relva': [.95, 1.12, .85], 'chao': [1.0, .84, .58, 1.0]})

def farol(nome, sem):
    """Rochedo da borda com farol listrado."""
    B.conf(24.0, 41, ruas=[.8], praca=5.5, fp=1.35, tris=14000, verde_tom=(.9, 1.0, .85), telhas=[(.62, .2, .15)]); globals().update(vars(B))
    rocha(); random.seed(90); c = V((0, 0, 0)); BR, VM = (1, .97, .9), (.72, .17, .13)
    t = torreao(c, 3.3, 21, None, 1.25, None, tons=[BR, VM, BR, VM, BR], afina=.3)
    o.lathe([(1.5, 0), (1.5, 2.7)], 'brilho', W, 10, (0, t, 0)); o.lathe([(2.3, 2.6), (2.4, 2.9), (1.2, 4.2), (0, 4.9)], 'telha_sf', VM, 12, (0, t, 0)); bandeira((0, t + 4.6, 0), 2.4, .7)
    for k in range(8): a = TAU * k / 8; o.tube([pol(1.65, a, t), pol(1.65, a, t + 2.8)], .09, 'ferro', W, 4)
    lotear((((9, 13), 200, (5.0, 6.2)),), 2, lambda i: (1, .05))
    pier(.8, 13, 3.6, ()); gramado(); entulho(40); cipos(30)
    salvar(nome, [(8, 18, -1)], 9, (2, 0), (.9, 1.5), {'rocha': [.86, .86, .92], 'relva': [.9, 1.0, .9]})

def reliquia(nome, sem):
    """Santuário no céu alto: colunas em volta do altar e cristais brotando da rocha."""
    B.conf(12.0, 51, praca=8.0, fp=1.5, tris=9000, pedra=(.96, .93, 1), verde_tom=(.75, 1.05, 1.1)); globals().update(vars(B))
    rocha(); random.seed(70); y = alto(0, 0)
    for j, r in enumerate((4.4, 3.3, 2.3)): o.lathe([(r, 0), (r, .42), (r - .12, .5), (0, .5)], 'parede_sf', ped(), 20, (0, y - .1 + j * .45, 0))
    for k in range(8):
        a = TAU * k / 8; coluna(pol(7.0, a), 5.4, .5, 1.0 if k not in (2, 6) else .4)
        if k in (0, 3, 4, 7): b = a + TAU / 16; o.box(pol(6.6, b, alto(*pol(7, b).xz) + 6.3), (1.0, .7, 5.6), 'parede_sf', ped(1.05), rot(y=-b), .06)
    for k in range(11):      # cristais em volta e pendurados
        a = TAU * k / 11 + random.uniform(-.2, .2); e = borda(a) - .7; h = random.uniform(1.6, 4.4)
        for j in range(3): o.crystal(pol(e - j * .5, a + (j - 1) * .09, alto(*pol(e - 1, a).xz) - .4), h * .14, h * (1 - .28 * j), 'cristal_sf', rot(x=random.uniform(-.35, .35), z=random.uniform(-.35, .35)))
        o.crystal(pol(e * .82, a, -3.6), .5, random.uniform(3, 5), 'cristal_sf', rot(y=-a, z=math.pi - .55))
    gramado(); entulho(16); cipos(14)
    salvar(nome, [], 0, tons={'rocha': [.9, .82, 1.15], 'relva': [.75, 1.05, 1.15]}, fixos=[(0, y + 1.25, 0)])

MODELOS = {'cidade': (cidade, 0), 'cidade_b': (cidade, 1), 'fortaleza': (fortaleza, 0), 'montanha': (montanha, 0), 'montanha_b': (montanha, 1), 'ruinas': (ruinas, 0), 'ruinas_b': (ruinas, 1),
           'praia': (praia, 0), 'praia_b': (praia, 1), 'farol': (farol, 0), 'reliquia': (reliquia, 0)}
nome = sys.argv[-1]; MODELOS[nome][0](nome, MODELOS[nome][1])
