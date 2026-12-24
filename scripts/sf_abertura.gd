class_name SfAbertura
extends Node3D
## Abertura, com a partida parada, em dois planos: a Fortaleza ao pôr do sol com o nome do jogo; e o navio do jogador
## rompendo o mar de nuvens de baixo para cima, numa curva só, até a posição de largada e a câmera de jogo.
## Tudo é função do tempo, calculado a cada quadro: nada de passo fixo nem tremor ao acaso, que faziam a cena engasgar.
## Espaço, Enter ou Esc pulam.

const CORTE := 4.2
const SUBIDA := 6.6
const FREIO := CORTE + 3.2      ## quando entra o nome da ilha
const FIM := CORTE + SUBIDA
const MAR := -25.0               ## altura em que o casco aparece
var jogo: Node3D
var t := 0.0
var ilha: Dictionary                        ## a mais perto de onde o jogador nasce
var _livre := Transform3D()                 ## câmera de jogo simulada: a cena termina exatamente nela
var _tabela: Array[Vector3] = []            ## curva em passos de comprimento igual
var _compr := 0.0
var _v0 := 0.0
var _v1 := 20.0
var _lado := 1.0
var _onde := Vector3.ZERO
var _vel := Vector3.ZERO
var _toques := {}

func montar(j: Node3D) -> void:
	jogo = j
	var p: SfPartida = jogo.p
	var eu: SfNavio = jogo.eu
	_v1 = eu.andar
	var perto := INF
	for i: Dictionary in p.ilhas:
		var q: float = i["pos"].distance_to(eu.pos) - float(i["raio"])
		if q < perto and i["regiao"] != "reliquias":
			perto = q
			ilha = i
	ilha["n_baus"] = p.baus.filter(func(b: SfBau) -> bool: return Vector2(b.pos.x - ilha["pos"].x, b.pos.z - ilha["pos"].z).length() < float(ilha["raio"])).size()
	# a curva mais longa que não encosta em rocha
	var melhor := INF
	for l: float in [250.0, 190.0, 140.0, 90.0]:
		var c := _curva(l)
		var bate := 0.0
		for q: Vector3 in c:
			for x: Vector3 in [Vector3.ZERO, Vector3(12, 0, 0), Vector3(-12, 0, 0), Vector3(0, 14, 0), Vector3(0, 0, 12), Vector3(0, 0, -12)]:
				bate += float(p.rocha_em(q + x))
		if bate < melhor:
			melhor = bate
			_tabela = c
		if bate == 0.0:
			break
	_compr = 0.0
	for k in range(1, _tabela.size()):
		_compr += _tabela[k].distance_to(_tabela[k - 1])
	_v0 = maxf(2.0 * _compr / SUBIDA - _v1, _v1)
	var ruim := [0, 0]
	for s in 2:      # a câmera passa pelo lado mais livre
		for k in 14:
			ruim[s] += int(p.rocha_em(_camera_em(SUBIDA * k / 14.0, 1.0 if s == 0 else -1.0)))
	_lado = 1.0 if ruim[0] <= ruim[1] else -1.0
	_livre = Transform3D(Basis.IDENTITY, _no_tempo(0.0) - eu.frente() * 30.0 + Vector3(0, 16, 0))

func _curva(l: float) -> Array[Vector3]:
	var eu: SfNavio = jogo.eu
	var f := eu.frente()
	var a := eu.pos - f * l
	a.y = -130.0
	var h := eu.pos.y - a.y
	var b := a + f * l * 0.3 + Vector3(0, h * 0.35, 0)
	var c := eu.pos - f * l * 0.45
	var fino: Array[Vector3] = []
	for k in 241:
		fino.append(a.bezier_interpolate(b, c, eu.pos, k / 240.0))
	var soma: Array[float] = [0.0]
	for k in range(1, 241):
		soma.append(soma[-1] + fino[k].distance_to(fino[k - 1]))
	var o: Array[Vector3] = []
	var i := 0
	for k in 121:
		var quer := soma[-1] * k / 120.0
		while i < 239 and soma[i + 1] < quer:
			i += 1
		o.append(fino[i].lerp(fino[i + 1], clampf((quer - soma[i]) / maxf(soma[i + 1] - soma[i], 0.001), 0.0, 1.0)))
	return o

## Posição na curva: a velocidade cai em linha reta até a de largada, sem parada brusca.
func _no_tempo(s: float) -> Vector3:
	s = clampf(s, 0.0, SUBIDA)
	var x := (_v0 * s + (_v1 - _v0) * s * s / (2.0 * SUBIDA)) / maxf((_v0 + _v1) * 0.5 * SUBIDA, 0.01) * 120.0
	var i := clampi(int(x), 0, 119)
	return _tabela[i].lerp(_tabela[i + 1], clampf(x - i, 0.0, 1.0))

func plano() -> int:
	return 1 if t >= CORTE else 0

func escondido(n: SfNavio) -> bool:
	return plano() == 0 and n.equipe == jogo.eu.equipe

func escuro() -> float:
	return maxf(1.0 - clampf((t - 0.45) / 0.6, 0.0, 1.0), 1.0 - smoothstep(0.0, 0.3, absf(t - CORTE)))

func _uma_vez(k: String, quando: bool, f: Callable) -> void:
	if quando and not _toques.has(k):
		_toques[k] = true
		f.call()

## Devolve true quando acabou.
func passo(dt: float) -> bool:
	t += dt
	var som: SfSom = jogo.som
	var fx: SfFx = jogo.fx
	var eu: SfNavio = jogo.eu
	var s := t - CORTE
	jogo.mundo._forca = 0.5 if plano() == 0 else 0.12
	_onde = _no_tempo(s)
	_vel = (_no_tempo(s + 0.03) - _no_tempo(s - 0.03)) / (minf(s + 0.03, SUBIDA) - maxf(s - 0.03, 0.0)) if s > 0.0 and s < SUBIDA else eu.frente() * _v1
	if s > 0.0:
		eu.vel = _vel      # só para a câmera, o vento e a inclinação; as regras recalculam
	_uma_vez("ini", t > 0.05, func() -> void: som.tocar("tambor", -2.0, 0.7))
	_uma_vez("t2", t > 1.5, func() -> void: som.tocar("tambor", -4.0, 0.7))
	_uma_vez("t3", t > 2.9, func() -> void: som.tocar("tambor", -2.0, 0.7))
	_uma_vez("vem", s > 0.0, func() -> void: som.tocar("trovao0", -7.0, 0.7))
	_uma_vez("rompe", s > 0.0 and _onde.y > MAR, func() -> void:
		som.tocar("explosao", -5.0, 0.6)
		som.tocar("queda", -9.0, 0.8)
		var em := Vector3(_onde.x, 6.0, _onde.z)
		for k in 3:
			fx.puffs(em, 0, Color(1, 0.96, 0.93, 0.6), 16, 34.0 + k * 14.0, 2.4 + k * 0.4, 30.0 - k * 5.0, Vector3.UP, 28.0 + k * 26.0, 14.0))
	for k in 5:      # fiapos de nuvem que o casco arrasta
		_uma_vez("f%d" % k, s > 0.0 and _onde.y > MAR + 18.0 + k * 22.0, func() -> void: fx.puffs(_onde - _vel.normalized() * 8.0, 0, Color(1, 0.96, 0.93, 0.6), 7, 7.0, 1.6, 7.0, -_vel.normalized(), 50.0, 8.0))
	for k in 3:
		_uma_vez("c%d" % k, t > FIM - 3.0 + k, func() -> void: som.tocar("tambor", -4.0, 1.0 + k * 0.08))
	return t >= FIM

## Põe o navio (e o esquadrão, ao lado) no ponto da curva, com a proa para onde ele vai.
func posar(v: ShipView) -> void:
	if plano() == 0:
		return
	v.position += _onde - (jogo.eu as SfNavio).pos
	var sobe := atan2(_vel.y, Vector2(_vel.x, _vel.z).length())
	v.rotation.z = lerpf(sobe * 0.85, v.rotation.z, smoothstep(FIM - 1.6, FIM, t))

func _camera_em(s: float, lado: float) -> Vector3:
	var k := smoothstep(0.0, 1.0, s / SUBIDA)
	var dir: Vector3 = (-(jogo.eu as SfNavio).frente()).rotated(Vector3.UP, lerpf(1.9, 0.0, k) * lado)
	var em := _no_tempo(s) + dir * lerpf(72.0, 34.0, k) + Vector3(0, lerpf(10.0, 15.0, k), 0)
	em.y = 34.0 + 0.5 * (em.y - 34.0 + sqrt(pow(em.y - 34.0, 2.0) + 400.0))      # nunca dentro das nuvens, sem quina
	return em

func camera(cam: Camera3D, dt: float) -> void:
	var p: SfPartida = jogo.p
	if plano() == 0:
		var k := t / CORTE
		var c: Vector3 = p.ilhas[0]["pos"]
		var rf := float(p.ilhas[0]["raio"])
		var sol := -WorldBuilder.sun.global_basis.z
		var dir := Vector3(sol.x, 0, sol.z).normalized().rotated(Vector3.UP, 0.5 - k * 0.22)      # contra o sol, abrindo para o lado
		cam.position = c + dir * lerpf(p.raio_mapa * 0.7, rf * 2.7, 1.0 - pow(1.0 - k, 1.6))
		cam.position.y = lerpf(75.0, c.y + rf * 0.62, smoothstep(0.0, 1.0, k))
		for tenta in 6:
			if p.rocha_em(cam.position):
				cam.position.y += 25.0
		cam.look_at(c + Vector3(0, lerpf(70.0, rf * 0.24, k), 0))
		cam.fov = lerpf(74.0, 56.0, smoothstep(0.0, 1.0, k))
		cam.rotate_object_local(Vector3.BACK, lerpf(0.13, -0.03, k))
		return
	var s := t - CORTE
	cam.transform = _livre
	jogo._camera(dt)
	_livre = cam.transform
	var de := Transform3D(Basis.IDENTITY, _camera_em(s, _lado))
	var foco := _onde + _vel.normalized() * 6.0 + Vector3(0, 4.0, 0)
	foco.y = maxf(foco.y, -35.0)
	de = de.looking_at(foco, Vector3.UP)
	var k := smoothstep(SUBIDA * 0.5, SUBIDA - 0.15, s)
	cam.fov = lerpf(64.0, cam.fov, k)
	cam.transform = de.interpolate_with(_livre, k)
