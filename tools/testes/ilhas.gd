extends SceneTree
## Confere se todas as ilhas couberam e se cabem na altura: godot --headless --path . -s res://tools/testes/ilhas.gd
func _init() -> void:
	for mapa in ["prototipo", "grande"]:
		var quer := 0
		for r: String in SfDados.d["regioes"]:
			quer += int(SfDados.d["regioes"][r]["ilhas"])
		var faltou := {}
		var total := 0
		var alto := 0.0
		var area := 0.0
		var presos := 0
		for s in 20:
			var p := SfPartida.new(s, 1, "", mapa)
			total += p.ilhas.size()
			for r: String in SfDados.d["regioes"]:
				var n := p.ilhas.filter(func(i: Dictionary) -> bool: return i["regiao"] == r).size()
				if n < int(SfDados.d["regioes"][r]["ilhas"]):
					faltou[r] = faltou.get(r, 0) + int(SfDados.d["regioes"][r]["ilhas"]) - n
			for i in p.ilhas:
				area += PI * i["raio"] * i["raio"]
				alto = maxf(alto, i["pos"].y + i["pico"])
				for t_: Array in i["torres"]:
					alto = maxf(alto, t_[2])
			for b in p.baus:
				presos += int(b.pos.y + 12.0 > p.alt_max)
		print("%s: %.1f de %d ilhas, faltou em 20 mapas %s | ponto mais alto %.0f de %.0f m | %.0f%% do mapa é ilha | baús acima do teto %d" % [mapa, total / 20.0, quer, faltou, alto, SfDados.d["mapas"][mapa]["alt_max"], 100.0 * area / 20.0 / (PI * pow(SfDados.d["mapas"][mapa]["raio"], 2)), presos])
	quit()
