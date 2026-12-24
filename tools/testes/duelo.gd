extends SceneTree
## Duelo de uma "pessoa" (bot com as regras de pessoa) contra um bot, começando a 90 m: em quanto tempo alguém cai e quem ganha.
## godot --headless --path . -s res://tools/testes/duelo.gd -- DUELOS SEMENTE [multiplica_dano cura_do_kit perfeito dano_dos_bots avaria]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var k := float(a[2]) if a.size() > 2 else 1.0
	var cl := ["galeao", "corveta", "junco", "fantasma"]
	var tempos := []
	var ganhei := 0
	var nada := 0
	var por := {}
	var metas := {}
	var m := {"seg": 0.0, "tiros": 0, "certos": 0, "dano": 0.0, "cura": 0.0, "no_alcance": 0.0, "carregando": 0.0, "dist": 0.0, "carga": 0.0, "salvas": 0}
	for g in int(a[0]):
		var p := SfPartida.new(int(a[1]) + g, 1, cl[g % 4], "prototipo")
		if g == 0 and k != 1.0:
			for x: Dictionary in p.d["armas"].values():
				x["dano"] *= k
			for c: Dictionary in p.d["classes"].values():
				for h: String in ["h1", "h2"]:
					if c[h].has("dano"):
						c[h]["dano"] *= k
			p.d["tiro"]["trava_golpe"] /= k
			p.d["navio"]["kit_cura"] = float(a[3])
			p.d["tiro"]["perfeito_dano"] = float(a[4])
			p.d["bots"]["dano"] = float(a[5])
			p.d["navio"]["avaria"][1] = float(a[6])
		p.d["bots"]["calma"] = 0.0
		p.baus.clear()
		p.feras.clear()
		var eu: SfNavio = null
		var ele: SfNavio = null
		for n in p.navios:
			if n.humano:
				eu = n
			elif ele == null and n.classe == cl[(g / 4) % 4]:
				ele = n
		for n in p.navios:
			if n != eu and n != ele:
				n.vivo = false
		for n: SfNavio in [eu, ele]:
			n.pos = Vector3(0, p.alt_max * 0.75, 0 if n == eu else 90)
			n.ant = n.pos
		var b := {eu: SfBot.new(p, eu, g), ele: SfBot.new(p, ele, g + 500)}
		b[eu].coragem = 9.0      # quem joga sempre vai para cima
		p.atirou.connect(func(b2: Dictionary) -> void:
			if b2["de"] == eu:
				m["tiros"] += 1
				if b2["ordem"] == 0:
					m["salvas"] += 1
					m["carga"] += eu.carga)
		p.acertou.connect(func(al: Variant, _o: Vector3, d2: float, _e: int, de: SfNavio) -> void:
			if de == eu and al == ele:
				m["certos"] += 1
				m["dano"] += d2)
		var ini := p.t
		while eu.vivo and ele.vivo and p.t < ini + 140.0:
			p.passo(p.navios.map(func(n: SfNavio) -> SfComando: return b[n].ordem(1.0 / 30.0) if b.has(n) else SfComando.new()), 1.0 / 30.0)
			m["seg"] += 1.0 / 30.0
			for q: Array in [["eu", eu], ["ele", ele]]:
				var kk: String = q[0] + " " + b[q[1]].meta
				metas[kk] = metas.get(kk, 0.0) + 1.0 / 30.0
			m["dist"] += eu.pos.distance_to(ele.pos) / 30.0
			m["no_alcance"] += float(eu.alvo == ele and p.pode_atirar(eu, p.bateria(eu, ele))) / 30.0
			m["carregando"] += float(eu.carga > 0.0) / 30.0
		if eu.vivo and ele.vivo:
			nada += 1
			continue
		tempos.append(p.t - ini)
		ganhei += int(eu.vivo)
		var c: Array = por.get_or_add(eu.classe, [0, 0])
		c[0] += int(eu.vivo)
		c[1] += 1
	tempos.sort()
	print("duelo: cai em %.0f s (metade entre %.0f e %.0f) | pessoa ganha %d%% | %d de %d sem queda em 140 s | %s" % [tempos[tempos.size() / 2], tempos[tempos.size() / 4], tempos[tempos.size() * 3 / 4], 100 * ganhei / tempos.size(), nada, int(a[0]), por])
	print("   por minuto: %.0f salvas, acerta %d%%, dano %.0f | tempo com o lado e o alcance certos %d%%, firmando %d%% | distância média %.0f m | firmeza ao soltar %.2f" % [60.0 * m["salvas"] / m["seg"], 100 * m["certos"] / maxi(1, m["tiros"]), 60.0 * m["dano"] / m["seg"], 100.0 * m["no_alcance"] / m["seg"], 100.0 * m["carregando"] / m["seg"], m["dist"] / m["seg"], m["carga"] / maxi(1, m["salvas"])])
	for q: String in metas:
		metas[q] = "%d%%" % (100.0 * metas[q] / m["seg"])
	print("   o que faziam: ", metas)
	quit()
