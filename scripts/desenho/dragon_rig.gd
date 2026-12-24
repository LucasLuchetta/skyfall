class_name DragonRig
extends Node3D
## Dragão da Tempestade com esqueleto. As malhas vêm inteiras do Blender; aqui cada pedaço ganha pesos nos ossos
## (peças pequenas, como dentes e espinhos, ficam presas a um osso só) e a pose é calculada a cada quadro.
## O ataque tem três tempos: puxa o ar (antes do dano), sopra (a partir do dano) e recolhe.

signal breathing(on: bool)
const BODY := [["quadril", Vector3(-0.9, 0.25, 0)], ["peito", Vector3(0.3, 0.38, 0)], ["pescoco1", Vector3(0.85, 0.62, 0)], ["pescoco2", Vector3(1.22, 1.12, 0)], ["pescoco3", Vector3(1.47, 1.54, 0)], ["cabeca", Vector3(1.95, 1.84, 0)], ["mandibula", Vector3(2.03, 1.70, 0)]]
const JAW_SHUT := 0.42        ## a malha vem com a boca aberta
const BLOW := 1.25            ## duração do sopro
const DRAW := 0.6             ## puxada de ar antes do sopro
const TAILN := 7
static var _meshes := {}
var mouth := Node3D.new()     ## ponta da boca, -Z para fora
var breath: DragonBreath = null
var _body: Skeleton3D
var _tail: Skeleton3D
var _wings: Array[Skeleton3D] = []
var _t := 0.0
var _blow := 0.0              ## segundos de sopro que faltam
var _draw := 0.0              ## 0..1 puxando o ar
var _fire := 0.0              ## 0..1 soprando
var _aim := Vector2.ZERO      ## x = lado, y = altura do alvo visto do pescoço
var target := Vector3.INF
var _roar := 0.0
var _next_roar := 4.0
var _seed := randf() * 10.0
var _parts: Array[MeshInstance3D] = []
var _heat := 0.0
var _fase := randf() * TAU    ## fase da batida de asa, somada a cada quadro: multiplicar o tempo pela velocidade dava um salto quando ela mudava
# voo livre (Skyfall). O dono informa; com voa = false vale a pose de guarda do covil.
var voa := false
var esforco := 0.5            ## 0 plana, 1 bate as asas com força
var presa := Vector3.INF      ## alvo do momento
var falta := 9.0              ## segundos até o próximo sopro
var rastro: Array = []        ## [rumo, arfagem] de agora para trás, um por osso da cauda, mais o de agora

# ---------------- malha -> malha com pesos ----------------
## Junta os vértices em pedaços soltos e pede os pesos: weigh(ponto, centro do pedaço, tamanho do pedaço) -> [osso, peso, osso, peso].
static func _skin(src: Mesh, weigh: Callable, hot: bool, mirror: bool = false) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var nor: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		if mirror:      # asa do outro lado: malha espelhada de verdade (escala negativa inverteria a luz)
			for i in v.size():
				v[i].z = -v[i].z
				nor[i].z = -nor[i].z
			for i in range(0, idx.size(), 3):
				var k := idx[i]
				idx[i] = idx[i + 1]
				idx[i + 1] = k
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = nor
			arr[Mesh.ARRAY_INDEX] = idx
		var up := PackedInt32Array()
		up.resize(v.size())
		var seen := {}
		for i in v.size():
			var k := Vector3i((v[i] * 2000.0).round())
			up[i] = seen.get_or_add(k, i)
		var root := func(i: int) -> int:
			while up[i] != i:
				up[i] = up[up[i]]
				i = up[i]
			return i
		for i in range(0, idx.size(), 3):
			var a: int = root.call(idx[i])
			for k in [1, 2]:
				var b: int = root.call(idx[i + k])
				if a != b:
					up[b] = a
		var boxes := {}
		for i in v.size():
			var r: int = root.call(i)
			boxes[r] = (boxes[r] as AABB).expand(v[i]) if boxes.has(r) else AABB(v[i], Vector3.ZERO)
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(v.size() * 4)
		weights.resize(v.size() * 4)
		for i in v.size():
			var box: AABB = boxes[root.call(i)]
			var w: Array = weigh.call(v[i], box.get_center(), box.size.length())
			bones[i * 4] = w[0]
			weights[i * 4] = w[1]
			bones[i * 4 + 1] = w[2]
			weights[i * 4 + 1] = w[3]
		# posição e normal de repouso para o relevo da pele, e a tangente que gira junto com o osso
		var c0 := PackedFloat32Array()
		var c1 := PackedFloat32Array()
		var tan := PackedFloat32Array()
		for i in v.size():
			c0.append_array([v[i].x, v[i].y, v[i].z])
			c1.append_array([nor[i].x, nor[i].y, nor[i].z])
			var t := nor[i].cross(Vector3(0.31, 0.17, 0.93)).normalized()
			tan.append_array([t.x, t.y, t.z, 1.0])
		arr[Mesh.ARRAY_CUSTOM0] = c0
		arr[Mesh.ARRAY_CUSTOM1] = c1
		arr[Mesh.ARRAY_TANGENT] = tan
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = weights
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		out.surface_set_material(s, _material(src.surface_get_material(s), hot))
	return out

static func _material(from: Material, hot: bool) -> Material:
	var kind := from.resource_name
	if not kind in ["escama", "couro", "boca"]:
		return from
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/dragao_pele.gdshader")
	m.set_shader_parameter("tex", load("res://assets/textures/fx/%s.png" % ("couro" if kind == "couro" else "escamas")))
	m.set_shader_parameter("heat", 1.0 if hot else 0.0)
	match kind:
		"couro":
			m.set_shader_parameter("leather", 1.0)
			m.set_shader_parameter("repeat", 0.55)
			m.set_shader_parameter("bump", 0.8)
			m.set_shader_parameter("rough", 0.55)
		"boca":
			m.set_shader_parameter("inner", 1.0)
			m.set_shader_parameter("bump", 0.25)
			m.set_shader_parameter("rough", 0.25)
	return m

## Peso ao longo de uma corrente de pontos.
static func _chain(p: Vector3, pts: Array) -> Array:
	var best := INF
	var out := [0, 1.0, 0, 0.0]
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var ab: Vector3 = pts[i + 1] - a
		var f := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_squared_to(a + ab * f)
		if d < best:
			best = d
			f = smoothstep(0.0, 1.0, f)
			out = [i, 1.0 - f, i + 1, f]
	return out

static func _weigh_body(p: Vector3, c: Vector3, size: float) -> Array:
	var q := p if size > 1.6 else c           # peça pequena não entorta: segue o próprio centro
	var w := _chain(q, BODY.slice(0, 6).map(func(b: Array) -> Vector3: return b[1]))
	if w[0] == 1:                             # pata da frente é do peito, não do pescoço
		w[3] *= smoothstep(-0.1, 0.45, q.y)
		w[1] = 1.0 - w[3]
	return w

static func _weigh_wing(p: Vector3, c: Vector3, size: float) -> Array:
	return _chain(Vector3(0, 0, absf((p if size > 0.9 else c).z)), [Vector3.ZERO, Vector3(0, 0, 1.5), Vector3(0, 0, 2.8), Vector3(0, 0, 4.1)])

static func _weigh_tail(p: Vector3, c: Vector3, size: float) -> Array:
	return _chain(Vector3((p if size > 1.2 else c).x, 0, 0), range(TAILN).map(func(i: int) -> Vector3: return Vector3(-0.68 * i, 0, 0)))

func _skeleton(parent: Node3D, key: String, src: Mesh, weigh: Callable, at: Array) -> Skeleton3D:
	if not _meshes.has(key):
		_meshes[key] = _skin(src, weigh, key == "corpo", key == "asa_e")
	var sk := Skeleton3D.new()
	parent.add_child(sk)
	for i in at.size():
		sk.add_bone("%s_%d" % [key, i])
		var up: int = 5 if key == "corpo" and i == 6 else i - 1
		if i > 0:
			sk.set_bone_parent(i, up)
		sk.set_bone_rest(i, Transform3D(Basis(), at[i] - (at[up] if i > 0 else Vector3.ZERO)))
	sk.reset_bone_poses()
	_hang(sk, _meshes[key])
	return sk

func _hang(sk: Skeleton3D, mesh: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.skin = sk.create_skin_from_rest_transforms()
	mi.extra_cull_margin = 6.0
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	_parts.append(mi)

func setup(d: Dictionary) -> void:
	_body = _skeleton(self, "corpo", d["body"], _weigh_body, BODY.map(func(b: Array) -> Vector3: return b[1]))
	for part: Array in [["head", 5], ["jaw", 6]]:
		if not _meshes.has(part[0]):
			_meshes[part[0]] = _skin(d[part[0]], func(_p: Vector3, _c: Vector3, _s: float) -> Array: return [part[1], 1.0, 0, 0.0], true)
		_hang(_body, _meshes[part[0]])
	for side: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(d["wing_at"].x, d["wing_at"].y, d["wing_at"].z * side)
		add_child(pivot)
		_wings.append(_skeleton(pivot, "asa_d" if side > 0.0 else "asa_e", d["wing"], _weigh_wing, [Vector3.ZERO, Vector3(0, 0, 1.5 * side), Vector3(0, 0, 2.8 * side), Vector3(0, 0, 4.1 * side)]))
	var root := Node3D.new()
	root.position = d["tail_at"]
	add_child(root)
	_tail = _skeleton(root, "cauda", d["tail"], _weigh_tail, range(TAILN).map(func(i: int) -> Vector3: return Vector3(-0.68 * i, 0, 0)))
	var hold := BoneAttachment3D.new()
	_body.add_child(hold)
	hold.bone_name = "corpo_5"
	mouth.position = Vector3(1.15, -0.42, 0)
	hold.add_child(mouth)

## O dano saiu: começa a soprar.
func blow(at: Vector3) -> void:
	target = at
	_blow = BLOW
	_draw = 1.0
	_roar = 0.0

static func _rot(yaw: float, pitch: float, roll: float = 0.0) -> Quaternion:
	return Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.BACK, pitch) * Quaternion(Vector3.RIGHT, roll)

func pose(dt: float) -> void:
	_t += dt
	var hunting := presa != Vector3.INF
	if hunting and _blow <= 0.0:
		target = presa
	var pull := hunting and _blow <= 0.0 and falta < DRAW
	_draw = move_toward(_draw, 1.0 if pull else 0.0, dt / (DRAW * 0.8 if pull else 0.22))
	_blow = maxf(0.0, _blow - dt)
	_fire = move_toward(_fire, 1.0 if _blow > 0.12 else 0.0, dt / (0.13 if _blow > 0.12 else 0.3))
	# de vez em quando, parado, solta um rugido
	_next_roar -= dt
	if _next_roar <= 0.0 and not hunting:
		_next_roar = randf_range(6.0, 11.0)
		_roar = 1.7
	_roar = maxf(0.0, _roar - dt)
	var roar := smoothstep(0.0, 0.35, _roar) * smoothstep(1.7, 1.3, _roar)
	# alvo visto do pescoço
	var want := Vector2.ZERO
	if (hunting or _blow > 0.0) and target != Vector3.INF:
		var l := to_local(target) - Vector3(1.2, 1.1, 0)
		want = Vector2(clampf(atan2(-l.z, maxf(l.x, 0.4)), -0.9, 0.9), clampf(atan2(l.y, Vector2(l.x, l.z).length()), -0.7, 0.4))
	else:
		want = Vector2(sin(_t * 0.55 + _seed) * 0.38 + sin(_t * 0.23) * 0.2, sin(_t * 0.4 + _seed) * 0.1)      # vigia o covil
	_aim = _aim.lerp(want, 1.0 - exp(-5.0 * dt))
	var d := _draw * _draw * (3.0 - 2.0 * _draw)
	var f := _fire
	var br := sin(_t * 1.7 + _seed)                        # respiração
	_fase += dt * (lerpf(2.3, 5.4, esforco) if voa else lerpf(2.6, 5.0, maxf(f, d * 0.5)))
	var beat := _fase
	var sweep := sin((BLOW - _blow) / BLOW * PI * 2.0) * 0.13 * f      # varre o fogo de um lado ao outro
	var shake := (sin(_t * 47.0) + sin(_t * 31.0)) * 0.012 * maxf(f, roar)
	# corpo sobe quando a asa desce; empina ao puxar o ar e se joga para a frente ao soprar
	position = Vector3(-0.35 * d * (1.0 - f) + 0.25 * f, 0.09 * cos(beat) + 0.15 * d, 0)
	rotation = Vector3(0, 0, 0.13 * d * (1.0 - f) - 0.07 * f + 0.05 * roar + 0.02 * br)
	_body.set_bone_pose_rotation(1, _rot(_aim.x * 0.08, 0.02 * br + 0.05 * d))
	_body.set_bone_pose_scale(1, Vector3.ONE)
	var coil := 0.34 * d * (1.0 - f) - 0.20 * f + 0.10 * roar          # pescoço em S: recua e depois estica
	_body.set_bone_pose_rotation(2, _rot(_aim.x * 0.2 + sweep, coil + 0.035 * sin(_t * 1.1 + _seed) + _aim.y * 0.15))
	_body.set_bone_pose_rotation(3, _rot(_aim.x * 0.26 + sweep, coil * 0.9 + 0.04 * sin(_t * 1.1 + _seed - 0.7) + _aim.y * 0.2))
	_body.set_bone_pose_rotation(4, _rot(_aim.x * 0.26 + sweep, -coil * 0.6 + 0.04 * sin(_t * 1.1 + _seed - 1.4) + _aim.y * 0.25 - 0.1 * f))
	_body.set_bone_pose_rotation(5, _rot(_aim.x * 0.2 + sweep * 0.6, -coil * 0.75 + _aim.y * 0.4 + 0.24 * roar + shake, 0.07 * sin(_t * 0.7) + shake))
	var open := maxf(maxf(f, roar), 0.35 * d) + 0.1 + 0.07 * br
	_body.set_bone_pose_rotation(6, Quaternion(Vector3.BACK, JAW_SHUT * (1.0 - clampf(open, 0.0, 1.0)) - 0.16 * f - 0.1 * roar + shake * 2.0))
	# asas: a ponta atrasa em relação ao ombro; armam para trás no sopro
	for n in 2:
		var w := _wings[n]
		var s := -1.0 if n == 0 else 1.0
		var amp := 0.36 + 0.08 * f
		var lift := 0.12 + 0.3 * d * (1.0 - f) + 0.16 * roar
		w.set_bone_pose_rotation(0, Quaternion(Vector3.RIGHT, -s * (sin(beat) * amp + lift)) * Quaternion(Vector3.UP, s * (0.12 * f - 0.1 * cos(beat))))
		w.set_bone_pose_rotation(1, Quaternion(Vector3.RIGHT, -s * (sin(beat - 0.75) * amp * 0.75 - 0.12)))
		w.set_bone_pose_rotation(2, Quaternion(Vector3.RIGHT, -s * (sin(beat - 1.35) * amp * 0.6 - 0.05)))
		w.set_bone_pose_rotation(3, Quaternion(Vector3.RIGHT, -s * (sin(beat - 1.9) * amp * 0.45)))
	for i in TAILN:
		var ph := _t * 1.8 + _seed - i * 0.62
		_tail.set_bone_pose_rotation(i, _rot(sin(ph) * (0.05 + 0.028 * i) - sweep * 0.5, sin(ph * 0.7 + 1.0) * 0.045 - 0.05 * d))
	if voa:
		_voo(d, f, roar, sweep)
	_heat = move_toward(_heat, maxf(d, f), dt * (4.0 if maxf(d, f) > _heat else 1.1))      # a brasa demora a apagar
	for mi in _parts:
		mi.set_instance_shader_parameter("charge", _heat)
	# a boca aponta para o alvo; o fogo sai dela
	if target != Vector3.INF and mouth.is_inside_tree():
		var from := mouth.global_position
		var ahead := (_body.global_transform * _body.get_bone_global_pose(5)).basis.x.normalized()
		var to := (target - from).normalized() if from.distance_to(target) > 1.0 else ahead
		var dir := ahead.lerp(to, 0.75).normalized()
		mouth.global_basis = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT)
	if breath:
		breath.drive(_fire if _blow > 0.12 else 0.0, d * (1.0 - f), mouth.global_transform, from_dist())

## Voo: a asa desce rápido e aberta, sobe devagar e dobrada, com a ponta atrasada; planando, fica estendida.
## O corpo sobe no golpe da asa e o pescoço compensa, para a cabeça ficar firme. A cauda repete o caminho já feito.
func _voo(d: float, f: float, roar: float, sweep: float) -> void:
	var e := esforco
	var q := _fase + 0.45 * cos(_fase)
	var asa := sin(q)
	var sobe := maxf(0.0, cos(q)) * e
	var amp := lerpf(0.05, 0.66, e)
	var arf := -0.05 * e * cos(q - 0.5)
	position = Vector3(0.12 * f - 0.2 * d * (1.0 - f), -0.2 * e * sin(q - 0.35), 0)
	rotation = Vector3(0, 0, arf + 0.12 * d * (1.0 - f) - 0.05 * f)
	for n in 2:
		var w := _wings[n]
		var s := -1.0 if n == 0 else 1.0
		var treme := sin(_t * 9.0 + n * 2.0) * 0.012 * (1.0 - e)
		w.set_bone_pose_rotation(0, Quaternion(Vector3.RIGHT, -s * (asa * amp + lerpf(0.16, 0.1, e) + 0.12 * roar)) * Quaternion(Vector3.UP, s * (0.16 * sobe - 0.1 * e * (1.0 - sobe))))
		w.set_bone_pose_rotation(1, Quaternion(Vector3.RIGHT, -s * (sin(q - 0.7) * amp * 0.55 - 0.5 * sobe - 0.06)) * Quaternion(Vector3.UP, s * 0.34 * sobe))
		w.set_bone_pose_rotation(2, Quaternion(Vector3.RIGHT, -s * (sin(q - 1.25) * amp * 0.6 - 0.34 * sobe + 0.05 * (1.0 - e) + treme)) * Quaternion(Vector3.UP, s * 0.22 * sobe))
		w.set_bone_pose_rotation(3, Quaternion(Vector3.RIGHT, -s * (sin(q - 1.8) * amp * 0.6 + 0.12 * (1.0 - e) + treme * 2.0)))
	for i in [2, 3, 4]:      # firma a cabeça
		_body.set_bone_pose_rotation(i, _body.get_bone_pose_rotation(i) * Quaternion(Vector3.BACK, -arf / 3.0))
	for i in TAILN:
		var ph := _t * 1.5 + _seed - i * 0.6
		var giro := sin(ph) * (0.02 + 0.014 * i) - sweep * 0.3
		var arfa := sin(ph * 0.8 + 1.0) * 0.03 + 0.06 * e * cos(q - 1.0 - i * 0.45)
		if rastro.size() > i + 1:
			giro += clampf(wrapf(rastro[i + 1][0] - rastro[i][0], -PI, PI), -0.3, 0.3)
			arfa += clampf(rastro[i + 1][1] - rastro[i][1], -0.25, 0.25)
		_tail.set_bone_pose_rotation(i, _rot(giro, arfa))

func from_dist() -> float:
	return mouth.global_position.distance_to(target) if target != Vector3.INF else 24.0
