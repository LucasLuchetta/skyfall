class_name AssetKit
extends RefCounted
## Modelos feitos no Blender (tools/blender/*.py). Os GLB trazem só forma, cor e oclusão por vértice;
## o material de cada superfície é criado aqui pelo NOME, com textura CC0 e a cor do time.

const TEAM := [Color(0.05, 0.6, 0.66), Color(0.8, 0.13, 0.11), Color(0.9, 0.6, 0.2)]
const GLOW := [Color(0.25, 0.85, 1.0), Color(1.0, 0.3, 0.22), Color(1.0, 0.7, 0.25)]
static var _meshes: Dictionary = {}   ## "arquivo:nó" → ArrayMesh original
static var _loaded: Dictionary = {}
static var _teamed: Dictionary = {}   ## "arquivo:nó:time:variante" → malha com materiais
static var _mats: Dictionary = {}

static func has(file: String) -> bool:
	return ResourceLoader.exists("res://assets/models/%s.glb" % file)

## Malha pronta de um nó do arquivo. team -1 = sem time; variant troca a cor da telha das casas.
static func mesh(file: String, node: String, team: int = -1, variant: int = 0) -> ArrayMesh:
	var key := "%s:%s:%d:%d" % [file, node, team, variant]
	if _teamed.has(key):
		return _teamed[key]
	if not _loaded.has(file):
		_loaded[file] = true
		var inst: Node = (load("res://assets/models/%s.glb" % file) as PackedScene).instantiate()
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			_meshes["%s:%s" % [file, mi.name]] = mi.mesh
		inst.free()
	var out := (_meshes["%s:%s" % [file, node]] as ArrayMesh).duplicate() as ArrayMesh
	for si in out.get_surface_count():
		out.surface_set_material(si, material(out.surface_get_material(si).resource_name, team, variant))
	_teamed[key] = out
	return out

static func instance(file: String, node: String, parent: Node, pos: Vector3 = Vector3.ZERO, team: int = -1, variant: int = 0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(file, node, team, variant)
	mi.position = pos
	parent.add_child(mi)
	return mi

static func _textured(m: StandardMaterial3D, tex: String, s: float, bump: float = 1.0) -> void:
	var dir := "res://assets/textures/%s/" % tex
	m.albedo_texture = load(dir + "diff.jpg")
	if ResourceLoader.exists(dir + "nor.jpg"):
		m.normal_enabled = true
		m.normal_texture = load(dir + "nor.jpg")
		m.normal_scale = bump
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * s

## Só o relevo da textura, mantendo a cor do material.
static func _relief(m: StandardMaterial3D, tex: String, s: float, bump: float) -> void:
	_textured(m, tex, s, bump)
	m.albedo_texture = null

const NAUFRAGIO := 11         ## igual a NAVIO, com o lado de dentro visível e o rasgo no casco
const NAVIO := 10             ## variante: acabamento dos navios (shaders/navio.gdshader)
## material -> [cor, metal, rugosidade, desgaste, brilho, textura, cor da textura, escala, relevo]
const FINO := {
	"madeira": [Color(1.12, 0.86, 0.66), 0.0, 0.7, 0.5, 0.0, "brown_planks_05", 1.0, 0.5, 0.9],
	"casco": [Color(1.2, 1.06, 0.96), 0.0, 0.55, 0.6, 0.0, "brown_planks_05", 1.0, 0.35, 0.8],
	"laca": [Color(0.4, 0.08, 0.13), 0.0, 0.2, 0.5, 0.0, "brown_planks_05", 0.0, 0.35, 0.4],
	"ouro": [Color(1.0, 0.64, 0.2), 0.8, 0.27, 0.95, 0.06, "beige_wall_001", 0.0, 0.7, 0.35],
	"cobre": [Color(0.9, 0.36, 0.16), 0.75, 0.3, 0.9, 0.03, "beige_wall_001", 0.0, 0.5, 0.35],
	"ferro": [Color(0.27, 0.27, 0.32), 0.75, 0.38, 0.8, 0.0, "beige_wall_001", 0.0, 0.8, 0.6],
	"aco": [Color(0.4, 0.44, 0.55), 0.55, 0.36, 0.9, 0.0, "beige_wall_001", 0.0, 0.5, 0.6],
	"osso": [Color(0.95, 0.88, 0.7), 0.0, 0.6, 1.0, 0.0, "bark_brown_02", 0.0, 0.5, 0.5],
	"marfim": [Color(0.98, 0.95, 0.92), 0.05, 0.3, 0.6, 0.0, "beige_wall_001", 0.0, 0.35, 0.3],
	"jade": [Color(0.1, 0.5, 0.34), 0.1, 0.22, 0.7, 0.05, "beige_wall_001", 0.0, 0.5, 0.2],
	"time": [Color.WHITE, 0.1, 0.36, 0.55, 0.3, "brown_planks_05", 0.0, 0.35, 0.45],
}
static var _duplo: Shader
static var _corte: Shader
static func _fino(name: String, team: int, corte: bool = false) -> ShaderMaterial:
	var f: Array = FINO[name]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/navio.gdshader")
	if name == "time":      # nadadeiras são folhas finas: precisam dos dois lados
		if _duplo == null:
			_duplo = Shader.new()
			_duplo.code = m.shader.code.replace("cull_back", "cull_disabled")
		m.shader = _duplo
	if corte:
		if _corte == null:
			_corte = Shader.new()
			_corte.code = (load("res://shaders/navio.gdshader") as Shader).code.replace("render_mode cull_back;", "render_mode cull_disabled;\n#define CORTE")
		m.shader = _corte
	m.set_shader_parameter("base", TEAM[maxi(team, 0)] if name == "time" else f[0])
	for i in 4:
		m.set_shader_parameter(["metal", "rough", "wear", "glow"][i], f[i + 1])
	var dir := "res://assets/textures/%s/" % f[5]
	m.set_shader_parameter("tex", load(dir + "diff.jpg"))
	m.set_shader_parameter("nor", load(dir + "nor.jpg"))
	m.set_shader_parameter("noise_tex", load("res://assets/textures/fx/ruido.png"))
	for i in 3:
		m.set_shader_parameter(["tex_k", "scale", "bump"][i], f[i + 6])
	m.resource_name = name
	return m

## Materiais das ilhas esculpidas do Skyfall (tools/blender/cidade.py).
static func _ilha_sf(name: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/sf_%s.gdshader" % {"rocha_sf": "rocha", "gramado_sf": "gramado"}.get(name, "mato"))
	if name == "rocha_sf" or name == "gramado_sf":
		var t := "res://assets/textures/%s.jpg"
		m.set_shader_parameter("noise_tex", load("res://assets/textures/fx/ruido.png"))
		m.set_shader_parameter("tex", load(t % "rock_face_03/diff"))
		m.set_shader_parameter("nor", load(t % "rock_face_03/nor"))
		m.set_shader_parameter("relva", load(t % "sparse_grass/diff"))
		m.set_shader_parameter("pedra", load(t % "castle_wall_slates/diff"))
	elif name == "folha_sf":
		m.set_shader_parameter("balanco", 0.04)
	m.resource_name = name
	return m

static func material(name: String, team: int = -1, variant: int = 0) -> Material:
	var key := "%s:%d:%d" % [name, team, variant]
	if _mats.has(key):
		return _mats[key]
	if variant >= NAVIO and FINO.has(name):
		_mats[key] = _fino(name, team, variant == NAUFRAGIO)
		return _mats[key]
	if name in ["rocha_sf", "gramado_sf", "folha_sf", "mato_sf"]:
		_mats[key] = _ilha_sf(name)
		return _mats[key]
	var tc: Color = TEAM[maxi(team, 0)]
	var gc: Color = GLOW[maxi(team, 0)]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.8
	match name:
		"pedra":
			_textured(m, "beige_wall_001", 0.3)
			m.albedo_color = Color(1.22, 1.28, 1.34)
			m.roughness = 0.92
		"parede_sf":
			_textured(m, "castle_wall_slates", 0.16)
			m.albedo_color = Color(1.5, 1.42, 1.3)
			m.roughness = 0.94
		"madeira_sf":
			_textured(m, "brown_planks_05", 0.4)
			m.albedo_color = Color(1.35, 1.2, 1.05)
		"telha_sf":
			m.roughness = 0.85
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"cristal_sf":
			m.albedo_color = Color(0.72, 0.24, 0.78)
			m.emission_enabled = true
			m.emission = Color(0.6, 0.08, 0.55)
			m.emission_energy_multiplier = 0.28
			m.roughness = 0.12
			m.rim_enabled = true
		"escuro_sf":
			m.vertex_color_use_as_albedo = false
			m.albedo_color = Color(0.035, 0.035, 0.05)
			m.roughness = 1.0
			m.metallic_specular = 0.0
		"reboco":
			_textured(m, "beige_wall_001", 0.6, 0.6)
			m.albedo_color = Color(1.45, 1.42, 1.32)
		"madeira":
			_textured(m, "brown_planks_05", 0.5)
			m.albedo_color = Color(1.25, 1.05, 0.88)
		"casco":
			_textured(m, "brown_planks_05", 0.35, 0.5)
			m.albedo_color = Color(1.35, 1.38, 1.36)
			m.roughness = 0.65
		"cobre":
			m.albedo_color = Color(0.82, 0.4, 0.22)
			m.metallic = 0.55
			m.roughness = 0.38
		"aco":
			_relief(m, "beige_wall_001", 0.5, 0.55)
			m.albedo_color = Color(0.42, 0.45, 0.54)
			m.metallic = 0.25
			m.roughness = 0.42
		"osso":
			_relief(m, "bark_brown_02", 0.5, 0.45)
			m.albedo_color = Color(0.86, 0.82, 0.68)
			m.roughness = 0.7
		"marfim":
			_relief(m, "beige_wall_001", 0.35, 0.3)
			m.albedo_color = Color(0.96, 0.93, 0.9)
			m.roughness = 0.38
		"laca":
			_relief(m, "brown_planks_05", 0.35, 0.4)
			m.albedo_color = Color(0.34, 0.12, 0.2)
			m.roughness = 0.28
		"papel":
			m.albedo_color = Color(0.86, 0.16, 0.12)
			m.roughness = 0.6
		"jade":
			m.albedo_color = Color(0.16, 0.5, 0.36)
			m.roughness = 0.35
		"espectro":
			m.albedo_color = Color(0.3, 1.0, 0.55)
			m.emission_enabled = true
			m.emission = Color(0.12, 0.95, 0.42)
			m.emission_energy_multiplier = 1.7
		"corda":
			m.albedo_color = Color(0.36, 0.25, 0.17)
		"tronco":
			_textured(m, "bark_brown_02", 0.6)
		"telha":
			m.albedo_color = [Color(0.78, 0.3, 0.17), Color(0.22, 0.42, 0.56), Color(0.82, 0.46, 0.2)][variant % 3]
		"telha_time":
			m.albedo_color = tc
			m.roughness = 0.45
		"ouro":
			m.albedo_color = Color(0.95, 0.68, 0.28)
			m.metallic = 0.45
			m.roughness = 0.35
		"ferro":
			m.albedo_color = Color(0.2, 0.19, 0.2)
			m.metallic = 0.6
			m.roughness = 0.42
		"time":
			m.albedo_color = tc
			# brilho próprio leve: o time precisa ser legível mesmo na sombra e de longe
			m.emission_enabled = true
			m.emission = tc
			m.emission_energy_multiplier = 0.45
			m.roughness = 0.5
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"tecido_time":
			m.albedo_color = tc
			m.roughness = 0.9
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"brilho":
			m.albedo_color = Color(1.0, 0.82, 0.5)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.66, 0.3)
			m.emission_energy_multiplier = 1.8
		"cristal", "cristal_time", "gema_time":
			m.albedo_color = Color(0.45, 0.85, 1.0) if name == "cristal" else gc
			m.emission_enabled = true
			m.emission = Color(0.2, 0.7, 1.0) if name == "cristal" else gc
			m.emission_energy_multiplier = 0.9
			m.roughness = 0.12
			m.rim_enabled = true
		"brilho_roxo", "brilho_ambar", "brilho_gelo", "brilho_brasa", "cristal_ambar", "cristal_roxo":
			var g: Color = {"brilho_roxo": Color(0.62, 0.16, 1.0), "cristal_roxo": Color(0.5, 0.16, 0.95), "brilho_ambar": Color(1.0, 0.5, 0.08),
				"cristal_ambar": Color(1.0, 0.52, 0.1), "brilho_gelo": Color(0.1, 0.8, 1.0), "brilho_brasa": Color(1.0, 0.24, 0.05)}[name]
			m.albedo_color = g
			m.emission_enabled = true
			m.emission = g
			m.emission_energy_multiplier = 0.75 if name.begins_with("cristal") else 2.4
			m.roughness = 0.2
		"cristal_apagado":
			m.albedo_color = Color(0.4, 0.44, 0.5)
			m.roughness = 0.2
		"chifre":
			m.roughness = 0.4
			m.metallic_specular = 0.6
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"pena_negra":
			m.vertex_color_use_as_albedo = false
			m.albedo_color = Color(0.01, 0.01, 0.02)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"pena", "vela":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"folha":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 0.95
			m.metallic_specular = 0.15
			m.backlight_enabled = true
			m.backlight = Color(0.07, 0.1, 0.04)
			m.albedo_color = Color(0.74, 0.8, 0.66)
			if variant == 3:      # musgo das rochas soltas: discreto
				m.backlight_enabled = false
				m.albedo_color = Color(0.2, 0.3, 0.32)
	m.resource_name = name
	_mats[key] = m
	return m
