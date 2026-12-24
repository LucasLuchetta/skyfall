class_name SfEncontro
extends Node
## Ponto de encontro: os dois computadores só trocam endereços por aqui e depois se falam direto, sem servidor no meio.
## Usa um quadro de recados público (ntfy). O assunto e a senha saem do código da sala: quem não tem o código não lê.

signal chegou(m: Dictionary)

const QUADRO := "ntfy.sh"
const STUN := [["stun.l.google.com", 19302], ["stun.cloudflare.com", 3478]]      ## dizem com que endereço apareço na internet
const LETRAS := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"      ## sem as que se confundem (I, L, O, 0, 1)

var ligado := false              ## ouvindo o quadro
var _http := HTTPClient.new()
var _assunto := ""
var _chave := PackedByteArray()
var _resto := PackedByteArray()
var _pedi := false
var _espera := 0.0
var _t := 0.0

static func novo_codigo() -> String:
	var b := Crypto.new().generate_random_bytes(6)
	var o := ""
	for x in b:
		o += LETRAS[x % LETRAS.length()]
	return o

## Acha o código no meio de qualquer texto colado ("Entre com o código K7F-2MX").
static func achar_codigo(s: String) -> String:
	var r := RegEx.create_from_string("(?:^|[^A-Z0-9])([%s]{3})[- ]?([%s]{3})(?:$|[^A-Z0-9])" % [LETRAS, LETRAS])
	var limpo := s.strip_edges().to_upper()
	var com_traco := RegEx.create_from_string("(?:^|[^A-Z0-9])([%s]{3})-([%s]{3})(?:$|[^A-Z0-9])" % [LETRAS, LETRAS]).search(limpo)
	var m := com_traco if com_traco else (r.search(limpo) if limpo.length() <= 8 else null)
	return m.get_string(1) + m.get_string(2) if m else ""

static func bonito(codigo: String) -> String:
	return codigo.left(3) + "-" + codigo.right(3)

func abrir(codigo: String) -> void:
	_assunto = "sf" + ("skyfall/assunto/" + codigo).sha256_text().left(40)
	_chave = ("skyfall/chave/" + codigo).sha256_buffer()
	_espera = 0.0

func fechar() -> void:
	_assunto = ""
	ligado = false
	_http.close()

func dizer(m: Dictionary) -> void:
	if _assunto == "" or not is_inside_tree():
		return
	var q := HTTPRequest.new()
	q.timeout = 8.0
	add_child(q)
	q.request_completed.connect(func(_r: int, _c: int, _h: PackedStringArray, _b: PackedByteArray) -> void: q.queue_free())
	if q.request("https://%s/%s" % [QUADRO, _assunto], ["Cache: no", "Firebase: no", "User-Agent: jogo"], HTTPClient.METHOD_POST, trancar(_chave, m)) != OK:
		q.queue_free()

static func trancar(chave: PackedByteArray, m: Dictionary) -> String:
	var b := JSON.stringify(m).to_utf8_buffer()
	var falta := 16 - b.size() % 16
	for i in falta:
		b.append(falta)
	var iv := Crypto.new().generate_random_bytes(16)
	var a := AESContext.new()
	a.start(AESContext.MODE_CBC_ENCRYPT, chave, iv)
	return Marshalls.raw_to_base64(iv + a.update(b))

static func destrancar(chave: PackedByteArray, s: String) -> Dictionary:
	var b := Marshalls.base64_to_raw(s)
	if b.size() < 32 or b.size() > 4096 or b.size() % 16 != 0:
		return {}
	var a := AESContext.new()
	a.start(AESContext.MODE_CBC_DECRYPT, chave, b.slice(0, 16))
	var c := a.update(b.slice(16))
	var falta := c[-1]
	if falta < 1 or falta > 16 or c[0] != 0x7B or c[1] != 0x22:      # chave errada
		return {}
	var j := JSON.new()
	if j.parse(c.slice(0, c.size() - falta).get_string_from_utf8()) != OK or not j.data is Dictionary:
		return {}
	return j.data

# ---------------- lista de salas ----------------
## Mural onde quem hospeda anuncia a sala. Cada versão do jogo tem o seu, para só aparecer sala em que dá para entrar.
static func _mural() -> String:
	return "sfsalas" + ("skyfall/salas/" + SfRede.versao()).sha256_text().left(33)

static func _chave_mural() -> PackedByteArray:
	return ("skyfall/salas/" + SfRede.versao()).sha256_buffer()

## Senha de sala: conta demorada de propósito, para atrapalhar quem tenta adivinhar por força bruta.
static func chave_senha(senha: String, id: String) -> PackedByteArray:
	var b := ("skyfall/senha/%s/%s" % [id, senha]).to_utf8_buffer()
	for i in 20000:
		var h := HashingContext.new()
		h.start(HashingContext.HASH_SHA256)
		h.update(b)
		b = h.finish()
	return b

func anunciar(m: Dictionary) -> void:
	var q := HTTPRequest.new()
	q.timeout = 8.0
	add_child(q)
	q.request_completed.connect(func(_r: int, _c: int, _h: PackedStringArray, _b: PackedByteArray) -> void: q.queue_free())
	if q.request("https://%s/%s" % [QUADRO, _mural()], ["Firebase: no", "User-Agent: jogo"], HTTPClient.METHOD_POST, trancar(_chave_mural(), m)) != OK:
		q.queue_free()

## Fechando o jogo: espera até um segundo e meio para o anúncio sair.
static func anunciar_ja(m: Dictionary) -> void:
	var h := HTTPClient.new()
	var fim := Time.get_ticks_msec() + 1500
	var foi := false
	h.connect_to_host(QUADRO, 443, TLSOptions.client())
	while Time.get_ticks_msec() < fim:
		h.poll()
		if h.get_status() == HTTPClient.STATUS_CONNECTED and not foi:
			foi = true
			h.request(HTTPClient.METHOD_POST, "/" + _mural(), ["Firebase: no", "User-Agent: jogo"], trancar(_chave_mural(), m))
		elif h.get_status() == HTTPClient.STATUS_BODY or (h.get_status() != HTTPClient.STATUS_CONNECTING and h.get_status() != HTTPClient.STATUS_RESOLVING and h.get_status() != HTTPClient.STATUS_REQUESTING):
			break
		OS.delay_msec(10)
	h.close()

## Chama `depois` com os anúncios recentes, do mais antigo ao mais novo, ou com null se não deu para ler.
func ler_mural(depois: Callable) -> void:
	var q := HTTPRequest.new()
	q.timeout = 8.0
	q.body_size_limit = 1 << 20
	add_child(q)
	q.request_completed.connect(func(r: int, c: int, _h: PackedStringArray, b: PackedByteArray) -> void:
		q.queue_free()
		if r != HTTPRequest.RESULT_SUCCESS or c != 200:
			depois.call(null)
			return
		var o := []
		for l: String in b.get_string_from_utf8().split("\n", false):
			var j := JSON.new()
			if j.parse(l) == OK and j.data is Dictionary and j.data.get("event") == "message":
				var m := destrancar(_chave_mural(), str(j.data.get("message", "")))
				if not m.is_empty():
					o.append(m)
		depois.call(o))
	if q.request("https://%s/%s/json?poll=1&since=7m" % [QUADRO, _mural()], ["User-Agent: jogo"]) != OK:
		q.queue_free()
		depois.call(null)

func _process(dt: float) -> void:
	if _assunto == "":
		return
	_http.poll()
	match _http.get_status():
		HTTPClient.STATUS_DISCONNECTED:
			ligado = false
			_pedi = false
			_espera -= dt
			if _espera <= 0.0:
				_espera = 4.0
				_http.connect_to_host(QUADRO, 443, TLSOptions.client())
		HTTPClient.STATUS_CONNECTED:
			if _pedi:      # a resposta acabou: liga de novo
				_http.close()
				return
			_pedi = true
			_t = 0.0
			_resto.clear()
			_http.request(HTTPClient.METHOD_GET, "/%s/json" % _assunto, ["User-Agent: jogo"])
		HTTPClient.STATUS_BODY:
			ligado = _http.get_response_code() == 200
			_t += dt
			var b := _http.read_response_body_chunk()
			if not b.is_empty():
				_t = 0.0
				_resto.append_array(b)
				_linhas()
			elif _t > 100.0 or not ligado:      # o quadro dá sinal de vida a cada 45 s
				_http.close()
		HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_REQUESTING:
			pass
		_:
			_http.close()

func _linhas() -> void:
	var em := _resto.find(10)
	while em >= 0:
		var j := JSON.new()
		if j.parse(_resto.slice(0, em).get_string_from_utf8()) == OK and j.data is Dictionary and j.data.get("event") == "message":
			var m := destrancar(_chave, str(j.data.get("message", "")))
			if not m.is_empty():
				chegou.emit(m)
		_resto = _resto.slice(em + 1)
		em = _resto.find(10)
	if _resto.size() > 16000:
		_resto.clear()

# ---------------- endereços ----------------
## Pergunta a dois servidores com que endereço e porta apareço. Demora: chamar fora do quadro.
## {fora: [ip, porta] ou [], dificil: a internet daqui muda a porta conforme o destino, porta: a local}
static func espiar(porta: int) -> Dictionary:
	var u := PacketPeerUDP.new()
	var usada := 0
	for k in 40:
		var tenta := porta + k
		if u.bind(tenta, "*") == OK:
			usada = tenta
			break
	if usada == 0:
		return {"porta": 0, "fora": [], "dificil": false}
	var vistos := []
	for s: Array in STUN:
		var ip := IP.resolve_hostname(s[0], IP.TYPE_IPV4)
		if ip == "":
			continue
		for tenta in 2:
			var q := pergunta()
			u.set_dest_address(ip, s[1])
			u.put_packet(q)
			var fim := Time.get_ticks_msec() + 700
			var achou := []
			while Time.get_ticks_msec() < fim and achou.is_empty():
				if u.get_available_packet_count() > 0:
					achou = _resposta(u.get_packet(), q)
				else:
					OS.delay_msec(10)
			if not achou.is_empty():
				vistos.append(achou)
				break
	u.close()
	return {"porta": usada, "fora": vistos[0] if vistos.size() > 0 else [], "dificil": vistos.size() > 1 and vistos[0] != vistos[1]}

## Pedido STUN (RFC 5389). Também serve para manter a passagem do roteador aberta.
static func pergunta() -> PackedByteArray:
	var b := PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42])
	b.append_array(Crypto.new().generate_random_bytes(12))
	return b

static func _resposta(b: PackedByteArray, q: PackedByteArray) -> Array:
	if b.size() < 20 or b[0] != 1 or b[1] != 1 or b.slice(4, 20) != q.slice(4, 20):
		return []
	var i := 20
	while i + 4 <= b.size():
		var tipo := b[i] << 8 | b[i + 1]
		var tam := b[i + 2] << 8 | b[i + 3]
		if tipo == 0x0020 and tam >= 8 and i + 12 <= b.size() and b[i + 5] == 1:
			return ["%d.%d.%d.%d" % [b[i + 8] ^ 0x21, b[i + 9] ^ 0x12, b[i + 10] ^ 0xA4, b[i + 11] ^ 0x42], (b[i + 6] << 8 | b[i + 7]) ^ 0x2112]
		i += 4 + (tam + 3) / 4 * 4
	return []

## Endereços deste computador que podem servir: rede da casa, VPN e IPv6.
static func daqui() -> Array:
	var o := []
	var v6 := 0
	for a: String in IP.get_local_addresses():
		if a.contains(":"):
			if (a.begins_with("2") or a.begins_with("3")) and v6 < 2:
				v6 += 1
				o.append(a)
		elif not a.begins_with("127.") and not a.begins_with("169.254."):
			o.append(a)
	return o.slice(0, 7)
