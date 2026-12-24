"""Peças do naufrágio, cortadas do modelo pronto (o navio aprovado não muda).
Lê navios.glb e navios_novos.glb e grava naufragio.glb com, por navio: _popa, _proa (com sobra de 1,1 para a borda lascada do shader),
_mastro0..n (da quebra para cima) e _ferido (navio inteiro sem o mastro que cai com ele ainda voando).
Uso: blender -b -P tools/blender/naufragio.py   e depois --import. As medidas têm de bater com scripts/fx/naufragio.gd."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from estaleiro import *
SOBRA = 1.1
FINO = {'madeira', 'casco', 'laca', 'ouro', 'cobre', 'ferro', 'aco', 'osso', 'marfim', 'jade', 'time'}
CORTA = FINO | {'espectro', 'papel'}


def galeao(m, lo, hi, c, M, n=.6, x_min=-2.95):
    for i, (mx, my, _) in enumerate(M):
        if abs(c.x - mx) < 1.0 and (lo.x > x_min or lo.y > 2.6) and hi.x - lo.x < 2.2 and hi.y > my + .5 and abs(c.z) < n: return i

def corveta(m, lo, hi, c, M):
    if abs(c.z) > .5: return None
    if abs(c.x - .6) < 1.0 and hi.x - lo.x < 1.2 and hi.y > 1.5: return 1 if lo.y >= 3.99 else 0
    if hi.x < 1.6 and lo.x > -5.2 and (c.y > 2.6 or (hi.x - lo.x > 4 and lo.y > .85) or (c.x < -4.3 and abs(c.z - .2) < .05 and c.y > 1.5)): return 1      # carangueja e retranca

def junco(m, lo, hi, c, M):
    dx = hi.x - lo.x
    if abs(c.z) < .3 and dx < 1.0 and hi.y > 1.8:
        for i, (mx, my, _) in enumerate(M):
            if abs(c.x - mx) < .35: return i
    if m in ('madeira', 'ouro') and lo.y > .95 and .1 < c.z < .32 and (dx > 1.2 or dx < .25) and -3.6 < c.x < 4.3: return 0 if c.x < 1.45 and not (c.x > 1.2 and dx > 2) else 1
    if m != 'laca' and c.y > 2.4 and dx < .6 and abs(c.z) < .25 and -3.35 < c.x < 5.2: return 0 if c.x < .5 else 1      # lanternas do varal

def fornalha(m, lo, hi, c, M):
    for i, (mx, my, _) in enumerate(M):
        if lo.y > 1.7 and c.y > 2.3 and hi.x - lo.x < 2.0 and abs(c.x - (mx - .1 * (c.y - 1.9))) < .75 and abs(c.z) < .8: return i

def aurora(m, lo, hi, c, M):
    if hi.y < 1.5 or c.y < 1.2 or c.x > 1.3 or c.x < -4.6 or (abs(c.z) < .5 and c.x < -2.4) or (abs(c.z) < .7 and hi.y < 1.9): return None
    return 1 if c.z > 1.0 and hi.x - lo.x > .35 or c.z > 2.6 else 0

# hull: igual ao do gerador do navio; mastros: (x, altura da quebra, z); cai: o que se perde ainda voando;
# racha: altura em que o mastro se divide em dois; sobre: mastro que fica em cima de outro
NAVIOS = {
    'galeao': {'glb': 'navios.glb', 'hull': (9.6, 1.75, 2.35, -4.6, .9, (.9, 1.15), .9), 'corte': 1.2, 'mastros': [(-2.3, 1.2, 0), (.2, .9, 0), (2.7, 1.1, 0)], 'cai': 2, 'de': galeao},
    'corveta': {'glb': 'navios.glb', 'hull': (9.2, 1.55, 2.0, -4.9, .8, (.85, .95), 1.1), 'corte': -.9, 'mastros': [(.6, 1.0, 0), (.6, 4.0, 0)], 'cai': 1, 'racha': 4.0, 'sobre': {1: 0}, 'de': corveta},
    'junco': {'glb': 'navios_novos.glb', 'hull': (9.8, 1.75, 1.75, -4.9, .98, (1.9, 1.0), .7), 'corte': -.8, 'mastros': [(.35, .95, 0), (3.35, 1.1, 0)], 'cai': 1, 'de': junco},
    'fornalha': {'glb': 'navios_novos.glb', 'hull': (10.6, 1.9, 2.1, -5.2, .86, (.3, .55), 1.1), 'corte': 1.15, 'mastros': [(-2.55, 2.45, 0), (-1.05, 2.45, 0)], 'cai': 1, 'de': fornalha, 'mat': 'aco', 'raio': .55},
    'fantasma': {'glb': 'navios_novos.glb', 'hull': (9.9, 1.6, 2.2, -5.0, .82, (1.5, 1.2), 1.1), 'corte': 1.6, 'mastros': [(-2.5, 1.3, .1), (.25, 1.0, -.1), (3.0, 1.1, .1)], 'cai': 2, 'de': lambda *a: galeao(*a, .75, -3.15), 'claro': (.5, .56, .6)},
    'aurora': {'glb': 'navios_novos.glb', 'hull': (10.4, 1.35, 1.75, -5.1, .55, (1.5, 1.7), 1.7), 'corte': 1.5, 'mastros': [(.2, 1.3, 0), (.25, 3.9, 1.75)], 'cai': 1, 'sobre': {1: 0}, 'de': aurora, 'raio': .14, 'toco': 'ouro'},
}
MAT = 'madeira'
CARVAO = (.16, .1, .08); CLARA = (.95, .72, .46)


def ler(nome):
    """Ilhas do casco em coordenadas do Godot: [(material, [pontos], [cores], [faces])]."""
    ob = bpy.data.objects[nome]; me = ob.data
    bm = bmesh.new(); bm.from_mesh(me)
    lay = bm.verts.layers.float_color or None
    cl = None
    if not lay or not len(lay):
        cl = (bm.loops.layers.float_color.values() or bm.loops.layers.color.values())[0]
        lay = bm.verts.layers.float_color.new('Col')
        for v in bm.verts:
            if v.link_loops: v[lay] = tuple(v.link_loops[0][cl])
    else:
        lay = lay.values()[0]
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
    seen = set(); out = []
    for f0 in bm.faces:
        if f0 in seen: continue
        seen.add(f0); pilha = [f0]; fs = []
        while pilha:
            f = pilha.pop(); fs.append(f)
            for v in f.verts:
                for g in v.link_faces:
                    if g not in seen and g.material_index == f0.material_index: seen.add(g); pilha.append(g)
        ids = {}; ps = []; cs = []; faces = []
        for f in fs:
            for v in f.verts:
                if v not in ids:
                    ids[v] = len(ps); ps.append(V((v.co.x, v.co.z, -v.co.y))); cs.append(tuple(v[lay])[:3])
            faces.append([ids[v] for v in f.verts])
        out.append((me.materials[f0.material_index].name.split('.')[0], ps, cs, faces))
    bm.free()
    return out


def corta(ilha, eixo, em, lado):
    """Fica com o lado (+1 maior, -1 menor) do plano."""
    m, ps, cs, fs = ilha
    bm = bmesh.new(); lay = bm.verts.layers.float_color.new('Col'); vs = []
    for p, c in zip(ps, cs): v = bm.verts.new(p); v[lay] = (*c, 1); vs.append(v)
    for f in fs:
        try: bm.faces.new([vs[i] for i in f])
        except ValueError: pass
    n = V((1, 0, 0)) if eixo == 0 else V((0, 1, 0))
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=n * em, plane_no=n, clear_outer=lado < 0, clear_inner=lado > 0)
    bm.verts.index_update()
    r = (m, [v.co.copy() for v in bm.verts], [tuple(v[lay])[:3] for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces])
    bm.free()
    return r


def poe(o, ilha):
    m, ps, cs, fs = ilha
    if not fs: return
    i = o.mi(m); vs = []
    for p, c in zip(ps, cs): v = o.bm.verts.new(p); v[o.col] = (*c, 1); vs.append(v)
    for f in fs:
        try: fc = o.bm.faces.new([vs[j] for j in f])
        except ValueError: continue
        fc.material_index = i; fc.smooth = True


def lasca(o, a, d, comp, larg, mat=None):
    """Farpa: base larga em a, ponta em a + d * comp, escura na ponta."""
    d = V(d).normalized(); s = d.cross(V((.3, .9, .2))).normalized(); t = d.cross(s)
    b = [a - d * .25 + s * larg * x + t * larg * .45 * y for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    p = a + d * comp + s * larg * random.uniform(-.8, .8)
    o.raw(b + [p], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], mat or MAT, [CLARA] * 4 + [CARVAO])


def toco(o, x, y, z, r, up, mat=None):
    for i in range(9 if r < .3 else 16):
        a = TAU * i / (9 if r < .3 else 16); k = .6 if r < .3 else 1.0
        lasca(o, V((x + math.cos(a) * r * k, y, z + math.sin(a) * r * k)), (math.cos(a) * .22, up, math.sin(a) * .22), random.uniform(.25, .85), min(r * .42, .13), mat)
    if r >= .3: o.lathe([(0, 0), (r * .98, .01)][::1 if up > 0 else -1], 'ferro', (.05, .04, .04), 16, (x, y, z))      # boca preta da chaminé


def boca(o, h, x, lado):
    """Interior exposto: cavernas, dois pisos, antepara queimada e tábuas lascadas. lado +1: a abertura olha para a proa."""
    u = (x - h.x0) / h.L
    for k, rec in enumerate((.02, .075, .13)):      # cavernas
        for s in (-1, 1):
            o.tube([h.p(u - lado * rec, v, s, -.1) for v in (.04, .2, .4, .6, .8, .98)], .085, MAT, mix(CLARA, CARVAO, .25 * k), 6)
    for v, n in ((.3, 7), (.62, 5)):                  # pisos do porão
        a = h.p(u - lado * .06, v, 1, -.12); w = abs(a.z)
        for i in range(n):
            z = -w + (i + .5) * 2 * w / n; c = random.uniform(.5, 1.6)
            o.box((x - lado * (1.5 - c / 2 * .6), a.y, z), (1.6 + c * .5, .08, 2 * w / n * .86), MAT, mul(CLARA, random.uniform(.45, .8)), rot(z=random.uniform(-.03, .03)), .02)
    aro = [h.p(u - lado * .2, v, s, -.06) for s, vs in ((1, (.03, .25, .5, .75, .98)), (-1, (.98, .75, .5, .25, .03))) for v in vs]
    f = tuple(range(len(aro)))
    o.raw(aro, [f, f[::-1]] if False else [f if lado > 0 else f[::-1]], MAT, (.09, .05, .04))
    for v in [i / 15 for i in range(1, 15)]:        # tábuas do costado abertas em farpas
        for s in (-1, 1):
            a = h.p(u - lado * random.uniform(.0, .05), v, s, -.03); fora = h.p(u, v, s, .5) - h.p(u, v, s, 0)
            lasca(o, a, V((lado, 0, 0)) + fora * random.uniform(-.2, .9), random.uniform(.5, 1.5), random.uniform(.08, .15))
    for i in range(9):                               # tábuas do convés
        w = abs(h.p(u, .1, 1, -.1).z); z = lerp(-w, w, (i + .5) / 9)
        lasca(o, V((x - lado * random.uniform(.1, .5), -.46, z)), (lado, random.uniform(-.1, .45), 0), random.uniform(.5, 1.4), .13)


def caixa(ps):
    lo = V([min(p[k] for p in ps) for k in range(3)]); hi = V([max(p[k] for p in ps) for k in range(3)])
    return lo, hi, (lo + hi) / 2


reset(); LIDO = {}      # tudo sai num arquivo só: primeiro lê os cascos, depois limpa a cena e monta
for glb in sorted({d['glb'] for d in NAVIOS.values()}):
    bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, glb))
for nome in NAVIOS: LIDO[nome] = ler(nome + '_casco')
for ob in list(bpy.data.objects): bpy.data.objects.remove(ob)
for m in list(bpy.data.materials): m.name = 'velho_' + m.name
for nome, d in NAVIOS.items():
    random.seed(11); MAT = d.get('mat', 'madeira'); CLARA = d.get('claro', (.6, .62, .68) if MAT == 'aco' else (.95, .72, .46))
    h = Hull(*d['hull']); X = d['corte']; M = d['mastros']; raio = d.get('raio', .18); cai = d['cai']; sobre = d.get('sobre', {})
    ilhas = []
    for il in LIDO[nome]:
        lo, hi, c = caixa(il[1])
        if 'racha' in d and il[0] == 'madeira' and abs(c.x - M[0][0]) < .3 and lo.y < 0 and hi.y > 6: ilhas += [corta(il, 1, d['racha'], 1), corta(il, 1, d['racha'], -1)]
        else: ilhas.append(il)
    alto = [Obj(f'{nome}_mastro{i}') for i in range(len(M))]
    popa, proa, ferido = Obj(nome + '_popa'), Obj(nome + '_proa'), Obj(nome + '_ferido')
    baixo = []; conta = [0] * (len(M) + 1)
    for il in ilhas:
        m, ps, cs, fs = il
        if not ps: continue
        lo, hi, c = caixa(ps)
        if m == 'corda' and hi.y > .2:               # cabo: some junto com qualquer mastro que ele toca
            toca = [i for i, (mx, my, _) in enumerate(M) if any(abs(p.x - mx) < .5 and p.y > my for p in ps)] or [min(range(len(M)), key=lambda i: abs(M[i][0] - c.x))]
            conta[-1] += 1
            if cai not in toca: poe(ferido, il)
            continue
        dono = d['de'](m, lo, hi, c, M)
        if dono is None: baixo.append(il); poe(ferido, il); continue
        conta[dono] += 1
        mx, my, _ = M[dono]
        if lo.y < my - .01 and abs(c.x - mx) < .6 and hi.x - lo.x < 2 and hi.z - lo.z < 1.6:
            a, b = corta(il, 1, my, 1), corta(il, 1, my, -1)
            poe(alto[dono], a); baixo.append(b)
            poe(ferido, b if dono == cai else il)
        else:
            poe(alto[dono], il)
            if dono != cai: poe(ferido, il)
    for il in baixo:
        m, ps, cs, fs = il
        if not ps: continue
        a, b = min(p.x for p in ps), max(p.x for p in ps); sobra = SOBRA if m in FINO else 0
        if m in CORTA and b - a > 1.4 and a < X < b:
            poe(popa, corta(il, 0, X + sobra, -1)); poe(proa, corta(il, 0, X - sobra, 1))
        else: poe(popa if (a + b) / 2 < X else proa, il)
    for i, (mx, my, mz) in enumerate(M):
        tm = d.get('toco', MAT)
        toco(alto[i], mx, my, mz, raio, -1, tm); toco(alto[sobre[i]] if i in sobre else popa if mx < X else proa, mx, my, mz, raio, 1, tm)
        if i == cai: toco(ferido, mx, my, mz, raio, 1, tm)
    boca(popa, h, X, 1); boca(proa, h, X, -1)
    print('NAVIO', nome, 'pecas por mastro e cabos', conta)
    for o in alto + [popa, proa, ferido]: o.finish(0)
export('naufragio.glb')
