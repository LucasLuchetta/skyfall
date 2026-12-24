class_name ShipView
extends Node3D
## Apresentação de um navio: lê um ShipState e desenha. Malhas simples, prontas para trocar por arte final.

const SAIL_SHADER := preload("res://shaders/sail.gdshader")

const ESCALA := {"corveta": 0.85, "galeao": 1.2, "junco": 1.0, "fantasma": 1.0}

var state: ShipState
var _sails: Array[ShaderMaterial] = []
var _bob: float = 0.0
var _shadow: MeshInstance3D
const CLOUD_TOP := 8.0       ## sombra logo acima da estrada

var _shield_bubble: MeshInstance3D
var _meshes: Array[GeometryInstance3D] = []
var is_local := false     ## o navio do jogador fica translúcido quando invisível; o inimigo some

var _model_mats: Array[ShaderMaterial] = []

func setup(p_state: ShipState) -> void:
	add_to_group("vista_navio")
	state = p_state
	_use_kit()
	scale = Vector3.ONE * float(ESCALA[state.hero])
	if Naufragio.PECAS.has(state.hero) and _casco:
		dano = DanoNavio.new(self)
	for c in find_children("*", "GeometryInstance3D", true, false):
		_meshes.append(c)
	_build_shadow()
	_build_trails()
	_shield_bubble = MeshInstance3D.new()
	var sb := SphereMesh.new()
	sb.radius = 8.0
	sb.height = 9.0
	_shield_bubble.mesh = sb
	sb.radial_segments = 48
	sb.rings = 24
	_shield_bubble.material_override = CombatFx._mat("escudo")
	_shield_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield_bubble.position.y = 2.0
	_shield_bubble.visible = false
	add_child(_shield_bubble)
	sync(0.0)

func _mat(c: Color, rough: float = 0.6, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func _mesh(mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

var _sparks: GPUParticles3D
var _wake: GPUParticles3D

## Rastro mágico: faíscas azuis caindo dos cristais e esteira de vento branca atrás da popa.
func _build_trails() -> void:
	for kind in ["sparks", "wake"]:
		var p := GPUParticles3D.new()
		var pm := ParticleProcessMaterial.new()
		pm.gravity = Vector3(0, -1.5, 0) if kind == "sparks" else Vector3.ZERO
		var mesh := SphereMesh.new()
		mesh.radial_segments = 6
		mesh.rings = 3
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		var curve := Curve.new()
		curve.add_point(Vector2(0, 1))
		curve.add_point(Vector2(1, 0))
		var ct := CurveTexture.new()
		ct.curve = curve
		pm.scale_curve = ct
		if kind == "sparks":
			p.amount = 30
			p.lifetime = 1.4
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm.emission_box_extents = Vector3(3.0, 0.3, 0.8)
			pm.direction = Vector3.DOWN
			pm.initial_velocity_min = 0.5
			pm.initial_velocity_max = 1.5
			pm.color = Color(0.5, 0.9, 1.0, 0.9)
			mesh.radius = 0.12
			mesh.height = 0.24
			mat.emission_enabled = true
			mat.emission = Color(0.4, 0.85, 1.0)
			mat.emission_energy_multiplier = 4.0
			p.position = Vector3(0.0, -3.0, 0.0)
			_sparks = p
		else:
			p.amount = 40
			p.lifetime = 1.6
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm.emission_box_extents = Vector3(0.3, 0.6, 1.2)
			pm.initial_velocity_min = 0.0
			pm.initial_velocity_max = 0.3
			pm.scale_min = 1.2
			pm.scale_max = 2.2
			pm.color = Color(1.0, 1.0, 1.0, 0.28)
			p.position = Vector3(-6.5, 0.2, 0.0)
			_wake = p
		p.process_material = pm
		if kind == "wake":
			pm.color = Color(0.95, 0.96, 1.0, 0.6)
			pm.angle_min = -40.0
			pm.angle_max = 40.0
			pm.anim_offset_max = 0.999
			pm.scale_min = 0.5
			pm.scale_max = 1.0
			p.amount = 22
			p.draw_pass_1 = CombatFx._sized("puff", {"mode": 0}, 2.6)
		else:
			mesh.material = mat
			p.draw_pass_1 = mesh
		p.local_coords = false
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)

## Sombra no mar de nuvens: menor e mais fraca quanto mais alto. Anel = alcance dos canhões.
func _build_shadow() -> void:
	_shadow = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(21.0, 11.0)
	_shadow.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
			img.set_pixel(x, y, Color(0.05, 0.07, 0.24, smoothstep(0.0, 0.75, 1.0 - d) * 0.72))
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.no_depth_test = false
	_shadow.material_override = m
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.top_level = true
	add_child(_shadow)

## Navio do kit (tools/blender/navios.py): casco, nadadeiras batendo, velas que inflam/rasgam e flâmulas ao vento.
static var _kit: Dictionary = {}
var _fins: Array[Node3D] = []
var _flags: Array[Node3D] = []
var _flash: StandardMaterial3D
var _wheel := false
var _spin: Array[Node3D] = []

func _wake_like(c: Color, amount: int, life: float, size: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.gravity = Vector3(0, 0.6, 0)
	pm.initial_velocity_min = 2.2
	pm.initial_velocity_max = 3.4
	pm.angle_min = -60.0
	pm.angle_max = 60.0
	pm.anim_offset_max = 0.999
	pm.scale_min = 0.6
	pm.scale_max = 1.0
	pm.color = c
	p.process_material = pm
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.draw_pass_1 = CombatFx._sized("puff", {"mode": 0}, size)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func _use_kit() -> void:
	if _kit.is_empty():
		_kit = JSON.parse_string(FileAccess.get_file_as_string("res://data/navios.json"))
		_kit.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/navios_novos.json")))
	var d: Dictionary = _kit[state.hero]
	var file: String = d.get("file", "navios")
	_casco = AssetKit.instance(file, state.hero + "_casco", self, Vector3.ZERO, state.team, AssetKit.NAVIO)
	for side in [1.0, -1.0]:
		var fin := AssetKit.instance(file, state.hero + "_nadadeira", self, Vector3(d["fin"][0], d["fin"][1], d["fin"][2] * side), state.team, AssetKit.NAVIO)
		fin.scale.z = side
		fin.set_meta("side", side)
		_fins.append(fin)
	for i in (d["sails"] as Array).size():
		var sd: Dictionary = d["sails"][i]
		var sm := ShaderMaterial.new()
		sm.shader = SAIL_SHADER
		sm.set_shader_parameter("emblem", AssetKit.TEAM[state.team])
		sm.set_shader_parameter("emblem_on", 1.0 if sd["emblem"] else 0.0)
		sm.set_shader_parameter("gain", float(sd["gain"]))
		if d.has("cloth"):
			sm.set_shader_parameter("cloth", Color(d["cloth"][0], d["cloth"][1], d["cloth"][2]))
		var arms := "res://assets/textures/fx/brasao_%s.png" % state.hero
		if ResourceLoader.exists(arms):
			sm.set_shader_parameter("arms", load(arms))
			sm.set_shader_parameter("arms_on", 1.0)
			sm.set_shader_parameter("dyed", 1.0 if state.hero == "corveta" else 0.0)
		sm.set_shader_parameter("noise_tex", load("res://assets/textures/fx/ruido.png"))
		sm.set_shader_parameter("motif", int(sd.get("motif", 0)))
		sm.set_shader_parameter("rows", Vector2(float(sd.get("row", 0)), float(sd.get("rows", 1))))
		sm.set_shader_parameter("rag", float(d.get("rag", 0.0)))
		sm.set_shader_parameter("phase", float(i) * 1.3)
		_sails.append(sm)
		_panos.append(_mesh(_sail_mesh(sd["p"]), sm, Vector3.ZERO))
	_wheel = d.has("wheel")
	if d.has("spin"):      # peça que flutua girando (cristal da Aurora)
		var sp := AssetKit.instance(file, state.hero + "_giro", self, Vector3(d["spin"][0], d["spin"][1], d["spin"][2]), state.team, AssetKit.NAVIO)
		sp.set_meta("y", sp.position.y)
		_spin.append(sp)
	for sm: Array in d.get("smoke", []):      # chaminés
		var p := _wake_like(Color(0.34, 0.31, 0.36, 0.75), 16, 1.7, 2.4)
		p.position = Vector3(sm[0], sm[1], sm[2])
		p.set_meta("y", p.position.y)
		_chamines.append(p)
	if d.has("mist"):      # névoa verde escorrendo do casco
		for x: float in d["mist"]:
			var mp := _wake_like(Color(0.2, 0.95, 0.5, 0.5), 12, 1.6, 2.2)
			mp.draw_pass_1 = CombatFx._sized("puff", {"mode": 2}, 2.2)
			var pm := mp.process_material as ParticleProcessMaterial
			pm.direction = Vector3.DOWN
			pm.spread = 50.0
			pm.initial_velocity_min = 0.4
			pm.initial_velocity_max = 1.2
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm.emission_box_extents = Vector3(1.6, 0.2, 0.6)
			mp.position = Vector3(x, -2.2, 0)
	for fl: Array in d["flags"]:
		var n := AssetKit.instance("torre", "bandeira", self, Vector3(fl[0], fl[1], 0.0), state.team)
		n.scale = Vector3.ONE * float(fl[2])
		_flags.append(n)
	_flash = StandardMaterial3D.new()
	_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flash.cull_mode = BaseMaterial3D.CULL_DISABLED
	var light := OmniLight3D.new()
	light.light_color = Color(0.4, 0.85, 1.0)
	light.light_energy = 1.2
	light.omni_range = 6.0
	light.position = Vector3(0.0, float(d["keel"]) - 0.4, 0.0)
	add_child(light)

## Vela entre quatro cantos (em cima 0-1, embaixo 2-3). Cantos iguais viram vela triangular.
func _sail_mesh(c: Array) -> ArrayMesh:
	var p: Array[Vector3] = []
	for q: Array in c:
		p.append(Vector3(q[0], q[1], q[2]))
	var n := (p[2] - p[3]).cross(p[0] - p[3]).normalized()
	if n.x + n.z * 0.5 < 0.0:
		n = -n
	var tan := (p[2] - p[3]).normalized()
	# UV2: medida real no plano da vela, a partir do meio do pano (brasão sem distorção)
	var up := (Vector3.UP - n * n.y).normalized()
	var side := up.cross(n)
	var mid := (p[0] + p[1] + p[2] + p[3]) * 0.25
	var half := minf(absf((p[0] + p[1] - p[2] - p[3]).dot(up)) * 0.5, absf((p[1] + p[2] - p[0] - p[3]).dot(side)) * 0.5) * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 12
	var ny := 9
	for j in ny + 1:
		for i in nx + 1:
			var u := float(i) / nx
			var v := float(j) / ny
			var at := p[0].lerp(p[1], u).lerp(p[3].lerp(p[2], u), v)
			st.set_uv(Vector2(u, v))
			st.set_uv2(Vector2((at - mid).dot(side), (at - mid).dot(up)) / maxf(half, 0.1))
			st.set_normal(n)
			st.set_tangent(Plane(tan, 1.0))
			st.add_vertex(at + Vector3(0, 0.25 * sin(u * PI) * v * v, 0))
	for j in ny:
		for i in nx:
			var a := j * (nx + 1) + i
			for k in [a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1]:
				st.add_index(k)
	return st.commit()

var dano: DanoNavio            ## buracos, fogo e mastro caído (só navios de Naufragio.PECAS)
var vel := Vector3.ZERO        ## velocidade desenhada: o naufrágio continua o movimento
var _casco: MeshInstance3D
var _panos: Array[MeshInstance3D] = []
var _chamines: Array[Node3D] = []

var _hit := 0.0
## Atualiza a posição e o visual a partir do estado. wind_along: alinhamento com a corrente (-1..1).
func sync(dt: float) -> void:
	visible = state.alive and (is_local or state.team == 0 or not state.invisible())
	if not visible:
		return
	var ghost := 0.65 if state.invisible() else (0.45 if state.guard_timer > 0.0 else 0.0)
	for g in _meshes:
		g.transparency = ghost
	# vento aparente no espaço do navio: vento da rosa menos o próprio movimento
	var wl := Vector2(-1.0, 0.0)
	if dano:
		dano.sync(dt)
	_hit = move_toward(_hit, 0.0, dt * 6.0)
	for m in _model_mats:
		m.set_shader_parameter("hit_flash", _hit * 0.6)
		m.set_shader_parameter("ghost", ghost)
		m.set_shader_parameter("wind_local", wl)
	if _flash:
		_flash.albedo_color = Color(1.0, 0.85, 0.7, _hit * 0.6)
		for g in _meshes:
			g.material_overlay = _flash if _hit > 0.0 else null
		var beat := sin(_bob * (2.2 + 1.6 * clampf(absf(state.speed) / state.base_speed, 0.0, 1.0)))
		for fin in _fins:
			if _wheel:
				fin.rotation.z -= dt * (0.6 + 4.0 * state.speed / state.base_speed)      # roda de pás
			else:
				fin.rotation.x = (beat * 0.28 + 0.05) * -float(fin.get_meta("side"))
		for sp in _spin:
			sp.rotation.y = _bob * 0.5
			sp.position.y = float(sp.get_meta("y")) + sin(_bob * 1.6) * 0.18
		for i in _flags.size():
			_flags[i].rotation.y = -wl.angle() + sin(_bob * 5.0 + i) * 0.16
			_flags[i].rotation.x = sin(_bob * 6.5 + i * 2.0) * 0.12
	_shield_bubble.visible = state.shield_timer > 0.0
	if _wake:
		_wake.emitting = absf(state.speed) > 2.0 and not state.invisible()
		_sparks.emitting = not state.invisible()
	if _shield_bubble.visible:
		_shield_bubble.scale = Vector3.ONE * (1.0 + 0.04 * sin(_bob * 8.0))
	var h := state.position.y
	var k := clampf((h - 9.0) / 21.0, 0.0, 1.0)
	_shadow.global_position = Vector3(state.position.x, CLOUD_TOP, state.position.z)
	_shadow.global_rotation = Vector3(0.0, state.heading, 0.0)
	_shadow.scale = Vector3.ONE * lerpf(1.15, 0.7, k)
	(_shadow.material_override as StandardMaterial3D).albedo_color.a = lerpf(1.0, 0.45, k)
	_bob += dt
	# interpolação entre os passos da simulação (60/s) para o desenho ficar liso em qualquer fps
	var f := Engine.get_physics_interpolation_fraction()
	vel = (state.position - state.prev_position) * float(Engine.physics_ticks_per_second)
	position = state.prev_position.lerp(state.position, f) + Vector3(0.0, sin(_bob * 1.3) * 0.35, 0.0)
	rotation.y = lerp_angle(state.prev_heading, state.heading, f)
	# inclina para o lado da curva e balança de leve
	# inclina para dentro da curva (proporcional à velocidade) e empina ao subir/descer de camada
	var bank := -(state.turn_rate_now / state.turn_rate) * 0.26 * clampf(absf(state.speed) / state.base_speed, 0.25, 1.0)
	if dano:      # muito ferido: aderna e baixa a proa
		bank += dano.nivel * dano.nivel * 0.16
	rotation.x = lerpf(rotation.x, bank, 1.0 - exp(-5.0 * dt))
	var climb := clampf((state.position.y - state.prev_position.y) * 4.0, -0.25, 0.25)
	if dano:
		climb -= dano.nivel * dano.nivel * 0.07
	rotation.z = lerpf(rotation.z, climb + sin(_bob * 0.9) * 0.03, 1.0 - exp(-5.0 * dt))
	var billow := 0.25 + 0.7 * clampf(absf(state.speed) / state.base_speed, 0.0, 1.0)
	var torn := 1.0 if state.torn_timer > 0.0 else 0.0
	for s in _sails:
		s.set_shader_parameter("billow", clampf(billow, 0.05, 1.3))
		s.set_shader_parameter("torn", torn)
