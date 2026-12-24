class_name WorldBuilder
extends RefCounted
## Céu, luz e neblina; o resto do cenário é de sf_mundo.gd.
## Tudo com malhas simples (placeholders) que podem ser trocadas por arte final depois.

static var _noise_tex: NoiseTexture2D
# referências para o ciclo de luz (TimeOfDay)
static var env: Environment
static var sun: DirectionalLight3D
const CONTRALUZ := 1 << 4
static var contra: DirectionalLight3D
static var sky_mat: ProceduralSkyMaterial
static var cloud_mats: Array[ShaderMaterial] = []
static var storm_mats: Array[ShaderMaterial] = []

## Textura de ruído sem emendas, calculada uma vez e usada pelos shaders de nuvem (muito mais barato que fbm por pixel).
static func noise_texture() -> NoiseTexture2D:
	if _noise_tex == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_octaves = 5
		n.frequency = 0.012
		_noise_tex = NoiseTexture2D.new()
		_noise_tex.width = 512
		_noise_tex.height = 512
		_noise_tex.seamless = true
		_noise_tex.generate_mipmaps = true
		_noise_tex.noise = n
	return _noise_tex
## Neblina volumétrica custa ~15% de fps em GPU integrada; a de altura já dá o efeito. Ligue em PCs fortes.
const VOLUMETRIC_FOG := false

static func build_environment(root: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.18, 0.45, 0.92)
	sm.sky_horizon_color = Color(0.72, 0.82, 0.96)
	sm.ground_horizon_color = Color(0.86, 0.8, 0.92)
	sm.ground_bottom_color = Color(0.62, 0.62, 0.82)
	sm.sun_angle_max = 25.0
	# céu procedural: as cores mudam com o ciclo de luz (dia → pôr do sol → tempestade)
	sky.sky_material = sm
	sky_mat = sm
	sm.sun_curve = 0.08
	sm.sky_curve = 0.12
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.ambient_light_sky_contribution = 0.7
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.12
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.ssao_enabled = true      # meia resolução: assenta mastro no convés, casa na ilha, torre na pedra
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.6
	env.ssao_power = 1.4
	env.ssao_light_affect = 0.25
	# neblina de altura: o fundo some num lilás, as nuvens ganham profundidade
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.72, 0.95)
	env.fog_density = 0.0001
	env.fog_height = -8.0      # o que fica fundo azula aos poucos, não some
	env.fog_height_density = 0.0065
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.15
	# neblina volumétrica (só Forward+; no Mobile é ignorada e fica só a de altura)
	env.volumetric_fog_enabled = VOLUMETRIC_FOG
	env.volumetric_fog_density = 0.0012
	env.volumetric_fog_albedo = Color(0.92, 0.9, 1.0)
	env.volumetric_fog_length = 200.0
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.22
	env.adjustment_contrast = 1.12
	env.adjustment_brightness = 1.02
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	WorldBuilder.env = env

	var sun := DirectionalLight3D.new()
	# fim de tarde: sol mais baixo e dourado; o céu azul preenche as sombras (contraste quente/frio)
	sun.rotation_degrees = Vector3(-38.0, -50.0, 0.0)
	sun.light_color = Color(1.0, 0.9, 0.74)
	sun.light_energy = 1.55
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.directional_shadow_max_distance = 320.0
	sun.light_volumetric_fog_energy = 1.4
	root.add_child(sun)
	WorldBuilder.sun = sun
	# contraluz só dos navios e barcos (camada CONTRALUZ): um fio de luz no contorno descola o casco do fundo
	contra = DirectionalLight3D.new()
	contra.rotation_degrees = Vector3(-24.0, 158.0, 0.0)
	contra.light_color = Color(0.72, 0.88, 1.0)
	contra.light_energy = 1.5
	contra.light_specular = 1.2
	contra.light_cull_mask = CONTRALUZ
	contra.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	root.add_child(contra)
	cloud_mats.clear()
	storm_mats.clear()

# ---------------- ilhas ----------------

