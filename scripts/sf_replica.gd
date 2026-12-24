class_name SfReplica
extends RefCounted
## No computador do convidado: mantém uma SfPartida igual à de quem hospeda, para o desenho e o HUD lerem como sempre.
## Os outros aparecem um instante atrás, deslizando entre dois estados recebidos. O meu navio obedece na hora (previsão)
## e é corrigido sem tranco quando chega a posição verdadeira.

const E := preload("res://scripts/sf_transmissor.gd")
const REPETE := 8                ## ordens repetidas em cada pacote

var p: SfPartida
var rede: SfRede
var eu: SfNavio
var comecou := false             ## já chegou algum estado
var relogio := 0.0               ## passo que estou mostrando
var parado := 0.0               ## segundos sem notícia
var correcao := 0.0              ## metros da última correção (para medir)
var _estados: Array = []
var _evs: Array = []
var _num := 0                    ## número da minha última ordem
var _pend: Array = []            ## [número, bytes] ainda não cumpridas
var _novo := {}
var _folga := 4.0                ## passos de atraso que procuro manter
var _verdade := Vector3.ZERO
var _verdade_rumo := 0.0
var _erro := Vector3.ZERO
var _erro_rumo := 0.0
var _minhas := {}                ## balas minhas: aparecem assim que chegam

func _init(partida: SfPartida, r: SfRede, meu: SfNavio) -> void:
	p = partida
	p.replica = true
	rede = r
	eu = meu
	_verdade = eu.pos
	_verdade_rumo = eu.rumo
	rede.chegou.connect(_chegou)

func _chegou(marca: int, _l: int, b: PackedByteArray) -> void:
	if marca == SfRede.ESTADO:
		var e := _ler(b)
		if e.is_empty() or (not _estados.is_empty() and e["passo"] <= _estados[-1]["passo"]):
			return
		if not comecou:
			comecou = true
			relogio = e["passo"] - _folga
		_estados.append(e)
		parado = 0.0
		if _estados.size() > 40:
			_estados.pop_front()
		_novo = e
	elif marca == SfRede.EVENTOS:
		var m: Variant = bytes_to_var(b)
		if not m is Array or m.size() != 2 or not m[0] is int or not m[1] is Array:
			return
		for e: Variant in m[1]:
			if not e is Array or e.is_empty() or not e[0] is int:
				continue
			if _ja(e):
				_viver(e)
			elif _evs.size() < 5000:
				_evs.append([m[0], e])

func _ler(b: PackedByteArray) -> Dictionary:
	if b.size() != 4 + 36 + 1 + p.navios.size() * 21 + p.feras.size() * 13 + 4 + 36 + (E.MEUS.size() + E.ESPERAS.size()) * 4 + 4:
		return {}
	var s := StreamPeerBuffer.new()
	s.data_array = b
	var e := {"passo": s.get_u32(), "ceu": [], "navios": [], "feras": [], "eu": []}
	for i in 9:
		e["ceu"].append(s.get_float())
	e["fase"] = s.get_u8()
	for n in p.navios:
		var x := [s.get_u8(), E.ler_pos(s)]
		x.append(Vector3(s.get_16(), s.get_16(), s.get_16()) / 150.0)
		x.append(s.get_16() / 150.0)
		x.append(s.get_16() / 32000.0 * PI)
		x.append(s.get_8() / 127.0)
		x.append(s.get_u16())
		x.append(s.get_u8())
		e["navios"].append(x)
	for f in p.feras:
		e["feras"].append([s.get_u8(), E.ler_pos(s), s.get_16() / 32000.0 * PI, s.get_u16(), s.get_u8(), s.get_u8() / 20.0])
	e["feita"] = s.get_u32()
	for i in 9 + E.MEUS.size() + E.ESPERAS.size():
		e["eu"].append(s.get_float())
	e["bau"] = s.get_u32()
	return e

func _quem(i: Variant) -> Variant:
	return p._todos_l[i] if i is int and i >= 0 and i < p._todos_l.size() else null

func _navio(i: Variant) -> SfNavio:
	return _quem(i) as SfNavio

func passo(o: SfComando, dt: float) -> void:
	_num += 1
	_pend.append([_num, E.empacotar(o, p)])
	if _pend.size() > 90:
		_pend.pop_front()
	var ult := _pend.slice(-REPETE)
	var b := PackedByteArray()
	b.resize(5)
	b.encode_u32(0, _num)
	b[4] = ult.size()
	for x: Array in ult:
		b.append_array(x[1])
	rede.mandar(0, SfRede.ORDENS, b, false)
	if not comecou:
		return
	parado += dt
	if p.fim:
		parado = 0.0
	# relógio: corre um pouco mais ou menos para manter a folga
	var sobra: float = _estados[-1]["passo"] - relogio
	if sobra < 0.5:
		_folga = minf(_folga + 0.25, 12.0)
	else:
		_folga = maxf(4.0, _folga - 0.003)
	if absf(sobra - _folga) > 30.0:
		relogio = _estados[-1]["passo"] - _folga
	else:
		relogio += 1.0 + clampf((sobra - _folga) * 0.04, -0.25, 0.25)
	while _estados.size() > 2 and _estados[1]["passo"] <= relogio:
		_estados.pop_front()
	_mostrar(dt)
	while not _evs.is_empty() and _evs[0][0] <= relogio:
		_viver(_evs.pop_front()[1])
	if eu.vivo:
		_meu(o, dt)
	_voar(dt)
	p._cair(dt)
	if not eu.oferta.is_empty():
		eu.oferta["t"] -= dt

func _mostrar(dt: float) -> void:
	var a: Dictionary = _estados[0]
	var b: Dictionary = _estados[1] if _estados.size() > 1 else a
	var vao := maxf(1.0, b["passo"] - a["passo"])
	var u := clampf((relogio - a["passo"]) / vao, 0.0, 1.0)
	var alem := clampf(relogio - b["passo"], 0.0, 8.0) * dt      # faltou notícia: segue reto por um instante
	var c := func(i: int) -> float: return lerpf(a["ceu"][i], b["ceu"][i], u)
	p.t = c.call(0)
	p.olho = Vector2(c.call(1), c.call(2))
	p.olho_raio = c.call(3)
	p.prox_olho = Vector2(a["ceu"][4], a["ceu"][5])
	p.fase_t = a["ceu"][6]
	p.chao = c.call(7)
	p.teto = c.call(8)
	p.fase = a["fase"] & 127
	p.fechando = a["fase"] > 127
	for i in p.navios.size():
		var n := p.navios[i]
		if n == eu or not n.vivo:
			continue
		var x: Array = a["navios"][i]
		var y: Array = b["navios"][i]
		n.ant = n.pos
		n.rumo_ant = n.rumo
		n.pos = (x[1] as Vector3).lerp(y[1], u) + y[2] * alem
		n.vel = (x[2] as Vector3).lerp(y[2], u)
		n.andar = lerpf(x[3], y[3], u)
		n.rumo = lerp_angle(x[4], y[4], u)
		n.giro = lerpf(x[5], y[5], u) * n.giro_max
		n.casco = maxf(1.0, y[6])
		n.alvo = _quem(y[7])
		var m: int = y[0]
		n.lento_t = 0.2 if m & 2 else 0.0
		n.impulso_t = 0.2 if m & 4 else 0.0
		n.escudo = 200.0 if m & 8 else 0.0
		n.escudo_t = 0.2 if m & 8 else 0.0
		n.guarda_t = 0.2 if m & 16 else 0.0
		n.oculto_t = 0.2 if m & 32 else 0.0
		n.fora_combate = 0.0 if m & 64 else 99.0
	for i in p.feras.size():
		var f := p.feras[i]
		if not f.vivo:
			continue
		var x: Array = a["feras"][i]
		var y: Array = b["feras"][i]
		f.ant = f.pos
		f.rumo_ant = f.rumo
		f.pos = (x[1] as Vector3).lerp(y[1], u)
		f.vel = (y[1] - x[1]) / (vao * dt) if vao > 0.0 and a != b else f.vel
		f.rumo = lerp_angle(x[2], y[2], u)
		f.casco = maxf(1.0, y[3])
		f.alvo = _navio(y[4])
		f.espera = lerpf(x[5], y[5], u) if y[5] <= x[5] else y[5]

func _meu(o: SfComando, dt: float) -> void:
	var visto := eu.pos
	var visto_rumo := eu.rumo
	eu.pos = _verdade
	eu.rumo = _verdade_rumo
	if not _novo.is_empty():
		var antes := _verdade
		var antes_rumo := _verdade_rumo
		var v: Array = _novo["eu"]
		eu.pos = Vector3(v[0], v[1], v[2])
		eu.puxao = Vector3(v[3], v[4], v[5])
		eu.vento = Vector3(v[6], v[7], v[8])
		var i := 9
		for k: String in E.MEUS:
			eu.set(k, v[i])
			i += 1
		for k: String in E.ESPERAS:
			eu.espera[k] = v[i]
			i += 1
		eu.bau = null
		for b in p.baus:
			if b.id == _novo["bau"]:
				eu.bau = b
		while not _pend.is_empty() and _pend[0][0] <= _novo["feita"]:
			_pend.pop_front()
		for x: Array in _pend:      # refaz o que ele ainda não tinha visto
			if x[0] < _num:
				p.prever(eu, E.abrir(x[1], p), dt)
		_novo = {}
		_erro += antes - eu.pos
		_erro_rumo = wrapf(_erro_rumo + antes_rumo - eu.rumo, -PI, PI)
		correcao = (antes - eu.pos).length()
		if _erro.length() > 30.0:
			_erro = Vector3.ZERO
			_erro_rumo = 0.0
	p.prever(eu, o, dt)
	_verdade = eu.pos
	_verdade_rumo = eu.rumo
	_erro *= 0.86
	_erro_rumo *= 0.86
	eu.pos += _erro
	eu.rumo += _erro_rumo
	eu.ant = visto
	eu.rumo_ant = visto_rumo

func _voar(dt: float) -> void:
	for i in range(p.balas.size() - 1, -1, -1):
		var b := p.balas[i]
		b["vida"] -= dt
		if b["vida"] < -1.0:      # o fim dela se perdeu
			p.balas.remove_at(i)
			_minhas.erase(b["id"])
			p.bala_sumiu.emit(b)
			continue
		if b["guia"] > 0.0 and b["alvo"] != null and b["alvo"].vivo:
			var v: Vector3 = b["vel"]
			b["vel"] = v.normalized().lerp((b["alvo"].pos - b["pos"]).normalized(), clampf(b["guia"] * dt, 0.0, 1.0)).normalized() * v.length()
		var some: Vector3 = b["desvio"] * minf(1.0, 4.0 * dt)
		b["desvio"] -= some
		b["pos"] += b["vel"] * dt - some

## Acontecimentos meus aparecem na hora; os dos outros esperam o relógio, para casar com a posição deles.
func _ja(e: Array) -> bool:
	var meu := p._todos_l.find(eu)
	match e[0]:
		E.ATIROU: return e.size() == 12 and e[4] == meu
		E.SUMIU: return e.size() == 2 and _minhas.has(e[1])
		E.ACERTOU: return e.size() == 6 and (e[5] == meu or e[1] == meu)
		E.PODER, E.EQUIPOU, E.DESMANCHOU, E.BATIDA: return e.size() > 2 and e[1] == meu
		E.ABERTO: return e.size() > 2 and e[2] == meu
		E.FICHA: return true
	return false

const TAM := {E.ATIROU: 12, E.SUMIU: 2, E.ACERTOU: 6, E.AFUNDOU: 4, E.FERA: 3, E.PODER: 4, E.BAU: 6, E.ABERTO: 5, E.EQUIPOU: 4, E.DESMANCHOU: 5, E.BATIDA: 3, E.AVISO: 3, E.RAIO_AVISO: 2, E.RAIO: 2, E.ACABOU: 3, E.FICHA: 3, E.MINAS: 2}
func _viver(e: Array) -> void:
	if e.size() != TAM.get(e[0], -1):
		return
	var n: SfNavio
	match e[0]:
		E.ATIROU:
			var de: Variant = _quem(e[4])
			if de == null:
				return
			var b := {"id": e[1], "pos": e[2], "vel": e[3], "de": de, "equipe": de.equipe, "estilo": e[5], "tam": e[6], "puxa": e[7], "guia": e[8], "alvo": _quem(e[9]), "ordem": e[10], "vida": e[11], "desvio": Vector3.ZERO}
			if de == eu:      # sai da boca do meu canhão onde o vejo e vai para o caminho verdadeiro
				_minhas[e[1]] = true
				if not _estados.is_empty():
					var la: Vector3 = _estados[-1]["navios"][p.navios.find(eu)][1]
					b["desvio"] = (eu.pos - la).limit_length(25.0)
					b["pos"] += b["desvio"]
			p.balas.append(b)
			p.atirou.emit(b)
		E.SUMIU:
			_minhas.erase(e[1])
			for i in p.balas.size():
				if p.balas[i]["id"] == e[1]:
					var b := p.balas[i]
					p.balas.remove_at(i)
					p.bala_sumiu.emit(b)
					break
		E.ACERTOU: p.acertou.emit(_quem(e[1]), e[2], e[3], e[4], _navio(e[5]))
		E.AFUNDOU:
			n = _navio(e[1])
			if n and n.vivo:
				n.vivo = false
				n.casco = 0.0
				n.vel = Vector3.ZERO
				n.lugar_final = e[3]
				for m in p.navios:
					if m.equipe == n.equipe and not m.vivo:
						m.lugar_final = n.lugar_final
				p.afundou.emit(n, _navio(e[2]))
		E.FERA:
			var f := _quem(e[1]) as SfFera
			if f:
				f.vivo = false
				f.casco = 0.0
				p.fera_caiu.emit(f, _navio(e[2]))
		E.PODER:
			n = _navio(e[1])
			var x := {}
			if e[3].has("alvo"):
				x["alvo"] = _navio(e[3]["alvo"])
			if e[3].has("presos"):
				x["presos"] = (e[3]["presos"] as Array).map(_navio).filter(func(m: SfNavio) -> bool: return m != null)
			if e[3].get("vel") is Vector3:
				x["vel"] = e[3]["vel"]
			if n:
				p.habilidade.emit(n, str(e[2]), x)
		E.BAU:
			var b := SfBau.new()
			b.id = e[1]
			b.pos = e[2]
			b.grau = clampi(e[3], 1, 3)
			b.tipo = e[4]
			b.chega = e[5]
			p.baus.append(b)
			p.bau_novo.emit(b)
		E.ABERTO:
			n = _navio(e[2])
			for b in p.baus:
				if b.id == e[1] and n:
					b.aberto = true
					b.kit = e[4]
					p.baus.erase(b)
					p.bau_aberto.emit(b, n, e[3], [])
					break
		E.EQUIPOU:
			n = _navio(e[1])
			if n:
				n.mudou = e[3]
				p.equipou.emit(n, e[2])
		E.DESMANCHOU:
			n = _navio(e[1])
			if n:
				p.desmanchou.emit(n, e[2], e[3], e[4])
		E.BATIDA:
			n = _navio(e[1])
			if n:
				p.batida.emit(n, e[2])
		E.AVISO:
			p.aviso.emit(str(e[1]), _navio(e[2]))
		E.RAIO_AVISO: p.raio_aviso.emit(e[1])
		E.RAIO: p.raio_caiu.emit(e[1])
		E.ACABOU:
			for i in mini(p.navios.size(), e[2].size()):
				p.navios[i].lugar_final = e[2][i]
			p.fim = true
			p.equipe_vencedora = e[1]
			p.acabou.emit(e[1])
		E.FICHA:
			n = _navio(e[1])
			if n:
				_ficha(n, e[2])
		E.MINAS:
			p.minas.clear()
			for m: Array in e[1]:
				p.minas.append({"id": m[0], "pos": m[1]})

func _ficha(n: SfNavio, f: Dictionary) -> void:
	for k: String in ["armas", "graus", "pecas", "melhorias", "sucata", "kits", "abates", "baus", "dragoes", "ofertas"]:
		if typeof(f.get(k)) != typeof(n.get(k)):
			return
	for a: String in f["armas"].values():
		if a != "" and not p.d["armas"].has(a):
			return
	for a: String in f["pecas"].values():
		if not p.d["pecas"].has(a):
			return
	for k: String in ["armas", "graus", "pecas", "melhorias", "sucata", "kits", "abates", "baus", "dragoes", "ofertas"]:
		n.set(k, f[k])
	n.dano_feito = f["dano"]
	n.oferta = f["oferta"]
	var c := n.casco
	n.somar()
	n.casco = minf(c, n.casco_max)
