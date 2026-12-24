extends SceneTree
## Joga partidas só com bots, sem janela, e resume duração, colocação por classe e causas de queda.
## godot --headless --path . -s res://tools/testes/arena.gd -- partidas semente tamanho_da_equipe

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var quantas := int(a[0]) if a.size() > 0 else 10
	var semente := int(a[1]) if a.size() > 1 else 1
	var tam := int(a[2]) if a.size() > 2 else 1
	var dur := []
	var classe := {}
	var total := {"tempestade": 0, "tiro": 0, "baus": 0, "feras": 0, "batidas": 0, "primeira": [], "no_topo_do_ceu": 0.0}
	var sobe := [0.0, 0.0, 0.0, 0]      # em briga: metros na vertical, metros na horizontal, segundos; e trocas de sentido
	var zigue := 0
	var vivo_s := 0.0
	var trocas := {}
	var colado := 0.0      # segundos-navio com o casco dentro de outro
	var ini := Time.get_ticks_msec()
	for k in quantas:
		var p := SfPartida.new(semente + k, tam, "", a[3] if a.size() > 3 else "prototipo")
		if OS.get_environment("ALTURA") == "antiga":      # comparação: como era antes de limitar a subida
			for x: SfNavio in p.navios:
				x.subida *= 25.0 / float(p.d["navio"]["subida"])
			p.d["navio"]["subida_acel"] = 34.0
			p.d["navio"]["subida_freio"] = 0.0
			p.alt_max = 600.0
			p.teto = 600.0
		var bots := []
		for i in p.navios.size():
			bots.append(SfBot.new(p, p.navios[i], (semente + k) * 100 + i))
		p.bau_aberto.connect(func(_b: SfBau, _n: SfNavio, _s: int, _i: Array) -> void: total["baus"] += 1)
		p.fera_caiu.connect(func(_f: SfFera, _n: SfNavio) -> void: total["feras"] += 1)
		p.batida.connect(func(_n: SfNavio, _f: float) -> void: total["batidas"] += 1)
		var pri := [0.0]
		p.afundou.connect(func(n: SfNavio, _por: SfNavio) -> void:
			total["tempestade" if n.fora_combate > 6.0 else "tiro"] += 1
			if pri[0] == 0.0: pri[0] = p.t)
		while not p.fim and p.t < 2400.0:
			p.passo(bots.map(func(b: SfBot) -> SfComando: return b.ordem(1.0 / 30.0)), 1.0 / 30.0)
			for n in p.navios:
				if not n.vivo:
					continue
				var sz := 1 if n.subir > 3.0 else (-1 if n.subir < -3.0 else 0)
				vivo_s += 1.0 / 30.0
				if sz != 0:      # zigue-zague: inverteu menos de 6 s depois de ir para o outro lado
					if sz == -int(n.get_meta("sz", 0)) and p.t - float(n.get_meta("sz_t", -99.0)) < 6.0:
						zigue += 1
					n.set_meta("sz", sz)
					n.set_meta("sz_t", p.t)
				var bot: SfBot = bots[p.navios.find(n)]
				if bot and bot.meta == "briga" and n.alvo is SfNavio:
					sobe[0] += absf(n.vel.y) / 30.0
					sobe[1] += Vector2(n.vel.x, n.vel.z).length() / 30.0
					sobe[2] += 1.0 / 30.0
					var s := 1 if n.vel.y > 3.0 else (-1 if n.vel.y < -3.0 else 0)
					if s != 0:
						sobe[3] += int(s == -int(n.get_meta("sent", 0)))
						n.set_meta("sent", s)
					var s2 := 1 if n.subir > 3.0 else (-1 if n.subir < -3.0 else 0)
					if s2 != 0:
						if s2 == -int(n.get_meta("sent2", 0)):
							var pq := "ilha" if bot.motivo == "ilha" or n.get_meta("mot", "") == "ilha" else bot.motivo
							trocas[pq] = trocas.get(pq, 0) + 1
						n.set_meta("sent2", s2)
						n.set_meta("mot", bot.motivo)
				for m in p.navios:
					if m != n and m.vivo and m.pos.distance_to(n.pos) < (m.raio + n.raio) * 0.8:
						colado += 1.0 / 30.0
						break
		dur.append(p.t)
		total["primeira"].append(pri[0])
		for n in p.navios:
			var c: Dictionary = classe.get_or_add(n.classe, {"n": 0, "v": 0, "lugar": 0.0, "abates": 0, "dano": 0.0, "pecas": 0})
			c["n"] += 1
			c["v"] += int(n.equipe == p.equipe_vencedora)
			c["lugar"] += n.lugar_final
			c["abates"] += n.abates
			c["dano"] += n.dano_feito
			c["pecas"] += n.pecas.size()
	dur.sort()
	print("duração: menor %.0f, mediana %.0f, maior %.0f s | 1ª queda média %.0f s | %.1f s de cálculo por partida" % [dur[0], dur[dur.size() / 2], dur[-1], total["primeira"].reduce(func(s: float, x: float) -> float: return s + x, 0.0) / quantas, (Time.get_ticks_msec() - ini) / 1000.0 / quantas])
	total.erase("primeira")
	print("por partida em briga: subida %.0f%% do percurso, %.1f trocas sobe/desce por minuto | dentro de outro navio %.0f s" % [100.0 * sobe[0] / maxf(sobe[0] + sobe[1], 1.0), 60.0 * sobe[3] / maxf(sobe[2], 1.0), colado / quantas])
	print("zigue-zague de altura por navio: %.1f por minuto" % (60.0 * zigue / vivo_s))
	print("trocas em briga por decisão do bot, por minuto: ", trocas.keys().map(func(x: String) -> String: return "%s %.1f" % [x, 60.0 * trocas[x] / maxf(sobe[2], 1.0)]))
	print("por partida: ", total.keys().map(func(x: String) -> String: return "%s %.1f" % [x, float(total[x]) / quantas]))
	for c: String in classe:
		var x: Dictionary = classe[c]
		var q := float(x["n"])
		print("%-9s vitória %4.1f%%  lugar %.1f  abates %.2f  dano %4.0f  peças %.1f" % [c, 100.0 * x["v"] / q, x["lugar"] / q, x["abates"] / q, x["dano"] / q, x["pecas"] / q])
	quit()
