class_name NumerosDano
extends Control
## Números de dano, desenhados em 2D. Um Label3D por acerto monta e apaga malhas na memória de vídeo: na briga, isso
## travava o jogo. Aqui é só texto por cima da tela.

const DURA := 0.9
var _l: Array = []      ## [lugar, texto, cor, tamanho, idade]

func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func soma(at: Vector3, texto: String, cor: Color, tam: float) -> void:
	_l.append([at, texto, cor, tam, 0.0])
	if _l.size() > 40:
		_l.pop_front()

func _process(dt: float) -> void:
	if _l.is_empty():
		return
	for n: Array in _l:
		n[4] += dt
	_l = _l.filter(func(n: Array) -> bool: return n[4] < DURA)
	queue_redraw()

func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var f := UiStyle.tag_font()
	for n: Array in _l:
		var k: float = n[4] / DURA
		var em: Vector3 = n[0] + Vector3(0, 6.0 * (1.0 - (1.0 - k) * (1.0 - k)), 0)
		if cam.is_position_behind(em):
			continue
		var a := 1.0 - smoothstep(0.4, 1.0, k)
		var t := roundi(size.y * 0.024 * float(n[3]))
		var c := cam.unproject_position(em) - Vector2(f.get_string_size(n[1], HORIZONTAL_ALIGNMENT_LEFT, -1, t).x * 0.5, 0.0)
		draw_string_outline(f, c, n[1], HORIZONTAL_ALIGNMENT_LEFT, -1, t, maxi(3, t / 5), Color(0.1, 0.05, 0.05, 0.9 * a))
		draw_string(f, c, n[1], HORIZONTAL_ALIGNMENT_LEFT, -1, t, Color(n[2], a))
