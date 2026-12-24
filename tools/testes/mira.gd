extends SceneTree
## Joga como pessoa, com teclas: troca de alvo, tiro perfeito, tiro no ângulo morto. Precisa de janela.
## godot --rendering-method mobile --path . -s res://tools/testes/mira.gd -- --comecar --perfil_sf=user://teste_sf.json --saida=pasta
var j: Node
func tecla(k: Key, ap: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = ap
	Input.parse_input_event(e)
func foto(nome: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="):
			root.get_texture().get_image().save_png(a.substr(8) + "/" + nome + ".png")
func arruma(ang: float) -> void:      # dois rivais parados em volta do jogador, longe de tudo
	var p: SfPartida = j.p
	var eu: SfNavio = j.eu
	eu.pos = Vector3(0, 340, 420)
	eu.ant = eu.pos
	eu.rumo = 0.0
	eu.rumo_ant = 0.0
	eu.andar = 0.0
	eu.casco = eu.casco_max
	for k in 2:
		var m: SfNavio = p.navios[k + 1]
		m.pos = eu.pos + Vector3(cos(ang), 0, sin(ang)).rotated(Vector3.UP, 0.35 * k) * (90.0 + 15 * k)
		m.ant = m.pos
		m.casco = m.casco_max
func _initialize() -> void:
	await process_frame
	await process_frame
	j = load("res://scenes/jogo.tscn").instantiate()
	root.add_child(j)
	await create_timer(1.5).timeout
	tecla(KEY_SPACE, true); tecla(KEY_SPACE, false)
	await create_timer(0.5).timeout
	var p: SfPartida = j.p
	var eu: SfNavio = j.eu
	var perf := [0]
	p.habilidade.connect(func(n: SfNavio, id: String, _x: Dictionary) -> void: if n == eu and id == "perfeito": perf[0] += 1)
	for caso: Array in [["costado", PI / 2], ["proa", 0.0]]:
		arruma(caso[1])
		await create_timer(1.6).timeout
		arruma(caso[1])
		await create_timer(0.1).timeout
		var a1: Variant = eu.alvo
		tecla(KEY_TAB, true); tecla(KEY_TAB, false)
		await create_timer(0.3).timeout
		print("TESTE %s: alvo %s, depois do Tab %s" % [caso[0], a1.nome if a1 else "-", eu.alvo.nome if eu.alvo else "-"])
		print("TESTE %s: alvo do Tab a %.0f m, alcança: %s" % [caso[0], eu.pos.distance_to(eu.alvo.pos), p.alcanca(eu, eu.alvo, "bordo")])
		j._escolhido = p.navios[1]
		await create_timer(0.6).timeout
		var antes := eu.dano_feito
		tecla(KEY_SPACE, true)
		var limite := Time.get_ticks_msec() + 3000
		while eu.carga < 0.3 and Time.get_ticks_msec() < limite: await process_frame
		foto("mira_" + caso[0])
		while eu.carga < 1.0 and Time.get_ticks_msec() < limite: await process_frame
		await process_frame
		foto("firme_" + caso[0])
		tecla(KEY_SPACE, false)
		await create_timer(1.75).timeout
		foto("salva_" + caso[0])
		await create_timer(0.3).timeout
		print("TESTE %s: dano %.0f, perfeitos %d" % [caso[0], eu.dano_feito - antes, perf[0]])
	# aviso de alcance: longe, vindo e dentro; e o mapa
	for caso: Array in [["longe", 215.0], ["dentro", 110.0]]:
		arruma(PI / 2)
		for k in 2:
			var m: SfNavio = p.navios[k + 1]
			m.pos = eu.pos + (m.pos - eu.pos).normalized() * float(caso[1])
			m.ant = m.pos
		eu.alvo = p.navios[1]
		j._escolhido = p.navios[1]
		await create_timer(0.12 if caso[0] == "dentro" else 0.4).timeout
		foto("alc_" + caso[0])
	eu.casco = eu.casco_max * 0.26
	await create_timer(0.3).timeout
	foto("vida")
	tecla(KEY_M, true)
	await create_timer(0.4).timeout
	foto("mapa")
	quit()
