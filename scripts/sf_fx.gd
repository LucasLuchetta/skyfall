class_name SfFx
extends CombatFx
## Efeitos do Skyfall: usa as peças de CombatFx (tiros, impactos, explosões) ouvindo os sinais de SfPartida.

var p: SfPartida
var eu: SfNavio
var vistas := {}          ## SfNavio -> ShipView
var _tiros := {}
var _minas := {}
var _cabos := []          ## [{ataca, defende, t}, corda, [], segundos]
signal acertei
signal tremor(forca: float)

func montar(partida: SfPartida, meu: SfNavio, p_vistas: Dictionary) -> void:
	p = partida
	eu = meu
	vistas = p_vistas
	add_to_group("efeitos")
	p.atirou.connect(_tiro)
	p.bala_sumiu.connect(func(b: Dictionary) -> void:
		if _leves.has(b["id"]):
			(_leves[b["id"]][0] as Node3D).visible = false
			_soltas.append(_leves[b["id"]][0])
			_leves.erase(b["id"])
		if _tiros.has(b["id"]):
			drop(_tiros[b["id"]])
			_tiros.erase(b["id"]))
	p.acertou.connect(_acerto)
	p.afundou.connect(func(n: SfNavio, _por: SfNavio) -> void:
		if _perto(n.pos, 900.0):
			Naufragio.comeca(vistas[n], self))
	p.fera_caiu.connect(func(f: SfFera, _n: SfNavio) -> void: explosion(f.pos, 1.8 if f.tipo == "dragao" else 0.8))
	p.habilidade.connect(_habilidade)
	p.bau_aberto.connect(func(b: SfBau, n: SfNavio, _s: int, _i: Array) -> void:
		if _perto(b.pos):
			star(b.pos + Vector3(0, 2, 0), SfDados.CORES[b.grau], 12.0, 0.3)
			glyphs(b.pos + Vector3(0, 3, 0), 1, GOLD, 16, 16.0, 0.9, 2.0, 3.0)
			jet(b.pos, n.pos - b.pos, b.pos.distance_to(n.pos), 2.4, GOLD, 0.4, 2))
	p.equipou.connect(func(n: SfNavio, it: Dictionary) -> void:
		if _perto(n.pos):
			rune(vistas[n].state, SfDados.CORES[int(it["grau"])], 10.0, 0.9))
	p.batida.connect(func(n: SfNavio, f: float) -> void:
		if _perto(n.pos):
			debris(n.pos, Color(0.6, 0.5, 0.42), 14)
			puffs(n.pos, 0, Color(0.7, 0.66, 0.6, 0.9), 6, 6.0, 1.0, 4.0)
		if n == eu:
			tremor.emit(clampf(f * 0.03, 0.2, 1.0)))
	p.raio_aviso.connect(func(em: Vector3) -> void:
		if _perto(em):
			ring(em, Color(0.7, 0.75, 1.0), 20.0, 1.4, Vector3.UP)
			glyphs(em, 2, Color(0.7, 0.8, 1.0), 14, 5.0, 1.3, 1.6, 14.0))
	p.raio_caiu.connect(func(em: Vector3) -> void:
		if _perto(em):
			jet(em, Vector3.UP, 260.0, 16.0, Color(0.75, 0.82, 1.0), 0.35, 1)
			star(em, Color(0.8, 0.85, 1.0), 40.0, 0.25)
			sparks(em, Color(0.8, 0.88, 1.0), 26, 40.0)
			_flash(em, Color(0.7, 0.8, 1.0), 14.0, 0.3)
			tremor.emit(0.35))

func _perto(q: Vector3, longe: float = 420.0) -> bool:
	return get_viewport().get_camera_3d() != null and get_viewport().get_camera_3d().global_position.distance_to(q) < longe

func _cor(equipe: int) -> int:
	return 0 if equipe == eu.equipe else 1

## Bala das brigas dos outros: só o rastro, reaproveitado. A completa (cinco nós e partículas) fica para as minhas.
var _soltas: Array[MeshInstance3D] = []
var _leves := {}
func _tiro_leve(b: Dictionary) -> void:
	var q: MeshInstance3D
	if _soltas.is_empty():
		q = _quad("bala", {"style": 0, "aspect": 3.3, "pal": 0}, SHOT[_cor(b["equipe"])])
	else:
		q = _soltas.pop_back()
		q.set_instance_shader_parameter("tint", SHOT[_cor(b["equipe"])])
		q.visible = true
	_leves[b["id"]] = [q, b]
	if b.get("ordem", 0) == 0 and _perto(b["pos"], 260.0):
		var dir := (b["vel"] as Vector3).normalized()
		star(b["pos"] + dir * 2.0, FIRE, 9.0 * float(b["tam"]), 0.13)
		puffs(b["pos"] + dir * 3.0, 0, SMOKE, 4, 12.0, 1.1, 4.2, dir, 26.0, -1.0)

## Usa cada efeito uma vez diante da câmera, atrás da tela preta: o primeiro uso carrega arquivos e monta shaders,
## e no meio da briga isso travava o jogo por até 0,3 s.
const ETAPAS := 9
func aquecer(etapa: int, em: Vector3) -> void:
	var v := Vector3(0, 0, -1)
	var s: ShipState = vistas[eu].state
	if etapa < 6:
		for time in 2:
			var n := shot(time, 1.0, em, etapa)
			_aim_tail(n, v)
			get_tree().create_timer(0.12).timeout.connect(func() -> void: drop(n))
		muzzle_blast(em, v, 1.0, etapa % 2, etapa)
		strike(em, 0.85, etapa)
	elif etapa == 6:
		explosion(em, 0.6, true, true)
		debris(em, Color(0.55, 0.36, 0.22), 5)
		damage_number(em, 10.0, Color.WHITE)
		_tiro_leve({"id": -1, "equipe": 99, "pos": em, "vel": v, "tam": 1.0})
		p.bala_sumiu.emit({"id": -1})
	elif etapa == 7:
		for k in 4:
			glyphs(em, k, GOLD, 4, 6.0, 0.5, 1.8, 3.0)
		for k in 3:
			puffs(em, k, Color.WHITE, 4, 6.0, 0.5, 3.0)
			rune(s, GOLD, 10.0, 0.4, k)
			jet(em, v, 10.0, 2.0, GOLD, 0.3, k)
		column(s, GOLD, 26.0, 9.0, 0.4)
	else:
		for n in p.navios:      # peças do naufrágio de cada navio da partida
			for k in (Naufragio.PECAS[n.classe]["mastros"] as Array).size():
				AssetKit.mesh("naufragio", "%s_mastro%d" % [n.classe, k], _cor(n.equipe), AssetKit.NAUFRAGIO)
			AssetKit.mesh("mina", "mina")
		for g in 4:
			AssetKit.mesh("baus", "bau_%d" % clampi(g, 1, 3), -1, AssetKit.NAVIO)

func _tiro(b: Dictionary) -> void:
	var tt := SfTempo.ini()
	if SfTempo.modo != "sem efeitos":
		_tiro_(b)
	SfTempo.fim("tiros", tt)

func _tiro_(b: Dictionary) -> void:
	if not _perto(b["pos"], 520.0):
		return
	if b["de"] != eu and b["puxa"] <= 0.0 and (b["alvo"] != eu or b.get("ordem", 0) % 2 == 1):
		_tiro_leve(b)
		return
	var est: int = b["estilo"]
	var arpao: bool = b["puxa"] > 0.0
	var n := shot(_cor(b["equipe"]), b["tam"], b["pos"], CORRENTE if arpao else est)
	if arpao:
		_kit_body(n.get_node("corpo"), "arpao", _cor(b["equipe"]))
	_tiros[b["id"]] = n
	n.set_meta("b", b)
	var ordem: int = b.get("ordem", 0)
	if ordem % 2 == 0:
		muzzle_blast(b["pos"], (b["vel"] as Vector3).normalized(), (1.25 if ordem == 0 else 0.95) * float(b["tam"]), _cor(b["equipe"]), est)
	if b["de"] == eu:
		tremor.emit(0.42 if float(b["tam"]) > 1.4 else 0.2)
		if ordem == 0:
			_flash(b["pos"], FIRE, 7.0, 0.14)
			puffs(b["pos"] + (b["vel"] as Vector3).normalized() * 5.0, 0, Color(0.95, 0.92, 0.9, 0.8), 7, 13.0, 1.9, 5.5, (b["vel"] as Vector3).normalized(), 30.0, -0.8)

func _acerto(a: Variant, em: Vector3, dano: float, est: int, de: SfNavio) -> void:
	var tt := SfTempo.ini()
	if SfTempo.modo != "sem efeitos":
		_acerto_(a,em,dano,est,de)
	SfTempo.fim("acertos", tt)

func _acerto_(a: Variant, em: Vector3, dano: float, est: int, de: SfNavio) -> void:
	if not _perto(em, 520.0):
		return
	if de != eu and a != eu:      # briga alheia: um clarão e lascas bastam
		star(em, FIRE, 8.0, 0.14)
		if _perto(em, 220.0):
			puffs(em, 0, SOOT, 3, 4.0, 1.0, 3.0, Vector3.UP, 50.0, -2.0)
		if a is SfNavio:
			(vistas[a] as ShipView)._hit = 0.3
		return
	if _golpes < 3:      # a salva inteira chega junta: três estouros por quadro já enchem a tela
		_golpes += 1
		strike(em, 0.85, est)
	else:
		star(em, FIRE, 10.0, 0.14)
	if a == null:
		return
	if a is SfNavio:
		debris(em, Color(0.55, 0.36, 0.22), 5)
		(vistas[a] as ShipView)._hit = 0.3      # só um piscar: cheio, lavava o navio de branco
		if de == eu:
			acertei.emit()
	if a == eu:
		tremor.emit(clampf(dano / 160.0, 0.08, 0.5))
	if de == eu or a == eu:      # números só do que é meu: menos poluição
		damage_number(em, dano, Color(1.0, 0.45, 0.35) if a == eu else Color(1.0, 0.95, 0.8))

func _habilidade(n: SfNavio, id: String, info: Dictionary) -> void:
	var tt := SfTempo.ini()
	if SfTempo.modo != "sem efeitos":
		_habilidade_(n,id,info)
	SfTempo.fim("habilidades", tt)

func _habilidade_(n: SfNavio, id: String, info: Dictionary) -> void:
	if not _perto(n.pos):
		return
	var s: ShipState = vistas[n].state
	match id:
		"vento":
			for k in 5:
				_later(k * 0.12, func() -> void: ring(s.position - n.frente() * 9.0, Color(0.85, 0.97, 1.0), 6.0 + k, 0.45, n.frente()))
			puffs(n.pos - n.frente() * 8.0, 0, Color(0.95, 0.97, 1.0, 0.8), 10, 14.0, 0.9, 4.0, -n.frente(), 24.0)
		"travessia":
			rune(s, GHOST, 13.0, 1.2, 2)
			puffs(n.pos, 2, GHOST, 12, 10.0, 1.1, 5.0)
		"neblina":
			puffs(n.pos, 0, Color(0.93, 0.95, 1.0, 0.95), 18, 9.0, 1.8, 8.0)
		"remendo", "kit":
			rune(s, Color(0.45, 1.0, 0.6), 11.0, 1.2)
			glyphs(n.pos, 0, Color(0.5, 1.0, 0.65), 12, 6.0, 1.1, 1.8, 6.0)
		"escudo":
			ring(n.pos, Color(0.4, 0.8, 1.0), 22.0, 0.6, Vector3.UP)
		"melhoria":
			column(s, GOLD, 26.0, 9.0, 0.9)
			sparks(n.pos, GOLD, 16, 18.0)
		"correntes":
			ring(n.pos, GHOST, 48.0, 0.6, Vector3.UP)
			rune(s, GHOST, 22.0, 1.2, 2)
			for m: SfNavio in info["presos"]:
				_cabos.append([{"ataca": n, "defende": m, "t": 2.4}, _corda(GHOST), [], 2.4])
		"arpao":
			_cabos.append([{"ataca": n, "defende": info["alvo"], "t": 1.0}, _corda(Color(0.75, 0.75, 0.8)), [], 1.0])

func _corda(cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = cor
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.extra_cull_margin = 100.0
	add_child(mi)
	return mi

var _golpes := 0
func _process(dt: float) -> void:
	var tt := SfTempo.ini()
	_quadro(dt)
	SfTempo.fim("efeitos", tt)

func _quadro(dt: float) -> void:
	_golpes = maxi(0, _golpes - 1)
	var volta := (1.0 - Engine.get_physics_interpolation_fraction()) / float(Engine.physics_ticks_per_second)
	for id: int in _leves:
		var b: Dictionary = _leves[id][1]
		var d: Vector3 = (b["vel"] as Vector3).normalized()
		var w := 4.6 * float(b["tam"])
		(_leves[id][0] as Node3D).transform = Transform3D(_axis(-d, w * 3.3, w), b["pos"] - b["vel"] * volta)
	var tras := (1.0 - Engine.get_physics_interpolation_fraction()) / float(Engine.physics_ticks_per_second)
	for id: int in _tiros:
		var n: Node3D = _tiros[id]
		var b: Dictionary = n.get_meta("b")
		n.position = b["pos"] - b["vel"] * tras
		_aim_tail(n, b["vel"])
	for i in range(_follow.size() - 1, -1, -1):
		var f: Array = _follow[i]
		if not is_instance_valid(f[0]):
			_follow.remove_at(i)
		else:
			(f[0] as Node3D).position = (f[1] as ShipState).position + (f[2] as Vector3)
	_desenha_minas()
	for i in range(_cabos.size() - 1, -1, -1):
		var c: Array = _cabos[i]
		var a: Dictionary = c[0]
		var x: SfNavio = a["ataca"]
		var y: SfNavio = a["defende"]
		c[3] -= dt
		if not x.vivo or not y.vivo or c[3] <= 0.0:
			(c[1] as Node).queue_free()
			for g: Node in c[2]:
				g.queue_free()
			_cabos.remove_at(i)
			continue
		_desenha_cabo(c, x, y)

func _desenha_cabo(c: Array, x: SfNavio, y: SfNavio) -> void:
	var im := (c[1] as MeshInstance3D).mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var va: ShipView = vistas[x]
	var vb: ShipView = vistas[y]
	for k: float in [-1.0, 0.0, 1.0]:
		var de := va.position + x.frente() * 4.0 * k + Vector3(0, 1.2, 0)
		var para := vb.position + y.frente() * 4.0 * k * signf(x.frente().dot(y.frente()) + 0.01) + Vector3(0, 1.2, 0)
		var ant := de
		for s in range(1, 9):
			var f := s / 8.0
			var q := de.lerp(para, f) - Vector3(0, sin(f * PI) * 1.2, 0)
			for e: Vector3 in [Vector3(0, 0.13, 0), (para - de).cross(Vector3.UP).normalized() * 0.13]:
				for v: Vector3 in [ant - e, ant + e, q + e, ant - e, q + e, q - e]:
					im.surface_add_vertex(v)
			ant = q
	im.surface_end()
	var t := Time.get_ticks_msec() * 0.001
	var gente: Array = c[2]
	for k in gente.size():
		var g: Node3D = gente[k]
		var f := fmod(t * 0.55 + k * 0.37, 2.0)
		var ida := clampf(f * 1.8, 0.0, 1.0)
		var de := va if k < 6 else vb
		var para := vb if k < 6 else va
		var o := Vector3((k % 5 - 2) * 1.7, 0.7, (k % 3 - 1) * 0.8)
		g.position = (de.global_transform * o).lerp(para.global_transform * o, ida) + Vector3(0, sin(ida * PI) * 4.5 + absf(sin(t * 9.0 + k)) * 0.35, 0)
		g.rotation = Vector3(sin(ida * PI) * 0.7, t * 2.0 + k, 0)

func _desenha_minas() -> void:
	var ativas := {}
	for m in p.minas:
		ativas[m["id"]] = true
		if not _minas.has(m["id"]):
			var mi := MeshInstance3D.new()
			mi.mesh = AssetKit.mesh("mina", "mina")
			mi.rotation = Vector3(m["id"], m["id"] * 2, 0)
			mi.position = m["pos"]
			add_child(mi)
			_minas[m["id"]] = mi
	for id: int in _minas.keys():
		if not ativas.has(id):
			(_minas[id] as Node).queue_free()
			_minas.erase(id)
