extends Node3D
## Skyfall: escolha do navio, partida, câmera e teclado. A partida (SfPartida) anda a 30 passos por segundo e o
## desenho desliza entre os passos. Testes: --auto (bot joga por mim), --pular=seg, --foto=arq --em=seg, --classe=, --mapa=, --trio.

var p: SfPartida
var eu: SfNavio
var bots := {}
var vistas := {}
var feras: Array[SfVistaFera] = []
var mundo: SfMundo
var fx: SfFx
var hud: SfHud
var cam := Camera3D.new()
var classe := "galeao"
var mapa := "prototipo"
var trio := false
var auto := false
var estado := "menu"          ## menu, jogo, fim
var visto: SfNavio            ## quem a câmera acompanha (depois de cair, quem me derrubou)
var _ordem := SfComando.new()
var _olhar := Vector2.ZERO    ## giro livre da câmera (setas ou botão direito)
var _tras := Vector3.LEFT
var _treme := 0.0
var _args := {}
var _relogio := 0.0
var _fov := 62.0
var _fim_t := -1.0
var guia: SfGuia                 ## só na primeira partida
var som: SfSom
var _vento_cam: GPUParticles3D      ## riscos de ar que passam pela câmera: dão a velocidade
var _giro_cam := 0.0
var _aquece := 0
var ganho := {}                  ## o que a partida rendeu, para a tela de fim
var pausado := false
var vitrine: SfVitrine           ## cena do menu
var abertura: SfAbertura         ## enquanto existe, a partida não anda
var _quadros: Array[float] = []
var rede: SfRede
var online := false              ## partida com amigos
var esperando := false           ## carreguei; falta alguém
var trans: SfTransmissor         ## só quem hospeda
var rep: SfReplica               ## só o convidado
var _piloto: SfBot               ## testes: --auto joga pelo convidado

static var de_novo := {}      ## escolha guardada ao recarregar a cena

func _ready() -> void:
	Engine.physics_ticks_per_second = 30
	Engine.max_physics_steps_per_frame = PASSOS_POR_QUADRO
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		_args[q[0]] = q[1] if q.size() > 1 else "1"
	classe = _args.get("classe", de_novo.get("classe", classe))
	mapa = _args.get("mapa", de_novo.get("mapa", mapa))
	trio = _args.has("trio") or de_novo.get("trio", false)
	auto = _args.has("auto")
	rede = SfRede.pegar(self)
	rede.comecou.connect(_nova_partida)
	rede.largou.connect(_largou)
	rede.saiu.connect(_saiu)
	rede.caiu.connect(func(_m: String) -> void: reiniciar(false))
	if RenderingServer.get_current_rendering_method() == "forward_plus":      # o modo leve só tem o bilinear
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	get_viewport().scaling_3d_scale = 0.8
	CombatFx.quiet = false
	add_child(cam)
	cam.far = 6000.0
	cam.near = 0.3
	var camada := CanvasLayer.new()
	add_child(camada)
	hud = SfHud.new()
	hud.jogo = self
	camada.add_child(hud)
	if (auto and not _args.has("sala")) or _args.has("comecar") or de_novo.get("ja", false):
		de_novo["ja"] = false
		comecar()
	else:
		p = SfPartida.new(7, 1, "", "prototipo")      # paisagem atrás do menu
		mundo = SfMundo.new()
		add_child(mundo)
		mundo.montar(p)
		vitrine = SfVitrine.new()
		add_child(vitrine)
		vitrine.montar(self, float(_args.get("angulo", "3.9")))
		vitrine.mostrar(classe, false)
		if rede.estado == "sala":
			hud.tela = "sala"
		elif rede.erro != "":
			hud.tela = "amigos"
		if _args.has("sala") and rede.estado == "":      # testes: --sala=criar, --sala=CÓDIGO ou --sala=endereço
			if _args.has("mede"):
				var diz := [""]
				rede.mudou.connect(func() -> void:
					var s := "rede %s codigo=%s internet=%s fora=%d gente=%d %s%s" % [rede.estado, rede.codigo, rede.internet, rede._fora.size(), rede.gente.size(), rede.texto, rede.erro]
					if s != diz[0]:
						diz[0] = s
						print(s))
			if _args["sala"] == "criar":
				rede.criar(mapa, trio, classe, _args.get("senha", ""))
			elif _args["sala"] == "lista":      # testes: entra na sala da lista cujo dono se chama --de=NOME
				rede._lista_ate = INF
				rede.mudou.connect(func() -> void:
					for s: Dictionary in rede.lista():
						if rede.estado == "" and rede.erro == "" and s["nome"] == _args["de"]:
							print("rede na lista: ", s["nome"], " cadeado=", s["selo"] != "", " codigo=", s["codigo"], " ", s["n"], "/", s["max"])
							if not rede.entrar_sala(s, _args.get("senha", ""), classe):
								print("rede senha errada")
								rede.erro = "x")
			else:
				rede.entrar(_args["sala"], classe)

func _nova_partida() -> void:
	if _args.has("mede"):
		print("rede partida com ", rede.partida["gente"].map(func(g: Dictionary) -> String: return g["nome"]))
	if estado == "menu":
		comecar()
	else:
		reiniciar(true)

## Todos carregaram, ou quem hospeda encerrou a partida.
func _largou() -> void:
	if esperando:
		esperando = false
		if not auto:
			abertura = SfAbertura.new()
			add_child(abertura)
			abertura.montar(self)
	elif online and rede.estado == "sala" and estado == "jogo":
		estado = "fim"
		_registrar()

## Convidado que sai vira bot; quem joga nem percebe a troca, só o aviso.
func _saiu(lugar: int) -> void:
	if p == null or trans == null:
		return
	for i in p.navios.size():
		var n := p.navios[i]
		if n.dono == lugar and lugar > 0:
			n.dono = -1
			n.humano = false
			bots[n] = SfBot.new(p, n, 977 + i)
			if n.vivo:
				p.aviso.emit("%s saiu. Um bot assumiu o navio." % n.nome, null)

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	CombatFx.quanto = 1.0
	get_viewport().mesh_lod_threshold = _lod
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR

func comecar() -> void:
	if mundo:
		mundo.queue_free()
	if vitrine:
		vitrine.queue_free()
		vitrine = null
		cam.h_offset = 0.0
		cam.v_offset = 0.0
	estado = "jogo"
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var semente := int(_args.get("semente", str(randi() % 100000)))
	online = rede.estado == "partida"
	if online:
		var c: Dictionary = rede.partida
		semente = c["semente"]
		mapa = c["mapa"]
		trio = c["trio"]
		classe = c["gente"][c["eu"]]["classe"]
		esperando = true
	p = SfPartida.new(semente, int(SfDados.d["partida"]["esquadrao"]) if trio else 1, classe, mapa, rede.partida["gente"] if online else [])
	for n in p.navios:
		if n.humano and (not online or n.dono == rede.partida["eu"]):
			eu = n
	if eu == null:
		eu = p.navios[0]
	visto = eu
	if online and not rede.dono:
		rep = SfReplica.new(p, rede, eu)
		if auto:
			_piloto = SfBot.new(p, eu, semente)
	else:
		for i in p.navios.size():
			var n := p.navios[i]
			if (n != eu or auto) and (not online or n.dono <= 0):
				bots[n] = SfBot.new(p, n, semente * 31 + i)
		if online:
			trans = SfTransmissor.new(p, rede)
	var pular := float(_args.get("pular", "0"))
	while p.t < pular and eu.vivo and not p.fim:
		_passo(1.0 / 30.0)
	mundo = SfMundo.new()
	add_child(mundo)
	mundo.montar(p)
	if _args.has("eventos"):
		for s: Dictionary in p.get_signal_list():
			var nome: String = s["name"]
			if (s["args"] as Array).is_empty() or nome == "script_changed":
				continue
			p.connect(nome, _ev_ini.bind(nome).unbind((s["args"] as Array).size()))
	fx = SfFx.new()
	add_child(fx)
	for n in p.navios:
		var s := ShipState.new(0 if n.equipe == eu.equipe else 1, n.pos, n.rumo)
		s.set_hero(n.classe)
		var v := ShipView.new()
		add_child(v)
		v.is_local = n == eu
		v.setup(s)
		v._shadow.visible = false
		if n == eu:
			pintar(v)
		vistas[n] = v
	fx.montar(p, eu, vistas)
	fx.tremor.connect(func(f: float) -> void: _treme = maxf(_treme, f))
	for f in p.feras:
		var vf := SfVistaFera.new()
		add_child(vf)
		vf.montar(f)
		feras.append(vf)
	_tras = -eu.frente()
	som = SfSom.new()
	add_child(som)
	som.montar(self)
	p.habilidade.connect(func(n: SfNavio, id: String, _x: Dictionary) -> void:
		if n == eu and id == "perfeito":
			hud._perf_t = 0.8)
	fx.acertei.connect(func() -> void: hud.acertei())
	p.atirou.connect(func(b: Dictionary) -> void:      # coice: o casco joga para o lado contrário
		if vistas.has(b["de"]):
			var v: ShipView = vistas[b["de"]]
			v.set_meta("coice", clampf(float(v.get_meta("coice", 0.0)) + signf((b["vel"] as Vector3).dot(b["de"].direita())) * 0.34 * float(b["tam"]), -1.6, 1.6)))
	p.afundou.connect(func(n: SfNavio, por: SfNavio) -> void:
		if (por == eu or n == eu) and not online:      # o tempo pesa um instante no golpe final
			_treme = maxf(_treme, 0.8)
			Engine.time_scale = 0.3
			get_tree().create_timer(0.55, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0))
	if _args.has("veloz"):      # testes
		Engine.physics_ticks_per_second = 30 * int(_args["veloz"])
		Engine.max_physics_steps_per_frame = 8
	_fazer_vento()
	hud.ligar()
	if not online and _args.has("abertura") or not (online or auto or _args.has("pular") or _args.has("perto") or _args.has("foto")):
		abertura = SfAbertura.new()
		add_child(abertura)
		abertura.montar(self)
	if not auto and not SfPerfil.dados()["guia"] or _args.has("guia"):
		guia = SfGuia.new()
	p.afundou.connect(func(n: SfNavio, por: SfNavio) -> void:
		if n == visto:
			var amigo: SfNavio = null
			for m in p.navios:
				if m.vivo and m.equipe == eu.equipe:
					amigo = m
			get_tree().create_timer(3.6).timeout.connect(func() -> void:
				if _escolhi_ver:
					return
				visto = amigo if amigo else (por if por and por.vivo else visto))
		if n.equipe == eu.equipe and not p.navios.any(func(m: SfNavio) -> bool: return m.vivo and m.equipe == eu.equipe):
			if not online:      # com amigos, fica assistindo
				_fim_t = 4.0)
	p.acabou.connect(func(_e: int) -> void: _fim_t = 3.0)

## Pintura escolhida pelo jogador no próprio navio; os outros seguem com a cor do lado.
func pintar(v: ShipView) -> void:
	var id: String = _args.get("pintura", SfPerfil.pintura())
	if id == "turquesa" or not SfPerfil.pinturas().has(id):
		return
	var f: Dictionary = SfPerfil.pinturas()[id]
	var cor := Color(f["cor"][0], f["cor"][1], f["cor"][2])
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var m := mi.get_active_material(si)
			if m is ShaderMaterial:
				if m.get_shader_parameter("target_hue") != null:
					m.set_shader_parameter("target_hue", float(f["matiz"]))
				if m.get_shader_parameter("emblem") != null:
					m.set_shader_parameter("emblem", cor)
			if m and m.resource_name in ["time", "tecido_time", "telha_time"]:      # material dividido com os aliados: copia antes de mudar
				m = m.duplicate()
				if m is ShaderMaterial:
					m.set_shader_parameter("base", cor)
				else:
					(m as StandardMaterial3D).albedo_color = cor
					(m as StandardMaterial3D).emission = cor
				mi.set_surface_override_material(si, m)

func _registrar() -> void:
	if ganho.is_empty() and (not auto or _args.has("registrar")):
		var es := {}
		for n in p.navios:
			es[n.equipe] = true
		ganho = SfPerfil.registrar(eu, p.fim and p.equipe_vencedora == eu.equipe, es.size())

func _fechar_abertura() -> void:
	abertura.queue_free()
	abertura = null
	mundo._forca = 0.12
	_ordem = SfComando.new()
	for n in p.navios:
		_copiar(n)
		(vistas[n] as ShipView).state.prev_position = n.pos
	som.tocar("trombeta", -5.0)
	hud.aviso("Zarpar!", UiStyle.GOLD, 2.0)

var _passo_ms := 0.0
var _passo_pior := 0.0
var _ev := {}
func _ev_ini(nome: String) -> void:
	_ev[nome] = _ev.get(nome, 0) + 1
func _passo(dt: float) -> void:
	var ini := Time.get_ticks_usec()
	var o: Array = []
	if rep:
		if _piloto and rep.comecou and eu.vivo:
			_ordem = _piloto.ordem(dt)
		rep.passo(_ordem, dt)
		return
	for n in p.navios:
		if bots.has(n):
			o.append((bots[n] as SfBot).ordem(dt))
		else:
			o.append(trans.ordem(n.dono) if n.dono > 0 else _ordem)
	if _args.has("eventos"):      # --eventos: diz o que aconteceu em cada passo demorado
		_ev.clear()
		var i0 := Time.get_ticks_usec()
		p.passo(o, dt)
		var ms := (Time.get_ticks_usec() - i0) / 1000.0
		if ms > 14.0 and _relogio > 1.0:
			print("evento %.1f s: bots %.0f, regras %.0f ms %s" % [_relogio, (i0 - ini) / 1000.0, ms, _ev])
	else:
		p.passo(o, dt)
	if trans:
		trans.enviar()
	_passo_pior = maxf(_passo_pior, (Time.get_ticks_usec() - ini) / 1000.0 if _relogio > 3.0 else 0.0)
	_vg["fis"] += (Time.get_ticks_usec() - ini) / 1000.0
	_vg["fis_n"] += 1
	_passo_ms = lerpf(_passo_ms, (Time.get_ticks_usec() - ini) / 1000.0, 0.1)

## Quadro atrasado não pode pedir uma montanha de passos de uma vez: isso atrasava o seguinte, e um engasgo virava queda longa.
const PASSOS_POR_QUADRO := 2
func _physics_process(dt: float) -> void:
	if estado != "jogo" and not (online and estado == "fim") or pausado and not online:
		return
	if abertura or esperando:
		for n in p.navios:
			_copiar(n)
			var s: ShipState = (vistas[n] as ShipView).state
			s.position = n.pos
			s.prev_position = n.pos
		return
	if _args.has("veloz"):
		dt = 1.0 / 30.0
	if not auto:
		_ler_teclado()
	var tp := SfTempo.ini()
	_passo(dt)
	SfTempo.fim("regras", tp)
	if guia:
		guia.passo(p, eu, dt)
	_ordem = SfComando.new()
	for n in p.navios:
		_copiar(n)
	if _args.has("mede"):
		_medir_rede()

## --mede: a cada 10 s de partida, o que este computador acha que está acontecendo. tools/skyfall/rede.sh compara todos.
var _medida := 10
var _corr: Array[float] = []
var _usos := {}
func _medir_rede() -> void:
	if not has_meta("conta"):
		set_meta("conta", true)
		p.habilidade.connect(func(_n: SfNavio, id: String, _x: Dictionary) -> void: _usos[id] = _usos.get(id, 0) + 1)
	if rep and rep.correcao > 0.0:
		_corr.append(rep.correcao)
		rep.correcao = 0.0
	if p.t >= _medida or p.fim and _medida < 99999:
		print("mede %s vivos=%s baus=%d fase=%d abates=%s sucata=%s%s" % ["fim" if p.fim else str(_medida), p.navios.filter(func(n: SfNavio) -> bool: return n.vivo).map(func(n: SfNavio) -> int: return n.id), p.baus.size(), p.fase, p.navios.map(func(n: SfNavio) -> int: return n.abates), p.navios.map(func(n: SfNavio) -> int: return n.sucata), " vencedor=%d" % p.equipe_vencedora if p.fim else ""], " usos=", ["rajada", "escudo_frota", "escudo_estouro", "dragao_fogo", "correntes", "arpeu", "rouba_almas", "alma_fim"].map(func(k: String) -> int: return _usos.get(k, 0)))
		if rep and not _corr.is_empty():
			_corr.sort()
			print("rede t=%d ping=%d folga=%.1f correcao mediana %.2f m, pior 5%% %.2f, pior %.2f; dano meu %d" % [_medida, rede.ping(), rep._folga, _corr[_corr.size() / 2], _corr[int(_corr.size() * 0.95)], _corr[-1], roundi(eu.dano_feito)])
			_corr.clear()
		_medida = 99999 if p.fim else _medida + 10
		if p.fim or p.t > float(_args["mede"]):
			get_tree().create_timer(2.0, true, false, true).timeout.connect(get_tree().quit)

func _k(t: Key) -> bool:
	return Input.is_physical_key_pressed(t)

func _ler_teclado() -> void:
	if pausado or not eu.vivo:
		_ordem = SfComando.new()
		return
	# teclas de toque único chegam por _unhandled_input e ficam em _ordem até o próximo passo
	_ordem.frente = float(_k(KEY_W)) - float(_k(KEY_S))
	_ordem.giro = float(_k(KEY_D)) - float(_k(KEY_A))
	_ordem.subir = float(_k(KEY_Q)) - float(_k(KEY_E))
	_ordem.fogo = _k(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_escolher_alvo()

## Inimigos visíveis na tela, do mais perto do ponto dado ao mais longe.
func _na_mira(em: Vector2, longe: float = INF) -> Array:
	var o := []
	var tela := get_viewport().get_visible_rect().grow(-10.0)
	for a: Variant in p._todos_l:
		if not p.alvo_valido(eu, a) or cam.is_position_behind(a.pos):
			continue
		var s := cam.unproject_position(a.pos + Vector3(0, 3, 0))
		if not tela.has_point(s) or s.distance_to(em) > longe:
			continue
		var tapado := false
		for k in range(1, 8):      # atrás de uma ilha não conta
			if p.rocha_em(cam.position.lerp(a.pos, k / 8.0)):
				tapado = true
				break
		if not tapado:
			o.append([a, s.distance_to(em) + (150.0 if a is SfFera else 0.0) + eu.pos.distance_to(a.pos) * 0.8])
	o.sort_custom(func(x: Array, y: Array) -> bool: return x[1] < y[1])
	return o.map(func(x: Array) -> Variant: return x[0])

var _escolhido: Variant = null
var _sumido := 0.0       ## segundos com o alvo fora da tela
var _olha_t := 0.0
var _travado := false      ## o jogador escolheu: o jogo não troca por conta própria

## Próximo alvo. Havendo outro que o tiro alcança, gira só entre esses; senão, entre todos. Os da tela da esquerda para
## a direita, depois os de fora dela. Os distantes também se escolhem com clique.
func _trocar(passo_: int) -> void:
	var l := _na_mira(Vector2.ZERO)
	l.sort_custom(func(a: Variant, b: Variant) -> bool: return cam.unproject_position(a.pos).x < cam.unproject_position(b.pos).x)
	for a: Variant in p._alvos(eu):
		if not a in l:
			l.append(a)
	var perto := l.filter(func(a: Variant) -> bool: return p.alcanca(eu, a, "bordo"))
	if perto.size() > 1 or (perto.size() == 1 and perto[0] != _escolhido):
		l = perto
	if l.is_empty():
		return
	var i := l.find(_escolhido)
	_escolhido = l[posmod(i + passo_, l.size())] if i >= 0 else l[0]
	_travado = true
	_sumido = 0.0
	som.tocar("acerto", -16.0, 1.5)

func _escolher_alvo() -> void:
	var dt := 1.0 / Engine.physics_ticks_per_second
	var meio := get_viewport().get_visible_rect().size * Vector2(0.5, 0.45)
	if _ordem.trocar_alvo:
		_ordem.trocar_alvo = false
		_trocar(1)
	if _escolhido != null and not p.alvo_valido(eu, _escolhido, 1.1):
		_escolhido = null
	_olha_t -= dt
	if _olha_t <= 0.0:      # cinco vezes por segundo basta
		_olha_t = 0.2
		var l := _na_mira(meio)
		_sumido = 0.0 if _escolhido in l else _sumido + 0.2
		# só escolhe sozinho se o jogador não escolheu ninguém
		if not l.is_empty() and (_escolhido == null or (not _travado and _sumido > 0.6 and eu.carga <= 0.0)):
			_escolhido = l[0]
			_travado = false
			_sumido = 0.0
	_ordem.alvo = _escolhido

## Depois de cair, assistindo: passa para outro navio, amigos primeiro.
var _escolhi_ver := false
func _assistir() -> void:
	var l := p.navios.filter(func(n: SfNavio) -> bool: return n.vivo)
	l.sort_custom(func(a: SfNavio, b: SfNavio) -> bool: return a.dono > b.dono if a.dono != b.dono else a.id < b.id)
	if not l.is_empty():
		visto = l[(l.find(visto) + 1) % l.size()]
		_escolhi_ver = true

## Volta à sala. Quem hospeda só pode com os amigos já fora da briga, ou pela pausa.
func _para_sala(certeza: bool) -> void:
	if rede.dono and not certeza and not p.fim and p.navios.any(func(n: SfNavio) -> bool: return n.vivo and n.dono > 0):
		hud.aviso("Seus amigos ainda estão no céu. Esc e depois M encerram para todos.", UiStyle.GOLD, 4.0)
		return
	if not eu.vivo or p.fim:
		_registrar()
	rede.voltar_sala()
	de_novo = {"classe": classe, "mapa": mapa, "trio": trio, "ja": false}
	get_tree().reload_current_scene()

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F11:
		get_window().mode = Window.MODE_WINDOWED if get_window().mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	if estado == "menu":
		if ev is InputEventKey and ev.pressed:
			hud.tecla_menu(ev)
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			hud.clique(ev.position)
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and estado == "jogo" and not abertura:
		var l := _na_mira(ev.position, 260.0)      # clicar perto de um navio mira nele
		if not l.is_empty():
			_escolhido = l[0]
			_travado = true
			_sumido = 0.0
	if ev is InputEventMouseButton and ev.pressed and estado == "jogo" and not abertura and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_trocar(1 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
	if ev is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_olhar += Vector2(-ev.relative.x, ev.relative.y) * 0.005
	if not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	var k: Key = ev.physical_keycode
	if esperando:
		if k == KEY_ESCAPE:
			rede.fechar()
			reiniciar(false)
		return
	if abertura:
		if not online and k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			_fechar_abertura()
		return
	if k == KEY_ESCAPE:
		pausado = not pausado
		return
	if online:
		if k in [KEY_ENTER, KEY_KP_ENTER] and (estado == "fim" or not eu.vivo):
			_para_sala(false)
			return
		if k == KEY_M and pausado:
			_para_sala(true)
			return
		if k == KEY_TAB and not eu.vivo:
			_assistir()
			return
	elif (estado == "fim" or pausado) and k in [KEY_ENTER, KEY_KP_ENTER]:
		reiniciar(true)
	elif (estado == "fim" or pausado) and k == KEY_M:
		reiniciar(false)
	match k:
		KEY_TAB: _ordem.trocar_alvo = true
		KEY_1: _ordem.h1 = true
		KEY_2: _ordem.h2 = true
		KEY_3: _ordem.h3 = true
		KEY_R: _ordem.kit = true
		KEY_G: _ordem.pegar = true
		KEY_F: _ordem.recusar = true
		KEY_H:
			if guia:
				guia = null
				SfPerfil.mudar("guia", true)
		KEY_N: SfSom.mudar(not SfSom.mudo)
		KEY_Z: _ordem.melhorar = "arma"
		KEY_X: _ordem.melhorar = "motor"
		KEY_C: _ordem.melhorar = "casco"

func reiniciar(ja: bool) -> void:
	if eu and not eu.vivo:      # caiu e saiu antes de o esquadrão terminar: a partida conta
		_registrar()
	de_novo = {"classe": classe, "mapa": mapa, "trio": trio, "ja": ja}
	get_tree().reload_current_scene()

## Passa o estado do Skyfall para o boneco que o ShipView sabe desenhar.
func _copiar(n: SfNavio) -> void:
	var s: ShipState = (vistas[n] as ShipView).state
	s.prev_position = n.ant
	s.position = n.pos
	s.prev_heading = n.rumo_ant
	s.heading = n.rumo
	s.speed = clampf(n.andar / n.vel_max, -1.0, 1.4) * s.base_speed
	s.turn_rate_now = n.giro / n.giro_max * s.turn_rate
	s.hull_max = n.casco_max
	s.hull = n.casco
	s.alive = n.vivo
	s.shield_timer = n.escudo_t if n.escudo > 0.0 else 0.0
	s.guard_timer = n.guarda_t
	s.invisible_timer = n.oculto_t
	s.torn_timer = n.lento_t

## Resolução do 3D acompanha a folga da placa de vídeo (0,8 / 0,7 / 0,6). O HUD não muda.
var _gpu_ms := 11.0
var _escala_t := 3.0
var _espera := 8.0
var _desde_troca := 0.0
var _subiu := false
var _linha := []
func _adaptar(dt: float) -> void:
	if _args.has("fixo"):
		return
	var vp := get_viewport()
	_gpu_ms = lerpf(_gpu_ms, minf(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()), 40.0), 1.0 - exp(-2.5 * dt))
	CombatFx.quanto = move_toward(CombatFx.quanto, clampf(remap(_gpu_ms, 10.0, 18.0, 1.0, 0.45), 0.45, 1.0), dt * 1.5)      # a fumaça afina primeiro
	_escala_t -= dt
	_desde_troca += dt
	if _escala_t > 0.0:
		return
	var nova := vp.scaling_3d_scale
	if _gpu_ms > 13.0:
		# vai direto ao tamanho que cabe: cada troca recria as texturas da tela e custa um tranco
		nova = clampf(floorf(nova * sqrt(12.0 / _gpu_ms) * 10.0 + 0.3) * 0.1, 0.5, nova - 0.1) if nova > 0.55 else nova
		if _subiu:      # a última subida não coube: demora mais para tentar outra vez
			_espera = minf(_espera * 2.0, 60.0)
			_subiu = false
	elif _gpu_ms < 10.0 and nova < 0.75 and _desde_troca > _espera:
		nova += 0.1
	if absf(nova - vp.scaling_3d_scale) > 0.01:
		if _args.has("vigia"):
			print("vigia escala %.2f -> %.2f aos %.1f s" % [vp.scaling_3d_scale, nova, _relogio])
		_subiu = nova > vp.scaling_3d_scale
		vp.scaling_3d_scale = nova
		var aperto := nova < 0.65      # resolução já baixa: menos triângulos ao longe e sombra só por perto
		vp.mesh_lod_threshold = 4.0 if aperto else _lod
		WorldBuilder.sun.directional_shadow_max_distance = 120.0 if aperto else 240.0
		_escala_t = 2.0      # desce logo, a briga não espera; sobe com calma
		_desde_troca = 0.0

## --vigia=segundos: em cada quadro acima de 24 ms diz quem gastou; a cada 10 s, a memória.
var _vg := {"t": 0.0, "proc": 0.0, "fis": 0.0, "fis_n": 0, "pipe": 0, "nos": 0, "q": [], "pas": 0.0}
func _vigia(dt: float) -> void:
	var vr := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vr, true)
	var pipe := 0
	for k in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		pipe += RenderingServer.get_rendering_info(k)
	var nos := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_vg["q"].append(dt)
	if _args.has("alterna") and _relogio > float(_args.get("desde", "20.6")):      # --alterna=1: esconde uma parte por vez, 0,8 s cada, na mesma briga
		var casos := ["tudo", "part. efeitos", "part. navios", "vento", "efeitos", "hud", "navios", "ilhas", "tempestade", "sombra", "som"]
		var fatia := fmod(_relogio, 0.8)
		var caso: String = casos[int(_relogio / 0.8) % casos.size()]
		if fatia > 0.25:
			(_vg.get_or_add("casos", {}) as Dictionary).get_or_add(caso, []).append([dt * 1000.0, (_vg["pre"] - _vg["ini"]) / 1000.0, (_vg["pos"] - _vg["pre"]) / 1000.0, (Time.get_ticks_usec() - _vg["pos"]) / 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(vr), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		fx.visible = caso != "efeitos"
		for g in fx.get_children():
			if g is Fagulhas:
				g.visible = caso != "part. efeitos"
		hud.visible = caso != "hud"
		WorldBuilder.sun.shadow_enabled = caso != "sombra"
		for vv: Node3D in vistas.values():
			vv.visible = caso != "navios"
			if fatia < 0.1:
				for g: Node3D in vv.find_children("*", "CPUParticles3D", true, false):
					g.visible = caso != "part. navios"
		for n in mundo.get_children():
			if n is GPUParticles3D and n != mundo._chuva:
				n.visible = caso != "vento"
			elif n.get_child_count() > 6:
				n.visible = caso != "ilhas"
		mundo._muro.visible = caso != "tempestade"
		AudioServer.set_bus_mute(0, caso == "som")
	if dt > 0.024 and _relogio > 2.0:
		print("vigia %5.1f s: %3.0f ms | meu quadro %4.1f | regras %4.1f em %d | envio %4.1f + %4.1f | video %4.1f | compilou %d | nos %+d" % [_relogio, dt * 1000.0, _vg["proc"], _vg["fis"], _vg["fis_n"], RenderingServer.viewport_get_measured_render_time_cpu(vr), RenderingServer.get_frame_setup_time_cpu(), RenderingServer.viewport_get_measured_render_time_gpu(vr), pipe - _vg["pipe"], nos - _vg["nos"]])
	_vg["pipe"] = pipe
	_vg["nos"] = nos
	_vg["fis"] = 0.0
	_vg["fis_n"] = 0
	for m: float in [10.0, 20.0, 24.0, 38.0]:      # marcas para contar ciclos de CPU por fora
		if _relogio >= m and not _vg.has("m%.0f" % m):
			_vg["m%.0f" % m] = true
			print("marca %.0f %.3f %d" % [m, Time.get_unix_time_from_system(), Engine.get_process_frames()])
	_vg["t"] -= dt
	if _vg["t"] <= 0.0:
		_vg["t"] = 10.0
		var q: Array = _vg["q"]
		q.sort()
		var m := func(k: int) -> float: return Performance.get_monitor(k) / 1048576.0
		print("vigia memoria %3.0f s: estatica %4.0f MB, video %4.0f (texturas %4.0f, malhas %4.0f) | objetos %d nos %d soltos %d recursos %d | quadro %.0f ms, 1%% pior %.0f" % [_relogio, m.call(Performance.MEMORY_STATIC), m.call(Performance.RENDER_VIDEO_MEM_USED), m.call(Performance.RENDER_TEXTURE_MEM_USED), m.call(Performance.RENDER_BUFFER_MEM_USED), Performance.get_monitor(Performance.OBJECT_COUNT), nos, Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), q[q.size() / 2] * 1000.0, q[int(q.size() * 0.99)] * 1000.0])
		_vg["q"] = []
	if _args.has("vezes") and _relogio > 9.0:      # --vezes=N: recomeça a partida N vezes, para ver se a memória volta
		var ja: int = Engine.get_meta("vezes", 0)
		print("vigia volta %d: estatica %.0f MB, video %.0f, objetos %d, nos %d, recursos %d" % [ja, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.OBJECT_COUNT), nos, Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)])
		Engine.set_meta("vezes", ja + 1)
		if ja + 1 >= int(_args["vezes"]):
			get_tree().quit()
		else:
			reiniciar.call_deferred(true)
			_args.erase("vigia")
		return
	if _relogio > float(_args["vigia"]):
		for k: String in _vg.get("casos", {}):
			var aa: Array = _vg["casos"][k]
			var s := "alterna sem %-14s %4d quadros" % [k, aa.size()] if k != "tudo" else "alterna TUDO LIGADO        %4d quadros" % aa.size()
			for c in 6:
				var v := aa.map(func(x: Array) -> float: return x[c])
				v.sort()
				s += " | %s %.1f" % [["quadro", "scripts", "desenho", "resto", "video", "chamadas"][c], v[v.size() / 2]]
			print(s)
		get_tree().quit()

func _process(dt: float) -> void:
	if not _args.has("vigia"):
		_quadro(dt)
		return
	if not _vg.has("pre"):
		_vg["pre"] = 0
		_vg["pos"] = 0
		RenderingServer.frame_pre_draw.connect(func() -> void: _vg["pre"] = Time.get_ticks_usec())
		RenderingServer.frame_post_draw.connect(func() -> void: _vg["pos"] = Time.get_ticks_usec())
	_vigia(dt)
	var i0 := Time.get_ticks_usec()
	_vg["ini"] = i0
	_quadro(dt)
	_vg["proc"] = (Time.get_ticks_usec() - i0) / 1000.0

func _quadro(dt: float) -> void:
	_relogio += dt
	if _args.has("inicia") and rede.dono and rede.estado == "sala" and rede.gente.size() >= int(_args["inicia"]):      # testes: começa com N pessoas
		_args.erase("inicia")
		rede.comecar()
	if estado == "jogo" and not _args.has("custo") and SfTempo.modo not in ["antes"] and _args.get("rodizio", "") in ["", "ajuste"]:
		_adaptar(minf(dt, 0.1))
	if estado == "menu":
		vitrine.passo(minf(dt, 0.05), cam, 0.36 if hud.tela == "" else 0.0)
	else:
		if abertura and abertura.passo(minf(dt, 0.05)):
			_fechar_abertura()
		for n: SfNavio in vistas:
			var v: ShipView = vistas[n]
			# longe: atualiza em quadros alternados, sem partículas nem luzes; muito longe: nem desenha
			var q := cam.position.distance_to(n.pos)
			var perto := q < 280.0 or n == visto
			if v.get_meta("perto", true) != perto:
				v.set_meta("perto", perto)
				for f: Node3D in v.find_children("*", "CPUParticles3D", true, false) + v.find_children("*", "Light3D", true, false):
					f.visible = perto
			if (q > (1000.0 if abertura == null else 2600.0) or abertura and abertura.escondido(n)) and n != visto:
				v.visible = false
				continue
			var acum: float = v.get_meta("acum", 0.0) + dt
			v.set_meta("acum", acum)
			if not perto and (Engine.get_process_frames() + n.id) % 2 == 0:
				continue
			v.set_meta("acum", 0.0)
			var ts := SfTempo.ini()
			if SfTempo.modo != "sem navios sync":
				v.sync(acum)
			_atitude(v, n, acum)
			SfTempo.fim("navios", ts)
			if abertura and n.equipe == eu.equipe:
				abertura.posar(v)
		for f in feras:
			f.desenhar(dt)
		if _args.has("perto"):      # --perto=modelo: começa a partida ao lado de um baú da ilha
			for i in p.ilhas:
				if i.get("modelo", "") == _args["perto"]:
					var c: Vector3 = i["pos"]
					var b0: Vector3 = i["baus"][1]
					eu.pos = Vector3(lerpf(c.x, b0.x, 1.9), c.y + 14.0, lerpf(c.z, b0.z, 1.9))
					eu.ant = eu.pos
					eu.rumo = atan2(eu.pos.z - c.z, c.x - eu.pos.x)
					eu.rumo_ant = eu.rumo
			_args.erase("perto")
		if abertura:
			abertura.camera(cam, dt)
		else:
			var tc := SfTempo.ini()
			_camera(dt)
			SfTempo.fim("camera", tc)
		if _args.has("cerco") and not has_meta("cerco"):      # testes: --cerco=RAIO começa a fechar já, com o círculo neste tamanho; --quadros=a,b,c fotografa
			set_meta("cerco", true)
			p.olho_raio = float(_args["cerco"])
			p.fase_t = 0.0
			for m: String in (_args.get("quadros", "") as String).split(",", false):
				get_tree().create_timer(float(m)).timeout.connect(func() -> void: get_viewport().get_texture().get_image().save_png((_args["foto"] as String).replace(".png", "_%s.png" % m)))
		if _args.has("muro"):      # --muro=distância,altura: foto da tempestade de dentro do abrigo, sem HUD
			var z: PackedStringArray = _args["muro"].split(",")
			var fora := Vector2.from_angle(2.2)
			var em := p.olho + fora * (p.olho_raio - float(z[0]))
			cam.position = Vector3(em.x, float(z[1]), em.y)
			cam.look_at(cam.position + Vector3(fora.x, -0.05, fora.y).rotated(Vector3.UP, 0.5))
			hud.visible = false
		if _args.has("vitrine"):      # --vitrine=modelo,distancia,altura,angulo,altura_do_foco: foto da ilha, sem HUD
			var z: PackedStringArray = _args["vitrine"].split(",")
			for i in p.ilhas:
				if i.get("modelo", "") == z[0]:
					var c: Vector3 = i["pos"]
					var an: float = float(z[3]) - (i["base"] as Basis).get_euler().y
					cam.position = c + Vector3(cos(an) * float(z[1]), float(z[2]), sin(an) * float(z[1]))
					cam.look_at(c + Vector3(0, float(z[4]), 0))
					hud.visible = false
		if estado == "fim":
			_fim_t -= dt
		elif _fim_t > 0.0 and not esperando:
			_fim_t -= dt
			if _fim_t <= 0.0:
				if p.fim or not eu.vivo:
					estado = "fim"
					_registrar()
	if estado == "jogo" and _aquece < SfFx.ETAPAS:
		fx.aquecer(_aquece, cam.position - cam.global_basis.z * 45.0)
		_aquece += 1
		if _aquece == SfFx.ETAPAS and online:
			rede.pronto(PackedVector3Array(p.ilhas.map(func(i: Dictionary) -> Vector3: return i["pos"])))
	var tm := SfTempo.ini()
	mundo.desenhar(dt)
	SfTempo.fim("mundo", tm)
	SfTempo.ligado = _args.has("tempos") and _relogio > 3.0
	if _args.has("sem"):      # --sem=no1,no2: esconde partes do cenário, para achar a origem de um defeito
		for nome: String in (_args["sem"] as String).split(","):
			var alvo := mundo.get_node_or_null(NodePath(nome))
			if alvo:
				alvo.visible = false
	if estado == "menu":
		hud.queue_redraw()
	if _args.has("custo"):
		_perfil(dt)
	if _args.has("linha") and _relogio > 2.0:      # --linha=segundos: quadro, vídeo e resolução a cada segundo
		var vr := get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(vr, true)
		_quadros.append(dt)
		_linha.append(RenderingServer.viewport_get_measured_render_time_gpu(vr))
		if _quadros.reduce(func(s: float, q: float) -> float: return s + q, 0.0) >= 1.0:
			_quadros.sort()
			_linha.sort()
			print("foto linha %4.0f s | quadro %3.0f ms, pior %3.0f | video %4.1f | escala %.1f | fumaca %.2f | particulas %d" % [_relogio, _quadros[_quadros.size() / 2] * 1000.0, _quadros[-1] * 1000.0, _linha[_linha.size() / 2], get_viewport().scaling_3d_scale, CombatFx.quanto, fx.find_children("*", "GPUParticles3D", true, false).size()])
			_quadros.clear()
			_linha.clear()
		if _relogio > float(_args["linha"]):
			get_tree().quit()
	if _args.has("rodizio") and _relogio > 3.0:
		_rodizio(dt)
	if _args.has("foto") and (_relogio > 3.0 or _quadros.is_empty()):
		_quadros.append(dt)
	var quando: String = _args.get("quando", "")      # espera a cena pedida acontecer com o navio da câmera
	var pronto: bool = quando == "" or _relogio > 50.0 or (quando == "briga" and visto.alvo is SfNavio and visto.pos.distance_to(visto.alvo.pos) < 75.0 and visto.fora_combate < 0.4) or (quando == "fora" and p.fora(visto.pos)) or (quando == "fim" and estado == "fim" and _fim_t < -1.0)
	if _args.has("olha"):      # testes: câmera girada, em radianos
		_olhar = Vector2(float(_args["olha"]), 0.15)
	if _args.has("especial") and estado == "jogo" and _relogio > 3.0 and not has_meta("usou"):      # --especial=h3 --foto=x.png --momentos=0.4,1,2: três inimigos ao lado, em céu aberto
		set_meta("usou", true)
		eu.pos = Vector3(p.raio_mapa * 0.45, p.alt_max * 0.8, p.raio_mapa * 0.2)
		eu.ant = eu.pos
		var k := 0
		for n in p.navios:
			if n.equipe != eu.equipe and k < 3:
				n.pos = eu.pos + eu.direita() * (k * 34.0 - 26.0) + eu.frente() * (52.0 + k * 9.0)
				n.ant = n.pos
				eu.alvo = n if k == 0 else eu.alvo
				k += 1
		for m: String in (_args["momentos"] as String).split(","):
			get_tree().create_timer(0.6 + float(m)).timeout.connect(func() -> void: get_viewport().get_texture().get_image().save_png((_args["foto"] as String).replace(".png", "_%s.png" % m)))
		get_tree().create_timer(0.6).timeout.connect(func() -> void: p._habilidade(eu, _args["especial"]))
	if _args.has("foto") and _relogio >= float(_args.get("em", "4")) and pronto:
		get_viewport().get_texture().get_image().save_png(_args["foto"])
		if _args.has("falta"):      # testes: textos que apareceram sem tradução
			print("falta: ", SfTexto.faltam.keys().filter(func(x: String) -> bool: return RegEx.create_from_string("[0-9]").search(x) == null))
		_quadros.sort()
		SfTempo.relata(_quadros.size())
		print("foto nos na arvore %d" % get_tree().get_node_count())
		print("regras %.1f ms por passo, pior %.0f | processo %.1f ms | video %.1f ms" % [_passo_ms, _passo_pior, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())])
		print("regras: escala 3d %.1f, video medio %.1f ms" % [get_viewport().scaling_3d_scale, _gpu_ms])
		print("foto t=%.1f vivos=%d | quadro mediano %.0f ms, pior 5%% %.0f ms | desenho %d chamadas, %dk triangulos" % [p.t, p.vivos(), _quadros[_quadros.size() / 2] * 1000.0, _quadros[int(_quadros.size() * 0.95)] * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
		get_tree().quit()

## Peso do casco: aderna na curva, empina na subida, joga com o coice dos canhões e balança com o vento.
func _atitude(v: ShipView, n: SfNavio, dt: float) -> void:
	if not n.vivo:
		return
	var a: Array = v.get_meta("ati", [0.0, 0.0, 0.0, 0.0])      # rolagem, velocidade dela, arfagem, velocidade dela
	var f := clampf(absf(n.andar) / maxf(n.vel_max, 1.0), 0.0, 1.2)
	var quer_r := -n.giro / maxf(n.giro_max, 0.1) * (0.16 + 0.4 * f) + sin(_relogio * 0.9 + n.id) * 0.035
	var quer_a := clampf(n.vel.y / 26.0, -0.55, 0.55) - clampf((n.andar - float(v.get_meta("andar", n.andar))) / maxf(dt, 0.01) * 0.006, -0.16, 0.16) + sin(_relogio * 1.3 + n.id * 2.0) * 0.022
	v.set_meta("andar", n.andar)
	a[1] += float(v.get_meta("coice", 0.0)) * -1.0
	v.set_meta("coice", 0.0)
	var h := minf(dt, 0.05)
	a[1] += ((quer_r - a[0]) * 22.0 - a[1] * 5.2) * h
	a[0] = clampf(a[0] + a[1] * h, -0.8, 0.8)
	a[3] += ((quer_a - a[2]) * 20.0 - a[3] * 6.0) * h
	a[2] += a[3] * h
	v.set_meta("ati", a)
	v.rotation.x = a[0]
	v.rotation.z = a[2]

func _fazer_vento() -> void:
	var g := GPUParticles3D.new()
	g.amount = 46
	g.lifetime = 1.1
	g.local_coords = false
	g.visibility_aabb = AABB(Vector3.ONE * -120, Vector3.ONE * 240)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(38, 24, 26)
	pm.direction = Vector3(0, 0, 1)
	pm.spread = 1.0
	pm.initial_velocity_min = 14.0
	pm.initial_velocity_max = 26.0
	pm.gravity = Vector3.ZERO
	pm.particle_flag_align_y = true
	var cv := Curve.new()
	for q: Vector2 in [Vector2(0, 0), Vector2(0.3, 1), Vector2(0.7, 1), Vector2(1, 0)]:
		cv.add_point(q)
	var ct := CurveTexture.new()
	ct.curve = cv
	pm.alpha_curve = ct
	g.process_material = pm
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 5.5, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.0, 0.97, 0.92, 0.32)
	bm.material = m
	g.draw_pass_1 = bm
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	_vento_cam = g

## Atrás do navio; com inimigo na mira, gira para enquadrar os dois. Setas ou botão direito olham em volta.
func _camera(dt: float) -> void:
	var v: ShipView = vistas[visto]
	var livre := Vector2(float(_k(KEY_RIGHT)) - float(_k(KEY_LEFT)), float(_k(KEY_UP)) - float(_k(KEY_DOWN)))
	_olhar += Vector2(-livre.x, livre.y) * 2.0 * dt
	_olhar.y = clampf(_olhar.y, -0.5, 0.9)
	if livre == Vector2.ZERO and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_olhar = _olhar.lerp(Vector2.ZERO, 1.0 - exp(-1.6 * dt))
	var quer := -visto.frente()
	var ergue := 0.3
	if visto.vivo:
		var a: Variant = visto.alvo
		if a != null:
			var d: Vector3 = visto.pos - a.pos
			var plano := Vector3(d.x, 0, d.z)
			if plano.length() > 3.0:
				quer = quer.slerp(plano.normalized(), 0.62) if quer.dot(plano.normalized()) > -0.98 else quer
				ergue = clampf(0.29 + d.y / plano.length() * 0.6, -0.12, 0.95)
	quer.y = 0.0
	quer = quer.normalized()
	if _tras.dot(quer) < -0.98:
		quer = quer.rotated(Vector3.UP, 0.4)
	_tras = _tras.slerp(quer, 1.0 - exp(-2.3 * dt)).normalized()
	var dir := _tras.rotated(Vector3.UP, _olhar.x)
	var alto := clampf(ergue + _olhar.y, -0.4, 1.2)
	var longe := 31.0 * lerpf(1.0, v.scale.x, 0.6)
	var foco := v.position + Vector3(0, 6.5, 0)
	var em := foco + (dir * cos(alto) + Vector3(0, sin(alto), 0)) * longe
	for i in p.ilhas:      # não entra na rocha
		if p.rocha_em(em):
			em = em.lerp(foco, 0.2) + Vector3(0, 2.5, 0)
	for k in range(2, 11):      # torre no meio do caminho: chega mais perto, por cima do convés
		if p.rocha_em(foco.lerp(em, k * 0.1)):
			em = foco.lerp(em, maxf(k * 0.1 - 0.12, 0.2)) + Vector3(0, 5.0, 0)
			break
	cam.position = cam.position.lerp(em, 1.0 - exp(-6.5 * dt)) if cam.position.distance_to(em) < 120.0 else em
	cam.look_at(foco - dir * 9.0 - Vector3(0, 5.5, 0) + visto.direita() * visto.giro * 3.0)
	_giro_cam = lerpf(_giro_cam, -visto.giro / maxf(visto.giro_max, 0.1) * 0.075 * clampf(visto.andar / visto.vel_max, 0.0, 1.0), 1.0 - exp(-2.6 * dt))      # a câmera tomba junto na curva
	cam.rotate_object_local(Vector3.BACK, _giro_cam)
	var ar := visto.vel.length()
	_vento_cam.emitting = ar > 12.0 and visto.vivo
	if ar > 1.0:
		_vento_cam.position = foco + visto.vel * 0.9
		_vento_cam.basis = Basis.looking_at(visto.vel.normalized(), Vector3.UP if absf(visto.vel.normalized().y) < 0.95 else Vector3.RIGHT)
		_vento_cam.speed_scale = ar / 37.0
	_treme = move_toward(_treme, 0.0, dt * 1.8)
	cam.h_offset = randf_range(-1, 1) * _treme * _treme * 1.6
	cam.v_offset = randf_range(-1, 1) * _treme * _treme * 1.6
	_fov = lerpf(_fov, 58.0 + 11.0 * clampf(visto.vel.length() / 37.0, 0.0, 1.2) + (9.0 if visto.impulso_t > 0.0 else 0.0) - 7.0 * visto.carga + (4.0 if visto.vento.length() > 4.0 else 0.0), 1.0 - exp(-4.0 * dt))
	cam.fov = _fov

## --rodizio: na mesma briga, desliga uma coisa por vez, 0,8 s cada, quatro voltas: ruído de fora pesa igual em todas.
@onready var _lod := get_viewport().mesh_lod_threshold
var _rz := {"i": 0, "t": 0.8, "v": 0, "q": {}}
func _rodizio(dt: float) -> void:
	var casos := ["tudo", "8 passos", "sem efeitos", "sem hud", "sem navios sync", "sem particulas", "escala 0.5", "sem sombra"]
	if _args["rodizio"] == "hud":
		casos = ["tudo", "sem hud", "sem texto"]
		for h in hud._partes:
			casos.append("sem " + h.parte)
	if _args["rodizio"] == "video":
		casos = ["tudo", "lod 2", "lod 4", "sem sombra", "sombra 120", "sem brilho", "sem particulas", "escala 0.6"]
	if _args["rodizio"] == "ajuste":
		casos = ["antes", "agora"]
	var fatia := 3.0 if casos.size() == 2 else 0.8
	var agora: String = casos[_rz["i"]]
	if _rz["t"] < fatia * 0.6:
		(_rz["q"].get_or_add(agora, []) as Array).append(dt)
		var vr := get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(vr, true)
		(_rz["q"].get_or_add(agora + "/gpu", []) as Array).append(RenderingServer.viewport_get_measured_render_time_gpu(vr))
		(_rz["q"].get_or_add(agora + "/tri", []) as Array).append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		(_rz["q"].get_or_add(agora + "/cpu", []) as Array).append(RenderingServer.viewport_get_measured_render_time_cpu(vr) + RenderingServer.get_frame_setup_time_cpu())
	_rz["t"] -= dt
	if _rz["t"] > 0.0:
		return
	_rz["t"] = fatia
	_rz["i"] += 1
	if _rz["i"] >= casos.size():
		_rz["i"] = 0
		_rz["v"] += 1
	agora = casos[_rz["i"]]
	SfTempo.modo = agora
	Engine.max_physics_steps_per_frame = 8 if agora in ["8 passos", "antes"] else PASSOS_POR_QUADRO
	hud.visible = agora != "sem hud"
	get_viewport().scaling_3d_scale = 0.5 if agora == "escala 0.5" else (0.6 if agora == "escala 0.6" else 0.8)
	if agora == "antes":
		CombatFx.quanto = 1.0
	_escala_t = 0.0
	WorldBuilder.sun.shadow_enabled = agora != "sem sombra"
	WorldBuilder.sun.directional_shadow_max_distance = 120.0 if agora == "sombra 120" else 240.0
	WorldBuilder.env.glow_enabled = agora != "sem brilho"
	get_viewport().mesh_lod_threshold = {"lod 2": 2.0, "lod 4": 4.0}.get(agora, _lod)
	for g: Node3D in get_tree().root.find_children("*", "GPUParticles3D", true, false) + get_tree().root.find_children("*", "CPUParticles3D", true, false):
		g.visible = agora != "sem particulas"
	if _rz["v"] >= 4:
		for k: String in casos:
			var q: Array = _rz["q"][k]
			q.sort()
			var gp: Array = _rz["q"][k + "/gpu"]
			var cp: Array = _rz["q"][k + "/cpu"]
			gp.sort()
			cp.sort()
			print("foto rodizio %-16s mediana %4.0f ms | pior 10%% %4.0f ms | video %4.1f | envio %4.1f | video melhor decimo %4.1f | %dk triangulos | %d quadros" % [k, q[q.size() / 2] * 1000.0, q[int(q.size() * 0.9)] * 1000.0, gp[gp.size() / 2], cp[cp.size() / 2], gp[gp.size() / 10], _rz["q"][k + "/tri"][0] / 1000, q.size()])
		get_tree().quit()

## --custo: desliga uma coisa por vez, 1,6 s cada, e imprime o quadro mediano. Uma abertura só.
var _pf := {"i": -1, "t": 3.0, "q": [], "volta": Callable()}
func _perfil(dt: float) -> void:
	var e := WorldBuilder.env
	var sol := WorldBuilder.sun
	var vis := func(l: Array) -> Array: return [func() -> void: l.map(func(n: Node3D) -> void: n.visible = false), func() -> void: l.map(func(n: Node3D) -> void: n.visible = true)]
	var filhos := func(padrao: String) -> Array: return mundo.get_children().filter(func(n: Node) -> bool: return n is Node3D and String(n.name).match(padrao))
	var casos := [["tudo", func() -> void: pass, func() -> void: pass],
		["parado", func() -> void: pausado = true, func() -> void: pass],
		["+ sem hud", func() -> void: hud.visible = false, func() -> void: pass],
		["+ sem navios"] + vis.call(vistas.values()), ["+ sem ilhas"] + vis.call(filhos.call("*").filter(func(n: Node) -> bool: return n.get_child_count() > 6)),
		["+ sem ceu"] + vis.call(filhos.call("cumulos") + filhos.call("mar*") + filhos.call("fundo") + [mundo._muro]),
		["+ sem ssao, sombra, brilho", func() -> void: e.ssao_enabled = false; sol.shadow_enabled = false; e.glow_enabled = false, func() -> void: pass],
		["+ meia resolucao", func() -> void: get_viewport().scaling_3d_scale = 0.5, func() -> void: pass]]
	if _args["custo"] != "1":      # --custo=modelo: desliga (e religa) uma parte da ilha por vez
		var isl := mundo.get_node(NodePath(_args["custo"]))
		casos = [["parado", func() -> void: pausado = true, func() -> void: pass], ["parado de novo", func() -> void: pass, func() -> void: pass]]
		for g: GeometryInstance3D in isl.get_children():
			casos.append(["sem " + g.name] + vis.call([g]))
		var luzes := get_tree().root.find_children("*", "OmniLight3D", true, false).filter(func(l: Node) -> bool: return l.visible)
		casos.append(["sem %d lanternas" % luzes.size()] + vis.call(luzes))
		casos.append(["sem sombra do sol", func() -> void: sol.shadow_enabled = false, func() -> void: sol.shadow_enabled = true])
		casos.append(["sombra dura", func() -> void: RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD), func() -> void: RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)])
		casos.append(["sem brilho", func() -> void: e.glow_enabled = false, func() -> void: e.glow_enabled = true])
		casos.append(["escala 0,67", func() -> void: get_viewport().scaling_3d_scale = 0.67, func() -> void: get_viewport().scaling_3d_scale = 0.8])
		casos.append(["ilha sem sombra", func() -> void: isl.get_children().map(func(g: GeometryInstance3D) -> void: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), func() -> void: pass])
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_pf["t"] -= dt
	if _pf["t"] < 1.1 and _pf["i"] >= 0:
		_pf["q"].append(dt)
	if _pf["t"] > 0.0:
		return
	if _pf["i"] >= 0:
		_pf["q"].sort()
		var vr := get_viewport().get_viewport_rid()
		print("foto %-28s quadro %.0f ms | gpu %.0f | cpu desenho %.0f | _process %.0f | fisica %.0f | passo %.1f" % [casos[_pf["i"]][0], _pf["q"][_pf["q"].size() / 2] * 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(vr), RenderingServer.viewport_get_measured_render_time_cpu(vr), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, _passo_ms])
		casos[_pf["i"]][2].call()
	_pf["i"] += 1
	_pf["q"] = []
	_pf["t"] = 1.6
	if _pf["i"] >= casos.size():
		print("foto hud ", hud._partes.map(func(h: SfHud) -> String: return "%s %.1f" % [h.parte, h.custo_ms]))
		print("foto escala 3d %.2f, janela %s, cpu %.1f ms fisica %.1f ms" % [get_viewport().scaling_3d_scale, get_window().size, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
		get_tree().quit()
		return
	casos[_pf["i"]][1].call()
