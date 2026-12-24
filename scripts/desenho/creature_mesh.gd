class_name CreatureMesh
extends RefCounted
## Modelos procedurais detalhados das criaturas (falcão, coruja, grifo). Cada criatura vira poucas malhas
## (corpo, asa, cauda) com cores por vértice; cada malha é construída uma vez por (tipo, time) e reaproveitada.

const TEAM := [Color(0.25, 0.85, 0.9), Color(1.0, 0.42, 0.35), Color(1.0, 0.75, 0.35)]
static var _cache: Dictionary = {}
const BOATS := ["chalupa", "canhoneira", "couracado", "capitania"]
## Encaixes dos modelos do Blender: [ombro, raiz da cauda, escala]
const BLENDER := {
	"falcon": [Vector3(0.2, 0.2, 0.3), Vector3(-0.8, 0.04, 0), 1.5],
	"owl": [Vector3(0.0, 0.2, 0.5), Vector3(-0.7, -0.12, 0), 1.45],
	"griffin": [Vector3(0.3, 0.42, 0.38), Vector3.ZERO, 1.75],
	# frota (barquinhos.py)
	"chalupa": [Vector3(-0.1, -0.3, 0.6), Vector3.ZERO, 1.55],
	"canhoneira": [Vector3(-0.2, -0.3, 0.78), Vector3.ZERO, 1.5],
	"couracado": [Vector3(-0.4, -0.45, 1.05), Vector3.ZERO, 1.6],
	"capitania": [Vector3(-0.4, -0.45, 1.05), Vector3.ZERO, 2.05],
	# selva
	"ray": [Vector3(0.2, 0.1, 0.42), Vector3(-1.05, 0.02, 0), 2.2],
	"golem": [Vector3(0.0, 1.9, 1.5), Vector3.ZERO, 2.1],
	"dragon": [Vector3(0.35, 0.72, 0.45), Vector3(-1.75, 0.12, 0), 3.4],
	"kraken": [Vector3(0.1, 0.9, 0.85), Vector3.ZERO, 3.3],
}

# ---------------- primitivas com cor por vértice ----------------
static func ellipsoid(st: SurfaceTool, c: Vector3, r: Vector3, top: Color, bottom: Color, b: Basis = Basis(), seg: int = 14, rings: int = 9, speckle: float = 0.0, seed_v: int = 0) -> void:
	var pts: Array = []
	for j in rings + 1:
		var v := float(j) / rings
		var phi := PI * v
		var row: Array = []
		for i in seg + 1:
			var th := TAU * float(i) / seg
			var n := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var p := c + b * Vector3(n.x * r.x, n.y * r.y, n.z * r.z)
			var col := bottom.lerp(top, clampf(n.y * 0.5 + 0.5, 0.0, 1.0))
			if speckle > 0.0 and n.y < 0.3:
				var h := fmod(abs(sin(float(i * 13 + j * 7 + seed_v) * 12.9898) * 43758.5453), 1.0)
				if h < speckle:
					col = col.darkened(0.35)
			row.append([p, col])
		pts.append(row)
	for j in rings:
		for i in seg:
			var a: Array = pts[j][i]
			var bb: Array = pts[j][i + 1]
			var cc: Array = pts[j + 1][i + 1]
			var d: Array = pts[j + 1][i]
			for q in [a, bb, cc, a, cc, d]:
				st.set_color(q[1])
				st.add_vertex(q[0])

static func cone(st: SurfaceTool, base: Vector3, tip: Vector3, radius: float, col: Color, col_tip: Color, seg: int = 8) -> void:
	var axis := (tip - base).normalized()
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := axis.cross(u)
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var p0 := base + (u * cos(a0) + w * sin(a0)) * radius
		var p1 := base + (u * cos(a1) + w * sin(a1)) * radius
		st.set_color(col); st.add_vertex(p0)
		st.set_color(col); st.add_vertex(p1)
		st.set_color(col_tip); st.add_vertex(tip)
		st.set_color(col); st.add_vertex(p1)
		st.set_color(col); st.add_vertex(p0)
		st.set_color(col); st.add_vertex(base)

## Pena: folha afilada (dupla face via material sem culling), cor da base até a ponta, leve curvatura.
static func feather(st: SurfaceTool, base: Vector3, dir: Vector3, up: Vector3, length: float, width: float, c0: Color, c1: Color, droop: float = 0.08) -> void:
	var side := dir.cross(up).normalized()
	var steps := 7
	var prev_l := base
	var prev_r := base
	for k in range(1, steps + 1):
		var t := float(k) / steps
		# contorno de pena: alarga suave, ponta arredondada (sem zigue-zague)
		var wdt := width * pow(sin(PI * clampf(t * 0.92 + 0.04, 0.0, 1.0)), 0.6) * (1.0 - t * 0.25)
		var center := base + dir * length * t - up * droop * length * t * t
		var l := center + side * wdt * 0.5
		var r := center - side * wdt * 0.5
		var ca := c0.lerp(c1, float(k - 1) / steps)
		var cb := c0.lerp(c1, t)
		for q in [[prev_l, ca], [l, cb], [r, cb], [prev_l, ca], [r, cb], [prev_r, ca]]:
			st.set_color(q[1])
			st.add_vertex(q[0])
		prev_l = l
		prev_r = r

static func _mat(emit: bool = false, col: Color = Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.75
	if emit:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 3.0
	return m

static func _finish(st: SurfaceTool, mat: Material, mesh: ArrayMesh = null) -> ArrayMesh:
	st.index()
	st.generate_normals()
	st.set_material(mat)
	return st.commit(mesh)

# ---------------- asa com penas em camadas ----------------
## Asa direita (+Z). Raiz no pivô; o lado esquerdo usa a mesma malha espelhada.
static func wing(span: float, chord: float, base_col: Color, tip_col: Color, cover_col: Color, team: Color, n_prim: int = 6, round_tip: bool = false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3.UP
	# membrana de base (braço) para não ficar vazado
	for k in 6:
		var z0 := span * 0.62 * k / 6.0
		feather(st, Vector3(chord * 0.25, 0.02, z0), Vector3(-1, 0, 0.12).normalized(), up, chord * (0.95 - k * 0.05), span * 0.16, base_col, base_col.lerp(tip_col, 0.4), 0.05)
	# coberteiras (curtas, por cima)
	for k in 7:
		var z0 := span * 0.08 + span * 0.55 * k / 7.0
		feather(st, Vector3(chord * 0.3, 0.06, z0), Vector3(-1, 0, 0.2).normalized(), up, chord * 0.45, span * 0.12, cover_col, cover_col.darkened(0.12), 0.02)
	# primárias em leque na ponta
	for i in n_prim:
		var t := float(i) / maxf(1.0, n_prim - 1)
		var ang := lerpf(0.15, 1.05, t)          # de "para fora" até "para trás"
		var d := Vector3(-sin(ang), 0, cos(ang))
		var ln := span * (0.55 - 0.18 * t) * (0.85 if round_tip else 1.0)
		var tip := tip_col.lerp(team, 0.55) if i < 2 else tip_col
		feather(st, Vector3(chord * 0.15, 0.0, span * 0.6), d, up, ln, span * (0.11 if not round_tip else 0.14), base_col.lerp(tip_col, 0.3), tip, 0.12)
	return _finish(st, _mat())

static func tail(n: int, length: float, width: float, c0: Color, c1: Color, spread: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var t := (float(i) / maxf(1.0, n - 1)) - 0.5
		var d := Vector3(-cos(t * spread), -0.12, sin(t * spread)).normalized()
		feather(st, Vector3.ZERO, d, Vector3.UP, length * (1.0 - absf(t) * 0.25), width, c0, c1, 0.05)
	return _finish(st, _mat())

## Olho: esclera/íris + pupila + brilho (emissivo leve, dá vida).
static func eye(st: SurfaceTool, at: Vector3, r: float, iris: Color, facing: Vector3) -> void:
	ellipsoid(st, at, Vector3(r, r, r), iris, iris.darkened(0.25), Basis(), 8, 6)
	ellipsoid(st, at + facing * r * 0.55, Vector3(r * 0.55, r * 0.55, r * 0.55), Color(0.04, 0.03, 0.03), Color(0.02, 0.02, 0.02), Basis(), 8, 6)
	ellipsoid(st, at + facing * r * 0.85 + Vector3(0, r * 0.35, 0), Vector3(r * 0.18, r * 0.18, r * 0.18), Color.WHITE, Color.WHITE, Basis(), 6, 4)

# ---------------- criaturas ----------------
## Retorna {"body": ArrayMesh, "wing": ArrayMesh, "tail": ArrayMesh, "wing_at": Vector3, "tail_at": Vector3, "scale": float}
static func build(kind: String, team: int) -> Dictionary:
	var key := "%s_%d" % [kind, team]
	if _cache.has(key):
		return _cache[key]
	var tc: Color = TEAM[team]
	var out := {}
	var file := "barquinhos" if kind in BOATS else ("monstros" if kind in ["ray", "golem", "kraken"] else ("dragao" if kind == "dragon" else "criaturas"))
	if AssetKit.has(file):
		# modelos do Blender; o código procedural abaixo fica só como reserva
		var info: Array = BLENDER[kind]
		out = {
			"body": AssetKit.mesh(file, kind + "_corpo", team),
			"wing": AssetKit.mesh(file, kind + "_asa", team),
			"tail": null if kind in ["griffin", "golem", "kraken"] or kind in BOATS else AssetKit.mesh(file, kind + "_cauda", team),
			"wing_at": info[0], "tail_at": info[1], "scale": info[2],
		}
		if kind == "dragon":
			out["head"] = AssetKit.mesh(file, "dragon_cabeca", team)
			out["jaw"] = AssetKit.mesh(file, "dragon_mandibula", team)
		_cache[key] = out
		return out
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gem := SurfaceTool.new()
	gem.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"falcon":
			var back := Color(0.42, 0.27, 0.16)
			var chest := Color(0.95, 0.88, 0.74)
			ellipsoid(st, Vector3(0, 0, 0), Vector3(0.85, 0.5, 0.45), back, chest, Basis(), 16, 10, 0.18, 3)
			ellipsoid(st, Vector3(0.82, 0.22, 0), Vector3(0.4, 0.38, 0.36), back.lightened(0.05), chest, Basis(), 14, 9)
			# máscara escura sob o olho
			for s in [-1.0, 1.0]:
				ellipsoid(st, Vector3(0.95, 0.12, s * 0.27), Vector3(0.12, 0.16, 0.05), Color(0.15, 0.1, 0.08), Color(0.15, 0.1, 0.08), Basis(), 8, 5)
				eye(st, Vector3(1.02, 0.3, s * 0.24), 0.09, Color(0.25, 0.15, 0.05), Vector3(0.6, 0, s * 0.8).normalized())
			# bico curvo amarelo/escuro
			cone(st, Vector3(1.12, 0.2, 0), Vector3(1.42, 0.08, 0), 0.12, Color(0.98, 0.78, 0.2), Color(0.2, 0.18, 0.18))
			# garras
			for s in [-1.0, 1.0]:
				cone(st, Vector3(0.1, -0.4, s * 0.16), Vector3(0.25, -0.7, s * 0.18), 0.06, Color(0.95, 0.8, 0.25), Color(0.15, 0.12, 0.1))
			ellipsoid(gem, Vector3(0.62, -0.05, 0), Vector3(0.09, 0.12, 0.09), tc, tc, Basis(), 8, 6)
			out["wing"] = wing(2.1, 1.0, back, Color(0.22, 0.14, 0.1), back.lightened(0.12), tc, 6)
			out["tail"] = tail(7, 1.0, 0.24, back, Color(0.2, 0.13, 0.09), 0.9)
			out["wing_at"] = Vector3(0.15, 0.2, 0.32)
			out["tail_at"] = Vector3(-0.75, 0.0, 0)
			out["scale"] = 1.5
		"owl":
			var fur := Color(0.6, 0.46, 0.32)
			var belly := Color(0.93, 0.86, 0.72)
			ellipsoid(st, Vector3(0, 0.1, 0), Vector3(0.75, 0.85, 0.72), fur, belly, Basis(), 16, 11, 0.22, 9)
			# disco facial claro com anel escuro
			ellipsoid(st, Vector3(0.5, 0.42, 0), Vector3(0.22, 0.5, 0.62), Color(0.97, 0.93, 0.85), Color(0.9, 0.84, 0.72), Basis(), 14, 9)
			ellipsoid(st, Vector3(0.46, 0.42, 0), Vector3(0.18, 0.56, 0.68), Color(0.4, 0.28, 0.18), Color(0.4, 0.28, 0.18), Basis(), 14, 9)
			for s in [-1.0, 1.0]:
				eye(st, Vector3(0.68, 0.5, s * 0.24), 0.17, Color(1.0, 0.62, 0.1), Vector3(1, 0, s * 0.25).normalized())
				# tufos de orelha
				feather(st, Vector3(0.25, 0.85, s * 0.35), Vector3(0.1, 1, s * 0.35).normalized(), Vector3(1, 0, 0), 0.45, 0.18, fur, fur.darkened(0.3), 0.0)
			cone(st, Vector3(0.7, 0.33, 0), Vector3(0.88, 0.18, 0), 0.07, Color(0.35, 0.3, 0.25), Color(0.15, 0.12, 0.1))
			for s in [-1.0, 1.0]:
				cone(st, Vector3(0.15, -0.6, s * 0.2), Vector3(0.3, -0.85, s * 0.22), 0.07, Color(0.6, 0.55, 0.45), Color(0.15, 0.12, 0.1))
			ellipsoid(gem, Vector3(0.6, -0.05, 0), Vector3(0.1, 0.13, 0.1), tc, tc, Basis(), 8, 6)
			out["wing"] = wing(1.8, 1.2, fur, fur.darkened(0.35), belly.lerp(fur, 0.5), tc, 6, true)
			out["tail"] = tail(5, 0.6, 0.26, fur, fur.darkened(0.35), 0.7)
			out["wing_at"] = Vector3(0.0, 0.3, 0.55)
			out["tail_at"] = Vector3(-0.65, -0.1, 0)
			out["scale"] = 1.45
		_:
			# grifo: corpo de leão dourado, peito de penas brancas, cabeça de águia com crista
			var gold := Color(0.86, 0.64, 0.3)
			var gold_dk := Color(0.62, 0.42, 0.18)
			var white := Color(0.97, 0.95, 0.9)
			ellipsoid(st, Vector3(-0.3, 0, 0), Vector3(1.15, 0.62, 0.58), gold, gold_dk, Basis(), 18, 11)
			ellipsoid(st, Vector3(0.55, 0.15, 0), Vector3(0.6, 0.65, 0.55), white, white.darkened(0.12), Basis(), 16, 10)
			ellipsoid(st, Vector3(1.05, 0.65, 0), Vector3(0.42, 0.42, 0.38), white, white.darkened(0.1), Basis(), 14, 9)
			for s in [-1.0, 1.0]:
				eye(st, Vector3(1.28, 0.78, s * 0.24), 0.08, Color(0.95, 0.6, 0.1), Vector3(0.6, 0, s * 0.8).normalized())
			cone(st, Vector3(1.38, 0.66, 0), Vector3(1.78, 0.48, 0), 0.16, Color(0.98, 0.75, 0.18), Color(0.4, 0.3, 0.12))
			# crista de penas
			for k in 4:
				feather(st, Vector3(0.9 - k * 0.1, 0.95, 0), Vector3(-0.8, 0.6, 0).normalized(), Vector3(0, 0, 1), 0.5 - k * 0.06, 0.16, white, tc.lerp(white, 0.4), 0.0)
			# patas: dianteiras de águia, traseiras de leão
			for s in [-1.0, 1.0]:
				cone(st, Vector3(0.45, -0.35, s * 0.3), Vector3(0.55, -1.05, s * 0.32), 0.13, white, Color(0.95, 0.78, 0.25))
				ellipsoid(st, Vector3(-0.95, -0.5, s * 0.3), Vector3(0.22, 0.38, 0.18), gold, gold_dk, Basis(), 10, 7)
				ellipsoid(st, Vector3(-0.92, -0.92, s * 0.3), Vector3(0.18, 0.1, 0.16), gold_dk, gold_dk, Basis(), 8, 5)
			# cauda com tufo
			cone(st, Vector3(-1.4, 0.1, 0), Vector3(-2.2, 0.55, 0), 0.07, gold, gold_dk)
			ellipsoid(st, Vector3(-2.25, 0.6, 0), Vector3(0.2, 0.15, 0.15), gold_dk.darkened(0.2), gold_dk, Basis(), 8, 5)
			# coleira com gema
			ellipsoid(gem, Vector3(0.78, 0.3, 0), Vector3(0.12, 0.16, 0.12), tc, tc, Basis(), 8, 6)
			out["wing"] = wing(3.3, 1.7, white, Color(0.95, 0.75, 0.35), white.darkened(0.05), tc, 7)
			out["tail"] = null
			out["wing_at"] = Vector3(0.2, 0.5, 0.5)
			out["tail_at"] = Vector3.ZERO
			out["scale"] = 1.75
	var body := _finish(st, _mat())
	_finish(gem, _mat(true, tc), body)
	out["body"] = body
	_cache[key] = out
	return out
