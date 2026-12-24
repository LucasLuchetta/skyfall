class_name SfFera
extends RefCounted
## Criatura que guarda um lugar. Voa em círculos e ataca quem chega perto.

var id := 0
var tipo := "arraia"
var equipe := -1
var f: Dictionary
var nome := ""
var pos := Vector3.ZERO
var ant := Vector3.ZERO
var vel := Vector3.ZERO
var rumo := 0.0
var rumo_ant := 0.0
var centro := Vector3.ZERO
var volta := 40.0
var ang := 0.0
var casco := 1.0
var casco_max := 1.0
var raio := 5.0
var vivo := true
var espera := 1.0
var oculto_t := 0.0
var alvo: SfNavio = null

func _init(p_tipo: String, p_centro: Vector3, p_volta: float, p_ang: float) -> void:
	tipo = p_tipo
	f = SfDados.d["feras"][tipo]
	nome = f["nome"]
	casco_max = float(f["casco"])
	casco = casco_max
	raio = float(f["raio"])
	centro = p_centro
	volta = p_volta
	ang = p_ang
	pos = centro + Vector3(cos(ang), 0, sin(ang)) * volta
	ant = pos

func fracao() -> float:
	return casco / casco_max

func meia_quilha() -> float:
	return raio * 0.6

func frente() -> Vector3:
	return Vector3(cos(rumo), 0.0, -sin(rumo))

func atrasar(_k: float, _seg: float) -> void:
	pass
