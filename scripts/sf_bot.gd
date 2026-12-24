class_name SfBot
extends RefCounted
## Capitão artificial. Só lê a partida e devolve o mesmo SfComando que o teclado.
## Decide poucas vezes por segundo: foge da tempestade, saqueia, briga quando vale a pena.

var n: SfNavio
var p: SfPartida
var rng := RandomNumberGenerator.new()
var pensa := 0.0
var destino := Vector3.ZERO
var meta := "saque"
var inimigo: Variant = null
var lado := 1.0
var coragem := 1.0
var _bau: SfBau = null
var _preso_t := 0.0
var _onde := Vector3.ZERO
var _caca := 0.0       ## segundos correndo atrás sem alcançar
var _larga := 0.0
var _foge_ate := -99.0
var _solta := 0.7
var motivo := ""       ## por que mudou de altura (só para medir)
var _alt := -999.0     ## altura escolhida na briga
var _alt_t := 0.0
var _sentido := 0.0    ## para onde ia na vertical, e quando
var _sentido_t := -99.0
var faixa := Vector2(0, 600)
var _perto: Array = []        ## ilhas em volta, refeito a cada decisão

func _init(partida: SfPartida, navio: SfNavio, semente: int) -> void:
	p = partida
	n = navio
	rng.seed = semente
	coragem = rng.randf_range(0.75, 1.25)
	lado = 1.0 if rng.randf() < 0.5 else -1.0
	pensa = rng.randf() * 0.5

func _forca(s: Variant) -> float:
	if s is SfFera:
		return s.casco * 0.0011 * (1.0 if s.tipo == "dragao" else 0.8)
	return s.casco / 1000.0 * s.dano_k * (1.0 + 0.12 * s.pecas.size())

func _decidir() -> void:
	_perto = p.ilhas.filter(func(i: Dictionary) -> bool: return Vector2(i["pos"].x - n.pos.x, i["pos"].z - n.pos.z).length() < float(i["raio"]) + 140.0)
	var visao := float(p.d["bots"]["visao"])
	var aliados := 0.0
	var lider: SfNavio = null
	for m in p.navios:
		if m.vivo and m.equipe == n.equipe:
			if m != n and m.pos.distance_to(n.pos) < 130.0:
				aliados += _forca(m) * 0.8
			if lider == null:
				lider = m
	inimigo = null
	var melhor := INF
	var ameaca := 0.0
	for m in p.navios:
		if m.vivo and m.equipe != n.equipe and m.oculto_t <= 0.0:
			var q := m.pos.distance_to(n.pos)
			if q < visao:
				var peso := q * (0.5 + m.fracao()) * (0.6 if m == n.ultimo_agressor and n.fora_combate < 4.0 else 1.0)
				if q < 120.0:
					ameaca += _forca(m)
				if peso < melhor:
					melhor = peso
					inimigo = m
	var olho := Vector3(p.olho.x, n.pos.y, p.olho.y)
	var alvo_olho := Vector3(p.prox_olho.x, n.pos.y, p.prox_olho.y)
	var ao_olho := Vector2(n.pos.x, n.pos.z).distance_to(p.olho)
	var ao_prox := Vector2(n.pos.x, n.pos.z).distance_to(p.prox_olho)
	var falta := p.fase_t if p.fechando else p.fase_t + 12.0
	faixa = p.faixa_prox() if p.fechando or p.fase_t < 30.0 else Vector2(p.chao, p.teto)
	if ao_olho > p.olho_raio - 14.0 or (ao_prox > p.prox_raio() and (ao_prox - p.prox_raio()) / n.vel_max + 8.0 > falta):
		meta = "abrigo"
		destino = alvo_olho if ao_olho < p.olho_raio else olho.lerp(alvo_olho, 0.5)
		return
	var minha := _forca(n) + aliados
	var ferido := n.fracao() < float(p.d["bots"]["foge"])
	if inimigo and ferido and ameaca > _forca(n) * 0.6 and p.vivos() > 2 and (p.t < _foge_ate or p.t > _foge_ate + 20.0):
		if p.t > _foge_ate:      # tenta escapar uma vez; se não der, vira e luta
			_foge_ate = p.t + float(p.d["bots"]["foge_seg"])
		meta = "fuga"
		var foge: Vector3 = (n.pos - inimigo.pos).normalized() * 130.0 + (alvo_olho - n.pos).normalized() * 40.0
		foge.y *= 0.25      # foge para longe, não para cima
		destino = n.pos + foge
		return
	var perto_fim := p.fase >= 2
	# perseguição que não rende: larga por um tempo e volta a equipar
	if _caca > 16.0 and not perto_fim:
		_caca = 0.0
		_larga = p.t + 14.0
	# quem leva tiro encara, a não ser que esteja em grande desvantagem
	if inimigo and n.fora_combate < 6.0 and n.ultimo_agressor == inimigo and minha * coragem > ameaca * 0.45:
		meta = "briga"
		return
	if inimigo and (minha * coragem > ameaca * (0.95 if p.fase >= 1 else 1.25) or perto_fim) and (p.t > _larga or n.fora_combate < 1.5):
		# no começo, equipar vale mais que brigar: só responde a quem está em cima ou já atirou
		if p.t > float(p.d["bots"]["calma"]) * coragem * p.ritmo or n.pos.distance_to(inimigo.pos) < 45.0 / p.ritmo or (n.fora_combate < 4.0 and n.ultimo_agressor == inimigo):
			meta = "briga"
			return
	if lider and lider != n and lider.pos.distance_to(n.pos) > 95.0:
		meta = "seguir"
		destino = lider.pos + Vector3(lado * 28.0, 6, lado * 20.0)
		return
	var antes := _bau
	_bau = null
	var custo := INF
	for b in p.baus:
		if Vector2(b.pos.x, b.pos.z).distance_to(p.prox_olho) > p.prox_raio() + 60.0 and p.fase_t < 45.0:
			continue
		if p.fora(b.pos) or b.pos.y + 12.0 < faixa.x + 6.0:
			continue
		var q := (Vector2(b.pos.x - n.pos.x, b.pos.z - n.pos.z).length() + absf(b.pos.y - n.pos.y) * 2.2) * (0.55 if b.grau == 3 else 1.0)
		if b.grau == 3 and b.tipo == "ilha" and minha < 1.5:
			q += 500.0      # dragão: só quem está forte
		for m in p.navios:      # aliado mais perto fica com o baú
			if m != n and m.vivo and m.equipe == n.equipe and m.pos.distance_to(b.pos) < b.pos.distance_to(n.pos):
				q += 60.0
			elif m.vivo and m.equipe != n.equipe and m.oculto_t <= 0.0 and m.pos.distance_to(b.pos) < minf(90.0, b.pos.distance_to(n.pos)):
				q += 130.0      # rival chegou antes: procura outro
		if b == antes:      # escolheu, vai até o fim: trocar de baú toda hora era um sobe e desce sem sentido
			q = q * 0.6 - 40.0
		if q < custo:
			custo = q
			_bau = b
	if _bau:
		meta = "saque"
		destino = _bau.pos + Vector3(0, 12, 0)
		return
	meta = "ronda"
	if n.pos.distance_to(destino) < 40.0 or p.fora(destino):
		var a := rng.randf() * TAU
		var r := p.prox_raio() * 0.6
		destino = Vector3(p.prox_olho.x + cos(a) * r, clampf(n.pos.y + rng.randf_range(-50.0, 50.0), maxf(faixa.x, p.alt_max * 0.2), faixa.y * 0.9), p.prox_olho.y + sin(a) * r)

func ordem(dt: float) -> SfComando:
	var o := SfComando.new()
	if not n.vivo:
		return o
	pensa -= dt
	if pensa <= 0.0:
		pensa = float(p.d["bots"]["reacao"]) * rng.randf_range(0.8, 1.3)
		_decidir()
	if not n.oferta.is_empty() and (int(n.oferta["grau"]) > n.grau_de(n.oferta) or n.oferta["tipo"] == "arma" and rng.randf() < 0.01):
		o.pegar = true
	for k: String in ["casco", "arma", "motor"]:
		var c := n.custo(k)
		if c > 0 and n.sucata >= c:
			o.melhorar = k
			break
	if n.kits > 0 and n.fora_combate > 3.0 and n.fracao() < 0.7 and n.kit_t <= 0.0:
		o.kit = true
	var ir := destino
	var vel := 1.0
	var briga: bool = meta == "briga" and inimigo != null and inimigo.vivo
	if briga:
		_caca = _caca + dt if n.pos.distance_to(inimigo.pos) > n.alcance("bordo") * 0.9 else maxf(0.0, _caca - dt)
		var v: Vector3 = inimigo.pos - n.pos
		var q := v.length()
		var alc := n.alcance("bordo") * 0.55
		var lateral := Vector3(-v.z, 0, v.x).normalized() * lado
		if q > n.alcance("bordo") * 0.98:
			ir = inimigo.pos + inimigo.vel * 1.2 + Vector3(0, 6, 0)
		else:      # dá a volta mostrando o costado
			ir = n.pos + lateral * 40.0 + v.normalized() * clampf(q - alc, -26.0, 26.0)
			vel = 0.85
		# escolhe uma altura e fica nela: só troca se o rival se afastar mais de 30 m, e no máximo a cada 7 s
		if absf(_alt - n.pos.y) > 60.0:
			_alt = n.pos.y
		if p.t > _alt_t and absf(inimigo.pos.y - _alt) > 30.0:
			_alt = (n.pos.y + inimigo.pos.y) * 0.5      # meio do caminho: indo até o rival, os dois trocavam de lugar sem parar
			_alt_t = p.t + 7.0
		ir.y = _alt
		if n.alvo != inimigo and n.alvo is SfFera and p.alvo_valido(n, inimigo):
			o.trocar_alvo = true
	o.fogo = n.alvo != null and (meta != "saque" or n.alvo is SfFera or n.fora_combate < 4.0 or p.t > float(p.d["bots"]["calma"]))
	# segura até a mira firmar e solta; cada tiro com uma paciência
	var da: bool = n.alvo != null and (p.pode_atirar(n, p.bateria(n, n.alvo)) or p.pode_atirar(n, "proa"))
	if n.firme_t > float(p.d["tiro"]["cansa_seg"]):      # cansou sem conseguir atirar: solta e recomeça
		o.fogo = false
	elif n.carga >= _solta and da:
		o.fogo = false
		_solta = 1.0 if rng.randf() < 0.2 else rng.randf_range(0.5, 0.98)
	_habilidades(o, briga)
	_pilotar(o, ir, vel, dt)
	if meta == "saque" and _bau and not _bau.aberto:
		var q := n.pos.distance_to(_bau.pos)
		if q < 24.0:
			o.frente = 0.0
		elif q < 60.0:
			o.frente = minf(o.frente, 0.5)
	return o

func _habilidades(o: SfComando, briga: bool) -> void:
	var q: float = n.pos.distance_to(inimigo.pos) if inimigo else INF
	match n.classe:
		"corveta":
			o.h1 = (briga and q > 70.0 and q < 160.0) or meta == "fuga" or (meta == "abrigo" and p.fora(n.pos))
			o.h2 = meta == "fuga" or (briga and n.fracao() < 0.5 and n.fora_combate < 1.0)
			o.h3 = briga and q < n.alcance("bordo") * 0.9
		"galeao":
			o.h1 = n.fracao() < 0.72
			o.h2 = briga and q > 30.0 and q < 85.0
			o.h3 = briga and q < 75.0 and n.fora_combate < 1.0 and n.fracao() < 0.75
		"junco":
			o.h1 = briga and q < 115.0
			o.h2 = (briga or meta == "fuga") and q < 55.0
			o.h3 = briga and q < 150.0
		"fantasma":
			o.h1 = (briga and q > 55.0 and q < 110.0) or meta == "fuga"
			o.h2 = briga and q < 70.0 and n.fracao() < 0.9
			o.h3 = briga and q < 60.0

func _pilotar(o: SfComando, ir: Vector3, vel: float, dt: float) -> void:
	# preso numa pedra: sobe e gira
	if n.pos.distance_to(_onde) > 6.0:
		_onde = n.pos
		_preso_t = 0.0
	else:
		_preso_t += dt
	var v := ir - n.pos
	var ang := wrapf(atan2(-v.z, v.x) - n.rumo, -PI, PI)
	o.giro = clampf(-ang * 2.2, -1.0, 1.0)
	o.frente = vel * (1.0 if absf(ang) < 1.2 else 0.45)
	var y := ir.y
	for i: Dictionary in _perto:
		var c: Vector3 = i["pos"]
		var q := Vector2(c.x - n.pos.x, c.z - n.pos.z)
		var r: float = i["raio"]
		if q.length() > r + 110.0:
			continue
		var f := Vector2(n.frente().x, n.frente().z)
		var ao_longo := q.dot(f)
		for t_: Array in i.get("torres", []):      # desvia das torres
			var qt := Vector2(t_[0].x - n.pos.x, t_[0].z - n.pos.z)
			var lado_ := qt.cross(f)
			if n.pos.y > c.y and n.pos.y < t_[2] + 5.0 and qt.dot(f) > 0.0 and qt.length() < t_[1] + 45.0 and absf(lado_) < t_[1] + n.raio + 5.0:
				o.giro = 1.0 if lado_ >= 0.0 else -1.0
				o.frente = minf(o.frente, 0.6)
		var desvio := absf(q.cross(f))
		var alto := c.y + (float(i["pico"]) if i["pico"] > 0.0 else 0.0)
		var no_topo := _bau != null and meta == "saque" and Vector2(_bau.pos.x - c.x, _bau.pos.z - c.z).length() < r
		if ao_longo < -r * 0.5 or desvio > r + 9.0 or n.pos.y > alto + 14.0 or n.pos.y < c.y - float(i["fundo"]) - 14.0:
			continue
		if no_topo or i["pico"] <= 0.0:
			y = maxf(y, c.y + 14.0)
			if n.pos.y < c.y + 7.0 and q.length() < r + 48.0 and ao_longo > 0.0:
				o.frente = -0.3 if q.length() < r + 22.0 else 0.0      # espera subir antes de passar por cima
		else:      # montanha no caminho: contorna
			var fora := signf(q.cross(f))
			o.giro = (1.0 if fora == 0.0 else fora) if ao_longo > 0.0 else o.giro
			y = maxf(y, c.y + 14.0)
		if no_topo and i["pico"] > 0.0 and n.pos.y < alto:      # em volta do pico, até o baú
			var rp: float = r * float(i["pico_k"]) + n.raio + 8.0
			if desvio < rp and ao_longo > 0.0 and ao_longo < Vector2(ir.x - n.pos.x, ir.z - n.pos.z).length():
				o.giro = 1.0 if q.cross(f) > 0.0 else -1.0
	for m in p.navios:      # não encosta em outro casco
		if m == n or not m.vivo:
			continue
		var w: Vector3 = m.pos - n.pos
		if absf(w.y) < 14.0 and Vector2(w.x, w.z).length() < 24.0:
			var de_lado := w.dot(n.direita())
			if w.dot(n.frente()) > 0.0:
				o.giro = -1.0 if de_lado > 0.0 else 1.0
				o.frente = minf(o.frente, 0.6)
	y = clampf(y, maxf(faixa.x + 12.0, 24.0), maxf(faixa.y - 10.0, 30.0))
	if _preso_t > 5.0 and meta != "saque":
		y = n.pos.y + 60.0
		o.frente = -1.0 if fmod(_preso_t, 6.0) < 3.0 else 1.0
	motivo = "ilha" if absf(y - ir.y) > 1.0 else "rival"
	# freia antes de chegar: sem isso passava do ponto e ficava subindo e descendo
	var dy := y - n.pos.y
	var freio := sqrt(1.2 * float(p.d["navio"]["subida_acel"]) * maxf(absf(dy) - 2.0, 0.0))
	o.subir = signf(dy) * minf(1.0, freio / n.subida)
	# não inverte logo depois de subir ou descer: nivela e espera. Rocha e tempestade passam na frente
	if absf(n.subir) > 3.0:
		_sentido = signf(n.subir)
		_sentido_t = p.t
	if o.subir * _sentido < 0.0 and p.t < _sentido_t + 6.0 and motivo != "ilha" and meta != "abrigo":
		o.subir = 0.0
