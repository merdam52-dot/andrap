@tool
class_name Arte
extends RefCounted
## Peças e materiais reutilizáveis. Paleta: musgo, ferrugem, terra e osso.

static var _materiais: Dictionary = {}
static var _malhas: Dictionary = {}


static func material(cor: String, emissao: float = 0.0, metal: float = 0.0) -> StandardMaterial3D:
	var chave := "%s|%s|%s" % [cor, emissao, metal]
	if _materiais.has(chave):
		return _materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor)
	m.roughness = 0.82 if metal == 0.0 else 0.45
	m.metallic = metal
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = Color(cor)
		m.emission_energy_multiplier = emissao
	_materiais[chave] = m
	return m


static func superficie(cor: String, forma: String, pos: Vector3, tam: Vector3) -> ShaderMaterial:
	var tipo := 0
	if cor in ["304e55", "365d65", "64858a"]:
		tipo = 4
	elif cor in ["59604a", "5d604b"]:
		tipo = 0
	elif forma == "caixa" and tam.x > 5.0 and tam.z > 5.0 and tam.y < 0.6:
		tipo = 1
	elif forma == "caixa" and pos.y > 0.0 and tam.y >= 0.6 and (tam.x >= 5.0 or tam.z >= 5.0):
		tipo = 2
	elif cor in ["6e5940", "92795a", "806444", "71583e", "6b5038", "756b55", "655b49", "8b7050", "6e5b43", "5b4937", "6b5b43", "5d4f3b", "665640", "514638"]:
		tipo = 3
	var chave := "superficie|%s|%d" % [cor, tipo]
	if _materiais.has(chave):
		return _materiais[chave]
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/superficie.gdshader")
	m.set_shader_parameter("cor", Color(cor))
	m.set_shader_parameter("tipo", tipo)
	_materiais[chave] = m
	return m


static func ilustracao(pai: Node3D, nome: String, pos: Vector3, largura: float, espelhar: bool = false, brilho: float = 0.62) -> MeshInstance3D:
	var tex: Texture2D = load("res://assets/visual/%s.webp" % nome)
	var altura := largura * float(tex.get_height()) / float(tex.get_width())
	var q := QuadMesh.new()
	q.size = Vector2(largura, altura)
	q.center_offset = Vector3(0, altura * 0.5, 0)
	var n := MeshInstance3D.new()
	n.name = "Ilustracao"
	n.mesh = q
	var chave := "ilustracao|%s|%s|%s" % [nome, espelhar, brilho]
	var m: ShaderMaterial
	if _materiais.has(chave):
		m = _materiais[chave]
	else:
		m = ShaderMaterial.new()
		m.shader = load("res://assets/shaders/ilustracao.gdshader")
		m.set_shader_parameter("textura", tex)
		m.set_shader_parameter("espelhar", espelhar)
		m.set_shader_parameter("brilho", brilho)
		_materiais[chave] = m
	n.material_override = m
	n.position = pos
	n.rotation.y = PI * 0.25
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(n)
	return n


static func ilustracao_posto(pai: Node3D, nome: String, pos: Vector3 = Vector3.ZERO, escala: float = 1.0, brilho: float = 0.85) -> MeshInstance3D:
	var dados: Dictionary = preload("res://assets/visual/sombrios/integracao/AssetsSombrios.gd").ler_json("posto.json")[nome]
	var n := ilustracao(pai, "sombrios/posto/" + nome, pos, float(dados["width"]) * escala, false, brilho)
	var q := n.mesh as QuadMesh
	q.center_offset.y -= float(dados["offset"]) * escala
	var m := (n.material_override as ShaderMaterial).duplicate() as ShaderMaterial
	var avanco := 0.35
	match nome:
		"posto":
			avanco = 2.4
		"oficina", "tenda":
			avanco = 1.8
		"cobertura":
			avanco = 0.8
		"cerca-x", "cerca-z":
			avanco = 0.65
	m.set_shader_parameter("avanco_profundidade", avanco * escala)
	n.material_override = m
	return n


static func ocultar_pecas(pai: Node3D) -> void:
	for c in pai.get_children():
		if c is MeshInstance3D:
			c.visible = false


static func peca(pai: Node3D, tipo: String, pos: Vector3, tam: Vector3, cor: String, rot: Vector3 = Vector3.ZERO, emissao: float = 0.0) -> MeshInstance3D:
	var chave := "%s|%s" % [tipo, tam]
	var malha: Mesh
	if _malhas.has(chave):
		malha = _malhas[chave]
	else:
		match tipo:
			"caixa":
				var b := BoxMesh.new()
				b.size = tam
				malha = b
			"cilindro", "cone":
				var c := CylinderMesh.new()
				c.top_radius = tam.x if tipo == "cilindro" else 0.0
				c.bottom_radius = tam.x
				c.height = tam.y
				c.radial_segments = 10
				c.rings = 1
				malha = c
			"esfera":
				var s := SphereMesh.new()
				s.radius = 0.5
				s.height = 1.0
				s.radial_segments = 10
				s.rings = 6
				malha = s
			_:
				push_error("Peça desconhecida: " + tipo)
		_malhas[chave] = malha
	var n := MeshInstance3D.new()
	n.mesh = malha
	if emissao > 0.0:
		n.material_override = material(cor, emissao)
	else:
		n.material_override = superficie(cor, tipo, pos, tam)
	n.position = pos
	n.rotation_degrees = rot
	if tipo == "esfera":
		n.scale = tam
	elif tipo == "cilindro" or tipo == "cone":
		if tam.z > 0.0 and not is_equal_approx(tam.z, tam.x):
			n.scale.z = tam.z / tam.x
	pai.add_child(n)
	return n


static func caixa(pai: Node3D, pos: Vector3, tam: Vector3, cor: String, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return peca(pai, "caixa", pos, tam, cor, rot)


static func cilindro(pai: Node3D, pos: Vector3, raio: float, altura: float, cor: String, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return peca(pai, "cilindro", pos, Vector3(raio, altura, raio), cor, rot)


static func esfera(pai: Node3D, pos: Vector3, tam: Vector3, cor: String, emissao: float = 0.0) -> MeshInstance3D:
	return peca(pai, "esfera", pos, tam, cor, Vector3.ZERO, emissao)


static func luz(pai: Node3D, pos: Vector3, cor: String, energia: float, alcance: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = Color(cor)
	l.light_energy = energia
	l.omni_range = alcance
	l.omni_attenuation = 1.2
	pai.add_child(l)
	return l


static func etiqueta(pai: Node3D, texto: String, altura: float, cor: String = "e8dfc8") -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font = load("res://assets/fonts/DMSans-Regular.ttf")
	l.font_size = 40
	l.pixel_size = 0.009
	l.outline_size = 12
	l.outline_modulate = Color(0.05, 0.05, 0.04, 0.9)
	l.modulate = Color(cor)
	l.position.y = altura
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	pai.add_child(l)
	return l
