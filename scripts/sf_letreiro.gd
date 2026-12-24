class_name SfLetreiro
extends Control
## Nome do jogo no menu, com vida: revela na entrada, flutua, brilha, e a rosa dos ventos procura o norte.

const LADO := Vector2(1085, 378)
const ROSA := Vector2(543, 295.5)      ## centro da rosa na imagem
var _t := 0.0
var _mat := ShaderMaterial.new()
var _rosa := TextureRect.new()
var _ang := -5.0
var _vel := 0.0
var _norte := 0.0
var _troca := 5.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	pivot_offset = LADO / 2.0
	var l := TextureRect.new()
	l.texture = load("res://assets/ui/logo.png")
	_mat.shader = preload("res://shaders/letreiro.gdshader")
	l.material = _mat
	l.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(l)
	_rosa.texture = load("res://assets/ui/logo_rosa.png")
	_rosa.pivot_offset = Vector2(85, 85.5)
	_rosa.position = ROSA - _rosa.pivot_offset
	_rosa.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_rosa)

## `em`: canto de cima; `larg`: largura na tela.
func por(em: Vector2, larg: float, dt: float) -> void:
	dt = minf(dt, 0.05)
	_t += dt
	var s := larg / LADO.x
	scale = Vector2.ONE * s
	position = em - pivot_offset * (1.0 - s) + Vector2(0, sin(_t * 0.9) * 4.0)
	rotation = sin(_t * 0.55) * 0.006
	_mat.set_shader_parameter("entra", smoothstep(0.25, 1.5, _t))
	_mat.set_shader_parameter("tempo", maxf(0.0, _t - 1.6))
	# rosa: cresce com um salto e gira como agulha presa em mola, trocando de rumo às vezes
	var k := clampf((_t - 0.85) / 0.55, 0.0, 1.0)
	_rosa.scale = Vector2.ONE * (1.0 + 2.7 * pow(k - 1.0, 3.0) + 1.7 * pow(k - 1.0, 2.0)) if k > 0.0 else Vector2.ZERO
	_troca -= dt
	if _troca <= 0.0:
		_troca = randf_range(3.5, 6.5)
		_norte += [-1.0, 1.0].pick_random() * randf_range(0.5, 1.6)
	var quer := _norte + sin(_t * 0.7) * 0.05
	if k > 0.0:
		_vel += ((quer - _ang) * 9.0 - _vel * 1.5) * dt
		_ang += _vel * dt
	_rosa.rotation = _ang
