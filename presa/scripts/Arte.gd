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
	n.material_override = material(cor, emissao)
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
