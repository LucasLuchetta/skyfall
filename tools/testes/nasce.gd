extends SceneTree
func _init() -> void:
	for mapa in ["prototipo", "grande"]:
		for tam in [1, 3]:
			var perto := []; var ilha := []; var baus := []
			for s in 12:
				var p := SfPartida.new(s, tam, "galeao", mapa)
				for n in p.navios:
					var q := INF; var b := 0
					for m in p.navios:
						if m.equipe != n.equipe: q = minf(q, m.pos.distance_to(n.pos))
					for x in p.baus:
						if x.pos.distance_to(n.pos) < 260: b += 1
					perto.append(q); baus.append(b)
			perto.sort(); baus.sort()
			print("%s equipe %d | inimigo mais perto: menor %.0f, mediana %.0f | baus a 260 m: menor %d, mediana %d, maior %d" % [mapa, tam, perto[0], perto[perto.size()/2], baus[0], baus[baus.size()/2], baus[-1]])
	quit()
