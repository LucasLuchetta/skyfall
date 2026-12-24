class_name SfPerfil
extends RefCounted
## Progresso do jogador no Skyfall: experiência, totais, conquistas e pintura escolhida. Só enfeita, nunca dá vantagem.

const ARQUIVO := "user://skyfall_perfil.json"
static var arquivo := ARQUIVO      ## testes usam outro: --perfil_sf=user://teste.json
static var _d := {}

static func dados() -> Dictionary:
	if _d.is_empty():
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--perfil_sf="):
				arquivo = a.substr(12)
		_d = {"xp": 0, "partidas": 0, "vitorias": 0, "abates": 0, "baus": 0, "dragoes": 0, "melhor": 0, "pintura": "turquesa", "feitos": [], "guia": false, "nome": "", "idioma": ""}
		if FileAccess.file_exists(arquivo):
			var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(arquivo))
			if lido is Dictionary:
				for k: String in _d:
					if lido.has(k) and (typeof(lido[k]) == typeof(_d[k]) or (lido[k] is float and _d[k] is int)):
						_d[k] = lido[k]
			else:      # arquivo estragado: guarda uma cópia em vez de apagar
				DirAccess.copy_absolute(arquivo, arquivo + ".estragado")
	return _d

static func salvar() -> void:
	var f := FileAccess.open(arquivo + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(_d, "\t"))
	f.close()
	DirAccess.rename_absolute(arquivo + ".tmp", arquivo)

const NOME_MAX := 16
static func nome() -> String:
	var n := limpar_nome(dados()["nome"])
	if n == "":
		n = SfTexto.t("Capitão %d") % randi_range(100, 999)
		mudar("nome", n)
	return n

## Nome que vem de fora ou do teclado: curto e sem caracteres de controle.
static func limpar_nome(s: Variant) -> String:
	var o := ""
	for c in str(s).left(64):
		if c.unicode_at(0) >= 32 and c.unicode_at(0) != 127 and not (c.unicode_at(0) >= 0x200b and c.unicode_at(0) <= 0x202e):
			o += c
	return o.strip_edges().left(NOME_MAX)

static func mudar(k: String, v: Variant) -> void:
	dados()[k] = v
	salvar()

const PATENTES := [[1, "Grumete"], [3, "Marujo"], [6, "Contramestre"], [10, "Imediato"], [15, "Capitão"], [22, "Comodoro"], [30, "Almirante"]]
static func patente(n: int) -> String:
	var o := ""
	for p: Array in PATENTES:
		if n >= int(p[0]):
			o = p[1]
	return o

## {nivel, tem, falta, patente}
static func nivel(xp: int = -1) -> Dictionary:
	var g: Dictionary = SfDados.d["progresso"]
	var x := int(dados()["xp"]) if xp < 0 else xp
	var n := 1
	var custo := int(g["nivel_base"])
	while x >= custo:
		x -= custo
		n += 1
		custo = int(g["nivel_base"]) + int(g["nivel_mais"]) * (n - 1)
	return {"nivel": n, "tem": x, "falta": custo, "patente": SfTexto.t(patente(n))}

static func pinturas() -> Dictionary:
	return SfDados.d["progresso"]["pinturas"]

static func tem_pintura(id: String) -> bool:
	var f: Dictionary = pinturas()[id]
	return f["feito"] in dados()["feitos"] if f.has("feito") else nivel()["nivel"] >= int(f["nivel"])

static func como_ganhar(id: String) -> String:
	var f: Dictionary = pinturas()[id]
	return SfTexto.t("Conquista: %s") % SfDados.d["progresso"]["feitos"][f["feito"]]["texto"] if f.has("feito") else SfTexto.t("Chegue ao nível %d") % int(f["nivel"])

static func pintura() -> String:
	var id: String = dados()["pintura"]
	return id if pinturas().has(id) and tem_pintura(id) else "turquesa"

## Soma a partida de `n`. Devolve {linhas: [[texto, xp]], xp, antes, depois, novos: [texto]}.
static func registrar(n: SfNavio, venceu: bool, equipes: int) -> Dictionary:
	var g: Dictionary = SfDados.d["progresso"]
	var x: Dictionary = g["xp"]
	var d := dados()
	var antes := nivel()
	var tinha := pinturas().keys().filter(tem_pintura)
	var linhas := [[SfTexto.t("Vitória") if venceu else SfTexto.t("%dº lugar") % n.lugar_final, int(x["vitoria"]) if venceu else roundi(float(x["lugar"]) * (1.0 - float(n.lugar_final) / maxf(equipes, 1.0))) + int(x["partida"])]]
	for l: Array in [[SfTexto.t("Navios afundados"), n.abates, "abate"], [SfTexto.t("Baús abertos"), n.baus, "bau"], [SfTexto.t("Dragões abatidos"), n.dragoes, "dragao"]]:
		if l[1] > 0:
			linhas.append([SfTexto.t("%s: %d") % [l[0], l[1]], int(l[1]) * int(x[l[2]])])
	var ganho: int = linhas.reduce(func(s: int, l: Array) -> int: return s + int(l[1]), 0)
	d["xp"] = int(d["xp"]) + ganho
	d["partidas"] = int(d["partidas"]) + 1
	d["vitorias"] = int(d["vitorias"]) + int(venceu)
	for k: String in ["abates", "baus", "dragoes"]:
		d[k] = int(d[k]) + int(n.get(k))
	if int(d["melhor"]) == 0 or n.lugar_final < int(d["melhor"]):
		d["melhor"] = 1 if venceu else n.lugar_final
	var novos: Array = []
	for id: String in g["feitos"]:
		var f: Dictionary = g["feitos"][id]
		if not id in d["feitos"] and int(d[f["conta"]]) >= int(f["meta"]):
			(d["feitos"] as Array).append(id)
			novos.append(SfTexto.t("Conquista: %s") % f["nome"])
	for id: String in pinturas():
		if not id in tinha and tem_pintura(id):
			novos.append(SfTexto.t("Pintura nova: %s") % pinturas()[id]["nome"])
	salvar()
	return {"linhas": linhas, "xp": ganho, "antes": antes, "depois": nivel(), "novos": novos}
