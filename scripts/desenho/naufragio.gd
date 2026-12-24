class_name Naufragio
extends Node3D
## O navio parte ao meio: o convés estala e abre, os mastros tombam, o paiol explode e as duas metades em chamas
## afundam nas nuvens. Peças de assets/models/naufragio.glb (tools/blender/naufragio.py). Só apresentação.
## Fotos: tools/foto_naufragio.tscn

## Medidas no espaço do modelo, iguais às do gerador. mastros: onde quebram; cai: o que se perde ainda voando;
## velas e bandeiras: a que mastro cada uma está presa (-1 = ao casco); sobre: mastro que fica em cima de outro.
## focos: [x, y, z, tamanho] dos fogos do navio ferido. tombo: [eixo do giro, demora para começar] de cada mastro.
const PECAS := {
	"galeao": {"corte": 1.2, "mastros": [Vector3(-2.3, 1.2, 0), Vector3(0.2, 0.9, 0), Vector3(2.7, 1.1, 0)], "cai": 2,
		"velas": [0, 0, 1, 1, 2, 2, 2], "bandeiras": [0, 1, 2], "focos": [[1.5, 0.35, 0.6, 1.25], [-1.2, 0.45, 0.5, 1.45], [3.9, 0.8, 0.3, 1.3]],
		"tombo": [[Vector3(0.75, 0, 0.65), 0.55], [Vector3(1, 0, 0.25), 0.2], [Vector3(-0.55, 0, -0.85), 0.35]]},
	"corveta": {"corte": -0.9, "mastros": [Vector3(0.6, 1.0, 0), Vector3(0.6, 4.0, 0)], "cai": 1, "sobre": {1: 0},
		"velas": [1, 0, 1], "bandeiras": [1], "focos": [[-1.6, 0.35, 0.4, 1.2], [1.9, 0.35, -0.3, 1.35], [-3.4, 0.9, 0.3, 1.1]],
		"tombo": [[Vector3(1, 0, -0.35), 0.45], [Vector3(0.4, 0, 1), 0.15]]},
	"junco": {"corte": -0.8, "mastros": [Vector3(0.35, 0.95, 0), Vector3(3.35, 1.1, 0)], "cai": 1,
		"velas": [0, 0, 0, 0, 0, 1, 1, 1, 1, 1], "bandeiras": [0, 1], "focos": [[-1.3, 0.3, 0.6, 1.25], [2.1, 0.6, 0.4, 1.45], [-3.6, 3.9, 0.6, 1.3]],
		"tombo": [[Vector3(1, 0, 0.4), 0.25], [Vector3(-0.8, 0, -0.6), 0.5]]},
	"fornalha": {"corte": 1.15, "mastros": [Vector3(-2.55, 2.45, 0), Vector3(-1.05, 2.45, 0)], "cai": 1,
		"velas": [], "bandeiras": [-1], "focos": [[-1.0, 2.5, 0.3, 1.5], [3.4, 0.5, 0.4, 1.3], [-4.0, 0.7, 0.3, 1.4]],
		"tombo": [[Vector3(0.9, 0, 0.5), 0.5], [Vector3(-0.8, 0, -0.6), 0.2]]},
	"fantasma": {"corte": 1.6, "mastros": [Vector3(-2.5, 1.3, 0.1), Vector3(0.25, 1.0, -0.1), Vector3(3.0, 1.1, 0.1)], "cai": 2, "verde": true,
		"velas": [0, 1, 1, 2], "bandeiras": [1], "focos": [[-1.2, 0.35, 0.4, 1.3], [1.4, 0.45, 0.2, 1.4], [-3.6, 1.1, -0.3, 1.4]],
		"tombo": [[Vector3(0.8, 0, 0.6), 0.55], [Vector3(-1, 0, 0.2), 0.2], [Vector3(0.6, 0, -0.8), 0.35]]},
	"aurora": {"corte": 1.5, "mastros": [Vector3(0.2, 1.3, 0), Vector3(0.25, 3.9, 1.75)], "cai": 1, "sobre": {1: 0}, "giro": 0,
		"velas": [0, 0, 1, 1], "bandeiras": [], "focos": [[-1.7, 0.4, 0.3, 1.2], [2.1, 0.4, -0.3, 1.3], [-3.8, 1.1, 0.3, 1.2]],
		"tombo": [[Vector3(0.35, 0, 1), 0.4], [Vector3(1, 0, 0.3), 0.15]]},
}

var _fx: CombatFx
var _t := 0.0
var _base: Transform3D
var _vel: Vector3
var _corte_x := 0.0           ## x do rasgo no modelo
var _k := 1.0                 ## escala do navio
var _lados: Array = []        ## [nó, lado]: metades, com o pivô no rasgo
var _mastros: Array = []      ## [nó, eixo, atraso, base]
var _panos: Array[ShaderMaterial] = []
var _pecas: Array[MeshInstance3D] = []
var _fogo: Array[GPUParticles3D] = []
var _luz: OmniLight3D
var _marcos := {}

static func comeca(v: ShipView, fx: CombatFx) -> void:
	var n := Naufragio.new()
	n._fx = fx
	n._monta(v)
	fx.add_child(n)
	n._estala()

## Mastro solto com velas e bandeira; a origem fica na quebra.
static func mastro(v: ShipView, i: int, queima: float, panos: Array[ShaderMaterial] = []) -> Node3D:
	var p: Dictionary = PECAS[v.state.hero]
	var pe: Vector3 = p["mastros"][i]
	var n := Node3D.new()
	n.position = pe
	var c := AssetKit.instance("naufragio", "%s_mastro%d" % [v.state.hero, i], n, -pe, v.state.team, AssetKit.NAUFRAGIO)
	c.set_instance_shader_parameter("dano", 0.6)
	for k in v._panos.size():
		if p["velas"][k] == i:
			var s := MeshInstance3D.new()
			s.mesh = v._panos[k].mesh
			s.position = -pe
			var m := v._sails[k].duplicate() as ShaderMaterial
			m.set_shader_parameter("queima", queima)
			m.set_shader_parameter("billow", 0.35)
			m.set_shader_parameter("flutter", 0.22)
			s.material_override = m
			panos.append(m)
			n.add_child(s)
	for k in v._flags.size():
		if p["bandeiras"][k] == i:
			var b := v._flags[k].duplicate() as Node3D
			b.visible = true
			b.position -= pe
			n.add_child(b)
	if p.get("giro", -1) == i:      # o cristal da Aurora vai junto com o anel
		for g in v._spin:
			var q := g.duplicate() as Node3D
			q.position -= pe
			n.add_child(q)
	return n

func _monta(v: ShipView) -> void:
	var p: Dictionary = PECAS[v.state.hero]
	var hero := v.state.hero
	var x: float = p["corte"]
	_base = v.transform
	_corte_x = x
	_k = v.scale.x
	_vel = v.vel * 0.55
	for lado: int in [-1, 1]:
		var n := Node3D.new()
		add_child(n)
		_lados.append([n, lado])
		var c := AssetKit.instance("naufragio", hero + ("_popa" if lado < 0 else "_proa"), n, Vector3(-x, 0, 0), v.state.team, AssetKit.NAUFRAGIO)
		c.set_instance_shader_parameter("corte", Vector2(x, lado))
		_pecas.append(c)
		var f := _fx.chama(2.0, 20, 0.8, p.has("verde"))      # fogo na boca do rasgo
		f.position = Vector3(lado * 0.3, 0.1, 0)
		n.add_child(f)
		var s := _fx.fumaca(Color(0.17, 0.15, 0.18, 0.6), 44, 3.5, 2.4, 6.5, 4.0)
		s.position = Vector3(lado * 1.2, 1.6, 0)
		n.add_child(s)
		var d := _fx.chama(1.6, 14, 0.7, p.has("verde"))      # fogo no convés
		d.position = Vector3(lado * 2.7, 0.5, 0.3)
		n.add_child(d)
		_fogo.append_array([f, s, d])
	for fin in v._fins:
		var q := fin.duplicate() as MeshInstance3D
		var no: Node3D = _lados[0 if fin.position.x < x else 1][0]
		no.add_child(q)
		q.position.x -= x
		_pecas.append(q)
	for k in v._flags.size():      # bandeira de popa, presa ao casco
		if p["bandeiras"][k] < 0:
			var bd := v._flags[k].duplicate() as Node3D
			(_lados[0 if bd.position.x < x else 1][0] as Node3D).add_child(bd)
			bd.position.x -= x
	var nos := {}
	var sobre: Dictionary = p.get("sobre", {})
	for i in (p["mastros"] as Array).size():
		if v.dano.sem_mastro and i == p["cai"]:
			continue
		var m := mastro(v, i, 0.35, _panos)
		nos[i] = m
		if sobre.has(i):      # preso ao de baixo: tomba junto com ele e ainda dobra sozinho
			m.position -= p["mastros"][sobre[i]]
			(nos[sobre[i]] as Node3D).add_child(m)
		else:
			var no: Node3D = _lados[0 if m.position.x < x else 1][0]
			m.position.x -= x
			no.add_child(m)
		var tb: Array = p["tombo"][i]
		_mastros.append([m, (tb[0] as Vector3).normalized(), tb[1], m.position])
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.52, 0.18)
	_luz.omni_range = 20.0
	add_child(_luz)
	_posa(0.0)

func _estala() -> void:
	var at := _meio()
	_fx.star(at, CombatFx.FIRE, 19.0, 0.2)
	_fx.ring(at, CombatFx.FIRE, 14.0, 0.45, Vector3.UP)
	_fx.debris(at, Color(0.55, 0.36, 0.22), 34, 1.5)
	_fx.puffs(at, 1, Color.WHITE, 7, 12.0, 0.6, 3.2)
	_fx.sparks(at, Color(1.0, 0.72, 0.3), 26, 38.0)

func _meio() -> Vector3:
	return ((_lados[0][0] as Node3D).position + (_lados[1][0] as Node3D).position) * 0.5

## Queda: quase parada enquanto o casco racha, depois cada vez mais rápida.
func _queda(t: float) -> float:
	var c := maxf(0.0, t - 0.55)
	return 0.5 * minf(t, 0.55) + 2.3 * c * c

func _posa(t: float) -> void:
	var abre := smoothstep(0.0, 0.35, t) * 0.13 + ease(clampf((t - 0.3) / 2.5, 0.0, 1.0), 1.7) * 1.02      # radianos
	var anda := _vel * (1.0 - exp(-1.1 * t)) / 1.1
	for l: Array in _lados:
		var n: Node3D = l[0]
		var lado: float = l[1]
		var giro := Basis(Vector3.BACK, -lado * abre * (1.12 if lado > 0 else 0.92)) * Basis(Vector3.RIGHT, lado * 0.42 * smoothstep(0.4, 3.2, t))
		var afasta := lado * (0.45 * smoothstep(0.0, 0.3, t) + 3.4 * smoothstep(0.35, 2.6, t))
		var o := _base * Vector3(_corte_x, 0, 0) + _base.basis.orthonormalized() * Vector3(afasta * _k, 0, 0)
		var treme := Vector3(sin(t * 61.0), sin(t * 47.0), sin(t * 53.0)) * 0.14 * smoothstep(0.55, 0.0, t)
		n.transform = Transform3D(_base.basis * giro, o + anda + treme + Vector3.DOWN * _queda(maxf(0.0, t - (0.0 if lado > 0 else 0.18))))
	for m: Array in _mastros:
		var u := clampf((t - float(m[2])) / 1.15, 0.0, 1.0)
		var solto := maxf(0.0, t - float(m[2]) - 1.0)      # cai da borda depois de tombar
		var eixo: Vector3 = m[1]
		(m[0] as Node3D).transform = Transform3D(Basis(eixo, 1.6 * ease(u, 2.6) + solto * 0.45), (m[3] as Vector3) + eixo.cross(Vector3.UP) * solto * 1.4 + Vector3.UP * minf(solto, 0.5) * 0.6)

func _quando(nome: String, passou: bool, o_que: Callable) -> void:
	if passou and not _marcos.has(nome):
		_marcos[nome] = true
		o_que.call()

func _process(dt: float) -> void:
	_t += dt
	_posa(_t)
	var popa: Node3D = _lados[0][0]
	var proa: Node3D = _lados[1][0]
	var marca := lerpf(0.75, 1.0, smoothstep(0.0, 1.5, _t))
	for p in _pecas:
		p.set_instance_shader_parameter("dano", marca)
	for m in _panos:
		m.set_shader_parameter("queima", lerpf(0.35, 1.0, smoothstep(0.2, 3.0, _t)))
	_luz.position = _meio() + Vector3(0, 2, 0)
	_luz.light_energy = (3.2 + 0.9 * sin(_t * 23.0) + 0.7 * sin(_t * 37.0)) * smoothstep(5.0, 3.4, _t)
	for f in _fogo:      # o rasgo aparece primeiro; o fogo toma conta depois
		f.amount_ratio = lerpf(0.25, 1.0, smoothstep(0.7, 1.6, _t))
	_quando("paiol", _t > 0.85, func() -> void:      # a pólvora explode na metade de trás
		var at := popa.to_global(Vector3(-1.6, -0.4, 0))
		_fx.explosion(at, 0.85, true, true))
	_quando("proa", _t > 1.5, func() -> void:
		var at := proa.to_global(Vector3(1.4, 0.2, 0))
		_fx.star(at, CombatFx.FIRE, 12.0, 0.16)
		_fx.puffs(at, 1, Color.WHITE, 6, 8.0, 0.6, 2.4)
		_fx.debris(at, Color(0.55, 0.36, 0.22), 12, 1.0))
	for i in 2:      # as nuvens engolem cada metade
		var n: Node3D = _lados[i][0]
		_quando("nuvem%d" % i, n.global_position.y < ShipView.CLOUD_TOP - 1.0, func() -> void:
			var at := Vector3(n.global_position.x, ShipView.CLOUD_TOP + 0.5, n.global_position.z)
			_fx._fire_once(_fx.fumaca(Color(0.95, 0.96, 1.0, 0.75), 22, 7.0, 2.6, 10.0, 0.3, true, true), at, Vector3.UP, 2.6)
			_fx.ring(at, Color(0.95, 0.97, 1.0), 10.0, 0.6, Vector3.UP)
			_fogo[i * 3].emitting = false
			_fogo[i * 3 + 1].emitting = false      # a fumaça não brota de dentro da nuvem
			_fogo[i * 3 + 2].emitting = false)
	_quando("fundo", _meio().y < ShipView.CLOUD_TOP - 11.0, func() -> void:      # último clarão, já dentro da nuvem
		var at := Vector3(_meio().x, ShipView.CLOUD_TOP + 0.8, _meio().z)
		_fx._flash(at, CombatFx.FIRE, 9.0, 0.7)
		_fx._fire_once(_fx.fumaca(Color(1.0, 0.84, 0.7, 0.6), 10, 4.0, 2.0, 8.0, 0.4, true, true), at, Vector3.UP, 2.0)
		for f in _fogo:
			f.emitting = false)
	if _t > 6.0 or _meio().y < -45.0:
		queue_free()
