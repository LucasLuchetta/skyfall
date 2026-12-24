extends "res://tools/testes/mira.gd"
## Fichas de item na tela e teclas G, F e I. Precisa de janela; mesmos argumentos de mira.gd.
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
	arruma(PI / 2)
	var d := func(id: String) -> void: p.receber(eu, {"tipo": "arma" if SfDados.d["armas"].has(id) else "peca", "id": id, "grau": 2 if SfDados.d["armas"].has(id) else int(SfDados.d["pecas"][id]["grau"])})
	d.call("leme")
	d.call("viga")
	await create_timer(0.5).timeout
	foto("it_ganho")
	d.call("rebites")
	d.call("metralha")
	d.call("helice")
	await create_timer(0.5).timeout
	foto("it_troca")
	print("TESTE oferta ", eu.oferta.get("id", "-"), " na fila ", eu.ofertas.size())
	tecla(KEY_F, true); tecla(KEY_F, false)
	await create_timer(0.4).timeout
	print("TESTE F: arma ", eu.armas["bordo"], ", agora oferta ", eu.oferta.get("id", "-"))
	foto("it_troca2")
	tecla(KEY_G, true); tecla(KEY_G, false)
	await create_timer(0.4).timeout
	print("TESTE G: motor ", eu.pecas["motor"], ", oferta ", eu.oferta.get("id", "-"))
	d.call("foguete")
	tecla(KEY_I, true)
	await create_timer(0.4).timeout
	foto("it_navio")
	quit()
