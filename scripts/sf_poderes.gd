class_name SfPoderes
extends Node3D
## Efeitos 3D dos especiais e das habilidades de presa: correntes de elos, Dragão de Fogo, escudo que explode e rajada.

const OURO := Color(1.0, 0.74, 0.28)
const FOGO := Color(1.0, 0.4, 0.1)
var fx: CombatFx
var _live: Array = []        ## [atualiza(dt) -> bool, nós]
var _almas := {}      ## SfNavio -> zona do rouba-almas em curso

func _process(dt: float) -> void:
	for i in range(_live.size() - 1, -1, -1):
		if not _live[i][0].call(dt):
			for n: Node in _live[i][1]:
				n.queue_free()
			_live.remove_at(i)

func usar(n: SfNavio, id: String, info: Dictionary, vistas: Dictionary) -> void:
	var s: ShipState = vistas[n].state
	match id:
		"arpeu", "arpao":
			_arpeu(s, vistas[info["alvo"]].state, 0.9 if id == "arpeu" else 0.6)
		"rouba_almas":
			var z := {"target": vistas[info["alvo"]].state, "secs": float(n.c["h2"]["seg"])}
			_almas[n] = z
			_soul_drain(s, z)
			fx.puffs(z["target"].position, 2, CombatFx.GHOST, 10, 8.0, 1.1, 5.0)
			get_tree().create_timer(z["secs"]).timeout.connect(func() -> void: z["done"] = true)
		"alma_fim":
			if _almas.has(n):
				_almas[n]["done"] = true
				_almas.erase(n)
		"rajada": _rajada(s, n)
		"escudo_frota": _escudo_frota(s, (info["presos"] as Array).map(func(m: SfNavio) -> ShipState: return vistas[m].state))
		"escudo_estouro": _escudo_estouro(s, float(n.c["h3"]["raio_estouro"]))
		"dragao_fogo": _dragao(s, info["vel"], float(n.c["h3"]["alcance"]) / float(n.c["h3"]["vel"]))
		"correntes": _correntes(s, (info["presos"] as Array).map(func(m: SfNavio) -> ShipState: return vistas[m].state), n.c["h3"])

## Carrega de antemão o que os especiais usam.
func aquecer() -> void:
	for k in ["dragao_cabeca", "dragao_gomo", "dragao_cauda"]:
		for t in 2:
			AssetKit.mesh("poderes", k, t)
	AssetKit.mesh("tiros", "elo", 0, AssetKit.NAVIO)
	_link()

static var _elo_m: ShaderMaterial
static func _elo_alma() -> ShaderMaterial:
	if _elo_m == null:
		_elo_m = ShaderMaterial.new()
		_elo_m.shader = load("res://shaders/sf_elo_alma.gdshader")
	return _elo_m

static var _viva_m: ShaderMaterial
static func _viva() -> ShaderMaterial:
	if _viva_m == null:
		_viva_m = ShaderMaterial.new()
		_viva_m.shader = load("res://shaders/sf_brasa_viva.gdshader")
		_viva_m.set_shader_parameter("noise_tex", CombatFx._t("ruido"))
	return _viva_m

func _keep(upd: Callable, nodes: Array = []) -> void:
	_live.append([upd, nodes])

## Repete what a cada every segundos enquanto a zona durar.
func _pulse(z: Dictionary, every: float, what: Callable) -> void:
	var left := [0.0]
	_keep(func(dt: float) -> bool:
		if z.has("done"):
			return false
		left[0] -= dt
		if left[0] <= 0.0:
			left[0] = every
			what.call()
		return true)

static var _lk: TorusMesh
static func _link() -> TorusMesh:
	if _lk == null:
		_lk = TorusMesh.new()
		_lk.inner_radius = 0.4
		_lk.outer_radius = 0.75
		_lk.rings = 10
		_lk.ring_segments = 6
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.2, 0.32, 0.27)
		m.metallic = 0.5
		m.roughness = 0.4
		m.emission_enabled = true
		m.emission = Color(0.05, 0.45, 0.2)
		m.emission_energy_multiplier = 0.7
		_lk.material = m
	return _lk

# ---------------- correntes ----------------
## Elos de verdade entre dois navios. A ponta sai, crava, a corrente estica (a barriga some) e no fim cai.
func _corrente(de: ShipState, para: ShipState, secs: float, alma: bool, desvio: Vector3 = Vector3.ZERO) -> void:
	const N := 72
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _link() if alma else AssetKit.mesh("tiros", "elo", de.team, AssetKit.NAVIO)
	mm.instance_count = N
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-2000, -500, -2000), Vector3(4000, 1500, 4000))
	add_child(mi)
	var nos: Array = [mi]
	var ferro: ShaderMaterial = null
	var ponta: MeshInstance3D = null
	if alma:
		mi.material_override = _elo_alma()
	else:
		ferro = ShaderMaterial.new()
		ferro.shader = load("res://shaders/fx_brasa.gdshader")
		ferro.set_shader_parameter("noise_tex", CombatFx._t("ruido"))
		ferro.set_shader_parameter("base", Color(0.62, 0.55, 0.47))
		mi.material_override = ferro
		ponta = AssetKit.instance("tiros", "arpao", self, Vector3.ZERO, de.team, AssetKit.NAVIO)
		nos.append(ponta)
	var tam := mm.mesh.get_aabb().size
	var maior := maxf(tam.x, maxf(tam.y, tam.z))
	var t := [0.0, false]
	_keep(func(dt: float) -> bool:
		t[0] += dt
		var a := de.position + Vector3(0, 1.4, 0) + desvio
		var b := para.position + Vector3(0, 0.8, 0)
		var ida := smoothstep(0.0, 0.16, t[0])
		var some := smoothstep(secs, secs + 0.45, t[0])
		var fim := a.lerp(b, ida)
		var q := fim - a
		var comp := maxf(q.length(), 0.5)
		var dir := q / comp
		var lado := dir.cross(Vector3.UP).normalized()
		if ida >= 1.0 and not t[1]:      # cravou
			t[1] = true
			fx.star(b, CombatFx.GHOST if alma else OURO, 16.0, 0.16)
			if not alma:
				fx.sparks(b, OURO, 16, 24.0)
				fx.debris(b, Color(0.5, 0.33, 0.2), 6)
		var frouxa := comp * 0.1 * (1.0 - smoothstep(0.16, 0.4, t[0])) + 22.0 * some * some
		var usa := clampi(int(comp / 1.7) + 1, 2, N)
		mm.visible_instance_count = usa
		var elo := comp / (usa - 1)
		for i in usa:
			var u := float(i) / (usa - 1)
			var p := a + q * u - Vector3(0, sin(u * PI) * frouxa, 0) + lado * sin(u * 26.0 + t[0] * 34.0) * 0.35 * (1.0 - smoothstep(0.16, 0.7, t[0]))
			var bs := Basis(dir, (i % 2) * PI / 2.0) * Basis(lado, lado.cross(dir), -dir)
			mm.set_instance_transform(i, Transform3D(bs.scaled_local(Vector3.ONE * (elo * 1.35 / maior) * (1.0 - some)), p))
		if ferro:      # aquece com a força do tranco
			ferro.set_shader_parameter("heat", 0.9 * smoothstep(0.16, 0.4, t[0]) * (1.0 - smoothstep(secs * 0.5, secs, t[0])))
			ponta.transform = Transform3D(Basis(lado, lado.cross(dir), -dir).scaled_local(Vector3.ONE * 1.8 * (1.0 - some) + Vector3.ONE * 0.001), fim)
		return t[0] < secs + 0.45 and de.alive, nos)

func _arpeu(de: ShipState, para: ShipState, secs: float) -> void:
	fx.muzzle_blast(de.position + (para.position - de.position).normalized() * 5.0, (para.position - de.position).normalized(), 1.0, de.team)
	_corrente(de, para, secs, false)

func _correntes(s: ShipState, presos: Array, h: Dictionary) -> void:
	var r := float(h["raio"])
	var secs := float(h["seg"])
	fx.rune(s, CombatFx.GHOST, 17.0, secs, 2)
	for k in 3:
		fx._later(k * 0.12, func() -> void: fx.ring(s.position, CombatFx.GHOST, r * (0.5 + k * 0.25), 0.65, Vector3.UP))
	fx._soul(s.position + Vector3(0, 11, 0), 6.5)
	fx._flash(s.position, CombatFx.GHOST, 16.0, 0.6)
	fx.puffs(s.position, 2, CombatFx.GHOST, 22, 26.0, 1.5, 7.0)
	for i in mini(presos.size(), 6):
		var o: ShipState = presos[i]
		for sd: float in [-1.0, 1.0]:
			_corrente(s, o, secs, true, s.forward() * sd * 4.0)
		_algema(o, secs)
		fx._later(0.16, func() -> void:
			fx.strike(o.position, 1.0, CombatFx.CRANIO)
			fx.puffs(o.position, 2, CombatFx.GHOST, 8, 9.0, 1.2, 5.0))

## Dois aros de elos fechando em volta do preso.
func _algema(o: ShipState, secs: float) -> void:
	var g := Node3D.new()
	add_child(g)
	const N := 30
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _link()
		mm.instance_count = N
		for i in N:
			var a := TAU * i / N
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, PI / 2.0 * (i % 2)) * Basis.from_scale(Vector3(1.25, 1.25, 1.5)), Vector3(cos(a), 0, sin(a)) * 8.0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = _elo_alma()
		mi.rotation = Vector3(0.45 if k == 0 else -0.45, 0, 0.2)
		g.add_child(mi)
	var t := [0.0]
	_keep(func(dt: float) -> bool:
		t[0] += dt
		g.position = o.position + Vector3(0, 1.2, 0)
		g.rotation.y = t[0] * 1.5
		g.scale = Vector3.ONE * (1.0 + 0.8 * (1.0 - smoothstep(0.05, 0.3, t[0]))) * (1.001 - smoothstep(secs - 0.25, secs, t[0]))
		return o.alive and t[0] < secs, [g])

# ---------------- Corveta ----------------
func _rajada(s: ShipState, n: SfNavio) -> void:
	for k in 4:      # aros de fogo subindo pelo casco
		fx._later(k * 0.09, func() -> void: fx.ring(s.position + Vector3(0, k * 3.5 - 3.0, 0), FOGO, 15.0 - k * 2.0, 0.5, Vector3.UP))
	fx.column(s, FOGO, 24.0, 12.0, 0.7)
	fx.ring(s.position, FOGO, 34.0, 0.5, Vector3.UP)
	fx.star(s.position + Vector3(0, 3, 0), FOGO, 26.0, 0.22)
	fx._flash(s.position, FOGO, 14.0, 0.4)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.5, 0.16)
	luz.omni_range = 20.0
	add_child(luz)
	var bordos: Array = []
	for sd: float in [-1.0, 1.0]:      # as portinholas em brasa enquanto durar
		var f := fx._particles(1, Color.WHITE, 26, 7.0, 0.5, 2.1, 60.0, -1.0, false)
		add_child(f)
		bordos.append(f)
	var t := [0.0, 0.0]
	_keep(func(dt: float) -> bool:
		t[0] += dt
		t[1] -= dt
		var vivo: bool = s.alive and t[0] < float(n.c["h3"]["seg"])
		luz.position = s.position
		luz.light_energy = 3.0 + 1.5 * sin(t[0] * 30.0)
		for k in 2:
			var sd := -1.0 if k == 0 else 1.0
			(bordos[k] as Node3D).position = s.position + s.right() * sd * 4.0 + s.forward() * sin(t[0] * 11.0 + k * 2.0) * 5.0 + Vector3(0, -0.5, 0)
		if t[1] <= 0.0:
			t[1] = 0.45
			fx.glyphs(s.position, 3, FOGO, 7, 8.0, 0.8, 1.2, 7.0)
		return vivo, [luz] + bordos)

# ---------------- Galeão ----------------
func _domo(at: Vector3, de: float, ate: float, dur: float) -> void:
	var m := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = 1.0
	e.height = 2.0
	m.mesh = e
	var mat := CombatFx._mat("escudo").duplicate() as ShaderMaterial
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = at
	add_child(m)
	var tw := m.create_tween()
	tw.tween_method(func(u: float) -> void:
		var k := 1.0 - pow(1.0 - u, 3.0)
		m.scale = Vector3.ONE * lerpf(de, ate, k)
		mat.set_shader_parameter("power", 1.0 - u * u), 0.0, 1.0, dur)
	tw.tween_callback(m.queue_free)

func _escudo_frota(s: ShipState, frota: Array) -> void:
	_domo(s.position, 34.0, 12.0, 0.45)      # fecha de fora para dentro
	fx.ring(s.position, OURO, 70.0, 0.6, Vector3.UP)
	for o: ShipState in frota:
		fx.rune(o, OURO, 14.0, 1.4)
		fx.column(o, OURO, 28.0, 13.0, 0.8)
		fx.glyphs(o.position, 1, OURO, 12, 9.0, 1.0, 1.8, 8.0)
	fx._flash(s.position, OURO, 12.0, 0.4)

func _escudo_estouro(s: ShipState, r: float) -> void:
	var at := s.position
	_domo(at, 11.0, r, 0.6)
	for k in 3:
		fx._later(k * 0.07, func() -> void: fx.ring(at + Vector3(0, k * 3.0 - 3.0, 0), OURO, r * (1.0 - k * 0.18), 0.55, Vector3.UP))
	fx.star(at, Color(1.0, 0.9, 0.6), 60.0, 0.22)
	fx.sparks(at, OURO, 40, 60.0)
	fx.puffs(at, 0, Color(1.0, 0.93, 0.8, 0.85), 18, 40.0, 0.9, 6.0)
	fx._flash(at, OURO, 22.0, 0.45)

# ---------------- Junco ----------------
func _dragao(s: ShipState, vel: Vector3, secs: float) -> void:
	var de := s.position
	var dir := vel.normalized()
	var v := vel.length()
	var lado := dir.cross(Vector3.UP).normalized()
	var cima := lado.cross(dir)
	const N := 19
	const PASSO := 5.2
	var corpo := Node3D.new()
	add_child(corpo)
	var partes: Array[Node3D] = []
	for i in N:
		var m := AssetKit.instance("poderes", "dragao_cabeca" if i == 0 else ("dragao_cauda" if i == N - 1 else "dragao_gomo"), corpo, de, s.team)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_overlay = _viva()
		partes.append(m)
	var fogo := []
	for i in 3:      # labaredas correndo pelo corpo
		var f := fx._particles(1, Color.WHITE, 44, 4.0, 0.9, 5.2 - i, 180.0, -2.0, false)
		corpo.add_child(f)
		fogo.append(f)
	var fumo := fx._particles(0, Color(0.4, 0.32, 0.34, 0.6), 22, 3.0, 1.5, 7.0, 180.0, -2.0, false)
	corpo.add_child(fumo)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.5, 0.15)
	luz.light_energy = 6.0
	luz.omni_range = 45.0
	corpo.add_child(luz)
	# espiral larga que se abre ao sair do navio
	var onde := func(d: float) -> Vector3:
		var k := smoothstep(0.0, 30.0, d)
		return de + dir * d + (lado * sin(d * 0.09) * 9.0 + cima * (cos(d * 0.09) * 5.0 + 4.0)) * k + cima * 2.0
	fx.muzzle_blast(de + dir * 7.0, dir, 2.8, s.team, CombatFx.DERRETIDO)
	for k in 3:
		fx.ring(de + dir * (9.0 + k * 9.0), FOGO, 22.0 - k * 4.0, 0.45 + k * 0.1, dir)
	fx._flash(de, CombatFx.FIRE, 16.0, 0.5)
	var t := [0.0, 0.0, 0.0]
	_keep(func(dt: float) -> bool:
		t[0] += dt
		var d := minf(t[0], secs) * v + 4.0
		if t[0] > secs:
			if t[1] == 0.0:      # acaba num clarão
				fx.explosion(onde.call(d), 1.5)
				fx.ring(onde.call(d), FOGO, 34.0, 0.5, dir)
			t[1] += dt * 1.8
		t[2] -= dt
		if t[2] <= 0.0 and t[1] <= 0.0:
			t[2] = 0.22
			fx.ring(onde.call(d - 6.0), Color(FOGO, 0.6), 13.0, 0.45, dir)
			fx.glyphs(onde.call(d - 20.0), 3, FOGO, 5, 7.0, 1.0, 1.6, 5.0)
		for i in N:
			var di := d - i * PASSO
			var p: Vector3 = onde.call(di)
			var f: Vector3 = (onde.call(di + 0.5) - onde.call(di - 0.5)).normalized()
			var x := f.cross(Vector3.UP).normalized()
			var gr: float = (7.4 if i == 0 else 6.2 * (1.0 - 0.036 * i)) * smoothstep(0.0, 9.0, di) * (1.0 - smoothstep(i / 30.0, i / 30.0 + 0.35, t[1]))
			partes[i].visible = gr > 0.02
			partes[i].transform = Transform3D(Basis(f, x.cross(f), x).scaled_local(Vector3.ONE * maxf(gr, 0.01)), p)
		var cab := partes[0].position
		for i in 3:
			(fogo[i] as Node3D).position = onde.call(maxf(d - 5.0 - i * 24.0, 0.0))
			fogo[i].emitting = t[1] <= 0.0
		fumo.position = onde.call(maxf(d - N * PASSO, 0.0))
		fumo.emitting = t[1] <= 0.0
		luz.position = cab + cima * 4.0
		luz.light_energy = maxf(0.0, 6.0 * (1.0 - t[1]))
		return t[1] < 1.6, [corpo])

# ---------------- Assombração ----------------
func _soul_drain(ship: ShipState, z: Dictionary) -> void:
	var foe: Variant = z["target"]
	fx.rune(ship, CombatFx.GHOST, 8.0, float(z["secs"]), 2)
	var n := [0]
	_pulse(z, 0.11, func() -> void:
		n[0] += 1
		var m := Node3D.new()
		add_child(m)
		var from: Vector3 = foe.position + Vector3(randf_range(-2, 2), 1.5, randf_range(-2, 2))
		var big: bool = n[0] % 3 == 1
		var tail := fx._quad("bala", {"style": 0, "aspect": 3.6, "pal": 1}, CombatFx.GHOST * Color(0.4, 0.6, 0.4))
		m.add_child(tail)
		var sk: MeshInstance3D = null
		if big:
			sk = MeshInstance3D.new()
			sk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fx._kit_body(sk, "cranio", ship.team)
			m.add_child(sk)
			fx.puffs(from, 2, CombatFx.GHOST, 4, 5.0, 0.7, 3.0)
		var bow := Vector3(randf_range(-4, 4), randf_range(4, 9), randf_range(-4, 4)) + (ship.position - from).cross(Vector3.UP).normalized() * randf_range(-7, 7)
		var was := [from]
		var w := 3.4 if big else 1.9
		var tw := m.create_tween()
		tw.tween_method(func(t: float) -> void:
			var to := ship.position + Vector3(0, 1.0, 0)
			var mid := from.lerp(to, 0.5) + bow
			var p := from.lerp(mid, t).lerp(mid.lerp(to, t), t)
			var v: Vector3 = p - was[0]
			was[0] = p
			if v.length_squared() < 0.0001:
				return
			var dn := v.normalized()
			m.position = p
			var k := smoothstep(0.0, 0.15, t) * (1.0 - 0.5 * smoothstep(0.85, 1.0, t))
			tail.basis = fx._axis(-dn, w * 3.6 * k + 0.01, w * k + 0.01)
			tail.position = dn * w * 0.5 * k
			if sk:
				var side := dn.cross(Vector3.UP).normalized()
				sk.basis = (Basis(-side, dn, -side.cross(dn)) * Basis(Vector3.RIGHT, -0.85)).scaled_local(Vector3.ONE * (1.25 * k + 0.01)), 0.0, 1.0, 0.6)
		tw.tween_callback(func() -> void:
			if ship.alive:
				fx.glyphs(ship.position, 1, Color(0.35, 1.0, 0.55), 2, 5.0, 0.8, 1.5, 4.0)
			m.queue_free()))
