class_name SfTransmissor
extends RefCounted
## No computador de quem hospeda: recebe as ordens dos convidados e conta a eles o que acontece na partida.
## Duas vezes a cada 4 passos vai o estado (posições, sem garantia de entrega); acontecimentos vão com garantia.

enum {ATIROU, SUMIU, ACERTOU, AFUNDOU, FERA, PODER, BAU, ABERTO, EQUIPOU, DESMANCHOU, BATIDA, AVISO, RAIO_AVISO, RAIO, ACABOU, FICHA, MINAS}
const CADA := 2                  ## passos entre dois estados
const ORDEM := 6                 ## bytes de uma ordem
const FOLGA := 3                 ## ordens guardadas acima disto são juntadas: não deixa o atraso crescer

var p: SfPartida
var rede: SfRede
var passo := 0
var _ev: Array = []
var _filas := {}                 ## lugar -> [[número, bytes]]
var _ult := {}                   ## lugar -> última ordem recebida
var _feita := {}                 ## lugar -> última ordem cumprida
var _segue := {}                 ## lugar -> ordem repetida quando falta notícia
var _fichas := {}
var _minas := 0

func _init(partida: SfPartida, r: SfRede) -> void:
	p = partida
	rede = r
	p.atirou.connect(func(b: Dictionary) -> void: _ev.append([ATIROU, b["id"], b["pos"], b["vel"], num(b["de"]), b["estilo"], b["tam"], b["puxa"], b["guia"], num(b["alvo"]), b["ordem"], b["vida"]]))
	p.bala_sumiu.connect(func(b: Dictionary) -> void: _ev.append([SUMIU, b["id"]]))
	p.acertou.connect(func(a: Variant, em: Vector3, dano: float, est: int, de: SfNavio) -> void: _ev.append([ACERTOU, num(a), em, dano, est, num(de)]))
	p.afundou.connect(func(n: SfNavio, por: SfNavio) -> void: _ev.append([AFUNDOU, num(n), num(por), n.lugar_final]))
	p.fera_caiu.connect(func(f: SfFera, n: SfNavio) -> void: _ev.append([FERA, num(f), num(n)]))
	p.habilidade.connect(func(n: SfNavio, id: String, x: Dictionary) -> void:
		var i := {}
		if x.has("alvo"):
			i["alvo"] = num(x["alvo"])
		if x.has("presos"):
			i["presos"] = (x["presos"] as Array).map(num)
		if x.has("vel"):
			i["vel"] = x["vel"]
		_ev.append([PODER, num(n), id, i]))
	p.bau_novo.connect(func(b: SfBau) -> void: _ev.append([BAU, b]))      # quem cria o baú ainda vai acabar de enchê-lo
	p.bau_aberto.connect(func(b: SfBau, n: SfNavio, s: int, _i: Array) -> void: _ev.append([ABERTO, b.id, num(n), s, b.kit]))
	p.equipou.connect(func(n: SfNavio, it: Dictionary) -> void: _ev.append([EQUIPOU, num(n), _item(it), n.mudou]))
	p.desmanchou.connect(func(n: SfNavio, it: Dictionary, v: int, pior: bool) -> void: _ev.append([DESMANCHOU, num(n), _item(it), v, pior]))
	p.batida.connect(func(n: SfNavio, f: float) -> void: _ev.append([BATIDA, num(n), f]))
	p.aviso.connect(func(s: String, de: SfNavio) -> void: _ev.append([AVISO, s, num(de)]))
	p.raio_aviso.connect(func(em: Vector3) -> void: _ev.append([RAIO_AVISO, em]))
	p.raio_caiu.connect(func(em: Vector3) -> void: _ev.append([RAIO, em]))
	p.acabou.connect(func(e: int) -> void: _ev.append([ACABOU, e, p.navios.map(func(n: SfNavio) -> int: return n.lugar_final)]))
	rede.chegou.connect(_ordens)

static func _item(i: Dictionary) -> Dictionary:
	return {"tipo": i["tipo"], "id": i["id"], "grau": i["grau"]}

## Navio ou fera pelo lugar na lista; 255 é ninguém.
func num(a: Variant) -> int:
	return 255 if a == null else p._todos_l.find(a) & 255

# ---------------- ordens dos convidados ----------------
static func empacotar(o: SfComando, part: SfPartida) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(ORDEM)
	b.encode_s8(0, roundi(clampf(o.frente, -1, 1) * 127))
	b.encode_s8(1, roundi(clampf(o.giro, -1, 1) * 127))
	b.encode_s8(2, roundi(clampf(o.subir, -1, 1) * 127))
	b[3] = int(o.fogo) | int(o.trocar_alvo) << 1 | int(o.h1) << 2 | int(o.h2) << 3 | int(o.kit) << 4 | int(o.pegar) << 5 | int(o.recusar) << 6 | int(o.h3) << 7
	b[4] = maxi(0, ["", "arma", "motor", "casco"].find(o.melhorar))
	b[5] = 255 if o.alvo == null else part._todos_l.find(o.alvo) & 255
	return b

static func abrir(b: PackedByteArray, part: SfPartida) -> SfComando:
	var o := SfComando.new()
	o.frente = clampf(b.decode_s8(0) / 127.0, -1, 1)
	o.giro = clampf(b.decode_s8(1) / 127.0, -1, 1)
	o.subir = clampf(b.decode_s8(2) / 127.0, -1, 1)
	o.fogo = b[3] & 1
	o.trocar_alvo = b[3] & 2
	o.h1 = b[3] & 4
	o.h2 = b[3] & 8
	o.kit = b[3] & 16
	o.pegar = b[3] & 32
	o.recusar = b[3] & 64
	o.h3 = b[3] & 128
	o.melhorar = ["", "arma", "motor", "casco"][b[4] & 3]
	o.alvo = part._todos_l[b[5]] if b[5] < part._todos_l.size() else null
	return o

func _ordens(marca: int, lugar: int, b: PackedByteArray) -> void:
	if marca != SfRede.ORDENS or b.size() < 5 or b.size() != 5 + b[4] * ORDEM:
		return
	var ult := b.decode_u32(0)      # número da mais nova; as anteriores vêm repetidas, caso um pacote se perca
	var fila: Array = _filas.get_or_add(lugar, [])
	for i in b[4]:
		var k: int = ult - b[4] + 1 + i
		if k > int(_ult.get(lugar, 0)) and fila.size() < 40:
			_ult[lugar] = k
			fila.append([k, b.slice(5 + i * ORDEM, 5 + (i + 1) * ORDEM)])

## A ordem deste passo para o navio de um convidado.
func ordem(lugar: int) -> SfComando:
	var fila: Array = _filas.get_or_add(lugar, [])
	if fila.is_empty():      # sem notícia: segue como estava, sem repetir toques
		var b: PackedByteArray = _segue.get(lugar, PackedByteArray([0, 0, 0, 0, 0, 255]))
		return abrir(b, p)
	var x: Array = fila.pop_front()
	var o := abrir(x[1], p)
	if fila.size() > FOLGA:
		x = fila.pop_front()
		var q := abrir(x[1], p)
		for k: String in ["trocar_alvo", "h1", "h2", "h3", "kit", "pegar", "recusar"]:
			q.set(k, q.get(k) or o.get(k))
		q.fogo = q.fogo and o.fogo      # soltar é o tiro: não pode se perder
		if q.melhorar == "":
			q.melhorar = o.melhorar
		o = q
	_feita[lugar] = x[0]
	var s: PackedByteArray = (x[1] as PackedByteArray).duplicate()
	s[3] &= 1
	s[4] = 0
	_segue[lugar] = s
	return o

# ---------------- notícias ----------------
func enviar() -> void:
	passo += 1
	_ver_fichas()
	var ids := rede.ligados()
	if ids.is_empty():
		_ev.clear()
		return
	if not _ev.is_empty():
		for e: Array in _ev:
			if e[0] == BAU and e[1] is SfBau:
				var b: SfBau = e[1]
				e.resize(1)
				e.append_array([b.id, b.pos, b.grau, b.tipo, b.chega])
		var b := var_to_bytes([passo, _ev])
		for id: int in ids:
			rede.mandar(id, SfRede.EVENTOS, b, true)
		_ev = []
	if passo % CADA == 0:
		var c := _comum()
		for id: int in ids:
			rede.mandar(id, SfRede.ESTADO, c + _so_dele(rede.lugar(id)), false)

static func ficha(n: SfNavio) -> Dictionary:
	return {"armas": n.armas, "graus": n.graus, "pecas": n.pecas, "melhorias": n.melhorias, "sucata": n.sucata, "kits": n.kits, "abates": n.abates, "baus": n.baus, "dragoes": n.dragoes, "dano": roundi(n.dano_feito), "oferta": n.oferta, "ofertas": n.ofertas}

func _ver_fichas() -> void:
	for i in p.navios.size():
		var n := p.navios[i]
		if (passo + i) % (6 if n.dono > 0 else 30) != 0 and not p.fim:
			continue
		var f := ficha(n)
		var h := f.duplicate()
		if not n.oferta.is_empty():      # o prazo corre sozinho no convidado
			h["oferta"] = [n.oferta["id"], n.oferta["grau"]]
		var x := h.hash()
		if _fichas.get(i, 0) != x:
			_fichas[i] = x
			_ev.append([FICHA, i, f.duplicate(true)])
	var m := p.minas.map(func(q: Dictionary) -> Array: return [q["id"], q["pos"]])
	if m.hash() != _minas:
		_minas = m.hash()
		_ev.append([MINAS, m])

static func _pos(s: StreamPeerBuffer, v: Vector3) -> void:
	s.put_16(clampi(roundi(v.x * 12.0), -32768, 32767))
	s.put_16(clampi(roundi(v.y * 40.0), -32768, 32767))
	s.put_16(clampi(roundi(v.z * 12.0), -32768, 32767))

static func ler_pos(s: StreamPeerBuffer) -> Vector3:
	return Vector3(s.get_16() / 12.0, s.get_16() / 40.0, s.get_16() / 12.0)

func _comum() -> PackedByteArray:
	var s := StreamPeerBuffer.new()
	s.put_u32(passo)
	for x: float in [p.t, p.olho.x, p.olho.y, p.olho_raio, p.prox_olho.x, p.prox_olho.y, p.fase_t, p.chao, p.teto]:
		s.put_float(x)
	s.put_u8(p.fase | int(p.fechando) << 7)
	for n in p.navios:
		s.put_u8(int(n.vivo) | int(n.lento_t > 0.0) << 1 | int(n.impulso_t > 0.0) << 2 | int(n.escudo > 0.0) << 3 | int(n.guarda_t > 0.0) << 4 | int(n.oculto_t > 0.0) << 5 | int(n.fora_combate < 2.0) << 6)
		_pos(s, n.pos)
		for x: float in [n.vel.x, n.vel.y, n.vel.z, n.andar]:
			s.put_16(clampi(roundi(x * 150.0), -32768, 32767))
		s.put_16(roundi(wrapf(n.rumo, -PI, PI) / PI * 32000.0))
		s.put_8(roundi(clampf(n.giro / maxf(n.giro_max, 0.01), -1, 1) * 127.0))
		s.put_u16(clampi(ceili(n.casco), 0, 65535))
		s.put_u8(num(n.alvo))
	for f in p.feras:
		s.put_u8(int(f.vivo))
		_pos(s, f.pos)
		s.put_16(roundi(wrapf(f.rumo, -PI, PI) / PI * 32000.0))
		s.put_u16(clampi(ceili(f.casco), 0, 65535))
		s.put_u8(num(f.alvo))
		s.put_u8(clampi(roundi(f.espera * 20.0), 0, 255))
	return s.data_array

const MEUS := ["andar", "giro", "subir", "rumo", "lento", "lento_t", "impulso", "impulso_t", "escudo", "escudo_t", "guarda_t", "oculto_t", "batida_t", "kit_t", "carga", "firme_t", "saque_t", "fora_combate", "casco", "especial", "rajada_t"]
const ESPERAS := ["bombordo", "estibordo", "proa", "h1", "h2"]
## O navio do próprio convidado vai inteiro: ele refaz a conta a partir daqui.
func _so_dele(lugar: int) -> PackedByteArray:
	var s := StreamPeerBuffer.new()
	s.put_u32(int(_feita.get(lugar, 0)))
	var n: SfNavio = null
	for m in p.navios:
		if m.dono == lugar:
			n = m
	for v: Vector3 in [n.pos, n.puxao, n.vento]:
		for k in 3:
			s.put_float(v[k])
	for k: String in MEUS:
		s.put_float(n.get(k))
	for k: String in ESPERAS:
		s.put_float(n.espera[k])
	s.put_u32(n.bau.id if n.bau else 0)
	return s.data_array
