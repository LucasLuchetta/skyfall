"""Peças comuns das ilhas esculpidas do Skyfall: forma, rocha, gramado, casas, torres, vegetação e o arquivo de regras.
Uso (ilhas.py): import ilha_base as B; B.conf(...); from ilha_base import *"""
import sys, os, json, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
T0 = time.time()
W = (1, 1, 1)
def pol(r, a, y=0): return V((math.cos(a) * r, y, math.sin(a) * r))

def conf(raio=60.0, sem=0, fa=None, ruas=(), anel=None, praca=0.0, rua_ate=None, fp=1.0, tris=24000, rel=None, chato=1.0, mascara=None,
         pedra=(1, .95, .86), telhas=None, verde_tom=(1, 1, 1), ruina_sem=0):
    """sem: outra forma de ilha; fa: ângulo da fenda; rel(x, z): relevo extra (picos); mascara(x, z): areia no lugar do calçamento."""
    g = globals()
    reset(); random.seed(5)
    f = min(1.0, raio / 60) ** .8
    g.update(R=raio, SEM=sem, F=f, FP=fp, FA=fa or 0.0, FENDA=fa is not None, RAD=list(ruas), ANEL=anel, PRACA=praca, ATE=rua_ate or raio - 6, TRIS=tris, REL=rel, CHATO=chato, MASC=mascara,
             PEDRA=pedra, TELHAS=telhas or [(.72, .34, .24), (.42, .5, .56), (.66, .42, .28)], VERDE=verde_tom, o=Obj('cidade'), verde=Obj('verde'), ocup=[], casas=[], torres=[], cel=[])
    g['FN'] = V((math.cos(g['FA']), 0, math.sin(g['FA']))); g['FT'] = V((-g['FN'].z, 0, g['FN'].x))
    random.seed(9 + sem); n = raio / f; quer = round(46 * (n / 60) ** 2)
    for _ in range(200000):      # colunas de rocha penduradas
        if len(cel) >= quer: break
        a, q = random.random() * TAU, math.sqrt(random.random()); p = pol(q * n * .95, a)
        if all((p - c[0]).length > 8.5 for c in cel): cel.append((p, random.uniform(.5, 1.12), random.uniform(.8, 1.3)))

# ---------------- forma da ilha ----------------
def n3(x, y, z): return noise.noise(V((x + SEM * 13.7, y, z + SEM * 5.3)))
def vd(c, k=1): return tuple(min(1, x * t * k) for x, t in zip(c, VERDE))
def relevo(x, z): return REL(x, z) if REL else 0.0
def borda(a):
    c, s = math.cos(a), math.sin(a)
    return R * (.95 + .15 * n3(c * 1.3 + 4, s * 1.3, 1) + .07 * n3(c * 4, s * 4 + 9, 3) + .03 * n3(c * 11, s * 11, 5))
def fenda(x, z):
    """Distância com sinal até a fenda que solta um pedaço: > 0 do lado do pedaço caído."""
    if not FENDA: return -99.0
    p = V((x, 0, z)); u = p.dot(FT)
    return p.dot(FN) - 35 - 3.5 * n3(u * .06, 2, 7) - 1.5 * n3(u * .25, 5, 1)
MEIA = 2.7
def queda(x, z): return -3.4 * smooth(-.5, .5, fenda(x, z) / 3)
def dentro(x, z):
    r = math.hypot(x, z)
    return r < borda(math.atan2(z, x)) and abs(fenda(x, z)) > MEIA
def alto(x, z):
    r = math.hypot(x, z) / CHATO
    h = 1.5 * smooth(30, 24, r) + 1.1 * n3(x * .045, z * .045, 2) * smooth(16, 34, r) + .35 * n3(x * .14, z * .14, 8) * smooth(12, 30, r)
    return h + .8 + queda(x, z) + relevo(x, z)
def rua(x, z):
    """0 fora, 1 no meio do calçamento (ou da areia)."""
    if MASC: return MASC(x, z)
    r, a = math.hypot(x, z), math.atan2(z, x); d = 9.0
    if ANEL: d = abs(r - ANEL) - 2.3
    if PRACA: d = min(d, r - PRACA)
    for b in RAD:
        k = math.cos(a - b)
        if k > 0: d = min(d, abs(math.sin(a - b)) * r - 1.9 if r < ATE else 9)
    return smooth(1.0, -.5, d + .9 * n3(x * .3, z * .3, 4))
def fundo(x, z):
    """Em unidades da rocha (dividida por F): ilhas pequenas são a mesma rocha em escala menor."""
    r = math.hypot(x, z); q = min(1, r * F / borda(math.atan2(z, x)))
    p = V((x + 3 * n3(x * .08, z * .08, 3), 0, z + 3 * n3(x * .08, z * .08, 9)))
    ds = sorted(((p - c[0]).length * c[2], c[1]) for c in cel)[:2]
    ponta = max(0, 1 - ds[0][0] / 11)
    base = 7 + 4 * n3(x * .05, z * .05, 5) + 46 * FP * (1 - q) ** 1.35
    return -(base * lerp(.62, 1.0, ds[0][1]) * (.72 + .5 * ponta) + 15 * ponta ** 1.6 * ds[0][1]) + queda(x, z)

def rocha():
    P = 1.5; N = int(R / F * 1.25 / P)
    idx, vs, fs = {}, [], []
    ok = lambda i, j: dentro((i + .5) * P * F, (j + .5) * P * F)
    cheio = {(i, j) for i in range(-N, N) for j in range(-N, N) if ok(i, j)}
    def v(i, j, k):
        if (i, j, k) not in idx:
            x, z = i * P, j * P; idx[i, j, k] = len(vs)
            vs.append((x, alto(x * F, z * F) / F - .9 if k else fundo(x, z), z))
        return idx[i, j, k]
    for i, j in cheio:
        fs.append([v(i, j, 1), v(i, j + 1, 1), v(i + 1, j + 1, 1), v(i + 1, j, 1)])
        fs.append([v(i, j, 0), v(i + 1, j, 0), v(i + 1, j + 1, 0), v(i, j + 1, 0)])
        for (di, dj), (a, b) in {(1, 0): ((1, 0), (1, 1)), (-1, 0): ((0, 1), (0, 0)), (0, 1): ((1, 1), (0, 1)), (0, -1): ((0, 0), (1, 0))}.items():
            if (i + di, j + dj) not in cheio:
                A, B = (i + a[0], j + a[1]), (i + b[0], j + b[1])
                fs.append([v(*A, 0), v(*A, 1), v(*B, 1), v(*B, 0)])
    me = bpy.data.meshes.new('r'); me.from_pydata(vs, [], fs); ob = bpy.data.objects.new('r', me); bpy.context.scene.collection.objects.link(ob)
    a = ob.modifiers.new('r', 'REMESH'); a.mode = 'VOXEL'; a.voxel_size = .8
    b = ob.modifiers.new('s', 'SMOOTH'); b.iterations = 3; b.factor = .5
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(ob)
    out = []; pts = [(c[0], fundo(c[0].x, c[0].z)) for c in cel]
    for q in me.vertices:      # estratos salientes, blocos partidos e fendas verticais
        p, n = q.co, q.normal
        lado = 1 - max(0, n.y) ** 2
        # camadas largas só no paredão de cima; embaixo, colunas talhadas de alto a baixo
        y = p.y + 2.2 * n3(p.x * .05, p.z * .05, 6); f = (y / 6.5) % 1.0
        estr = (smooth(0, .1, f) - smooth(.7, 1, f)) * smooth(-17, -8, p.y) * smooth(12, 5, p.y) - .4
        k = estr * 1.1
        for esc, alt_, amp, fresta in ((.105, .018, 2.6, 1.5), (.26, .06, 1.1, .7)):
            q3 = V((p.x * esc + .5 * n3(p.y * .04, 1, 1), p.y * alt_, p.z * esc)); d, c = noise.voronoi(q3)
            k += amp * noise.noise(c[0] * 7.3) * 1.6 - fresta * smooth(.16, 0, d[1] - d[0])
        k *= lerp(1, .5, smooth(5, 14, p.y))      # nos picos quem manda é a crista
        k += .35 * n3(p.x * .5, p.y * .3, p.z * .5)
        cx = min(pts, key=lambda c: (c[0].x - p.x) ** 2 + (c[0].z - p.z) ** 2)      # as pontas ficam finas
        k *= smooth(-1, 13, p.y - cx[1])
        out.append(p + V((n.x, n.y * .35, n.z)) * k * lado)
    for q, p in zip(me.vertices, out): q.co = p
    ob = bpy.data.objects.new('r', me); bpy.context.scene.collection.objects.link(ob)
    dm = ob.modifiers.new('d', 'DECIMATE'); dm.ratio = min(1, TRIS / (len(me.polygons) * 2))
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(ob)
    me.validate(); o = Obj('rocha'); o.mesh(me, 'rocha_sf', lambda p, n: W)
    def tapada(f):      # o gramado cobre: não precisa ser pintada
        c = f.calc_center_median() * F; a = math.atan2(c.z, c.x)
        return f.normal.y > .5 and c.y > alto(c.x, c.z) - 3 * F and math.hypot(c.x, c.z) < borda(a) - 4 * F and relevo(c.x, c.z) < .05 and abs(fenda(c.x, c.z)) > MEIA + 4
    o.bm.normal_update(); bmesh.ops.delete(o.bm, geom=[f for f in o.bm.faces if tapada(f)], context='FACES')
    for v in o.bm.verts: v.co *= F
    o.finish(.85, 11 * F, 26, 27)
def gramado():
    o = Obj('gramado'); P = 1.55 * max(.5, F); N = int(R * 1.25 / P); vs, cs, fs, idx = [], [], [], {}
    pts = {(i, j) for i in range(-N, N + 1) for j in range(-N, N + 1) if dentro(i * P, j * P) and relevo(i * P, j * P) < 1.2}
    def v(i, j, lab=None):
        k = (i, j, lab)
        if k not in idx:
            x, z = i * P, j * P; y = alto(x, z); r = rua(x, z)
            idx[k] = len(vs)
            if lab:
                d = V((lab[0], 0, lab[1])).normalized(); q = random.uniform(.5, 1.0) if lab[2] == 1 else random.uniform(.7, 1.25)
                x += d.x * q; z += d.z * q; y -= .45 if lab[2] == 1 else random.uniform(1.4, 3.4) * F
            vs.append((x, y + .02 - .12 * r, z)); 
            pe = min([math.hypot(x - q.x, z - q.z) - s * .8 for q, s in ocup] + [math.hypot(x - t[0], z - t[1]) - t[2] for t in torres] + [9.0])
            cs.append((r, smooth(-.6, 2.6, pe), 1.0 if lab else 0.0))
        return idx[k]
    viz = [(0, 0), (0, 1), (1, 1), (1, 0)]
    cel_ = {(i, j) for i, j in pts if all((i + a, j + b) in pts for a, b in viz)}
    fora = {}
    for i, j in cel_:
        fs.append([v(i + a, j + b) for a, b in viz])
        for (di, dj), (a, b) in {(1, 0): ((1, 1), (1, 0)), (-1, 0): ((0, 0), (0, 1)), (0, 1): ((0, 1), (1, 1)), (0, -1): ((1, 0), (0, 0))}.items():
            if (i + di, j + dj) not in cel_:
                for c in (a, b): fora.setdefault((i + c[0], j + c[1]), V((0, 0, 0))); fora[i + c[0], j + c[1]] += V((di, 0, dj))
    lados = []
    for i, j in cel_:
        for (di, dj), (a, b) in {(1, 0): ((1, 1), (1, 0)), (-1, 0): ((0, 0), (0, 1)), (0, 1): ((0, 1), (1, 1)), (0, -1): ((1, 0), (0, 0))}.items():
            if (i + di, j + dj) not in cel_: lados.append(((i + a[0], j + a[1]), (i + b[0], j + b[1])))
    for A, B in lados:
        da, db = fora[A], fora[B]
        if da.length < .1 or db.length < .1: continue
        q = lambda p, d, n: v(*p, (round(d.x, 2), round(d.z, 2), n))
        for m in (0, 1):
            a0, b0 = (v(*A), v(*B)) if m == 0 else (q(A, da, 1), q(B, db, 1))
            fs.append([a0, q(A, da, m + 1), q(B, db, m + 1), b0])
    # cs guarda máscaras, não cor: já em espaço linear
    inv = lambda x: x * 12.92 if x < .0031308 else 1.055 * x ** (1 / 2.4) - .055
    o.raw(vs, fs, 'gramado_sf', [tuple(inv(max(0, min(1, q))) for q in c) for c in cs]); o.finish(0)

# ---------------- construções ----------------
def ped(k=1): return mul(mix(PEDRA, (.62, .72, .52), random.random() ** 3 * .7), k * random.uniform(.78, 1.04))
def mad(k=1): return mul((.55, .43, .34), k * random.uniform(.75, 1.1))
def folhas(p, n, q, esp=.5, tam=.5):
    n = V(n).normalized()
    for _ in range(q):
        c = V(p) + V([random.gauss(0, esp) for _ in range(3)]); c -= n * (c - V(p)).dot(n) * .8
        g = random.uniform(.7, 1.15); d = V((random.uniform(-1, 1), random.uniform(-1, .3), random.uniform(-1, 1))) + n * .5
        verde.feather(c + n * .08, d, n, tam * random.uniform(.7, 1.3), tam * .75, 'folha_sf', vd((.13, .3, .1), g), vd((.36, .56, .17), g), .15, .1, 2)
TIJ = 1.05
def parede(M, base, A, B, h, ruina, esp=.6, vaos=(), mat='parede_sf', tom=None):
    """Parede entre A e B no plano local, em colunas de alturas quebradas; vaos = [(início, fim, y0, y1)]."""
    A, B = V(A), V(B); L = (B - A).length; d = (B - A) / L; n = max(2, round(L / TIJ)); w = L / n; ang = math.atan2(-d.z, d.x)
    for i in range(n):
        u = (i + .5) * w; k = noise.noise(V((base.x * .3 + A.x + u * .28, base.z * .3 + A.z, 3))) * .5 + .5
        topo = h * (1 - ruina * smooth(.25, .8, k)) if ruina else h
        topo = max(.6, round(topo / .55) * .55 + (random.uniform(-.12, .12) if ruina else 0))
        cor = mul(tom, random.uniform(.9, 1.0)) if tom else ped(); faixas = [(0, topo)]
        for a, b, y0, y1 in vaos:
            if a < u < b: faixas = [(q0, q1) for q0, q1 in [(0, min(topo, y0)), (y1, topo)] if q1 - q0 > .15]
        for q0, q1 in faixas:
            o.box(base + M @ (A + d * u + V((0, (q0 + q1) / 2, 0))), (w * 1.01, q1 - q0, esp * (1 if tom else random.uniform(.94, 1.06))), mat, cor, M @ rot(y=ang), 0)
        if ruina and random.random() < .2 and topo > 1.5: folhas(base + M @ (A + d * u + V((0, topo * .8, 0))), M @ V((d.z, .25, -d.x)) * random.choice((-1, 1)), 24, .55, .42)
def telhado(M, base, L, wd, y, h, buraco):
    n = max(5, int(L / .62)); rows = 6; bx, bs = random.uniform(-.3, .3) * L, random.choice((-1, 1)); bc = random.uniform(.75, 1.05)
    cor = random.choice(TELHAS)
    for s in (-1, 1):
        sl = V((0, -h, s * wd)); nr = V((0, wd, s * h)).normalized()
        for i in range(n + 1):
            if i % 2 == 0: x = -L / 2 + L * i / n; o.box(base + M @ (V((x, y + h / 2 - .1, s * wd / 2))), (.16, .16, math.hypot(h, wd)), 'madeira_sf', mad(.8), M @ rot(x=s * math.atan2(h, wd)), 0)
        for r in range(rows):
            for i in range(n):
                x = -L / 2 + L * (i + .5) / n; t = (r + .5) / rows
                if buraco and ((s == bs and math.hypot((x - bx) / (L * .3 * buraco), (t - .4) / .5) < random.uniform(.75, 1.2)) or random.random() < .05 * buraco): continue
                t0, t1 = r / rows, (r + 1.28) / rows; w = L / n * .485; j = random.uniform(-.02, .05)
                q = [V((x - w, y + h, 0)) + sl * t0 + nr * .05, V((x + w, y + h, 0)) + sl * t0 + nr * .05, V((x + w, y + h, 0)) + sl * t1 + nr * (.17 + j), V((x - w, y + h, 0)) + sl * t1 + nr * (.17 + j)]
                q += [q[2] - nr * .13, q[3] - nr * .13]
                f = [[0, 1, 2, 3], [3, 2, 4, 5]]
                musgo = random.random() ** 4 * .8
                o.raw([base + M @ p for p in q], f if s < 0 else [g[::-1] for g in f], 'telha_sf', mul(mix(mul(cor, bc), (.4, .52, .25), musgo), random.uniform(.72, 1.08)))
    o.box(base + M @ V((0, y + h + .1, 0)), (L * 1.02, .2, .3), 'madeira_sf', mad(), M, 0)
def casa(p, ang, L, D, and_, ruina):
    base = V((p.x, alto(p.x, p.z) - .5, p.z)); M = rot(y=-ang); h = 3.1 * and_ + .5; e = .55
    o.box(base + V((0, .35, 0)), (L + .7, .9, D + .7), 'parede_sf', ped(.8), M, .1)
    def vaos(C, porta):
        v = []; m = int(C / 3)
        for k in range(m):
            u = C * (k + .5) / m
            for a in range(and_):
                if porta and a == 0 and k == m // 2: v.append((u - .8, u + .8, 0, 2.6))
                elif random.random() < .85: v.append((u - .62, u + .62, 1.5 + a * 3.1, 3.0 + a * 3.1))
        return v
    q = [(-L / 2, -D / 2), (L / 2, -D / 2), (L / 2, D / 2), (-L / 2, D / 2)]
    caiada = ruina < .35 and random.random() < .7      # reboco caiado com madeiramento à vista
    tom = random.choice([(.95, .9, .78), (.9, .74, .56), (.78, .84, .84), (.93, .82, .66)]) if caiada else None
    if caiada:
        for x, z in q: o.box(base + M @ V((x, .5 + h / 2, z)), (.72, h, .72), 'madeira_sf', mad(.75), M, 0)
        for y in ([h] if and_ == 1 else [3.2, h]):
            for s in (-1, 1):
                o.box(base + M @ V((0, .5 + y - .12, s * D / 2)), (L, .3, .68), 'madeira_sf', mad(.75), M, 0); o.box(base + M @ V((s * L / 2, .5 + y - .12, 0)), (.68, .3, D), 'madeira_sf', mad(.75), M, 0)
        o.box(base + V((0, .75, 0)), (L + .35, 1.3, D + .35), 'parede_sf', ped(.95), M, .06)
    for i in range(4):
        a, b = q[i], q[(i + 1) % 4]; C = L if i % 2 == 0 else D
        # várias janelas na mesma coluna: uma faixa por vão
        vs = vaos(C, i == 2); parede(M, base, (a[0], .5, a[1]), (b[0], .5, b[1]), h, ruina if not caiada else 0, e, vs if and_ == 1 else [w for w in vs if (w[2] < 3) == (i % 2 == 0)], 'reboco' if caiada else 'parede_sf', tom)
    if ruina < .35:
        for s in (-1, 1):      # empenas
            for k in range(5):
                f = 1 - (k + .5) / 5; o.box(base + M @ V((s * (L / 2), .5 + h + (k + .5) * D * .09, 0)), (e, D * .092, D * f), 'reboco' if caiada else 'parede_sf', tom or ped(), M, 0)
        telhado(M, base, L + 1.1, D / 2 + .6, h + .45, D * .47, .0 if ruina < .1 else 1.0)
        if random.random() < .6: o.box(base + M @ V((L * .28, h + D * .4, D * .12)), (.95, 3.0, .95), 'parede_sf', ped(.9), M, .08)
    else:      # vigas caídas e entulho por dentro
        for k in range(4):
            a = V((random.uniform(-.4, .4) * L, random.uniform(.8, h * .7), random.uniform(-.45, .45) * D)); b = V((random.uniform(-.4, .4) * L, .7, random.uniform(-.5, .5) * D))
            if (a - b).length > .5: o.tube([base + M @ a, base + M @ b], .15, 'madeira_sf', mad(.8), 5)
        for k in range(12): s = random.uniform(.35, 1.0); o.box(base + M @ V((random.uniform(-.6, .6) * L, .9, random.uniform(-.7, .7) * D)), (s, s * .7, s * .9), 'parede_sf', ped(.9), rot(*[random.random() * 3 for _ in range(3)]), 0)
    # interior escuro: janelas parecem ter profundidade
    if ruina < .35: o.box(base + V((0, h / 2 + .5, 0)), (L - 1.0, h, D - 1.0), 'escuro_sf', W, M, 0)
    for k in range(3):
        s = random.choice(((1, 0), (-1, 0), (0, 1), (0, -1))); c = V((s[0] * (L / 2 + .3) + (random.uniform(-.4, .4) * L if s[0] == 0 else 0), random.uniform(1, h * .7), s[1] * (D / 2 + .3) + (random.uniform(-.4, .4) * D if s[1] == 0 else 0)))
        folhas(base + M @ c, M @ V((s[0], .1, s[1])), 60, .8, .42)

def cabe(p, r):
    if not all(dentro(p.x + math.cos(k) * r * 1.15, p.z + math.sin(k) * r * 1.15) for k in (0, .8, 1.6, 2.4, 3.2, 4, 4.8, 5.6)): return False
    if any(rua(p.x + math.cos(k) * r * .7, p.z + math.sin(k) * r * .7) > .35 for k in (0, 1.05, 2.1, 3.14, 4.2, 5.2)): return False
    return relevo(p.x, p.z) < .1 and all(math.hypot(p.x - t[0], p.z - t[1]) > r + t[2] for t in torres) and all((p - q).length > r + s for q, s in ocup)
def torre(p, r, h, seed_, dente):
    """Torre em ruína."""
    base = V((p.x, alto(p.x, p.z) - .6, p.z)); n = int(TAU * r / 1.35); fi = 1.15; random.seed(seed_)
    for j in range(int(h / fi) + 3):
        y = j * fi
        for i in range(n):
            a = TAU * (i + .5 * (j % 2)) / n
            lim = h * (1 - dente * smooth(-.2, .9, math.cos(a - 1.1) + .35 * n3(math.cos(a) * 2, math.sin(a) * 2, seed_)))
            if y > lim or (j % 7 in (4, 5) and i % max(4, n // 4) == 0): continue
            rr = r * (1.08 if j < 2 else 1.0 - .06 * y / h) + random.uniform(-.06, .06)
            o.box(base + pol(rr, a, y + fi / 2), (.95, fi, TAU * (rr + .47) / n * 1.01), 'parede_sf', ped(), rot(y=-a), 0)
        if j % 9 == 8 and y < h * .55: o.lathe([(r * .98, y), (r * 1.13, y + .15), (r * 1.13, y + .55), (r * .98, y + .7)], 'parede_sf', ped(1.05), n, base)
    o.lathe([(0, 0), (r * .8, 0), (r * .74, h * .42), (0, h * .42)], 'escuro_sf', W, 10, base)
    for k in range(int(h * .5)): a = random.random() * TAU; folhas(base + pol(r * 1.02, a, random.uniform(.5, h * .6)), pol(1, a), 46, .85, .45)
    torres.append([round(p.x, 2), round(p.z, 2), round(r * 1.12, 2), round(base.y + h, 2)])

def lote(p, a, L, D, andares, ruina):
    casas.append([round(p.x, 2), round(p.z, 2), round(max(L, D) * .42, 2), round(alto(p.x, p.z) + 3.1 * andares + (D * .3 if ruina < .35 else -.8), 2)])
    casa(p, a, L, D, andares, ruina)
def lotear(faixas, total, ficha):
    """Sorteia terrenos; ficha(i) -> (andares, ruína)."""
    l = []
    for faixa, n, tam in faixas:
        for k in range(n):
            a = random.random() * TAU; p = pol(random.uniform(*faixa), a); L = random.uniform(*tam); D = L * random.uniform(.7, .85); r = math.hypot(L, D) * .5
            if cabe(p, r * .92) and len(l) < total: ocup.append((p, r)); l.append((p, a + math.pi / 2, L, D))
    for i, (p, a, L, D) in enumerate(l): lote(p, a + random.uniform(-.12, .12), L, D, *ficha(i))
def solido(p, r, topo): torres.append([round(p.x, 2), round(p.z, 2), round(r, 2), round(topo, 2)])

def torreao(p, r, h, y0=None, tj=1.6, teto=None, janelas=True, tons=None, ameias=True, afina=.06, luz='brilho', solida=True):
    """Torre inteira: fiadas de blocos, janelas acesas, ameias ou telhado em cone. teto = (altura, cor)."""
    y0 = alto(p.x, p.z) - .6 if y0 is None else y0
    base = V((p.x, y0, p.z)); n = max(8, int(TAU * r / tj)); fi = tj * .85; m = max(2, round(h / fi)); fi = h / m
    for j in range(m):
        rr = r * (1 - afina * j / m) * (1.06 if j == 0 else 1); jan = janelas and j % 5 == 3 and j < m - 1; passo = max(3, round(n / max(4, round(TAU * r / 6))))
        for i in range(n):
            a = TAU * (i + .5 * (j % 2)) / n
            if jan and i % passo == 1: continue
            q = rr + random.uniform(-.05, .05) * min(1, tj / 1.6)
            o.box(base + pol(q, a, (j + .5) * fi), (.9, fi, TAU * (q + .45) / n * 1.01), 'parede_sf', mul(tons[j * len(tons) // m], random.uniform(.9, 1)) if tons else ped(), rot(y=-a), 0)
    rt = r * (1 - afina)
    o.lathe([(rt * .86, .2), (rt * .86, h - .1)], luz if janelas else 'escuro_sf', W, 12, base)
    o.lathe([(rt * .98, h - .7), (rt + .85, h), (rt + .85, h + .5), (0, h + .5)], 'parede_sf', ped(1.02), max(12, n // 2), base)
    if ameias:
        k = max(6, int(TAU * rt / 2.4))
        for i in range(k): a = TAU * i / k; o.box(base + pol(rt + .4, a, h + 1.0), (.8, 1.1, TAU * rt / k * .55), 'parede_sf', ped(1.04), rot(y=-a), 0)
    if teto:
        ht, cor = teto; k = max(12, n); fl = 8; R0 = rt + (1.2 if not ameias else -.3)
        for j in range(fl):
            t0, t1 = j / fl, (j + 1.25) / fl; f = lambda t: R0 * max(0, 1 - t) ** 1.12
            y1 = h + .5 + ht * t0
            for i in range(k):
                a, w = TAU * (i + .5 * (j % 2)) / k, TAU / k * .49
                qs = [pol(f(t0) + .16, a - w, y1), pol(f(t0) + .16, a + w, y1), pol(f(min(1, t1)), a + w, h + .5 + ht * min(1, t1)), pol(f(min(1, t1)), a - w, h + .5 + ht * min(1, t1))]
                if t1 < 1: o.raw([base + q for q in qs], [[3, 2, 1, 0]], 'telha_sf', mul(cor, random.uniform(.72, 1.1)))
                else: o.raw([base + qs[0], base + qs[1], base + V((0, h + .7 + ht, 0))], [[2, 1, 0]], 'telha_sf', mul(cor, random.uniform(.72, 1.1)))
        o.lathe([(0, h + ht + .2), (.28, h + ht + .5), (.1, h + ht + .9), (0, h + ht + 1.9)], 'ouro', W, 6, base)
    if solida: solido(p, r * 1.1, y0 + h + (teto[0] * .5 if teto else 0))
    return y0 + h + .5

def bandeira(p, h, s=1.0, cor=(.62, .1, .09), a=0.0):
    p = V(p); o.tube([p, p + V((0, h, 0))], .1 * s, 'madeira_sf', mad(.7), 5); n = 6; M = rot(y=a)
    vs = [p + M @ V((.1 + i * .55 * s, h - .2 - j * 1.5 * s * (1 - i / n * .75) - .12 * i * s, .28 * s * math.sin(i * 1.2))) for i in range(n + 1) for j in (0, 1)]
    o.raw(vs, [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(n)], 'telha_sf', [mul(cor, 1.15 if j == 0 else .85) for i in range(n + 1) for j in (0, 1)])
def coluna(p, h, r=.8, quebra=1.0, y=None):
    y = alto(p.x, p.z) - .3 if y is None else y; b = V((p.x, y, p.z)); hh = h * quebra; t = 0.0
    o.box(b + V((0, .3, 0)), (r * 3, .8, r * 3), 'parede_sf', ped(), rot(y=random.random()), .1)
    while t < hh - .1:
        d = min(random.uniform(1.2, 1.7), hh - t); o.lathe([(r * .93, 0), (r, .1), (r * .98, d - .1), (r * .9, d)] + ([(0, d)] if t + d >= hh - .1 else []), 'parede_sf', ped(), 10, b + V((random.uniform(-.06, .06), .6 + t, random.uniform(-.06, .06)))); t += d
    if quebra >= 1: o.box(b + V((0, .9 + hh, 0)), (r * 2.9, .6, r * 2.9), 'parede_sf', ped(1.05), None, .1)
    else:
        q = b + V((random.uniform(-2.5, 2.5), .9, random.uniform(-2.5, 2.5))); a = random.random() * TAU; o.tube([q, q + pol(h * .3, a, .1)], r * .9, 'parede_sf', ped(.95), 9)
def arco(p, ang, vao, h, falta=(), esp=1.6, y=None):
    y = alto(p.x, p.z) - .4 if y is None else y; M = rot(y=-ang); n = 11; q = vao / 2 + .7
    for s in (-1, 1): o.box(p + V((0, y + h / 2, 0)) + M @ V((0, 0, s * q)), (esp * 1.06, h, 1.5), 'parede_sf', ped(), M, .1)
    for i in range(n):
        t = math.pi * (i + .5) / n
        if i not in falta: o.box(p + V((0, y + h, 0)) + M @ V((0, math.sin(t) * q, math.cos(t) * q)), (esp, 1.3, math.pi * (q + .65) / n * 1.02), 'parede_sf', ped(1.03), M @ rot(x=-t + math.pi / 2), .05)
def pier(b, L=16.0, larg=4.6, falhas=(9, 13)):
    e = borda(b); M = rot(y=-b); y = alto(*pol(e - 4, b).xz); n = int(L / .95)
    for j in range(n):
        if j not in falhas: o.box(pol(e - 4 + j * .95, b, y + .15), (.82, .22, larg + random.uniform(-.4, .4)), 'madeira_sf', mad(), M @ rot(y=random.uniform(-.05, .05)), 0)
    for s in (-1, 1):
        z = V((0, 0, s * (larg / 2 - .5)))
        o.tube([pol(e - 5, b, y - .1) + M @ z, pol(e - 4 + L, b, y - .1) + M @ z], .22, 'madeira_sf', mad(.7), 6)
        for j in (2, L * .55, L - 1): p = pol(e - 4 + j, b, 0) + M @ (z * 1.17); o.tube([p + V((0, y - 2, 0)), p + V((0, y + 1.7, 0))], .24, 'madeira_sf', mad(.7), 6)
        o.lathe([(.3, 0), (.36, .5), (.2, .75), (0, .85)], 'brilho', W, 6, pol(e - 5 + L, b, y + 1.7) + M @ (z * 1.17))
        o.tube([pol(e + L * .55, b, y - .3) + M @ z, pol(e - 1.5, b, y - 9 * F) + M @ (z * .7)], .24, 'madeira_sf', mad(.65), 6)
def entulho(n, ate=.9):
    for k in range(n):
        p = pol(math.sqrt(random.random()) * R * ate, random.random() * TAU)
        if not dentro(p.x, p.z) or relevo(p.x, p.z) > 1: continue
        s = random.uniform(.25, 1.1); o.box(p + V((0, alto(p.x, p.z) + s * .15, 0)), (s, s * .7, s * .85), 'parede_sf', ped(.95), rot(*[random.random() * 3 for _ in range(3)]), 0)
def palmeira(p, h):
    y = alto(p.x, p.z) - .3; a = random.random() * TAU; t = random.uniform(.12, .3) * h; pts = [p + pol(t * (i / 6) ** 2, a, y + h * i / 6) for i in range(7)]
    o.tube(pts, [.36 - .025 * i for i in range(7)], 'madeira_sf', mul((.62, .5, .38), random.uniform(.85, 1.1)), 6)
    for i in range(13):
        b = TAU * i / 13 + random.uniform(-.2, .2); e = random.uniform(-.1, .75); g = random.uniform(.8, 1.15); L = h * random.uniform(.36, .5)
        verde.feather(pts[-1], pol(1, b, e), (0, 1, 0), L, L * .32, 'folha_sf', vd((.12, .3, .08), g), vd((.4, .62, .16), g), .55, -.28, 5)
    for i in range(3): b = random.random() * TAU; o.lathe([(0, -.25), (.22, 0), (0, .25)], 'madeira_sf', (.42, .28, .18), 6, pts[-1] + pol(.35, b, -.3))

def cipos(n):
    for k in range(n):
        a = random.random() * TAU; r = borda(a); p = pol(r - .6, a)
        if abs(fenda(p.x, p.z)) < 4: continue
        L = random.uniform(5, 15) * F; y = alto(p.x, p.z); t = V((-math.sin(a), 0, math.cos(a))); pts = []
        for i in range(7):
            f = i / 6; pts.append(p + (pol(1, a) * (1.0 + .9 * math.sin(f * 2.2) - 2.6 * f * f) + t * (1.3 * math.sin(f * 4 + k) * f)) * F + V((0, y - .3 - L * f, 0)))
        if k % 5 < 2: verde.tube(pts, [.36 * F * (1 - i / 7.5) for i in range(7)], 'madeira_sf', mul((.5, .38, .28), random.uniform(.8, 1.1)), 5)
        else:
            verde.tube(pts, .05, 'madeira_sf', (.3, .36, .18), 3)
            for q in pts[1:]: folhas(q, pol(1, a), 5, .28, .55)
def tufos(n, beira):
    tf = Obj('tufos'); random.seed(41 + SEM); feitos = 0
    for _ in range(n * 12):
        if feitos >= n: break
        p = pol(math.sqrt(random.random()) * R, random.random() * TAU)
        if not dentro(p.x, p.z) or rua(p.x, p.z) > .3 or relevo(p.x, p.z) > .8 or n3(p.x * .09, p.z * .09, 12) < random.uniform(-.7, .15) or any((p - q).length < s * .75 for q, s in ocup) or any(math.hypot(p.x - t[0], p.z - t[1]) < t[2] for t in torres): continue
        feitos += 1; y = alto(p.x, p.z) - .05; g = .8 + .5 * n3(p.x * .07, p.z * .07, 6); alt_ = random.uniform(.5, 1.25)
        flor = random.random() < .07
        for j in range(3):
            a = random.random() * TAU; w = V((math.cos(a), 0, math.sin(a))) * random.uniform(.09, .16); q = p + V((random.uniform(-.3, .3), y, random.uniform(-.3, .3))); l = V((random.uniform(-.35, .35), alt_, random.uniform(-.35, .35)))
            pt = random.choice(((.95, .85, .4), (.9, .5, .55), (.85, .9, 1))) if flor else vd((.55, .74, .24), g)
            tf.raw([q - w, q + w, q + l * .6 + w * .7, q + l], [[0, 1, 2], [0, 2, 3]], 'mato_sf', [vd((.12, .28, .08), g)] * 2 + [vd((.32, .54, .15), g), pt])
    for k in range(beira):      # capim que tomba na beirada
        a = random.random() * TAU; r = borda(a) + random.uniform(-.9, .9); p = pol(r, a); d = pol(1, a); t = V((-d.z, 0, d.x)); y = alto(*pol(r - 2, a).xz)
        if abs(fenda(p.x, p.z)) < 4: continue
        q = p + V((0, y - .1, 0)); L = random.uniform(.9, 2.6) * max(.6, F); g = random.uniform(.75, 1.2); w = t * random.uniform(.12, .24); m = q + d * L * .45 + V((0, .12, 0)); f = q + d * L * .7 + t * random.uniform(-.4, .4) - V((0, L * .8, 0))
        tf.raw([q - w, q + w, m + w * .8, m - w * .8, f], [[0, 1, 2, 3], [3, 2, 4]], 'mato_sf', [vd((.16, .32, .09), g)] * 2 + [vd((.3, .5, .14), g)] * 2 + [vd((.42, .56, .18), g)])
    tf.finish(0)

def salvar(nome, baus_em, n_arv=0, tipos=(0, 2), escala=(1.0, 1.9), tons=None, fixos=(), beira=1.0, **mais):
    """baus_em: [(raio mín, raio máx, calçamento mín)] alternados em volta. Exporta o modelo e data/<nome>.json."""
    o.finish(.8, 3.2, 14, 30); verde.finish(.35, 1.2, 8, 180)
    tufos(int(7500 * (R / 60) ** 2), int(1500 * R / 60 * beira)); export(nome + '.glb')
    random.seed(77 + SEM); baus, arv = [[round(q, 2) for q in p] for p in fixos], []
    livre = lambda p, f: dentro(p.x, p.z) and relevo(p.x, p.z) < .15 and all((p - q).length > s + f for q, s in ocup) and all(math.hypot(p.x - t[0], p.z - t[1]) > t[2] + f for t in torres)
    n = 18 if R > 80 else 12 if R > 40 else 6
    for k in range(n if baus_em else 0):
        r0, r1, cal = baus_em[k % len(baus_em)]
        for _ in range(3000):
            a = TAU * (k + random.uniform(-.45, .45)) / n; p = pol(random.uniform(r0, r1), a)
            if livre(p, 1.3) and rua(p.x, p.z) > cal and abs(fenda(p.x, p.z)) > 6 and all(math.hypot(p.x - q[0], p.z - q[2]) > 9 * F for q in baus):
                baus.append([round(p.x, 2), round(alto(p.x, p.z), 2), round(p.z, 2)]); break
    for _ in range(20000):
        if len(arv) >= n_arv: break
        p = pol(math.sqrt(random.random()) * R * .93, random.random() * TAU)
        if livre(p, 1.6) and rua(p.x, p.z) < .1 and abs(fenda(p.x, p.z)) > 5 and all(math.hypot(p.x - q[0], p.z - q[2]) > 5 * F for q in arv) and all(math.hypot(p.x - q[0], p.z - q[2]) > 4 for q in baus):
            arv.append([round(p.x, 2), round(alto(p.x, p.z) - .2, 2), round(p.z, 2), round(random.uniform(*escala), 2), random.choice(tipos)])
    json.dump({'raio': R, 'baus': baus[::2] + baus[1::2], 'torres': torres, 'casas': casas, 'fundo': round(58 * F * (FP * .8 + .2), 1), 'arvores': arv, 'tons': tons or {}, **mais}, open(os.path.join(ROOT, 'data', 'ilhas', nome + '.json'), 'w'))
    print('PRONTO', nome, 'baus', len(baus), 'arvores', len(arv), 'casas', len(casas), 'torres', len(torres), 'tempo %.0f' % (time.time() - T0))
