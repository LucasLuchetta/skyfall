class_name DragonBreath
extends Node3D
## Sopro de fogo realista: jato branco-quente na boca, bolas de fogo que se abrem até o alvo, fuligem, brasas e luz.

const SPEED := 40.0
var _jet: GPUParticles3D
var _fire: GPUParticles3D
var _embers: GPUParticles3D
var _throat: OmniLight3D
var _glow: OmniLight3D
var _t := 0.0
static var _mats := {}

static func _mat(energy: float, stretch: float, smoke: float) -> ShaderMaterial:
	var key := [energy, stretch, smoke]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/fx_fogo_real.gdshader")
		m.set_shader_parameter("tex", load("res://assets/textures/fx/fogo_real.png"))
		m.set_shader_parameter("energy", energy)
		m.set_shader_parameter("stretch", stretch)
		m.set_shader_parameter("smoke", smoke)
		m.render_priority = 7
		_mats[key] = m
	return _mats[key]

func _system(amount: int, life: float, size: float, spread: float, speed: Vector2, mat: Material, grow: Array) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	p.fixed_fps = 60
	p.interpolate = true
	p.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	p.visibility_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.FORWARD
	pm.spread = spread
	pm.initial_velocity_min = speed.x
	pm.initial_velocity_max = speed.y
	pm.gravity = Vector3(0, 3.5, 0)          # calor sobe
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.35
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.scale_min = 0.75
	pm.scale_max = 1.25
	pm.lifetime_randomness = 0.25
	pm.scale_curve = CombatFx._curve(grow)
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = mat
	p.draw_pass_1 = q
	add_child(p)
	return p

func _ready() -> void:
	top_level = true
	_fire = _system(110, 1.05, 12.0, 6.5, Vector2(SPEED * 0.72, SPEED * 1.1), _mat(1.75, 0.0, 0.8), [Vector2(0, 0.12), Vector2(0.35, 0.5), Vector2(1, 1.0)])
	var pm := _fire.process_material as ParticleProcessMaterial
	pm.damping_min = 6.0
	pm.damping_max = 18.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.6
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_influence_min = 0.02
	pm.turbulence_influence_max = 0.09
	_jet = _system(40, 0.42, 4.6, 2.5, Vector2(SPEED * 1.0, SPEED * 1.25), _mat(1.5, 1.5, 0.15), [Vector2(0, 0.3), Vector2(0.5, 0.9), Vector2(1, 1.2)])
	(_jet.process_material as ParticleProcessMaterial).particle_flag_align_y = true
	# brasas
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	em.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	em.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	em.vertex_color_use_as_albedo = true
	em.albedo_texture = CombatFx.soft_tex()
	_embers = _system(90, 1.4, 0.2, 11.0, Vector2(SPEED * 0.45, SPEED * 1.0), em, [Vector2(0, 0.8), Vector2(0.6, 0.6), Vector2(1, 0.0)])
	var ep := _embers.process_material as ParticleProcessMaterial
	ep.color = Color(3.5, 1.5, 0.4)
	ep.damping_min = 8.0
	ep.damping_max = 20.0
	ep.turbulence_enabled = true
	ep.turbulence_noise_strength = 4.0
	ep.turbulence_noise_scale = 2.0
	ep.turbulence_influence_min = 0.1
	ep.turbulence_influence_max = 0.25
	for i in 2:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.48, 0.14)
		l.omni_range = [16.0, 34.0][i]
		l.light_energy = 0.0
		add_child(l)
		if i == 0:
			_throat = l
		else:
			_glow = l

## on: força do sopro; charge: ar puxado (a garganta acende).
func drive(on: float, charge: float, at: Transform3D, dist: float) -> void:
	_t += get_process_delta_time()
	global_transform = at.orthonormalized()
	var blowing := on > 0.55
	_fire.emitting = blowing
	_jet.emitting = blowing
	_embers.emitting = blowing
	var flick := 0.8 + 0.2 * sin(_t * 41.0) * sin(_t * 27.0)
	_throat.light_energy = move_toward(_throat.light_energy, (6.0 * on + 3.5 * charge) * flick, 1.2)
	_glow.light_energy = move_toward(_glow.light_energy, 7.0 * on * flick, 0.7)
	_glow.position = Vector3(0, 1.5, -minf(dist * 0.6, 16.0))
