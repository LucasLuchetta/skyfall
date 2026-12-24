class_name SfVistaFera
extends Node3D
## Desenho das criaturas, com os modelos da selva: arraia que bate asas e dragão com esqueleto.

var f: SfFera
var _rig: DragonRig
var _asas: Array[Node3D] = []
var _t := 0.0

func montar(fera: SfFera) -> void:
	f = fera
	_t = f.ang * 3.0
	var d := CreatureMesh.build("dragon" if f.tipo == "dragao" else "ray", 1)
	if f.tipo == "dragao":
		_rig = DragonRig.new()
		add_child(_rig)
		_rig.setup(d)
		_rig.voa = true
		scale = Vector3.ONE * float(d["scale"]) * 1.7
		return
	var corpo := MeshInstance3D.new()
	corpo.mesh = d["body"]
	add_child(corpo)
	var em: Vector3 = d["wing_at"]
	for lado: float in [-1.0, 1.0]:
		var eixo := Node3D.new()
		eixo.position = Vector3(em.x, em.y, em.z * lado)
		eixo.scale = Vector3(1, 1, lado)
		var a := MeshInstance3D.new()
		a.mesh = d["wing"]
		eixo.add_child(a)
		add_child(eixo)
		_asas.append(eixo)
	if d["tail"] != null:
		var c := MeshInstance3D.new()
		c.mesh = d["tail"]
		c.position = d["tail_at"]
		add_child(c)
	scale = Vector3.ONE * float(d["scale"]) * 1.3

func desenhar(dt: float) -> void:
	visible = f.vivo
	if not f.vivo:
		return
	_t += dt
	var u := Engine.get_physics_interpolation_fraction()
	position = f.ant.lerp(f.pos, u)
	if _rig:
		_dragao(dt, lerp_angle(f.rumo_ant, f.rumo, u))
		return
	rotation = Vector3(0.18, lerp_angle(f.rumo_ant, f.rumo, u), 0)
	for a in _asas:
		a.rotation.x = sin(_t * 3.0) * 0.42 * -a.scale.z

## Voo do dragão: inclina para dentro da curva, aponta o nariz para onde vai, bate as asas para subir e plana na descida.
const CAUDA := 0.68           ## tamanho de cada osso da cauda, na escala do modelo
var _rumo := INF
var _rola := 0.0
var _arfa := 0.0
var _esforco := 0.5
var _hist: Array = []         ## [distância voada, rumo, arfagem], do mais novo ao mais velho
var _voou := 0.0
var _soprou := false
func _dragao(dt: float, rumo: float) -> void:
	if _rumo == INF:
		_rumo = rumo
	var solto := 1.0 - exp(-7.0 * dt)
	var antes := _rumo
	_rumo = lerp_angle(_rumo, rumo, solto)
	var giro := wrapf(_rumo - antes, -PI, PI) / maxf(dt, 0.001)
	var chao := Vector2(f.vel.x, f.vel.z).length()
	_rola = lerpf(_rola, clampf(-giro * chao / 9.8 * 1.3, -0.75, 0.75), 1.0 - exp(-1.8 * dt))
	_arfa = lerpf(_arfa, clampf(atan2(f.vel.y, maxf(chao, 1.0)) * 0.85, -0.5, 0.5), 1.0 - exp(-2.2 * dt))
	rotation = Vector3(_rola, _rumo, _arfa)
	# esforço: subir, frear a queda ou atacar pede asa; descendo, plana. De tempos em tempos descansa mesmo no plano
	var pede := 0.42 + _arfa * 2.2 + 0.28 * sin(_t * 0.5) + (0.25 if f.alvo else 0.0)
	_esforco = lerpf(_esforco, clampf(pede, 0.0, 1.0), 1.0 - exp(-1.4 * dt))
	_rig.esforco = smoothstep(0.0, 1.0, _esforco)
	# a cauda passa por onde o corpo passou
	_voou += f.vel.length() * dt
	_hist.push_front([_voou, _rumo, _arfa])
	var osso := CAUDA * scale.x
	while _hist.size() > 2 and _voou - _hist[-2][0] > osso * 8.0:
		_hist.pop_back()
	var r := []
	var j := 0
	for i in 8:
		while j < _hist.size() - 1 and _voou - _hist[j][0] < osso * i:
			j += 1
		r.append([_hist[j][1], _hist[j][2]])
	_rig.rastro = r
	_rig.presa = f.alvo.pos if f.alvo else Vector3.INF
	_rig.falta = f.espera
	_rig.pose(dt)
	var agora: bool = f.alvo != null and f.espera > float(f.f["recarga"]) - 0.1
	if agora and not _soprou:
		_rig.blow(f.alvo.pos)
	_soprou = agora
