class_name DanoNavio
extends RefCounted
## Estrago visível de um navio conforme o casco: queimado e rombos (shader), velas furadas, fumaça, focos de fogo
## e, no fim, um mastro que cai. Só apresentação: lê o ShipState e nunca escreve nele.

const MASTRO_CAI := 0.72      ## parte do casco perdida em que o mastro quebra
const MASTRO_VOLTA := 0.5     ## consertado até aqui, ele volta
const FOCOS := [0.42, 0.6, 0.76]      ## casco perdido em que cada foco de fogo acende

var nivel := 0.0              ## 0 inteiro .. 1 afundando (suavizado)
var sem_mastro := false
var _v: ShipView
var _p: Dictionary
var _ferido: MeshInstance3D
var _fogos: Array[GPUParticles3D] = []
var _fumos: Array[GPUParticles3D] = []
var _luz: OmniLight3D
var _t := 0.0
var _novo := true

func _init(v: ShipView) -> void:
	_v = v
	_p = Naufragio.PECAS[v.state.hero]
	_ferido = AssetKit.instance("naufragio", v.state.hero + "_ferido", v, Vector3.ZERO, v.state.team, AssetKit.NAVIO)
	_ferido.visible = false
	# peças do naufrágio prontas (e shader compilado) desde o carregamento: sem travada na primeira morte
	var nomes := ["_popa", "_proa"]
	for i in (_p["mastros"] as Array).size():
		nomes.append("_mastro%d" % i)
	for n: String in nomes:
		var m := AssetKit.instance("naufragio", v.state.hero + n, v, Vector3.ZERO, v.state.team, AssetKit.NAUFRAGIO)
		m.visible = false

func sync(dt: float) -> void:
	var s := _v.state
	var alvo := clampf(1.0 - s.hull / maxf(s.hull_max, 1.0), 0.0, 1.0)
	nivel = alvo if _novo else lerpf(nivel, alvo, 1.0 - exp(-4.0 * dt))
	_t += dt
	var marca := smoothstep(0.12, 0.95, nivel)
	for m: MeshInstance3D in [_v._casco, _ferido] + _v._fins:
		m.set_instance_shader_parameter("dano", marca)
	for sm in _v._sails:
		sm.set_shader_parameter("queima", smoothstep(0.3, 1.0, nivel) * 0.62)
	if not sem_mastro and nivel > MASTRO_CAI:
		_quebra(true)
	elif sem_mastro and nivel < MASTRO_VOLTA:
		_quebra(false)
	_novo = false
	if nivel > 0.25 and _fogos.is_empty():
		_acende()
	if _fogos.is_empty():
		return
	var some := s.invisible()
	for i in _fogos.size():
		var k := smoothstep(FOCOS[i], FOCOS[i] + 0.16, nivel)
		_fogos[i].emitting = k > 0.02 and not some
		_fogos[i].amount_ratio = clampf(0.35 + 0.65 * k, 0.0, 1.0)
	_fumos[0].emitting = nivel > 0.25 and not some
	_fumos[0].amount_ratio = clampf(remap(nivel, 0.25, 0.6, 0.35, 1.0), 0.0, 1.0)
	_fumos[1].emitting = nivel > 0.55 and not some
	_luz.light_energy = smoothstep(0.42, 0.9, nivel) * (2.0 + sin(_t * 17.0) * 0.6 + sin(_t * 29.0) * 0.5) * (0.0 if some else 1.0)

func _efeitos() -> CombatFx:
	return _v.get_tree().get_first_node_in_group("efeitos") as CombatFx if _v.is_inside_tree() else null

func _acende() -> void:
	var fx := _efeitos()
	if fx == null:
		return
	for q: Array in _p["focos"]:
		_fogos.append(_brota(fx.chama(q[3], 14, 0.7, _p.has("verde")), Vector3(q[0], q[1], q[2])))
	var a: Array = _p["focos"][0]
	_fumos.append(_brota(fx.fumaca(Color(0.46, 0.43, 0.47, 0.4), 18, 2.6, 1.8, 3.6, 3.0), Vector3(a[0], a[1] + 0.6, a[2])))
	_fumos.append(_brota(fx.fumaca(Color(0.17, 0.15, 0.18, 0.55), 30, 3.2, 2.2, 4.8, 3.6), Vector3(a[0], a[1] + 1.8, a[2])))
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.5, 0.16)
	_luz.omni_range = 9.0
	_luz.light_energy = 0.0
	_luz.position = Vector3(a[0], a[1] + 1.2, a[2])
	_v.add_child(_luz)

func _brota(p: GPUParticles3D, at: Vector3) -> GPUParticles3D:
	p.position = at
	p.emitting = false
	_v.add_child(p)
	return p

func _quebra(sim: bool) -> void:
	sem_mastro = sim
	var i: int = _p["cai"]
	_v._casco.visible = not sim
	_ferido.visible = sim
	for k in _v._panos.size():
		if _p["velas"][k] == i:
			_v._panos[k].visible = not sim
	for k in _v._flags.size():
		if _p["bandeiras"][k] == i:
			_v._flags[k].visible = not sim
	if i < _v._chamines.size():      # chaminé partida: a fumaça sai do toco
		_v._chamines[i].position.y = (_p["mastros"][i] as Vector3).y if sim else float(_v._chamines[i].get_meta("y"))
	var fx := _efeitos()
	if not sim or _novo or fx == null or not _v.visible:
		return
	var m := Naufragio.mastro(_v, i, 0.3)
	fx.add_child(m)
	m.global_transform = _v.global_transform * m.transform
	var base := m.transform
	var vel := _v.vel * 0.7
	fx.debris(m.position, Color(0.55, 0.36, 0.22), 16, 0.9)
	fx.puffs(m.position, 1, Color.WHITE, 5, 6.0, 0.5, 1.8)
	var tw := m.create_tween()
	tw.tween_method(func(t: float) -> void:      # tomba para o lado, escorrega da borda e some nas nuvens
		var cai := maxf(0.0, t - 0.55)
		m.transform = Transform3D(base.basis * Basis(Vector3(1, 0, 0.35).normalized(), 1.75 * ease(minf(t / 1.1, 1.0), 2.2) + cai * 0.5),
			base.origin + vel * t * exp(-0.5 * t) + base.basis.z * 2.0 * cai + Vector3.DOWN * 11.0 * cai * cai), 0.0, 2.3, 2.3)
	tw.tween_callback(m.queue_free)
