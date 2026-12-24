extends SceneTree
## Quanto custa derrubar alguém: junta os danos seguidos em cada navio numa "briga" e vê como ela acaba.
## godot --headless --path . -s res://tools/testes/matar.gd -- PARTIDAS SEMENTE [multiplica_dano cura_do_kit perfeito dano_dos_bots avaria]
## "eu" é um bot no lugar da pessoa, com as regras de pessoa.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var k := float(a[2]) if a.size() > 2 else 1.0
	var tempos := []
	var fim := {"queda": 0, "escapou": 0}
	var dur := []
	var meu := {"abates": 0, "brigas": 0, "tempo": [], "sofri": [], "partidas": 0}
	var restam := []      # vivos no começo da segunda e da terceira fase
	for g in int(a[0]):
		var p := SfPartida.new(int(a[1]) + g, 1, ["galeao", "corveta", "junco", "fantasma"][g % 4], "prototipo")
		if g == 0 and k != 1.0:
			for x: Dictionary in p.d["armas"].values() + p.d["feras"].values():
				x["casco" if x.has("casco") else "dano"] *= k
			for c: Dictionary in p.d["classes"].values():
				for h: String in ["h1", "h2"]:
					if c[h].has("dano"):
						c[h]["dano"] *= k
			p.d["tiro"]["trava_golpe"] /= k
			p.d["navio"]["kit_cura"] = float(a[3])
			p.d["tiro"]["perfeito_dano"] = float(a[4])
			p.d["bots"]["dano"] = float(a[5])
			p.d["navio"]["avaria"][1] = float(a[6])
		var eu: SfNavio = p.navios.filter(func(n: SfNavio) -> bool: return n.humano)[0]
		var bots := []
		for i in p.navios.size():
			bots.append(SfBot.new(p, p.navios[i], g * 100 + i))
		var br := {}      # navio -> [início, último golpe]
		p.acertou.connect(func(al: Variant, _o: Vector3, _d: float, _e: int, de: SfNavio) -> void:
			if al is SfNavio and de:
				if not br.has(al):
					br[al] = [p.t, p.t, false]
				br[al][1] = p.t
				if de == eu:
					br[al][2] = true)
		p.afundou.connect(func(n: SfNavio, _por: SfNavio) -> void:
			if br.has(n):
				tempos.append(p.t - br[n][0])
				fim["queda"] += 1
				if _por == eu:
					meu["abates"] += 1
					meu["tempo"].append(p.t - br[n][0])
				if br[n][2]:
					meu["brigas"] += 1
				if n == eu:
					meu["sofri"].append(p.t - br[n][0])
				br.erase(n))
		var v := {}
		while not p.fim and p.t < 1200.0:
			p.passo(bots.map(func(b: SfBot) -> SfComando: return b.ordem(1.0 / 30.0)), 1.0 / 30.0)
			if not v.has(p.fase):
				v[p.fase] = p.vivos()
			for n: SfNavio in br.keys():
				if p.t - br[n][1] > 8.0:
					fim["escapou"] += 1
					if br[n][2]:
						meu["brigas"] += 1
					br.erase(n)
		dur.append(p.t)
		restam.append([v.get(1, 0), v.get(2, 0), v.get(3, 0)])
	tempos.sort()
	dur.sort()
	var soma := [0.0, 0.0, 0.0]
	for r: Array in restam:
		for i in 3:
			soma[i] += float(r[i]) / restam.size()
	print("dano x%.1f: briga acaba em queda %d%% (de %d) | até cair: mediana %.0f s, 1 em 4 em até %.0f s | partida %.0f s | vivos nas fases 2, 3, 4: %.1f %.1f %.1f" % [k, 100 * fim["queda"] / maxi(1, fim["queda"] + fim["escapou"]), fim["queda"] + fim["escapou"], tempos[tempos.size() / 2], tempos[tempos.size() / 4], dur[dur.size() / 2], soma[0], soma[1], soma[2]])
	for q: String in ["tempo", "sofri"]:
		meu[q].sort()
		meu[q] = "%.0f s" % meu[q][meu[q].size() / 2] if meu[q] else "-"
	print("  no lugar da pessoa: %.1f abates por partida, %d%% das brigas minhas viram abate, em %s; eu caio em %s" % [float(meu["abates"]) / int(a[0]), 100 * meu["abates"] / maxi(1, meu["brigas"]), meu["tempo"], meu["sofri"]])
	quit()
