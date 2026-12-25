class_name Fagulhas
extends CPUParticles3D
## Partículas dos efeitos curtos. Aceita os mesmos ajustes de GPUParticles3D, mas quem calcula é a CPU: cada sistema na placa
## cobra um preço fixo de preparo, e uma briga tem mais de cem sistemas de dez a vinte partículas (55 ms contra 20 por quadro).
## Sistemas poucos e grandes (chuva, vento) continuam em GPUParticles3D.

var _falta := false
var _volta := false      ## saiu da reserva: recomeça ao entrar na cena
var _escala := Vector2.ONE
var draw_pass_1: Mesh:
	set(m): mesh = m
	get: return mesh
var process_material: ParticleProcessMaterial:
	set(pm):
		process_material = pm
		_falta = true
		if is_inside_tree():
			_copiar()
## Menos fogo ou fumaça: diminui o tamanho, sem recomeçar a emissão.
var amount_ratio := 1.0:
	set(k):
		amount_ratio = k
		var e := lerpf(0.5, 1.0, k)
		scale_amount_min = _escala.x * e
		scale_amount_max = _escala.y * e

## Volta da reserva como se fosse novo (menos a quantidade, que é o que custa trocar).
func zerar() -> void:
	transform = Transform3D.IDENTITY
	visible = true
	one_shot = false
	explosiveness = 0.0
	randomness = 0.0
	lifetime = 1.0
	local_coords = false
	amount_ratio = 1.0
	_volta = true

func _enter_tree() -> void:
	if _falta:
		_copiar()
	if _volta:
		_volta = false
		restart()

func _copiar() -> void:
	_falta = false
	var pm := process_material
	direction = pm.direction
	spread = pm.spread
	flatness = pm.flatness
	gravity = pm.gravity
	initial_velocity_min = pm.initial_velocity_min
	initial_velocity_max = pm.initial_velocity_max
	damping_min = pm.damping_min
	damping_max = pm.damping_max
	emission_shape = int(pm.emission_shape) as CPUParticles3D.EmissionShape      # as quatro primeiras formas têm o mesmo número
	emission_sphere_radius = pm.emission_sphere_radius
	emission_box_extents = pm.emission_box_extents
	angle_min = pm.angle_min
	angle_max = pm.angle_max
	angular_velocity_min = pm.angular_velocity_min
	angular_velocity_max = pm.angular_velocity_max
	anim_offset_min = pm.anim_offset_min
	anim_offset_max = pm.anim_offset_max
	lifetime_randomness = pm.lifetime_randomness
	particle_flag_align_y = pm.particle_flag_align_y
	color = pm.color
	_escala = Vector2(pm.scale_min, pm.scale_max)
	amount_ratio = amount_ratio
	scale_amount_curve = (pm.scale_curve as CurveTexture).curve if pm.scale_curve else null
	color_ramp = (pm.color_ramp as GradientTexture1D).gradient if pm.color_ramp else null
	color_initial_ramp = (pm.color_initial_ramp as GradientTexture1D).gradient if pm.color_initial_ramp else null
