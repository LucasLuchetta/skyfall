class_name SfHud
extends Control
## Tudo o que aparece por cima do Skyfall: menu, placares da partida, avisos e fim. Peças de madeira e latão de UiStyle.

var jogo: Node3D
## O HUD é dividido em partes (filhos deste mesmo tipo) e cada uma se redesenha no seu ritmo: [vezes por segundo].
const PARTES := {"marcas": 60.0, "contexto": 20.0, "painel": 12.0, "mapa": 30.0, "altura": 20.0, "topo": 30.0, "equipamento": 4.0, "itens": 12.0}
var parte := ""
var _partes: Array[SfHud] = []
var _falta := 0.0
var custo_ms := 0.0
var _avisos: Array = []       ## [texto, cor, segundos]
var _feed: Array = []
var _ganhos: Array = []       ## itens recém-equipados: [item, linhas, segundos]
var _sel := 0
var _dor := 0.0
var _pint := 0
const VERDE := Color(0.5, 1.0, 0.6)
const RUBRO := Color(1.0, 0.42, 0.32)

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_sel = maxi(0, SfDados.d["classes"].keys().find(jogo.classe))
	jogo.rede.mudou.connect(_rede_mudou)
	_pint = SfPerfil.pinturas().keys().find(SfPerfil.pintura())

func aviso(s: String, c: Color = UiStyle.PALE, seg: float = 3.2) -> void:
	if s.ends_with(" saiu. Um bot assumiu o navio."):      # chega pela rede em português
		s = SfTexto.t("%s saiu. Um bot assumiu o navio.") % s.trim_suffix(" saiu. Um bot assumiu o navio.")
	_avisos.push_front([s, c, seg])
	if _avisos.size() > 3:
		_avisos.pop_back()

func ligar() -> void:
	if _letreiro:
		_letreiro.queue_free()
		_letreiro = null
	if _disco == null:
		_disco = _fazer(1.0)      # 46 ms: agora, e não no meio da partida
	for k: String in PARTES:
		var h := SfHud.new()
		h.jogo = jogo
		h.parte = k
		h._falta = 0.013 * _partes.size()      # desencontradas, para não caírem no mesmo quadro
		add_child(h)
		_partes.append(h)
	var p: SfPartida = jogo.p
	var eu: SfNavio = jogo.eu
	p.aviso.connect(func(s: String, de: SfNavio) -> void:
		if de == null or de == eu:
			aviso(s, UiStyle.GOLD))
	p.atirou.connect(func(b: Dictionary) -> void:
		if b["de"] == eu:
			if b.get("ordem", 0) == 0:
				_salva = [0, 0, 0.0]
			_salva[0] += 1
			_salva[2] = 2.0)      # espera as balas chegarem antes de mostrar
	p.acertou.connect(func(a: Variant, _o: Vector3, d: float, _e: int, _de: SfNavio) -> void:
		if _de == eu and a != null:
			_salva[1] += 1
		if a == eu:
			_dor = minf(1.0, _dor + d / 180.0))
	p.afundou.connect(func(n: SfNavio, por: SfNavio) -> void:
		_feed.push_front([(SfTexto.t(por.nome) + SfTexto.t(" afundou ") + SfTexto.t(n.nome)) if por else (SfTexto.t(n.nome) + SfTexto.t(" afundou")), 7.0, por == eu or n == eu])
		if por == eu:
			aviso(SfTexto.t("Você afundou %s!") % n.nome, VERDE))
	p.bau_aberto.connect(func(b: SfBau, n: SfNavio, s: int, _i: Array) -> void:
		if n == eu:
			aviso(SfTexto.t("+%d de sucata%s") % [s, SfTexto.t(" e um kit de reparo") if b.kit else ""], UiStyle.GOLD))
	p.equipou.connect(func(n: SfNavio, it: Dictionary) -> void:
		if n == eu:
			_ganhos.push_front([it, n.mudou, 6.0])
			if _ganhos.size() > 2:
				_ganhos.pop_back())
	p.desmanchou.connect(func(n: SfNavio, it: Dictionary, v_: int, pior: bool) -> void:
		if n == eu:
			aviso(SfTexto.t("%s: %s, virou %d de sucata") % [SfDados.nome_item(it), SfTexto.t("não melhora nada") if pior else SfTexto.t("recusada"), v_], UiStyle.PALE, 3.5))
	p.fera_caiu.connect(func(f: SfFera, n: SfNavio) -> void:
		if n:
			_feed.push_front([SfTexto.t("%s derrotou %s") % [SfTexto.t(n.nome), f.nome], 7.0, n == eu]))

func _process(dt: float) -> void:
	if parte != "":
		_falta -= dt
		if _falta <= 0.0:
			_falta = maxf(_falta, -0.01) + 1.0 / float(PARTES[parte])
			queue_redraw()
		return
	for h in _partes:
		h.visible = jogo.estado == "jogo" and not jogo.pausado and jogo.abertura == null and not jogo.esperando and SfTempo.modo != "sem " + h.parte
	queue_redraw()
	_dor = move_toward(_dor, 0.0, dt * 0.9)
	_x_t = move_toward(_x_t, 0.0, dt)
	_perf_t = move_toward(_perf_t, 0.0, dt)
	if jogo.estado == "jogo" and jogo.eu:      # avisa uma vez, quando enche
		var cheio: bool = jogo.eu.especial >= 1.0
		if cheio and not _esp_cheio and jogo.eu.vivo:
			aviso("Especial pronto! Aperte 3", UiStyle.GOLD, 2.5)
			SfSom.pronto()
		_esp_cheio = cheio
	_salva[2] = move_toward(_salva[2], 0.0, dt)
	_alc_t = move_toward(_alc_t, 0.0, dt)
	if jogo.estado == "jogo" and jogo.abertura == null and not jogo.esperando:
		var eu: SfNavio = jogo.eu
		var tem: Variant = eu.alvo if eu.vivo and eu.alvo != null and jogo.p.alcanca(eu, eu.alvo, "bordo") else null
		if tem != null and tem != _alc_quem:
			_alc_t = 0.45
			jogo.som.tocar("acerto", -15.0, 0.75)
		_alc_quem = tem
	for l: Array in [[_avisos, 2], [_feed, 1], [_ganhos, 2]]:
		for i in range(l[0].size() - 1, -1, -1):
			l[0][i][l[1]] -= dt
			if l[0][i][l[1]] <= 0.0:
				l[0].remove_at(i)

## Discos e anéis por textura: draw_circle e draw_arc custam milissegundos cada neste computador.
static var _disco: Texture2D
func _bola(c: Vector2, r: float, cor: Color) -> void:
	if _disco == null:
		_disco = _fazer(1.0)
	draw_texture_rect(_disco, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, cor)

## Anel em triângulos: por textura, cada largura nova custava 46 ms, e a mira muda de largura o tempo todo.
func _anel(c: Vector2, r: float, cor: Color, w: float) -> void:
	_arco(c, r, 0.0, 360.0, cor, w)

static func _fazer(largura: float) -> Texture2D:
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var q := Vector2(x - 127.5, y - 127.5).length() / 127.5
			img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - q) * 80.0, 0, 1) * (1.0 if largura >= 1.0 else clampf((q - 1.0 + largura) * 80.0, 0, 1))))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _t(at: Vector2, s: String, px: int = 18, c: Color = UiStyle.PALE, al: int = 0) -> void:
	if SfTempo.modo != "sem texto":
		UiStyle.tag(self, at, SfTexto.t(s), px, c, 5, al)

func _barra(r: Rect2, f: float, c: Color) -> void:
	draw_rect(r.grow(2), Color(0.09, 0.05, 0.03, 0.9))
	UiStyle.liquid(self, r, f, 0.0, c)

# ---------------- menu ----------------
var tela := ""                 ## "" = principal, "amigos" (lista de salas), "criar", "senha" ou "sala"
var _campo := 1                ## na tela de amigos: 0 nome, 1 código, 2 criar sala, 3 em diante a lista
var _alvo_id := ""             ## sala marcada na lista, que muda de ordem sozinha
var _alvo := {}                ## sala que pediu senha
var _senha := ""
var _aberta := true
var _codigo := ""
var _copiou := 0.0
var _cliques: Array = []       ## [Rect2, Callable] do último desenho

func clique(em: Vector2) -> void:
	for c: Array in _cliques:
		if (c[0] as Rect2).has_point(em):
			(c[1] as Callable).call()
			return

func _rede_mudou() -> void:
	if parte != "" or jogo.estado != "menu":
		return
	if jogo.rede.estado == "sala":
		tela = "sala"
	elif tela == "sala" or jogo.rede.erro != "":
		tela = "amigos"

func _abrir_amigos() -> void:
	tela = "amigos"
	_campo = 1
	jogo.rede.erro = ""
	jogo.rede.escutar()
	SfPerfil.nome()
	var colado := DisplayServer.clipboard_get().left(400)      # veio do convite: já deixa o código escrito
	if colado.length() <= 8 or colado.to_lower().contains("skyfall"):
		var c := SfEncontro.achar_codigo(colado)
		if c != "":
			_codigo = SfEncontro.bonito(c)

func _entrar(onde: String) -> void:
	jogo.rede.entrar(onde, jogo.classe)

func _entrar_sala(s: Dictionary) -> void:
	jogo.rede.erro = ""
	if s["selo"] == "":
		jogo.rede.entrar_sala(s, "", jogo.classe)
		return
	_alvo = s
	_senha = ""
	tela = "senha"

func _confirmar_senha() -> void:
	if jogo.rede.entrar_sala(_alvo, _senha, jogo.classe):
		tela = "amigos"
	else:
		jogo.rede.erro = "Senha errada."
		_senha = ""

func _abrir_criar() -> void:
	jogo.rede.erro = ""
	_senha = ""
	tela = "criar"

func _criar() -> void:
	tela = "amigos"
	jogo.rede.criar(jogo.mapa, jogo.trio, jogo.classe, _aberta, _senha)

## Telas "criar" e "senha".
func _tecla_senha(ev: InputEventKey) -> void:
	match ev.physical_keycode:
		KEY_ESCAPE:
			jogo.rede.erro = ""
			tela = "amigos"
		KEY_ENTER, KEY_KP_ENTER:
			if tela == "criar":
				_criar()
			else:
				_confirmar_senha()
		KEY_UP, KEY_DOWN, KEY_TAB:
			_aberta = not _aberta
		KEY_BACKSPACE:
			_senha = _senha.left(-1)
		_:
			if ev.unicode >= 32 and not ev.is_command_or_control_pressed() and (tela == "senha" or not _aberta):
				jogo.rede.erro = ""
				_senha = (_senha + char(ev.unicode)).left(20)

func _campo_senha(x: float, y: float) -> void:
	var pisca := "|" if Time.get_ticks_msec() % 1000 < 550 else ""
	_t(Vector2(x, y), "Senha", 20, UiStyle.SAIL, -1)
	_linha_tela(Rect2(x + 110, y - 24, 500, 46), true, func() -> void: pass)
	_t(Vector2(x + 128, y), _senha + pisca, 24, UiStyle.CREAM, -1)

func _tela_criar(v: Vector2) -> void:
	var r := _quadro(v, "Criar sala", 520)
	var x := r.position.x + 60
	var y := r.position.y + 128
	for i in 2:
		var on := _aberta == (i == 0)
		_linha_tela(Rect2(x, y - 34, 760, 68), on, func() -> void: _aberta = i == 0)
		if i == 1:
			UiStyle.image(self, "h_cadeado", Rect2(x + 14, y - 16, 32, 32))
		_t(Vector2(x + 60, y - 12), ["Aberta", "Privada com senha"][i], 24, UiStyle.GOLD if on else UiStyle.CREAM, -1)
		_t(Vector2(x + 60, y + 16), ["Aparece na lista e qualquer pessoa entra.", "Aparece na lista com cadeado. Só entra quem souber a senha ou tiver o código."][i], 17, UiStyle.PALE, -1)
		y += 80
	y += 6
	if _aberta:
		_t(Vector2(v.x / 2, y), "Quem entra na sua sala pode ver o endereço IP da sua internet.", 18, UiStyle.PALE)
	else:
		_campo_senha(x + 75, y)
		_t(Vector2(v.x / 2, y + 42), "Sem senha, a sala fica fora da lista: só entra quem tiver o código.", 17, UiStyle.PALE)
	_linha_tela(Rect2(v.x / 2 - 195, r.end.y - 128, 390, 56), true, _criar)
	UiStyle.big(self, Vector2(v.x / 2, r.end.y - 100), "Enter cria a sala", 28, UiStyle.GOLD)
	_t(Vector2(v.x / 2, r.end.y - 36), "Setas trocam o tipo, Esc volta", 18, UiStyle.PALE)

func _tela_senha(v: Vector2) -> void:
	var r := _quadro(v, SfTexto.t("Sala de %s") % _alvo["nome"], 340)
	_campo_senha(r.position.x + 135, r.position.y + 136)
	if jogo.rede.erro != "":
		_t(Vector2(v.x / 2, r.position.y + 190), jogo.rede.erro, 20, RUBRO)
	_linha_tela(Rect2(v.x / 2 - 150, r.end.y - 124, 300, 52), true, _confirmar_senha)
	UiStyle.big(self, Vector2(v.x / 2, r.end.y - 98), "Enter para entrar", 26, UiStyle.GOLD)
	_t(Vector2(v.x / 2, r.end.y - 36), "Esc volta", 18, UiStyle.PALE)

## Mantém a marca na mesma sala quando a lista muda de ordem.
func _marcar(salas: Array, passo: int) -> void:
	if _campo >= 3:
		var i := salas.find_custom(func(s: Dictionary) -> bool: return s["id"] == _alvo_id)
		_campo = 3 + i if i >= 0 else mini(_campo, 2 + salas.size())
	if passo != 0:
		_campo = posmod(_campo + passo, 3 + salas.size())
	if _campo >= 3:
		_alvo_id = salas[_campo - 3]["id"]

func _tecla_amigos(ev: InputEventKey) -> void:
	var r: SfRede = jogo.rede
	var k := ev.physical_keycode
	if r.estado != "":      # abrindo ou entrando: só cancela
		if k == KEY_ESCAPE:
			r.fechar()
		return
	var salas := r.lista()
	_marcar(salas, 0)
	match k:
		KEY_ESCAPE:
			tela = ""
		KEY_UP:
			_marcar(salas, -1)
		KEY_DOWN, KEY_TAB:
			_marcar(salas, 1)
		KEY_ENTER, KEY_KP_ENTER:
			if _campo == 0:
				_campo = 1
			elif _campo == 1:
				_entrar(_codigo)
			elif _campo == 2:
				_abrir_criar()
			elif _campo - 3 < salas.size():
				_entrar_sala(salas[_campo - 3])
		KEY_BACKSPACE:
			if _campo == 0:
				SfPerfil.dados()["nome"] = str(SfPerfil.dados()["nome"]).left(-1)
			elif _campo == 1:
				_codigo = _codigo.left(-1)
		_:
			var s := ""
			if ev.is_command_or_control_pressed():
				s = DisplayServer.clipboard_get().left(400) if ev.keycode == KEY_V else ""
				if _campo == 1 and SfEncontro.achar_codigo(s) != "":
					_codigo = ""
					s = SfEncontro.bonito(SfEncontro.achar_codigo(s))
			elif ev.unicode >= 32:
				s = char(ev.unicode)
			if s == "":
				return
			r.erro = ""
			if _campo == 0:
				SfPerfil.dados()["nome"] = (str(SfPerfil.dados()["nome"]) + s).left(SfPerfil.NOME_MAX)
			elif _campo == 1:
				_codigo = (_codigo + s).left(45)
	if _campo != 0 or k == KEY_ESCAPE:
		SfPerfil.salvar()

func _tecla_sala(k: Key) -> void:
	var r: SfRede = jogo.rede
	var cs: Array = SfDados.d["classes"].keys()
	match k:
		KEY_ESCAPE:
			r.fechar()
			tela = "amigos"
		KEY_LEFT, KEY_A: _navio_sala(-1)
		KEY_RIGHT, KEY_D: _navio_sala(1)
		KEY_T: r.mudar_esquadrao()
		KEY_C: _copiar_convite()
		KEY_UP, KEY_W: _modo_sala()
		KEY_DOWN, KEY_S: _mapa_sala()
		KEY_ENTER, KEY_KP_ENTER: r.comecar()

func _navio_sala(d: int) -> void:
	var cs: Array = SfDados.d["classes"].keys()
	_escolher_navio(_sel + d)
	jogo.rede.mudar_classe(cs[_sel])

func _modo_sala() -> void:
	jogo.rede.mudar_sala(jogo.rede.mapa, not jogo.rede.trio)

func _mapa_sala() -> void:
	jogo.rede.mudar_sala("grande" if jogo.rede.mapa == "prototipo" else "prototipo", jogo.rede.trio)

func _copiar_convite() -> void:
	DisplayServer.clipboard_set(jogo.rede.convite())
	_copiou = 2.5

## Moldura das telas de amigos.
func _quadro(v: Vector2, titulo: String, alt: float) -> Rect2:
	draw_rect(Rect2(Vector2.ZERO, v), Color(0.05, 0.04, 0.08, 0.42))
	var r := Rect2(v.x / 2 - 440, v.y / 2 - alt / 2, 880, alt)
	UiStyle.board(self, r)
	UiStyle.big(self, Vector2(v.x / 2, r.position.y + 52), titulo, 44, UiStyle.CREAM)
	return r

func _linha_tela(r: Rect2, on: bool, f: Callable) -> void:
	draw_rect(r, Color(0.07, 0.045, 0.03, 0.9 if on else 0.55))
	if on:
		draw_rect(r, UiStyle.GOLD, false, 3.0)
	_cliques.append([r, f])

func _amigos(v: Vector2) -> void:
	var rd: SfRede = jogo.rede
	rd.listar()
	var salas := rd.lista()
	_marcar(salas, 0)
	var r := _quadro(v, SfTexto.t("Jogar online"), 760)
	var x := r.position.x + 60
	var y := r.position.y + 112
	if rd.estado != "":
		UiStyle.big(self, Vector2(v.x / 2, v.y / 2 - 20), rd.texto + ".".repeat(1 + int(Time.get_ticks_msec() / 400) % 3), 30, UiStyle.GOLD)
		_t(Vector2(v.x / 2, r.end.y - 44), "Esc cancela", 20, UiStyle.CREAM)
		return
	var pisca := "|" if Time.get_ticks_msec() % 1000 < 550 else ""
	_t(Vector2(x, y), "Seu nome", 20, UiStyle.SAIL, -1)
	_linha_tela(Rect2(x + 190, y - 24, 570, 46), _campo == 0, func() -> void: _campo = 0)
	_t(Vector2(x + 208, y), str(SfPerfil.dados()["nome"]) + (pisca if _campo == 0 else ""), 24, UiStyle.CREAM, -1)
	y += 70
	_t(Vector2(x, y), "Código do amigo", 20, UiStyle.SAIL, -1)
	_linha_tela(Rect2(x + 190, y - 24, 400, 46), _campo == 1, func() -> void: _campo = 1)
	if _codigo == "" and _campo != 1:
		_t(Vector2(x + 208, y), "K7F-2MX", 24, UiStyle.DIM, -1)
	_t(Vector2(x + 208, y), _codigo.to_upper().right(24) + (pisca if _campo == 1 else ""), 24, UiStyle.CREAM, -1)
	_linha_tela(Rect2(x + 606, y - 24, 154, 46), false, func() -> void: _entrar(_codigo))
	_t(Vector2(x + 683, y), "Entrar", 22, UiStyle.GOLD)
	y += 84
	_linha_tela(Rect2(x, y - 30, 760, 60), _campo == 2, _abrir_criar)
	UiStyle.big(self, Vector2(v.x / 2, y), "Criar sala", 26, UiStyle.GOLD)
	y += 66
	_t(Vector2(x, y), "Salas", 20, UiStyle.SAIL, -1)
	_t(Vector2(x + 760, y), "Procurando" if rd.lista_ok == "" else ("Sem acesso à lista da internet" if rd.lista_ok == "falhou" else ("Nenhuma agora. Crie a primeira." if salas.is_empty() else SfTexto.t("%d no ar") % salas.size())), 18, UiStyle.PALE, 1)
	var topo := clampi(_campo - 3 - 4, 0, maxi(0, salas.size() - 5))
	for i in range(topo, mini(topo + 5, salas.size())):
		y += 50
		var s: Dictionary = salas[i]
		_linha_tela(Rect2(x, y - 20, 760, 42), _campo == 3 + i, func() -> void: _entrar_sala(s))
		if s["selo"] != "":
			UiStyle.image(self, "h_cadeado", Rect2(x + 10, y - 14, 28, 28))
		_t(Vector2(x + 48, y), SfTexto.t("Sala de %s") % s["nome"], 21, UiStyle.CREAM, -1)
		_t(Vector2(x + 400, y), (SfTexto.t("na sua rede, ") if s.has("ip") else "") + (SfTexto.t("esquadrão") if s["trio"] else SfTexto.t("solo")) + (SfTexto.t(", em partida") if s["em_jogo"] else ""), 17, UiStyle.PALE, -1)
		_t(Vector2(x + 742, y), "%d/%d" % [s["n"], s["max"]], 20, RUBRO if s["n"] >= s["max"] else UiStyle.GOLD, 1)
	if rd.erro != "":
		_paragrafo(Vector2(v.x / 2, r.end.y - 92), rd.erro, 70, RUBRO)
	_t(Vector2(v.x / 2, r.end.y - 38), "Setas escolhem, Enter confirma, Esc volta", 18, UiStyle.PALE)

func _paragrafo(at: Vector2, s: String, larg: int, cor: Color) -> void:
	var l: Array = [""]
	for w: String in s.split(" "):
		if (l[-1] as String).length() + w.length() > larg:
			l.append("")
		l[-1] += w + " "
	for i in l.size():
		_t(at + Vector2(0, i * 25), (l[i] as String).strip_edges(), 19, cor)

func _sala(v: Vector2) -> void:
	var rd: SfRede = jogo.rede
	var r := _quadro(v, SfTexto.t("Sala de %s") % (rd.gente[0]["nome"] if not rd.gente.is_empty() else ""), 720)
	var x := r.position.x + 50
	var y := r.position.y + 124
	_copiou = maxf(0.0, _copiou - get_process_delta_time())
	_t(Vector2(x, y), "Código", 20, UiStyle.SAIL, -1)
	UiStyle.big(self, Vector2(x + 90, y), SfEncontro.bonito(rd.codigo), 52, UiStyle.GOLD, -1, -1)
	_linha_tela(Rect2(r.end.x - 370, y - 28, 320, 56), false, _copiar_convite)
	UiStyle.key_tag(self, Vector2(r.end.x - 336, y), "C")
	_t(Vector2(r.end.x - 196, y), "Convite copiado!" if _copiou > 0.0 else "Copiar convite", 22, VERDE if _copiou > 0.0 else UiStyle.CREAM)
	y += 50
	if rd.dono:
		_t(Vector2(v.x / 2, y), {"ok": ("Sala aberta: aparece na lista para todos." if rd.aberta else (SfTexto.t("Sala na lista. Senha: %s") % rd.senha if rd.senha != "" else "Fora da lista: só entra quem tiver o código.")), "dificil": "Se um amigo não conseguir entrar, peça para ele criar a sala.", "fora": "Sem internet: só entra quem está na mesma rede."}.get(rd.internet, ""), 18, RUBRO if rd.internet == "fora" else UiStyle.PALE)
	else:
		_t(Vector2(v.x / 2, y), SfTexto.t("Conexão: %d ms") % rd.ping(), 18, UiStyle.PALE)
	y += 40
	var lista := rd.gente.duplicate()
	if rd.trio:
		lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["equipe"] < b["equipe"] if a["equipe"] != b["equipe"] else a["id"] < b["id"])
	var linhas := 6 if lista.size() <= 12 else 8
	var alt := 50.0 if lista.size() <= 12 else 37.0
	var colunas := 1 if lista.size() <= 6 else (2 if lista.size() <= 16 else 3)
	var w := (r.size.x - 100.0) / colunas
	for i in lista.size():
		var g: Dictionary = lista[i]
		var q := Rect2(x + (i / linhas) * w, y + (i % linhas) * alt, w - 8, alt - 5)
		draw_rect(q, Color(0.07, 0.045, 0.03, 0.75))
		if g["id"] == rd.meu_id:
			draw_rect(q, UiStyle.GOLD, false, 2.0)
		UiStyle.image(self, g["classe"], Rect2(q.position + Vector2(5, 2), Vector2(alt - 9, alt - 9)))
		_t(Vector2(q.position.x + alt + 6, q.get_center().y), g["nome"], 20 if colunas < 3 else 16, UiStyle.CREAM, -1)
		if colunas < 3:
			_t(Vector2(q.end.x - 12, q.get_center().y), SfDados.d["classes"][g["classe"]]["nome"] + (SfTexto.t(", esquadrão %d") % (int(g["equipe"]) + 1) if rd.trio else ""), 17 if colunas == 1 else 14, UiStyle.PALE, 1)
	y = r.position.y + 566
	var m: Dictionary = SfDados.d["mapas"][rd.mapa]
	for l: Array in [[v.x / 2 - 215, "W", SfTexto.t("Modo: %s") % (SfTexto.t("esquadrão de 3") if rd.trio else SfTexto.t("solo")), _modo_sala], [v.x / 2 + 215, "S", SfTexto.t("Mapa: %s, %d navios") % [m["nome"], m["jogadores"]], _mapa_sala]]:
		var q := Rect2(l[0] - 195, y - 24, 390, 48)
		if rd.dono:
			_linha_tela(q, false, l[3])
			UiStyle.key_tag(self, Vector2(q.position.x + 28, y), l[1])
		_t(Vector2(l[0] + 14, y), l[2], 20, UiStyle.CREAM)
	y += 66
	if rd.dono:
		_linha_tela(Rect2(v.x / 2 - 195, y - 28, 390, 56), true, rd.comecar)
		UiStyle.big(self, Vector2(v.x / 2, y), "Enter para zarpar", 28, UiStyle.GOLD)
	else:
		UiStyle.big(self, Vector2(v.x / 2, y), "Partida em andamento. Você entra na próxima." if rd.em_jogo else SfTexto.t("Esperando %s começar") % (rd.gente[0]["nome"] if not rd.gente.is_empty() else ""), 25, UiStyle.GOLD)
	_t(Vector2(v.x / 2, r.end.y - 32), SfTexto.t("A e D trocam seu navio%s. Bots completam os lugares. Esc sai da sala.") % (SfTexto.t(", T o esquadrão") if rd.trio else ""), 18, UiStyle.PALE)

func tecla_menu(ev: InputEventKey) -> void:
	if tela == "amigos":
		_tecla_amigos(ev)
		return
	if tela == "criar" or tela == "senha":
		_tecla_senha(ev)
		return
	if ev.echo:
		return
	var k := ev.physical_keycode
	if tela == "sala":
		_tecla_sala(k)
		return
	var cs: Array = SfDados.d["classes"].keys()
	match k:
		KEY_J: _abrir_amigos()
		KEY_LEFT, KEY_A: _escolher_navio(_sel - 1)
		KEY_RIGHT, KEY_D: _escolher_navio(_sel + 1)
		KEY_UP, KEY_W: _opcao = posmod(_opcao - 1, 7)
		KEY_DOWN, KEY_S: _opcao = posmod(_opcao + 1, 7)
		KEY_Q: _escolher_pintura(_pint - 1)
		KEY_E: _escolher_pintura(_pint + 1)
		KEY_N: SfSom.mudar(not SfSom.mudo)
		KEY_ESCAPE:
			if _opcao == 6:
				get_tree().quit()
			_opcao = 6
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			(_opcoes()[_opcao][2] as Callable).call()

func _zarpar() -> void:
	jogo.classe = SfDados.d["classes"].keys()[_sel]
	jogo.comecar()

func _menu() -> void:
	var v := get_viewport_rect().size
	_cliques.clear()
	if _letreiro:
		_letreiro.visible = false
	if tela == "amigos":
		_amigos(v)
		return
	if tela == "criar":
		_tela_criar(v)
		return
	if tela == "senha":
		_tela_senha(v)
		return
	if tela == "sala":
		_sala(v)
		return
	_principal(v)

# ---- tela principal: o navio navega ao fundo, opções à esquerda, ficha do navio à direita
var _opcao := 0
var _letreiro: SfLetreiro
var _logo_t := 0.0
var _nasceu := 0.0             ## a tela aparece aos poucos
var _acende := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _rato := Vector2.ZERO
static var _sombra_e: GradientTexture2D
static var _sombra_b: GradientTexture2D

static func _degrade(de: Vector2, ate: Vector2, forca: float) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(0.045, 0.025, 0.05, forca), Color(0.045, 0.025, 0.05, forca * 0.55), Color(0.045, 0.025, 0.05, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = de
	t.fill_to = ate
	t.width = 128
	t.height = 128
	return t

func _opcoes() -> Array:
	var m: Dictionary = SfDados.d["mapas"][jogo.mapa]
	return [
		[SfTexto.t("Zarpar"), "contra bots", _zarpar],
		[SfTexto.t("Jogar online"), "salas abertas e amigos", _abrir_amigos],
		["Modo", SfTexto.t("esquadrão de 3") if jogo.trio else SfTexto.t("solo"), func() -> void: jogo.trio = not jogo.trio],
		["Mapa", SfTexto.t("%s, %d navios") % [m["nome"], m["jogadores"]], func() -> void: jogo.mapa = "grande" if jogo.mapa == "prototipo" else "prototipo"],
		["Som", "desligado" if SfSom.mudo else "ligado", func() -> void: SfSom.mudar(not SfSom.mudo)],
		["Idioma", SfTexto.NOMES[SfTexto.lingua()], SfTexto.trocar],
		["Sair", "", func() -> void: get_tree().quit()],
	]

func _principal(v: Vector2) -> void:
	var dt := get_process_delta_time()
	_nasceu = minf(_nasceu + dt, 3.0)
	if _sombra_e == null:
		_sombra_e = _degrade(Vector2(0, 0), Vector2(1, 0), 0.86)
		_sombra_b = _degrade(Vector2(0, 1), Vector2(0, 0), 0.94)
	draw_texture_rect(_sombra_e, Rect2(0, 0, 820, v.y), false)
	draw_texture_rect(_sombra_b, Rect2(0, v.y - 420, v.x, 420), false)
	# letreiro
	var x := 96.0
	var k := smoothstep(0.1, 1.1, _nasceu)
	if _letreiro == null:
		_letreiro = SfLetreiro.new()
		add_child(_letreiro)
	_letreiro.visible = true
	_letreiro.por(Vector2(x - 22, 44), 590.0, dt)
	var y := 278.0
	_t(Vector2(x + 4, y), "O último navio no céu vence", 25, Color(UiStyle.CREAM, k), -1)
	# opções
	var ops := _opcoes()
	var mouse := get_viewport().get_mouse_position()
	var mexeu := mouse != _rato
	_rato = mouse
	y = 356.0
	for i in ops.size():
		var alto := 78.0 if i == 0 else 56.0
		var r := Rect2(x - 18, y - alto / 2, 520, alto)
		if mexeu and r.has_point(mouse):
			_opcao = i
		_acende[i] = lerpf(_acende[i], 1.0 if i == _opcao else 0.0, 1.0 - exp(-14.0 * dt))
		var a: float = _acende[i]
		var e := smoothstep(0.35 + i * 0.09, 0.9 + i * 0.09, _nasceu)
		var px := x - 26.0 * (1.0 - e) + 14.0 * a
		if a > 0.02:      # faixa que apaga para a direita
			draw_texture_rect(_faixa(), r, false, Color(1, 1, 1, a * e))
			draw_rect(Rect2(r.position.x, r.position.y, 5, alto), Color(UiStyle.GOLD, a * e))
		var f := 46 if i == 0 else 31
		var cor := UiStyle.CREAM.lerp(UiStyle.GOLD, a)
		UiStyle.big(self, Vector2(px, y), ops[i][0], f, Color(cor, e), -1, -1)
		var lw := UiStyle.title_font().get_string_size(SfTexto.t(ops[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, f).x
		var xv := px + lw + 20.0 if i < 2 else x + 14.0 * a + 152.0
		_t(Vector2(xv, y + (6.0 if i == 0 else 2.0)), ops[i][1], 22 if i < 2 else 23, Color(UiStyle.PALE, e * (0.75 + 0.25 * a)), -1)
		_cliques.append([r, ops[i][2]])
		y += alto / 2 + (44.0 if i == 0 else (50.0 if i == 1 else 32.0))
	_ficha_navio(v)
	_piloto(v)
	_t(Vector2(x, v.y - 40), "W e S escolhem, Enter confirma. A e D trocam o navio, Q e E a pintura.", 17, Color(UiStyle.PALE, 0.8), -1)
	var ver: String = ProjectSettings.get_setting("application/config/version", "")
	if ver != "":
		_t(Vector2(x, v.y - 18), SfTexto.t("Versão %s. F11 tela cheia.") % ver, 14, Color(UiStyle.PALE, 0.55), -1)
	if _nasceu < 0.8:
		draw_rect(Rect2(Vector2.ZERO, v), Color(0.03, 0.02, 0.04, 1.0 - _nasceu / 0.8))

static var _fx: GradientTexture2D
static func _faixa() -> GradientTexture2D:
	if _fx == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0.62, 0.34, 0.12, 0.62), Color(0.42, 0.2, 0.08, 0.0)])
		_fx = GradientTexture2D.new()
		_fx.gradient = g
	return _fx

func _escolher_navio(i: int) -> void:
	var cs: Array = SfDados.d["classes"].keys()
	_sel = posmod(i, cs.size())
	if jogo.classe != cs[_sel]:
		jogo.classe = cs[_sel]
		jogo.vitrine.mostrar(jogo.classe)

func _escolher_pintura(i: int) -> void:
	var ps: Array = SfPerfil.pinturas().keys()
	_pint = posmod(i, ps.size())
	if SfPerfil.tem_pintura(ps[_pint]) and SfPerfil.pintura() != ps[_pint]:
		SfPerfil.mudar("pintura", ps[_pint])
		jogo.vitrine.mostrar(jogo.classe, false)

func _ficha_navio(v: Vector2) -> void:
	var cs: Array = SfDados.d["classes"].keys()
	var c: Dictionary = SfDados.d["classes"][cs[_sel]]
	var dir := v.x - 80.0
	var x := dir - 640.0
	var y := v.y - 236.0
	# nome com as setas
	UiStyle.big(self, Vector2(x, y), c["nome"], 52, UiStyle.CREAM, -1, -1)
	_t(Vector2(x + 2, y - 40), c["papel"], 23, UiStyle.GOLD, -1)
	_t(Vector2(x, y + 44), c["frase"], 20, UiStyle.PALE, -1)
	# os quatro navios
	for i in cs.size():
		var q := Rect2(dir - 64.0 * (cs.size() - i) + 6.0, y - 30, 58, 58)
		draw_rect(q, Color(0.07, 0.04, 0.03, 0.75 if i == _sel else 0.45))
		UiStyle.image(self, cs[i], q.grow(-4), Color.WHITE if i == _sel else Color(0.75, 0.72, 0.7, 0.85))
		draw_rect(q, UiStyle.GOLD if i == _sel else Color(UiStyle.BORDER, 0.45), false, 3.0 if i == _sel else 1.5)
		_cliques.append([q, _escolher_navio.bind(i)])
	y += 88.0
	var yb := y
	for b: Array in [["Casco", (float(c["casco"]) - 0.7) / 0.5, UiStyle.HULL], ["Velocidade", (float(c["vel"]) - 0.7) / 0.5, UiStyle.ENERGY], ["Canhões", (float(c["dano"]) - 0.7) / 0.5, UiStyle.GOLD]]:
		_t(Vector2(x, yb), b[0], 18, UiStyle.PALE, -1)
		_barra(Rect2(x + 100, yb - 5, 190, 10), b[1], b[2])
		yb += 30
	var xh := x + 340.0
	for h: String in ["h1", "h2", "h3"]:      # o especial é o terceiro, com moldura dourada
		var q := Rect2(xh + 28, y - 22, 44, 44)
		UiStyle.image(self, c[h]["icone"], q)
		if h == "h3":
			draw_rect(q.grow(2), UiStyle.GOLD, false, 2.5)
		_t(Vector2(xh + 50, y + 36), c[h]["nome"], 15, UiStyle.GOLD if h == "h3" else UiStyle.PALE)
		xh += 104.0
	# pinturas
	var ps: Array = SfPerfil.pinturas().keys()
	for i in ps.size():
		var cor: Array = SfPerfil.pinturas()[ps[i]]["cor"]
		var at := Vector2(x + 354.0 + i * 34.0, y + 70.0)
		var cc := Color(cor[0], cor[1], cor[2])
		_bola(at, 12, cc if SfPerfil.tem_pintura(ps[i]) else cc.darkened(0.72))
		_anel(at, 13, UiStyle.GOLD if i == _pint else Color(UiStyle.BORDER, 0.6), 3.5 if i == _pint else 1.5)
		_cliques.append([Rect2(at - Vector2(16, 16), Vector2(32, 32)), _escolher_pintura.bind(i)])
	var id: String = ps[_pint]
	var tem := SfPerfil.tem_pintura(id)
	_t(Vector2(x, y + 104.0) if not tem else Vector2(x + 340.0, y + 104.0), SfTexto.t("Pintura %s") % (str(SfPerfil.pinturas()[id]["nome"]).to_lower() if SfTexto.lingua() == "pt" else SfPerfil.pinturas()[id]["nome"]) if tem else "%s. %s" % [SfPerfil.pinturas()[id]["nome"], SfPerfil.como_ganhar(id)], 17, UiStyle.PALE if tem else RUBRO, -1)

func _piloto(v: Vector2) -> void:
	var nv := SfPerfil.nivel()
	var d := SfPerfil.dados()
	var dir := v.x - 80.0
	UiStyle.big(self, Vector2(dir, 60), SfPerfil.nome(), 27, UiStyle.CREAM, -1, 1)
	_t(Vector2(dir, 90), SfTexto.t("%s, nível %d") % [nv["patente"], nv["nivel"]], 19, UiStyle.GOLD, 1)
	_barra(Rect2(dir - 220, 108, 220, 7), float(nv["tem"]) / nv["falta"], UiStyle.GOLD)
	_t(Vector2(dir, 134), SfTexto.t("%d partidas, %d vitórias, %d abates") % [d["partidas"], d["vitorias"], d["abates"]], 16, UiStyle.PALE, 1)

## Primeira partida: o passo de agora, com as teclas.
func _guia() -> void:
	var g: SfGuia = jogo.guia
	if g == null or g.i >= SfGuia.PASSOS.size() or not jogo.eu.vivo:
		return
	var s: Array = SfGuia.PASSOS[g.i]
	var linhas: Array = [""]
	for w: String in (s[1] as String).split(" "):
		if (linhas[-1] as String).length() + w.length() > 44:
			linhas.append("")
		linhas[-1] += w + " "
	draw_rect(Rect2(24, 110, 430, 76 + linhas.size() * 24), FUNDO)
	UiStyle.big(self, Vector2(44, 136), "Feito!" if g.feito_t > 0.0 else SfTexto.t("Primeira viagem, passo %d de %d") % [g.i + 1, SfGuia.PASSOS.size()], 20, VERDE if g.feito_t > 0.0 else UiStyle.GOLD, -1, -1)
	for i in linhas.size():
		_t(Vector2(44, 164 + i * 24), linhas[i], 18, UiStyle.PALE, -1)
	_t(Vector2(434, 168 + linhas.size() * 24), "H dispensa", 14, UiStyle.DIM, 1)

# ---------------- partida ----------------
func _draw() -> void:
	if jogo.estado == "menu":
		_menu()
		return
	var p: SfPartida = jogo.p
	var n: SfNavio = jogo.visto
	var v := get_viewport_rect().size
	if parte != "":
		var ini := Time.get_ticks_usec()
		match parte:
			"marcas": _marcas(p, n, v)
			"topo":
				_topo(p, n, v)
				_guia()
			"mapa": _mapa(p, n, v)
			"altura": _altura(p, n)
			"painel" when n.vivo: _painel(p, n, v)
			"equipamento" when n.vivo: _equipamento(n, v)
			"contexto" when n.vivo: _contexto(p, n, v)
			"itens" when n.vivo: _itens(n, v)
		custo_ms = (Time.get_ticks_usec() - ini) / 1000.0
		return
	if jogo.esperando:
		draw_rect(Rect2(Vector2.ZERO, v), Color(0.03, 0.02, 0.05))
		UiStyle.big(self, v / 2, "Esperando todos carregarem", 34, UiStyle.CREAM)
		_t(v / 2 + Vector2(0, 50), "Esc sai", 18, UiStyle.DIM)
		return
	if jogo.abertura:
		_abertura(jogo.abertura, p, v)
		return
	if p.fora(n.pos) and n.vivo:
		draw_rect(Rect2(Vector2.ZERO, v), Color(0.3, 0.12, 0.5, 0.2 + 0.06 * sin(p.t * 6.0)))
	if _dor > 0.01:
		for k in 5:
			draw_rect(Rect2(Vector2.ZERO, v).grow(-k * 16.0), Color(1, 0.15, 0.08, _dor * (0.4 - k * 0.075)), false, 17.0)
	if _x_t > 0.0 and n.alvo:
		var o := _na_tela(n.alvo.pos + Vector3(0, 2, 0))
		if o != Vector2.INF:
			var u := _x_t / 0.22
			for g: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				draw_line(o + g * (9.0 + 7.0 * (1.0 - u)), o + g * (21.0 + 9.0 * (1.0 - u)), Color(1, 0.97, 0.9, u), 4.0)
	for i in _avisos.size():
		var a: Array = _avisos[i]
		_t(Vector2(v.x / 2, 150 + i * 30), a[0], 23 if i == 0 else 19, Color(a[1], clampf(a[2] * 2.0, 0.0, 1.0)))
	for i in mini(5, _feed.size()):
		_t(Vector2(v.x - 24, 300 + i * 24), _feed[i][0], 17, Color(UiStyle.GOLD if _feed[i][2] else UiStyle.PALE, clampf(_feed[i][1], 0.0, 1.0)), 1)
	if n != jogo.eu:
		UiStyle.notice(self, Vector2(v.x / 2, v.y - 180), SfTexto.t("Assistindo %s") % n.nome)
		if jogo.online and not jogo.eu.vivo and jogo.estado == "jogo":
			_t(Vector2(v.x / 2, v.y - 140), SfTexto.t("Você caiu em %dº. Tab assiste outro, Enter volta à sala.") % jogo.eu.lugar_final, 19, UiStyle.CREAM)
	if jogo.rep and jogo.rep.comecou and jogo.rep.parado > 1.0:
		UiStyle.big(self, Vector2(v.x / 2, v.y * 0.36), "Sem resposta de quem hospeda", 26, RUBRO)
	if jogo.estado == "fim":
		_fim(p, v)
	elif jogo.pausado:
		_ajuda(v)

func _abertura(a: SfAbertura, p: SfPartida, v: Vector2) -> void:
	var faixa := 92.0 * (1.0 - smoothstep(SfAbertura.FIM - 1.0, SfAbertura.FIM - 0.1, a.t))
	draw_rect(Rect2(0, 0, v.x, faixa), Color.BLACK)
	draw_rect(Rect2(0, v.y - faixa, v.x, faixa), Color.BLACK)
	var c := v.x / 2
	if a.plano() == 0:
		var k := clampf((a.t - 1.3) * 1.8, 0.0, 1.0) * clampf((SfAbertura.CORTE - a.t) * 5.0, 0.0, 1.0)
		if a.t > 0.7:
			if _letreiro == null:
				_letreiro = SfLetreiro.new()
				add_child(_letreiro)
			var larg := 820.0 + 26.0 * a.t
			_letreiro.por(Vector2(c - larg / 2.0, v.y * 0.6 - larg * 0.174), larg, a.t - _logo_t if _logo_t > 0.0 else 0.0)
			_letreiro.modulate = Color(1, 1, 1, 1.0 - a.escuro())      # filho fica por cima do escuro
			_logo_t = a.t
		_t(Vector2(c, v.y * 0.6 + 196), SfTexto.t("%d capitães. Só %s fica no céu.") % [p.navios.size(), SfTexto.t("um esquadrão") if p.tam_equipe > 1 else SfTexto.t("um")], 25, Color(UiStyle.GOLD, k * clampf((a.t - 2.0) * 2.0, 0.0, 1.0)))
	else:
		if _letreiro:
			_letreiro.queue_free()
			_letreiro = null
		var u := a.t - SfAbertura.FREIO - 0.3
		var k := clampf(u * 3.0, 0.0, 1.0) * clampf((2.7 - u) * 2.5, 0.0, 1.0)
		if k > 0.0:
			UiStyle.big(self, Vector2(90 + 30.0 * (1.0 - k), v.y - 190), p.d["regioes"][a.ilha["regiao"]]["nome"], 60, Color(UiStyle.CREAM, k), -1, -1)
			_t(Vector2(94 + 30.0 * (1.0 - k), v.y - 138), SfTexto.t("%d baús nesta ilha") % a.ilha["n_baus"], 24, Color(UiStyle.GOLD, k), -1)
		var f: float = SfAbertura.FIM - a.t
		if f < 3.0:
			var x := f - floorf(f)
			UiStyle.big(self, Vector2(c, v.y * 0.3), str(ceili(f)), int(90 + 70 * x * x), Color(UiStyle.GOLD, clampf(x * 3.0, 0.0, 1.0)))
	if a.t < SfAbertura.FIM - 1.0 and not jogo.online:
		_t(Vector2(v.x - 30, v.y - 40), "Espaço pula", 16, UiStyle.DIM, 1)
	draw_rect(Rect2(Vector2.ZERO, v), Color(0, 0, 0, a.escuro()))

## Marca de acerto no meio do alvo.
var _x_t := 0.0
var _perf_t := 0.0
var _esp_cheio := false
var _rastro := 1.0
var _salva := [0, 0, 0.0]      ## balas, acertos, segundos que ainda aparece
var _alc_t := 0.0
var _alc_quem: Variant = null      ## alvo que já estava ao alcance
func acertei() -> void:
	_x_t = 0.22

func _tempo(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]

## Faixa de arco em quadriláteros soltos. Uma malha por arco (canvas_item_add_triangle_array, draw_arc, draw_polygon)
## cria um bloco de memória de vídeo a cada desenho: na placa integrada a mira sozinha custava 12 ms por quadro.
## draw_primitive vai junto com o resto. Ângulos em graus, 0 = direita, sentido horário.
func _arco(c: Vector2, r: float, de: float, ate: float, cor: Color, w: float) -> void:
	if absf(ate - de) < 0.5:
		return
	var n := maxi(2, ceili(absf(ate - de) / (9.0 if r < 90.0 else 6.0)))
	var cores := PackedColorArray([cor])
	var uv := PackedVector2Array()
	var passo := deg_to_rad((ate - de) / n)
	var d := Vector2.from_angle(deg_to_rad(de))
	var dentro := r - w * 0.5
	var fora := r + w * 0.5
	for i in n:
		var e := d.rotated(passo)
		draw_primitive(PackedVector2Array([c + d * dentro, c + d * fora, c + e * fora, c + e * dentro]), cores, uv)
		d = e

func _losango(c: Vector2, r: float, cor: Color) -> void:
	UiStyle.tri(self, c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(-r, 0), cor)
	UiStyle.tri(self, c + Vector2(0, r), c + Vector2(-r, 0), c + Vector2(r, 0), cor)

const FUNDO := Color(0.07, 0.05, 0.05, 0.5)

## Bússola: uma linha fina com os rumos, o alvo, o abrigo e o baú raro mais perto.
func _topo(p: SfPartida, n: SfNavio, v: Vector2) -> void:
	var c := Vector2(v.x / 2, 36)
	var L := 300.0
	draw_line(c - Vector2(L, 0), c + Vector2(L, 0), Color(0, 0, 0, 0.32), 9.0)
	draw_line(c - Vector2(L, 0), c + Vector2(L, 0), Color(UiStyle.CREAM, 0.45), 2.0)
	var olha: Vector3 = -(jogo.cam as Camera3D).global_basis.z
	var meu := rad_to_deg(atan2(olha.z, olha.x))
	var onde := func(g: float) -> float: return wrapf(g - meu, -180.0, 180.0) / 75.0
	for g in range(0, 360, 15):
		var u: float = onde.call(float(g))
		if absf(u) < 1.0:
			var al := 1.0 - pow(absf(u), 3.0)
			if g % 90 == 0:
				_t(c + Vector2(u * L, 0), ["L", "S", "O", "N"][g / 90], 18, Color(UiStyle.CREAM, al))
			else:
				draw_line(c + Vector2(u * L, -4), c + Vector2(u * L, 4), Color(UiStyle.CREAM, 0.55 * al), 2.0)
	var marca := func(w: Vector3, cor: Color) -> void:
		var u := clampf(onde.call(rad_to_deg(atan2(w.z - n.pos.z, w.x - n.pos.x))), -1.0, 1.0)
		_losango(c + Vector2(u * L, 0), 9.0, Color(0, 0, 0, 0.6))
		_losango(c + Vector2(u * L, 0), 6.5, cor)
	var raro: SfBau = null
	for b in p.baus:
		if b.grau == 3 and not p.fora(b.pos) and (raro == null or b.pos.distance_to(n.pos) < raro.pos.distance_to(n.pos)):
			raro = b
	for m in p.navios:      # inimigos por perto, ou que acabaram de atirar
		if m.vivo and m.equipe != n.equipe and m != n.alvo and m.oculto_t <= 0.0 and m.pos.distance_to(n.pos) < (260.0 if m.fora_combate > 2.0 else 420.0):
			var u: float = onde.call(rad_to_deg(atan2(m.pos.z - n.pos.z, m.pos.x - n.pos.x)))
			if absf(u) < 1.0:
				_bola(c + Vector2(u * L, 0), 4.0, RUBRO)
	if raro:
		marca.call(raro.pos, SfDados.CORES[3])
	var ao_abrigo := Vector2(n.pos.x, n.pos.z).distance_to(p.prox_olho) - p.prox_raio()
	if ao_abrigo > 0.0:
		marca.call(Vector3(p.prox_olho.x, 0, p.prox_olho.y), Color.WHITE)
	if n.alvo:
		marca.call(n.alvo.pos, RUBRO)
	UiStyle.big(self, c + Vector2(-L - 34, 0), str(p.vivos()), 26)
	_t(c + Vector2(-L - 34, 23), "navios", 13)
	UiStyle.big(self, c + Vector2(L + 34, 0), str(n.abates), 26)
	_t(c + Vector2(L + 34, 23), "abates", 13)
	var ult: bool = p.fase >= (p.d["tempestade"] as Array).size()
	var rubro: bool = p.fechando or ult
	_t(c + Vector2(0, 30), (SfTexto.t("Tempestade fechando, ") if p.fechando else SfTexto.t("Tempestade em ")) + _tempo(p.fase_t) if not ult else "Sem abrigo", 17, RUBRO if rubro else UiStyle.CREAM)
	if p.fora(n.pos) and n.vivo:
		var q := "Volte para o abrigo"
		if n.pos.y < p.chao: q = "A tempestade vem de baixo: suba"
		elif n.pos.y > p.teto: q = "A tempestade vem de cima: desça"
		UiStyle.big(self, c + Vector2(0, 66), q, 28, RUBRO)
	elif n.vivo and p.fechando and p.olho_raio - Vector2(n.pos.x, n.pos.z).distance_to(p.olho) < 260.0:
		UiStyle.big(self, c + Vector2(0, 62), SfTexto.t("Tempestade a %d m") % maxi(0, roundi(p.olho_raio - Vector2(n.pos.x, n.pos.z).distance_to(p.olho))), 22, RUBRO)
	elif ao_abrigo > 0.0:
		_t(c + Vector2(0, 53), SfTexto.t("Abrigo a %d m") % roundi(ao_abrigo), 15, Color(1, 1, 1, 0.8))

## Carta do mundo: aparece no centro enquanto M está apertado. Fora isso, a bússola basta.
func _mapa(p: SfPartida, n: SfNavio, v: Vector2) -> void:
	if not Input.is_physical_key_pressed(KEY_M):
		return
	var R := 350.0
	var c := v * 0.5 + Vector2(0, 10)
	var k := R / (p.raio_mapa * 1.08)
	_bola(c, R, Color(0.24, 0.14, 0.36, 0.82))
	_anel(c, R, Color(UiStyle.CREAM, 0.5), 2.0)
	var q := func(w: Vector3) -> Vector2:
		var o := Vector2(w.x, w.z) * k
		return c + (o if o.length() < R - 3 else o.normalized() * (R - 3))
	# círculo da tempestade em triângulos (pode sair pela borda do mapa), num desenho só
	var pts := PackedVector2Array([c + (p.olho * k).limit_length(R)])
	var idx := PackedInt32Array()
	for i in 48:
		pts.append(c + ((p.olho + Vector2.from_angle(TAU * i / 48.0) * p.olho_raio) * k).limit_length(R))
		idx.append_array([0, i + 1, (i + 1) % 48 + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, PackedColorArray([Color(0.09, 0.09, 0.13, 0.72)]))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			draw_line(c + Vector2(sx, sz).normalized() * R * 0.17, c + Vector2(sx, sz).normalized() * R * 0.9, Color(1, 1, 1, 0.07), 16.0)
	for i in p.ilhas:
		_bola(q.call(i["pos"]), maxf(2.0, i["raio"] * k), {"norte": Color(0.5, 0.5, 0.56), "leste": Color(0.72, 0.55, 0.4), "oeste": Color(0.62, 0.6, 0.42), "centro": Color(0.8, 0.62, 0.3), "reliquias": Color(0.7, 0.95, 1.0)}.get(i["regiao"], Color(0.36, 0.56, 0.32)))
	if p.fase < (p.d["tempestade"] as Array).size() and p.prox_raio() > 1.0:
		_anel(c + p.prox_olho * k, p.prox_raio() * k, Color.WHITE, 2.0)
	var vistas_ := {}
	for i in p.ilhas:      # um nome por região, na ilha mais perto do meio dela
		if i["regiao"] in ["bordas", "reliquias"] or vistas_.has(i["regiao"]):
			continue
		vistas_[i["regiao"]] = true
		_t(q.call(i["pos"]) + Vector2(0, float(i["raio"]) * k + 14.0), p.d["regioes"][i["regiao"]]["nome"], 17, UiStyle.CREAM)
	var tesouro: bool = n.pecas.get("porao", "") == "mapa"
	for b in p.baus:
		if b.tipo == "carga" or tesouro or (b.grau == 3 and b.pos.distance_to(n.pos) < 400.0):
			_bola(q.call(b.pos), 6.0, SfDados.CORES[b.grau])
	for m in p.navios:
		if not m.vivo:
			continue
		var amigo: bool = m.equipe == n.equipe
		# inimigo aparece se está perto, brigando ou exposto no céu superior
		if not amigo and (m.oculto_t > 0.0 or (m.pos.distance_to(n.pos) > 260.0 and m.fora_combate > 2.0 and p.camada(m.pos.y) < 2)):
			continue
		var o: Vector2 = q.call(m.pos)
		var f := Vector2(m.frente().x, m.frente().z)
		var s := 17.0 if m == n else 12.0
		UiStyle.tri(self, o + f * s, o - f * s * 0.7 + f.orthogonal() * s * 0.65, o - f * s * 0.7 - f.orthogonal() * s * 0.65, Color.WHITE if m == n else (UiStyle.TEAM[0] if amigo else RUBRO))

## Mostrador: velocidade no meio; por fora, a carga de cada costado e da proa; por dentro, a altitude.
func _altura(p: SfPartida, n: SfNavio) -> void:
	if not n.vivo:
		return
	var v := get_viewport_rect().size
	var c := Vector2(v.x - 116, v.y - 112)
	_bola(c, 84.0, FUNDO)
	for s: Array in [["bombordo", "bordo", 128.0, 232.0], ["proa", "proa", 246.0, 294.0], ["estibordo", "bordo", 52.0, -52.0]]:
		var id: String = n.armas[s[1]]
		if id == "":
			continue
		var tudo: float = float(p.d["armas"][id]["recarga"]) * n.recarga_k
		var f := 1.0 - clampf(n.espera[s[0]] / maxf(tudo, 0.01), 0.0, 1.0)
		var cor: Color = VERDE if p.pode_atirar(n, s[0]) and f >= 1.0 else (UiStyle.GOLD if f >= 1.0 else UiStyle.CREAM)
		_arco(c, 84.0, s[2], s[3], Color(0, 0, 0, 0.45), 9.0)
		_arco(c, 84.0, s[2], lerpf(s[2], s[3], f), cor, 6.0)
	# altitude: arco de baixo, com a tempestade em roxo e o alvo em vermelho
	var g := func(h: float) -> float: return lerpf(155.0, 25.0, clampf(h / p.alt_max, 0.0, 1.0))
	_arco(c, 66.0, 155.0, 25.0, Color(UiStyle.CREAM, 0.35), 4.0)
	_arco(c, 66.0, 155.0, g.call(p.chao), Color(0.62, 0.35, 0.95), 5.0)
	_arco(c, 66.0, g.call(p.teto), 25.0, Color(0.62, 0.35, 0.95), 5.0)
	if n.alvo:
		_bola(c + Vector2.from_angle(deg_to_rad(g.call(n.alvo.pos.y))) * 66.0, 4.5, RUBRO)
	_bola(c + Vector2.from_angle(deg_to_rad(g.call(n.pos.y))) * 66.0, 6.5, UiStyle.CREAM)
	UiStyle.big(self, c - Vector2(0, 20), str(roundi(n.vel.length())), 42)
	_t(c + Vector2(0, 10), "m/s", 14)
	_t(c + Vector2(0, 34), "%d m" % roundi(n.pos.y), 18, UiStyle.GOLD)
	if n.vento.length() > 3.0:
		_t(c - Vector2(0, 104), "A favor do vento" if n.vento.dot(n.frente()) > 0.0 else "Contra o vento", 15, UiStyle.CREAM)

func _casa(at: Vector2, icone: String, tecla: String, falta: float, total: float, on: bool = true) -> void:
	var pronta := falta <= 0.0 and on
	_losango(at, 35.0, Color(UiStyle.CREAM, 0.85 if pronta else 0.25))
	_losango(at, 32.5, Color(0.09, 0.06, 0.06, 0.9))
	var tx := UiStyle.icon(icone)
	if tx:      # só o miolo do ícone, recortado em losango
		var m := tx.get_size()
		var tom := Color.WHITE if pronta else Color(0.42, 0.42, 0.46)
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		for d: Vector2 in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]:
			pts.append(at + d * 30.0)
			uvs.append(Vector2(0.5, 0.5) + d * 0.46)
		draw_primitive(pts, PackedColorArray([tom, tom, tom, tom]), uvs, tx)
	if falta > 0.95:
		UiStyle.big(self, at, str(ceili(falta)), 24)
	_t(at + Vector2(0, 46), tecla, 17, UiStyle.CREAM if pronta else UiStyle.DIM)

func _painel(p: SfPartida, n: SfNavio, v: Vector2) -> void:
	# vida: no centro, embaixo do navio, onde o olho já está. Verde, amarela, vermelha; o que acabou de sair fica claro
	var larg := 460.0
	var a := Vector2(v.x / 2 - larg / 2, v.y - 52)
	var f := n.fracao()
	_rastro = f if f > _rastro else maxf(f, _rastro - 0.06)
	var cor := UiStyle.HULL if f > 0.55 else (UiStyle.GOLD if f > 0.3 else RUBRO)
	if f <= 0.3 and fmod(p.t, 0.7) < 0.35:
		cor = cor.lightened(0.35)
	draw_rect(Rect2(a, Vector2(larg, 18)).grow(3), Color(0.05, 0.03, 0.03, 0.72))
	draw_rect(Rect2(a, Vector2(larg * _rastro, 18)), Color(0.62, 0.3, 0.2, 0.9))
	draw_rect(Rect2(a, Vector2(larg * f, 18)), cor)
	draw_rect(Rect2(a, Vector2(larg * f, 6)), Color(1, 1, 1, 0.22))
	var gomos := maxi(1, roundi(n.casco_max / 250.0))
	for i in range(1, gomos):
		draw_rect(Rect2(a.x + larg * i / gomos - 1.0, a.y, 2, 18), Color(0.05, 0.03, 0.03, 0.55))
	if n.escudo > 0.0:
		draw_rect(Rect2(a.x, a.y - 9, larg * clampf(n.escudo / n.casco_max, 0, 1), 5), UiStyle.GOLD)
	_t(a + Vector2(0, -16), "Vida", 17, UiStyle.CREAM, -1)
	UiStyle.big(self, a + Vector2(larg, -16), "%d / %d" % [ceili(n.casco), roundi(n.casco_max)], 20, cor if f <= 0.55 else UiStyle.CREAM, -1, 1)
	# habilidades, à esquerda do mostrador
	var x := v.x - 508.0
	for h: Array in [["h1", "1"], ["h2", "2"]]:
		_casa(Vector2(x, v.y - 92), n.c[h[0]]["icone"], h[1], n.espera[h[0]], float(n.c[h[0]]["recarga"]))
		x += 78
	# especial: maior, com a carga correndo em volta; pronto, pulsa
	var esp := Vector2(x + 8, v.y - 100)
	var cheio := n.especial >= 1.0
	if cheio:
		var u := fmod(Time.get_ticks_msec() * 0.001, 1.1) / 1.1
		_arco(esp, 42.0 + 14.0 * u, 0.0, 360.0, Color(UiStyle.GOLD, 0.8 * (1.0 - u)), 4.0)
	_arco(esp, 43.0, 0.0, 360.0, Color(0.05, 0.03, 0.03, 0.7), 8.0)
	_arco(esp, 43.0, -90.0, -90.0 + 360.0 * n.especial, UiStyle.GOLD, 5.0)
	_casa(esp, n.c["h3"]["icone"], "3", 0.0, 1.0, cheio or n.rajada_t > 0.0)
	if not cheio and n.especial > 0.0:
		UiStyle.big(self, esp, "%d%%" % floori(n.especial * 100.0), 18)
	x += 94
	_casa(Vector2(x, v.y - 92), "i_remendo", "R", n.kit_t, float(p.d["navio"]["kit_seg"]), n.kits > 0)
	if n.kits > 1:
		_t(Vector2(x + 26, v.y - 118), "x%d" % n.kits, 16)
	# melhorias: só aparecem quando a sucata dá
	var y := v.y - 226.0
	for m: Array in [["casco", "C", "Casco"], ["motor", "X", "Motor"], ["arma", "Z", "Canhões"]]:
		var k := n.custo(m[0])
		if k > 0 and n.sucata >= k:
			UiStyle.key_tag(self, Vector2(v.x - 44, y), m[1])
			_t(Vector2(v.x - 68, y), "%s %d" % [m[2], n.melhorias[m[0]] + 1], 17, UiStyle.GOLD, 1)
			y -= 34

const CASAS := ["bordo", "proa", "motor", "blindagem", "arsenal", "porao"]
## Barra de baixo: sucata e os seis lugares do navio, cada um com o que está dando.
func _equipamento(n: SfNavio, v: Vector2) -> void:
	var a := Vector2(28, v.y - 62)
	UiStyle.image(self, "coin", Rect2(a.x, a.y - 11, 22, 22))
	UiStyle.big(self, a + Vector2(27, 0), str(n.sucata), 20, UiStyle.GOLD, -1, -1)
	UiStyle.key_tag(self, a + Vector2(11, 31), "I")
	_t(a + Vector2(27, 31), "detalhes", 13, UiStyle.CREAM, -1)
	var x := a.x + 116.0
	for l: String in CASAS:
		var it := n.item_em(l)
		if it.is_empty():
			UiStyle.slot(self, "", Vector2(x, a.y), 36, Color(1, 1, 1, 0.35))
			_t(Vector2(x, a.y + 31), {"proa": "frente", "porao": "porão"}.get(l, l), 13, Color(UiStyle.PALE, 0.5))
		else:
			UiStyle.slot(self, SfDados.ficha(it)["icone"], Vector2(x, a.y), 36, SfDados.CORES[int(it["grau"])])
			_t(Vector2(x, a.y + 31), SfDados.curto(it), 13, SfDados.CORES[int(it["grau"])])
		x += 76.0

## Uma linha da comparação: nome, antes, depois. Verde ganha, vermelho perde.
func _linha_item(x: float, y: float, larg: float, l: Dictionary) -> void:
	var cor := VERDE if l["bom"] else RUBRO
	var s := Vector2(x + 7, y)
	var q := 1.0 if l["bom"] else -1.0      # seta para cima ou para baixo: não depende só da cor
	UiStyle.tri(self, s + Vector2(0, -6 * q), s + Vector2(7, 5 * q), s + Vector2(-7, 5 * q), cor)
	if l["de"] < 0.0:
		_t(Vector2(x + 24, y), l["nome"] if l["para"] > 0.0 else SfTexto.t("Perde: %s") % SfTexto.t(l["nome"]).to_lower(), 17, cor, -1)
		return
	_t(Vector2(x + 24, y), l["nome"], 17, UiStyle.PALE, -1)
	var casa := func(f: float) -> String: return str(roundi(f)) if absf(f) >= 20.0 else ("%.1f" % f).replace(".", SfTexto.virgula())
	_t(Vector2(x + larg, y), ("%s → %s%s" % [casa.call(l["de"]), casa.call(l["para"]), l["un"]]) if l["de"] > 0.0 else "%s%s" % [casa.call(l["para"]), l["un"]], 17, cor, 1)

## Fichas à esquerda: o que acabou de entrar e a troca que espera resposta. Segurando I, o navio inteiro.
func _itens(n: SfNavio, v: Vector2) -> void:
	if Input.is_physical_key_pressed(KEY_I):
		_meu_navio(n, v)
		return
	var larg := 430.0
	var base := v.y - 112.0
	if not n.oferta.is_empty():
		var it := n.oferta
		var ls: Array = it["linhas"]
		var h := 150.0 + ls.size() * 25.0
		var r := Rect2(24, base - h, larg, h)
		var tem := n.item_em(n.lugar_de(it))
		draw_rect(r, Color(0.07, 0.05, 0.05, 0.86))
		draw_rect(Rect2(r.position, Vector2(5, h)), UiStyle.GOLD)
		var x := r.position.x + 22
		var y := r.position.y + 24
		UiStyle.big(self, Vector2(x, y), SfTexto.t("Trocar? %s") % SfDados.lugar(n.lugar_de(it)), 20, UiStyle.GOLD, -1, -1)
		_t(Vector2(r.end.x - 16, y), "%d s" % ceili(it["t"]), 17, UiStyle.PALE, 1)
		for k in 2:
			var q: Dictionary = [tem, it][k]
			var at := Vector2(x + 18 + k * 200.0, y + 44)
			UiStyle.slot(self, SfDados.ficha(q)["icone"], at, 38, SfDados.CORES[int(q["grau"])])
			_t(at + Vector2(26, -9), "a sua" if k == 0 else "a nova", 14, UiStyle.DIM if k == 0 else UiStyle.GOLD, -1)
			_t(at + Vector2(26, 9), SfDados.nome_item(q), 15, SfDados.CORES[int(q["grau"])], -1)
		y += 86
		for l: Dictionary in ls:
			_linha_item(x, y, larg - 40, l)
			y += 25
		y = r.end.y - 26
		UiStyle.key_tag(self, Vector2(x + 10, y), "G")
		_t(Vector2(x + 30, y), "trocar", 17, UiStyle.CREAM, -1)
		UiStyle.key_tag(self, Vector2(x + 132, y), "F")
		_t(Vector2(x + 152, y), SfTexto.t("ficar com a sua, +%d de sucata") % (int(SfDados.d["saque"]["desmanche"]) * int(it["grau"])), 17, UiStyle.CREAM, -1)
		base = r.position.y - 10
	for g: Array in jogo.hud._ganhos:
		var ls: Array = g[1]
		var h := 58.0 + ls.size() * 25.0
		if base - h < 230.0:
			break
		var r := Rect2(24, base - h, larg, h)
		var cor: Color = SfDados.CORES[int(g[0]["grau"])]
		draw_rect(r, Color(0.07, 0.05, 0.05, 0.72))
		draw_rect(Rect2(r.position, Vector2(5, h)), VERDE)
		UiStyle.slot(self, SfDados.ficha(g[0])["icone"], r.position + Vector2(38, 28), 34, cor)
		_t(r.position + Vector2(64, 19), SfTexto.t("Equipou: %s") % SfDados.lugar(n.lugar_de(g[0])).to_lower(), 14, VERDE, -1)
		_t(r.position + Vector2(64, 38), SfDados.nome_item(g[0]), 18, cor, -1)
		for k in ls.size():
			_linha_item(r.position.x + 22, r.position.y + 64 + k * 25.0, larg - 40, ls[k])
		base = r.position.y - 10

func _meu_navio(n: SfNavio, v: Vector2) -> void:
	var r := Rect2(v.x / 2 - 490, v.y / 2 - 260, 980, 500)
	draw_rect(r, Color(0.07, 0.05, 0.05, 0.9))
	UiStyle.big(self, r.position + Vector2(34, 38), "Seu navio", 30, UiStyle.CREAM, -1, -1)
	var y := r.position.y + 98
	for l: String in CASAS:
		var it := n.item_em(l)
		var at := Vector2(r.position.x + 60, y)
		if it.is_empty():
			UiStyle.slot(self, "", at, 46, Color(1, 1, 1, 0.35))
			_t(at + Vector2(38, 0), SfTexto.t("%s: vazio, procure nos baús") % SfDados.lugar(l), 17, UiStyle.DIM, -1)
		else:
			UiStyle.slot(self, SfDados.ficha(it)["icone"], at, 46, SfDados.CORES[int(it["grau"])])
			_t(at + Vector2(38, -12), "%s (%s, %s)" % [SfDados.nome_item(it), SfDados.lugar(l).to_lower(), SfTexto.t(SfDados.GRAU[int(it["grau"])])], 18, SfDados.CORES[int(it["grau"])], -1)
			_t(at + Vector2(38, 12), SfDados.efeito(it), 16, UiStyle.PALE, -1)
		y += 66
	var nu := n.numeros()
	y = r.position.y + 88
	for k: String in nu:
		if nu[k][0] < 0.05:
			continue
		_t(Vector2(r.position.x + 600, y), k, 17, UiStyle.PALE, -1)
		_t(Vector2(r.end.x - 34, y), "%d%s" % [roundi(nu[k][0]), nu[k][1]] if nu[k][0] >= 20.0 else ("%.1f%s" % [nu[k][0], nu[k][1]]).replace(".", SfTexto.virgula()), 17, UiStyle.GOLD, 1)
		y += 28

## Mira: o anel fecha enquanto firma. Traços finos e cinza, fora do alcance; anel dourado cheio com cantos, o tiro chega;
## verde, solte agora (tiro perfeito).
func _mira(p: SfPartida, n: SfNavio, a: Variant, c: Vector2) -> void:
	var lado := "proa" if n.armas["proa"] != "" and p.no_arco(n, a, true) == "proa" else "bordo"
	var bat := "proa" if lado == "proa" else p.bateria(n, a)
	var dist: float = n.pos.distance_to(a.pos)
	var alc := p.alcance_contra(n, lado, a)
	var chega := p.alcanca(n, a, lado)      # o tiro dado agora chega nele
	var esp: float = n.espera[bat]
	var morto: bool = lado == "bordo" and not p.costado(n, a)
	# o raio é a área real onde a maior parte da salva vai cair, vista desta câmera
	var cam: Camera3D = jogo.cam
	var foco := get_viewport_rect().size.y * 0.5 / tan(deg_to_rad(cam.fov * 0.5))
	var r := clampf(dist * p.dispersao(n, lado, n.carga) * 1.4 * foco / maxf(cam.position.distance_to(a.pos), 1.0), 24.0, 130.0)
	var cor := UiStyle.GOLD if chega else Color(0.86, 0.88, 0.92, 0.6)
	var aviso := ""
	if not chega:
		aviso = "Fugindo: não alcança" if dist <= alc else SfTexto.t("Longe: faltam %d m") % ceili(dist - alc)
	elif dist > alc:
		aviso = "Vindo: já pode atirar"
	if p.perfeito(n):      # a hora de soltar
		cor = VERDE
	elif n.firme_t > 0.0 and n.carga < 1.0:
		aviso = "Mira cansada"
	if chega and not morto:
		# dentro do alcance: anel cheio e quatro cantos
		_arco(c, r, 0.0, 360.0, Color(0, 0, 0, 0.45), 9.0 if p.perfeito(n) else 7.0)
		_anel(c, r, Color(cor, 0.45) if esp > 0.0 else cor, 8.0 if p.perfeito(n) else 4.5)
		for k in (4 if n.carga <= 0.0 else 0):      # carregando, o arco da trava toma o lugar dos cantos
			var g := 45.0 + k * 90.0
			_arco(c, r + 13.0, g - 16.0, g + 16.0, cor, 5.0)
	else:
		# fora: só traços finos, que fecham conforme chega perto
		var f := clampf(alc / maxf(dist, 1.0), 0.0, 1.0) if not morto else 1.0
		for k in 4:
			_arco(c, r, k * 90.0 - 38.0 * f, k * 90.0 + 38.0 * f, Color(cor, 0.6), 2.5)
	if n.carga > 0.0 and esp <= 0.0:      # quanto da mira travou, e o que está atrapalhando
		_arco(c, r + 12.0, -90.0, -90.0 + 360.0 * n.carga, Color(cor, 0.95), 4.0)
		_t(c + Vector2(r + 46.0, 0), "%d%%" % roundi(n.carga * 100.0), 20, cor)
		if aviso == "" and n.carga < 1.0 and p.firmeza(n, a) < 0.45:
			aviso = "Curva atrapalha a mira" if absf(n.giro) > n.giro_max * 0.5 else "Alvo manobrando"
	if esp > 0.0:
		var tudo := float(p.d["armas"][n.armas[lado]]["recarga"]) * n.recarga_k
		_barra(Rect2(c.x - 32, c.y + r + 22, 64, 6), 1.0 - esp / maxf(tudo, 0.01), UiStyle.CREAM)
	if jogo.hud._alc_t > 0.0:      # acabou de entrar no alcance
		var u: float = 1.0 - jogo.hud._alc_t / 0.45
		_anel(c, r + 14.0 + 46.0 * u, Color(UiStyle.GOLD, 1.0 - u), 5.0)
	# onde a salva vai cair, para quem está em movimento
	var e := _na_tela(p.encontro(n, a, lado) + Vector3(0, 2, 0))
	if chega and e != Vector2.INF and e.distance_to(c) > r + 8.0:
		var d := (e - c).normalized()
		draw_line(c + d * (r + 4.0), e - d * 9.0, Color(cor, 0.5), 2.0)
		_losango(e, 9.0, Color(0, 0, 0, 0.6))
		_losango(e, 6.5, cor)
	if morto:      # ângulo morto: mostra para que lado virar
		var v: Vector3 = a.pos - n.pos
		var frente_ := n.frente().dot(v) > 0.0
		var dir := 1.0 if (n.direita().dot(v) > 0.0) != frente_ else -1.0      # o giro mais curto até o costado
		if chega:
			aviso = SfTexto.t("Vire: %s") % ("D" if dir > 0.0 else "A")
		var x := c + Vector2(dir * (r + 22.0), 0)
		UiStyle.tri(self, x + Vector2(dir * 20.0, 0), x + Vector2(0, -13), x + Vector2(0, 13), UiStyle.GOLD)
	var sv: Array = jogo.hud._salva
	if sv[2] > 0.0 and sv[0] > 0 and sv[2] < 1.0:      # quantas balas da última salva acertaram
		_t(c - Vector2(0, r + 70.0), SfTexto.t("%d de %d") % [mini(sv[1], sv[0]), sv[0]], 20, Color(VERDE if sv[1] >= sv[0] * 0.7 else (UiStyle.GOLD if sv[1] > 0 else Color(0.8, 0.82, 0.86)), clampf(sv[2] * 3.0, 0.0, 1.0)))
	if jogo.hud._perf_t > 0.0:
		_t(c - Vector2(0, r + 46.0), "Perfeito!", 24, Color(VERDE, clampf(jogo.hud._perf_t * 3.0, 0.0, 1.0)))
	if aviso != "":
		_t(c + Vector2(0, r + 40), aviso, 17, UiStyle.GOLD if chega else Color(0.92, 0.93, 0.96))

func _na_tela(w: Vector3) -> Vector2:
	var c: Camera3D = jogo.cam
	return Vector2.INF if c.is_position_behind(w) else c.unproject_position(w)

## Alvo fora da tela: seta na borda, com a distância.
func _fora_da_tela(n: SfNavio, v: Vector2) -> void:
	var cam: Camera3D = jogo.cam
	var o: Vector3 = cam.global_transform.affine_inverse() * (n.alvo.pos + Vector3(0, 3, 0))
	if o.z < 0.0 and Rect2(Vector2.ZERO, v).has_point(cam.unproject_position(n.alvo.pos + Vector3(0, 3, 0))):
		return
	var d := Vector2(o.x, -o.y)
	if o.z > 0.0:      # atrás da câmera: manda para o lado, não para cima ou para baixo
		d.y *= 0.25
	d = d.normalized() if d.length() > 0.01 else Vector2.RIGHT
	var meia := v * 0.5 - Vector2(150, 190)
	var at := v * 0.5 + d * minf(meia.x / maxf(absf(d.x), 0.001), meia.y / maxf(absf(d.y), 0.001))
	UiStyle.tri(self, at + d * 24.0, at + d.orthogonal() * 14.0, at - d.orthogonal() * 14.0, RUBRO)
	_t(at + Vector2(0, 34), "%s  %d m" % [n.alvo.nome, roundi(n.pos.distance_to(n.alvo.pos))], 16, RUBRO.lightened(0.45))

func _marcas(p: SfPartida, n: SfNavio, v: Vector2) -> void:
	if n.alvo and n.vivo:
		_fora_da_tela(n, v)
	var outros := 0
	for m: Variant in p._todos_l:
		outros += int(m != n.alvo and p.alvo_valido(n, m))
	for m: Variant in p._todos_l:
		if not m.vivo or m == n or m.oculto_t > 0.0:
			continue
		var amigo: bool = m.equipe == n.equipe
		var q: float = m.pos.distance_to(n.pos)
		var e_alvo: bool = m == n.alvo
		if q > (900.0 if amigo else 360.0) and not e_alvo:
			continue
		var base: Vector3 = (jogo.vistas[m] as Node3D).position if m is SfNavio else m.pos
		var s := _na_tela(base + Vector3(0, 13 if m is SfNavio else 9, 0))
		if s == Vector2.INF or not Rect2(Vector2.ZERO, v).grow(30).has_point(s):
			continue
		var cor: Color = UiStyle.TEAM[0] if amigo else RUBRO
		var w := 96.0 if e_alvo else 46.0
		_barra(Rect2(s.x - w / 2, s.y, w, 7 if e_alvo else 5), m.fracao(), cor)
		if e_alvo or amigo:
			_t(s - Vector2(0, 12), "%s  %d m" % [m.nome, roundi(q)], 16, cor.lightened(0.45))
		if e_alvo and n == jogo.eu and outros > 0:      # há em quem mais mirar
			UiStyle.key_tag(self, s + Vector2(-58, -40), "Tab")
			_t(s + Vector2(-28, -40), "trocar alvo", 15, UiStyle.CREAM, -1)
		if not e_alvo and not amigo and p.alvo_valido(n, m):      # dá para trocar para este
			var c := _na_tela(base + Vector3(0, 2, 0))
			if c != Vector2.INF:
				if p.alcanca(n, m, "bordo"):      # ao alcance: ponto cheio; longe: argola apagada
					_bola(c, 8.0, Color(0, 0, 0, 0.5))
					_bola(c, 6.0, UiStyle.GOLD)
				else:
					_anel(c, 11.0, Color(1, 1, 1, 0.35), 2.0)
		if e_alvo:
			var c := _na_tela(base + Vector3(0, 2, 0))
			if c != Vector2.INF:
				_mira(p, n, m, c)
	for b in p.baus:
		var q := b.pos.distance_to(n.pos)
		if q < (170.0 if b.grau < 3 else 650.0):
			var s := _na_tela(b.pos + Vector3(0, 7, 0))
			if s != Vector2.INF and Rect2(Vector2.ZERO, v).has_point(s):
				var c: Color = SfDados.CORES[b.grau]
				UiStyle.tri(self, s + Vector2(0, 8), s + Vector2(-6, 0), s + Vector2(6, 0), c)
				UiStyle.tri(self, s + Vector2(0, -8), s + Vector2(-6, 0), s + Vector2(6, 0), c)
				_t(s - Vector2(0, 18), "%d m" % roundi(q), 13, c)

## Só a ação que faz sentido agora: saque ou troca de peça.
func _contexto(p: SfPartida, n: SfNavio, v: Vector2) -> void:
	var at := Vector2(v.x / 2, v.y - 205)
	if n.bau:
		var s: Dictionary = p.d["saque"]
		if n.vel.length() > n.vel_max * float(s["vel_max"]):
			UiStyle.notice(self, at, "Reduza para saquear", UiStyle.GOLD)
		else:
			_t(at - Vector2(0, 16), "Saqueando", 17, UiStyle.GOLD)
			_barra(Rect2(at.x - 90, at.y, 180, 10), n.saque_t / float(s["seg"]), UiStyle.GOLD)

func _ajuda(v: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, v), Color(0, 0, 0, 0.45))
	var r := Rect2(v.x / 2 - 330, v.y / 2 - 334, 660, 668)
	UiStyle.board(self, r)
	UiStyle.big(self, Vector2(v.x / 2, r.position.y + 42), "Comandos" if jogo.online else "Pausa", 38)
	var y := r.position.y + 92
	for l: Array in [["W S", "acelerar e frear"], ["A D", "virar"], ["Q E", "subir e descer"], ["Espaço", "segure e solte quando o anel ficar verde"], ["Mouse", "clique num navio para mirar nele, segure e solte"], ["Tab", "trocar de alvo (ou roda do mouse)"], ["1 2", "habilidades do navio"], ["3", "especial: enche dando e levando tiros"], ["R", "kit de reparo"], ["G F", "trocar a peça ou ficar com a sua"], ["I", "segure para ver as peças e os números do navio"], ["Z X C", "gastar sucata em canhões, motor e casco"], ["Setas", "olhar em volta (ou botão direito do mouse)"], ["M", "segure para ver o mapa"], ["N", "ligar e desligar o som"], ["F11", "tela cheia"]]:
		_t(Vector2(v.x / 2 - 170, y), l[0], 20, UiStyle.GOLD, 1)
		_t(Vector2(v.x / 2 - 150, y), l[1], 20, UiStyle.PALE, -1)
		y += 31
	_t(Vector2(v.x / 2, r.end.y - 34), (SfTexto.t("Esc continua, a partida não para. M %s.") % (SfTexto.t("encerra para todos") if jogo.rede.dono else SfTexto.t("volta à sala"))) if jogo.online else "Esc continua. Enter recomeça. M volta ao menu.", 20, UiStyle.CREAM)

func _fim(p: SfPartida, v: Vector2) -> void:
	var eu: SfNavio = jogo.eu
	var g: Dictionary = jogo.ganho
	var ganhou: bool = p.fim and p.equipe_vencedora == eu.equipe
	draw_rect(Rect2(Vector2.ZERO, v), Color(0.03, 0.02, 0.05, 0.55))
	var r := Rect2(v.x / 2 - 430, v.y / 2 - 260, 860, 520)
	UiStyle.board(self, r)
	UiStyle.big(self, Vector2(v.x / 2, r.position.y + 62), "O céu é seu!" if ganhou else SfTexto.t("%dº lugar") % eu.lugar_final, 54, UiStyle.GOLD if ganhou else UiStyle.CREAM)
	var x := r.position.x + 44
	var y := r.position.y + 138
	_t(Vector2(x, y), "A partida", 20, UiStyle.SAIL, -1)
	for l: Array in [["Tempo no céu", _tempo(p.t)], [SfTexto.t("Navios afundados"), eu.abates], ["Dano causado", roundi(eu.dano_feito)], [SfTexto.t("Baús abertos"), eu.baus]]:
		y += 34
		_t(Vector2(x, y), l[0], 20, UiStyle.PALE, -1)
		_t(Vector2(x + 340, y), str(l[1]), 20, UiStyle.GOLD, 1)
	if not g.is_empty():
		x = v.x / 2 + 46
		y = r.position.y + 138
		_t(Vector2(x, y), "Experiência", 20, UiStyle.SAIL, -1)
		for l: Array in g["linhas"]:
			y += 34
			_t(Vector2(x, y), l[0], 20, UiStyle.PALE, -1)
			_t(Vector2(x + 340, y), "+%d" % l[1], 20, UiStyle.GOLD, 1)
		var nv: Dictionary = g["depois"]
		y = r.position.y + 366
		var subiu: bool = nv["nivel"] > g["antes"]["nivel"]
		UiStyle.big(self, Vector2(r.position.x + 44, y), SfTexto.t("%s, nível %d%s") % [nv["patente"], nv["nivel"], SfTexto.t(". Subiu de nível!") if subiu else ""], 22, VERDE if subiu else UiStyle.CREAM, -1, -1)
		_t(Vector2(r.end.x - 44, y), SfTexto.t("%d de %d") % [nv["tem"], nv["falta"]], 18, UiStyle.PALE, 1)
		_barra(Rect2(r.position.x + 44, y + 18, 772, 16), float(nv["tem"]) / nv["falta"], UiStyle.GOLD)
		var novos: Array = g["novos"]
		if not novos.is_empty():
			_t(Vector2(v.x / 2, y + 62), ". ".join(novos.slice(0, 3)) + ("" if novos.size() <= 3 else SfTexto.t(" e mais %d") % (novos.size() - 3)), 20, VERDE)
	_t(Vector2(v.x / 2, r.end.y - 40), "Enter volta à sala" if jogo.online else "Enter joga de novo. M volta ao menu.", 22, UiStyle.CREAM)
