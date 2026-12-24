class_name SfNavio
extends RefCounted
## Estado de um navio do Skyfall. Só regras: o desenho lê e nunca escreve.
## Frente = (cos h, 0, -sin h), igual ao resto do projeto; a altura é livre.

const LUGARES := ["motor", "blindagem", "arsenal", "porao"]

var id := 0
var equipe := 0
var nome := ""
var humano := false
var dono := -1                   ## lugar na lista de pessoas da sala; -1 é bot
var classe := "galeao"
var c: Dictionary                ## ficha da classe
var raio := 3.6

var pos := Vector3.ZERO
var ant := Vector3.ZERO          ## passo anterior: o desenho desliza entre os dois
var vel := Vector3.ZERO
var rumo := 0.0
var rumo_ant := 0.0
var andar := 0.0                 ## velocidade para a frente
var giro := 0.0
var subir := 0.0

var vivo := true
var casco := 1.0
var sucata := 0
var kits := 1
var abates := 0
var dano_feito := 0.0
var baus := 0                    ## abertos
var dragoes := 0
var lugar_final := 0
var melhorias := {"arma": 0, "motor": 0, "casco": 0}
var pecas := {}                  ## lugar -> id da peça
var armas := {"bordo": "ferro", "proa": ""}
var graus := {"bordo": 1, "proa": 0}
var oferta := {}                 ## item à espera de resposta: {tipo, id, grau, t, linhas}
var ofertas: Array = []          ## os próximos da fila
var mudou: Array = []            ## linhas de comparar() do último item equipado

var espera := {"bombordo": 0.0, "estibordo": 0.0, "proa": 0.0, "h1": 0.0, "h2": 0.0}
var carga := 0.0                 ## 0 a 1: quanto a mira já firmou
var firme_t := 0.0               ## segundos desde que a mira firmou por inteiro
var alvo: Variant = null         ## SfNavio ou SfFera na mira
var fora_combate := 99.0
var ultimo_agressor: SfNavio = null
var kit_t := 0.0
var saque_t := 0.0
var bau: SfBau = null

# efeitos
var lento := 0.0
var lento_t := 0.0
var impulso := 0.0
var impulso_t := 0.0
var escudo := 0.0
var escudo_t := 0.0
var guarda_t := 0.0
var oculto_t := 0.0
var bote := 0.0                  ## dano extra da próxima salva, ao sair da neblina
var especial := 0.0              ## carga do especial, 0 a 1
var rajada_t := 0.0              ## canhões disparados sem parar
var estouro_t := 0.0             ## o escudo da frota explode quando isto acaba
var alma := {}                   ## rouba-almas em curso: {alvo, t, prox}
var puxao := Vector3.ZERO
var vento := Vector3.ZERO        ## empurrão da corrente
var procura := 0
var batida_t := 0.0

# atributos já somados
var casco_max := 1000.0
var vel_max := 30.0
var acel := 20.0
var giro_max := 1.0
var subida := 17.0
var dano_k := 1.0
var alcance_k := 1.0
var recarga_k := 1.0
var armadura := 0.0
var regen := 0.0
var saque_k := 1.0
var sucata_k := 1.0
var tempestade_k := 1.0
var balas_extra := 0

func _init(p_classe: String, p_pos: Vector3, p_rumo: float) -> void:
	classe = p_classe
	c = SfDados.d["classes"][classe]
	pos = p_pos
	ant = pos
	rumo = p_rumo
	rumo_ant = rumo
	raio = float(SfDados.d["navio"]["raio"]) * float(c["escala"])
	armas["bordo"] = c["bordo"]
	kits = int(SfDados.d["navio"]["kits"])
	somar()
	casco = casco_max

func frente() -> Vector3:
	return Vector3(cos(rumo), 0.0, -sin(rumo))

func direita() -> Vector3:
	return Vector3(sin(rumo), 0.0, cos(rumo))

func meia_quilha() -> float:
	return float(SfDados.d["navio"]["meia_quilha"]) * float(c["escala"])

func fracao() -> float:
	return casco / casco_max

func _soma(k: String) -> float:
	var t := 0.0
	for l: String in pecas:
		t += float((SfDados.d["pecas"][pecas[l]] as Dictionary).get(k, 0.0))
	return t

func somar() -> void:
	var n: Dictionary = SfDados.d["navio"]
	var m: Dictionary = SfDados.d["melhorias"]
	var antes := casco_max
	casco_max = float(n["casco"]) * float(c["casco"]) * (1.0 + _soma("casco") + float(m["casco"]) * melhorias["casco"])
	if casco_max > antes:      # peça nova já chega inteira
		casco += casco_max - antes
	casco = minf(casco, casco_max)
	var mot := float(m["motor"]) * int(melhorias["motor"])
	vel_max = float(n["vel"]) * float(c["vel"]) * (1.0 + _soma("vel") + mot)
	acel = float(n["acel"]) * (1.0 + _soma("acel"))
	giro_max = deg_to_rad(float(n["giro_graus"])) * float(c["giro"]) * (1.0 + _soma("giro"))
	subida = float(n["subida"]) * (1.0 + _soma("subida") + mot)
	dano_k = float(c["dano"]) * (1.0 + _soma("dano") + float(m["arma"]) * melhorias["arma"])
	alcance_k = 1.0 + _soma("alcance")
	recarga_k = 1.0 - _soma("recarga")
	armadura = _soma("armadura")
	regen = _soma("regen")
	saque_k = 1.0 + _soma("saque")
	sucata_k = 1.0 + _soma("sucata")
	tempestade_k = 1.0 - _soma("tempestade")
	balas_extra = int(_soma("balas"))

func custo(qual: String) -> int:
	var n: int = melhorias[qual]
	var cs: Array = SfDados.d["melhorias"]["custo"]
	return int(cs[n]) if n < cs.size() else -1

func melhorar(qual: String) -> bool:
	var k := custo(qual)
	if k < 0 or sucata < k:
		return false
	sucata -= k
	melhorias[qual] += 1
	somar()
	return true

func alcance(lado: String) -> float:
	var a: String = armas[lado]
	return 0.0 if a == "" else float(SfDados.d["armas"][a]["alcance"]) * alcance_k

func alcance_maior() -> float:
	return maxf(alcance("bordo"), alcance("proa"))

func atrasar(k: float, seg: float) -> void:
	lento = maxf(lento if lento_t > 0.0 else 0.0, k)
	lento_t = maxf(lento_t, seg)

## Valor de um item para este navio: decide a troca automática e as escolhas dos bots.
func grau_de(item: Dictionary) -> int:
	if item["tipo"] == "arma":
		return int(graus[SfDados.d["armas"][item["id"]]["lado"]])
	var l: String = SfDados.d["pecas"][item["id"]]["lugar"]
	return int(SfDados.d["pecas"][pecas[l]]["grau"]) if pecas.has(l) else 0

func lugar_de(item: Dictionary) -> String:
	return SfDados.ficha(item)["lado" if item["tipo"] == "arma" else "lugar"]

func item_em(l: String) -> Dictionary:
	if armas.has(l):
		return {} if armas[l] == "" else {"tipo": "arma", "id": armas[l], "grau": int(graus[l])}
	return {} if pecas.get(l, "") == "" else {"tipo": "peca", "id": pecas[l], "grau": int(SfDados.d["pecas"][pecas[l]]["grau"])}

## O navio em números que dá para ler: nome -> [valor, unidade, +1 se mais é melhor]. Só entra o que existe.
func numeros() -> Dictionary:
	var o := {}
	for l: Array in [["bordo", SfTexto.t("dos lados")], ["proa", SfTexto.t("da frente")]]:
		if armas[l[0]] != "":
			var a: Dictionary = SfDados.d["armas"][armas[l[0]]]
			var q := int(a["balas"]) + ceili(int(a["balas"]) * 0.5 * balas_extra)
			o[SfTexto.t("Dano %s") % l[1]] = [q * float(a["dano"]) * dano_k * (1.0 + float(SfDados.d["grau_dano"]) * (int(graus[l[0]]) - 1)) / (float(a["recarga"]) * recarga_k), SfTexto.t(" por segundo"), 1]
			o[SfTexto.t("Alcance %s") % l[1]] = [alcance(l[0]), " m", 1]
	o["Vida"] = [casco_max, "", 1]
	o["Dano bloqueado"] = [armadura * 100.0, "%", 1]
	o["Velocidade"] = [vel_max, " m/s", 1]
	o["Aceleração"] = [acel, "", 1]
	o["Giro"] = [rad_to_deg(giro_max), SfTexto.t("° por segundo"), 1]
	o["Subida"] = [subida, " m/s", 1]
	o["Conserto sozinho"] = [regen * casco_max, SfTexto.t(" por segundo"), 1]
	o["Tempo de saque"] = [float(SfDados.d["saque"]["seg"]) / saque_k, " s", -1]
	o["Sucata por baú"] = [sucata_k * 100.0, "%", 1]
	o["Dano da tempestade"] = [tempestade_k * 100.0, "%", -1]
	return o

const JEITOS := {"lento": "Deixa o alvo lento", "guia": "Persegue o alvo", "area": "Explode em área", "puxa": "Puxa o alvo", "espalha": "Tiro mais espalhado"}

## O que muda neste navio ao trocar: [{nome, de, para, un, bom}]. de = -1 é novidade sem número.
func comparar(item: Dictionary) -> Array:
	var antes := numeros()
	var guarda := [armas.duplicate(), graus.duplicate(), pecas.duplicate(), casco]
	var tinha := item_em(lugar_de(item))
	equipar(item)
	var depois := numeros()
	armas = guarda[0]
	graus = guarda[1]
	pecas = guarda[2]
	somar()
	casco = guarda[3]
	var o := []
	for k: String in depois:
		var a: float = antes[k][0] if antes.has(k) else 0.0
		var b: float = depois[k][0]
		if absf(b - a) > maxf(absf(a) * 0.004, 0.05):
			o.append({"nome": k, "de": a, "para": b, "un": depois[k][1], "bom": (b > a) == (depois[k][2] > 0)})
	if item["tipo"] == "arma":
		var va: Dictionary = {} if tinha.is_empty() else SfDados.ficha(tinha)
		var nova := SfDados.ficha(item)
		for k: String in JEITOS:
			if nova.has(k) != va.has(k):
				o.append({"nome": JEITOS[k], "de": -1.0, "para": 1.0 if nova.has(k) else 0.0, "un": "", "bom": nova.has(k) == (k != "espalha")})
	o.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["bom"] and not y["bom"])
	return o

func equipar(item: Dictionary) -> void:
	if item["tipo"] == "arma":
		var l: String = SfDados.d["armas"][item["id"]]["lado"]
		armas[l] = item["id"]
		graus[l] = int(item["grau"])
	else:
		pecas[SfDados.d["pecas"][item["id"]]["lugar"]] = item["id"]
	somar()
