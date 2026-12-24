class_name SfGuia
extends RefCounted
## Primeira partida: um passo por vez, cumprido jogando. Some quando todos foram feitos e não volta.

const PASSOS := [
	["W S", "Acelere com W e vire com A e D"],
	["Q E", "Suba com Q e desça com E"],
	["", "Siga um facho de luz e pare junto ao baú para saquear"],
	["Z X C", "Gaste sucata: canhões, motor ou casco"],
	["Espaço", "Vire o costado para o inimigo, segure e solte quando o anel ficar verde"],
	["", "Segure M e fique dentro do círculo branco: a tempestade fecha até ele"]]
var i := 0
var _t := 0.0
var feito_t := 0.0      ## segundos mostrando o passo recém-cumprido

func passo(p: SfPartida, n: SfNavio, dt: float) -> void:
	if feito_t > 0.0:
		feito_t -= dt
		if feito_t <= 0.0:
			i += 1
			_t = 0.0
			if i >= PASSOS.size():
				SfPerfil.mudar("guia", true)
		return
	if i >= PASSOS.size() or not n.vivo:
		return
	var ok := false
	match i:
		0: _t += dt * float(n.andar > n.vel_max * 0.6)
		1: _t += dt * float(absf(n.vel.y) > 5.0)
		2: ok = n.baus > 0
		3: ok = n.melhorias.values().any(func(m: int) -> bool: return m > 0)
		4: ok = n.dano_feito > 0.0
		5: _t += dt * 0.4 * float(Vector2(n.pos.x, n.pos.z).distance_to(p.prox_olho) < p.prox_raio())
	if ok or _t > 1.6:
		feito_t = 1.4
