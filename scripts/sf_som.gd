class_name SfSom
extends Node3D
## Sons do Skyfall (tools/sons.py). Só ouve os sinais da partida. N liga e desliga.

const DIR := "res://assets/sons/%s.wav"
static var mudo := false
var jogo: Node3D
var _vozes: Array[AudioStreamPlayer3D] = []
var _i := 0
var _guarda: Array = []
var _vento: AudioStreamPlayer
var _temp: AudioStreamPlayer
var _raio := 6.0

func montar(j: Node3D) -> void:
	_eu = self
	jogo = j
	for k in 22:
		var a := AudioStreamPlayer3D.new()
		a.unit_size = 45.0
		a.max_distance = 700.0
		a.attenuation_filter_cutoff_hz = 3500.0      # longe, chega abafado
		add_child(a)
		_vozes.append(a)
	for f in ["canhao0", "canhao1", "canhao2", "impacto0", "impacto1", "impacto2", "explosao", "foguete", "bau", "melhoria", "acerto", "trovao0", "trovao1", "tambor", "queda", "trombeta"]:
		_guarda.append(load(DIR % f))      # na memória desde já
	_vento = _laco("vento")
	_temp = _laco("tempestade")
	mudar(mudo)
	(jogo.mundo as SfMundo).relampago.connect(func(onde: Vector3) -> void:
		var cam := get_viewport().get_camera_3d()
		var q := cam.position.distance_to(onde) if cam else 400.0
		get_tree().create_timer(clampf(q / 700.0, 0.05, 1.4)).timeout.connect(func() -> void: tocar("trovao%d" % (randi() % 2), lerpf(-7.0, -21.0, clampf(q / 1100.0, 0.0, 1.0)), randf_range(0.75, 1.05))))
	var p: SfPartida = jogo.p
	var eu: SfNavio = jogo.eu
	p.atirou.connect(func(b: Dictionary) -> void:
		if b.get("ordem", 0) < 4:
			em("foguete" if b["estilo"] == 2 else "canhao%d" % (int(b["id"]) % 3), b["pos"], -1.0 if b["de"] == eu else -5.0, randf_range(0.88, 1.14) * (0.72 if float(b["tam"]) > 1.4 else 1.0)))
	p.acertou.connect(func(a: Variant, onde: Vector3, _d: float, _e: int, de: SfNavio) -> void:
		em("impacto%d" % (randi() % 3), onde, 1.0 if a == eu else -4.0, randf_range(0.85, 1.15))
		if de == eu and a != null:
			tocar("acerto", -13.0, randf_range(0.95, 1.05)))
	p.afundou.connect(func(n: SfNavio, _por: SfNavio) -> void: em("explosao", n.pos, 7.0, randf_range(0.9, 1.05)))
	p.fera_caiu.connect(func(f: SfFera, _n: SfNavio) -> void: em("explosao", f.pos, 2.0, 1.2))
	p.raio_caiu.connect(func(o: Vector3) -> void: em("trovao0", o, 6.0))
	p.batida.connect(func(n: SfNavio, _f: float) -> void: em("impacto0", n.pos, 3.0, 0.6))
	p.bau_aberto.connect(func(_b: SfBau, n: SfNavio, _s: int, _i2: Array) -> void:
		if n == eu:
			tocar("bau", -6.0))
	p.habilidade.connect(func(n: SfNavio, id: String, _x: Dictionary) -> void:
		if n == eu and id == "perfeito":
			tocar("tambor", -7.0, 1.5)
		match id:
			"dragao_fogo": em("trovao1", n.pos, 5.0, 0.7)
			"correntes", "arpeu": em("impacto0", n.pos, 4.0, 0.7)
			"escudo_estouro": em("trovao0", n.pos, 4.0, 1.2)
			"rajada", "escudo_frota": em("tambor", n.pos, 2.0, 0.8)
		if n == eu and id == "melhoria":
			tocar("melhoria", -7.0))
	p.aviso.connect(func(_s: String, de: SfNavio) -> void:
		if de == null:
			tocar("trombeta", -8.0, 0.75)
			tocar("trovao1", -3.0))

func _laco(nome: String) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	var s := (load(DIR % nome) as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = s.data.size() / 2
	a.stream = s
	a.volume_db = -60.0
	add_child(a)
	a.play()
	return a

static var _eu: SfSom
static func pronto() -> void:
	if is_instance_valid(_eu):
		_eu.tocar("melhoria", -6.0, 1.3)

static func mudar(m: bool) -> void:
	mudo = m
	AudioServer.set_bus_mute(0, m)

func em(nome: String, onde: Vector3, db: float = 0.0, tom: float = 1.0) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and cam.position.distance_to(onde) > 650.0:
		return
	var a := _vozes[_i]
	_i = (_i + 1) % _vozes.size()
	a.stream = load(DIR % nome)
	a.position = onde
	a.volume_db = db
	a.pitch_scale = tom
	a.play()

## Som sem lugar: interface e abertura.
func tocar(nome: String, db: float = 0.0, tom: float = 1.0) -> void:
	var a := AudioStreamPlayer.new()
	a.stream = load(DIR % nome)
	a.volume_db = db
	a.pitch_scale = tom
	add_child(a)
	a.finished.connect(a.queue_free)
	a.play()

func _process(dt: float) -> void:
	var n: SfNavio = jogo.visto
	var p: SfPartida = jogo.p
	var v := clampf(n.vel.length() / 40.0, 0.0, 1.3)
	if jogo.abertura:
		v = 0.45
	_vento.volume_db = lerpf(_vento.volume_db, linear_to_db(0.03 + 0.13 * v * v), 1.0 - exp(-3.0 * dt))
	_vento.pitch_scale = lerpf(_vento.pitch_scale, 0.9 + 0.12 * v, 1.0 - exp(-2.0 * dt))
	var perto := 1.0 - clampf((p.olho_raio - Vector2(n.pos.x, n.pos.z).distance_to(p.olho)) / 320.0, 0.0, 1.0) if p.fase > 0 or p.fechando else 0.0
	_temp.volume_db = lerpf(_temp.volume_db, linear_to_db(0.002 + 0.75 * perto), 1.0 - exp(-2.0 * dt))
	_raio -= dt * (0.25 + perto * 1.6) * (0.0 if p.fechando else 1.0)      # fechando, o trovão acompanha o relâmpago que se vê
	if _raio <= 0.0 and (p.fase > 0 or p.fechando):
		_raio = randf_range(4.0, 9.0)
		tocar("trovao%d" % (randi() % 2), -20.0 + 15.0 * perto, randf_range(0.8, 1.1))
