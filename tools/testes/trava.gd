extends SceneTree
## Quantas balas acertam conforme a trava da mira e a distância; e quanto demora para travar.
## godot --headless --path . -s res://tools/testes/trava.gd
func _init() -> void:
	for dist: float in [50.0, 90.0, 130.0]:
		var linha := "%3.0f m: " % dist
		for carga: float in [0.15, 0.4, 0.7, 0.95, 1.0]:
			var hits := [0, 0]
			for rep in 14:
				var p := SfPartida.new(3 + rep, 1, "galeao", "prototipo")
				p.ilhas.clear()
				p.feras.clear()
				p._todos_l = p.navios.duplicate()
				var eu: SfNavio = p.navios[0]
				var ele: SfNavio = p.navios[1]
				var o := []
				for i in p.navios.size():
					o.append(SfComando.new())
					p.navios[i].andar = 0.0
					p.navios[i].pos = Vector3(900, 340, 0).rotated(Vector3.UP, i * 0.5)
				eu.pos = Vector3(0, 340, 0)
				eu.rumo = 0.0
				ele.pos = eu.pos + eu.direita() * dist
				ele.rumo = 0.4      # atravessando na frente
				ele.andar = ele.vel_max * 0.8
				ele.vel = ele.frente() * ele.andar
				o[1].frente = 0.8
				o[0].alvo = ele
				eu.carga = carga
				p.atirou.connect(func(b: Dictionary) -> void: hits[1] += int(b["de"] == eu))
				p.acertou.connect(func(a: Variant, _x: Vector3, _d: float, _e: int, de: SfNavio) -> void: hits[0] += int(de == eu and a == ele))
				for k in 60:
					p.passo(o, 1.0 / 30.0)
			linha += "trava %3.0f%% acerta %3.0f%% | " % [carga * 100, 100.0 * hits[0] / maxf(hits[1], 1)]
		print(linha)
	quit()
