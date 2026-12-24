class_name SfMundo
extends Node3D
## Cenário do Skyfall, montado a partir de SfPartida: ilhas por região, nuvens, correntes, baús, tempestade.

var p: SfPartida
var _muro: MeshInstance3D
var _tampas: Array[MeshInstance3D] = []
var _baus := {}
var _facho := {}
var _t := 0.0
var _forca := 0.12
var _rolos: MultiMeshInstance3D      ## nuvens que rolam na frente da muralha, só perto da câmera
const ROLOS := 72
const ANEL := 80      ## rolos no pé da muralha, em toda a volta: escondem a emenda com o piso

func montar(partida: SfPartida) -> void:
	p = partida
	WorldBuilder.build_environment(self)
	var e := WorldBuilder.env
	# fim de tarde: sol baixo e quente, sombra azul; o ar clareia para o lado do sol
	var sol := WorldBuilder.sun
	sol.rotation_degrees = Vector3(-24.0, -52.0, 0.0)
	sol.light_color = Color(1.0, 0.8, 0.56)
	sol.light_energy = 2.7
	var ceu := ShaderMaterial.new()
	ceu.shader = preload("res://shaders/sf_ceu.gdshader")
	ceu.set_shader_parameter("noise_tex", load("res://assets/textures/fx/ruido.png"))
	e.sky.sky_material = ceu
	e.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	e.ambient_light_energy = 0.75
	e.ambient_light_color = Color(0.45, 0.55, 0.9)
	e.ambient_light_sky_contribution = 0.55
	e.fog_density = 0.00034
	e.fog_height_density = 0.0
	e.fog_aerial_perspective = 0.7
	e.fog_light_color = Color(0.72, 0.7, 0.86)
	e.fog_sun_scatter = 0.25
	e.adjustment_contrast = 1.16
	e.adjustment_saturation = 1.16
	sol.directional_shadow_max_distance = 240.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_nuvens()
	for i in p.ilhas:
		_ilha(i)
	_correntes()
	_muralha()
	_fazer_rolos()
	for b in p.baus:
		bau(b)
	p.bau_novo.connect(bau)
	p.bau_aberto.connect(func(b: SfBau, _n: SfNavio, _s: int, _i: Array) -> void:
		if _baus.has(b.id):
			(_baus[b.id] as Node3D).queue_free()
			_baus.erase(b.id))

func _nuvens() -> void:
	var R := p.raio_mapa
	# mar de nuvens em ladrilhos (o que está fora da tela não custa) e uma beirada grossa até o horizonte
	var m0 := ShaderMaterial.new()
	m0.shader = preload("res://shaders/sf_mar.gdshader")
	m0.set_shader_parameter("noise_tex", load("res://assets/textures/fx/ruido.png"))
	m0.set_shader_parameter("mar", load("res://assets/textures/nuvem/mar.png"))
	m0.set_shader_parameter("sol", WorldBuilder.sun.global_basis.z.normalized())
	var lado := R * 3.2
	var n := roundi(lado / 530.0)
	var pecas: Array = []
	for x in n:
		for z in n:
			pecas.append([Vector3((x + 0.5) * lado / n - lado / 2, 0, (z + 0.5) * lado / n - lado / 2), Vector2.ONE * lado / n, 40])
	for g in 4:      # moldura: quatro faixas
		var larg := R * 2.6
		var c := Vector3(1, 0, 0).rotated(Vector3.UP, g * PI / 2) * (lado / 2 + larg / 2)
		pecas.append([c, Vector2(larg, lado + larg * 2.0) if g % 2 == 0 else Vector2(lado + larg * 2.0, larg), 70])
	for q: Array in pecas:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = q[1]
		pm.subdivide_width = q[2]
		pm.subdivide_depth = q[2]
		mi.mesh = pm
		mi.material_override = m0
		mi.position = q[0] + Vector3(0, 10, 0)
		mi.custom_aabb = AABB(Vector3(-q[1].x / 2, -160, -q[1].y / 2), Vector3(q[1].x, 170, q[1].y))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_to_group("mar_sf")
		add_child(mi)
	# torres de cúmulo em volta do mapa e bancos soltos nas duas primeiras camadas
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var pos: Array[Transform3D] = []
	for g in 15:
		var a := TAU * (g + rng.randf() * 0.6) / 15.0
		var q := R * rng.randf_range(1.5, 2.3)
		var alto := rng.randf_range(120.0, 330.0)
		for k in 16:
			var u := k / 15.0
			var s := lerpf(170.0, 95.0, u) * rng.randf_range(0.8, 1.25)
			pos.append(Transform3D(Basis.from_scale(Vector3(s, s * 0.8, s)), Vector3(cos(a) * q, -40.0 + alto * u, sin(a) * q) + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 0.2), rng.randf_range(-1, 1)) * s * 0.75))
	for g in 34:
		var a := rng.randf() * TAU
		var q := sqrt(rng.randf()) * R * 1.15
		var c := Vector3(cos(a) * q, rng.randf_range(0.12, 0.62) * p.alt_max, sin(a) * q)
		if p.ilhas.any(func(i: Dictionary) -> bool: return Vector2(i["pos"].x - c.x, i["pos"].z - c.z).length() < float(i["raio"]) + 75.0):
			continue
		for k in 4:
			var s := rng.randf_range(14, 30)
			pos.append(Transform3D(Basis.from_scale(Vector3(s * 1.3, s * 0.7, s)), c + Vector3(rng.randf_range(-34, 34), rng.randf_range(-6, 7), rng.randf_range(-34, 34))))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	mm.mesh = qm
	mm.instance_count = pos.size()
	for i in pos.size():
		mm.set_instance_transform(i, pos[i])
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/storm_puff.gdshader")
	m.set_shader_parameter("noise_tex", WorldBuilder.noise_texture())
	m.set_shader_parameter("cloud", load("res://assets/textures/nuvem/nuvem.png"))
	m.set_shader_parameter("calma", 0.7)
	m.set_shader_parameter("top_color", Color(1.0, 0.9, 0.78))
	m.set_shader_parameter("mid_color", Color(0.9, 0.76, 0.8))
	m.set_shader_parameter("bottom_color", Color(0.5, 0.53, 0.78))
	var mi2 := MultiMeshInstance3D.new()
	mi2.multimesh = mm
	mi2.material_override = m
	mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi2.name = "cumulos"
	add_child(mi2)

## Ilha esculpida no Blender: rocha, gramado e construções aparecem de longe; folhas, capim e árvores somem.
func _ilha(i: Dictionary) -> void:
	var isl := Node3D.new()
	isl.name = String(i["modelo"])
	add_child(isl)
	isl.transform = Transform3D(i["base"], i["pos"])
	for q: Array in [["rocha", 0.0, -40.0], ["gramado", 0.0, 0.0], ["cidade", 0.0, 40.0], ["verde", 420.0, 20.0], ["tufos", 190.0, 10.0]]:
		var g := AssetKit.instance(i["modelo"], q[0], isl)
		g.name = q[0]
		g.sorting_offset = q[2]      # quem cobre é pintado antes: menos pixel repetido
		g.visibility_range_end = q[1]
		var tons: Dictionary = i["tons"]
		if q[0] == "rocha" or q[0] == "gramado":
			var c: Array = tons.get("rocha" if q[0] == "rocha" else "relva", [1, 1, 1])
			g.set_instance_shader_parameter("tom", Vector3(c[0], c[1], c[2]))
			g.set_instance_shader_parameter("neve", float(tons.get("neve", 0.0)))
		if q[0] == "gramado":
			var c: Array = tons.get("chao", [1, 1, 1, 0])
			g.set_instance_shader_parameter("chao", Vector4(c[0], c[1], c[2], c[3]))
		if q[0] in ["gramado", "tufos", "verde"]:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for t in 3:
		var l: Array = (i["arvores"] as Array).filter(func(a: Array) -> bool: return int(a[4]) == t)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = AssetKit.mesh("cenario", ["arvore_a", "arvore_b", "pinheiro"][t])
		mm.instance_count = l.size()
		for k in l.size():
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 2.4).scaled(Vector3.ONE * float(l[k][3])), Vector3(l[k][0], l[k][1], l[k][2])))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.name = "arvores%d" % t
		mi.visibility_range_end = 520.0
		isl.add_child(mi)

## Riscos de vento nos corredores.
func _correntes() -> void:
	var c: Dictionary = p.d["corrente"]
	var R := p.raio_mapa
	var h0 := float(c["alt"][0]) * p.alt_max
	var h1 := float(c["alt"][1]) * p.alt_max
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var fora := Vector3(sx, 0, sz).normalized()
			var dir := p.corrente(fora * R * 0.55 + Vector3(0, (h0 + h1) * 0.5, 0))
			var g := GPUParticles3D.new()
			g.amount = int(R * 0.2)
			g.lifetime = 3.0
			g.preprocess = 3.0
			g.basis = Basis(fora, Vector3.UP, fora.cross(Vector3.UP))
			g.position = fora * R * 0.58 + Vector3(0, (h0 + h1) * 0.5, 0)
			var ex := Vector3(R * 0.42, (h1 - h0) * 0.5, float(c["largura"]) * 0.8)
			g.visibility_aabb = AABB(-ex - Vector3.ONE * 90, ex * 2.0 + Vector3.ONE * 180)
			var pm := ParticleProcessMaterial.new()
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm.emission_box_extents = ex
			pm.direction = Vector3(signf(dir.dot(fora)), 0, 0)
			pm.spread = 1.5
			pm.initial_velocity_min = 50.0
			pm.initial_velocity_max = 75.0
			pm.gravity = Vector3.ZERO
			pm.particle_flag_align_y = true
			var cv := Curve.new()
			for q: Vector2 in [Vector2(0, 0), Vector2(0.25, 1), Vector2(0.75, 1), Vector2(1, 0)]:
				cv.add_point(q)
			var ct := CurveTexture.new()
			ct.curve = cv
			pm.alpha_curve = ct
			g.process_material = pm
			var bm := BoxMesh.new()
			bm.size = Vector3(0.14, 17.0, 0.14)
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.vertex_color_use_as_albedo = true
			m.albedo_color = Color(0.9, 1.0, 1.0, 0.4)
			bm.material = m
			g.draw_pass_1 = bm
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.add_to_group("vento_sf")
			add_child(g)

func _mat_tempestade(tampa: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sf_tempestade.gdshader")
	m.set_shader_parameter("noise_tex", WorldBuilder.noise_texture())
	m.set_shader_parameter("tampa", tampa)
	m.render_priority = 2
	return m

func _muralha() -> void:
	_muro = MeshInstance3D.new()
	_muro.name = "muro"
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 1.0
	c.height = 1.0
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 96
	_muro.mesh = c
	_muro.material_override = _mat_tempestade(0.0)
	add_child(_muro)
	for k in 2:
		var t := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(2, 2)
		t.mesh = pm
		t.material_override = _mat_tempestade(1.0)
		t.name = "tampa%d" % k
		add_child(t)
		_tampas.append(t)
	for g: MeshInstance3D in [_muro] + _tampas:
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.extra_cull_margin = 16000.0

func bau(b: SfBau) -> void:
	var n := Node3D.new()
	n.position = b.pos
	add_child(n)
	_baus[b.id] = n
	n.set_meta("bau", b)
	var arca := AssetKit.instance("baus", "bau_%d" % clampi(b.grau, 1, 3), n, Vector3.ZERO, -1, AssetKit.NAVIO)
	arca.scale = Vector3.ONE * [0.85, 0.85, 1.0, 1.2][b.grau]
	arca.visibility_range_end = 900.0
	if b.tipo == "ilha":      # boca virada para fora da ilha, de onde o jogador chega
		var c := b.pos
		for i in p.ilhas:
			if Vector2(i["pos"].x - b.pos.x, i["pos"].z - b.pos.z).length() < float(i["raio"]) * 1.1:
				c = i["pos"]
		arca.rotation.y = atan2(b.pos.x - c.x, b.pos.z - c.z)
	else:
		arca.rotation.y = b.id * 0.7
	if b.tipo == "carga":
		var bl := AssetKit.instance("zepelim", "balao", n, Vector3(0, 15, 0), 2)
		bl.scale = Vector3.ONE * 3.6
	var f := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.center_offset = Vector3(0, 0.5, 0)
	f.mesh = q
	f.scale = Vector3(7.0, 60.0, 1) if b.grau < 3 else Vector3(13.0, 160.0, 1)
	if not _facho.has(b.grau):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/sf_facho.gdshader")
		m.set_shader_parameter("cor", [Color.WHITE, Color(0.5, 0.95, 0.75), Color(0.4, 0.7, 1.0), Color(1.0, 0.68, 0.2)][b.grau])
		m.render_priority = 3
		_facho[b.grau] = m
	f.material_override = _facho[b.grau]
	f.extra_cull_margin = 60.0
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(f)

## Rolos presos à muralha por ângulo: ao longe ela é uma parede lisa, de perto é uma avalanche de nuvem que avança.
func _fazer_rolos() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	mm.mesh = qm
	mm.instance_count = ROLOS + ANEL
	var m := ShaderMaterial.new()
	m.shader = Shader.new()      # sem a névoa do ar: longe, ela pintava a tempestade de azul-claro
	m.shader.code = (load("res://shaders/storm_puff.gdshader") as Shader).code.replace("shadows_disabled;", "shadows_disabled, fog_disabled;")
	m.set_shader_parameter("noise_tex", WorldBuilder.noise_texture())
	m.set_shader_parameter("cloud", load("res://assets/textures/nuvem/nuvem.png"))
	m.set_shader_parameter("top_color", Color(0.42, 0.35, 0.64))
	m.set_shader_parameter("mid_color", Color(0.22, 0.16, 0.4))
	m.set_shader_parameter("bottom_color", Color(0.06, 0.04, 0.15))
	m.set_shader_parameter("volume", 0.8)
	m.set_shader_parameter("calma", 0.4)
	m.set_shader_parameter("flash_radius", 170.0)
	m.render_priority = 3
	_rolos = MultiMeshInstance3D.new()
	_rolos.name = "rolos"
	_rolos.multimesh = mm
	_rolos.material_override = m
	_rolos.extra_cull_margin = 16000.0
	_rolos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rolos)

func _mover_rolos(r: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var d := Vector2(cam.position.x, cam.position.z) - p.olho
	_rolos.visible = _forca > 0.3 and r > 25.0
	if not _rolos.visible:
		return
	for i in ANEL:
		var u := float(hash(i) % 1000) / 1000.0
		var a := (i + u * 0.7) * TAU / ANEL + _t * 0.006
		var s := clampf(r * 0.085, 7.0, 130.0) * (0.8 + u * 0.5)
		_rolos.multimesh.set_instance_transform(ROLOS + i, Transform3D(Basis.from_scale(Vector3(s * 1.3, s * 0.75, s)), Vector3(p.olho.x + cos(a) * (r - s * 0.25), maxf(p.chao, 0.0) + s * 0.18 * sin(u * 40.0), p.olho.y + sin(a) * (r - s * 0.25))))
	if absf(r - d.length()) > 700.0 or r < 60.0:
		for i in ROLOS:
			_rolos.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		return
	var passo := 62.0 / r
	var meio := roundi(d.angle() / passo)
	for i in ROLOS:
		var col := i / 4
		var k := meio + col - ROLOS / 8
		var h := hash(k * 4 + i % 4)
		var u := float(h % 1000) / 1000.0
		var w := float(h / 1000 % 1000) / 1000.0
		var a := (k + u * 0.8) * passo
		var s := lerpf(38.0, 72.0, w) * clampf(r / 260.0, 0.35, 1.0)
		var q := r + 14.0 + s * 0.25 + sin(_t * 0.5 + u * TAU) * 7.0
		var y := cam.position.y + (i % 4 - 1.6) * 58.0 + (u - 0.5) * 40.0
		_rolos.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s * 1.25, s, s)), Vector3(p.olho.x + cos(a) * q, y, p.olho.y + sin(a) * q)))
	# relâmpago dentro da nuvem
	var m := _rolos.material_override as ShaderMaterial
	var ciclo := int(_t / 1.7)
	var h2 := float(hash(ciclo) % 1000) / 1000.0
	var a2 := d.angle() + (h2 - 0.5) * 420.0 / r
	m.set_shader_parameter("flash_pos", Vector3(p.olho.x + cos(a2) * r, cam.position.y + (h2 - 0.4) * 90.0, p.olho.y + sin(a2) * r))
	m.set_shader_parameter("flash", maxf(0.0, 1.0 - fmod(_t, 1.7) * 3.5) * (2.6 if p.fechando else 1.2))

func desenhar(dt: float) -> void:
	_t += dt
	var alto := p.alt_max * 1.7
	var r := maxf(p.olho_raio, 0.5)
	_forca = move_toward(_forca, 1.0 if p.fase > 0 or p.fechando else 0.12, dt * 0.25)      # só ganha corpo quando começa a fechar
	_muro.position = Vector3(p.olho.x, alto * 0.5 - 80.0, p.olho.y)
	_muro.scale = Vector3(r, alto, r)
	for k in 2:
		var y := p.chao if k == 0 else p.teto
		_tampas[k].visible = p.chao > 1.0
		_tampas[k].position = Vector3(p.olho.x, y, p.olho.y)
		_tampas[k].scale = Vector3(r, 1, r)
	for g: MeshInstance3D in [_muro] + _tampas:
		var m := g.material_override as ShaderMaterial
		m.set_shader_parameter("raio", r)
		m.set_shader_parameter("centro", p.olho)
		m.set_shader_parameter("forca", _forca)
		m.set_shader_parameter("fechando", 1.0 if p.fechando else 0.0)
		m.set_shader_parameter("alto", p.alt_max * lerpf(1.15, 1.6, clampf(1.0 - p.olho_raio / p.raio_mapa, 0.0, 1.0)))
	_mover_rolos(r)
	for id: int in _baus:
		var n: Node3D = _baus[id]
		var b: SfBau = n.get_meta("bau")
		if b.tipo != "ilha":
			n.position = b.pos + Vector3(0, sin(_t * 1.4 + id) * 0.6, 0)
