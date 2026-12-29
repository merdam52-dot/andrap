extends Node3D
## Ato 1: da estrada até a manhã seguinte no posto.
## O roteiro pode ser editado em historia/Ato1.json.

const Sombrios = preload("res://assets/visual/sombrios/integracao/AssetsSombrios.gd")

enum Fase { EXPLORAR, DIALOGO, PAUSA, FIM }

@export var municao_necessaria := 12

var fase := Fase.EXPLORAR
var etapa := "estrada"
var jogador: Personagem
var helena: Personagem
var camera: Camera3D
var infectados: Node3D
var audio: Node
var mapa: Node3D
var dialogo: CanvasLayer
var grade := AStarGrid2D.new()
var obstaculos: Array[Rect2] = []
var itens: Array[Node3D] = []
var pontos: Array[Node3D] = []
var pendente: Node3D = null

var municao := 0
var vida := 100.0
var fome := 85.0
var comida := 1
var conforto := 2
var conforto_escolhas := 0
var tempo := 0.0
var coletados: Array = []
var inventario := {}
var marcas := {}
var relacionamento := ""

var ui: Control
var hud: Control
var status: Label
var objetivos: Label
var aviso: Label
var botao_acao: Button
var botao_guia: Button
var botao_tiro: Button
var botao_furtivo: Button
var barra_vida: ProgressBar
var barra_fome: ProgressBar
var modal: Control
var enigmas: CanvasLayer
var dano := 0.0
var atmosfera: ShaderMaterial
var _tempo_aviso := 0.0
var _passo := 0.0
var _cena_atual := ""
var _cama: Node3D
var _lampiao: Node3D
var _barricada: Node3D
var _ambiente: Environment
var _sol: DirectionalLight3D
var mundo: Node
var faca: Node
var combate: Node
var mundo_restaurar := false
var botao_faca: Button
var _recarga_tiro := 0.0
var _confirmar_tiro := 0.0

const NECESSARIOS := {
	"papelao": 2, "almofada": 1, "cobertor": 2,
	"lampiao": 1, "pilha": 2, "tabua": 2, "corrente": 1
}
const NOMES := {
	"municao": "munição", "comida": "comida", "remedio": "remédio",
	"papelao": "papelão", "almofada": "almofada", "cobertor": "cobertor",
	"lampiao": "lampião", "pilha": "pilhas", "tabua": "tábuas",
	"corrente": "corrente", "sopa": "sopa", "caderno": "caderno"
}


func _ready() -> void:
	audio = preload("res://scripts/Audio.gd").new()
	add_child(audio)
	audio.iniciar_ambiente()

	jogador = preload("res://scenes/Jogador.tscn").instantiate()
	jogador.zona = self
	add_child(jogador)
	infectados = Node3D.new()
	infectados.name = "Infectados"
	add_child(infectados)
	camera = Camera3D.new()
	camera.set_script(preload("res://scripts/CameraIso.gd"))
	camera.alvo = jogador
	camera.zoom = 20.0
	add_child(camera)

	_criar_ui()
	dialogo = preload("res://scripts/ato1/DialogoAto1.gd").new()
	dialogo.zona = self
	add_child(dialogo)
	dialogo.terminou.connect(_dialogo_terminou)

	if GameState.ato1_continuar and _carregar():
		GameState.ato1_continuar = false
		_restaurar()
	else:
		GameState.ato1_continuar = false
		etapa = "cidade"
		marcas["mundo_versao"] = 1
		_criar_cidade()
		_salvar()
		mostrar("01")


var _cidade_poligono := PackedVector2Array()
var _cidade_obstaculos: Array[PackedVector2Array] = []
var _cidade_material: ShaderMaterial
const ESCALA_CIDADE := 1.15


func _ponto_cidade(u: float, v: float) -> Vector3:
	var e := deg_to_rad(47.0)
	var direita := Vector3(sqrt(0.5), 0, -sqrt(0.5))
	var direcao := Vector3(cos(e) * sqrt(0.5), sin(e), cos(e) * sqrt(0.5))
	var acima := direcao.cross(direita).normalized()
	var w := 15.0 * ESCALA_CIDADE
	var p := direita * ((u - 0.5) * w) + acima * ((0.5 - v) * w * 9.0 / 16.0)
	return p - direcao * (p.y / direcao.y)


func _criar_cidade(voltando: bool = false) -> void:
	if mundo != null:
		mundo.criar()
		return
	_limpar_mapa()
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/visual/cidade.json"))
	_cidade_poligono = PackedVector2Array()
	_cidade_obstaculos.clear()
	for p in dados["walkable_polygon_godot"]:
		_cidade_poligono.append(Vector2(float(p[0]), float(p[2])) * ESCALA_CIDADE)
	for o in dados["obstacles"]:
		var poligono := PackedVector2Array()
		for p in o["footprint_godot"]:
			poligono.append(Vector2(float(p[0]), float(p[2])) * ESCALA_CIDADE)
		_cidade_obstaculos.append(poligono)

	var we := WorldEnvironment.new()
	_ambiente = Environment.new()
	_ambiente.background_mode = Environment.BG_COLOR
	_ambiente.background_color = Color("080c12")
	_ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_ambiente.ambient_light_color = Color("7183a3")
	_ambiente.ambient_light_energy = 0.42
	_ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = _ambiente
	mapa.add_child(we)
	_sol = DirectionalLight3D.new()
	_sol.rotation_degrees = Vector3(-52, -35, 0)
	_sol.light_color = Color("8fa8cc")
	_sol.light_energy = 0.55
	mapa.add_child(_sol)

	var e := deg_to_rad(47.0)
	var direcao := Vector3(cos(e) * sqrt(0.5), sin(e), cos(e) * sqrt(0.5))
	var direita := Vector3(sqrt(0.5), 0, -sqrt(0.5))
	var acima := direcao.cross(direita).normalized()
	var w := 15.0 * ESCALA_CIDADE
	var h := w * 9.0 / 16.0
	var centro := -direcao * 30.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cantos := [
		[Vector2(0, 0), centro - direita * w * 0.5 + acima * h * 0.5],
		[Vector2(1, 0), centro + direita * w * 0.5 + acima * h * 0.5],
		[Vector2(1, 1), centro + direita * w * 0.5 - acima * h * 0.5],
		[Vector2(0, 1), centro - direita * w * 0.5 - acima * h * 0.5],
	]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_uv(cantos[i][0])
		st.set_normal(direcao)
		st.add_vertex(cantos[i][1])
	var fundo := MeshInstance3D.new()
	fundo.name = "CidadeIlustrada"
	fundo.mesh = st.commit()
	_cidade_material = ShaderMaterial.new()
	_cidade_material.shader = preload("res://assets/shaders/cidade.gdshader")
	_cidade_material.set_shader_parameter("textura", preload("res://assets/visual/cidade.webp"))
	fundo.material_override = _cidade_material
	fundo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mapa.add_child(fundo)

	for f in dados["foreground"]:
		var r: Array = f["rect_screen"]
		var u0 := float(r[0])
		var v0 := float(r[1])
		var u1 := float(r[2])
		var v1 := float(r[3])
		var ancora := _ponto_cidade((u0 + u1) * 0.5, v1)
		var sprite := Arte.ilustracao(mapa, str(f["name"]), ancora, (u1 - u0) * w, false, 0.55)
		sprite.name = "PrimeiroPlano_" + str(f["name"])

	camera.fixa = true
	camera.largura_fixa = w
	camera.alvo = jogador
	jogador.position = _posicao_livre(_ponto_cidade(0.51, 0.36) if voltando else _ponto_cidade(0.46, 0.68))
	jogador.parar()
	jogador.modelo.rotation.y = PI * 0.25

	_ponto("saida_cidade", "Caminho para o posto", _posicao_livre(_ponto_cidade(0.52, 0.32)), "78b5ad")
	var mochila := _ponto("memoria_cidade", "Mochila abandonada", _posicao_livre(_ponto_cidade(0.57, 0.82)), "d6b365")
	Sombrios.substituir_item(mochila, "mochila")
	for c in mochila.get_children():
		if c is Label3D:
			c.position.y = 0.9
			c.font_size = 32
	_item("cidade-municao1", "municao", 3, _ponto_cidade(0.55, 0.53))
	_item("cidade-municao2", "municao", 3, _ponto_cidade(0.32, 0.70))
	_item("cidade-comida", "comida", 1, _ponto_cidade(0.65, 0.65))
	_item("cidade-remedio", "remedio", 1, _ponto_cidade(0.36, 0.80))
	_infectado(_ponto_cidade(0.47, 0.43), false)
	_infectado(_ponto_cidade(0.70, 0.72), false)
	_criar_grade()
	enigmas.preparar_mapa()


func _aplicar_fundo_sombrio(id: String) -> void:
	var preservar: Array = []
	preservar.append_array(itens)
	preservar.append_array(pontos)
	for n in [_cama, _lampiao, _barricada]:
		if n != null and is_instance_valid(n):
			preservar.append(n)
	var m = get("marina")
	if m != null and is_instance_valid(m):
		preservar.append(m)
	Sombrios.ocultar_cenario(mapa, preservar)
	Sombrios.criar_fundo(mapa, id)
	camera.fundo_sombrio = id
	camera.seguir_fundo_sombrio = id == "ato2-ponte-clinica"
	if not camera.seguir_fundo_sombrio:
		# A visão completa afasta a câmera; mantém os nomes legíveis.
		for n in itens + pontos:
			for c in n.get_children():
				if c is Label3D:
					c.pixel_size *= 1.8
					c.position.y += 0.35
			var sprite := n.get_node_or_null("ItemIlustrado") as Node3D
			if sprite:
				sprite.scale *= 1.2
		for personagem in [jogador, helena, get("marina")]:
			if personagem != null and is_instance_valid(personagem) and personagem.rotulo:
				personagem.rotulo.pixel_size = 0.009 * 1.8
	_atualizar_abrigo()


func _limpar_mapa() -> void:
	if combate:
		combate.limpar()
	if jogador and jogador.rotulo:
		jogador.rotulo.pixel_size = 0.009
	if camera:
		camera.fixa = false
		camera.fundo_sombrio = ""
		camera.seguir_fundo_sombrio = false
	for z in infectados.get_children():
		infectados.remove_child(z)
		z.queue_free()
	if mapa:
		remove_child(mapa)
		mapa.queue_free()
	if helena:
		remove_child(helena)
		helena.queue_free()
		helena = null
	mapa = Node3D.new()
	mapa.name = "Mapa"
	add_child(mapa)
	itens.clear()
	pontos.clear()
	obstaculos.clear()
	pendente = null
	_cama = null
	_lampiao = null
	_barricada = null


func _criar_estrada() -> void:
	if mundo != null:
		mundo.criar()
		return
	_limpar_mapa()
	var cenario: Node3D = preload("res://scenes/Cenario.tscn").instantiate()
	mapa.add_child(cenario)
	obstaculos.assign(cenario.obstaculos)
	_ambiente = cenario.get_node("Ambiente").environment
	_sol = cenario.get_node("LuzDoEntardecer")
	_sol.light_color = Color("8fa8cc")
	_sol.light_energy = 0.72
	_ambiente.ambient_light_color = Color("71839f")
	jogador.position = Vector3(5.5, 0, 5.5)
	jogador.parar()
	camera.zoom = 20.0
	camera.alvo = jogador

	var municoes := [
		["a1", Vector3(3.0, 0, 1.0)],
		["a2", Vector3(-1.0, 0, 7.0)],
		["a3", Vector3(-5.0, 0, 0.0)],
		["a4", Vector3(8.0, 0, -4.0)],
		["a5", Vector3(-8.0, 0, 2.5)],
		["a6", Vector3(1.5, 0, -7.0)],
	]
	for m in municoes:
		_item(m[0], "municao", 3, m[1])
	_item("comida1", "comida", 1, Vector3(1.5, 0, 4.0))
	_item("comida2", "comida", 1, Vector3(-6.0, 0, 8.5))
	_item("remedio1", "remedio", 1, Vector3(9.0, 0, 1.0))

	var entrada := _ponto("entrada", "Porta dos fundos do posto", Vector3(-1.7, 0, -8.3), "78b5ad")
	Arte.ilustracao_posto(entrada, "porta")

	var volta := _ponto("cidade", "Rua da cidade abandonada", _posicao_livre(Vector3(10.5, 0, 2.8)), "a9b8cf")
	for c in volta.get_children():
		if c is Label3D:
			c.position.y = 0.6
			c.font_size = 32

	for pos in [Vector3(-1.5, 0, -3.5), Vector3(0.0, 0, 2.0), Vector3(6.5, 0, -6.5), Vector3(-4.5, 0, 3.0)]:
		_infectado(pos, false)
	# Infectados cercando a frente do posto; a entrada dos fundos continua acessível.
	for pos in [Vector3(-9.0, 0, -6.0), Vector3(-7.3, 0, -6.3), Vector3(-3.8, 0, -6.2)]:
		_infectado(pos, true)
	_criar_grade()
	enigmas.preparar_mapa()


func _infectado(pos: Vector3, decorativo: bool) -> void:
	var z: Personagem = preload("res://scenes/Infectado.tscn").instantiate()
	z.position = _posicao_livre(pos)
	z.zona = self
	infectados.add_child(z)
	if decorativo:
		z.set_meta("decorativo", true)
		z.modelo.rotation.y = PI * 0.25


func _parede(pos: Vector3, tam: Vector3, cor: String = "77705e") -> void:
	Arte.caixa(mapa, pos + Vector3(0, tam.y * 0.5, 0), tam, cor)
	obstaculos.append(Rect2(Vector2(pos.x - tam.x * 0.5, pos.z - tam.z * 0.5), Vector2(tam.x, tam.z)))


func _movel(pos: Vector3, tam: Vector3, cor: String) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	mapa.add_child(n)
	Arte.caixa(n, Vector3(0, tam.y * 0.5, 0), tam, cor)
	obstaculos.append(Rect2(Vector2(pos.x - tam.x * 0.5, pos.z - tam.z * 0.5), Vector2(tam.x, tam.z)))
	return n


func _criar_interior() -> void:
	_limpar_mapa()
	var we := WorldEnvironment.new()
	_ambiente = Environment.new()
	_ambiente.background_mode = Environment.BG_COLOR
	_ambiente.background_color = Color("10151c")
	_ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_ambiente.ambient_light_color = Color("7183a3")
	_ambiente.ambient_light_energy = 0.52
	_ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = _ambiente
	mapa.add_child(we)
	_sol = DirectionalLight3D.new()
	_sol.rotation_degrees = Vector3(-55, -30, 0)
	_sol.light_color = Color("91a8ce")
	_sol.light_energy = 0.58
	_sol.shadow_enabled = true
	mapa.add_child(_sol)

	Arte.caixa(mapa, Vector3(0, -0.15, 0), Vector3(22, 0.3, 17), "55534b")
	Arte.caixa(mapa, Vector3(-7, 0.005, 0), Vector3(7.6, 0.02, 16.5), "626057")
	Arte.caixa(mapa, Vector3(7, 0.005, 0), Vector3(7.6, 0.02, 16.5), "4c4e4b")
	_parede(Vector3(0, 0, -8.5), Vector3(22.4, 2.8, 0.3))
	_parede(Vector3(-11, 0, 0), Vector3(0.3, 2.8, 17))
	_parede(Vector3(11, 0, 0), Vector3(0.3, 0.65, 17))
	_parede(Vector3(0, 0, 8.5), Vector3(22.4, 0.65, 0.3))
	for x in [-3.2, 3.2]:
		_parede(Vector3(x, 0, -5.8), Vector3(0.25, 1.5, 5.2), "686457")
		_parede(Vector3(x, 0, 5.8), Vector3(0.25, 0.8, 5.2), "686457")

	# Loja de conveniência.
	for pos in [Vector3(-8.5, 0, -4.5), Vector3(-8.5, 0, 0.5), Vector3(-5.5, 0, 4.8)]:
		var prateleira := _movel(pos, Vector3(1.0, 1.6, 3.0), "6e5940")
		for y in [0.45, 0.95, 1.45]:
			Arte.caixa(prateleira, Vector3(0.08, y, 0), Vector3(1.1, 0.08, 3.1), "92795a")
		Arte.caixa(prateleira, Vector3(0, 1.7, -0.7), Vector3(0.4, 0.25, 0.5), "8b4f38")
	_movel(Vector3(-5.2, 0, -5.8), Vector3(2.6, 1.0, 1.0), "51483b")
	for z in [-5.5, -3.5]:
		Arte.caixa(mapa, Vector3(-10.8, 1.7, z), Vector3(0.06, 1.3, 1.5), "344b60")

	# Oficina.
	_movel(Vector3(8.0, 0, -5.8), Vector3(3.5, 1.0, 1.2), "6b5038")
	var carro := _movel(Vector3(8.0, 0, 1.0), Vector3(1.8, 0.8, 3.4), "76503c")
	Arte.caixa(carro, Vector3(0, 1.1, -0.2), Vector3(1.5, 0.65, 1.8), "2c383b")
	_movel(Vector3(5.2, 0, 5.8), Vector3(1.2, 1.0, 1.2), "806444")
	_movel(Vector3(9.8, 0, 5.8), Vector3(1.0, 1.3, 1.0), "5d5140")

	# Depósito.
	_movel(Vector3(-2.0, 0, -7.3), Vector3(1.3, 1.2, 1.3), "806444")
	_movel(Vector3(2.0, 0, -7.3), Vector3(1.3, 0.9, 1.3), "71583e")
	Arte.caixa(mapa, Vector3(0, 1.15, -8.32), Vector3(1.5, 2.3, 0.08), "3c3b36")
	Arte.caixa(mapa, Vector3(-1.9, 1.8, -8.31), Vector3(1.2, 0.8, 0.06), "38516a")

	for dados in [
		["LOJA", Vector3(-7, 0, -7.8)],
		["DEPÓSITO", Vector3(0, 0, -7.8)],
		["OFICINA", Vector3(7, 0, -7.8)],
	]:
		var marcador := Node3D.new()
		marcador.position = dados[1]
		mapa.add_child(marcador)
		Arte.etiqueta(marcador, dados[0], 2.9, "d8c9a5")

	_cama = Node3D.new()
	_cama.position = Vector3(-1.3, 0, -1.8)
	mapa.add_child(_cama)
	Arte.caixa(_cama, Vector3(0, 0.04, 0), Vector3(2.2, 0.08, 2.8), "9b805b")
	Arte.caixa(_cama, Vector3(0, 0.16, 0), Vector3(1.9, 0.2, 2.5), "6d6250")
	Arte.caixa(_cama, Vector3(0, 0.29, 0.25), Vector3(1.95, 0.1, 1.9), "8b5540")
	Arte.caixa(_cama, Vector3(0, 0.32, -0.9), Vector3(1.3, 0.15, 0.5), "c7b99b")

	_lampiao = Node3D.new()
	_lampiao.position = Vector3(1.3, 0, -1.5)
	mapa.add_child(_lampiao)
	Arte.cilindro(_lampiao, Vector3(0, 0.2, 0), 0.3, 0.4, "6e5940")
	Arte.peca(_lampiao, "cilindro", Vector3(0, 0.65, 0), Vector3(0.16, 0.4, 0.16), "ffd28a", Vector3.ZERO, 2.0)
	Arte.luz(_lampiao, Vector3(0, 1.2, 0), "ffc77d", 3.0, 10.0)

	_barricada = Node3D.new()
	_barricada.position = Vector3(0, 0, -8.2)
	mapa.add_child(_barricada)
	for y in [0.7, 1.4]:
		Arte.caixa(_barricada, Vector3(0, y, 0), Vector3(1.9, 0.18, 0.12), "9b7950", Vector3(0, 0, 8))

	helena = Personagem.new()
	helena.aparencia = "helena"
	helena.nome = "Helena"
	helena.position = Vector3(0.3, 0, -3.6)
	helena.zona = self
	add_child(helena)
	helena.modelo.rotation.y = PI * 0.25
	var ponto := _ponto("helena", "", helena.position, "78b5ad")
	ponto.set_meta("acao", "Conversar com Helena")

	jogador.position = Vector3(0, 0, 6.5)
	jogador.parar()
	camera.zoom = 28.0
	var centro_interior := Node3D.new()
	centro_interior.position = Vector3(0.3, 0, 0.8)
	mapa.add_child(centro_interior)
	camera.alvo = centro_interior
	atmosfera.set_shader_parameter("perigo", 0.0)
	Arte.luz(mapa, Vector3(0, 3, 5), "8fa9cf", 0.8, 8)
	_decorar_interior()

	_item("papelao1", "papelao", 1, Vector3(5.0, 0, -3.5))
	_item("papelao2", "papelao", 1, Vector3(6.0, 0, 2.5))
	_item("almofada", "almofada", 1, Vector3(9.8, 0, 1.0))
	_item("cobertor1", "cobertor", 1, Vector3(-9.8, 0, -1.8))
	_item("cobertor2", "cobertor", 1, Vector3(-6.5, 0, 1.5))
	_item("lampiao", "lampiao", 1, Vector3(-5.2, 0, -4.3))
	if enigmas.resolvido("deposito"):
		_item("deposito-tabuas", "tabua", 2, Vector3(5.0, 0, -5.0))
		_item("deposito-corrente", "corrente", 1, Vector3(6.5, 0, -4.5))
		_item("deposito-pilhas", "pilha", 2, Vector3(4.2, 0, -6.5))
	_item("sopa", "sopa", 1, Vector3(-9.5, 0, 5.5))
	_item("caderno", "caderno", 1, Vector3(9.8, 0, -3.0))
	Sombrios.substituir_item(_cama, "abrigo-cama")
	Sombrios.substituir_item(_lampiao, "abrigo-lampiao")
	var barricada_ilustrada := Sombrios.substituir_item(_barricada, "abrigo-barricada")
	barricada_ilustrada.position.y = 0.55
	_atualizar_abrigo()
	_criar_grade()
	mundo.preparar_interiores()
	_aplicar_fundo_sombrio("ato1-posto-interior")
	enigmas.preparar_mapa()


func _decorar_interior() -> void:
	# Detalhes do piso reunidos em uma única malha.
	var piso := SurfaceTool.new()
	piso.begin(Mesh.PRIMITIVE_TRIANGLES)
	var linhas: Array[Rect2] = []
	for i in range(-10, 11, 2):
		linhas.append(Rect2(float(i), -8.3, 0.035, 16.6))
	for i in range(-8, 9, 2):
		linhas.append(Rect2(-10.8, float(i), 21.6, 0.035))
	for r in linhas:
		var a := Vector3(r.position.x, 0.02, r.position.y)
		var b := Vector3(r.end.x, 0.02, r.position.y)
		var c := Vector3(r.end.x, 0.02, r.end.y)
		var d := Vector3(r.position.x, 0.02, r.end.y)
		for v in [a, b, c, a, c, d]:
			piso.set_normal(Vector3.UP)
			piso.add_vertex(v)
	var malha := MeshInstance3D.new()
	malha.mesh = piso.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("3e3e38")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	malha.material_override = mat
	mapa.add_child(malha)

	# Produtos restantes nas prateleiras da loja.
	var cores := ["9c6b43", "7d8460", "a18d62", "6d7c80", "8d5140"]
	for prateleira in mapa.get_children():
		if prateleira is Node3D and prateleira.get_child_count() == 5 and prateleira.position.x < -4.0:
			for i in 6:
				var y := 0.62 + float(i % 2) * 0.5
				Arte.caixa(prateleira, Vector3(0.15, y, -1.1 + float(i) * 0.43), Vector3(0.45, 0.25, 0.25), cores[i % cores.size()])
	Arte.caixa(mapa, Vector3(-5.2, 1.15, -5.8), Vector3(0.65, 0.3, 0.5), "353b38")
	Arte.caixa(mapa, Vector3(7.2, 1.12, -5.8), Vector3(0.8, 0.24, 0.4), "8b4935")
	Arte.caixa(mapa, Vector3(8.7, 1.04, -5.7), Vector3(0.9, 0.08, 0.15), "a0a09a")
	Arte.caixa(mapa, Vector3(8.0, 0.025, 1.0), Vector3(3.2, 0.02, 4.6), "6c6040")
	# Tapete no depósito, onde Helena espera.
	Arte.caixa(mapa, Vector3(0.0, 0.025, -1.8), Vector3(4.8, 0.02, 4.0), "46545a")
	for x in [-8.8, -6.8, 4.8, 6.8, 8.8]:
		Arte.caixa(mapa, Vector3(x, 1.8, -8.32), Vector3(1.3, 0.9, 0.05), "30485b")
		Arte.caixa(mapa, Vector3(x, 1.8, -8.27), Vector3(1.4, 0.1, 0.08), "8c7555")
	Arte.caixa(mapa, Vector3(0, 0.04, 8.5), Vector3(2.0, 0.08, 0.7), "75664d")
	preload("res://scripts/Ruinas.gd").interior(mapa, false)


func _atualizar_abrigo() -> void:
	if _cama == null:
		return
	var pronto := etapa in ["noite", "manha", "fim"]
	# Os materiais reunidos aparecem no depósito enquanto o jogador prepara o abrigo.
	_cama.visible = pronto or (int(inventario.get("papelao", 0)) >= 2 and int(inventario.get("almofada", 0)) >= 1 and int(inventario.get("cobertor", 0)) >= 2)
	_lampiao.visible = pronto or (int(inventario.get("lampiao", 0)) >= 1 and int(inventario.get("pilha", 0)) >= 2)
	_barricada.visible = pronto or (int(inventario.get("tabua", 0)) >= 2 and int(inventario.get("corrente", 0)) >= 1)
	if etapa in ["manha", "fim"]:
		# A manhã continua fria e encoberta.
		_sol.light_color = Color("b4b5ad")
		_sol.light_energy = 0.72
		_ambiente.ambient_light_color = Color("858b91")
	var fundo := mapa.get_node_or_null("FundoIlustrado") as MeshInstance3D
	if fundo:
		var mat := fundo.material_override as ShaderMaterial
		mat.set_shader_parameter("brilho", 1.25 if etapa in ["manha", "fim"] else 1.0)


func _posicao_livre(pos: Vector3) -> Vector3:
	if livre(pos):
		return pos
	for raio in range(1, 15):
		for x in range(-raio, raio + 1):
			for z in range(-raio, raio + 1):
				var p := pos + Vector3(x * 0.5, 0, z * 0.5)
				if livre(p):
					return p
	return pos


func _item(id: String, tipo: String, qtd: int, pos: Vector3) -> void:
	if id in coletados:
		return
	var n := Node3D.new()
	n.name = id
	n.position = _posicao_livre(pos)
	n.set_meta("id", id)
	n.set_meta("tipo", tipo)
	n.set_meta("qtd", qtd)
	mapa.add_child(n)
	var cor := "d6b365"
	match tipo:
		"municao":
			cor = "e0a878"
			Arte.caixa(n, Vector3(0, 0.2, 0), Vector3(0.55, 0.35, 0.35), "596044")
			Arte.caixa(n, Vector3(0, 0.4, 0), Vector3(0.57, 0.06, 0.37), "a08b59")
		"comida", "sopa":
			Arte.cilindro(n, Vector3(0, 0.2, 0), 0.15, 0.35, "b59a57")
		"remedio":
			cor = "a9c58b"
			Arte.caixa(n, Vector3(0, 0.2, 0), Vector3(0.5, 0.35, 0.35), "d5d0b8")
		"cobertor", "almofada":
			cor = "b9c4d0"
			Arte.caixa(n, Vector3(0, 0.15, 0), Vector3(0.8, 0.25, 0.6), "8b7564" if tipo == "almofada" else "6f8790")
		"lampiao":
			Arte.peca(n, "cilindro", Vector3(0, 0.3, 0), Vector3(0.18, 0.5, 0.18), "d8b775", Vector3.ZERO, 0.4)
		"tabua", "papelao":
			Arte.caixa(n, Vector3(0, 0.12, 0), Vector3(1.0, 0.15, 0.55), "9b7950")
		_:
			Arte.caixa(n, Vector3(0, 0.18, 0), Vector3(0.45, 0.3, 0.35), "8c8c80")
	var anel := MeshInstance3D.new()
	anel.name = "Destaque"
	var plano := PlaneMesh.new()
	plano.size = Vector2(1.15, 1.15)
	anel.mesh = plano
	var brilho := ShaderMaterial.new()
	brilho.shader = preload("res://assets/shaders/destaque_item.gdshader")
	anel.material_override = brilho
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anel.position.y = 0.035
	n.add_child(anel)
	Sombrios.substituir_item(n, tipo)
	itens.append(n)


func _ponto(id: String, texto: String, pos: Vector3, cor: String) -> Node3D:
	var n := Node3D.new()
	n.name = id
	n.position = pos
	n.set_meta("id", id)
	n.set_meta("acao", texto)
	mapa.add_child(n)
	var anel := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.65
	toro.outer_radius = 0.75
	anel.mesh = toro
	anel.material_override = Arte.material(cor, 0.5)
	anel.scale.y = 0.1
	anel.position.y = 0.04
	n.add_child(anel)
	var discreto := id.begins_with("pista:") or id.begins_with("cache:")
	if discreto:
		anel.visible = false
		var destaque := MeshInstance3D.new()
		destaque.name = "Destaque"
		var plano := PlaneMesh.new()
		plano.size = Vector2(1.15, 1.15)
		destaque.mesh = plano
		var brilho := ShaderMaterial.new()
		brilho.shader = preload("res://assets/shaders/destaque_item.gdshader")
		destaque.material_override = brilho
		destaque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		destaque.position.y = 0.035
		n.add_child(destaque)
	if texto != "":
		var etiqueta = Arte.etiqueta(n, texto, 2.5, cor)
		if discreto and etiqueta is Node3D:
			etiqueta.visible = false
	pontos.append(n)
	return n


func livre(p: Vector3) -> bool:
	if mundo != null and (mundo.externo() or mundo.submundo()):
		return mundo.livre(p)
	if etapa == "cidade":
		var q := Vector2(p.x, p.z)
		if not Geometry2D.is_point_in_polygon(q, _cidade_poligono):
			return false
		for poligono in _cidade_obstaculos:
			if Geometry2D.is_point_in_polygon(q, poligono):
				return false
		return true
	if etapa == "estrada":
		if absf(p.x) > 11.4 or absf(p.z) > 11.4:
			return false
	else:
		if absf(p.x) > 10.5 or absf(p.z) > 8.0:
			return false
	for r in obstaculos:
		if r.grow(0.28).has_point(Vector2(p.x, p.z)):
			return false
	return true


func _criar_grade() -> void:
	grade = AStarGrid2D.new()
	grade.region = Rect2i(-23, -23, 47, 47)
	if mundo != null and mundo.externo():
		grade.region = Rect2i(-68, -22, 157, 45)
	grade.cell_size = Vector2(0.5, 0.5)
	grade.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grade.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grade.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grade.update()
	for x in range(grade.region.position.x, grade.region.end.x):
		for y in range(grade.region.position.y, grade.region.end.y):
			grade.set_point_solid(Vector2i(x, y), not livre(Vector3(x * 0.5, 0, y * 0.5)))


func _celula(p: Vector3) -> Vector2i:
	var reg := grade.region
	var c := Vector2i(clampi(roundi(p.x * 2), reg.position.x, reg.end.x - 1), clampi(roundi(p.z * 2), reg.position.y, reg.end.y - 1))
	if not grade.is_point_solid(c):
		return c
	var melhor := c
	var menor := INF
	for raio in range(1, 160):
		if float((raio - 1) * (raio - 1)) > menor:
			break
		for x in range(-raio, raio + 1):
			for y in range(-raio, raio + 1):
				if absi(x) != raio and absi(y) != raio:
					continue
				var v := c + Vector2i(x, y)
				if grade.is_in_boundsv(v) and not grade.is_point_solid(v):
					var d := Vector2(v - c).length_squared()
					if d < menor:
						menor = d
						melhor = v
	return melhor


func calcular_caminho(origem: Vector3, destino: Vector3) -> PackedVector3Array:
	var caminho := grade.get_id_path(_celula(origem), _celula(destino))
	var resultado := PackedVector3Array()
	if caminho.is_empty():
		# Destino bloqueado: segue até o ponto acessível mais próximo dele.
		var alcance: Dictionary = enigmas._alcancaveis_de(origem)
		var melhor := Vector2i.ZERO
		var menor := INF
		for c in alcance:
			var p := Vector3(c.x * 0.5, 0, c.y * 0.5)
			var d := p.distance_squared_to(destino)
			if d < menor:
				menor = d
				melhor = c
		if menor == INF or melhor == _celula(origem):
			return resultado
		destino = Vector3(melhor.x * 0.5, 0, melhor.y * 0.5)
		caminho = grade.get_id_path(_celula(origem), melhor)
	for i in range(1, caminho.size()):
		resultado.append(Vector3(caminho[i].x * 0.5, 0, caminho[i].y * 0.5))
	if livre(destino):
		resultado.append(Vector3(destino.x, 0, destino.z))
	var suave := PackedVector3Array()
	var atual := origem
	var i := 0
	while i < resultado.size():
		var j := resultado.size() - 1
		while j > i and not _linha_livre(atual, resultado[j]):
			j -= 1
		suave.append(resultado[j])
		atual = resultado[j]
		i = j + 1
	return suave


func _linha_livre(a: Vector3, b: Vector3) -> bool:
	var passos := int(ceil(a.distance_to(b) / 0.2))
	for i in range(1, passos + 1):
		if not livre(a.lerp(b, float(i) / float(passos))):
			return false
	return true


func raio_visao() -> float:
	return 12.0


func _process(dt: float) -> void:
	if jogador == null or ui == null:
		return
	dano = maxf(0, dano - dt * 1.5)
	_tempo_aviso -= dt
	_atualizar_ui()
	if fase != Fase.EXPLORAR:
		return
	dt = minf(dt, 0.1)
	tempo += dt
	_recarga_tiro = maxf(0.0, _recarga_tiro - dt)
	_confirmar_tiro = maxf(0.0, _confirmar_tiro - dt)
	enigmas.atualizar(dt)
	if fase != Fase.EXPLORAR:
		return
	mundo.atualizar(dt)
	if fase != Fase.EXPLORAR:
		return
	if faca.ativo or mundo._movendo_caixa:
		return
	var teclado := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		teclado.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		teclado.y += 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		teclado.x += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		teclado.x -= 1
	var analogico := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if teclado == Vector3.ZERO:
		teclado = Vector3(analogico.x, analogico.y, 0)
	var direcao := Vector3(teclado.x + teclado.y, 0, -teclado.x + teclado.y)
	if direcao.length() > 0:
		pendente = null
	jogador.atualizar(dt, direcao)
	if direcao.length() > 0 and mundo.externo() and is_instance_valid(mundo.caixa) and not mundo.feito("mundo_pegou_corda"):
		var dir := direcao.normalized()
		var frente := jogador.position + dir * 0.65
		if mundo._ret_caixa().grow(0.25).has_point(Vector2(frente.x, frente.z)):
			var delta: Vector3 = mundo.caixa.position - jogador.position
			var axial := Vector3(signf(delta.x), 0, 0) if absf(delta.x) > absf(delta.z) else Vector3(0, 0, signf(delta.z))
			if axial.dot(dir) > 0.5 and mundo.pode_empurrar(axial):
				mundo.empurrar(axial)
	fome = maxf(0, fome - dt * 0.12)
	if fome <= 0:
		vida -= dt * 2
		if vida <= 0:
			_morrer("Você ficou fraco demais por causa da fome.")
			return

	if pendente != null:
		if not is_instance_valid(pendente) or not pendente.is_inside_tree():
			pendente = null
		elif jogador.position.distance_to(pendente.position) < 1.7:
			var alvo := pendente
			pendente = null
			if alvo in pontos:
				_interagir_ponto(alvo)
			elif alvo in itens:
				enigmas.abrir_inventario()

	combate.atualizar(dt)
	if fase != Fase.EXPLORAR:
		return

	var perigo := 0.0
	for z in infectados.get_children():
		if z.get_meta("decorativo", false):
			continue
		if z.position.distance_to(jogador.position) > 28.0 and z.alerta <= 0.0:
			continue
		z.atualizar(dt)
		if fase != Fase.EXPLORAR:
			return
		if z.vivo and z.alerta > 0.35:
			perigo = maxf(perigo, clampf(1.0 - z.position.distance_to(jogador.position) / 8.0, 0, 1))
	atmosfera.set_shader_parameter("perigo", perigo)

	if mapa:
		var tela_jogador := camera.unproject_position(jogador.global_position + Vector3(0, 1, 0))
		if etapa == "estrada" and mapa.get_child_count() > 0:
			for arvore in mapa.get_child(0).get_children():
				if str(arvore.name).begins_with("Arvore"):
					var delta: Vector3 = arvore.position - jogador.position
					var centro := camera.unproject_position(arvore.global_position + Vector3(0, 2 * arvore.scale.y, 0))
					var d := (centro - tela_jogador) / Vector2(130 * arvore.scale.x, 240 * arvore.scale.y)
					arvore.visible = not (delta.x + delta.z > 0 and d.length() < 1.0)


func _coletar(item: Node3D) -> void:
	var tipo := str(item.get_meta("tipo"))
	var qtd := int(item.get_meta("qtd"))
	match tipo:
		"municao":
			municao += qtd
		"comida":
			comida += qtd
		"bandagens", "tecido", "pedras":
			enigmas.somar(tipo, qtd)
		"faca":
			inventario[tipo] = int(inventario.get(tipo, 0)) + qtd
			marcas["faca"] = true
		_:
			inventario[tipo] = int(inventario.get(tipo, 0)) + qtd
	coletados.append(str(item.get_meta("id")))
	enigmas.inventario.remover_largado(str(item.get_meta("id")))
	itens.erase(item)
	if pendente == item:
		pendente = null
	item.queue_free()
	audio.coletar(tipo, -6.0)
	var msg := "+%d %s" % [qtd, NOMES.get(tipo, tipo)]
	if tipo == "cobertor" and not marcas.has("cobertor_entregue"):
		marcas["cobertor_entregue"] = true
		msg = "Você leva um cobertor até a porta do depósito. Helena agradece e se enrola nele."
	elif tipo == "caderno":
		marcas["caderno"] = true
		msg = "Caderno do Seu Antônio: ele levou a família para a clínica do outro lado da ponte."
	elif tipo == "sopa":
		marcas["sopa"] = true
	elif tipo == "faca":
		msg += "   •   Aproxime-se de um infectado por trás e pressione V."
	if etapa == "interior":
		_atualizar_abrigo()
		if completo() and NECESSARIOS.has(tipo):
			msg += "   •   Todos os materiais estão prontos. Volte até Helena."
	avisar(msg)
	_salvar()


func completo() -> bool:
	for tipo in NECESSARIOS:
		if int(inventario.get(tipo, 0)) < int(NECESSARIOS[tipo]):
			return false
	return true


func _ponto_perto() -> Node3D:
	var melhor: Node3D = null
	var menor := 1.9
	for p in pontos:
		if not is_instance_valid(p):
			continue
		var d := jogador.position.distance_to(p.position)
		if d < menor:
			menor = d
			melhor = p
	return melhor


func interagir() -> void:
	if fase != Fase.EXPLORAR or faca.ativo:
		return
	combate.cancelar()
	var p := _ponto_perto()
	var item: Node3D = enigmas.inventario.item_perto()
	if item != null and (p == null or jogador.position.distance_to(item.position) <= jogador.position.distance_to(p.position) + 0.3):
		enigmas.abrir_inventario()
		return
	if p:
		_interagir_ponto(p)


func _interagir_ponto(p: Node3D) -> void:
	if mundo.interagir(p):
		return
	if enigmas.interagir(p):
		return
	match str(p.get_meta("id")):
		"saida_cidade":
			etapa = "estrada"
			_criar_estrada()
			jogador.position = _posicao_livre(Vector3(8.8, 0, 2.8))
			_salvar()
			_explorar()
			avisar("Você chegou ao pátio do posto. Helena espera pela porta dos fundos.")
		"cidade":
			etapa = "cidade"
			_criar_cidade(true)
			_salvar()
			_explorar()
			avisar("A cidade está em silêncio. Procure suprimentos sem chamar a atenção.")
		"memoria_cidade":
			audio.coletar("memoria_cidade", -8.0)
			avisar("Na mochila há um bilhete: \"Fui procurar minha irmã. Se você encontrar isto, leve o que precisar.\"")
		"entrada":
			if marcas.has("chegou"):
				_entrar_interior()
			else:
				mostrar("02")
		"helena":
			if etapa == "interior":
				if completo():
					etapa = "noite"
					conforto = mini(10, conforto + 6)
					_atualizar_abrigo()
					_salvar()
					mostrar("06")
				else:
					var falas: Array[String] = []
					if int(inventario.get("lampiao", 0)) < 1 or int(inventario.get("pilha", 0)) < 2:
						falas.append("Vi um lampião perto do balcão da loja. As pilhas devem estar na oficina.")
					if int(inventario.get("papelao", 0)) < 2 or int(inventario.get("almofada", 0)) < 1 or int(inventario.get("cobertor", 0)) < 2:
						falas.append("Na oficina tem papelão e uma almofada no carro. Na loja, vi cobertores.")
					if int(inventario.get("tabua", 0)) < 2 or int(inventario.get("corrente", 0)) < 1:
						falas.append("Precisamos de tábuas e de uma corrente para reforçar a porta.")
					if marcas.has("cobertor_entregue"):
						falas.append("Obrigada pelo cobertor. Não precisei nem pedir.")
					else:
						falas.append("Ainda sinto frio, mas saber que você está por perto ajuda.")
					var indice := int(marcas.get("conversas_abrigo", 0))
					marcas["conversas_abrigo"] = indice + 1
					mundo.falar("Helena, 36 anos", falas[indice % falas.size()])


func mostrar(id: String) -> void:
	if id == "08b":
		for marca in ["juntos", "noite_aproximou", "noite_beijou", "noite_recusou"]:
			marcas.erase(marca)
	var arquivo := FileAccess.open("res://historia/Ato1.json", FileAccess.READ)
	if arquivo == null:
		push_error("Não foi possível abrir o roteiro do Ato 1.")
		return
	var dados = JSON.parse_string(arquivo.get_as_text())
	if not dados is Dictionary or not dados.has(id):
		push_error("Cena inválida: " + id)
		return
	_congelar()
	_cena_atual = id
	hud.visible = false
	dialogo.abrir(dados[id], id)


func _congelar() -> void:
	if combate:
		combate.cancelar()
	fase = Fase.DIALOGO
	pendente = null
	jogador.parar()
	for z in infectados.get_children():
		z.movendo = false


func _explorar() -> void:
	get_viewport().disable_3d = false
	fase = Fase.EXPLORAR
	hud.visible = true


func _entrar_interior() -> void:
	marcas["retorno_interior"] = [jogador.position.x, jogador.position.z]
	etapa = "interior"
	_criar_interior()
	_salvar()
	if marcas.has("chegou"):
		_explorar()
	else:
		mostrar("03")


func _dialogo_terminou(acao: String) -> void:
	match _cena_atual:
		"mundo":
			mundo.terminar_conversa(acao)
		"01":
			_explorar()
			avisar("Caminhe pela cidade. Use C para andar em silêncio perto dos infectados.")
		"02":
			if acao == "entrar" and enigmas.resolvido("estrada"):
				_entrar_interior()
			else:
				_explorar()
		"03":
			mostrar("04")
		"04":
			mostrar("05")
		"05":
			marcas["chegou"] = true
			_salvar()
			_explorar()
			avisar("Procure materiais na loja, no depósito e na oficina. Depois, volte até Helena.")
		"06":
			mostrar("07")
		"07":
			mostrar("08")
		"08":
			mostrar("08b")
		"08b":
			if acao == "juntos":
				mostrar("09")
			else:
				mostrar("10")
		"09":
			mostrar("09-02")
		"09-02":
			mostrar("09-03")
		"09-03":
			mostrar("09-04" if acao == "noite_aproximar" else "09-recusa")
		"09-04":
			mostrar("09-05")
		"09-05":
			mostrar("09-06" if acao == "noite_beijo" else "09-recusa")
		"09-06":
			mostrar("09-07")
		"09-07":
			mostrar("09-08")
		"09-08":
			mostrar("09-09")
		"09-09", "09-recusa":
			etapa = "manha"
			_atualizar_abrigo()
			_salvar()
			mostrar("11")
		"10":
			etapa = "manha"
			_atualizar_abrigo()
			_salvar()
			mostrar("11")
		"11":
			mostrar("12")
		"12":
			if acao == "beijo":
				mostrar("13a")
			else:
				mostrar("13b")
		"13a":
			mostrar("13b")
		"13b":
			etapa = "fim"
			_salvar()
			_mostrar_fim()


func condicao(c: String) -> bool:
	match c:
		"":
			return true
		"tem_municao":
			return municao >= 3
		"conforto_alto":
			return conforto >= 9
		"conforto_baixo":
			return conforto < 9
		"namoro", "calma", "amizade":
			return relacionamento == c
		"separados":
			return not marcas.has("juntos")
		"noite_continua":
			return marcas.has("noite_beijou") and relacionamento in ["namoro", "calma"]
		"sem_caderno":
			return not marcas.has("caderno")
		"levou_familia":
			return str(marcas.get("cache_cidade", "")) == "levar"
		"deixou_familia":
			return str(marcas.get("cache_cidade", "")) == "deixar"
		"dividiu_familia":
			return str(marcas.get("cache_cidade", "")) == "dividir"
		"recebeu_solidariedade":
			return marcas.has("recompensa_solidariedade") and enigmas.solidariedade() > 0
		"tem_comida":
			return comida > 0
		"sem_comida":
			return comida <= 0
		"tem_municao_neg":
			return municao >= 2
		"bandido_poupado":
			return bool(marcas.get("bandido_poupado", false))
		"bandido_vinganca":
			return bool(marcas.get("bandido_morto", false)) and not bool(marcas.get("bandido_poupado", false))
		"a3_tocou":
			return bool(marcas.get("a3_tocou", false))
		"a3_cortou":
			return bool(marcas.get("a3_cortou", false))
		"a3_juntos":
			return bool(marcas.get("a3_juntos", false))
		"a3_dividiu":
			return bool(marcas.get("a3_dividiu", false))
	return bool(marcas.get(c, false))


func aplicar_escolha(op: Dictionary) -> void:
	var ganho := int(op.get("conforto", 0))
	ganho = mini(ganho, 2 - conforto_escolhas)
	conforto_escolhas += maxi(ganho, 0)
	conforto = clampi(conforto + ganho, 0, 10)
	match str(op.get("acao", "")):
		"brusco":
			marcas["brusco"] = true
		"disparo":
			marcas["fez_disparo"] = true
			municao = maxi(0, municao - 3)
			audio.tocar("tiro", -3)
		"garrafa":
			marcas["desvio"] = true
		"juntos":
			marcas["juntos"] = true
		"noite_aproximar":
			marcas["noite_aproximou"] = true
		"noite_beijo":
			marcas["noite_beijou"] = true
		"noite_recusar":
			marcas["noite_recusou"] = true
		"beijo":
			relacionamento = "namoro"
		"calma":
			relacionamento = "calma"
		"amizade":
			relacionamento = "amizade"


func resumo() -> String:
	if etapa.begins_with("ato3"):
		return "Ato 3   •   A estação"
	if etapa.begins_with("ato2"):
		return "Ato 2   •   A clínica"
	if etapa in ["estrada", "cidade", "farmacia", "casa"]:
		return "Ato 1   •   " + (mundo.nome_regiao(mundo.regiao_em(jogador.position)) if mundo.externo() else ("Farmácia" if etapa == "farmacia" else "Casa abandonada"))
	return "Ato 1   •   Conforto de Helena %d/10" % conforto


func _infectado_alcance() -> Node3D:
	return combate.alvo() if combate else null


func usar_faca() -> void:
	if fase != Fase.EXPLORAR or faca.ativo:
		return
	combate.cancelar()
	combate.restaurar_poses()
	if faca.tem_faca() and enigmas.inventario.equipado("maos") != "faca":
		enigmas.inventario.equipar("faca")
		if enigmas.inventario.equipado("maos") != "faca":
			avisar("Equipe a faca no inventário [I].")
			return
	pendente = null
	faca.atacar()


func atirar() -> void:
	if fase != Fase.EXPLORAR or faca.ativo or _recarga_tiro > 0.0 or combate.preparando():
		return
	if not combate.pistola_equipada():
		avisar("Equipe a pistola com X ou pela mochila [I] para atirar." if combate.tem_pistola() else "Você não tem uma pistola.")
		return
	if mundo._movendo_caixa:
		return
	if municao <= 0:
		audio.tocar("arma-sem-municao", -6.0)
		return
	var z := _infectado_alcance()
	if z == null:
		avisar("Nenhum inimigo ao alcance. É preciso ter uma linha de tiro livre.")
		return
	# Um tiro fora de perigo imediato exige uma segunda confirmação.
	var perigo_imediato := false
	for inf in infectados.get_children():
		if inf.vivo and not inf.get_meta("decorativo", false) and inf.alerta > 0.35:
			var limite := 8.5 if bool(inf.get("bandido")) else 4.5
			if inf.position.distance_to(jogador.position) < limite:
				perigo_imediato = true
	if not perigo_imediato and _confirmar_tiro <= 0.0:
		_confirmar_tiro = 3.0
		combate.selecionado = z
		combate._manter = 3.0
		jogador.parar()
		pendente = null
		avisar("Você ainda pode evitar o combate. Pressione F novamente para atirar; o barulho atrairá infectados.")
		return
	_confirmar_tiro = 0.0
	combate.iniciar_tiro(z)


func _executar_tiro(z: Node3D) -> void:
	if fase != Fase.EXPLORAR or municao <= 0 or not combate.pistola_equipada():
		return
	if not combate.alcancavel(z) or not combate.alinhado(jogador, z.position):
		return
	_recarga_tiro = 0.8
	municao -= 1
	combate.efeito_tiro(jogador, z.global_position + Vector3(0, 1.2, 0), Color("ffe3a0"))
	var era_bandido := bool(z.get("bandido"))
	var id_bandido := str(z.get_meta("mundo_id", ""))
	z.eliminar()
	if era_bandido:
		mundo.registrar_bandidos()
		if id_bandido == "bandido_ponte":
			marcas["negociou_bandido"] = true
			marcas["bandido_morto"] = true
			conforto = clampi(conforto - 1, 0, 10)
	else:
		audio.depois("infectado-atingido", 0.08, -8.0)
		audio.depois("infectado-morte", 0.3, -10.0)
	jogador.ruido = 1.0
	camera.tremor = 0.45
	audio.tocar("tiro", -3)
	for outro in infectados.get_children():
		if outro.vivo and not outro.get_meta("decorativo", false) and outro.position.distance_to(jogador.position) < 18:
			outro.alertar()
	avisar("Você eliminou o bandido. O tiro ecoou e pode atrair infectados." if era_bandido else "O tiro ecoou. Outros infectados podem ter ouvido.")
	_salvar()


func receber_tiro(_bandido: Node3D) -> void:
	if fase != Fase.EXPLORAR:
		return
	vida = maxf(0, vida - 12)
	dano = 1
	camera.tremor = 0.55
	audio.tocar("dano", -4)
	avisar("Um bandido acertou você! Esconda-se atrás de um obstáculo ou atire com a pistola [F].")
	if vida <= 0:
		_morrer("Os bandidos mataram você.")


func receber_ataque() -> void:
	if fase != Fase.EXPLORAR:
		return
	vida = maxf(0, vida - 25)
	dano = 1
	camera.tremor = 0.8
	audio.tocar("dano", -4)
	audio.tocar("infectado-ataque", -8.0)
	avisar("Um infectado atacou você! Afaste-se ou pressione F para atirar.")
	if vida > 0:
		enigmas.ferir()
	if vida <= 0:
		_morrer("Os infectados pegaram você.")


func _alternar_furtivo() -> void:
	jogador.furtivo = not jogador.furtivo
	avisar("Modo furtivo: mais lento e silencioso." if jogador.furtivo else "Caminhada normal.")


func _comer() -> void:
	if comida > 0 and fome < 100:
		comida -= 1
		fome = minf(100, fome + 40)
		marcas["sv_frio"] = maxf(0.0, float(marcas.get("sv_frio", 0.0)) - 10.0)
		audio.coletar("comida", -10.0)
		avisar("Você comeu alguma coisa.")
		_salvar()


func _guia() -> Node3D:
	if mundo != null and (mundo.externo() or mundo.submundo()):
		return mundo.guia()
	var alvo_enigma: Node3D = enigmas.guia() if enigmas else null
	if alvo_enigma:
		if etapa == "interior":
			if completo():
				return alvo_enigma
		elif municao >= municao_necessaria:
			return alvo_enigma
	if etapa == "cidade":
		if municao < municao_necessaria:
			for item in itens:
				if str(item.get_meta("tipo")) == "municao":
					return item
		return pontos[0] if not pontos.is_empty() else null
	if etapa == "estrada" and municao >= municao_necessaria:
		return pontos[0] if not pontos.is_empty() else null
	if etapa == "interior" and completo():
		return pontos[0] if not pontos.is_empty() else null
	var melhor: Node3D = null
	var menor := INF
	for item in itens:
		var tipo := str(item.get_meta("tipo"))
		if (etapa == "estrada" and tipo == "municao") or (etapa == "interior" and NECESSARIOS.has(tipo)):
			var d := jogador.position.distance_to(item.position)
			if d < menor:
				menor = d
				melhor = item
	return melhor


func _ir(alvo: Node3D) -> void:
	if fase != Fase.EXPLORAR or alvo == null:
		return
	pendente = alvo
	jogador.ir_para(alvo.position)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if fase == Fase.PAUSA:
				_continuar()
			elif fase == Fase.EXPLORAR:
				_pausar()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_F11:
			_tela_cheia()
			return
	if fase != Fase.EXPLORAR or faca.ativo:
		return
	if enigmas.mirando and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			enigmas.jogar_pedra(camera.ponto_no_chao(event.position))
			get_viewport().set_input_as_handled()
			return
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			enigmas.mirando = false
			avisar("Você guardou a pedra.")
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if combate.selecionar_mouse(event.position):
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var escolhido: Node3D = null
		var menor := 65.0
		for n in itens + pontos:
			var altura := 1.0 if str(n.get_meta("id")) == "helena" else 0.4
			var d := camera.unproject_position(n.global_position + Vector3(0, altura, 0)).distance_to(event.position)
			if d < menor:
				menor = d
				escolhido = n
		if escolhido:
			_ir(escolhido)
		else:
			pendente = null
			var destino: Vector3 = camera.ponto_no_chao(event.position)
			jogador.ir_para(_posicao_livre(destino))
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E:
				interagir()
			KEY_F:
				atirar()
			KEY_V:
				usar_faca()
			KEY_X:
				combate.alternar_arma()
			KEY_T:
				combate.trocar_alvo()
			KEY_C:
				_alternar_furtivo()
			KEY_Q:
				_comer()
			KEY_J:
				enigmas.abrir_diario()
			KEY_I, KEY_TAB:
				enigmas.abrir_mochila()
			KEY_R:
				enigmas.preparar_pedra()
			KEY_B:
				if enigmas.aviso_sangramento.sangrando():
					if enigmas.valor("bandagens") > 0 or enigmas.valor("tecido") >= 2:
						enigmas.aviso_sangramento.tratar()
					else:
						enigmas.abrir_mochila()
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_A:
				interagir()
			JOY_BUTTON_X:
				atirar()
			JOY_BUTTON_RIGHT_SHOULDER:
				combate.alternar_arma()
			JOY_BUTTON_RIGHT_STICK:
				combate.trocar_alvo()
			JOY_BUTTON_B:
				_alternar_furtivo()
			JOY_BUTTON_Y:
				_comer()
			JOY_BUTTON_START:
				_pausar()
			JOY_BUTTON_BACK:
				enigmas.abrir_mochila()
			JOY_BUTTON_LEFT_SHOULDER:
				enigmas.abrir_diario()


func _tela_cheia() -> void:
	if OS.has_feature("web"):
		return
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _salvar() -> void:
	if mundo != null and jogador != null and mapa != null:
		mundo.registrar_bandidos()
		if mundo.externo():
			marcas["mundo_pos"] = [jogador.position.x, jogador.position.z]
		for inf in infectados.get_children():
			if is_instance_valid(inf) and inf.has_meta("mundo_id") and not inf.vivo:
				if not marcas.has("mortos"):
					marcas["mortos"] = {}
				marcas["mortos"][str(inf.get_meta("mundo_id"))] = true
	# Durante uma sequência narrativa, o ponto salvo retoma o início daquela etapa.
	var dados := {
		"etapa": etapa, "municao": municao, "vida": vida, "fome": fome,
		"comida": comida, "conforto": conforto, "conforto_escolhas": conforto_escolhas,
		"tempo": tempo, "coletados": coletados, "inventario": inventario,
		"marcas": marcas, "relacionamento": relacionamento,
	}
	var f := FileAccess.open(GameState.ARQUIVO_ATO1, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(dados))


func _carregar() -> bool:
	if not FileAccess.file_exists(GameState.ARQUIVO_ATO1):
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(GameState.ARQUIVO_ATO1))
	if not d is Dictionary:
		return false
	etapa = str(d.get("etapa", "estrada"))
	municao = int(d.get("municao", 0))
	vida = float(d.get("vida", 100))
	fome = float(d.get("fome", 85))
	comida = int(d.get("comida", 1))
	conforto = int(d.get("conforto", 2))
	conforto_escolhas = int(d.get("conforto_escolhas", 0))
	tempo = float(d.get("tempo", 0))
	coletados = d.get("coletados", [])
	inventario = d.get("inventario", {})
	marcas = d.get("marcas", {})
	relacionamento = str(d.get("relacionamento", ""))
	mundo.migrar_salvamento()
	mundo_restaurar = mundo.externo()
	return true


func _restaurar() -> void:
	if etapa in ["farmacia", "casa"]:
		mundo.criar_submundo(etapa)
		_explorar()
	elif etapa == "cidade":
		_criar_cidade()
		_explorar()
		if coletados.is_empty() and tempo <= 0.0:
			mostrar("01")
	elif etapa == "estrada":
		_criar_estrada()
		_explorar()
		if coletados.is_empty() and tempo <= 0.0:
			mostrar("01")
	else:
		_criar_interior()
		_explorar()
		match etapa:
			"noite":
				mostrar("06")
			"manha":
				mostrar("11")
			"fim":
				_mostrar_fim()
			_:
				if not marcas.has("chegou"):
					mostrar("03")


func _criar_ui() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 5
	add_child(camada)
	ui = Estilo.raiz(camada)

	var tela := ColorRect.new()
	tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atmosfera = ShaderMaterial.new()
	atmosfera.shader = load("res://assets/shaders/atmosfera.gdshader")
	tela.material = atmosfera
	ui.add_child(tela)

	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)

	var painel := PanelContainer.new()
	painel.position = Vector2(28, 26)
	painel.custom_minimum_size = Vector2(560, 0)
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(painel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(col)
	var linha := HBoxContainer.new()
	col.add_child(linha)
	var nome := Estilo.texto(linha, "PRESA", 42, Estilo.OSSO, true)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status = Estilo.texto(linha, "", 22)
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 18)
	col.add_child(stats)
	barra_vida = _barra(stats, "Vida", Color("b96b48"))
	barra_fome = _barra(stats, "Fome", Color("c9ad68"))

	enigmas = preload("res://scripts/ato1/Enigmas.gd").new()
	enigmas.z = self
	add_child(enigmas)
	mundo = preload("res://scripts/ato1/Mundo.gd").new()
	mundo.z = self
	add_child(mundo)
	enigmas.inventario = preload("res://scripts/ato1/Inventario.gd").new()
	enigmas.inventario.z = self
	enigmas.inventario.e = enigmas
	faca = preload("res://scripts/ato1/Faca.gd").new()
	faca.z = self
	add_child(faca)
	combate = preload("res://scripts/ato1/Combate.gd").new()
	combate.name = "Combate"
	combate.z = self
	add_child(combate)
	enigmas.status_sobrevivencia = Estilo.texto(col, "", 20, Estilo.SUAVE)
	var extras := HBoxContainer.new()
	extras.add_theme_constant_override("separation", 10)
	col.add_child(extras)
	for dados in [["Diário [J]", enigmas.abrir_diario], ["Mochila [I]", enigmas.abrir_mochila], ["Distrair [R]", enigmas.preparar_pedra]]:
		var extra := Estilo.botao(extras, str(dados[0]), dados[1])
		extra.custom_minimum_size = Vector2(0, 44)
		extra.add_theme_font_size_override("font_size", 19)

	var missao := PanelContainer.new()
	missao.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	missao.offset_left = -568
	missao.offset_right = -28
	missao.offset_top = 26
	missao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(missao)
	var mc := VBoxContainer.new()
	mc.add_theme_constant_override("separation", 8)
	missao.add_child(mc)
	Estilo.texto(mc, "ATO 1 — UMA NOITE NO POSTO", 30, Color("e8c997"), true)
	objetivos = Estilo.paragrafo(mc, "", 22)
	objetivos.custom_minimum_size.x = 496
	objetivos.minimum_size_changed.connect(_ajustar_painel_missao, CONNECT_DEFERRED)

	aviso = Estilo.paragrafo(hud, "", 25, Color("f0d6a8"))
	aviso.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	aviso.offset_left = 300
	aviso.offset_right = -300
	aviso.offset_top = -190
	aviso.offset_bottom = -120
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	aviso.add_theme_color_override("font_outline_color", Color.BLACK)
	aviso.add_theme_constant_override("outline_size", 10)

	var baixo := HBoxContainer.new()
	baixo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	baixo.offset_left = 28
	baixo.offset_right = -28
	baixo.offset_top = -100
	baixo.offset_bottom = -28
	baixo.alignment = BoxContainer.ALIGNMENT_CENTER
	baixo.add_theme_constant_override("separation", 12)
	baixo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(baixo)
	botao_acao = Estilo.botao(baixo, "", interagir, true)
	botao_guia = Estilo.botao(baixo, "", func(): _ir(_guia()))
	botao_furtivo = Estilo.botao(baixo, "", _alternar_furtivo)
	botao_faca = Estilo.botao(baixo, "Faca [V]", usar_faca)
	botao_tiro = Estilo.botao(baixo, "Atirar [F]", combate.botao)
	Estilo.botao(baixo, "Comer [Q]", _comer)
	Estilo.botao(baixo, "Pausa [Esc]", _pausar)
	for b in baixo.get_children():
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size = Vector2(165, 64)
		b.add_theme_font_size_override("font_size", 22)

	enigmas.aviso_sangramento = preload("res://scripts/ato1/Sangramento.gd").new()
	enigmas.aviso_sangramento.z = self
	enigmas.aviso_sangramento.e = enigmas
	hud.add_child(enigmas.aviso_sangramento)

	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.visible = false
	ui.add_child(modal)


func _ajustar_painel_missao() -> void:
	if objetivos == null or not is_instance_valid(objetivos):
		return
	var painel := objetivos.get_parent().get_parent() as Control
	painel.offset_left = -568
	painel.offset_right = -28
	painel.offset_top = 26
	painel.offset_bottom = 26 + painel.get_combined_minimum_size().y


func _barra(pai: Node, nome: String, cor: Color) -> ProgressBar:
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pai.add_child(c)
	Estilo.texto(c, nome, 19, Estilo.SUAVE)
	return Estilo.barra(c, cor)


func _atualizar_ui() -> void:
	status.text = "Munição %d    Comida %d" % [municao, comida]
	barra_vida.value = vida
	barra_fome.value = fome
	var rotulo_vida := barra_vida.get_parent().get_child(0) as Label
	var sangrando := bool(marcas.get("sv_sangrando", false))
	rotulo_vida.text = "Vida %d" % ceili(vida)
	rotulo_vida.add_theme_color_override("font_color", Color("ff796b") if sangrando else Estilo.SUAVE)
	if mundo.externo() or mundo.submundo():
		objetivos.text = mundo.objetivo()
		if mundo.feito("tomas_conheceu"):
			var secundarias: Array[String] = []
			if not mundo.feito("tomas_insulina"):
				secundarias.append("Levar insulina a Tomás")
			if not mundo.feito("tomas_foto"):
				secundarias.append("Encontrar a foto de Clara")
			if not secundarias.is_empty():
				objetivos.text += "\n\nSecundárias: " + " · ".join(secundarias)
	elif not etapa.begins_with("ato2-"):
		objetivos.text = "Cama: papelão %d/2 · almofada %d/1\nCobertores: %d/2\nLuz: lampião %d/1 · pilhas %d/2\nProteção: tábuas %d/2 · corrente %d/1\nConforto de Helena: %d/10\n%s" % [
			int(inventario.get("papelao", 0)), int(inventario.get("almofada", 0)), int(inventario.get("cobertor", 0)),
			int(inventario.get("lampiao", 0)), int(inventario.get("pilha", 0)),
			int(inventario.get("tabua", 0)), int(inventario.get("corrente", 0)), conforto,
			("Volte até Helena no depósito." if enigmas.resolvido("interior") else "Os materiais estão prontos.") if completo() else "Leve os materiais para Helena."
		]
		if not enigmas.resolvido("deposito"):
			objetivos.text += "\nTábuas, corrente e pilhas estão no armário da oficina."
		enigmas.atualizar_objetivo()
	if mundo.externo() or mundo.submundo():
		enigmas.atualizar_objetivo_sobrevivencia()
	aviso.visible = _tempo_aviso > 0 and fase == Fase.EXPLORAR
	var p := _ponto_perto()
	var item: Node3D = enigmas.inventario.item_perto()
	var usar_item := item != null and (p == null or jogador.position.distance_to(item.position) <= jogador.position.distance_to(p.position) + 0.3)
	botao_acao.visible = p != null or usar_item
	if usar_item:
		botao_acao.text = "Vasculhar [E]"
	elif p:
		var acoes := {"entrada": "Entrar no posto", "helena": "Falar com Helena", "saida_cidade": "Abrir portão", "cidade": "Ir à cidade", "memoria_cidade": "Examinar mochila"}
		botao_acao.text = str(acoes.get(str(p.get_meta("id")), "Interagir")) + " [E]"
		var id_ponto := str(p.get_meta("id"))
		if id_ponto.begins_with("pista:"):
			botao_acao.text = "Ler pista [E]"
		elif id_ponto.begins_with("cache:") or id_ponto.begins_with("enigma:"):
			botao_acao.text = "Examinar [E]"
		elif id_ponto.begins_with("mundo:"):
			botao_acao.text = str(p.get_meta("acao")) + " [E]"
	var g := _guia()
	botao_guia.visible = g != null and not botao_acao.visible
	if g:
		var nome: String = mundo.nome_guia(g)
		var especial: String = enigmas.nome_guia(g)
		if especial != "":
			nome = especial
		botao_guia.text = "%s · %d m" % [nome, int(round(jogador.position.distance_to(g.position)))]
	botao_faca.visible = faca.tem_faca()
	botao_faca.disabled = faca.ativo or faca.alvo() == null
	botao_furtivo.text = "Furtivo [C]: " + ("sim" if jogador.furtivo else "não")
	if combate.pistola_equipada():
		botao_tiro.text = "Mirando..." if combate.preparando() else "Atirar [F]"
		botao_tiro.disabled = municao <= 0 or _infectado_alcance() == null or combate.preparando()
	else:
		botao_tiro.text = "Pistola [X]"
		botao_tiro.disabled = not combate.tem_pistola() or faca.ativo
	botao_tiro.tooltip_text = "X alterna entre pistola e faca. T ou botão direito escolhe o alvo."
	var tamanho := ui.size
	var centro := camera.unproject_position(jogador.global_position + Vector3(0, 0.8, 0))
	atmosfera.set_shader_parameter("centro", centro / tamanho)
	atmosfera.set_shader_parameter("aspecto", tamanho.x / maxf(1, tamanho.y))
	atmosfera.set_shader_parameter("dano", dano)


func avisar(msg: String) -> void:
	if aviso:
		aviso.text = msg
		_tempo_aviso = 4.0
		if is_instance_valid(audio) and audio.narracao:
			audio.narracao.aviso(self, msg)


func _abrir_modal(titulo: String, texto: String) -> VBoxContainer:
	for c in modal.get_children():
		c.hide()
		c.queue_free()
	modal.visible = true
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.025, 0.018, 0.75)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(centro)
	var painel := PanelContainer.new()
	painel.custom_minimum_size.x = 850
	centro.add_child(painel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	painel.add_child(col)
	Estilo.texto(col, titulo, 52, Color("e8c997"), true)
	Estilo.paragrafo(col, texto, 26)
	return col


func _pausar() -> void:
	if fase != Fase.EXPLORAR:
		return
	fase = Fase.PAUSA
	jogador.parar()
	var col := _abrir_modal("PAUSA", "O progresso é salvo automaticamente durante a exploração.")
	Estilo.botao(col, "Continuar", _continuar, true)
	if not OS.has_feature("web"):
		Estilo.botao(col, "Alternar tela cheia [F11]", _tela_cheia)
	Estilo.botao(col, "Salvar e voltar ao menu", func():
		_salvar()
		_menu()
	)


func _continuar() -> void:
	modal.visible = false
	fase = Fase.EXPLORAR


func _morrer(motivo: String) -> void:
	fase = Fase.FIM
	jogador.parar()
	var col := _abrir_modal("VOCÊ NÃO VOLTOU", motivo + "\nVocê pode tentar novamente a partir do último ponto salvo.")
	if motivo.contains("fome"):
		audio.narracao.efeito(self, motivo, "narracao/fome.ogg")
	elif motivo.contains("frio"):
		audio.narracao.efeito(self, motivo, "narracao/vento.ogg")
	elif motivo.contains("sangramento"):
		audio.narracao.efeito(self, motivo, "narracao/coracao.ogg")
	Estilo.botao(col, "Tentar novamente", func():
		if _carregar():
			vida = maxf(vida, 60.0)
			fome = maxf(fome, 50.0)
			enigmas.recuperar()
			modal.visible = false
			audio.iniciar_ambiente()
			_restaurar()
	, true)
	Estilo.botao(col, "Menu inicial", _menu)


func _mostrar_fim() -> void:
	fase = Fase.FIM
	get_viewport().disable_3d = false
	hud.visible = false
	var final := "Helena e você seguem como amigos em direção à ponte."
	if relacionamento == "namoro":
		final = "Helena segura sua mão enquanto vocês seguem em direção à ponte."
	elif relacionamento == "calma":
		final = "Helena caminha ao seu lado. Vocês decidiram dar tempo ao que começaram a sentir."
	var col := _abrir_modal("FIM DO ATO 1", final + "\n\nPróximo destino: a clínica do outro lado da ponte.")
	audio.narracao.efeito(self, final, "narracao/passos.ogg")
	Estilo.botao(col, "Continuar — Ato 2: a clínica", func():
		_salvar()
		GameState.ato1_continuar = true
		_trocar("res://scenes/Ato2.tscn")
	, true)
	Estilo.botao(col, "Jogar o Ato 1 novamente", func():
		GameState.ato1_continuar = false
		_trocar("res://scenes/Ato1.tscn")
	)
	Estilo.botao(col, "Menu inicial", _menu)


func _menu() -> void:
	_trocar("res://scenes/Menu.tscn")


func _trocar(caminho: String) -> void:
	await get_tree().process_frame
	if is_inside_tree():
		get_tree().change_scene_to_file(caminho)


func _exit_tree() -> void:
	if get_viewport():
		get_viewport().disable_3d = false
