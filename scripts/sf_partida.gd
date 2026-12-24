class_name SfPartida
extends RefCounted
## A partida inteira do Skyfall, sem nada de desenho. Mesma semente e mesmos comandos dão o mesmo resultado
## (pronta para a rede): nada aqui usa randf global nem depende de quem está olhando.

signal atirou(b: Dictionary)
signal bala_sumiu(b: Dictionary)
signal acertou(alvo: Variant, onde: Vector3, dano: float, estilo: int, de: SfNavio)
signal afundou(n: SfNavio, por: SfNavio)
signal fera_caiu(f: SfFera, por: SfNavio)
signal habilidade(n: SfNavio, id: String, info: Dictionary)
signal bau_novo(b: SfBau)
signal bau_aberto(b: SfBau, n: SfNavio, sucata: int, itens: Array)
signal equipou(n: SfNavio, item: Dictionary)
signal desmanchou(n: SfNavio, item: Dictionary, sucata: int, pior: bool)
signal batida(n: SfNavio, forca: float)
signal aviso(texto: String, de: SfNavio)
signal raio_aviso(onde: Vector3)
signal raio_caiu(onde: Vector3)
signal acabou(equipe: int)

const NOMES := ["Barba Ruiva", "Olho de Vidro", "Dona Maré", "Perna de Pau", "Capitã Coral", "Velho Trovão", "Maria Vento", "João Âncora", "Zé Tormenta", "Rosa Náutica", "Mão de Gancho", "Tia Procela", "Conde Bruma", "Lia Faísca", "Dente de Ouro", "Nina Bússola", "Mestre Quilha", "Dona Procela", "Tuca Canhão", "Ivo Neblina", "Bento Farol", "Cora Vendaval", "Gil Maresia", "Iara Trovoada", "Velha Gaivota", "Rui Cordame", "Zeca Pólvora"]

var d: Dictionary = SfDados.d
var rng := RandomNumberGenerator.new()
var t := 0.0
var navios: Array[SfNavio] = []
var feras: Array[SfFera] = []
var ilhas: Array[Dictionary] = []      ## {pos, raio, fundo, semente, central}
var baus: Array[SfBau] = []
var balas: Array[Dictionary] = []
var minas: Array[Dictionary] = []
var fila: Array[Dictionary] = []       ## foguetes que ainda vão sair
var dragoes: Array[Dictionary] = []    ## Dragões de Fogo voando: {pos, vel, vida, de, h, ja}
var _sem_carga := false                ## dano de especial não enche especial
var mapa: Dictionary
var raio_mapa := 1000.0
var alt_max := 600.0
var ritmo := 1.0                       ## mapa maior, fases mais longas
var tam_equipe := 1
var fim := false
var equipe_vencedora := -1

# tempestade
var olho := Vector2.ZERO
var olho_raio := 0.0
var chao := 0.0                        ## a tempestade também fecha por baixo e por cima
var teto := 600.0
var _de_chao := 0.0
var _de_teto := 0.0
var raios: Array[Dictionary] = []
var _raio_t := 4.0
var _todos_l: Array = []
var fase := 0
var fase_t := 0.0
var fechando := false
var prox_olho := Vector2.ZERO
var _de_olho := Vector2.ZERO
var _de_raio := 0.0
var _carga_i := 0
var _id := 0
var _pecas_por_grau := {1: [], 2: [], 3: []}

func _novo_id() -> int:
	_id += 1
	return _id

## gente: quem joga de verdade, [{nome, classe, equipe}]. Os outros lugares são de bots.
func _init(semente: int, equipe_de: int, classe_jogador: String = "", nome_mapa: String = "prototipo", gente: Array = []) -> void:
	rng.seed = semente
	mapa = d["mapas"][nome_mapa]
	alt_max = float(mapa["alt_max"])
	teto = alt_max
	ritmo = float(mapa["tempo"])
	tam_equipe = equipe_de
	raio_mapa = float(mapa["raio"])
	for k: String in d["pecas"]:
		(_pecas_por_grau[int(d["pecas"][k]["grau"])] as Array).append(k)
	_fazer_ilhas()
	if gente.is_empty() and classe_jogador != "":
		gente = [{"nome": "Você", "classe": classe_jogador, "equipe": 0}]
	_fazer_navios(gente)
	_todos_l.append_array(navios)
	_todos_l.append_array(feras)
	olho_raio = raio_mapa * 1.08
	_preparar_fase()

# ---------------- mapa ----------------
## Quatro regiões em cruz e uma fortaleza no meio. As diagonais ficam livres: são os corredores de céu aberto,
## por onde passam as correntes de vento.
func _fazer_ilhas() -> void:
	for nome: String in d["regioes"]:
		var g: Dictionary = d["regioes"][nome]
		for k in int(g["ilhas"]):
			var r := rng.randf_range(float(g["tam"][0]), float(g["tam"][1])) * float(mapa["ilha"])
			var p := Vector3.ZERO
			for tenta in 400:
				p = _lugar(nome)
				p.y = rng.randf_range(float(g["alt"][0]), float(g["alt"][1])) * alt_max
				if nome == "centro" or _cabe(p, r, nome):
					break
				p = Vector3.INF
			if p == Vector3.INF:
				continue
			ilhas.append({"pos": p, "raio": r, "regiao": nome})
			_modelar(ilhas[-1], g["modelos"][k % (g["modelos"] as Array).size()])
			_mobiliar(ilhas[-1], g)
	for f in feras:
		f.id = _novo_id()

static var _modelos := {}

## Ilha esculpida (tools/blender/ilhas.py): data/ilhas/<modelo>.json diz onde estão torres, casas e baús.
func _modelar(i: Dictionary, modelo: String) -> void:
	if not _modelos.has(modelo):
		_modelos[modelo] = JSON.parse_string(FileAccess.get_file_as_string("res://data/ilhas/%s.json" % modelo))
	var m: Dictionary = _modelos[modelo]
	var k: float = i["raio"] / float(m["raio"])
	var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * k)
	var c: Vector3 = i["pos"]
	i["modelo"] = modelo
	i["base"] = b
	i["fundo"] = float(m["fundo"]) * k
	i["pico"] = float(m.get("pico", 0.0)) * k
	i["pico_k"] = float(m.get("pico_k", 0.0))
	i["tons"] = m["tons"]
	i["torres"] = (m["torres"] as Array).map(func(t_: Array) -> Array: return [c + b * Vector3(t_[0], 0, t_[1]), t_[2] * k, c.y + t_[3] * k])
	i["casas"] = (m["casas"] as Array).map(func(t_: Array) -> Array: return [c + b * Vector3(t_[0], 0, t_[1]), t_[2] * k, c.y + t_[3] * k])
	i["baus"] = (m["baus"] as Array).map(func(t_: Array) -> Vector3: return c + b * Vector3(t_[0], t_[1], t_[2]))
	i["arvores"] = m["arvores"]

func _lugar(regiao: String) -> Vector3:
	var a := 0.0
	var q := rng.randf_range(0.36, 0.84)
	match regiao:
		"centro": return Vector3(rng.randf_range(-40, 40), 0, rng.randf_range(-40, 40))
		"norte": a = -PI / 2
		"sul": a = PI / 2
		"leste": a = 0.0
		"oeste": a = PI
		"bordas", "reliquias":
			a = rng.randf() * TAU
			q = rng.randf_range(0.8, 0.93) if regiao == "bordas" else rng.randf_range(0.25, 0.7)
	if not regiao in ["bordas", "reliquias"]:
		a += rng.randf_range(-0.56, 0.56)
	return Vector3(cos(a), 0, sin(a)) * q * raio_mapa

func _cabe(p: Vector3, r: float, regiao: String) -> bool:
	if regiao != "reliquias" and absf(absf(p.x) - absf(p.z)) / sqrt(2.0) < r + float(d["corrente"]["largura"]) * 0.8:
		return false
	for i in ilhas:
		if Vector2(p.x - i["pos"].x, p.z - i["pos"].z).length() < r + float(i["raio"]) + 40.0:
			return false
	return true

func _mobiliar(i: Dictionary, g: Dictionary) -> void:
	var regiao: String = i["regiao"]
	var n := roundi(float(g["baus"]) * (1.0 if regiao == "reliquias" else float(mapa["baus"])))
	var giro_ := rng.randf() * TAU
	for k in n:
		var a := giro_ + TAU * k / n
		var q: float = i["raio"] * (0.0 if n == 1 else rng.randf_range(maxf(0.35, i["pico_k"] + 0.12), 0.74))
		var raro := regiao == "reliquias" or (regiao == "centro" and k % 3 == 0)
		var onde: Vector3 = i["pos"] + Vector3(cos(a) * q, 2.4, sin(a) * q)
		if i.has("baus") and k < (i["baus"] as Array).size():
			onde = i["baus"][k]
		var b := _bau(onde, 3 if raro else 1, "ilha")
		b.sucata = roundi(b.sucata * float(g.get("sucata", 1.0)))
	if regiao == "centro":
		feras.append(SfFera.new("dragao", i["pos"] + Vector3(0, i["pico"] * 0.56, 0), i["raio"] * 0.88, rng.randf() * TAU))
	elif regiao in ["leste", "oeste"]:
		for j in 2:
			feras.append(SfFera.new("arraia", i["pos"] + Vector3(0, 26, 0), i["raio"] + 14.0, PI * j + rng.randf()))

func camada(y: float) -> int:
	var c: Array = d["partida"]["camadas"]
	return 0 if y < float(c[0]) * alt_max else (1 if y < float(c[1]) * alt_max else 2)

func regiao_em(p: Vector3) -> String:
	var q := Vector2(p.x, p.z)
	if q.length() < raio_mapa * 0.2:
		return "centro"
	if q.length() > raio_mapa * 0.88:
		return "bordas"
	if absf(p.x) > absf(p.z):
		return "leste" if p.x > 0.0 else "oeste"
	return "sul" if p.z > 0.0 else "norte"

## Vento nas diagonais: sopra para dentro em duas e para fora nas outras duas. Vetor zero fora delas.
func corrente(p: Vector3) -> Vector3:
	var c: Dictionary = d["corrente"]
	var h := p.y / alt_max
	if h < float(c["alt"][0]) or h > float(c["alt"][1]) or absf(absf(p.x) - absf(p.z)) / sqrt(2.0) > float(c["largura"]):
		return Vector3.ZERO
	var q := Vector2(p.x, p.z).length()
	if q < raio_mapa * 0.16 or q > raio_mapa:
		return Vector3.ZERO
	var s := 1.0 if p.x * p.z > 0.0 else -1.0
	return Vector3(signf(p.x), 0, signf(p.z)).normalized() * s

func _item(grau_min: int) -> Dictionary:
	var s: Dictionary = d["saque"]
	var g := grau_min
	if grau_min < 3:
		var x := rng.randf()
		g = 1 if x < float(s["pesos"][0]) else (2 if x < float(s["pesos"][0]) + float(s["pesos"][1]) else 3)
	if rng.randf() < float(s["chance_arma"]):
		var ks: Array = d["armas"].keys()
		return {"tipo": "arma", "id": ks[rng.randi_range(0, ks.size() - 1)], "grau": g}
	var ps: Array = _pecas_por_grau[g]
	return {"tipo": "peca", "id": ps[rng.randi_range(0, ps.size() - 1)], "grau": g}

func _bau(p: Vector3, grau: int, tipo: String) -> SfBau:
	var b := SfBau.new()
	b.id = _novo_id()
	b.pos = p
	b.grau = grau
	b.tipo = tipo
	var s: Dictionary = d["saque"]
	b.sucata = rng.randi_range(int(s["sucata"][0]), int(s["sucata"][1])) * (2 if grau == 3 else 1)
	if tipo != "destroco":
		b.itens.append(_item(grau))
		if grau == 3:
			b.itens.append(_item(2))
		b.kit = grau == 3 or rng.randf() < float(s["chance_kit"])
	baus.append(b)
	bau_novo.emit(b)
	return b

func _fazer_navios(gente: Array) -> void:
	var total := int(mapa["jogadores"])
	var times := total / tam_equipe
	var nomes := NOMES.duplicate()
	var classes: Array = d["classes"].keys()
	var partidas := _largada(times)
	for e in times:
		var base: Vector3 = partidas[e][0]
		var rumo: float = partidas[e][1]
		var meus := range(gente.size()).filter(func(q: int) -> bool: return int(gente[q]["equipe"]) == e)
		for k in tam_equipe:
			var cl: String = classes[(e + k) % classes.size()]
			if k < meus.size():
				cl = gente[meus[k]]["classe"]
			elif not meus.is_empty():
				cl = classes[(classes.find(gente[meus[0]]["classe"]) + k) % classes.size()]
			var lado := Vector3(sin(rumo), 0, cos(rumo)) * (k - (tam_equipe - 1) * 0.5) * 26.0
			var n := SfNavio.new(cl, base + lado, rumo)
			n.id = _novo_id()
			n.equipe = e
			n.nome = nomes.pop_at(rng.randi_range(0, nomes.size() - 1))
			if k < meus.size():
				n.nome = gente[meus[k]]["nome"]
				n.humano = true
				n.dono = meus[k]
			_soltar(n)
			n.andar = float(d["navio"]["largada_vel"])
			navios.append(n)

## Um lugar de partida por equipe: cada uma de frente para a sua ilha, o mais longe possível das outras.
func _largada(times: int) -> Array:
	var cand: Array = []      # [posição, rumo, ilha]
	for k in ilhas.size():
		var i := ilhas[k]
		if i["regiao"] in ["centro", "reliquias"]:
			continue
		for g in 8:
			var v := Vector3(cos(TAU * g / 8.0), 0, sin(TAU * g / 8.0))
			var em: Vector3 = i["pos"] + v * (float(i["raio"]) + 80.0) + Vector3(0, 26.0, 0)
			if Vector2(em.x, em.z).length() < raio_mapa * 1.02:
				cand.append([em, atan2(v.z, -v.x), k])
	for g in 48:      # mais equipes que ilhas: sobra a beira do mapa
		var v := Vector3(cos(TAU * g / 48.0), 0, sin(TAU * g / 48.0))
		cand.append([v * raio_mapa * 0.94 + Vector3(0, alt_max * rng.randf_range(0.25, 0.55), 0), atan2(v.z, -v.x), -1])
	var melhor: Array = []
	var nota := -INF
	for tenta in 10:      # várias tentativas gulosas; fica a que deixa os dois mais próximos mais afastados
		var out: Array = []
		var usadas := {}
		var d_min: Array = []
		d_min.resize(cand.size())
		d_min.fill(1e9)
		var pior := INF
		for e in times:
			var qual := rng.randi_range(0, cand.size() - 49) if e == 0 else -1
			if e > 0:
				var v_max := -INF
				for c in cand.size():
					var v: float = d_min[c] - (raio_mapa * 0.3 if usadas.has(cand[c][2]) else 0.0) - (raio_mapa * 0.12 if cand[c][2] < 0 else 0.0)
					if v > v_max:
						v_max = v
						qual = c
				pior = minf(pior, d_min[qual])
			out.append(cand[qual])
			if cand[qual][2] >= 0:
				usadas[cand[qual][2]] = true
			for c in cand.size():
				var x: Vector3 = cand[c][0] - cand[qual][0]
				d_min[c] = minf(d_min[c], Vector2(x.x, x.z).length())
		if pior > nota:
			nota = pior
			melhor = out
	for k in range(melhor.size() - 1, 0, -1):      # o jogador não cai sempre no primeiro sorteado
		var j := rng.randi_range(0, k)
		var x: Array = melhor[k]
		melhor[k] = melhor[j]
		melhor[j] = x
	return melhor

## Nenhum navio nasce dentro de uma ilha.
func _soltar(n: SfNavio) -> void:
	for i in ilhas:
		if Vector2(n.pos.x - i["pos"].x, n.pos.z - i["pos"].z).length() < float(i["raio"]) + 14.0:
			n.pos.y = maxf(n.pos.y, i["pos"].y + float(i["pico"]) + 24.0)
	n.ant = n.pos

## Raio da rocha da ilha na altura y (0 = não há ilha ali).
static func raio_ilha(i: Dictionary, y: float) -> float:
	var cy: float = i["pos"].y
	if y > cy + 3.5:
		var h: float = i["pico"]
		return 0.0 if y > cy + h else float(i["raio"]) * float(i["pico_k"]) * (1.0 - (y - cy) / h)
	if y < cy - float(i["fundo"]):
		return 0.0
	return float(i["raio"]) * 1.08 * pow(1.0 - clampf((cy - y) / float(i["fundo"]), 0.0, 1.0), 1.1)

func rocha_em(p: Vector3) -> bool:
	for i in ilhas:
		var c: Vector3 = i["pos"]
		var r: float = i["raio"] * 1.1
		if absf(p.x - c.x) > r or absf(p.z - c.z) > r:
			continue
		r = raio_ilha(i, p.y)
		if r > 0.0 and Vector2(p.x - c.x, p.z - c.z).length_squared() < r * r:
			return true
		for t_: Array in i.get("torres", []):
			if p.y > c.y and p.y < t_[2] and Vector2(p.x - t_[0].x, p.z - t_[0].z).length_squared() < t_[1] * t_[1]:
				return true
	return false

func vivos() -> int:
	return navios.reduce(func(s: int, n: SfNavio) -> int: return s + int(n.vivo), 0)

func equipes_vivas() -> Array:
	var o := []
	for n in navios:
		if n.vivo and not o.has(n.equipe):
			o.append(n.equipe)
	return o

# ---------------- tempestade ----------------
func _preparar_fase() -> void:
	var fs: Array = d["tempestade"]
	fechando = false
	if fase >= fs.size():
		return
	fase_t = float(fs[fase]["espera"]) * ritmo
	var r := float(fs[fase]["raio"]) * raio_mapa
	var a := rng.randf() * TAU
	var folga := maxf(0.0, olho_raio - r) * 0.55
	prox_olho = olho + Vector2(cos(a), sin(a)) * folga * sqrt(rng.randf())

func prox_raio() -> float:
	var fs: Array = d["tempestade"]
	return float(fs[mini(fase, fs.size() - 1)]["raio"]) * raio_mapa

func dano_tempestade() -> float:
	var fs: Array = d["tempestade"]
	return float(fs[mini(fase, fs.size() - 1)]["dano"])

func _tempestade(dt: float) -> void:
	var fs: Array = d["tempestade"]
	if fase < fs.size():
		fase_t -= dt
		if fechando:
			var f := clampf(1.0 - fase_t / (float(fs[fase]["fecha"]) * ritmo), 0.0, 1.0)
			f = lerpf(f, f * f * (3.0 - 2.0 * f), 0.8)      # arranca e para devagar
			olho = _de_olho.lerp(prox_olho, f)
			olho_raio = lerpf(_de_raio, float(fs[fase]["raio"]) * raio_mapa, f)
			chao = lerpf(_de_chao, float(fs[fase]["chao"]) * alt_max, f)
			teto = lerpf(_de_teto, float(fs[fase]["teto"]) * alt_max, f)
			if fase_t <= 0.0:
				fase += 1
				_preparar_fase()
		elif fase_t <= 0.0:
			fechando = true
			fase_t = float(fs[fase]["fecha"]) * ritmo
			_de_olho = olho
			_de_raio = olho_raio
			_de_chao = chao
			_de_teto = teto
			aviso.emit("A tempestade está fechando!", null)
	var dps := dano_tempestade()
	for n in navios:
		if n.vivo and fora(n.pos):
			ferir(n, dps * n.tempestade_k * dt, null, true)

func fora(p: Vector3) -> bool:
	return Vector2(p.x, p.z).distance_to(olho) > olho_raio or p.y < chao or p.y > teto

func faixa_prox() -> Vector2:
	var f: Dictionary = d["tempestade"][mini(fase, (d["tempestade"] as Array).size() - 1)]
	return Vector2(f["chao"], f["teto"]) * alt_max

## Montanhas da Tormenta: raios avisados caem perto de quem passa por lá.
func _raios(dt: float) -> void:
	var f: Dictionary = d["raio"]
	_raio_t -= dt
	if _raio_t <= 0.0:
		_raio_t = float(f["cada"]) * rng.randf_range(0.7, 1.3)
		var la := navios.filter(func(n: SfNavio) -> bool: return n.vivo and regiao_em(n.pos) == "norte")
		if la.size() > 0:
			var n: SfNavio = la[rng.randi_range(0, la.size() - 1)]
			var em := n.pos + n.vel * float(f["aviso"]) * rng.randf_range(0.6, 1.2) + Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-12, 12))
			raios.append({"pos": em, "t": float(f["aviso"])})
			raio_aviso.emit(em)
	for i in range(raios.size() - 1, -1, -1):
		raios[i]["t"] -= dt
		if raios[i]["t"] <= 0.0:
			var em: Vector3 = raios[i]["pos"]
			raios.remove_at(i)
			raio_caiu.emit(em)
			for n in navios:
				if n.vivo and n.pos.distance_to(em) < float(f["area"]):
					ferir(n, float(f["dano"]), null)

# ---------------- passo ----------------
func passo(ordens: Array, dt: float) -> void:
	if fim:
		return
	t += dt
	_tempestade(dt)
	_cargas(dt)
	_raios(dt)
	for i in navios.size():
		if navios[i].vivo:
			_navio(navios[i], ordens[i], dt)
	for f in feras:
		if f.vivo:
			_fera(f, dt)
	_fila(dt)
	_cascos()
	_balas(dt)
	_minas(dt)
	_dragoes(dt)
	var e := equipes_vivas()
	if e.size() <= 1:
		fim = true
		equipe_vencedora = e[0] if e.size() == 1 else _ultima_equipe
		for n in navios:
			if n.equipe == equipe_vencedora:
				n.lugar_final = 1
		acabou.emit(equipe_vencedora)

var _ultima_equipe := -1
var replica := false      ## no computador do convidado: só prevê o próprio navio, sem cobrar dano nem avisar

## Convidado: o que o navio dele fará com esta ordem, sem esperar a resposta de quem calcula a partida.
func prever(n: SfNavio, o: SfComando, dt: float) -> void:
	_relogios(n, dt)
	_mover(n, o, dt)
	_mirar(n, o)
	_segurar(n, o, dt)

func _navio(n: SfNavio, o: SfComando, dt: float) -> void:
	var nv: Dictionary = d["navio"]
	_relogios(n, dt)
	if n.regen > 0.0 and n.fora_combate > 5.0:
		n.casco = minf(n.casco_max, n.casco + n.casco_max * n.regen * dt)
	if n.kit_t > 0.0:
		n.kit_t -= dt
		n.casco = minf(n.casco_max, n.casco + n.casco_max * float(nv["kit_cura"]) / float(nv["kit_seg"]) * dt)
	elif o.kit and n.kits > 0 and n.casco < n.casco_max - 1.0:
		n.kits -= 1
		n.kit_t = float(nv["kit_seg"])
		habilidade.emit(n, "kit", {})
	if o.melhorar != "" and n.melhorar(o.melhorar):
		habilidade.emit(n, "melhoria", {"qual": o.melhorar})
	_mover(n, o, dt)
	_mirar(n, o)
	if o.h1 and n.espera["h1"] <= 0.0:
		_habilidade(n, "h1")
	if o.h2 and n.espera["h2"] <= 0.0:
		_habilidade(n, "h2")
	n.especial = minf(1.0, n.especial + float(d["especial"]["por_seg"]) * dt)
	if o.h3 and n.especial >= 1.0:
		_habilidade(n, "h3")
	_em_curso(n, dt)
	_segurar(n, o, dt)
	_saquear(n, o, dt)

func _relogios(n: SfNavio, dt: float) -> void:
	n.ant = n.pos
	n.rumo_ant = n.rumo
	n.rajada_t -= dt
	var raj := float(n.c["h3"].get("recarga_x", 1.0)) if n.rajada_t > 0.0 else 1.0
	for k: String in n.espera:
		n.espera[k] = maxf(0.0, n.espera[k] - dt * (raj if k[0] != "h" else 1.0))
	n.fora_combate += dt
	n.lento_t -= dt
	n.impulso_t -= dt
	n.guarda_t -= dt
	n.batida_t -= dt
	n.escudo_t -= dt
	if n.escudo_t <= 0.0:
		n.escudo = 0.0
	if n.oculto_t > 0.0:
		n.oculto_t -= dt

func _mover(n: SfNavio, o: SfComando, dt: float) -> void:
	var nv: Dictionary = d["navio"]
	var k := 1.0
	if n.lento_t > 0.0:
		k *= 1.0 - n.lento
	if n.impulso_t > 0.0:
		k *= 1.0 + n.impulso
	k *= 1.0 - float(nv["subida_freio"]) * clampf(absf(n.subir) / n.subida, 0.0, 1.0)      # mudar de altura custa velocidade: não serve para fugir
	var av: Array = nv["avaria"]      # casco muito ferido navega mais devagar: quem está ganhando consegue terminar
	k *= 1.0 - float(av[1]) * clampf((float(av[0]) - n.fracao()) / (float(av[0]) - 0.1), 0.0, 1.0)
	var quer := clampf(o.frente, -1.0, 1.0) * n.vel_max * k
	if quer < 0.0:
		quer *= float(nv["re"])
	n.andar = move_toward(n.andar, quer, n.acel * (2.5 if n.impulso_t > 0.0 else 1.0) * dt)
	var g := clampf(o.giro, -1.0, 1.0) * n.giro_max
	n.giro = move_toward(n.giro, g, deg_to_rad(float(nv["giro_acel_graus"])) * dt)
	n.rumo = wrapf(n.rumo - n.giro * dt, -PI, PI)
	n.subir = move_toward(n.subir, clampf(o.subir, -1.0, 1.0) * n.subida * (0.6 if n.lento_t > 0.0 else 1.0), float(nv["subida_acel"]) * dt)
	n.vel = n.frente() * n.andar + Vector3(0, n.subir, 0) + n.puxao
	n.vento = n.vento.move_toward(corrente(n.pos) * n.vel_max * float(d["corrente"]["forca"]), 12.0 * dt)
	n.vel += n.vento
	n.puxao *= exp(-2.6 * dt)
	n.pos += n.vel * dt
	var lim := raio_mapa * 1.12
	var pl := Vector2(n.pos.x, n.pos.z)
	if pl.length() > lim:
		pl = pl.normalized() * lim
		n.pos.x = pl.x
		n.pos.z = pl.y
	var antes := n.pos.y
	n.pos.y = clampf(n.pos.y, float(d["partida"]["alt_min"]), alt_max)
	if n.pos.y != antes:
		n.subir = 0.0
	if n.classe != "fantasma" or n.guarda_t <= 0.0:      # a Travessia atravessa rocha
		_rochas(n)

func _segurar(n: SfNavio, o: SfComando, dt: float) -> void:
	if o.fogo:      # segurar firma a mira; soltar dispara
		if n.alvo != null and (n.espera[bateria(n, n.alvo)] <= 0.0 or pode_atirar(n, "proa") and n.espera["proa"] <= 0.0):
			var tr: Dictionary = d["tiro"]
			if n.firme_t > 0.0 or n.carga >= 1.0:
				n.firme_t += dt
			if n.firme_t < float(tr["cansa_seg"]):
				n.carga = minf(1.0, n.carga + dt / float(tr["carga_seg"]) * firmeza(n, n.alvo) * (float(n.c["h3"].get("mira_x", 1.0)) if n.rajada_t > 0.0 else 1.0))
			else:      # segurar demais cansa a mira
				n.carga = maxf(float(tr["cansa_min"]), n.carga - dt * 0.8)
	elif n.carga > 0.0:
		_disparar(n)
		n.carga = 0.0
		n.firme_t = 0.0

func _rochas(n: SfNavio) -> void:
	var folga := n.raio + 2.0
	for i in ilhas:
		var c: Vector3 = i["pos"]
		var alcance_: float = i["raio"] * 1.1 + folga
		if absf(n.pos.x - c.x) > alcance_ or absf(n.pos.z - c.z) > alcance_:
			continue
		var q := Vector2(n.pos.x - c.x, n.pos.z - c.z)
		var dist := q.length()
		var topo := c.y + 3.5 + n.raio * 1.1
		if n.pos.y < topo and n.pos.y > c.y - 1.0 and dist < float(i["raio"]) * 1.08:      # apoia no gramado
			n.pos.y = topo
			n.subir = maxf(n.subir, 0.0)
		for t_: Array in i.get("casas", []):      # passa por cima dos telhados
			var teto_: float = t_[2] + n.raio * 0.8
			if n.pos.y < teto_ and n.pos.y > c.y and Vector2(n.pos.x - t_[0].x, n.pos.z - t_[0].z).length() < t_[1] + n.raio:
				n.pos.y = move_toward(n.pos.y, teto_, 0.6)
				n.subir = maxf(n.subir, 0.0)
		for t_: Array in i.get("torres", []):
			var qt := Vector2(n.pos.x - t_[0].x, n.pos.z - t_[0].z)
			var rt: float = t_[1] + folga
			if n.pos.y > c.y and n.pos.y < t_[2] + n.raio * 0.5 and qt.length() < rt:
				_empurrar(n, Vector2(t_[0].x, t_[0].z), qt, rt)
		if n.pos.y < c.y - float(i["fundo"]) - n.raio or n.pos.y > c.y + float(i["pico"]) + topo - c.y:
			continue
		var r := raio_ilha(i, n.pos.y)
		if r <= 0.0 or dist > r + folga:
			continue
		_empurrar(n, Vector2(c.x, c.z), q, r + folga)

## Navio não atravessa navio: os dois cedem metade cada um. Só dói entre inimigos e em choque forte.
func _cascos() -> void:
	for i in navios.size():
		var a: SfNavio = navios[i]
		if not a.vivo:
			continue
		for j in range(i + 1, navios.size()):
			var b: SfNavio = navios[j]
			if not b.vivo:
				continue
			var v := a.pos - b.pos
			var r := (a.raio + b.raio) * 1.35
			if absf(v.x) > r or absf(v.z) > r or absf(v.y) > r:
				continue
			var q := v.length()
			if q >= r:
				continue
			var para := v / q if q > 0.1 else Vector3.RIGHT
			para = Vector3(para.x, para.y * 0.3, para.z).normalized() if Vector2(para.x, para.z).length() > 0.05 else a.direita()
			var forca := -(a.vel - b.vel).dot(para)
			a.pos += para * (r - q) * 0.25
			b.pos -= para * (r - q) * 0.25
			if forca <= 9.0:
				continue
			for x: SfNavio in [a, b]:
				x.puxao += para * (6.0 if x == a else -6.0)
				if x.batida_t <= 0.0:
					x.batida_t = 1.2
					x.andar *= 0.6
					if a.equipe != b.equipe:
						ferir(x, minf(forca, 30.0) * float(d["navio"]["batida_dano"]) * 0.25, null, true)
					batida.emit(x, forca)

## Tira o navio de dentro de um cilindro de rocha e cobra a batida.
func _empurrar(n: SfNavio, c: Vector2, q: Vector2, r: float) -> void:
	var para := q.normalized() if q.length() > 0.1 else Vector2.RIGHT
	n.pos.x = c.x + para.x * r
	n.pos.z = c.y + para.y * r
	var forca := -Vector2(n.vel.x, n.vel.z).dot(para)
	if forca > 9.0:
		n.andar *= 0.35
		n.puxao += Vector3(para.x, 0, para.y) * 9.0
		if n.batida_t <= 0.0:
			n.batida_t = 1.2
			if replica:
				return
			ferir(n, minf(forca, 30.0) * float(d["navio"]["batida_dano"]) * 0.5, null, true)
			batida.emit(n, forca)

# ---------------- mira e tiro ----------------
func alvo_valido(n: SfNavio, a: Variant, folga: float = 1.0) -> bool:
	return a != null and a.vivo and a.equipe != n.equipe and a.oculto_t <= 0.0 and n.pos.distance_to(a.pos) < n.alcance_maior() * float(d["tiro"]["mira_mult"]) * folga * float(d["partida"]["mira_camada"][camada(a.pos.y)])

func _alvos(n: SfNavio) -> Array:
	var o := []
	for m in navios:
		if alvo_valido(n, m):
			o.append(m)
	for f in feras:
		if alvo_valido(n, f):
			o.append(f)
	o.sort_custom(func(a: Variant, b: Variant) -> bool: return _peso(n, a) < _peso(n, b))
	return o

func _peso(n: SfNavio, a: Variant) -> float:
	return n.pos.distance_to(a.pos) + (45.0 if a is SfFera else 0.0) + a.fracao() * 12.0

func _mirar(n: SfNavio, o: SfComando) -> void:
	if o.alvo != null and alvo_valido(n, o.alvo):
		n.alvo = o.alvo
		return
	if o.trocar_alvo:
		var l := _alvos(n)
		if l.size() > 0:
			n.alvo = l[(l.find(n.alvo) + 1) % l.size()]
		return
	if n.alvo != null and not alvo_valido(n, n.alvo, 1.15):
		n.alvo = null
	n.procura -= 1
	if n.alvo == null and n.procura <= 0:      # busca cara: cinco vezes por segundo basta
		n.procura = 6
		var melhor := INF
		for a: Variant in _todos_l:
			if alvo_valido(n, a):
				var x := _peso(n, a)
				if x < melhor:
					melhor = x
					n.alvo = a

func alcance_contra(n: SfNavio, lado: String, a: Variant) -> float:
	# quem está mais alto atira mais longe
	return n.alcance(lado) * (1.0 + clampf((n.pos.y - a.pos.y) / 60.0, 0.0, 1.0) * float(d["tiro"]["alto_alcance"]))

## Em qual lado o alvo está dentro do arco: "bombordo", "estibordo" ou "" (ângulo morto). proa é conferida à parte.
func no_arco(n: SfNavio, a: Variant, proa: bool) -> String:
	var v: Vector3 = a.pos - n.pos
	var h := Vector2(v.x, v.z).length()
	if absf(atan2(v.y, h)) > deg_to_rad(float(d["tiro"]["elevacao"])):
		return ""
	var plano := Vector3(v.x, 0, v.z).normalized()
	if proa:
		return "proa" if n.frente().dot(plano) > cos(deg_to_rad(float(d["tiro"]["arco_proa"]))) else ""
	if not costado(n, a):
		return ""
	return bateria(n, a)

## Lado do casco mais próximo do alvo, mesmo que ainda falte virar.
func bateria(n: SfNavio, a: Variant) -> String:
	return "estibordo" if n.direita().dot(a.pos - n.pos) > 0.0 else "bombordo"

## O alvo está de costado? Pela proa e pela popa é ângulo morto: tem que virar o navio.
func costado(n: SfNavio, a: Variant) -> bool:
	var v: Vector3 = a.pos - n.pos
	v.y = 0.0
	return absf(n.direita().dot(v.normalized())) >= cos(deg_to_rad(float(d["tiro"]["arco_bordo"])))

## Onde a bala e o alvo se cruzam, se os dois seguirem como estão.
func encontro(n: SfNavio, a: Variant, lado: String) -> Vector3:
	var em: Vector3 = a.pos
	if n.armas[lado] == "":
		return em
	var v := float(d["armas"][n.armas[lado]]["vel"])
	for k in 4:
		em = a.pos + a.vel * minf(n.pos.distance_to(em) / v, 2.0)
	return em

## O tiro dado agora chega? Vale o ponto de encontro: quem vem na sua direção já pode ser alvejado antes de entrar no
## alcance, e quem foge na beirada escapa.
func alcanca(n: SfNavio, a: Variant, lado: String) -> bool:
	return n.pos.distance_to(encontro(n, a, lado)) <= alcance_contra(n, lado, a)

## Com que rapidez a mira trava, de 0,2 a 1: curva fechada, alvo manobrando e distância atrapalham.
func firmeza(n: SfNavio, a: Variant) -> float:
	var tr: Dictionary = d["tiro"]
	var k := 1.0 - float(tr["trava_giro"]) * clampf(absf(n.giro) / maxf(n.giro_max, 0.1), 0.0, 1.0)
	if a is SfNavio:
		k -= float(tr["trava_alvo"]) * clampf(absf(a.giro) / maxf(a.giro_max, 0.1), 0.0, 1.0)
	k -= float(tr["trava_longe"]) * clampf(n.pos.distance_to(a.pos) / maxf(alcance_contra(n, "bordo", a), 1.0), 0.0, 1.0)
	return clampf(k, 0.2, 1.0)

## Desvio das balas, em radianos: quanto menos travada a mira, mais elas se espalham. O HUD desenha este mesmo número.
func dispersao(n: SfNavio, lado: String, carga: float) -> float:
	var t_: Array = d["tiro"]["trava_espalha"]
	return lerpf(t_[0], t_[1], pow(carga, 0.8)) + float((d["armas"].get(n.armas[lado], {}) as Dictionary).get("espalha", 0.0))

func pode_atirar(n: SfNavio, slot: String) -> bool:
	if n.alvo == null:
		return false
	var proa := slot == "proa"
	if proa and n.armas["proa"] == "":
		return false
	return no_arco(n, n.alvo, proa) == slot and alcanca(n, n.alvo, "proa" if proa else "bordo")

## Soltar logo que a mira firma: mais dano, e a bala corrige um pouco o caminho.
func perfeito(n: SfNavio) -> bool:
	return n.carga >= 1.0 and n.firme_t <= float(d["tiro"]["perfeito_seg"])

func _disparar(n: SfNavio) -> void:
	if n.alvo == null:
		return
	for slot: String in ["bombordo", "estibordo", "proa"]:
		if n.espera[slot] > 0.0:
			continue
		# a pessoa decide: fora do alcance o tiro sai do mesmo jeito, e a bala pode cair antes
		var quis: bool = n.humano and n.armas["proa" if slot == "proa" else "bordo"] != "" and no_arco(n, n.alvo, slot == "proa") == slot
		if not quis and not pode_atirar(n, slot):
			continue
		var lado := "proa" if slot == "proa" else "bordo"
		var a: Dictionary = d["armas"][n.armas[lado]]
		n.espera[slot] = float(a["recarga"]) * n.recarga_k
		if replica:      # as balas chegam de quem calcula a partida
			continue
		var c: Array = d["tiro"]["carga_dano"]
		var k := n.dano_k * lerpf(c[0], c[1], n.carga) * (1.0 + float(d["grau_dano"]) * (int(n.graus[lado]) - 1))
		if perfeito(n):
			k *= float(d["tiro"]["perfeito_dano"])
			habilidade.emit(n, "perfeito", {})
		if n.bote > 0.0:
			k *= 1.0 + n.bote
			n.bote = 0.0
		n.oculto_t = 0.0
		var q := int(a["balas"]) + ceili(int(a["balas"]) * 0.5 * n.balas_extra)
		var esc := float(n.c["escala"])
		for i in q:
			var u := (float(i) / maxf(1.0, q - 1.0) - 0.5) if q > 1 else 0.0
			var boca := n.pos + (n.frente() * 7.5 * esc + n.direita() * u * 2.4 if slot == "proa" else n.frente() * u * 6.0 * esc + n.direita() * (2.5 if slot == "estibordo" else -2.5) * esc) + Vector3(0, 0.6, 0)
			var s := {"de": n, "alvo": n.alvo, "t": float(d["tiro"]["salva_seg"]) * i, "dano": float(a["dano"]) * k, "arma": a, "boca": Vector3((boca - n.pos).dot(n.frente()), 0.6, (boca - n.pos).dot(n.direita())), "longe": alcance_contra(n, lado, n.alvo) * 1.04, "ordem": i, "lado": lado, "carga": n.carga, "perfeito": perfeito(n)}
			if i == 0:
				_da_salva(s)
			else:      # os canhões disparam um depois do outro, da popa à proa
				fila.append(s)

func _da_salva(s: Dictionary) -> void:
	var n: SfNavio = s["de"]
	var o: Vector3 = s["boca"]
	var a: Dictionary = s["arma"]
	_ordem_bala = s["ordem"]
	var firme: float = s["carga"]
	if not a.has("guia"):      # quanto mais firme a mira, mais a bala acompanha quem faz curva; no momento perfeito, mais ainda
		a = a.duplicate()
		a["guia"] = float(d["tiro"]["carga_guia"]) if s["perfeito"] else float(d["tiro"]["trava_guia"]) * firme * firme
	_bala(n, n.pos + n.frente() * o.x + Vector3(0, o.y, 0) + n.direita() * o.z, s["alvo"], a, s["dano"], s["longe"], dispersao(n, s["lado"], firme))
	_ordem_bala = 0

var _ordem_bala := 0
func _bala(de: Variant, boca: Vector3, a: Variant, f: Dictionary, dano: float, longe: float, espalha: float) -> void:
	var v := float(f["vel"])
	var em: Vector3 = a.pos
	for k in 2:      # onde o alvo vai estar
		em = a.pos + a.vel * (boca.distance_to(em) / v)
	var dir := (em - boca).normalized()
	dir = (dir + Vector3(rng.randfn(0, espalha), rng.randfn(0, espalha), rng.randfn(0, espalha))).normalized()
	var b := {"id": _novo_id(), "pos": boca, "vel": dir * v, "de": de, "equipe": de.equipe, "dano": dano, "vida": longe / v, "estilo": int(f["estilo"]), "tam": float(f["tam"]),
		"area": float(f.get("area", 0.0)), "lento": float(f.get("lento", 0.0)), "lento_seg": float(f.get("lento_seg", 0.0)), "puxa": float(f.get("puxa", 0.0)), "guia": float(f.get("guia", 0.0)), "alvo": a, "ordem": _ordem_bala}
	balas.append(b)
	atirou.emit(b)

func _fila(dt: float) -> void:
	for i in range(fila.size() - 1, -1, -1):
		var q := fila[i]
		q["t"] -= dt
		if q["t"] > 0.0:
			continue
		fila.remove_at(i)
		var n: SfNavio = q["de"]
		if n.vivo and q.has("arma"):
			_da_salva(q)
		elif n.vivo and q["alvo"].vivo:
			var f: Dictionary = (d["armas"]["foguete"] as Dictionary).duplicate()
			f["guia"] = 1.6
			_bala(n, n.pos + Vector3(0, 5, 0) + n.direita() * q["lado"], q["alvo"], f, q["dano"], 190.0, 0.12)

## Perto o bastante do casco (uma cápsula ao longo da quilha).
static func toca(a: Variant, p: Vector3, folga: float) -> bool:
	var eixo: Vector3 = a.frente() * a.meia_quilha()
	var u := clampf((p - a.pos).dot(eixo) / maxf(eixo.length_squared(), 0.01), -1.0, 1.0)
	return p.distance_squared_to(a.pos + eixo * u + Vector3(0, 1.0, 0)) < pow(a.raio + folga, 2.0)

func _balas(dt: float) -> void:
	for i in range(balas.size() - 1, -1, -1):
		var b := balas[i]
		if b["guia"] > 0.0 and b["alvo"].vivo and b["alvo"].oculto_t <= 0.0:
			var v: Vector3 = b["vel"]
			var para: Vector3 = (b["alvo"].pos - b["pos"]).normalized()
			b["vel"] = v.normalized().lerp(para, clampf(b["guia"] * dt, 0.0, 1.0)).normalized() * v.length()
		b["vida"] -= dt
		var morreu: bool = b["vida"] <= 0.0
		var passos := 2
		# quem está por perto muda devagar: refaz a lista 4 vezes por segundo, em vez de olhar todos a cada passo
		b["ver"] = float(b.get("ver", 0.0)) - dt
		if b["ver"] <= 0.0:
			b["ver"] = 0.25
			var bp: Vector3 = b["pos"]
			var raio := (b["vel"] as Vector3).length() * 0.3 + 45.0
			b["perto"] = _todos_l.filter(func(a: Variant) -> bool: return a.vivo and a.equipe != b["equipe"] and (a.pos as Vector3).distance_squared_to(bp) < raio * raio)
			b["rocha"] = ilhas.any(func(i: Dictionary) -> bool: return Vector2(i["pos"].x - bp.x, i["pos"].z - bp.z).length() < float(i["raio"]) * 1.2 + raio)
		for k in passos:
			if morreu:
				break
			b["pos"] += b["vel"] * dt / passos
			for a: Variant in b["perto"]:
				if a.vivo and (a.pos as Vector3).distance_squared_to(b["pos"]) < 400.0 and toca(a, b["pos"], 0.7 * b["tam"]):
					_impacto(b, a)
					morreu = true
					break
			if not morreu and b["rocha"] and rocha_em(b["pos"]):
				acertou.emit(null, b["pos"], 0.0, b["estilo"], b["de"] as SfNavio)
				morreu = true
		if morreu:
			balas.remove_at(i)
			bala_sumiu.emit(b)

func _impacto(b: Dictionary, a: Variant) -> void:
	var de := b["de"] as SfNavio
	var feito := ferir(a, b["dano"], de)
	acertou.emit(a, b["pos"], feito, b["estilo"], de)
	if b["lento"] > 0.0:
		a.atrasar(b["lento"], b["lento_seg"])
	if b["puxa"] > 0.0 and de and a is SfNavio:
		a.puxao += (de.pos - a.pos).normalized() * b["puxa"] * 2.0
		habilidade.emit(de, "arpao", {"alvo": a})
	if b["area"] > 0.0:
		for o: Variant in _todos_l:
			if o != a and o.vivo and o.equipe != b["equipe"] and o.pos.distance_to(b["pos"]) < b["area"] + o.raio:
				acertou.emit(o, o.pos, ferir(o, b["dano"] * 0.5, de), b["estilo"], de)

## Aplica dano e devolve quanto entrou no casco. mudo = tempestade ou batida (ignora armadura).
func ferir(a: Variant, dano: float, de: SfNavio, mudo: bool = false) -> float:
	if not a.vivo or dano <= 0.0:
		return 0.0
	if de and not de.humano:      # os bots batem mais fraco que gente
		dano *= float(d["bots"]["dano"])
	if a is SfFera:
		a.casco -= dano
		if de:
			_encher(de, dano * float(d["especial"]["fera"]))
			a.alvo = de
			de.fora_combate = 0.0
		if a.casco <= 0.0:
			a.vivo = false
			var b := _bau(a.pos, 3 if a.tipo == "dragao" else 1, "destroco")
			b.sucata = int(a.f["sucata"])
			b.itens.append(_item(3 if a.tipo == "dragao" else 1))
			if a.tipo == "dragao":
				b.itens.append(_item(3))
				b.kit = true
			if de and a.tipo == "dragao":
				de.dragoes += 1
			fera_caiu.emit(a, de)
		return dano
	var n := a as SfNavio
	if not mudo:
		dano *= 1.0 - n.armadura
		if n.guarda_t > 0.0:
			dano *= 1.0 - float(n.c["h1"].get("guarda", 0.0))
		n.kit_t = 0.0 if dano > 20.0 else n.kit_t
		n.fora_combate = 0.0
	if n.escudo > 0.0:
		var seg := minf(n.escudo, dano)
		n.escudo -= seg
		dano -= seg
	if de:
		n.ultimo_agressor = de
		de.dano_feito += dano
		_encher(de, dano)
		_encher(n, dano * float(d["especial"]["levado"]))
		de.fora_combate = 0.0
	if de and n.firme_t <= 0.0:      # levar tiro sacode a mira
		n.carga = maxf(0.0, n.carga - dano * float(d["tiro"]["trava_golpe"]))
	n.casco -= dano
	if n.casco <= 0.0:
		_afundar(n)
	return dano

func _encher(n: SfNavio, dano: float) -> void:
	if not _sem_carga and not replica:
		n.especial = minf(1.0, n.especial + dano / float(d["especial"]["dano_cheio"]))

func _afundar(n: SfNavio) -> void:
	n.lugar_final = equipes_vivas().size()
	n.vivo = false
	n.casco = 0.0
	n.vel = Vector3.ZERO
	_ultima_equipe = n.equipe
	for m in navios:      # o esquadrão tem a colocação do último que cai
		if m.equipe == n.equipe and not m.vivo:
			m.lugar_final = n.lugar_final
	var por := n.ultimo_agressor
	if por and por != n:
		por.abates += 1
	var b := _bau(n.pos, 3 if n.pecas.size() >= 3 else 2, "destroco")
	b.sucata = 25 + int(n.sucata * 0.6)
	b.kit = n.kits > 0
	var melhores: Array = []
	for l: String in n.pecas:
		melhores.append({"tipo": "peca", "id": n.pecas[l], "grau": int(d["pecas"][n.pecas[l]]["grau"])})
	for l: String in n.armas:
		if n.armas[l] != "" and int(n.graus[l]) >= 2:
			melhores.append({"tipo": "arma", "id": n.armas[l], "grau": int(n.graus[l])})
	melhores.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["grau"] > y["grau"])
	b.itens = melhores.slice(0, 2)
	afundou.emit(n, por)

# ---------------- habilidades ----------------
func _habilidade(n: SfNavio, qual: String) -> void:
	var h: Dictionary = n.c[qual]
	var info := {}
	match h["id"]:
		"vento", "travessia":
			n.impulso = float(h["vel"])
			n.impulso_t = float(h["seg"])
			if h["id"] == "travessia":
				n.guarda_t = float(h["seg"])
		"neblina":
			n.oculto_t = float(h["seg"])
			n.bote = float(h["bonus"])
		"remendo":
			n.casco = minf(n.casco_max, n.casco + n.casco_max * float(h["cura"]))
			n.lento_t = 0.0
		"arpeu":
			var a: SfNavio = _presa(n, h)
			if a == null:
				return
			a.atrasar(float(h["lento"]), float(h["seg"]))
			a.puxao += (n.pos - a.pos) * float(h["puxa"])
			a.oculto_t = 0.0
			acertou.emit(a, a.pos, ferir(a, float(h["dano"]), n), 0, n)
			info["alvo"] = a
		"rouba_almas":
			var a: SfNavio = _presa(n, h)
			if a == null:
				return
			n.alma = {"alvo": a, "t": float(h["seg"]), "prox": 0.0}
			info["alvo"] = a
		"rajada":
			n.rajada_t = float(h["seg"])
			for k: String in ["bombordo", "estibordo", "proa"]:
				n.espera[k] = 0.0
		"escudo_frota":
			info["presos"] = []
			for m in navios:
				if m.vivo and m.equipe == n.equipe and m.pos.distance_to(n.pos) < float(h["raio"]):
					m.escudo = float(h["absorve"])
					m.escudo_t = float(h["seg"])
					info["presos"].append(m)
			n.estouro_t = float(h["seg"])
		"dragao_fogo":      # sai para onde o alvo vai estar; sem alvo, reto pela proa
			var v := n.frente()
			if n.alvo != null and n.pos.distance_to(n.alvo.pos) < float(h["alcance"]):
				var q: Vector3 = n.alvo.pos
				for i in 3:
					q = n.alvo.pos + n.alvo.vel * (n.pos.distance_to(q) / float(h["vel"]))
				v = (q - n.pos).normalized()
			v *= float(h["vel"])
			dragoes.append({"pos": n.pos, "vel": v, "vida": float(h["alcance"]) / float(h["vel"]), "de": n, "h": h, "ja": []})
			info["vel"] = v
		"foguetorio":
			if n.alvo == null or n.pos.distance_to(n.alvo.pos) > float(h["alcance"]):
				if n.humano:
					aviso.emit("Sem alvo ao alcance.", n)
				return
			for i in int(h["tiros"]):
				fila.append({"de": n, "alvo": n.alvo, "t": float(h["seg"]) * i / int(h["tiros"]), "dano": float(h["dano"]) * n.dano_k, "lado": 2.0 if i % 2 else -2.0})
		"bombinhas":
			for i in int(h["minas"]):
				minas.append({"id": _novo_id(), "pos": n.pos - n.frente() * (9.0 + i * 5.0) + n.direita() * rng.randf_range(-7, 7) + Vector3(0, rng.randf_range(-5, 5), 0), "de": n, "vida": float(h["vida"]), "arma": 0.8, "h": h})
		"correntes":
			info["presos"] = []
			for m in navios:
				if m.vivo and m.equipe != n.equipe and m.pos.distance_to(n.pos) < float(h["raio"]):
					m.atrasar(float(h["lento"]), float(h["seg"]))
					m.puxao += (n.pos - m.pos) * 0.6
					m.oculto_t = 0.0
					_sem_carga = true
					acertou.emit(m, m.pos, ferir(m, float(h["dano"]), n), 3, n)
					_sem_carga = false
					info["presos"].append(m)
	if qual == "h3":
		n.especial = 0.0
	else:
		n.espera[qual] = float(h["recarga"])
	habilidade.emit(n, h["id"], info)

## O navio na mira, se a habilidade alcança.
func _presa(n: SfNavio, h: Dictionary) -> SfNavio:
	var a := n.alvo as SfNavio
	if a != null and a.vivo and n.pos.distance_to(a.pos) < float(h["alcance"]):
		return a
	if n.humano:
		aviso.emit("Sem alvo ao alcance.", n)
	return null

## Habilidades que duram: a alma sendo sugada e o escudo que explode no fim.
func _em_curso(n: SfNavio, dt: float) -> void:
	if not n.alma.is_empty():
		var h: Dictionary = n.c["h2"]
		var a: SfNavio = n.alma["alvo"]
		n.alma["t"] -= dt
		n.alma["prox"] -= dt
		if not a.vivo or n.alma["t"] <= 0.0 or n.pos.distance_to(a.pos) > float(h["solta"]):
			n.alma = {}
			habilidade.emit(n, "alma_fim", {})
		elif n.alma["prox"] <= 0.0:
			n.alma["prox"] += float(h["cada"])
			var feito := ferir(a, float(h["dano"]), n)
			n.casco = minf(n.casco_max, n.casco + feito * float(h["cura"]))
	if n.estouro_t > 0.0:
		n.estouro_t -= dt
		if n.estouro_t <= 0.0:
			var h: Dictionary = n.c["h3"]
			habilidade.emit(n, "escudo_estouro", {})
			_sem_carga = true
			for m in navios:
				var v := m.pos - n.pos
				if m.vivo and m.equipe != n.equipe and v.length() < float(h["raio_estouro"]):
					m.puxao += v.normalized() * float(h["empurra"])
					acertou.emit(m, m.pos, ferir(m, float(h["dano"]), n), 2, n)
			_sem_carga = false

func _dragoes(dt: float) -> void:
	for i in range(dragoes.size() - 1, -1, -1):
		var g := dragoes[i]
		g["pos"] += g["vel"] * dt
		g["vida"] -= dt
		var de: SfNavio = g["de"]
		var h: Dictionary = g["h"]
		_sem_carga = true
		for o: Variant in _todos_l:
			if o.vivo and o.equipe != de.equipe and not o in g["ja"] and o.pos.distance_to(g["pos"]) < float(h["raio"]) + o.raio:
				g["ja"].append(o)
				o.atrasar(float(h["lento"]), float(h["seg"]))
				acertou.emit(o, o.pos, ferir(o, float(h["dano"]), de), 2, de)
		_sem_carga = false
		if g["vida"] <= 0.0:
			dragoes.remove_at(i)

func _minas(dt: float) -> void:
	for i in range(minas.size() - 1, -1, -1):
		var m := minas[i]
		m["vida"] -= dt
		m["arma"] -= dt
		var de: SfNavio = m["de"]
		var h: Dictionary = m["h"]
		var estoura := false
		if m["arma"] <= 0.0:
			for n in navios:
				if n.vivo and n.equipe != de.equipe and n.pos.distance_to(m["pos"]) < float(h["raio"]):
					estoura = true
					n.atrasar(float(h["lento"]), float(h["seg"]))
					acertou.emit(n, m["pos"], ferir(n, float(h["dano"]), de), 2, de)
		if estoura or m["vida"] <= 0.0:
			minas.remove_at(i)

# ---------------- saque ----------------
func _cargas(dt: float) -> void:
	var c: Dictionary = d["carga"]
	if _carga_i < (c["tempos"] as Array).size() and t >= float(c["tempos"][_carga_i]) * ritmo:
		_carga_i += 1
		var a := rng.randf() * TAU
		var alvo := prox_olho + Vector2(cos(a), sin(a)) * prox_raio() * 0.7 * sqrt(rng.randf())
		var b := _bau(Vector3(alvo.x, faixa_prox().y - 5.0, alvo.y), 3, "carga")
		b.chega = 16.0
		aviso.emit("Carga rara caindo do céu! Veja o facho dourado.", null)
	_cair(dt)

func _cair(dt: float) -> void:
	var c: Dictionary = d["carga"]
	for b in baus:
		if b.chega > 0.0:
			b.chega -= dt
			var piso := faixa_prox().x + 20.0
			for i in ilhas:
				if Vector2(b.pos.x - i["pos"].x, b.pos.z - i["pos"].z).length() < float(i["raio"]):
					piso = maxf(piso, i["pos"].y + (float(i["pico"]) + 4.0 if Vector2(b.pos.x - i["pos"].x, b.pos.z - i["pos"].z).length() < float(i["raio"]) * 0.45 else minf(float(i["pico"]) + 4.0, 50.0)))
			b.pos.y = maxf(piso, b.pos.y - float(c["queda"]) * dt)

func _saquear(n: SfNavio, o: SfComando, dt: float) -> void:
	var s: Dictionary = d["saque"]
	if not n.oferta.is_empty():
		n.oferta["t"] -= dt
		if o.pegar:
			_equipar(n, n.oferta)
			_proxima(n)
		elif o.recusar or n.oferta["t"] <= 0.0:
			_desmanchar(n, n.oferta, false)
			_proxima(n)
	var perto: SfBau = null
	var melhor := float(s["raio"])
	for b in baus:
		if absf(b.pos.x - n.pos.x) < melhor:
			var q := b.pos.distance_to(n.pos)
			if q < melhor:
				melhor = q
				perto = b
	if perto != n.bau:
		n.bau = perto
		n.saque_t = 0.0
	if perto == null or n.vel.length() > n.vel_max * float(s["vel_max"]):
		n.saque_t = maxf(0.0, n.saque_t - dt)
		return
	n.saque_t += dt * n.saque_k
	if n.saque_t < float(s["seg"]):
		return
	n.saque_t = 0.0
	n.bau = null
	perto.aberto = true
	n.baus += 1
	baus.erase(perto)
	var ganho := roundi(perto.sucata * n.sucata_k)
	n.sucata += ganho
	if perto.kit:
		n.kits = mini(n.kits + 1, int(d["navio"]["kits_max"]))
	bau_aberto.emit(perto, n, ganho, perto.itens)
	for it: Dictionary in perto.itens:
		receber(n, it)

func _desmanchar(n: SfNavio, it: Dictionary, pior: bool) -> void:
	var v := int(d["saque"]["desmanche"]) * int(it["grau"])
	n.sucata += v
	desmanchou.emit(n, it, v, pior)

func _equipar(n: SfNavio, it: Dictionary) -> void:
	n.mudou = n.comparar(it)
	n.equipar(it)
	equipou.emit(n, it)

func _proxima(n: SfNavio) -> void:
	n.oferta = {}
	while n.oferta.is_empty() and not n.ofertas.is_empty():
		receber(n, n.ofertas.pop_front())

## Lugar vazio ou melhor em tudo: equipa. Nada melhor: vira sucata. Ganha de um lado e perde de outro: pergunta.
func receber(n: SfNavio, it: Dictionary) -> void:
	if not n.oferta.is_empty():
		n.ofertas.append(it)
		return
	var l := n.comparar(it)
	var ganha := l.any(func(x: Dictionary) -> bool: return x["bom"])
	var perde := l.any(func(x: Dictionary) -> bool: return not x["bom"])
	if n.item_em(n.lugar_de(it)).is_empty() or (ganha and not perde):
		_equipar(n, it)
	elif not ganha:
		_desmanchar(n, it, true)
	else:
		n.oferta = it.duplicate()
		n.oferta["t"] = float(d["saque"]["oferta_seg"])
		n.oferta["linhas"] = l

# ---------------- feras ----------------
func _fera(f: SfFera, dt: float) -> void:
	f.ant = f.pos
	f.rumo_ant = f.rumo
	f.espera -= dt
	var v := float(f.f["vel"])
	var alt := sin(f.ang * 2.0) * 5.0
	var volta := f.volta
	if f.tipo == "dragao":      # sobe devagar, mergulha rápido e serpenteia em volta das torres
		v *= 1.0 - 0.3 * cos(f.ang * 2.0)
		alt = sin(f.ang * 2.0) * 20.0 + sin(f.ang * 3.0 + 1.0) * 6.0
		volta *= 1.0 + 0.09 * sin(f.ang * 3.0)
	f.ang += v / maxf(f.volta, 1.0) * dt
	f.pos = f.centro + Vector3(cos(f.ang) * volta, alt, sin(f.ang) * volta)
	f.vel = (f.pos - f.ant) / dt
	f.rumo = atan2(-f.vel.z, f.vel.x)
	var alc := float(f.f["alcance"])
	if f.alvo and (not f.alvo.vivo or f.alvo.oculto_t > 0.0 or f.alvo.pos.distance_to(f.pos) > alc * 1.2):
		f.alvo = null
	if f.alvo == null:
		for n in navios:
			if n.vivo and n.oculto_t <= 0.0 and n.pos.distance_to(f.pos) < alc * 0.8:
				f.alvo = n
				break
	if f.alvo and f.espera <= 0.0 and f.pos.distance_to(f.alvo.pos) < alc:
		f.espera = float(f.f["recarga"])
		_bala(f, f.pos + f.frente() * f.raio, f.alvo, {"vel": 78.0, "estilo": f.f["estilo"], "tam": f.f["tam"]}, float(f.f["dano"]), alc * 1.5, 0.03)
