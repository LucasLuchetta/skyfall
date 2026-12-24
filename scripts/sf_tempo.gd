class_name SfTempo
## Cronômetro dos testes (--tempos): soma o que cada parte gasta por quadro. Desligado não custa nada.
static var ligado := false
static var modo := ""      ## --rodizio: o que está desligado agora
static var soma := {}      ## nome -> [microssegundos, chamadas, pior]
static func ini() -> int:
	return Time.get_ticks_usec() if ligado else 0
static func fim(nome: String, t0: int) -> void:
	if not ligado:
		return
	var q := Time.get_ticks_usec() - t0
	var s: Array = soma.get_or_add(nome, [0, 0, 0])
	s[0] += q
	s[1] += 1
	s[2] = maxi(s[2], q)
static func relata(quadros: int) -> void:
	var l := soma.keys()
	l.sort_custom(func(a: String, b: String) -> bool: return soma[a][0] > soma[b][0])
	for k: String in l:
		print("foto tempo %-14s %6.2f ms por quadro | %5.1f chamadas por quadro | pior %.1f ms" % [k, soma[k][0] / 1000.0 / quadros, float(soma[k][1]) / quadros, soma[k][2] / 1000.0])
