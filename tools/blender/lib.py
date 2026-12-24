"""Peças comuns dos geradores de modelos. Tudo é escrito em coordenadas do Godot (Y para cima);
a conversão para o Blender (Z para cima) acontece só em Obj.finish. As cores por vértice são multiplicadas por uma
oclusão calculada aqui; as texturas são aplicadas no jogo pelo NOME do material (scripts/world/asset_kit.gd)."""
import bpy, bmesh, math, os, random
from mathutils import Vector as V, Matrix, Quaternion, noise
from mathutils.bvhtree import BVHTree

TAU = math.tau
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
OUT = os.path.join(ROOT, 'assets', 'models')


def lerp(a, b, t): return a + (b - a) * t
def mix(a, b, t): return tuple(lerp(x, y, t) for x, y in zip(a, b))
def mul(c, k): return tuple(min(1.0, x * k) for x in c)
def lin(c): return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c)
def smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)
def rot(x=0, y=0, z=0):
    return Matrix.Rotation(y, 3, 'Y') @ Matrix.Rotation(x, 3, 'X') @ Matrix.Rotation(z, 3, 'Z')


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


class Obj:
    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.col = self.bm.verts.layers.float_color.new('Col')
        self.mats = []

    def mi(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)

    def raw(self, verts, faces, mat, cols):
        """cols: uma cor sRGB ou uma lista (uma por vértice)."""
        i = self.mi(mat)
        one = not isinstance(cols, list)
        vs = []
        for k, p in enumerate(verts):
            v = self.bm.verts.new(p)
            v[self.col] = (*lin(cols if one else cols[k]), 1.0)
            vs.append(v)
        for f in faces:
            fc = self.bm.faces.new([vs[j] for j in f])
            fc.material_index = i
            fc.smooth = True
        return vs

    def box(self, c, size, mat, col=(1, 1, 1), r=None, bevel=0.06, jitter=0.0, taper=1.0):
        r = r or Matrix.Identity(3)
        t = bmesh.new()
        bmesh.ops.create_cube(t, size=1.0)
        for v in t.verts:
            k = taper if v.co.y > 0 else 1.0
            v.co = V((v.co.x * size[0] * k, v.co.y * size[1], v.co.z * size[2] * k))
            v.co += V([random.uniform(-jitter, jitter) for _ in range(3)])
        if bevel:
            bmesh.ops.bevel(t, geom=t.edges[:], offset=min(bevel, min(size) * 0.4), segments=1, affect='EDGES', profile=0.5)
        t.verts.index_update()
        c = V(c)
        self.raw([c + r @ v.co for v in t.verts], [[v.index for v in f.verts] for f in t.faces], mat, col)
        t.free()

    def lathe(self, prof, mat, col=(1, 1, 1), segs=20, c=(0, 0, 0), r=None, wob=0.0, cols=None):
        """prof: [(raio, y)] de baixo para cima. Tampas saem de raio 0."""
        r = r or Matrix.Identity(3)
        c = V(c)
        vs, fs, cs, rows = [], [], [], []
        for k, (rad, y) in enumerate(prof):
            row = []
            for i in range(1 if rad <= 1e-6 else segs):
                a = TAU * i / segs
                q = rad * (1 + (random.uniform(-wob, wob) if wob else 0))
                row.append(len(vs))
                vs.append(c + r @ V((math.cos(a) * q, y, math.sin(a) * q)))
                cs.append(cols[k] if cols else col)
            rows.append(row)
        for A, B in zip(rows, rows[1:]):
            for i in range(segs):
                j = (i + 1) % segs
                if len(A) == 1 and len(B) == 1:
                    break
                if len(A) == 1:
                    fs.append([A[0], B[i], B[j]])
                elif len(B) == 1:
                    fs.append([A[i], B[0], A[j]])
                else:
                    fs.append([A[i], B[i], B[j], A[j]])
        self.raw(vs, fs, mat, cs)

    def tube(self, pts, radii, mat, col=(1, 1, 1), segs=7, cap=True, cols=None):
        pts = [V(p) for p in pts]
        if not isinstance(radii, (list, tuple)):
            radii = [radii] * len(pts)
        vs, cs = [], []
        ref = None
        for k, p in enumerate(pts):
            d = (pts[min(k + 1, len(pts) - 1)] - pts[max(k - 1, 0)]).normalized()
            if ref is None:
                ref = V((0, 1, 0)) if abs(d.y) < 0.9 else V((1, 0, 0))
            u = d.cross(ref).normalized()
            w = u.cross(d).normalized()
            ref = w
            for i in range(segs):
                a = TAU * i / segs
                vs.append(p + (u * math.cos(a) + w * math.sin(a)) * radii[k])
                cs.append(cols[k] if cols else col)
        fs = [[(k + 1) * segs + i, (k + 1) * segs + (i + 1) % segs, k * segs + (i + 1) % segs, k * segs + i]
              for k in range(len(pts) - 1) for i in range(segs)]
        if cap:
            fs += [list(range(segs)), list(range((len(pts) - 1) * segs, len(pts) * segs))[::-1]]
        self.raw(vs, fs, mat, cs)

    def crystal(self, c, rad, h, mat, r=None, col=(1, 1, 1), sides=6):
        """Cristal facetado: base estreita, corpo prismático e ponta assimétrica."""
        r = r or Matrix.Identity(3)
        c = V(c)
        vs, cs = [], []
        for y, q, k in [(0, .72, .55), (.18 * h, 1, .75), (.68 * h, .88, 1.0)]:
            for i in range(sides):
                a = TAU * i / sides
                vs.append(c + r @ V((math.cos(a) * rad * q, y + (.05 * h * math.sin(a * 2 + 1) if y else 0), math.sin(a) * rad * q)))
                cs.append(mul(col, k))
        vs.append(c + r @ V((rad * .2, h, rad * .1)))
        cs.append(col)
        n = sides
        fs = [[k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n] for k in range(2) for i in range(n)]
        fs += [[2 * n + i, 3 * n, 2 * n + (i + 1) % n] for i in range(n)] + [list(range(n))]
        m0 = len(self.bm.faces)
        self.raw(vs, fs, mat, cs)
        self.bm.faces.ensure_lookup_table()
        for f in self.bm.faces[m0:]:
            f.smooth = False

    def feather(self, base, d, up, length, width, mat, c0, c1, droop=0.08, camber=0.12, steps=5, tip=None):
        """Pena com raque elevada no meio (3 vértices de largura) e ponta arredondada."""
        base, d, up = V(base), V(d).normalized(), V(up).normalized()
        side = d.cross(up).normalized()
        up = side.cross(d).normalized()
        vs, cs, fs = [], [], []
        for k in range(steps + 1):
            t = k / steps
            w = width * (0.35 + 0.65 * math.sin(min(1.0, t * 1.55) * math.pi / 2)) * (1 - smooth(0.72, 1.04, t) * 0.93) * 0.5
            p = base + d * length * t - up * droop * length * t * t
            c = mix(c0, c1, smooth(0.1, 0.95, t))
            if tip and t > 0.7:
                c = tip
            back = d * (-w * 0.35)
            vs += [p + side * w + back, p + up * camber * w, p - side * w + back]
            cs += [mul(c, 0.86), mul(c, 1.08), mul(c, 0.86)]
        for k in range(steps):
            a = k * 3
            fs += [[a, a + 1, a + 4, a + 3], [a + 1, a + 2, a + 5, a + 4]]
        self.raw(vs, fs, mat, cs)

    def mesh(self, me, mat, colfn):
        """Junta uma malha pronta (já em coordenadas do Godot). colfn(pos, normal) -> cor sRGB."""
        self.raw([v.co.copy() for v in me.vertices], [list(p.vertices) for p in me.polygons], mat,
                 [colfn(v.co, v.normal) for v in me.vertices])

    def finish(self, ao=0.75, dist=2.0, rays=20, angle=38, ground=None):
        bm = self.bm
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        bm.normal_update()
        if ao:
            tree = BVHTree.FromBMesh(bm)
            dirs = []
            for i in range(rays):           # espiral de Fibonacci na esfera
                y = 1 - 2 * (i + .5) / rays
                a = i * 2.399963
                q = math.sqrt(1 - y * y)
                dirs.append(V((math.cos(a) * q, y, math.sin(a) * q)))
            # paredes lisas só têm vértices nos cantos (sempre ocluídos): oclusão mais fraca nelas
            weak = self.mats.index('reboco') if 'reboco' in self.mats else -1
            for v in bm.verts:
                n = v.normal
                ao_v = ao * (0.3 if v.link_faces and v.link_faces[0].material_index == weak else 1)
                # folhas finas (penas) não têm lado de dentro: usa o lado que olha para cima
                hit = tot = 0.0
                o = v.co + n * dist * 0.012
                for d in dirs:
                    k = d.dot(n)
                    if k <= 0.05:
                        continue
                    tot += k
                    h = tree.ray_cast(o, d, dist)
                    if h[0] is not None:
                        hit += k * (1 - h[3] / dist)
                    elif ground is not None and d.y < 0 and (o.y - ground) / -d.y < dist:
                        hit += k * 0.7
                s = 1 - ao_v * min(1.0, hit / max(tot, 1e-6) * 1.25)
                c = v[self.col]
                v[self.col] = (c[0] * s, c[1] * s, c[2] * s, 1)
        for v in bm.verts:
            v.co = V((v.co.x, -v.co.z, v.co.y))
        me = bpy.data.meshes.new(self.name)
        bm.to_mesh(me)
        bm.free()
        for m in self.mats:
            me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
        me.set_sharp_from_angle(angle=math.radians(angle))
        me.color_attributes.active_color = me.color_attributes['Col']
        me.color_attributes.render_color_index = 0
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        print('OBJ', self.name, 'TRIS', len(me.polygons), 'MATS', self.mats)
        return ob


def blob(parts, voxel, smooth_it=8, tris=1600):
    """Une elipsoides [(centro, raios, rot3x3|None)] numa pele contínua (voxel remesh + suavização). Coord. do Godot."""
    bm = bmesh.new()
    for c, r, m in parts:
        n0 = len(bm.verts)
        bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
        bm.verts.ensure_lookup_table()
        for v in bm.verts[n0:]:
            p = V((v.co.x * r[0], v.co.y * r[1], v.co.z * r[2]))
            v.co = V(c) + (m @ p if m else p)
    me = bpy.data.meshes.new('blob')
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new('blob', me)
    bpy.context.scene.collection.objects.link(ob)
    a = ob.modifiers.new('r', 'REMESH'); a.mode = 'VOXEL'; a.voxel_size = voxel
    b = ob.modifiers.new('s', 'SMOOTH'); b.iterations = smooth_it; b.factor = 0.5
    dg = bpy.context.evaluated_depsgraph_get()
    n = sum(len(p.vertices) - 2 for p in ob.evaluated_get(dg).to_mesh().polygons)
    d = ob.modifiers.new('d', 'DECIMATE'); d.ratio = min(1.0, tris / max(n, 1))
    dg = bpy.context.evaluated_depsgraph_get()
    out = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    bpy.data.objects.remove(ob)
    return out


def export(fname):
    bpy.ops.object.select_all(action='SELECT')
    p = os.path.join(OUT, fname)
    bpy.ops.export_scene.gltf(filepath=p, export_format='GLB', use_selection=True, export_yup=True,
                              export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_texcoords=False, export_animations=False)
    print('EXPORT', p, os.path.getsize(p) // 1024, 'KB')
