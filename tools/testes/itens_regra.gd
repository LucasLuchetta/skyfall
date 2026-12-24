extends SceneTree
## Regras dos itens: comparar não pode mexer no navio; toda dupla de peças tem de dar equipar, sucata ou pergunta certa.
## godot --headless --path . -s res://tools/testes/itens_regra.gd
func _init() -> void:
	var p := SfPartida.new(3, 1, "galeao", "prototipo")
	var todos := []
	for id: String in SfDados.d["pecas"]:
		todos.append({"tipo": "peca", "id": id, "grau": int(SfDados.d["pecas"][id]["grau"])})
	for id: String in SfDados.d["armas"]:
		for g in [1, 2, 3]:
			todos.append({"tipo": "arma", "id": id, "grau": g})
	var conta := {"equipa": 0, "sucata": 0, "pergunta": 0}
	var erros := 0
	for a: Dictionary in todos:
		for b: Dictionary in todos:
			var n := SfNavio.new("galeao", Vector3.ZERO, 0.0)
			if n.lugar_de(a) != n.lugar_de(b):
				continue
			n.equipar(a)
			n.casco *= 0.5
			var antes := str([n.numeros(), n.casco, n.armas, n.graus, n.pecas])
			var l := n.comparar(b)
			erros += int(antes != str([n.numeros(), n.casco, n.armas, n.graus, n.pecas]))
			var bons := l.filter(func(x: Dictionary) -> bool: return x["bom"]).size()
			var suc := n.sucata
			p.receber(n, b)
			var virou: String = "pergunta" if not n.oferta.is_empty() else ("sucata" if n.sucata > suc else "equipa")
			conta[virou] += 1
			var certo := "sucata" if bons == 0 else ("equipa" if bons == l.size() else "pergunta")
			if virou != certo:
				erros += 1
				print("ERRO ", a["id"], " -> ", b["id"], " ", virou, " devia ", certo)
	# duas perguntas no mesmo baú: a segunda espera a vez
	var m := SfNavio.new("galeao", Vector3.ZERO, 0.0)
	for id: String in ["leme", "polvora"]: p.receber(m, {"tipo": "peca", "id": id, "grau": 1})
	for id: String in ["helice", "mira"]: p.receber(m, {"tipo": "peca", "id": id, "grau": 2})
	var primeira: String = m.oferta["id"]
	var o := SfComando.new()
	o.recusar = true
	p._saquear(m, o, 0.03)
	var segunda: String = m.oferta.get("id", "-")
	o = SfComando.new()
	o.pegar = true
	p._saquear(m, o, 0.03)
	print("fila: %s recusada, depois %s aceita; ficou %s" % [primeira, segunda, m.pecas])
	print("duplas: ", conta, " | erros: ", erros)
	quit()
