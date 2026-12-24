class_name SfTexto
extends RefCounted
## Idiomas. O jogo é escrito em português; data/ingles.json traz cada frase em inglês, com o texto em português como chave.
## Frase nova: escreva em português, passe por SfTexto.t() se tiver %s ou %d, e acrescente a linha no arquivo.

const NOMES := {"pt": "português", "en": "English"}
static var _lingua := ""
static var _en: Dictionary = {}
static var _dados: Array = []          ## [dicionário, chave, texto em português] de tudo o que é escrito em skyfall.json
static var faltam: Dictionary = {}     ## testes, com --falta: o que apareceu sem tradução
static var _mede := false

static func lingua() -> String:
	if _lingua == "":
		var l := ""
		var raiz := Engine.get_main_loop() as SceneTree
		if raiz and raiz.root and (raiz.root.has_node("Balance") or not ProjectSettings.has_setting("autoload/Balance")):      # os testes de regra rodam sem o jogo aberto
			l = load("res://scripts/sf_perfil.gd").dados()["idioma"]
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--idioma="):
				l = a.substr(9)
			_mede = _mede or a == "--falta"
		_por(l if NOMES.has(l) else ("pt" if OS.get_locale_language() == "pt" else "en"))
	return _lingua

static func t(s: String) -> String:
	if lingua() == "pt":
		return s
	if _mede and not _en.has(s) and s.length() > 1:
		faltam[s] = true
	return _en.get(s, s)

static func trocar() -> void:
	_por("en" if lingua() == "pt" else "pt")
	load("res://scripts/sf_perfil.gd").mudar("idioma", _lingua)

static func virgula() -> String:
	return "," if lingua() == "pt" else "."

static func _por(l: String) -> void:
	_lingua = l
	if _en.is_empty():
		_en = JSON.parse_string(FileAccess.get_file_as_string("res://data/ingles.json"))
		_juntar(SfDados.d)
	for x: Array in _dados:
		x[0][x[1]] = x[2] if l == "pt" else _en.get(x[2], x[2])

static func _juntar(v: Variant) -> void:
	if v is Dictionary:
		for k: String in v:
			if v[k] is String and k in ["nome", "frase", "papel", "texto"]:
				_dados.append([v, k, v[k]])
			else:
				_juntar(v[k])
	elif v is Array:
		for x: Variant in v:
			_juntar(x)
