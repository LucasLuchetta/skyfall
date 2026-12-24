extends SceneTree
## Fotografa as telas de sala com dados inventados e confere os cliques.
## godot --rendering-method mobile --path . -s res://tools/testes/telas.gd -- --perfil_sf=user://teste_telas.json --sem_casa --saida=pasta
var j: Node
var t := 0
var pasta := ""

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="):
			pasta = a.substr(8)

func foto(n: String) -> void:
	root.get_texture().get_image().save_png("%s/tela_%s.png" % [pasta, n])

func tecla(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	j.hud.tecla_menu(e)

func clica(em: Vector2) -> void:
	j.hud.clique(em)

func _process(_dt: float) -> bool:
	t += 1
	if t == 2:
		j = load("res://scenes/jogo.tscn").instantiate()
		root.add_child(j)
	if j == null:
		return false
	var h: Node = j.hud
	if t < 40 or h == null:
		return false
	var r: Node = j.rede
	match t:
		40: h._abrir_amigos()
		200:      # depois da leitura de verdade, põe salas inventadas
			r._lista_t = 999.0
			r.lista_ok = "ok"
			var nomes := ["Bento", "Capitão Nogueira", "Maré Alta", "Iara", "Tupã", "Rosa dos Ventos", "Zé do Leme"]
			for i in nomes.size():
				r.salas_fora["s%d" % i] = {"id": "s%d" % i, "nome": nomes[i], "codigo": "K7F2M%d" % (i + 2) if i % 3 != 1 else "", "selo": "x" if i % 3 == 1 else "", "sinal": "", "n": [3, 12, 5, 1, 8, 2, 24][i], "max": 24 if i in [4, 6] else 12, "mapa": "prototipo", "trio": i % 2 == 0, "em_jogo": i == 2}
			for k in 6:
				h._marcar(r.lista(), 1)
		210: foto("lista")
		211:
			var trancada: Dictionary = r.lista().filter(func(s: Dictionary) -> bool: return s["selo"] != "")[0]
			h._entrar_sala(trancada)
			h._senha = "mar"
		215: foto("senha")
		216:
			h._confirmar_senha()
			assert(h.tela == "senha" and r.erro != "")
			h._abrir_criar()
		220: foto("criar_aberta")
		221: clica(Vector2(h.get_viewport_rect().size.x / 2, h.get_viewport_rect().size.y / 2 - 260 + 208))
		222:
			print("clique em privada: ", not h._aberta)
			h._senha = "mar123"
		226: foto("criar_senha")
		227: h._criar()
		420: foto("sala")
		421:
			print("sala: ", r.estado, " aberta=", r.aberta, " com senha=", r.senha != "", " erro=", r.erro)
			r.fechar()
		425: h._rede_mudou()
		430: h._abrir_amigos()
		432: tecla(KEY_ESCAPE)
		433:
			tecla(KEY_D)
			tecla(KEY_S)
		475: foto("troca")
		560:
			foto("outro")
			print("classe: ", j.classe, " opção: ", h._opcao)
			tecla(KEY_D)
		680: foto("mais_um")
		681:
			tecla(KEY_D)
			h._opcao = 2
			tecla(KEY_ENTER)
		800:
			foto("ultimo")
			print("classe: ", j.classe, " trio: ", j.trio)
			h._opcao = 0
			tecla(KEY_ENTER)
		900:
			print("zarpou: ", j.estado, " navios: ", j.p.navios.size(), " vitrine fora: ", j.vitrine == null)
			quit()
	return false
