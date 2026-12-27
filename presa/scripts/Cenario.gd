@tool
extends Node3D
## Monta o posto abandonado. O mapa também aparece no editor para facilitar a edição.
## Cada obstáculo é um retângulo no chão (x, z), usado para calcular caminhos.

var obstaculos: Array[Rect2] = []
var fogos: Array[OmniLight3D] = []
var _rng := RandomNumberGenerator.new()
var _t := 0.0


func _ready() -> void:
	_rng.seed = 27
	_ambiente()
	_chao()
	_posto()
	_abrigo()
	_carro(Vector3(1.0, 0, -0.3), 0.0, "8a4b32", false)
	_carro(Vector3(-7.0, 0, -1.4), 0.0, "6d7564", false)
	_carro(Vector3(8.0, 0, -1.6), PI, "8b8064", true)
	_carro(Vector3(-3.0, 0, 5.8), PI * 0.5, "4f5d5b", false)
	_oficina()
	_cercas()
	_natureza()
	_detalhes()
	_cidade_ao_redor()
	_ilustrar_posto()


func _cidade_ao_redor() -> void:
	var grupo := _grupo("CidadeIlustrada", Vector3.ZERO)
	var lugares := [
		[Vector3(-10, 0, -14.5), "predio-esquerda", 11.0],
		[Vector3(-1, 0, -15.0), "predio-centro", 12.0],
		[Vector3(8.5, 0, -14.5), "predio-direita", 11.0],
		[Vector3(-15.0, 0, -6.0), "predio-esquerda", 11.0],
		[Vector3(-15.0, 0, 2.5), "predio-centro", 11.0],
		[Vector3(14.5, 0, -9.0), "predio-direita", 10.0],
		[Vector3(15.0, 0, -1.0), "predio-esquerda", 10.0],
	]
	for d in lugares:
		Arte.ilustracao(grupo, d[1], d[0], d[2], false, 0.43)


func _ambiente() -> void:
	var we := WorldEnvironment.new()
	we.name = "Ambiente"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("080c12")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("71839f")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("101722")
	env.fog_density = 0.004
	we.environment = env
	add_child(we)

	var sol := DirectionalLight3D.new()
	sol.name = "LuzDoEntardecer"
	sol.rotation_degrees = Vector3(-52, -35, 0)
	sol.light_color = Color("8fa8cc")
	sol.light_energy = 0.72
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 65.0
	add_child(sol)


func _chao() -> void:
	var chao := MeshInstance3D.new()
	chao.name = "Chao"
	var plano := PlaneMesh.new()
	plano.size = Vector2(100, 100)
	chao.mesh = plano
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/chao.gdshader")
	chao.material_override = mat
	add_child(chao)


func _grupo(nome: String, pos: Vector3, giro: float = 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	n.set_meta("tipo_cenario", nome)
	n.position = pos
	n.rotation.y = giro
	add_child(n)
	return n


func _bloquear(centro: Vector3, tamanho: Vector2) -> void:
	obstaculos.append(Rect2(Vector2(centro.x, centro.z) - tamanho * 0.5, tamanho))


func _posto() -> void:
	var p := _grupo("PostoAbandonado", Vector3(-6.0, 0, -8.5))
	Arte.caixa(p, Vector3(0, 1.45, 0), Vector3(7.0, 2.9, 3.0), "8b8068")
	Arte.caixa(p, Vector3(0, 0.25, 0), Vector3(7.15, 0.5, 3.15), "4e4b3e")
	Arte.caixa(p, Vector3(0, 3.0, 0), Vector3(7.4, 0.25, 3.4), "45463b")
	Arte.caixa(p, Vector3(0, 2.65, 1.53), Vector3(7.05, 0.38, 0.06), "914b30")
	_bloquear(p.position, Vector2(7.2, 3.2))

	# Janelas, porta e tábuas na fachada voltada para a câmera.
	for x in [-2.2, 2.0]:
		Arte.caixa(p, Vector3(x, 1.4, 1.52), Vector3(2.1, 1.35, 0.06), "26312d")
		Arte.caixa(p, Vector3(x - 0.5, 1.45, 1.56), Vector3(0.8, 1.1, 0.03), "3e5148")
		Arte.caixa(p, Vector3(x, 1.35, 1.62), Vector3(2.35, 0.16, 0.08), "6e583e", Vector3(0, 0, -8))
		Arte.caixa(p, Vector3(x, 1.75, 1.63), Vector3(2.3, 0.13, 0.08), "806548", Vector3(0, 0, 6))
	Arte.caixa(p, Vector3(-0.05, 1.05, 1.53), Vector3(1.15, 2.1, 0.08), "302e25")
	Arte.caixa(p, Vector3(0.35, 1.0, 1.58), Vector3(0.06, 0.12, 0.08), "b9a77e")
	Arte.caixa(p, Vector3(3.52, 1.4, 0), Vector3(0.05, 1.2, 1.6), "2b3530")
	Arte.caixa(p, Vector3(-1.8, 3.35, -0.3), Vector3(1.2, 0.5, 0.9), "5d6054")
	Arte.cilindro(p, Vector3(2.1, 3.4, -0.5), 0.18, 0.7, "555247")

	var placa := Label3D.new()
	placa.text = "POSTO  24H"
	placa.font = load("res://assets/fonts/BebasNeue-Regular.ttf")
	placa.font_size = 100
	placa.pixel_size = 0.006
	placa.position = Vector3(0, 3.55, 1.55)
	placa.modulate = Color("e1d3ad")
	placa.outline_size = 8
	Arte.caixa(p, Vector3(0, 3.55, 1.48), Vector3(3.5, 0.85, 0.12), "3d3025")
	p.add_child(placa)

	# Cobertura parcial: deixa o pátio visível para a câmera.
	var c := _grupo("Cobertura", Vector3(-5.5, 0, -4.8))
	for x in [-3.0, 3.0]:
		Arte.caixa(c, Vector3(x, 1.55, -1.1), Vector3(0.22, 3.1, 0.22), "a59b80")
		_bloquear(c.position + Vector3(x, 0, -1.1), Vector2(0.4, 0.4))
	# Cobertura destruída: sobra apenas a estrutura, sem esconder os personagens.
	Arte.caixa(c, Vector3(0, 3.15, -1.1), Vector3(6.8, 0.18, 0.18), "77715e")
	# Painéis caídos no chão, junto à parede do posto.
	Arte.caixa(c, Vector3(-2.0, 0.08, -1.65), Vector3(1.8, 0.12, 0.55), "a59b80", Vector3(0, 12, 0))
	Arte.caixa(c, Vector3(2.2, 0.08, -1.65), Vector3(1.4, 0.12, 0.55), "9c4e30", Vector3(0, -8, 0))

	for x in [-1.6, 1.6]:
		var b := _grupo("Bomba", Vector3(-5.5 + x, 0, -5.3))
		Arte.caixa(b, Vector3(0, 0.1, 0), Vector3(1.1, 0.2, 0.7), "777366")
		Arte.caixa(b, Vector3(0, 0.75, 0), Vector3(0.62, 1.3, 0.43), "a15335")
		Arte.caixa(b, Vector3(0, 1.48, 0), Vector3(0.7, 0.18, 0.5), "d0c4a4")
		Arte.caixa(b, Vector3(0, 1.02, 0.225), Vector3(0.4, 0.32, 0.03), "202923")
		Arte.caixa(b, Vector3(0.38, 0.75, 0), Vector3(0.07, 0.85, 0.07), "25251f")
		_bloquear(b.position, Vector2(1.0, 0.65))


func _abrigo() -> void:
	var a := _grupo("Abrigo", Vector3(8.0, 0, 7.5))
	# Tenda feita com duas lonas inclinadas.
	Arte.caixa(a, Vector3(-0.85, 1.05, 0), Vector3(2.25, 0.08, 3.2), "6e7050", Vector3(0, 0, 48))
	Arte.caixa(a, Vector3(0.85, 1.05, 0), Vector3(2.25, 0.08, 3.2), "85805a", Vector3(0, 0, -48))
	Arte.caixa(a, Vector3(0, 0.85, -1.55), Vector3(2.8, 1.7, 0.06), "4c4d38")
	Arte.cilindro(a, Vector3(0, 1.0, 1.6), 0.05, 2.0, "4b3928")
	Arte.caixa(a, Vector3(0, 0.05, 0.2), Vector3(1.1, 0.1, 2.1), "7b4934")
	_bloquear(a.position, Vector2(3.1, 3.1))

	_caixote(Vector3(10.4, 0, 6.0), 0.8)
	_caixote(Vector3(10.3, 0, 7.0), 0.65)
	_caixote(Vector3(5.8, 0, 9.8), 0.75)
	_fogueira(Vector3(9.5, 0, 3.8))
	_fogueira(Vector3(-1.0, 0, -5.8))
	_fogueira(Vector3(-8.8, 0, 5.0))


func _fogueira(pos: Vector3) -> void:
	var f := _grupo("BarrilEmChamas", pos)
	Arte.cilindro(f, Vector3(0, 0.5, 0), 0.38, 1.0, "70432d")
	for y in [0.15, 0.5, 0.85]:
		Arte.cilindro(f, Vector3(0, y, 0), 0.4, 0.06, "3c3026")
	Arte.cilindro(f, Vector3(0, 1.01, 0), 0.31, 0.03, "241b14")
	Arte.peca(f, "cone", Vector3(0, 1.25, 0), Vector3(0.25, 0.55, 0.25), "e87525", Vector3.ZERO, 0.8)
	Arte.peca(f, "cone", Vector3(0.1, 1.17, 0.08), Vector3(0.14, 0.36, 0.14), "ffc45c", Vector3.ZERO, 1.0)
	var l := Arte.luz(f, Vector3(0, 1.6, 0), "ffad5c", 2.2, 6.5)
	fogos.append(l)
	_bloquear(pos, Vector2(0.75, 0.75))

	if not Engine.is_editor_hint():
		var brasas := CPUParticles3D.new()
		brasas.position = Vector3(0, 1.3, 0)
		brasas.amount = 12
		brasas.lifetime = 1.8
		brasas.direction = Vector3.UP
		brasas.spread = 22.0
		brasas.initial_velocity_min = 0.4
		brasas.initial_velocity_max = 1.0
		brasas.gravity = Vector3(0.1, 0.15, 0)
		brasas.scale_amount_min = 0.5
		brasas.scale_amount_max = 1.0
		var m := BoxMesh.new()
		m.size = Vector3(0.045, 0.045, 0.045)
		m.material = Arte.material("ffb85e", 2.0)
		brasas.mesh = m
		f.add_child(brasas)


func _carro(pos: Vector3, giro: float, cor: String, destruido: bool) -> void:
	var c := _grupo("CarroAbandonado", pos, giro)
	Arte.caixa(c, Vector3(0, 0.55, 0), Vector3(3.2, 0.55, 1.55), cor)
	Arte.caixa(c, Vector3(-0.2, 1.08, 0), Vector3(1.75, 0.62, 1.35), "293632")
	Arte.caixa(c, Vector3(-0.25, 1.43, 0), Vector3(1.65, 0.12, 1.4), cor)
	for x in [-1.02, 0.62]:
		for z in [-0.68, 0.68]:
			Arte.caixa(c, Vector3(x, 1.08, z), Vector3(0.1, 0.65, 0.08), cor)
	for x in [-1.0, 1.0]:
		for z in [-0.78, 0.78]:
			Arte.cilindro(c, Vector3(x, 0.34, z), 0.34, 0.22, "22231f", Vector3(90, 0, 0))
			Arte.cilindro(c, Vector3(x, 0.34, z * 1.15), 0.17, 0.04, "777366", Vector3(90, 0, 0))
	for z in [-0.5, 0.5]:
		Arte.caixa(c, Vector3(1.61, 0.62, z), Vector3(0.04, 0.18, 0.3), "d4c79e")
		Arte.caixa(c, Vector3(-1.61, 0.62, z), Vector3(0.04, 0.16, 0.28), "6d2d20")
	Arte.caixa(c, Vector3(1.65, 0.35, 0), Vector3(0.12, 0.13, 1.6), "55554b")
	Arte.caixa(c, Vector3(-1.65, 0.35, 0), Vector3(0.12, 0.13, 1.6), "55554b")
	if destruido:
		Arte.caixa(c, Vector3(1.05, 1.05, 0), Vector3(1.0, 0.08, 1.4), cor, Vector3(0, 0, 32))
	Arte.caixa(c, Vector3(-0.5, 0.57, 0.785), Vector3(0.8, 0.22, 0.02), "69432e")
	Arte.ocultar_pecas(c)
	var ilustrado := Arte.ilustracao(c, "carro", Vector3(0.25, 0, 0.25), 3.65, giro > 1.0, 0.65)
	ilustrado.set_meta("carro", true)
	var tam := Vector2(3.2, 1.6)
	if absf(sin(giro)) > 0.5:
		tam = Vector2(1.6, 3.2)
	_bloquear(pos, tam)


func _oficina() -> void:
	var o := _grupo("Oficina", Vector3(-10.0, 0, 8.0))
	Arte.caixa(o, Vector3(0, 1.2, 0), Vector3(3.0, 2.4, 4.2), "655b49")
	Arte.caixa(o, Vector3(0, 2.5, 0), Vector3(3.4, 0.2, 4.6), "3e443c", Vector3(0, 0, -5))
	Arte.caixa(o, Vector3(1.52, 1.0, 0), Vector3(0.06, 2.0, 2.4), "3b3c32")
	for i in range(6):
		Arte.caixa(o, Vector3(1.56, 0.25 + i * 0.32, 0), Vector3(0.04, 0.04, 2.4), "555448")
	Arte.peca(o, "caixa", Vector3(0, 1.5, 2.12), Vector3(0.9, 0.65, 0.04), "c99b55", Vector3.ZERO, 0.7)
	_bloquear(o.position, Vector2(3.1, 4.3))


func _caixote(pos: Vector3, s: float) -> void:
	var c := _grupo("Caixote", pos)
	Arte.caixa(c, Vector3(0, s * 0.5, 0), Vector3(s, s, s), "806444")
	for y in [0.08, s - 0.08]:
		Arte.caixa(c, Vector3(0, y, 0), Vector3(s + 0.04, 0.1, s + 0.04), "4f3e2c")
	Arte.caixa(c, Vector3(0, s * 0.5, s * 0.5 + 0.015), Vector3(0.1, s * 1.2, 0.04), "57432e", Vector3(0, 0, 45))
	_bloquear(pos, Vector2(s, s))


func _cercas() -> void:
	var f := _grupo("Cercas", Vector3.ZERO)
	for i in range(12):
		var v := -11.0 + i * 2.0
		for lado in [-12.0, 12.0]:
			Arte.caixa(f, Vector3(v, 0.65, lado), Vector3(0.13, 1.3, 0.13), "514638")
			Arte.caixa(f, Vector3(lado, 0.65, v), Vector3(0.13, 1.3, 0.13), "514638")
			if (i + int(lado)) % 4 != 0:
				Arte.caixa(f, Vector3(v + 1.0, 0.9, lado), Vector3(2.0, 0.12, 0.08), "6b5b43")
				Arte.caixa(f, Vector3(v + 1.0, 0.4, lado), Vector3(2.0, 0.12, 0.08), "5d4f3b")
			Arte.caixa(f, Vector3(lado, 0.85, v + 1.0), Vector3(0.08, 0.12, 2.0), "665640")
			Arte.caixa(f, Vector3(lado, 0.4, v + 1.0), Vector3(0.08, 0.12, 2.0), "574937")

	# Muretas de concreto e sacos de areia.
	for pos in [Vector3(3.5, 0, 3.0), Vector3(4.6, 0, -5.0), Vector3(-10.5, 0, -3.8)]:
		var b := _grupo("Barreira", pos)
		Arte.caixa(b, Vector3(0, 0.4, 0), Vector3(2.0, 0.8, 0.55), "777567")
		Arte.caixa(b, Vector3(0, 0.12, 0), Vector3(2.1, 0.24, 0.8), "5d5c50")
		Arte.caixa(b, Vector3(-0.5, 0.55, 0.285), Vector3(0.4, 0.3, 0.02), "a18a50")
		Arte.ocultar_pecas(b)
		Arte.ilustracao(b, "barreira", Vector3(0.15, 0, 0.15), 2.15, false, 0.62)
		_bloquear(pos, Vector2(2.0, 0.65))


func _natureza() -> void:
	var pontos := [
		Vector3(-11, 0, -11), Vector3(-1.5, 0, -10.8), Vector3(1.5, 0, -9.0),
		Vector3(7.0, 0, -9.5), Vector3(10.5, 0, -7.0), Vector3(10.8, 0, -4.0),
		Vector3(2.0, 0, -6.0), Vector3(-11, 0, 1.8), Vector3(-6.0, 0, 10.5),
		Vector3(-1.0, 0, 10.8), Vector3(2.5, 0, 8.0), Vector3(11, 0, 1.0),
		Vector3(0.0, 0, 3.0), Vector3(7.5, 0, -5.8),
	]
	for i in range(pontos.size()):
		_arvore(pontos[i], _rng.randf_range(0.85, 1.3), i % 4 == 0, true)
	for i in range(46):
		var ang := _rng.randf() * TAU
		var r := _rng.randf_range(14.0, 25.0)
		var pos := Vector3(cos(ang) * r, 0, sin(ang) * r)
		pos.x = clampf(pos.x, -25, 25)
		_arvore(pos, _rng.randf_range(1.0, 1.8), i % 5 == 0, false)


func _arvore(pos: Vector3, s: float, seca: bool, bloquear: bool) -> void:
	var a := _grupo("Arvore", pos, _rng.randf() * TAU)
	a.scale = Vector3.ONE * s
	Arte.cilindro(a, Vector3(0, 1.1, 0), 0.16, 2.2, "514333")
	if seca:
		Arte.cilindro(a, Vector3(0.35, 1.8, 0), 0.08, 1.4, "514333", Vector3(0, 0, -40))
		Arte.cilindro(a, Vector3(-0.3, 2.1, 0.1), 0.07, 1.2, "514333", Vector3(15, 0, 38))
		Arte.cilindro(a, Vector3(0, 2.5, 0), 0.09, 1.2, "514333")
	else:
		var cores := ["344b35", "3d5238", "46583b", "2e4332"]
		var cor: String = cores[_rng.randi() % cores.size()]
		Arte.peca(a, "cone", Vector3(0, 2.0, 0), Vector3(1.25, 2.2, 1.25), cor)
		Arte.peca(a, "cone", Vector3(0.08, 2.9, 0), Vector3(0.98, 1.9, 0.98), cor)
		Arte.peca(a, "cone", Vector3(0, 3.7, 0.03), Vector3(0.65, 1.5, 0.65), "4b5c3e")
	Arte.ocultar_pecas(a)
	var indice := int(absf(pos.x * 3.0 + pos.z * 2.0))
	if bloquear or (pos.x + pos.z < 4.0 and indice % 3 == 0):
		Arte.ilustracao(a, "arvore-seca" if seca or indice % 2 == 0 else "arvore", Vector3.ZERO, 2.1 if bloquear else 2.5, indice % 2 == 0, 0.65)
	if bloquear:
		_bloquear(pos, Vector2(0.55, 0.55))


func _detalhes() -> void:
	var d := _grupo("Detalhes", Vector3.ZERO)
	# Postes e fios ao longo da estrada.
	for x in [-11.0, 0.0, 11.0]:
		var p := Vector3(x, 0, 1.9)
		if x == 0.0:
			p = Vector3(-1.8, 0, -3.0)
		# O pé do poste ilustrado fica a 20% da largura da imagem.
		var largura := 1.25
		var direita := Vector3(0.7071, 0, -0.7071)
		Arte.ilustracao(d, "poste", p + direita * largura * 0.3, largura, false, 0.65)
		_bloquear(p, Vector2(0.3, 0.3))

	for i in range(150):
		var pos := Vector3(_rng.randf_range(-12, 12), 0, _rng.randf_range(-12, 12))
		if absf(pos.z + 1.0) < 2.5:
			continue
		if i % 5 == 0:
			var s := _rng.randf_range(0.15, 0.4)
			Arte.esfera(d, pos + Vector3(0, s * 0.2, 0), Vector3(s * 1.4, s * 0.7, s), "626054")
		else:
			for j in range(3):
				Arte.peca(d, "cone", pos + Vector3(_rng.randf_range(-0.15, 0.15), 0.15, _rng.randf_range(-0.15, 0.15)),
					Vector3(0.07, _rng.randf_range(0.25, 0.5), 0.07), "77734a" if i % 3 == 0 else "4d5b35",
					Vector3(_rng.randf_range(-15, 15), 0, _rng.randf_range(-15, 15)))

	# Pneus e entulho.
	for pos in [Vector3(-1.2, 0, -8.8), Vector3(-0.7, 0, -8.2), Vector3(5.5, 0, -8.0), Vector3(-5.5, 0, 2.0)]:
		Arte.cilindro(d, pos + Vector3(0, 0.12, 0), 0.35, 0.24, "292a24")
		Arte.cilindro(d, pos + Vector3(0, 0.245, 0), 0.19, 0.02, "171a16")
	for i in range(12):
		var pos := Vector3(_rng.randf_range(-9, -2), 0.06, _rng.randf_range(-6.8, -6.3))
		Arte.caixa(d, pos, Vector3(_rng.randf_range(0.2, 0.6), 0.12, 0.25), "77705e", Vector3(0, _rng.randf_range(0, 180), 0))


func _ilustrar_posto() -> void:
	for n in get_children():
		var nome := str(n.get_meta("tipo_cenario", n.name))
		var imagem := ""
		var escala := 1.0
		if nome.begins_with("PostoAbandonado"):
			imagem = "posto"
		elif nome.begins_with("Cobertura"):
			imagem = "cobertura"
		elif nome.begins_with("Bomba"):
			imagem = "bomba"
		elif nome.begins_with("Abrigo"):
			imagem = "tenda"
		elif nome.begins_with("Oficina"):
			imagem = "oficina"
		elif nome.begins_with("BarrilEmChamas"):
			imagem = "barril"
		elif nome.begins_with("Caixote"):
			imagem = "caixote"
			var caixa := n.get_child(0) as MeshInstance3D
			escala = (caixa.mesh as BoxMesh).size.x
		if imagem != "":
			Arte.ocultar_pecas(n)
			for c in n.get_children():
				if c is Label3D:
					c.visible = false
			Arte.ilustracao_posto(n, imagem, Vector3.ZERO, escala, 0.9 if imagem == "barril" else 0.85)

	var cercas := get_node("Cercas") as Node3D
	Arte.ocultar_pecas(cercas)
	for i in range(12):
		var v := -11.0 + i * 2.0
		for lado in [-12.0, 12.0]:
			if (i + int(lado)) % 4 != 0:
				Arte.ilustracao_posto(cercas, "cerca-x", Vector3(v + 1.0, 0, lado), 1.0, 0.72)
			Arte.ilustracao_posto(cercas, "cerca-z", Vector3(lado, 0, v + 1.0), 1.0, 0.72)

	var detalhes := get_node("Detalhes") as Node3D
	Arte.ocultar_pecas(detalhes)
	var rng := RandomNumberGenerator.new()
	rng.seed = 81
	for i in range(110):
		var pos := Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-12, 12))
		if absf(pos.z + 1.0) < 2.5:
			continue
		var tipo := "entulho" if i % 5 == 0 else "mato"
		Arte.ilustracao_posto(detalhes, tipo, pos, rng.randf_range(0.45, 1.0), 0.7)
	for pos in [Vector3(-1.2, 0, -8.8), Vector3(-0.7, 0, -8.2), Vector3(5.5, 0, -8.0), Vector3(-5.5, 0, 2.0)]:
		Arte.ilustracao_posto(detalhes, "pneu", pos)
	for i in range(6):
		var pos := Vector3(rng.randf_range(-9, -2), 0, rng.randf_range(-6.8, -6.3))
		Arte.ilustracao_posto(detalhes, "entulho", pos, 0.65, 0.75)
	for pos in [Vector3(6.3, 0, 8.6), Vector3(-8.0, 0, 9.8), Vector3(2.8, 0, -8.5)]:
		var pilha := preload("res://assets/visual/sombrios/integracao/AssetsSombrios.gd").criar_sprite(detalhes, "tabua")
		pilha.position = pos


func _process(dt: float) -> void:
	_t += dt
	for i in range(fogos.size()):
		fogos[i].light_energy = 2.1 + sin(_t * 8.0 + i * 2.0) * 0.22 + sin(_t * 13.7 + i) * 0.13
