class_name SfDados
extends RefCounted
## data/skyfall.json, carregado uma vez.

static var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skyfall.json"))
const CORES := [Color(0.8, 0.84, 0.9), Color(0.72, 0.9, 0.62), Color(0.42, 0.72, 1.0), Color(1.0, 0.66, 0.22)]      ## por grau

static func nome_item(i: Dictionary) -> String:
	return ficha(i)["nome"] + (["", "", " II", " III"][int(i["grau"])] if i["tipo"] == "arma" else "")

static func ficha(i: Dictionary) -> Dictionary:
	return d["armas" if i["tipo"] == "arma" else "pecas"][i["id"]]

const LUGAR := {"bordo": "Canhões dos lados", "proa": "Arma da frente", "motor": "Motor", "blindagem": "Blindagem", "arsenal": "Arsenal", "porao": "Porão"}
static func lugar(l: String) -> String:
	return SfTexto.t(LUGAR[l])

const GRAU := ["", "comum", "rara", "lendária"]
const CURTO := {"dano": "dano", "alcance": "alcance", "recarga": "recarga", "casco": "vida", "armadura": "bloqueio", "vel": "veloz", "giro": "giro", "subida": "subida", "saque": "saque", "tempestade": "abrigo"}
## O principal do item em duas palavras, para a barra de baixo.
static func curto(i: Dictionary) -> String:
	var f := ficha(i)
	if i["tipo"] == "arma":
		return f["nome"].split(" ")[-1].capitalize().to_lower()
	if f.has("balas"):
		return SfTexto.t("+50% balas")
	for k: String in CURTO:
		if f.has(k) and float(f[k]) > 0.0:
			return "+%d%% %s" % [roundi(float(f[k]) * 100.0), SfTexto.t(CURTO[k])]
	return ""

const TEXTOS := {"vel": "velocidade", "giro": "giro", "acel": "aceleração", "subida": "subida", "casco": "vida", "armadura": "de dano bloqueado", "dano": "dano", "alcance": "alcance", "recarga": "recarga mais rápida", "saque": "saque mais rápido", "sucata": "sucata", "tempestade": "proteção na tempestade"}
static func efeito(i: Dictionary) -> String:
	var f := ficha(i)
	var o: PackedStringArray = []
	if i["tipo"] == "arma":
		var k := 1.0 + float(d["grau_dano"]) * (int(i["grau"]) - 1)
		o.append(SfTexto.t("%d x %d de dano, alcance %d") % [int(f["balas"]), roundi(float(f["dano"]) * k), int(f["alcance"])])
		if f.has("puxa"): o.append(SfTexto.t("puxa o alvo"))
		elif f.has("lento"): o.append(SfTexto.t("deixa lento"))
		if f.has("area"): o.append(SfTexto.t("explode em área"))
		if f.has("guia"): o.append(SfTexto.t("persegue"))
		return ", ".join(o)
	for k: String in TEXTOS:
		if f.has(k):
			o.append("%+d%% %s" % [roundi(float(f[k]) * 100.0), SfTexto.t(TEXTOS[k])])
	if f.has("balas"): o.append(SfTexto.t("+%d%% de balas por salva") % (int(f["balas"]) * 50))
	if f.has("regen"): o.append(SfTexto.t("regenera fora de combate"))
	return ", ".join(o)
