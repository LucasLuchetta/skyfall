class_name CombatFx
extends Node3D
## Apresentação do combate: tiros, impactos, explosões e habilidades. Só escuta os sinais; não mexe na simulação.
## Texturas em assets/textures/fx (tools/textura_fx.py) e shaders fx_*.gdshader. Para conferir: tools/teste_efeitos.tscn.

static var quiet := false      ## filme: sem números de dano

const FIRE := Color(1.0, 0.62, 0.22)
const SMOKE := Color(0.66, 0.62, 0.66, 0.95)
const SOOT := Color(0.4, 0.36, 0.4, 0.9)
const EMBER := Color(1.0, 0.5, 0.12)
const GOLD := Color(1.0, 0.72, 0.25)
## Cor da bala por time: dá para ver de longe de quem é o tiro.
const SHOT: Array[Color] = [Color(0.06, 0.5, 1.0), Color(1.0, 0.24, 0.08)]

# ---------------- tiros ----------------
## Cada navio tem a sua bala. Torres e barquinhos usam FERRO.
enum { FERRO, CORRENTE, FOGUETE, DERRETIDO, CRANIO, CRISTAL }
## bala: desenho do rastro (fx_bala), largura e comprimento em relação ao tamanho k, e onde fica a frente do rastro
const LOOK := {
	FERRO: {"tail": 0, "w": 5.0, "asp": 3.3, "front": 0.5},
	CORRENTE: {"tail": 4, "w": 7.2, "asp": 2.4, "front": 0.0},
	FOGUETE: {"tail": 0, "w": 3.2, "asp": 4.2, "front": -0.55},
	DERRETIDO: {"tail": 0, "w": 6.6, "asp": 2.4, "front": 0.5},
	CRANIO: {"tail": 0, "w": 5.4, "asp": 3.6, "front": 0.5, "pal": 1},
	CRISTAL: {"tail": 2, "w": 4.2, "asp": 5.0, "front": 0.0},
}
const GHOST := Color(0.12, 0.95, 0.42)
const ICE := Color(0.55, 0.88, 1.0)

## Boca do canhão, no mesmo estilo da bala.
func muzzle_blast(at: Vector3, dir: Vector3, k: float = 1.0, team: int = -1, st: int = FERRO) -> void:
	match st:
		CRISTAL:
			var c: Color = SHOT[maxi(team, 0)]
			star(at + dir * k, c, 8.0 * k, 0.16)
			ring(at + dir * 1.5 * k, c, 4.5 * k, 0.28, dir)
			glyphs(at + dir * k, 2, ICE, 5, 21.0, 0.4, 1.3 * k, 0.6)
			return
		CORRENTE:
			ring(at + dir * 1.6 * k, Color(0.95, 0.97, 1.0), 4.6 * k, 0.25, dir)
			puffs(at + dir * 2.0 * k, 0, Color(0.92, 0.93, 1.0, 0.9), 5, 17.0 * k, 0.7, 2.4 * k, dir, 16.0, -0.6)
			sparks(at + dir * k, Color(1.0, 0.85, 0.5), 5, 30.0 * k, dir, 14.0)
			return
		FOGUETE:
			sparks(at + dir * k, Color(1.0, 0.8, 0.3), 14, 24.0 * k, dir, 40.0)
			puffs(at + dir * k, 0, Color(0.96, 0.9, 0.84, 0.9), 8, 9.0 * k, 1.1, 2.9 * k, -dir, 60.0, -1.0)
	var q := _quad("boca", {}, GHOST if st == CRANIO else EMBER)
	var s := 0.55 if st == FOGUETE else (1.3 if st == DERRETIDO else 1.0)
	q.transform = Transform3D(_axis(dir, 9.5 * k * s, 7.5 * k * s), at)
	_play(q, 0.16)
	puffs(at + dir * 1.6 * k, 2 if st == CRANIO else 1, Color.WHITE, 5, 24.0 * k * s, 0.42, 1.9 * k * s, dir, 13.0, -1.0)
	if st == CRANIO:
		puffs(at + dir * 2.0 * k, 2, GHOST, 6, 9.0 * k, 0.9, 2.6 * k, dir, 26.0, -1.5)
	elif st != FOGUETE:
		sparks(at + dir * k, Color(1.0, 0.75, 0.35), 6, 26.0 * k, dir, 22.0)
		puffs(at + dir * 2.2 * k, 0, SOOT if st == DERRETIDO else SMOKE, 7, 12.0 * k, 1.2, 3.1 * k * s, dir, 24.0, -1.2)

## Projétil. Também usado pelos barcos e monstros.
func shot(team: int, k: float, at: Vector3, st: int = FERRO) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.set_meta("k", k)
	n.set_meta("from", at)
	n.set_meta("st", st)
	var c := SHOT[team]
	var lk: Dictionary = LOOK[st]
	var tail := _quad("bala", {"style": lk["tail"], "aspect": lk["asp"], "pal": lk.get("pal", 0)}, c)
	tail.name = "tail"
	n.add_child(tail)
	var body := MeshInstance3D.new()
	body.name = "corpo"
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var size := k
	var trail: Fagulhas
	match st:
		FERRO, DERRETIDO:      # bala de ferro envolta em fogo / gota de metal derretido
			var hot := st == DERRETIDO
			body.mesh = _ball_mesh()
			body.material_override = _mat("ferro", {"melt": 1.0} if hot else {})
			size = (4.0 if hot else 3.0) * k
			var lick := _quad("bala", {"style": 3, "aspect": lk["asp"]}, c)
			lick.material_override.render_priority = 8
			lick.name = "fogo"
			n.add_child(lick)
			if hot:
				trail = _particles(0, Color(0.27, 0.23, 0.27, 0.95), 20, 0.8, 0.9, 2.9 * k, 180.0, -0.8, false)
			else:
				trail = _particles(0, Color(0.9, 0.9, 0.94, 0.85).lerp(Color(c, 0.85), 0.35), 18, 0.6, 0.6, 2.0 * k, 180.0, -0.5, false)
		CORRENTE:
			_kit_body(body, "corrente", team)
			size = 1.45 * k
			trail = _particles(0, Color(0.95, 0.96, 1.0, 0.6), 10, 0.4, 0.35, 1.3 * k, 180.0, 0.0, false)
		FOGUETE:
			_kit_body(body, "foguete", team)
			size = 1.15 * k
			trail = _embers(Color(1.0, 0.78, 0.25), k, 1, 20)
		CRANIO:
			_kit_body(body, "cranio", team)
			size = 1.5 * k
			trail = _particles(2, GHOST, 14, 0.8, 0.7, 1.9 * k, 180.0, -1.4, false)
		CRISTAL:
			body.mesh = _gem_mesh()
			body.material_override = _mat("cristal", {"color": c})
			size = 1.4 * k
			trail = _embers(ICE, k, 2, 12)
	n.set_meta("size", size)
	n.add_child(body)
	trail.name = "rastro"
	n.add_child(trail)
	add_child(n)
	return n

static var _over: Dictionary = {}
## Malha do Blender desenhada por cima da linha de mira (fila transparente, com profundidade própria).
func _kit_body(mi: MeshInstance3D, node: String, team: int) -> void:
	mi.mesh = AssetKit.mesh("tiros", node, team)
	for i in mi.mesh.get_surface_count():
		var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
		if not _over.has(src):
			var m := src.duplicate() as StandardMaterial3D
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
			m.render_priority = 7
			_over[src] = m
		mi.set_surface_override_material(i, _over[src])

func _embers(c: Color, k: float, shape: int, amount: int) -> Fagulhas:
	var p := _particles(2, c, amount, 2.0, 0.5, 1.3 * k, 180.0, 1.0, false)
	p.draw_pass_1 = _sized("glifo", {"shape": shape}, 1.5 * k)
	return p

## Rastro virado contra o movimento; cresce até o tamanho cheio para não nascer atrás do canhão.
func _aim_tail(n: Node3D, vel: Vector3) -> void:
	var k: float = n.get_meta("k")
	var st: int = n.get_meta("st")
	var lk: Dictionary = LOOK[st]
	var d := vel.normalized()
	var w: float = float(lk["w"]) * k
	var full: float = w * float(lk["asp"])
	var len: float = minf(full, n.position.distance_to(n.get_meta("from")) + w * 0.8)
	var tail: Node3D = n.get_node("tail")
	tail.basis = _axis(-d, len, w)
	tail.position = d * w * float(lk["front"]) * (len / full if st in [FERRO, DERRETIDO, CRANIO] else 1.0)
	var lick := n.get_node_or_null("fogo") as Node3D
	if lick:
		lick.transform = tail.transform
	var t := Time.get_ticks_msec() * 0.001
	var body: Node3D = n.get_node("corpo")
	var b := _axis(d, 1.0, 1.0)
	match st:
		FERRO, DERRETIDO:
			b *= Basis(Vector3.RIGHT, t * (11.0 if st == FERRO else 4.0))
		CORRENTE:
			b = Basis(Vector3.UP, t * 17.0) * Basis(Vector3.RIGHT, 0.35)
		CRISTAL, FOGUETE:
			b *= Basis(Vector3.UP, t * (14.0 if st == CRISTAL else 7.0))
		CRANIO:      # de pé, olhando para onde vai
			var side := d.cross(Vector3.UP).normalized()
			b = Basis(-side, d, -side.cross(d)) * Basis(Vector3.RIGHT, -0.85) * Basis(Vector3.BACK, sin(t * 9.0) * 0.2)
	body.basis = b.scaled_local(Vector3.ONE * float(n.get_meta("size")))

## Some com a bala, mas deixa a fumaça terminar no ar.
func drop(n: Node3D) -> void:
	var t: Fagulhas = n.get_node("rastro")
	t.emitting = false
	t.reparent(self)
	var tw := t.create_tween()
	tw.tween_interval(t.lifetime + 0.1)
	tw.tween_callback(_devolve.bind(t))
	n.queue_free()

## Impacto de cada bala.
func strike(at: Vector3, k: float, st: int) -> void:
	match st:
		CORRENTE:      # corta: anel de vento, talhos cruzados e muita lasca
			ring(at, Color(0.95, 0.97, 1.0), 7.5 * k, 0.28, Vector3.UP)
			star(at, Color(1.0, 0.9, 0.7), 11.0 * k, 0.13)
			var cut := _quad("talho", {}, Color(0.32, 0.62, 1.0))
			cut.position = at
			cut.scale = Vector3.ONE * 17.0 * k
			_play(cut, 0.42)
			puffs(at, 0, Color(0.95, 0.96, 1.0, 0.9), 6, 9.0 * k, 0.6, 2.6 * k)
			debris(at, Color(0.62, 0.42, 0.26), 14, 1.1 * k)
			sparks(at, Color(1.0, 0.85, 0.5), 10, 30.0 * k)
		FOGUETE:      # fogo de artifício: três cores em coroa
			star(at, Color(1.0, 0.85, 0.35), 13.0 * k, 0.18)
			_estouro(at, 11.5 * k, 0.48, 0)
			for e: Array in [[Color(1.0, 0.74, 0.2), 20.0, 1], [Color(1.0, 0.25, 0.3), 14.0, 1], [Color(0.3, 0.9, 1.0), 9.0, 1]]:
				glyphs(at, e[2], e[0], 14, float(e[1]) * 2.3 * k, 0.85, 3.8 * k, 3.6 * k)
			sparks(at, Color(1.0, 0.85, 0.4), 22, 34.0 * k)
			puffs(at, 0, Color(0.96, 0.9, 0.86, 0.85), 4, 4.0, 1.0, 3.2 * k)
		DERRETIDO:      # respingo: bolha grande, gotas em arco e fuligem
			_estouro(at, 17.0 * k, 0.62, 2)
			star(at, EMBER, 15.0 * k, 0.16)
			for i in 6:
				_shard(at, k * 1.1, true)
			puffs(at + Vector3.UP * k, 0, SOOT, 7, 5.0 * k, 1.7, 4.6 * k, Vector3.UP, 45.0, -3.5)
			sparks(at, Color(1.0, 0.55, 0.12), 16, 22.0 * k)
		CRANIO:      # fogo-fátuo: chama verde e almas que sobem
			_estouro(at, 13.0 * k, 0.6, 1)
			ring(at, GHOST, 8.0 * k, 0.45, Vector3.UP)
			puffs(at, 2, GHOST, 7, 6.0 * k, 1.2, 3.4 * k, Vector3.UP, 60.0, -5.0)
			_soul(at, k)
			glyphs(at, 3, Color(0.5, 1.0, 0.65), 9, 9.0 * k, 0.9, 1.6 * k, 1.5)
		CRISTAL:      # estilhaça: cacos claros e losangos
			star(at, ICE, 13.0 * k, 0.2)
			_estouro(at, 11.0 * k, 0.45, 3)
			ring(at, ICE, 8.0 * k, 0.35, Vector3.UP)
			debris(at, Color(0.62, 0.9, 1.0), 14, 1.0 * k)
			glyphs(at, 2, ICE, 12, 19.0 * k, 0.65, 3.0 * k, 3.4 * k)
			puffs(at, 2, ICE, 4, 4.0, 0.6, 3.0 * k)
		_:      # ferro: bola de fogo e estilhaços em brasa
			_estouro(at, 13.0 * k, 0.5, 0)
			star(at, FIRE, 13.0 * k, 0.14)
			for i in 5:
				_shard(at, k, false)
			sparks(at, Color(1.0, 0.75, 0.35), 12, 28.0 * k)
			puffs(at, 0, SOOT, 4, 3.0, 1.2, 3.2 * k, Vector3.UP, 50.0, -3.0)

static var _bones: PackedStringArray = []
## Nome do material de cada parte da caveira (vem do arquivo do Blender).
static func _bone_of(i: int) -> String:
	if _bones.is_empty():
		var inst: Node = (load("res://assets/models/tiros.glb") as PackedScene).instantiate()
		var mesh := (inst.find_child("cranio", true, false) as MeshInstance3D).mesh
		for k in mesh.get_surface_count():
			_bones.append(mesh.surface_get_material(k).resource_name)
		inst.free()
	return _bones[i]

## Caveira fantasma que cresce, sobe e se desfaz.
func _soul(at: Vector3, k: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = AssetKit.mesh("tiros", "cranio", 0)
	for i in m.mesh.get_surface_count():
		m.set_surface_override_material(i, _mat("alma", {"part": {"ferro": 1, "espectro": 2}.get(_bone_of(i), 0)}))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var face := Vector3(0, 0.72, 0.69)
	var b := Basis(Vector3.RIGHT, face, Vector3.RIGHT.cross(face))
	var tw := m.create_tween()
	tw.tween_method(func(t: float) -> void:
		m.position = at + Vector3(0, 2.0 + 6.5 * t, 0) * k
		m.basis = (b * Basis(Vector3.UP, sin(t * 9.0) * 0.2)).scaled_local(Vector3.ONE * k * (3.1 * ease(minf(1.0, t * 3.0), 0.4)))
		m.set_instance_shader_parameter("prog", smoothstep(0.4, 1.0, t)), 0.0, 1.0, 1.05)
	tw.tween_callback(m.queue_free)

func _estouro(at: Vector3, size: float, dur: float, pal: int) -> void:
	# clarão de uma batida e, em seguida, bolas de fogo simuladas que incham e viram fumaça
	var n := 3 if size < 8.0 else (6 if size < 20.0 else 11)
	var p := _particles(10 + pal, Color.WHITE, n, size * 0.75, dur * 1.9, size * 0.62, 180.0, -2.5, true)
	_fire_once(p, at, Vector3.UP, dur * 1.9)
	if size > 8.0:
		_fire_once(_particles(10 + pal, Color.WHITE, n * 2, size * 1.7, dur * 1.3, size * 0.26, 180.0, 3.0, true), at, Vector3.UP, dur * 1.3)

## Estilhaço de ferro (ou gota derretida) voando em arco com um fio de chama atrás.
func _shard(at: Vector3, k: float, drop_: bool) -> void:
	var n := Node3D.new()
	n.position = at
	var m := MeshInstance3D.new()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.mesh = _ball_mesh() if drop_ else _chip_mesh()
	m.material_override = _mat("ferro", {"melt": 1.0} if drop_ else {})
	n.add_child(m)
	var tail := _quad("bala", {"style": 0, "aspect": 3.3, "pal": 0}, Color(0.5, 0.06, 0.03))
	n.add_child(tail)
	add_child(n)
	var a := randf() * TAU
	var v := Vector3(cos(a), 0, sin(a)) * randf_range(11, 21) * k + Vector3.UP * randf_range(5, 15) * k
	var size := randf_range(0.7, 1.25) * k
	var life := randf_range(0.5, 0.8)
	var tw := n.create_tween()
	tw.tween_method(func(t: float) -> void:
		n.position = at + v * t + Vector3.DOWN * 17.0 * t * t
		var vel := (v + Vector3.DOWN * 34.0 * t).normalized()
		var s := size * (1.0 - pow(t / life, 3.0))
		m.basis = (Basis(Vector3(0.6, 0.0, 0.8), t * 19.0 + a)).scaled_local(Vector3.ONE * maxf(s, 0.01))
		tail.basis = _axis(-vel, 4.6 * maxf(s, 0.01), 1.7 * maxf(s, 0.01))
		tail.position = vel * 0.7 * s, 0.0, life, life)
	tw.tween_callback(n.queue_free)

static var _cm: ArrayMesh
## Caco de ferro: tetraedro torto.
static func _chip_mesh() -> ArrayMesh:
	if _cm == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var p := [Vector3(0.8, 0.1, 0), Vector3(-0.5, 0.35, 0.45), Vector3(-0.4, 0.2, -0.5), Vector3(-0.1, -0.5, 0.05)]
		for f: Array in [[0, 1, 2], [0, 3, 1], [0, 2, 3], [1, 3, 2]]:
			for i: int in f:
				st.add_vertex(p[i])
		st.generate_normals()
		_cm = st.commit()
	return _cm

static var _gm: ArrayMesh
## Cristal comprido de seis faces, ponta em +Y.
static func _gem_mesh() -> ArrayMesh:
	if _gm == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 6:
			var a := TAU * i / 6.0
			var b := TAU * (i + 1) / 6.0
			var p := Vector3(cos(a), 0.4, sin(a)) * Vector3(0.95, 1, 0.95)
			var q := Vector3(cos(b), 0.4, sin(b)) * Vector3(0.95, 1, 0.95)
			for v: Vector3 in [Vector3(0, 2.6, 0), p, q, Vector3(0, -2.2, 0), q, p]:
				st.add_vertex(v)
		st.generate_normals()
		_gm = st.commit()
	return _gm

# ---------------- impactos e explosões ----------------

## Explosão grande em três tempos: clarão, bolas de fogo em sequência e coluna de fumaça com pedaços em chamas.
func explosion(at: Vector3, k: float = 1.0, wood: bool = false, coluna: bool = false) -> void:
	star(at, FIRE, 24.0 * k, 0.24)
	ring(at, FIRE, 15.0 * k, 0.55, Vector3.UP)
	_flash(at, FIRE, 14.0, 0.4)
	puffs(at, 1, Color.WHITE, 12, 13.0 * k, 0.85, 7.0 * k)
	sparks(at, Color(1.0, 0.72, 0.3), 34, 42.0 * k)
	debris(at, Color(0.55, 0.36, 0.22) if wood else Color(0.66, 0.6, 0.55), 22, k)
	if coluna:      # naufrágio
		_fire_once(fumaca(Color(0.21, 0.19, 0.21, 0.5), 26, 11.0 * k, 2.6, 8.0 * k, 0.8, true, false, 48.0), at + Vector3(0, 1.0 * k, 0), Vector3.UP, 2.8)
	else:
		puffs(at + Vector3(0, 2.0 * k, 0), 0, SOOT, 9, 7.0 * k, 2.4, 7.0 * k, Vector3.UP, 38.0, -4.0)
	for i in 3:
		_later(0.09 + 0.1 * i, func() -> void:
			var o := at + Vector3(randf_range(-1, 1), randf_range(-0.3, 0.9), randf_range(-1, 1)) * 5.0 * k
			star(o, FIRE, 11.0 * k, 0.16)
			puffs(o, 1, Color.WHITE, 6, 7.0 * k, 0.7, 4.6 * k))
	for i in 5:
		_chunk(at, k)

## Pedaço em chamas voando em arco, deixando fogo e fumaça.
func _chunk(at: Vector3, k: float) -> void:
	var p := _particles(1, Color.WHITE, 12, 0.6, 0.6, 1.3 * k, 180.0, -1.0, false)
	p.position = at
	add_child(p)
	var v := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(9, 17) * k + Vector3.UP * randf_range(13, 21) * sqrt(k)
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void: p.position = at + v * t + Vector3.DOWN * 16.0 * t * t, 0.0, 1.15, 1.15)
	tw.tween_callback(func() -> void: p.emitting = false)
	tw.tween_interval(0.8)
	tw.tween_callback(p.queue_free)

# ---------------- habilidades ----------------

const ELO := 1.6       ## passo entre elos
## Arpão: voa com a corrente frouxa, crava, estica, dá o tranco. Errou: a corrente recolhe. Escapou: os elos caem.
func _chain(ship: ShipState, hk: Dictionary) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = AssetKit.mesh("tiros", "elo", ship.team, AssetKit.NAVIO)
	mm.instance_count = 64
	var chain := MultiMeshInstance3D.new()
	chain.multimesh = mm
	chain.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 200, 800))
	add_child(chain)
	var iron := ShaderMaterial.new()      # próprio de cada corrente: ela fica em brasa com a força
	iron.shader = load("res://shaders/fx_brasa.gdshader")
	iron.set_shader_parameter("noise_tex", _t("ruido"))
	iron.set_shader_parameter("base", Color(0.62, 0.55, 0.47))
	chain.material_override = iron
	var head := AssetKit.instance("tiros", "arpao", self, Vector3.ZERO, ship.team, AssetKit.NAVIO)
	var steel := iron.duplicate() as ShaderMaterial
	steel.set_shader_parameter("base", Color(0.6, 0.56, 0.52))
	for i in head.mesh.get_surface_count():
		if head.mesh.surface_get_material(i).resource_name in ["aco", "ferro"]:
			head.set_surface_override_material(i, steel)
	var wind := _quad("bala", {"style": 4, "aspect": 6.0}, Color(0.9, 0.96, 1.0))
	add_child(wind)
	var smoke := _particles(0, Color(0.93, 0.94, 0.98, 0.7), 22, 0.5, 0.5, 1.7, 180.0, -0.4, false)
	add_child(smoke)
	var st := {"t": 0.0, "stuck": 0.0, "back": 0.0, "spark": 0.0, "tip": hk["pos"] as Vector3, "dir": hk["dir"] as Vector3}
	var upd := func() -> bool:
		var dt := get_physics_process_delta_time()
		st["t"] += dt
		var tip: Vector3 = st["tip"]
		var loose := 1.0
		var heat := 0.0
		var shake := 0.0
		if hk.has("target"):
			var o: Variant = hk["target"]
			if hk.has("done"):
				if not hk.has("yank"):
					_chain_falls(mm, st["n"] if st.has("n") else 0, iron)
				return false
			var out: Vector3 = ship.position - o.position
			tip = o.position + Vector3(out.x, 0, out.z).normalized() * 1.6 + Vector3(0, 0.9, 0)
			st["stuck"] += dt
			loose = 0.0
			heat = 2.2 * exp(-2.5 * float(st["stuck"])) if st.has("yanked") else 0.55 + 0.9 * exp(-4.0 * float(st["stuck"]))
			shake = 0.75 * exp(-5.0 * float(st["stuck"]))
			if hk.has("yank") and not st.has("yanked"):
				st["yanked"] = true
				st["stuck"] = 0.0
			st["spark"] -= dt
			if st["spark"] <= 0.0:
				st["spark"] = 0.28
				sparks(tip, Color(1.0, 0.8, 0.45), 7, 16.0)
				debris(tip, Color(0.5, 0.33, 0.2), 2, 0.6)
		elif hk.has("done"):      # errou: recolhe depressa
			st["back"] += dt
			loose = 0.6
			tip = tip.lerp(ship.position + Vector3(0, 0.8, 0), minf(1.0, dt * 7.0 + float(st["back"]) * 0.35))
			if st["back"] > 0.6 or tip.distance_to(ship.position) < 5.0:
				return false
		else:
			tip = hk["pos"] + Vector3(0, 0.8, 0)
		st["tip"] = tip
		iron.set_shader_parameter("heat", heat)
		steel.set_shader_parameter("heat", 0.8 if not hk.has("target") else clampf(heat, 0.62, 1.0))
		var flat := Vector3(tip.x - ship.position.x, 0, tip.z - ship.position.z).normalized()
		var a := ship.position + Vector3(0, 1.0, 0) + flat * 2.6
		var d := (tip - a).normalized() if tip.distance_to(a) > 0.5 else flat
		var turn := _axis(d, 1.0, 1.0)
		var spin: float = float(st["t"]) * 9.0 if not hk.has("target") else 0.5
		head.transform = Transform3D(turn * Basis(Vector3.UP, spin) * Basis.from_scale(Vector3.ONE * 1.75), tip - d * 4.6)
		var flying: bool = not hk.has("target") and not hk.has("done")
		wind.visible = flying
		smoke.emitting = flying
		smoke.position = tip - d * 7.0
		wind.transform = Transform3D(_axis(-d, minf(20.0, tip.distance_to(a)), 4.6), tip - d * 1.0)
		var end := tip - d * 10.4
		var to := end - a
		var len := to.length() if to.dot(d) > 0.0 else 0.0
		var n := clampi(int(len / ELO), 0, mm.instance_count)
		st["n"] = n
		mm.visible_instance_count = n
		var side := d.cross(Vector3.UP).normalized()
		var tm := float(st["t"])
		var at := func(u: float) -> Vector3:      # onda frouxa no voo; vibração de corda ao esticar
			var hang := sin(u * PI)
			return a + to * u + side * (sin(u * len * 0.32 - tm * 21.0) * loose * 1.5 * hang + sin(u * PI * 3.0) * sin(tm * 70.0) * shake * hang) + Vector3.DOWN * hang * loose * 1.2
		for k in n:
			var p0: Vector3 = at.call(float(k) / n)
			var p1: Vector3 = at.call(float(k + 1) / n)
			var step := p1 - p0
			var bs := _axis(step, 1.0, 1.0) * Basis(Vector3.UP, PI / 2.0 * (k % 2) + 0.4) * Basis.from_scale(Vector3(1.3, step.length() / ELO * 1.17, 1.3))
			mm.set_instance_transform(k, Transform3D(bs, (p0 + p1) * 0.5))
		return true
	upd.call()
	_chains.append(upd)
	_chain_nodes.append([chain, head, wind, smoke])

## Corrente partida: os elos se soltam e caem girando.
func _chain_falls(mm: MultiMesh, n: int, iron: Material) -> void:
	for k in range(0, n, 2):
		var mi := MeshInstance3D.new()
		mi.mesh = mm.mesh
		mi.material_override = iron
		var from := mm.get_instance_transform(k)
		add_child(mi)
		var v := Vector3(randf_range(-6, 6), randf_range(2, 9), randf_range(-6, 6))
		var ax := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized()
		var tw := mi.create_tween()
		tw.tween_method(func(t: float) -> void: mi.transform = Transform3D(Basis(ax, t * 9.0) * from.basis * (1.0 - t * t), from.origin + v * t + Vector3.DOWN * 22.0 * t * t), 0.0, 0.95, 0.95)
		tw.tween_callback(mi.queue_free)

var _chains: Array[Callable] = []
var _chain_nodes: Array = []

# ---------------- peças ----------------
static var _tex := {}
static func _t(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = load("res://assets/textures/fx/%s.png" % n)
	return _tex[n]

static var _mats := {}
static func _mat(shader: String, params: Dictionary = {}) -> ShaderMaterial:
	var key := shader + str(params)
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/fx_%s.gdshader" % shader)
		var t: String = {"puff": "fumaca", "glifo": "glifos", "clarao": "clarao", "jato": "jato", "fogo_real": "fogo_real"}.get(shader, "")
		if t != "":
			m.set_shader_parameter("tex", _t(t))
		m.set_shader_parameter("noise_tex", _t("ruido"))
		for p: String in params:
			m.set_shader_parameter(p, params[p])
		m.render_priority = {"puff": 0, "runa": 0, "bala": 6, "boca": 6, "estouro": 6, "fogo_real": 7, "raio": 6, "helice": 7, "espectro": 2, "alma": 8, "talho": 7, "glifo": 7, "ferro": 7, "cristal": 7}.get(shader, 1)      # a mira usa 5: a bala passa por cima dela
		_mats[key] = m
	return _mats[key]

static var _qm: QuadMesh
func _quad(shader: String, params: Dictionary, color: Color) -> MeshInstance3D:
	if _qm == null:
		_qm = QuadMesh.new()
		_qm.size = Vector2.ONE
	var q := MeshInstance3D.new()
	q.mesh = _qm
	q.material_override = _mat(shader, params)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.extra_cull_margin = 30.0
	q.set_instance_shader_parameter("tint", color)
	q.set_instance_shader_parameter("seed", randf())
	return q

## Faz o quadro viver por dur segundos (prog 0 -> 1) e sumir.
func _play(q: MeshInstance3D, dur: float) -> void:
	add_child(q)
	q.set_instance_shader_parameter("prog", 0.0)
	var tw := q.create_tween()
	tw.tween_method(func(v: float) -> void: q.set_instance_shader_parameter("prog", v), 0.0, 1.0, dur)
	tw.tween_callback(q.queue_free)

func _later(secs: float, what: Callable) -> void:
	if secs <= 0.0:
		what.call()
		return
	var tw := create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(what)

static func _axis(dir: Vector3, len: float, width: float) -> Basis:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector3.UP
	var x := d.cross(Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT).normalized()
	return Basis(x * width, d * maxf(len, 0.01), x.cross(d) * width)

func star(at: Vector3, color: Color, size: float, dur: float) -> void:
	var q := _quad("clarao", {}, color)
	q.position = at
	q.scale = Vector3.ONE * size
	_play(q, dur)

func jet(at: Vector3, dir: Vector3, len: float, width: float, color: Color, dur: float, kind: int = 0) -> MeshInstance3D:
	var q := _quad("bala", {"style": 4, "aspect": 6.0}, color) if kind == 2 else _quad("jato", {"kind": kind}, color)
	q.transform = Transform3D(_axis(dir, len, width), at)
	_play(q, dur)
	return q

## Onda de choque no plano de normal dada.
func ring(at: Vector3, color: Color, size: float, dur: float, normal: Vector3) -> void:
	var q := _quad("onda", {}, color)
	var b := _axis(normal, 1.0, 1.0)
	q.transform = Transform3D(Basis(b.x * size * 2.0, b.z * size * 2.0, b.y), at)
	_play(q, dur)

var _follow: Array = []       # [nó, navio, deslocamento]
## kind: 0 rosa dos ventos, 1 brasa, 2 almas, 3 geada, 4 pétalas, 5 aviso.
func rune(ship: ShipState, color: Color, radius: float, secs: float, kind: int = 0) -> void:
	var q := _quad("runa", {"kind": kind}, color)
	q.basis = Basis(Vector3.RIGHT * radius * 2.0, Vector3.FORWARD * radius * 2.0, Vector3.UP)
	q.position = ship.position + Vector3(0, -2.2, 0)
	_play(q, secs)
	_follow.append([q, ship, Vector3(0, -2.2, 0)])

func column(ship: ShipState, color: Color, height: float, width: float, secs: float) -> void:
	var q := jet(ship.position + Vector3(0, -2.5, 0), Vector3.UP, height, width, color, secs, 3)
	_follow.append([q, ship, Vector3(0, -2.5, 0)])

static var _bm: SphereMesh
static func _ball_mesh() -> SphereMesh:
	if _bm == null:
		_bm = SphereMesh.new()
		_bm.radius = 0.5
		_bm.height = 1.0
		_bm.radial_segments = 24
		_bm.rings = 12
	return _bm

static var _pms := {}
static var _pmesh := {}
static func _curve(pts: Array) -> CurveTexture:
	var c := Curve.new()
	for p: Vector2 in pts:
		c.add_point(p)
	var t := CurveTexture.new()
	t.curve = c
	return t

## Partículas de fumaça/fogo/magia. A direção é o eixo Y do nó. Processos e malhas ficam guardados: tiro repetido não cria recurso novo.
## Quanto das partículas sai: o jogo baixa isto quando a placa de vídeo aperta.
static var quanto := 1.0

## Reserva de sistemas de partículas, por quantidade. Criar um pede memória de vídeo ao Windows e apagar a devolve: numa
## briga isso tomava mais da metade do tempo do processador. Aqui eles vão e voltam.
var _reserva := {}
const LOTES := {3: 12, 5: 40, 8: 40, 12: 24, 18: 16, 26: 10, 40: 4}      ## tamanhos usados e quantos já nascem prontos
func _pega(pedido: int) -> Fagulhas:
	var n := pedido
	var falta := 1000
	for k: int in LOTES:
		if absi(k - pedido) < falta and pedido <= 48:
			falta = absi(k - pedido)
			n = k
	var l: Array = _reserva.get(n, [])
	var p: Fagulhas = l.pop_back() if not l.is_empty() else null
	if p == null:
		p = Fagulhas.new()
		p.amount = n
	else:
		p.zerar()
	return p

func encher_reserva() -> void:
	for n: int in LOTES:
		for i: int in LOTES[n]:
			var p := Fagulhas.new()
			p.amount = n
			p.emitting = false
			(_reserva.get_or_add(n, []) as Array).append(p)

func _devolve(p: Fagulhas) -> void:
	p.emitting = false
	if p.get_parent():
		p.get_parent().remove_child(p)
	(_reserva.get_or_add(p.amount, []) as Array).append(p)

func _notification(o: int) -> void:
	if o == NOTIFICATION_PREDELETE:
		for l: Array in _reserva.values():
			for p: Fagulhas in l:
				p.free()

func _particles(mode: int, color: Color, amount: int, spd: float, life: float, size: float, spread: float, lift: float, once: bool) -> Fagulhas:
	var p := _pega(maxi(1, amount if amount < 4 else ceili(amount * snappedf(quanto, 0.25))))
	p.lifetime = life
	p.one_shot = once
	p.explosiveness = 0.92 if once else 0.0
	p.randomness = 0.3
	var key := "%d%s%.2f%.2f%.1f%.2f%.1f" % [mode, color.to_html(), spd, spread, lift, life, size]
	if not _pms.has(key):
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3.UP
		pm.spread = spread
		pm.initial_velocity_min = spd * 0.4
		pm.initial_velocity_max = spd
		pm.damping_min = spd * 0.6
		pm.damping_max = spd * 1.1
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.4 + size * (0.42 if spread > 90.0 else 0.12)
		pm.gravity = Vector3(0, -lift, 0)
		pm.angle_min = -40.0
		pm.angle_max = 40.0
		pm.angular_velocity_min = -35.0
		pm.angular_velocity_max = 35.0
		pm.scale_min = 0.55
		pm.scale_max = 1.15
		pm.lifetime_randomness = 0.35
		pm.anim_offset_min = 0.0
		pm.anim_offset_max = 0.999
		pm.scale_curve = _curve([Vector2(0, 0.45), Vector2(0.18, 0.9), Vector2(1, 1.25)])
		pm.color = color
		_pms[key] = pm
	p.process_material = _pms[key]
	match mode:      # 1 fogo e 2 fogo-fátuo usam a chama simulada; 10+ são os tons do estouro
		0: p.draw_pass_1 = _sized("puff", {"mode": 0}, size)
		1: p.draw_pass_1 = _sized("fogo_real", {"energy": 1.5, "smoke": 0.85, "calor": 0.68}, size * 1.7)
		2: p.draw_pass_1 = _sized("fogo_real", {"energy": 1.1, "smoke": 0.6, "hue": 1, "calor": 0.75}, size * 1.6)
		_: p.draw_pass_1 = _sized("fogo_real", {"energy": 1.7, "calor": 0.7, "smoke": 0.4 if mode == 13 else 0.95, "hue": mode - 10}, size)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
	return p

static func _sized(shader: String, params: Dictionary, size: float) -> QuadMesh:
	var key := "%s%s%.1f" % [shader, params, size]
	if not _pmesh.has(key):
		var q := QuadMesh.new()
		q.size = Vector2.ONE * size
		q.material = _mat(shader, params)
		_pmesh[key] = q
	return _pmesh[key]

## Labareda contínua e pequena, presa a um navio: não se apaga ao encostar no convés.
func chama(size: float, amount: int, life: float = 0.7, verde: bool = false) -> Fagulhas:
	var p := _particles(1, Color.WHITE, amount, 1.6, life, size, 22.0, -7.0, false)
	p.draw_pass_1 = _sized("fogo_real", {"energy": 1.45, "smoke": 0.3, "calor": 0.7, "macio": 0.35}.merged({"hue": 1} if verde else {}), size * 1.9)
	return p

## Coluna de fumaça (nevoa = false) ou névoa rasteira (true) que se funde num corpo só. Usada no dano e no naufrágio.
func fumaca(color: Color, amount: int, spd: float, life: float, size: float, lift: float, once: bool = false, nevoa: bool = false, abre: float = 16.0) -> Fagulhas:
	var p := _pega(amount)
	p.lifetime = life
	p.one_shot = once
	p.explosiveness = 0.6 if once else 0.0
	p.randomness = 0.2 if once else 0.0
	var key := "fumaca%s%.2f%.2f%.1f%.1f%s%.0f" % [color.to_html(), spd, life, size, lift, nevoa, abre]
	if not _pms.has(key):
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3.RIGHT if nevoa else Vector3.UP
		pm.spread = 180.0 if nevoa else abre
		pm.flatness = 0.94 if nevoa else 0.0      # a névoa se espalha deitada, não salta
		pm.initial_velocity_min = spd * 0.5
		pm.initial_velocity_max = spd
		pm.damping_min = spd * 0.3
		pm.damping_max = spd * 0.5
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = size * (0.35 if nevoa else 0.14)
		pm.gravity = Vector3(0.0 if nevoa else 0.9, lift, 0)      # vento leve entorta a coluna
		pm.angle_min = -180.0
		pm.angle_max = 180.0
		pm.angular_velocity_min = -14.0
		pm.angular_velocity_max = 14.0
		pm.scale_min = 0.75
		pm.scale_max = 1.2
		pm.lifetime_randomness = 0.2
		pm.anim_offset_min = 0.0
		pm.anim_offset_max = 0.999
		pm.scale_curve = _curve([Vector2(0, 0.35), Vector2(0.3, 0.62), Vector2(1, 1.0)])
		pm.color = color
		_pms[key] = pm
	p.process_material = _pms[key]
	p.draw_pass_1 = _sized("fumaca", {"nevoa": 1.0 if nevoa else 0.0}, size)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
	return p

func _fire_once(p: Fagulhas, at: Vector3, dir: Vector3, life: float) -> void:
	p.transform = Transform3D(_axis(dir, 1.0, 1.0), at)
	add_child(p)
	p.restart()
	var tw := p.create_tween()
	tw.tween_interval(life + 0.4)
	tw.tween_callback(_devolve.bind(p))

func puffs(at: Vector3, mode: int, color: Color, amount: int, spd: float, life: float, size: float, dir: Vector3 = Vector3.UP, spread: float = 180.0, lift: float = -1.5) -> void:
	_fire_once(_particles(mode, color, amount, spd, life, size, spread, lift, true), at, dir, life)

## Desenhos subindo e se abrindo: 0 cruz, 1 brilho, 2 losango, 3 brasa.
func glyphs(at: Vector3, shape: int, color: Color, amount: int, spd: float, life: float, size: float, radius: float) -> void:
	var p := _pega(amount)
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.75
	var key := "g%d%s%.1f%.1f" % [shape, color.to_html(), spd, radius]
	if not _pms.has(key):
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = radius
		pm.direction = Vector3.UP
		pm.spread = 25.0 if spd < 20.0 else 85.0
		pm.initial_velocity_min = spd * 0.4
		pm.initial_velocity_max = spd
		pm.damping_min = spd * 0.4
		pm.damping_max = spd * 0.8
		pm.gravity = Vector3(0, 1.0, 0)
		pm.angle_min = -20.0
		pm.angle_max = 20.0
		pm.scale_min = 0.5
		pm.scale_max = 1.2
		pm.color = color
		_pms[key] = pm
	p.process_material = _pms[key]
	p.draw_pass_1 = _sized("glifo", {"shape": shape}, size)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
	_fire_once(p, at, Vector3.UP, life)

## Faíscas: riscos finos na direção do voo, do amarelo ao vermelho, caindo.
func sparks(at: Vector3, color: Color, amount: int, spd: float, dir: Vector3 = Vector3.UP, spread: float = 180.0) -> void:
	var p := _pega(amount)
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.55
	var key := "s%s%.0f%.0f" % [color.to_html(), spd, spread]
	if not _pms.has(key):
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3.UP
		pm.spread = spread
		pm.initial_velocity_min = spd * 0.35
		pm.initial_velocity_max = spd
		pm.damping_min = spd * 0.8
		pm.damping_max = spd * 1.4
		pm.gravity = Vector3(0, -26, 0)
		pm.particle_flag_align_y = true
		pm.scale_min = 0.5
		pm.scale_max = 1.5
		pm.lifetime_randomness = 0.5
		pm.color = color
		pm.scale_curve = _curve([Vector2(0, 1), Vector2(0.5, 0.75), Vector2(1, 0)])
		var g := Gradient.new()
		g.set_color(0, Color(1.6, 1.5, 1.3))
		g.set_color(1, Color(0.9, 0.25, 0.1))
		var gt := GradientTexture1D.new()
		gt.use_hdr = true
		gt.gradient = g
		pm.color_ramp = gt
		_pms[key] = pm
	p.process_material = _pms[key]
	if not _pmesh.has("spark"):
		var m := CylinderMesh.new()      # agulha: ponta grossa na frente, fina atrás
		m.top_radius = 0.14
		m.bottom_radius = 0.0
		m.height = 2.1
		m.radial_segments = 4
		m.rings = 1
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		m.material = mat
		_pmesh["spark"] = m
	p.draw_pass_1 = _pmesh["spark"]
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fire_once(p, at, dir, 0.55)

## Lascas compridas (madeira) ou cacos (pedra) girando e caindo.
func debris(at: Vector3, color: Color, amount: int, k: float = 1.0) -> void:
	var p := _pega(amount)
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 1.4
	var key := "d%s%.1f" % [color.to_html(), k]
	if not _pms.has(key):
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3.UP
		pm.spread = 80.0
		pm.initial_velocity_min = 7.0 * k
		pm.initial_velocity_max = 19.0 * k
		pm.gravity = Vector3(0, -30, 0)
		pm.anim_offset_max = 0.999
		pm.scale_min = 0.45 * sqrt(k)
		pm.scale_max = 1.35 * sqrt(k)
		pm.scale_curve = _curve([Vector2(0, 1), Vector2(0.75, 1), Vector2(1, 0)])
		var g := Gradient.new()
		g.set_color(0, color.darkened(0.35))
		g.set_color(1, color.lightened(0.2))
		var gt := GradientTexture1D.new()
		gt.gradient = g
		pm.color_initial_ramp = gt
		_pms[key] = pm
	p.process_material = _pms[key]
	var wood := color.r > color.b * 1.6
	var mk := "lasca" if wood else "caco"
	if not _pmesh.has(mk):
		var m := PrismMesh.new()
		m.size = Vector3(0.3, 1.25, 0.12) if wood else Vector3(0.6, 0.42, 0.45)
		m.left_to_right = 0.25
		m.material = _mat("lasca")
		_pmesh[mk] = m
	p.draw_pass_1 = _pmesh[mk]
	_fire_once(p, at, Vector3(randf_range(-0.4, 0.4), 1, randf_range(-0.4, 0.4)), 1.4)

func _flash(at: Vector3, color: Color, energy: float, dur: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = 10.0
	l.position = at
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur)
	tw.tween_callback(l.queue_free)

static var _soft: Texture2D
static func soft_tex() -> Texture2D:
	if _soft == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.55))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 64
		gt.height = 64
		_soft = gt
	return _soft

## Número de dano subindo e sumindo.
var _numeros: NumerosDano
func damage_number(at: Vector3, amount: float, color: Color, scale_f: float = 1.0) -> void:
	if quiet:
		return
	if amount < 1.0:
		return
	if _numeros == null:
		var camada := CanvasLayer.new()
		camada.layer = -1      # atrás do HUD
		add_child(camada)
		_numeros = NumerosDano.new()
		camada.add_child(_numeros)
	_numeros.soma(at + Vector3(randf_range(-1.5, 1.5), 2.0, randf_range(-1.5, 1.5)), str(roundi(amount)), color, scale_f)
