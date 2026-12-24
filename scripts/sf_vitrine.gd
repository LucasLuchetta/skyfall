class_name SfVitrine
extends Node3D
## Cena viva atrás do menu: o navio escolhido navega em volta do castelo, com escolta ao longe. Trocar de navio manda o antigo embora.

const VEL := 9.0
var jogo: Node3D
var _c := Vector3.ZERO
var _r := 260.0
var _alt := 30.0
var _ang := 0.0
var _t := 0.0
var _frota: Array = []       ## [ShipView, atraso no círculo, desvio para fora, desvio de altura]
var _principal := {}         ## {v, classe, entra}
var _indo: Array = []        ## [ShipView, segundos]
var _dist := 40.0
var _vento: AudioStreamPlayer

func montar(j: Node3D, angulo: float = 3.9) -> void:
	jogo = j
	var p: SfPartida = j.p
	var ilha: Dictionary = p.ilhas[0]
	for i in p.ilhas:
		if i.get("modelo", "") == "fortaleza":
			ilha = i
	_c = ilha["pos"]
	_ang = angulo
	_alt = float(ilha.get("alt_menu", 34.0))
	_r = float(ilha["raio"]) + 95.0
	while _r < 600.0 and not _livre(p):      # volta inteira sem encostar em pedra
		_r += 15.0
	for e: Array in [["corveta", -0.42, -34.0, 20.0], ["junco", 0.62, 60.0, -10.0], ["fantasma", -0.95, 30.0, 8.0]]:
		_frota.append([_navio(e[0]), e[1], e[2], e[3]])
	_vento = AudioStreamPlayer.new()
	_vento.stream = load("res://assets/sons/vento.wav")
	_vento.volume_db = -17.0
	_vento.finished.connect(_vento.play)
	add_child(_vento)

func _livre(p: SfPartida) -> bool:
	for k in 90:
		var a := TAU * k / 90.0
		for d: float in [-16.0, 0.0, 16.0]:
			for h: float in [-14.0, 0.0, 16.0]:
				if p.rocha_em(_c + Vector3(cos(a) * (_r + d), _alt + h, sin(a) * (_r + d))):
					return false
	return true

func _navio(classe: String) -> ShipView:
	var s := ShipState.new(0, Vector3.ZERO, 0.0)
	s.set_hero(classe)
	s.base_speed = 30.0
	s.speed = 17.0
	var v := ShipView.new()
	add_child(v)
	v.setup(s)
	v._shadow.visible = false
	return v

func mostrar(classe: String, com_viagem: bool = true) -> void:
	if not _principal.is_empty():
		if com_viagem:
			_indo.append([_principal["v"], 0.0])
		else:
			(_principal["v"] as Node).queue_free()
	var v := _navio(classe)
	jogo.pintar(v)
	_principal = {"v": v, "classe": classe, "entra": 1.0 if com_viagem else 0.0}

func _por(v: ShipView, atraso: float, fora: float, alto: float, frente: float, dt: float, k: float) -> void:
	var a := _ang + atraso
	var f := Vector3(-sin(a), 0.0, cos(a))
	var s := v.state
	s.position = _c + Vector3(cos(a) * (_r + fora), _alt + alto + sin(_t * 0.7 + k) * 0.9, sin(a) * (_r + fora)) + f * frente
	s.prev_position = s.position
	s.heading = atan2(-f.z, f.x)
	s.prev_heading = s.heading
	v.sync(dt)
	v.rotation.x = sin(_t * 0.8 + k) * 0.05 + 0.03
	v.rotation.z = sin(_t * 0.6 + k * 2.0) * 0.03 + 0.02

func passo(dt: float, cam: Camera3D, lado: float) -> void:
	_t += dt
	_ang += VEL / _r * dt
	if SfSom.mudo == _vento.playing:
		_vento.playing = not SfSom.mudo
	for i in _frota.size():
		var q: Array = _frota[i]
		_por(q[0], q[1], q[2], q[3], 0.0, dt, i * 1.7 + 1.0)
	for i in range(_indo.size() - 1, -1, -1):
		var q: Array = _indo[i]
		q[1] += dt
		_por(q[0], 0.0, -8.0 * q[1], 5.0 * q[1] * q[1], 26.0 * q[1] * q[1] + 6.0 * q[1], dt, 0.0)
		if q[1] > 2.4:
			(q[0] as Node).queue_free()
			_indo.remove_at(i)
	if _principal.is_empty():
		return
	_principal["entra"] = maxf(0.0, _principal["entra"] - dt / 1.3)
	var e: float = _principal["entra"]
	var v: ShipView = _principal["v"]
	_por(v, 0.0, 0.0, -10.0 * e * e, -75.0 * e * e * e, dt, 0.0)
	_dist = lerpf(_dist, 20.0 + 13.0 * v.scale.x, 1.0 - exp(-3.0 * dt))
	# de fora do círculo e um pouco à frente: o castelo aparece atrás e o navio vem para o lado das opções
	var fora := Vector3(cos(_ang), 0.0, sin(_ang))
	var dir := fora.rotated(Vector3.UP, -0.62 + sin(_t * 0.11) * 0.2)
	var foco := _c + fora * _r + Vector3(0, _alt + 7.0, 0)
	cam.position = foco + dir * _dist + Vector3(0, 3.0 + sin(_t * 0.17) * 1.6, 0)
	cam.look_at(foco)
	cam.fov = 46.0
	cam.h_offset = lerpf(cam.h_offset, -_dist * lado, 1.0 - exp(-3.0 * dt))
	cam.v_offset = -_dist * 0.1
