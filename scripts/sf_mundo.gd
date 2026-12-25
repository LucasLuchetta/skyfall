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
	_mar = m0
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

## Tubo de raio 1 com UV: a forma toda é feita em sf_muralha.gdshader.
func _muralha() -> void:
	const VOLTA := 420
	const ALTO := 26
	var vs := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for y in ALTO + 1:
		for x in VOLTA + 1:
			var a := TAU * x / VOLTA
			vs.append(Vector3(cos(a), float(y) / ALTO, sin(a)))
			uvs.append(Vector2(float(x) / VOLTA, float(y) / ALTO))
			if x < VOLTA and y < ALTO:
				var k := y * (VOLTA + 1) + x
				idx.append_array([k, k + 1, k + VOLTA + 1, k + 1, k + VOLTA + 2, k + VOLTA + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var malha := ArrayMesh.new()
	var corte := VOLTA * 15 * 6      # até a linha 15 a nuvem tapa tudo; dali para cima mistura com o céu
	arr[Mesh.ARRAY_INDEX] = idx.slice(0, corte)
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	arr[Mesh.ARRAY_INDEX] = idx.slice(corte)
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_muro = MeshInstance3D.new()
	_muro.name = "muro"
	_muro.mesh = malha
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sf_muralha.gdshader")
	m.set_shader_parameter("noise_tex", WorldBuilder.noise_texture())
	m.set_shader_parameter("volume", load("res://assets/textures/nuvem/tempestade.png"))
	m.set_shader_parameter("sol", WorldBuilder.sun.global_basis.z)
	var copa := m.duplicate() as ShaderMaterial
	copa.shader = Shader.new()
	copa.shader.code = m.shader.code.replace("//COPA ", "")
	copa.render_priority = -10      # atrás de fumaça, chuva e tampas
	_muro.set_surface_override_material(0, m)
	_muro.set_surface_override_material(1, copa)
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
	_faisca = MeshInstance3D.new()
	_faisca.name = "faisca"
	_faisca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fm.disable_fog = true
	_faisca.material_override = fm
	add_child(_faisca)
	# chuva deitada pelo vento, só em volta da câmera e só dentro da tempestade
	_chuva = GPUParticles3D.new()
	_chuva.name = "chuva"
	_chuva.amount = 260
	_chuva.lifetime = 0.55
	_chuva.local_coords = false
	_chuva.emitting = false
	_chuva.visibility_aabb = AABB(Vector3(-80, -80, -80), Vector3(160, 160, 160))
	var pm2 := ParticleProcessMaterial.new()
	pm2.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm2.emission_box_extents = Vector3(34, 16, 34)
	pm2.direction = Vector3(0.75, -1.0, 0.3)
	pm2.spread = 3.0
	pm2.initial_velocity_min = 55.0
	pm2.initial_velocity_max = 75.0
	pm2.gravity = Vector3.ZERO
	pm2.particle_flag_align_y = true
	_chuva.process_material = pm2
	var qr := QuadMesh.new()
	qr.size = Vector2(0.05, 3.4)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color = Color(0.72, 0.78, 1.0, 0.34)
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	rm.disable_fog = true
	qr.material = rm
	_chuva.draw_pass_1 = qr
	_chuva.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_chuva)
	_bolha = MeshInstance3D.new()
	_bolha.name = "bolha"
	var es := SphereMesh.new()
	es.radius = 1.0
	es.height = 2.0
	es.radial_segments = 32
	es.rings = 16
	_bolha.mesh = es
	var bm := ShaderMaterial.new()
	bm.shader = preload("res://shaders/sf_dentro.gdshader")
	bm.set_shader_parameter("noise_tex", WorldBuilder.noise_texture())
	_bolha.material_override = bm
	_bolha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolha.visible = false
	add_child(_bolha)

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

## Relâmpago na face da muralha, do lado que a câmera vê: um traço quebrado com ramos, feito uma vez por raio.
var _faisca: MeshInstance3D
var _chuva: GPUParticles3D
var _bolha: MeshInstance3D
var _luz := 0.0
var _prox_raio := 2.0
signal relampago(onde: Vector3)
func _relampejar(cam: Camera3D) -> void:
	var v := -cam.global_basis.z
	var a := atan2(v.z, v.x) + randf_range(-0.6, 0.6)
	# onde a vista bate na muralha
	var c := Vector2(cam.position.x, cam.position.z) - _olho
	var u := Vector2.from_angle(a)
	var b := c.dot(u)
	var disc := b * b - c.length_squared() + _raio * _raio
	var q := c + u * (-b + sqrt(maxf(disc, 0.0)))
	_raio_em = Vector3(_olho.x + q.x, cam.position.y + randf_range(-40.0, 90.0), _olho.y + q.y)
	_luz = 1.0
	relampago.emit(_raio_em)
	var im := SurfaceTool.new()
	im.begin(Mesh.PRIMITIVE_TRIANGLES)
	var para_ca := (cam.position - _raio_em).normalized()
	var lado := Vector3.UP.cross(para_ca).normalized()
	var de := _raio_em + para_ca * 45.0 + Vector3(0, 150.0, 0)
	_traco(im, de, Vector3.DOWN, 300.0, clampf(cam.position.distance_to(de) * 0.006, 0.5, 4.0), lado, 2)
	_faisca.mesh = im.commit()

func _traco(im: SurfaceTool, p0: Vector3, dir: Vector3, comp: float, larg: float, lado: Vector3, ramos: int) -> void:
	var n := maxi(4, int(comp / 16.0))
	var a := p0
	for i in n:
		var d := (dir + lado * randf_range(-0.75, 0.75)).normalized()
		var b := a + d * comp / n
		var l0 := larg * (1.0 - float(i) / n * 0.75)
		var l1 := larg * (1.0 - float(i + 1) / n * 0.75)
		var x := d.cross(lado.cross(Vector3.UP)).normalized()
		for v: Vector3 in [a - x * l0, a + x * l0, b + x * l1, a - x * l0, b + x * l1, b - x * l1]:
			im.add_vertex(v)
		if ramos > 0 and randf() < 0.28:
			_traco(im, b, (dir + lado * [-1.0, 1.0].pick_random() * randf_range(0.6, 1.2)).normalized(), comp * randf_range(0.2, 0.4), l1 * 0.55, lado, ramos - 1)
		a = b

# o que se desenha entre dois passos da regra: sem isto a muralha anda aos soquinhos
var _pt := -1.0
var _de := [Vector2.ZERO, 0.0, 0.0, 0.0]
var _ate := [Vector2.ZERO, 0.0, 0.0, 0.0]
var _olho := Vector2.ZERO
var _raio := 1000.0
var _raio_em := Vector3(0, -999, 0)
var _giro := 0.0
var _dentro := 0.0
var _brasa := 0.0
var _mar: ShaderMaterial
var _ar := 0.0      ## o quanto a neblina já virou a de dentro

func desenhar(dt: float) -> void:
	_t += dt
	if p.t != _pt:
		_de = _ate if _pt >= 0.0 else [p.olho, p.olho_raio, p.chao, p.teto]
		_ate = [p.olho, p.olho_raio, p.chao, p.teto]
		_pt = p.t
	var fr := Engine.get_physics_interpolation_fraction()
	_olho = (_de[0] as Vector2).lerp(_ate[0], fr)
	_raio = maxf(lerpf(_de[1], _ate[1], fr), 0.5)
	var r := _raio
	var ativa := p.fase > 0 or p.fechando
	_forca = move_toward(_forca, 1.0 if ativa else 0.12, dt * 0.16)      # ergue-se do mar de nuvens quando começa a fechar
	_giro += dt * lerpf(5.0, 17.0 if p.fechando else 10.0, _forca) / maxf(r, 60.0)
	var cam := get_viewport().get_camera_3d()
	var fora := 0.0
	if cam:
		fora = Vector2(cam.position.x, cam.position.z).distance_to(_olho) - r
	_dentro = lerpf(_dentro, smoothstep(-45.0, 25.0, fora) if ativa else 0.0, 1.0 - exp(-4.0 * dt))
	_luz = maxf(0.0, _luz - dt * 2.6)
	_prox_raio -= dt * (1.0 if p.fechando else 0.45)
	if cam and ativa and _prox_raio <= 0.0 and _forca > 0.5:
		_prox_raio = randf_range(1.4, 4.2)
		_relampejar(cam)
	var pisca := _luz * _luz * (0.55 + 0.45 * sin(_luz * 34.0))      # treme antes de apagar
	_faisca.visible = _luz > 0.35 and _dentro < 0.5
	(_faisca.material_override as StandardMaterial3D).albedo_color = Color(0.8, 0.86, 1.0, clampf(pisca * 1.6, 0.0, 1.0))
	_muro.position = Vector3(_olho.x, 0.0, _olho.y)
	_mar.set_shader_parameter("centro", _olho)
	_mar.set_shader_parameter("raio", r)
	_mar.set_shader_parameter("forca", smoothstep(0.12, 1.0, _forca))
	_brasa = move_toward(_brasa, float(p.fechando), dt * 0.5)
	for k in 2:
		var mm := _muro.get_surface_override_material(k) as ShaderMaterial
		mm.set_shader_parameter("raio", r)
		mm.set_shader_parameter("forca", smoothstep(0.0, 1.0, _forca))
		mm.set_shader_parameter("alto", p.alt_max * 1.7)
		mm.set_shader_parameter("giro", _giro)
		mm.set_shader_parameter("dentro", _dentro)
		mm.set_shader_parameter("fechando", _brasa)
		mm.set_shader_parameter("raio_em", Vector4(_raio_em.x, _raio_em.y, _raio_em.z, pisca * 1.5))
	if cam:
		_chuva.global_position = cam.global_position - cam.global_basis.z * 22.0 + Vector3(0, 14, 0)
	_chuva.emitting = _dentro > 0.25
	# dentro da tempestade o ar escurece e a vista encurta
	var e := WorldBuilder.env
	# cada mudança na neblina refaz o reflexo do céu inteiro (uns 25 ms): só em degraus, nunca a cada quadro
	var ponta := 0.0 if _dentro < 0.02 else (1.0 if _dentro > 0.98 else _dentro)
	if absf(ponta - _ar) > 0.24 or (ponta != _ar and (ponta == 0.0 or ponta == 1.0)):
		_ar = ponta
		e.fog_density = lerpf(0.00034, 0.011, _ar)
		e.fog_light_color = Color(0.72, 0.7, 0.86).lerp(Color(0.1, 0.09, 0.17), _ar)
		e.fog_aerial_perspective = lerpf(0.7, 0.0, _ar)
		e.fog_sun_scatter = lerpf(0.25, 0.0, _ar)
	var breu := Color(0.72, 0.7, 0.86).lerp(Color(0.1, 0.09, 0.17), _dentro) + Color(0.3, 0.33, 0.45) * pisca * _dentro
	_bolha.visible = _dentro > 0.02 and cam != null
	if _bolha.visible:
		_bolha.global_position = cam.global_position
		_bolha.scale = Vector3.ONE * 300.0
		var bm := _bolha.material_override as ShaderMaterial
		bm.set_shader_parameter("dentro", _dentro)
		var sai := Vector3(_olho.x - cam.global_position.x, 0, _olho.y - cam.global_position.z).normalized()
		for q: ShaderMaterial in [bm, _muro.get_surface_override_material(0), _muro.get_surface_override_material(1)]:
			q.set_shader_parameter("cor", breu)
			q.set_shader_parameter("saida", sai)
	for k in 2:
		var y := lerpf(_de[2 + k], _ate[2 + k], fr)
		_tampas[k].visible = _ate[2] > 0.5
		_tampas[k].position = Vector3(_olho.x, y, _olho.y)
		_tampas[k].scale = Vector3(r, 1, r)
		var m := _tampas[k].material_override as ShaderMaterial
		m.set_shader_parameter("raio", r)
		m.set_shader_parameter("centro", _olho)
		m.set_shader_parameter("forca", _forca * smoothstep(0.5, 16.0, _ate[2]))      # surgem aos poucos
		m.set_shader_parameter("fechando", 1.0 if p.fechando else 0.0)
		m.set_shader_parameter("alto", p.alt_max * lerpf(1.15, 1.6, clampf(1.0 - r / p.raio_mapa, 0.0, 1.0)))
	for id: int in _baus:
		var n: Node3D = _baus[id]
		var b: SfBau = n.get_meta("bau")
		if b.tipo != "ilha":
			n.position = b.pos + Vector3(0, sin(_t * 1.4 + id) * 0.6, 0)
