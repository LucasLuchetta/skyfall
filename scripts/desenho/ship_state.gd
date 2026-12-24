class_name ShipState
extends RefCounted
## O que o desenho precisa saber de um navio. sf_jogo.gd copia de SfNavio a cada passo; o desenho só lê.

var team := 0                    ## 0 do meu lado, 1 inimigo: é a cor
var hero := "galeao"
var position := Vector3.ZERO
var heading := 0.0               ## frente = (cos h, 0, -sin h)
var prev_position := Vector3.ZERO
var prev_heading := 0.0
var turn_rate_now := 0.0
var speed := 0.0
var base_speed := 30.0
var turn_rate := 1.0
var alive := true
var hull := 1.0
var hull_max := 1.0
var shield_timer := 0.0
var guard_timer := 0.0
var invisible_timer := 0.0
var torn_timer := 0.0            ## > 0: velas rasgadas

func _init(p_team: int, p_pos: Vector3, p_heading: float) -> void:
	team = p_team
	position = p_pos
	prev_position = p_pos
	heading = p_heading
	prev_heading = p_heading

func set_hero(key: String) -> void:
	hero = key

func forward() -> Vector3:
	return Vector3(cos(heading), 0.0, -sin(heading))

func right() -> Vector3:
	return Vector3(sin(heading), 0.0, cos(heading))

func invisible() -> bool:
	return invisible_timer > 0.0
