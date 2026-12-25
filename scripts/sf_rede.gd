class_name SfRede
extends Node
## Jogar com amigos. Quem cria a sala calcula a partida; os outros mandam ordens e recebem o que aconteceu.
## Entra-se por um código curto: SfEncontro troca os endereços e os computadores se ligam direto (ENet, UDP).
## Sala com senha aparece na lista; sem senha, só entra quem tem o código. Não há sala aberta a qualquer um: quem entra vê o IP dos outros. Na mesma casa aparece sempre. Fica vivo entre as cenas. Nada do que chega da rede é confiável.

signal mudou                                   ## sala, lista ou texto
signal comecou                                 ## `partida` pronta: montar a cena
signal largou                                  ## todos carregaram
signal saiu(lugar: int)                        ## alguém deixou a partida: vira bot (só quem hospeda ouve)
signal caiu(motivo: String)                    ## perdi a sala
signal chegou(marca: int, lugar: int, b: PackedByteArray)

enum {CONVERSA, EVENTOS, ESTADO, ORDENS}
const PORTA := 47900
const PROTOCOLO := 2
const AVISO := [47811, 47812, 47813, 47814]    ## várias, para dois jogos no mesmo computador
const LUGARES := 24
const BAIXAR := "https://github.com/LucasLuchetta/skyfall/releases/latest"

static var unica: SfRede

var estado := ""                 ## "", "abrindo", "entrando", "sala", "partida"
var dono := false
var codigo := ""
var texto := ""
var erro := ""
var internet := ""               ## situação da sala: "", "ok", "dificil", "fora"
var mapa := "prototipo"
var trio := false
var em_jogo := false             ## a sala tem partida em andamento
var gente: Array = []            ## [{id, nome, classe, equipe}]
var meu_id := 0
var partida := {}                ## {semente, mapa, trio, gente, eu}
var salas := {}                  ## na rede da casa: id -> sala (ver _sala_limpa), com ip, porta e t
var salas_fora := {}             ## anunciadas na internet: id -> sala
var lista_ok := ""               ## leitura da lista: "", "ok" ou "falhou"
const SENHA_MIN := 6      ## o código vai para a lista trancado pela senha: curta demais, um programa adivinha
var senha := ""                  ## a sala está na lista e pede senha
var _selo := ""                  ## o código da sala, trancado com a senha
var _lista_ate := -1.0
var _lista_t := 0.0
var _anuncio_t := 0.0
var _anuncio_ult := -100.0
var _anuncios := 0
var _anunciada := false
var _saindo := false
var _sem_casa := false

var _host: ENetConnection
var _peers := {}                 ## id -> ENetPacketPeer (quem hospeda)
var _srv: ENetPacketPeer         ## ligação com quem hospeda (convidado)
var _tentando: Array = []        ## convidado: [ENetConnection, ENetPacketPeer], uma por endereço; fica a primeira que responder
var _pronto_ir := false          ## já sei meus endereços
var _encontro: SfEncontro
var _fora: Array = []            ## endereços por onde podem me achar de fora
var _porta := 0
var _prox_id := 1
var _lugar_de := {}              ## id -> lugar na partida
var _prontos := {}
var _carga_t := 0.0
var _prazo := 0.0
var _pede_t := 0.0
var _furos: Array = []           ## [ip, porta, vezes]
var _furo_t := 0.0
var _viva_t := 0.0
var _stun_ip := ""
var _linhas: Array[Thread] = []
var _upnp: UPNP
var _ouvido: PacketPeerUDP
var _boca := PacketPeerUDP.new()
var _aviso_t := 0.0
var _t := 0.0
var _vez := 0                    ## respostas de tarefas antigas são ignoradas
var _marca_id := "%08x" % randi()
var _pedidos := {}
var _ruim: PackedStringArray = []      ## testes: --ruim=atraso_ms,perda_%
var _atrasados: Array = []
static var _versao := ""

static func pegar(no: Node) -> SfRede:
	if unica == null:
		unica = SfRede.new()
		unica.name = "SfRede"
		no.get_tree().root.add_child.call_deferred(unica)
	return unica

static func versao() -> String:
	if _versao == "":      # números diferentes dariam partidas diferentes
		_versao = "%d-%s-%s" % [PROTOCOLO, ProjectSettings.get_setting("application/config/version", ""), FileAccess.get_file_as_string("res://data/skyfall.json").replace("\r", "").md5_text().left(8)]
	return _versao

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -10
	_encontro = SfEncontro.new()
	add_child(_encontro)
	_encontro.chegou.connect(_recado)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ruim="):
			_ruim = a.substr(7).split(",")
		elif a == "--sem_casa":      # testes: ignora a rede local
			_sem_casa = true

func _exit_tree() -> void:
	_saindo = true
	fechar()
	for l in _linhas:
		l.wait_to_finish()
	_linhas.clear()

# ---------------- pedidos da tela ----------------
## Aberta: na lista, entra qualquer um. Com senha: na lista, com cadeado. Nenhum dos dois: fora da lista, só pelo código.
func criar(p_mapa: String, p_trio: bool, classe: String, p_senha: String = "") -> void:
	fechar()
	estado = "abrindo"
	texto = "Abrindo a sala"
	dono = true
	mapa = p_mapa
	trio = p_trio
	codigo = SfEncontro.novo_codigo()
	senha = p_senha.strip_edges()
	if senha.length() < SENHA_MIN:      # curta: fica fora da lista, só com o código
		senha = ""
	if senha != "":
		_selo = SfEncontro.trancar(SfEncontro.chave_senha(senha, _marca_id), {"codigo": codigo})
	gente = [{"id": 0, "nome": SfPerfil.nome(), "classe": classe, "equipe": 0}]
	_espiar(PORTA, _abriu)
	mudou.emit()

## Código, convite inteiro colado, ou endereço (IP, com ou sem porta).
func entrar(onde: String, classe: String) -> void:
	fechar()
	onde = onde.strip_edges()
	var c := SfEncontro.achar_codigo(onde)
	estado = "entrando"
	gente = [{"id": -1, "nome": SfPerfil.nome(), "classe": classe, "equipe": 0}]
	if c == "" and (onde.contains(".") or onde.contains(":")) and not onde.contains(" "):
		texto = "Conectando"
		var e := _endereco(onde)
		_ligar([e])
	elif c == "":
		_falhou("Código inválido. Ele tem seis letras e números, como K7F-2MX.")
	else:
		codigo = c
		texto = SfTexto.t("Procurando a sala %s") % SfEncontro.bonito(c)
		for s: Dictionary in salas.values():
			if s["codigo"] == c or s["sinal"] == _sinal(c):
				_ligar([[s["ip"], s["porta"]]])
				mudou.emit()
				return
		_prazo = 25.0
		_encontro.abrir(c)
		_espiar(PORTA + 100 + randi() % 400, _procurar)
	mudou.emit()

## Entrar por uma sala da lista. Devolve falso se a senha não abre.
func entrar_sala(s: Dictionary, p_senha: String, classe: String) -> bool:
	var c: String = s["codigo"]
	if s["selo"] != "":
		var m := SfEncontro.destrancar(SfEncontro.chave_senha(p_senha.strip_edges(), s["id"]), s["selo"])
		c = str(m.get("codigo", ""))
	c = SfEncontro.achar_codigo(c)
	if c == "":
		return false
	entrar(c, classe)
	return true

static func _sinal(c: String) -> String:
	return ("skyfall/sinal/" + c).sha256_text().left(16)

func fechar() -> void:
	_vez += 1
	if _anunciada:
		if _saindo:
			SfEncontro.anunciar_ja({"id": _marca_id, "fim": true})
		else:
			_encontro.anunciar({"id": _marca_id, "fim": true})
	_anunciada = false
	senha = ""
	_selo = ""
	_encontro.fechar()
	if _host:
		if dono:
			_a_todos({"t": "fechou"})
		elif _srv:
			_dizer({"t": "sair"})
		_host.flush()
		for q in _host.get_peers():
			q.peer_disconnect_now()
		_host.destroy()
	_host = null
	_srv = null
	_peers.clear()
	for x: Array in _tentando:
		(x[0] as ENetConnection).destroy()
	_tentando.clear()
	_pronto_ir = false
	_porta = 0
	_furos.clear()
	_fora.clear()
	_pedidos.clear()
	_atrasados.clear()
	_prontos.clear()
	_lugar_de.clear()
	if _upnp:
		var u := _upnp
		var porta := _porta
		_upnp = null
		_em_paralelo(func() -> void: u.delete_port_mapping(porta, "UDP"))
	estado = ""
	texto = ""
	erro = ""
	codigo = ""
	internet = ""
	dono = false
	em_jogo = false
	gente = []
	partida = {}
	_prox_id = 1
	_prazo = 0.0

func _falhou(m: String) -> void:
	var jogando := estado == "partida"
	fechar()
	erro = m
	mudou.emit()
	if jogando:
		caiu.emit(m)

func convite() -> String:
	return SfTexto.t("Vem jogar Skyfall comigo! Baixe em %s, abra e entre com o código %s") % [BAIXAR, SfEncontro.bonito(codigo)]

func eu() -> Dictionary:
	for g: Dictionary in gente:
		if g["id"] == meu_id:
			return g
	return {}

func mudar_classe(c: String) -> void:
	if estado != "sala" or eu().is_empty():
		return
	eu()["classe"] = c
	if dono:
		_contar_sala()
	else:
		_dizer({"t": "eu", "classe": c})

func mudar_esquadrao() -> void:
	if dono:
		_girar(eu())
		_contar_sala()
	else:
		_dizer({"t": "esquadrao"})

func mudar_sala(p_mapa: String, p_trio: bool) -> void:
	if not dono or gente.size() > int(SfDados.d["mapas"][p_mapa]["jogadores"]):
		return
	mapa = p_mapa
	trio = p_trio
	for g: Dictionary in gente:
		g["equipe"] = -1
	for g: Dictionary in gente:
		g["equipe"] = _vaga()
	_contar_sala()

func comecar() -> void:
	if not dono or estado != "sala":
		return
	var lista := []
	_lugar_de.clear()
	_prontos.clear()
	for g: Dictionary in gente:
		_lugar_de[g["id"]] = lista.size()
		lista.append({"nome": g["nome"], "classe": g["classe"], "equipe": g["equipe"] if trio else lista.size()})
	em_jogo = true
	_mudou_anuncio()
	_carga_t = 45.0
	var m := {"t": "comecar", "semente": randi() % 1000000, "mapa": mapa, "trio": trio, "gente": lista}
	for id: int in _peers:
		_tempo_limite(_peers[id], 30000)      # carregar a cena leva alguns segundos sem responder
		_para(id, m.merged({"eu": _lugar_de[id]}))
	partida = m.merged({"eu": 0})
	estado = "partida"
	comecou.emit()

## ilhas: onde ficou cada uma. Se o computador do convidado montou outro mapa, melhor avisar que jogar errado.
func pronto(ilhas: PackedVector3Array) -> void:
	if dono:
		_prontos[0] = ilhas
		_conferir()
	else:
		_dizer({"t": "pronto", "ilhas": ilhas})

## Sair da partida e ficar na sala. Quem hospeda leva todos junto.
func voltar_sala() -> void:
	if estado != "partida":
		return
	estado = "sala"
	if dono:
		em_jogo = false
		_lugar_de.clear()
		_contar_sala()
	else:
		_dizer({"t": "voltei"})

## Lugares da partida que ainda recebem o jogo.
func ligados() -> Array:
	return _lugar_de.keys().filter(func(id: int) -> bool: return _peers.has(id))

func lugar(id: int) -> int:
	return _lugar_de.get(id, -1)

func mandar(id: int, marca: int, b: PackedByteArray, garantido: bool) -> void:
	var q: ENetPacketPeer = _peers.get(id) if dono else _srv
	if q and q.get_state() == ENetPacketPeer.STATE_CONNECTED:
		q.send(0 if garantido else 1, PackedByteArray([marca]) + b, ENetPacketPeer.FLAG_RELIABLE if garantido else ENetPacketPeer.FLAG_UNRELIABLE_FRAGMENT)

func ping() -> int:
	return roundi(_srv.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)) if _srv else 0

# ---------------- ligação ----------------
func _em_paralelo(f: Callable) -> void:
	for i in range(_linhas.size() - 1, -1, -1):
		if not _linhas[i].is_alive():
			_linhas[i].wait_to_finish()
			_linhas.remove_at(i)
	var l := Thread.new()
	_linhas.append(l)
	l.start(f)

func _espiar(porta: int, depois: Callable) -> void:
	var v := _vez
	_em_paralelo(func() -> void:
		var r := SfEncontro.espiar(porta)
		var ip := IP.resolve_hostname(SfEncontro.STUN[0][0], IP.TYPE_IPV4)
		(func() -> void:
			if v == _vez:
				_stun_ip = ip
				depois.call(r)).call_deferred())

func _nova_ligacao(porta: int, vagas: int) -> bool:
	_host = ENetConnection.new()
	if porta == 0 or _host.create_host_bound("*", porta, vagas, 2) != OK:
		_host = null
		_falhou("Não consegui abrir a rede neste computador.")
		return false
	_host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	return true

func _abriu(r: Dictionary) -> void:
	_porta = r["porta"]
	if not _nova_ligacao(_porta, LUGARES + 8):
		return
	estado = "sala"
	texto = ""
	internet = "fora" if r["fora"].is_empty() else ("dificil" if r["dificil"] else "ok")
	if not r["fora"].is_empty():
		_fora = [r["fora"]]
		_encontro.abrir(codigo)
		_abrir_roteador()
	_anuncio_t = 0.0
	mudou.emit()

## Pede ao roteador que deixe a porta aberta. Nem todos aceitam; sem isso a ligação direta ainda costuma funcionar.
func _abrir_roteador() -> void:
	var v := _vez
	var porta := _porta
	_em_paralelo(func() -> void:
		var u := UPNP.new()
		if u.discover(2000, 2, "InternetGatewayDevice") != UPNP.UPNP_RESULT_SUCCESS or u.get_device_count() == 0 or u.get_gateway() == null or not u.get_gateway().is_valid_gateway():
			return
		if u.add_port_mapping(porta, porta, "Skyfall", "UDP", 14400) != UPNP.UPNP_RESULT_SUCCESS and u.add_port_mapping(porta, porta, "Skyfall", "UDP", 0) != UPNP.UPNP_RESULT_SUCCESS:
			return
		var ip := u.query_external_address()
		(func() -> void:
			if v != _vez:      # a sala já fechou
				_em_paralelo(func() -> void: u.delete_port_mapping(porta, "UDP"))
				return
			_upnp = u
			if ip != "" and not _fora.has([ip, porta]):
				_fora.append([ip, porta])
			if not _fora.is_empty() and ip == _fora[0][0]:
				internet = "ok"
			mudou.emit()).call_deferred())

func _meus_enderecos() -> Array:
	return _fora + SfEncontro.daqui().map(func(a: String) -> Array: return [a, _porta])

func _procurar(r: Dictionary) -> void:
	_porta = r["porta"]
	_fora = [] if r["fora"].is_empty() else [r["fora"]]
	if r["fora"].is_empty():
		_falhou("Sem internet: só dá para entrar em salas da mesma rede.")
		return
	_pronto_ir = true

## O primeiro endereço é o de fora e usa a porta que o roteador já conhece; os outros usam as seguintes.
func _ligar(onde: Array) -> void:
	_prazo = maxf(_prazo, 10.0)
	var porta := _porta if _porta > 0 else PORTA + 100 + randi() % 400
	for e: Array in onde:
		var c := ENetConnection.new()
		if c.create_host_bound("*", porta, 1, 2) == OK:
			c.compress(ENetConnection.COMPRESS_RANGE_CODER)
			var q := c.connect_to_host(e[0], e[1], 2)
			if q:
				_tentando.append([c, q])
			else:
				c.destroy()
		porta += 1
	if _tentando.is_empty():
		_falhou("Não consegui abrir a rede neste computador.")

static func _endereco(s: String) -> Array:
	var p := s.rsplit(":", true, 1)
	if p.size() == 2 and p[1].is_valid_int() and not p[0].contains(":"):
		return [p[0], clampi(int(p[1]), 1, 65535)]
	return [s, PORTA]

static func _limpos(v: Variant) -> Array:
	var o := []
	if v is Array:
		for e: Variant in (v as Array).slice(0, 10):
			if e is Array and e.size() == 2 and str(e[0]).is_valid_ip_address() and (e[1] is float or e[1] is int) and int(e[1]) in range(1024, 65536):
				o.append([str(e[0]), int(e[1])])
	return o

## Recados no ponto de encontro: o convidado diz por onde pode ser achado, quem hospeda responde e os dois batem na porta um do outro.
func _recado(m: Dictionary) -> void:
	var de := str(m.get("de", "")).left(16)
	if dono and m.get("t") == "quero":
		if _pedidos.size() > 60 and not _pedidos.has(de):
			return
		_pedidos[de] = int(_pedidos.get(de, 0)) + 1
		if _pedidos[de] > 8:
			return
		_encontro.dizer({"t": "aqui", "para": de, "v": versao(), "c": _meus_enderecos()})
		for e: Array in _limpos(m.get("c")):
			if str(e[0]).contains(":"):
				for k in 10:
					_furos.append([e[0], int(e[1]) + k, 6])
			else:
				_furos.append([e[0], e[1], 14])
	elif estado == "entrando" and m.get("t") == "aqui" and m.get("para") == _marca_id and _tentando.is_empty() and _pronto_ir:
		if m.get("v") != versao():
			_falhou("Versões diferentes do jogo. Baixem os dois a mais nova.")
			return
		texto = "Sala achada, conectando"
		_ligar(_limpos(m.get("c")))
		_prazo = 14.0
		mudou.emit()

func _process(dt: float) -> void:
	_t += dt
	bombear()
	_na_casa(dt)
	_na_lista(dt)
	if _host == null and estado != "entrando":
		return
	if estado == "entrando":
		_prazo -= dt
		_pede_t -= dt
		if _tentando.is_empty() and _encontro.ligado and _pronto_ir and _pede_t <= 0.0:
			_pede_t = 4.0
			_encontro.dizer({"t": "quero", "de": _marca_id, "c": _meus_enderecos()})
		if _prazo <= 0.0:
			_falhou("Não achei a sala. Confira o código e se ela ainda está aberta." if _tentando.is_empty() and _host == null else "A sala existe, mas as duas internets não deixaram ligar direto. Troquem: quem ia entrar cria a sala.")
			return
	_furo_t -= dt
	if _furo_t <= 0.0 and _host:
		_furo_t = 0.35
		for i in range(_furos.size() - 1, -1, -1):
			var f: Array = _furos[i]
			_host.socket_send(f[0], f[1], PackedByteArray([0]))
			f[2] -= 1
			if f[2] <= 0:
				_furos.remove_at(i)
	_viva_t -= dt
	if dono and _viva_t <= 0.0 and _host and _stun_ip != "":      # sem uso, o roteador fecha a passagem
		_viva_t = 15.0
		_host.socket_send(_stun_ip, SfEncontro.STUN[0][1], SfEncontro.pergunta())
	if dono and _carga_t > 0.0:
		_carga_t -= dt
		if _carga_t <= 0.0:
			_largar()

func bombear() -> void:
	while not _atrasados.is_empty() and _atrasados[0][0] <= Time.get_ticks_msec():
		var a: Array = _atrasados.pop_front()
		_pacote(a[1], a[2])
	for x: Array in _tentando:
		if (x[0] as ENetConnection).service(0)[0] == ENetConnection.EVENT_CONNECT:
			_host = x[0]
			_srv = x[1]
			for o: Array in _tentando:
				if o != x:
					(o[0] as ENetConnection).destroy()
			_tentando.clear()
			_ligou(_srv)
			break
	for volta in 400:
		if _host == null:
			return
		var ev := _host.service(0)
		match ev[0]:
			ENetConnection.EVENT_NONE, ENetConnection.EVENT_ERROR:
				return
			ENetConnection.EVENT_CONNECT:
				_ligou(ev[1])
			ENetConnection.EVENT_DISCONNECT:
				_desligou(ev[1])
			ENetConnection.EVENT_RECEIVE:
				var b: PackedByteArray = (ev[1] as ENetPacketPeer).get_packet()
				if b.size() < 2 or b.size() > 60000:
					continue
				if _ruim.is_empty():
					_pacote(ev[1], b)
				elif int(ev[3]) == 0 or randf() * 100.0 >= float(_ruim[1]):
					_atrasados.append([Time.get_ticks_msec() + int(_ruim[0]) + (randi() % 20 if int(ev[3]) == 1 else 0), ev[1], b])

func _ligou(q: ENetPacketPeer) -> void:
	_tempo_limite(q, 12000)
	if dono:
		return
	_encontro.fechar()
	_dizer({"t": "ola", "codigo": codigo, "v": versao(), "nome": SfPerfil.nome(), "classe": gente[0]["classe"]})
	texto = "Entrando na sala"
	_prazo = 8.0

static func _tempo_limite(q: ENetPacketPeer, ms: int) -> void:
	if q and q.get_state() == ENetPacketPeer.STATE_CONNECTED:
		q.set_timeout(32, ms / 2, ms)

func _desligou(q: ENetPacketPeer) -> void:
	if dono:
		var id := _id_de(q)
		if id > 0:
			_perdeu(id)
	elif q == _srv:
		_falhou("A conexão com a sala caiu.")

func _id_de(q: ENetPacketPeer) -> int:
	for id: int in _peers:
		if _peers[id] == q:
			return id
	return -1

func _perdeu(id: int) -> void:
	_peers.erase(id)
	gente = gente.filter(func(g: Dictionary) -> bool: return g["id"] != id)
	if _lugar_de.has(id):
		saiu.emit(_lugar_de[id])
		_lugar_de.erase(id)
	_conferir()
	_contar_sala()

func _pacote(q: ENetPacketPeer, b: PackedByteArray) -> void:
	if _host == null or not is_instance_valid(q):
		return
	if b[0] != CONVERSA:
		var l := 0
		if dono:
			l = _lugar_de.get(_id_de(q), -1)
			if b[0] != ORDENS or l < 0:
				return
		elif q != _srv or estado != "partida" or b[0] == ORDENS:
			return
		chegou.emit(b[0], l, b.slice(1))
		return
	var m: Variant = bytes_to_var(b.slice(1))
	if not m is Dictionary:
		return
	if dono:
		_do_convidado(q, m)
	elif q == _srv:
		_do_dono(m)

# ---------------- conversa ----------------
func _dizer(m: Dictionary) -> void:
	mandar(0, CONVERSA, var_to_bytes(m), true)

func _para(id: int, m: Dictionary) -> void:
	mandar(id, CONVERSA, var_to_bytes(m), true)

func _a_todos(m: Dictionary) -> void:
	for id: int in _peers:
		_para(id, m)

func _contar_sala() -> void:
	for id: int in _peers:
		_para(id, {"t": "sala", "codigo": codigo, "mapa": mapa, "trio": trio, "em_jogo": em_jogo, "gente": gente, "eu": id})
	_mudou_anuncio()
	mudou.emit()

func _vaga() -> int:
	var times := int(SfDados.d["mapas"][mapa]["jogadores"]) / 3
	for e in (times if trio else LUGARES):
		if gente.filter(func(g: Dictionary) -> bool: return g["equipe"] == e).size() < (3 if trio else 1):
			return e
	return 0

func _girar(g: Dictionary) -> void:
	if not trio or g.is_empty():
		return
	var times := int(SfDados.d["mapas"][mapa]["jogadores"]) / 3
	for k in range(1, times):
		var e: int = (int(g["equipe"]) + k) % times
		if gente.filter(func(o: Dictionary) -> bool: return o["equipe"] == e).size() < 3:
			g["equipe"] = e
			return

func _do_convidado(q: ENetPacketPeer, m: Dictionary) -> void:
	var id := _id_de(q)
	var t: String = str(m.get("t", ""))
	var classe := str(m.get("classe", ""))
	if not SfDados.d["classes"].has(classe):
		classe = "galeao"
	if id < 0:
		if t != "ola":
			return
		var nao := ""
		if m.get("v") != versao():
			nao = "Versões diferentes do jogo. Baixem os dois a mais nova."
		elif senha != "" and m.get("codigo") != codigo:
			nao = "Esta sala tem senha. Entre pela lista ou peça o código."
		elif gente.size() >= int(SfDados.d["mapas"][mapa]["jogadores"]):
			nao = "A sala está cheia."
		if nao != "":
			q.send(0, PackedByteArray([CONVERSA]) + var_to_bytes({"t": "nao", "m": nao}), ENetPacketPeer.FLAG_RELIABLE)
			q.peer_disconnect_later()
			return
		id = _prox_id
		_prox_id += 1
		_peers[id] = q
		var base := SfPerfil.limpar_nome(m.get("nome", ""))
		if base == "":
			base = "Capitão"
		var nome := base
		var k := 2
		while gente.any(func(g: Dictionary) -> bool: return g["nome"] == nome):
			nome = "%s %d" % [base.left(13), k]
			k += 1
		gente.append({"id": id, "nome": nome, "classe": classe, "equipe": -1})
		gente[-1]["equipe"] = _vaga()
		_contar_sala()
		return
	match t:
		"eu":
			for g: Dictionary in gente:
				if g["id"] == id:
					g["classe"] = classe
			_contar_sala()
		"esquadrao":
			for g: Dictionary in gente:
				if g["id"] == id:
					_girar(g)
			_contar_sala()
		"pronto":
			_prontos[id] = m["ilhas"] if m.get("ilhas") is PackedVector3Array else PackedVector3Array()
			_conferir()
		"voltei":
			if _lugar_de.has(id):
				saiu.emit(_lugar_de[id])
				_lugar_de.erase(id)
				_conferir()
		"sair":
			_perdeu(id)

func _conferir() -> void:
	if dono and _carga_t > 0.0 and ligados().all(func(id: int) -> bool: return _prontos.has(id)) and _prontos.has(0):
		_largar()

static func _mesmo_mapa(a: PackedVector3Array, b: PackedVector3Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i].distance_to(b[i]) > 1.0:
			return false
	return true

func _largar() -> void:
	_carga_t = 0.0
	for id: int in ligados():
		if _prontos.has(id) and _prontos.has(0) and not _mesmo_mapa(_prontos[0], _prontos[id]):
			var q: ENetPacketPeer = _peers[id]
			_para(id, {"t": "nao", "m": "Seu computador montou um mapa diferente. Avise no GitHub do jogo."})
			_perdeu(id)
			q.peer_disconnect_later()
	for id: int in ligados():
		_tempo_limite(_peers[id], 12000)
		_para(id, {"t": "largar"})
	largou.emit()

func _do_dono(m: Dictionary) -> void:
	match str(m.get("t", "")):
		"nao":
			_falhou(str(m.get("m", "")).left(90))
		"fechou":
			_falhou("Quem criou a sala saiu.")
		"sala":
			var g := _gente_limpa(m.get("gente"), true)
			if g.is_empty() or not SfDados.d["mapas"].has(m.get("mapa")):
				return
			gente = g
			codigo = str(m.get("codigo", "")).left(6)
			mapa = m["mapa"]
			trio = m.get("trio") == true
			em_jogo = m.get("em_jogo") == true
			meu_id = int(m["eu"]) if m.get("eu") is int else 0
			if estado == "entrando":
				estado = "sala"
				texto = ""
			elif estado == "partida" and not em_jogo:
				estado = "sala"
				largou.emit()      # a cena vê que a partida acabou
			mudou.emit()
		"comecar":
			var g := _gente_limpa(m.get("gente"), false)
			if not SfDados.d["mapas"].has(m.get("mapa")) or not m.get("semente") is int or not m.get("eu") is int or int(m["eu"]) < 0 or int(m["eu"]) >= g.size():
				return
			_tempo_limite(_srv, 30000)
			partida = {"semente": m["semente"], "mapa": m["mapa"], "trio": m.get("trio") == true, "gente": g, "eu": m["eu"]}
			estado = "partida"
			em_jogo = true
			comecou.emit()
		"largar":
			_tempo_limite(_srv, 12000)
			largou.emit()

static func _gente_limpa(v: Variant, com_id: bool) -> Array:
	var o := []
	if v is Array:
		for g: Variant in (v as Array).slice(0, LUGARES):
			if not g is Dictionary or not SfDados.d["classes"].has(g.get("classe")) or not g.get("equipe") is int or com_id and not g.get("id") is int:
				return []
			var n := {"nome": SfPerfil.limpar_nome(g.get("nome", "")), "classe": g["classe"], "equipe": g["equipe"]}
			if com_id:
				n["id"] = g["id"]
			o.append(n)
	return o

# ---------------- salas da mesma casa ----------------
func escutar() -> void:
	if _ouvido:
		return
	for p: int in AVISO:
		var u := PacketPeerUDP.new()
		if u.bind(p, "0.0.0.0") == OK:
			_ouvido = u
			return

func _na_casa(dt: float) -> void:
	if _sem_casa:
		return
	_aviso_t -= dt
	if _aviso_t <= 0.0:
		_aviso_t = 1.0
		if dono and estado in ["sala", "partida"]:
			var b := JSON.stringify(_ficha().merged({"jogo": "skyfall", "v": versao(), "sinal": _sinal(codigo), "porta": _porta})).to_utf8_buffer()
			_boca.set_broadcast_enabled(true)
			var para := ["127.0.0.1", "255.255.255.255"]
			for ip: String in SfEncontro.daqui():      # com mais de uma placa, o endereço geral só sai por uma
				if ip.contains("."):
					para.append(ip.left(ip.rfind(".")) + ".255")
			for a: String in para:
				for p: int in AVISO:
					_boca.set_dest_address(a, p)
					_boca.put_packet(b)
		for id: String in salas.keys():
			if _t - float(salas[id]["t"]) > 3.5:
				salas.erase(id)
				mudou.emit()
	while _ouvido and _ouvido.get_available_packet_count() > 0:
		var b := _ouvido.get_packet()
		var ip := _ouvido.get_packet_ip()
		var j := JSON.new()
		if b.size() > 900 or j.parse(b.get_string_from_utf8()) != OK or not j.data is Dictionary:
			continue
		var m: Dictionary = j.data
		var id := str(m.get("id", "")).left(8)
		if m.get("jogo") != "skyfall" or m.get("v") != versao() or id == _marca_id or (salas.size() > 20 and not salas.has(id)) or not m.get("porta") is float:
			continue
		var s := _sala_limpa(m)
		if s.is_empty():
			continue
		var nova := not salas.has(id)
		salas[id] = s.merged({"ip": ip, "porta": clampi(int(m["porta"]), 1024, 65535), "sinal": str(m.get("sinal", "")).left(16), "t": _t})
		if nova:
			mudou.emit()

# ---------------- lista de salas ----------------
## O que a lista mostra. Com senha, o código vai trancado e só abre com ela.
func _ficha() -> Dictionary:
	return {"id": _marca_id, "nome": gente[0]["nome"], "codigo": codigo if senha == "" else "", "selo": _selo, "n": gente.size(), "mapa": mapa, "trio": trio, "em_jogo": em_jogo}

static func _sala_limpa(m: Dictionary) -> Dictionary:
	var id := str(m.get("id", "")).left(8)
	var nome := SfPerfil.limpar_nome(m.get("nome", ""))
	var c := SfEncontro.achar_codigo(str(m.get("codigo", "")).left(6))
	var selo := str(m.get("selo", "")).left(200)
	if id == "" or nome == "" or (c == "") == (selo == "") or not m.get("n") is float or not SfDados.d["mapas"].has(m.get("mapa")):
		return {}
	return {"id": id, "nome": nome, "codigo": c, "selo": selo, "sinal": "", "n": clampi(int(m["n"]), 1, LUGARES), "max": int(SfDados.d["mapas"][m["mapa"]]["jogadores"]), "mapa": m["mapa"], "trio": m.get("trio") == true, "em_jogo": m.get("em_jogo") == true}

## Salas para mostrar: as da casa primeiro, depois as que ainda dá para entrar já, as mais cheias antes.
func lista() -> Array:
	var o := salas.values()
	for id: String in salas_fora:
		if not salas.has(id):
			o.append(salas_fora[id])
	o.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x := [a.has("ip"), not a["em_jogo"] and a["n"] < a["max"], a["n"]]
		var y := [b.has("ip"), not b["em_jogo"] and b["n"] < b["max"], b["n"]]
		for i in 3:
			if int(x[i]) != int(y[i]):
				return int(x[i]) > int(y[i])
		return a["id"] < b["id"])
	return o

## A tela da lista chama a cada quadro enquanto está aberta.
func listar() -> void:
	if _lista_ate < _t:
		_lista_t = 0.0
	_lista_ate = _t + 1.0

func _mudou_anuncio() -> void:
	if _anuncios < 100:
		_anuncio_t = minf(_anuncio_t, maxf(1.0, _anuncio_ult + 20.0 - _t))

## O mural aceita 250 recados por dia de cada endereço: por isso só avisa mudanças de vez em quando.
func _na_lista(dt: float) -> void:
	_anuncio_t -= dt
	if dono and senha != "" and internet in ["ok", "dificil"] and estado in ["sala", "partida"] and _anuncio_t <= 0.0:
		_anuncio_t = 180.0
		_anuncio_ult = _t
		_anuncios += 1
		_anunciada = true
		_encontro.anunciar(_ficha())
	if _lista_ate < _t:
		return
	_lista_t -= dt
	if _lista_t <= 0.0:
		_lista_t = 12.0
		_encontro.ler_mural(func(v: Variant) -> void:
			lista_ok = "falhou" if v == null else "ok"
			if v != null:
				var novas := {}
				for m: Dictionary in v:
					var id := str(m.get("id", "")).left(8)
					novas.erase(id)
					var s := {} if m.get("fim") == true or id == _marca_id or novas.size() >= 100 else _sala_limpa(m)
					if not s.is_empty() and s["selo"] != "":      # da internet, só sala com senha
						novas[id] = s
				salas_fora = novas
			mudou.emit())
