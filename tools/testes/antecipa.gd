extends SceneTree
## Regras do tiro antecipado, sem janela: rival vindo, parado e fugindo, em várias distâncias.
## godot --headless --path . -s res://tools/testes/antecipa.gd
func _init() -> void:
	for caso: String in ["vindo", "parado", "fugindo"]:
		for dist: float in [140.0, 165.0, 180.0, 200.0]:
			var p := SfPartida.new(3, 1, "galeao", "prototipo")
			var eu: SfNavio = p.navios[0]
			var ele: SfNavio = p.navios[1]
			for n in p.navios:
				n.pos = Vector3(0, 340, 0) + Vector3(700, 0, 0).rotated(Vector3.UP, n.id)
				n.andar = 0.0
			p.ilhas.clear()
			p.feras.clear()
			p._todos_l = p.navios.duplicate()
			eu.pos = Vector3(0, 340, 0)
			eu.rumo = 0.0
			ele.pos = eu.pos + eu.direita() * dist
			ele.rumo = PI / 2 if caso == "vindo" else -PI / 2      # proa para o jogador, ou para longe
			if ele.frente().dot(eu.pos - ele.pos) < 0.0 and caso == "vindo" or ele.frente().dot(eu.pos - ele.pos) > 0.0 and caso == "fugindo":
				ele.rumo += PI
			ele.andar = ele.vel_max if caso != "parado" else 0.0
			ele.vel = ele.frente() * ele.andar
			var o := []
			for n in p.navios:
				o.append(SfComando.new())
			o[1].frente = 0.0 if caso == "parado" else 1.0
			o[0].alvo = ele
			var disse := p.alcanca(eu, ele, "bordo")
			eu.carga = 0.9
			var antes := eu.dano_feito
			for k in 90:
				p.passo(o, 1.0 / 30.0)
			print("%-8s a %3.0f m (alcance %.0f): mira diz %s, dano %.0f" % [caso, dist, p.alcance_contra(eu, "bordo", ele), "chega" if disse else "não chega", eu.dano_feito - antes])
	quit()
