class_name Ruinas
extends RefCounted
## Detalhes visuais de abandono. Não altera os caminhos nem as colisões.


static func interior(mapa: Node3D, clinica: bool = false) -> void:
	var d := Node3D.new()
	d.name = "Ruinas"
	mapa.add_child(d)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91 if clinica else 63

	# Entulho junto às paredes, reunido em poucas malhas.
	var grupos := {}
	for i in 110:
		var lado := rng.randi_range(0, 3)
		var p := Vector3.ZERO
		match lado:
			0:
				p = Vector3(rng.randf_range(-10.6, 10.6), 0, rng.randf_range(-8.1, -7.5))
			1:
				p = Vector3(rng.randf_range(-10.7, -10.0), 0, rng.randf_range(-7.5, 7.8))
			2:
				p = Vector3(rng.randf_range(-10.5, 10.5), 0, rng.randf_range(7.5, 8.1))
			3:
				p = Vector3(rng.randf_range(10.0, 10.7), 0, rng.randf_range(-7.5, 7.8))
		var s := rng.randf_range(0.08, 0.32)
		_fragmento(grupos, "pedra", p, Vector2(s * 1.5, s), rng.randf() * TAU, s * 0.35)

	for i in 65:
		var p := Vector3(rng.randf_range(-10.3, 10.3), 0.032, rng.randf_range(-7.8, 7.8))
		_fragmento(grupos, "papel" if i % 3 != 0 else "madeira", p,
			Vector2(rng.randf_range(0.15, 0.35), rng.randf_range(0.2, 0.65 if i % 3 == 0 else 0.4)),
			rng.randf() * TAU, 0.0)

	for i in 14:
		var p := Vector3(rng.randf_range(-9.5, 9.5), 0.028, rng.randf_range(-7.3, 7.3))
		_mancha(grupos, "sangue" if i % 4 == 0 else "sujeira", p, rng.randf_range(0.4, 1.4), rng)

	var cores := {"pedra": "55534b", "papel": "777365", "madeira": "514334", "sangue": "351b19", "sujeira": "252724"}
	_finalizar(d, grupos, cores)

	# Janelas quebradas e tábuas pregadas na parede do fundo.
	for x in ([-8.0, -5.0, 0.0, 5.5, 8.5] if clinica else [-8.8, -6.8, 4.8, 6.8, 8.8]):
		Arte.caixa(d, Vector3(x, 1.8, -8.22), Vector3(1.65, 0.13, 0.08), "5c4936", Vector3(0, 0, -13))
		Arte.caixa(d, Vector3(x + 0.05, 1.55, -8.20), Vector3(1.55, 0.11, 0.08), "493c30", Vector3(0, 0, 9))

	# Tubulações e fios expostos.
	Arte.cilindro(d, Vector3(0, 2.55, -8.22), 0.065, 21.5, "3d4442", Vector3(0, 0, 90))
	for x in [-10.65, -3.4, 3.3, 10.65]:
		Arte.cilindro(d, Vector3(x, 1.3, -8.22), 0.065, 2.5, "3d4442")
	for x in [-9.5, -4.0, 3.8, 9.7]:
		Arte.caixa(d, Vector3(x, 0.07, -7.9), Vector3(1.5, 0.1, 0.3), "4b4033", Vector3(0, x * 7.0, 8))

	# Marcas deixadas por quem passou pelo lugar.
	var aviso := Label3D.new()
	aviso.text = "NÃO ABRA\nDEPOIS DO ESCURO" if clinica else "SEM ÁGUA\nSEM ENERGIA"
	aviso.font = load("res://assets/fonts/BebasNeue-Regular.ttf")
	aviso.font_size = 64
	aviso.pixel_size = 0.008
	aviso.modulate = Color("8e493b")
	aviso.outline_size = 0
	aviso.position = Vector3(-10.82, 1.45, 3.0)
	aviso.rotation.y = PI * 0.5
	d.add_child(aviso)

	if clinica:
		# Cortinas rasgadas entre as macas e equipamentos abandonados.
		for x in [-9.1, -6.5, -3.8]:
			Arte.cilindro(d, Vector3(x, 1.15, -6.8), 0.035, 2.3, "59615d")
			Arte.caixa(d, Vector3(x, 1.45, -6.25), Vector3(0.04, 1.45, 1.05), "596b65", Vector3(4, 0, 0))
			Arte.caixa(d, Vector3(x + 0.02, 0.85, -5.95), Vector3(0.04, 0.55, 0.4), "4c5c57", Vector3(-8, 0, 0))
		for z in [-5.5, -1.5, 2.5]:
			Arte.cilindro(d, Vector3(9.8, 0.9, z), 0.035, 1.8, "777d76")
			Arte.caixa(d, Vector3(9.8, 1.65, z), Vector3(0.2, 0.35, 0.1), "8b8b79")
		Arte.luz(d, Vector3(-6.5, 1.5, -3.8), "d9a66b", 1.1, 5.0)
		Arte.peca(d, "cilindro", Vector3(-5.0, 1.15, 2.0), Vector3(0.10, 0.28, 0.10), "e8b875", Vector3.ZERO, 1.2)
		Arte.luz(d, Vector3(6.0, 2.0, -5.5), "8fb7ad", 0.8, 4.5)
		Arte.peca(d, "caixa", Vector3(0, 2.55, -8.2), Vector3(0.8, 0.18, 0.08), "a94435", Vector3.ZERO, 0.8)
	else:
		# Prateleiras abertas: retira os blocos maciços e mantém a estrutura.
		for n in mapa.get_children():
			if n is Node3D and n.position in [Vector3(-8.5, 0, -4.5), Vector3(-8.5, 0, 0.5), Vector3(-5.5, 0, 4.8)]:
				if n.get_child_count() > 0 and n.get_child(0) is MeshInstance3D:
					n.get_child(0).visible = false
					Arte.caixa(n, Vector3(-0.45, 0.8, 0), Vector3(0.1, 1.6, 3.0), "4b3d30")
					for z in [-1.45, 1.45]:
						Arte.caixa(n, Vector3(0, 0.8, z), Vector3(1.0, 1.6, 0.1), "5b4936")
			if n is Node3D and n.position == Vector3(8.0, 0, 1.0):
				Arte.ocultar_pecas(n)
				Arte.ilustracao(n, "carro", Vector3(0.2, 0, 0.2), 3.6, false, 0.58)
		Arte.luz(d, Vector3(-6.0, 2.0, -2.0), "8b9fbe", 0.65, 5.0)
		Arte.luz(d, Vector3(7.0, 2.0, 3.5), "c28b55", 0.7, 4.5)


static func exterior(mapa: Node3D) -> void:
	var d := Node3D.new()
	d.name = "Ruinas"
	mapa.add_child(d)
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	var grupos := {}
	for i in 100:
		var x := rng.randf_range(-11.5, 11.5)
		var z := rng.randf_range(-11.5, 11.5)
		if z > 1.2 and z < 4.8:
			continue
		_fragmento(grupos, "papel" if i % 3 == 0 else "pedra", Vector3(x, 0.025, z),
			Vector2(rng.randf_range(0.12, 0.45), rng.randf_range(0.1, 0.4)), rng.randf() * TAU, 0.0)
	for i in 12:
		var z := rng.randf_range(-11, 0.8) if i % 2 == 0 else rng.randf_range(5.0, 11)
		_mancha(grupos, "sujeira", Vector3(rng.randf_range(-10, 10), 0.025, z), rng.randf_range(0.5, 1.5), rng)
	_finalizar(d, grupos, {"pedra": "4b4b43", "papel": "6e6b5d", "sujeira": "252a28"})

	for dados in [
		[Vector3(-11, 0, -14), "predio-esquerda", 11.0],
		[Vector3(-1, 0, -15), "predio-centro", 12.0],
		[Vector3(10, 0, -14), "predio-direita", 11.0],
		[Vector3(-15, 0, -5), "predio-esquerda", 11.0],
		[Vector3(-15, 0, 8), "predio-centro", 10.0],
	]:
		Arte.ilustracao(d, dados[1], dados[0], dados[2], false, 0.42)

	for p in [Vector3(-3.0, 0, -6.8), Vector3(5.5, 0, -5.8), Vector3(-10.5, 0, 5.0)]:
		var f := Node3D.new()
		f.position = p
		d.add_child(f)
		Arte.cilindro(f, Vector3(0, 0.45, 0), 0.32, 0.9, "593d2d")
		Arte.peca(f, "cone", Vector3(0, 1.1, 0), Vector3(0.22, 0.45, 0.22), "e87525", Vector3.ZERO, 1.2)
		Arte.luz(f, Vector3(0, 1.5, 0), "ffad5c", 1.8, 5.5)


static func _fragmento(grupos: Dictionary, tipo: String, p: Vector3, tam: Vector2, giro: float, altura: float) -> void:
	if not grupos.has(tipo):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		grupos[tipo] = st
	var st: SurfaceTool = grupos[tipo]
	var a := Vector3(cos(giro), 0, sin(giro)) * tam.x * 0.5
	var b := Vector3(-sin(giro), 0, cos(giro)) * tam.y * 0.5
	var y := Vector3(0, 0.035, 0)
	var v := [p - a - b + y, p + a - b + y, p + a + b + y, p - a + b + y]
	if altura > 0.0:
		var topo := p + Vector3(0, altura + 0.035, 0)
		for i in 4:
			_tri(st, v[i], v[(i + 1) % 4], topo)
	else:
		_tri(st, v[0], v[1], v[2])
		_tri(st, v[0], v[2], v[3])


static func _mancha(grupos: Dictionary, tipo: String, p: Vector3, raio: float, rng: RandomNumberGenerator) -> void:
	if not grupos.has(tipo):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		grupos[tipo] = st
	var pontos: Array[Vector3] = []
	var fase := rng.randf_range(0.0, TAU)
	for i in 32:
		var a := TAU * float(i) / 32.0
		var r := raio * (0.78 + 0.13 * sin(a * 3.0 + fase) + 0.08 * sin(a * 5.0 + fase * 2.0))
		pontos.append(p + Vector3(cos(a) * r, 0, sin(a) * r * 0.7))
	for i in pontos.size():
		_tri(grupos[tipo], p, pontos[i], pontos[(i + 1) % pontos.size()])


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v in [a, b, c]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)


static func _finalizar(d: Node3D, grupos: Dictionary, cores: Dictionary) -> void:
	for tipo in grupos:
		var m := MeshInstance3D.new()
		m.mesh = (grupos[tipo] as SurfaceTool).commit()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(cores[tipo])
		if tipo in ["sangue", "sujeira"]:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = 0.48
		mat.roughness = 1.0
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.add_child(m)
