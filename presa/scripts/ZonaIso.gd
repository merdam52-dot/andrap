extends Node3D
## Cena principal: liga câmera, personagens, saque, infectados e história.
## Abra scenes/ZonaIso.tscn para ver todos esses nós.

enum Fase { INTRO, EXPLORAR, DIALOGO, FIM }

@onready var cenario: Node3D = $Cenario
@onready var jogador: Personagem = $Jogador
@onready var lia: Personagem = $Lia
@onready var rafa: Personagem = $Rafa
@onready var helena: Personagem = $Helena
@onready var camera: Camera3D = $CameraIso
@onready var infectados: Node3D = $Infectados
@onready var suprimentos: Node3D = $Suprimentos
@onready var abrigo: Marker3D = $Abrigo
@onready var audio: Node = $Audio

var fase := Fase.INTRO
var grade := AStarGrid2D.new()
var ui: CanvasLayer
var _pendente: Node3D = null
var _dano := 0.0
var _marcador: MeshInstance3D
var _anel: MeshInstance3D
var _arrastando := false
var _batimento := 0.0
var _ultimo_passo := 0.0

const CENA_INFECTADO := preload("res://scenes/Infectado.tscn")


func _ready() -> void:
	GameState.nova_partida()
	_criar_grade()
	for p in [jogador, lia, rafa]:
		p.zona = self
	for z in infectados.get_children():
		z.zona = self
	camera.alvo = jogador

	ui = preload("res://scripts/Interface.gd").new()
	ui.name = "Interface"
	add_child(ui)
	ui.iniciar(self)
	helena.iniciar(self)

	_criar_marcadores()
	audio.iniciar_ambiente()
	fase = Fase.INTRO
	ui.mostrar_dialogo(Episodio1.abertura(), _comecar_exploracao)


func _comecar_exploracao() -> void:
	fase = Fase.EXPLORAR
	avisar("Use WASD ou clique no chão para andar. Há uma sobrevivente perto da tenda do abrigo.")


func _criar_grade() -> void:
	grade.region = Rect2i(-23, -23, 47, 47)
	grade.cell_size = Vector2(0.5, 0.5)
	grade.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grade.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grade.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grade.update()
	for x in range(-23, 24):
		for y in range(-23, 24):
			var p := Vector3(x * 0.5, 0, y * 0.5)
			grade.set_point_solid(Vector2i(x, y), not livre(p))


func livre(p: Vector3) -> bool:
	if absf(p.x) > 11.4 or absf(p.z) > 11.4:
		return false
	for r in cenario.obstaculos:
		if r.grow(0.28).has_point(Vector2(p.x, p.z)):
			return false
	return true


func _celula(p: Vector3) -> Vector2i:
	var c := Vector2i(clampi(roundi(p.x * 2.0), -23, 23), clampi(roundi(p.z * 2.0), -23, 23))
	if not grade.is_point_solid(c):
		return c
	for raio in range(1, 12):
		var melhor := c
		var menor := INF
		for x in range(-raio, raio + 1):
			for y in range(-raio, raio + 1):
				if absi(x) != raio and absi(y) != raio:
					continue
				var n := c + Vector2i(x, y)
				if grade.is_in_boundsv(n) and not grade.is_point_solid(n):
					var d := Vector2(n - c).length_squared()
					if d < menor:
						menor = d
						melhor = n
		if menor < INF:
			return melhor
	return c


func calcular_caminho(origem: Vector3, destino: Vector3) -> PackedVector3Array:
	var inicio := _celula(origem)
	var fim := _celula(destino)
	var pontos := grade.get_id_path(inicio, fim)
	var resultado := PackedVector3Array()
	if pontos.is_empty():
		return resultado
	for i in range(1, pontos.size()):
		resultado.append(Vector3(pontos[i].x * 0.5, 0, pontos[i].y * 0.5))
	if livre(destino):
		if resultado.is_empty():
			resultado.append(Vector3(destino.x, 0, destino.z))
		else:
			resultado[resultado.size() - 1] = Vector3(destino.x, 0, destino.z)

	# Remove pontos intermediários quando há linha reta livre.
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
	return 8.5 if GameState.fome > 25.0 else 6.5


func _process(dt: float) -> void:
	_dano = maxf(0.0, _dano - dt * 1.5)
	_atualizar_visuais()
	if fase != Fase.EXPLORAR:
		return
	dt = minf(dt, 0.1)
	GameState.tempo += dt

	var teclado := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		teclado.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		teclado.y += 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		teclado.x += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		teclado.x -= 1
	# Converte as teclas da tela para as direções do chão isométrico.
	var direcao := Vector3(teclado.x + teclado.y, 0, -teclado.x + teclado.y)
	if direcao.length() > 0:
		_pendente = null
	jogador.atualizar(dt, direcao)
	lia.atualizar(dt)

	GameState.fome = maxf(0.0, GameState.fome - dt * 0.32)
	if GameState.fome <= 0.0:
		GameState.vida -= dt * 3.0
		if GameState.vida <= 0:
			morrer("Você morreu de fome")
			return

	for s in suprimentos.get_children():
		if not s.coletado and jogador.position.distance_to(s.position) < 0.85:
			s.coletar()
			audio.coletar(s.tipo, -6.0)
			avisar("+%d %s" % [s.quantidade, GameState.nome_item(s.tipo)])

	if _pendente != null:
		if not is_instance_valid(_pendente) or (_pendente in suprimentos.get_children() and _pendente.coletado):
			_pendente = null
		elif jogador.position.distance_to(_pendente.position) < 1.8:
			var alvo := _pendente
			_pendente = null
			if alvo == rafa or alvo == abrigo or alvo == helena:
				interagir(alvo)

	if fase != Fase.EXPLORAR:
		return

	var perigo := 0.0
	for z in infectados.get_children():
		z.atualizar(dt)
		if fase != Fase.EXPLORAR:
			return
		if z.vivo and z.alerta > 0.35:
			perigo = maxf(perigo, clampf(1.0 - z.position.distance_to(jogador.position) / 8.0, 0.0, 1.0))

	_batimento -= dt
	if (perigo > 0.25 or GameState.vida < 35.0) and _batimento <= 0.0:
		audio.tocar("coracao", -12.0)
		_batimento = lerpf(1.1, 0.55, perigo)
	ui.definir_perigo(perigo)


func _unhandled_input(event: InputEvent) -> void:
	if fase != Fase.EXPLORAR:
		_arrastando = false
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E:
				interagir()
			KEY_F:
				atirar()
			KEY_C:
				alternar_furtivo()
			KEY_TAB, KEY_I:
				abrir_mochila()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_arrastando = event.pressed
		if event.pressed:
			tocar(event.position)
	elif event is InputEventMouseMotion and _arrastando:
		_pendente = null
		mover_para(camera.ponto_no_chao(event.position))


func tocar(tela: Vector2) -> void:
	# Tocar diretamente em um objeto faz o personagem ir até ele.
	var candidatos: Array[Node3D] = []
	for s in suprimentos.get_children():
		if not s.coletado and s.visible:
			candidatos.append(s)
	if GameState.escolha == "":
		candidatos.append(rafa)
	else:
		candidatos.append(abrigo)
	candidatos.append(helena)
	var escolhido: Node3D = null
	var menor := 65.0
	for c in candidatos:
		var altura := 1.0 if c == rafa or c == helena else 0.35
		var d := camera.unproject_position(c.global_position + Vector3(0, altura, 0)).distance_to(tela)
		if d < menor:
			menor = d
			escolhido = c
	if escolhido != null:
		_pendente = escolhido
		mover_para(escolhido.position)
	else:
		_pendente = null
		mover_para(camera.ponto_no_chao(tela))


func mover_para(destino: Vector3) -> void:
	destino.x = clampf(destino.x, -11.2, 11.2)
	destino.z = clampf(destino.z, -11.2, 11.2)
	destino.y = 0
	jogador.ir_para(destino)
	_marcador.position = destino + Vector3(0, 0.035, 0)
	_marcador.visible = true


func alvo_interacao() -> Node3D:
	if helena.perto():
		var outro: Node3D = rafa if GameState.escolha == "" else abrigo
		var distancia_outro: float = jogador.position.distance_to(outro.position)
		if distancia_outro >= 2.0 or jogador.position.distance_to(helena.position) <= distancia_outro:
			return helena
	if GameState.escolha == "" and jogador.position.distance_to(rafa.position) < 2.0:
		return rafa
	if GameState.escolha != "" and jogador.position.distance_to(abrigo.position) < 2.0:
		return abrigo
	return null


func interagir(alvo: Node3D = null) -> void:
	if fase != Fase.EXPLORAR:
		return
	if alvo == null:
		alvo = alvo_interacao()
	if alvo == helena:
		helena.conversar()
	elif alvo == rafa and GameState.escolha == "":
		_congelar()
		var opcoes := [
			{"id": "trocar", "texto": "Trocar 1 remédio por 2 comidas", "ativo": GameState.remedios > 0},
			{"id": "recusar", "texto": "Recusar e guardar o remédio", "ativo": true},
			{"id": "roubar", "texto": "Tomar a comida à força", "ativo": true},
		]
		var falas := Episodio1.rafa()
		if GameState.remedios == 0:
			falas.append(Episodio1.fala("Você", "Eu não tenho remédio comigo. Ainda preciso procurar no posto."))
			opcoes.append({"id": "voltar", "texto": "Voltar depois com um remédio", "ativo": true})
		ui.mostrar_dialogo(falas, _escolher, opcoes)
	elif alvo == abrigo and GameState.escolha != "":
		_congelar()
		if GameState.remedios > 0:
			ui.mostrar_dialogo(
				[Episodio1.fala("Lia", "Chegamos. Meu braço está piorando... mas esse remédio pode fazer falta na estrada.")],
				_decidir_abrigo,
				[
					{"id": "tratar", "texto": "Tratar o braço de Lia", "ativo": true},
					{"id": "guardar", "texto": "Guardar o remédio para a viagem", "ativo": true},
				]
			)
		else:
			ui.mostrar_dialogo(
				[Episodio1.fala("Lia", "Tranque a porta. Amanhã a gente decide como chegar à ponte.")],
				func(_id: String): concluir()
			)


func _congelar() -> void:
	fase = Fase.DIALOGO
	_arrastando = false
	_pendente = null
	jogador.parar()
	lia.parar()
	for z in infectados.get_children():
		z.movendo = false


func _escolher(id: String) -> void:
	match id:
		"voltar":
			fase = Fase.EXPLORAR
			return
		"trocar":
			if GameState.remedios <= 0:
				fase = Fase.EXPLORAR
				return
			GameState.adicionar("remedios", -1)
			GameState.adicionar("comida", 2)
			GameState.mudar_confianca(1)
		"recusar":
			GameState.mudar_confianca(-1)
			_criar_infectado(Vector3(-5.0, 0, 8.8))
			_criar_infectado(Vector3(-10.0, 0, 2.5))
			for z in infectados.get_children():
				if z.position.distance_to(jogador.position) < 10.0:
					z.alertar()
			audio.tocar("alerta", -5.0)
		"roubar":
			GameState.adicionar("comida", 2)
			GameState.mudar_confianca(-2)
			GameState.vida = maxf(10.0, GameState.vida - 20.0)
			_dano = 0.6
			camera.tremor = 0.6
			audio.tocar("dano", -5.0)
	GameState.escolha = id
	GameState.mudou.emit()
	ui.mostrar_dialogo(Episodio1.consequencia(id), func(_escolha: String):
		fase = Fase.EXPLORAR
		avisar("Volte ao abrigo com Lia.")
	)


func _decidir_abrigo(id: String) -> void:
	if id == "tratar" and GameState.remedios > 0:
		GameState.adicionar("remedios", -1)
		GameState.vida_lia = minf(100.0, GameState.vida_lia + 45.0)
		GameState.lia_tratada = true
		GameState.mudar_confianca(1)
	concluir()


func concluir() -> void:
	fase = Fase.FIM
	_congelar_final()
	GameState.registrar(true)
	audio.parar_ambiente()
	ui.mostrar_final()


func _congelar_final() -> void:
	jogador.parar()
	lia.parar()
	for z in infectados.get_children():
		z.movendo = false


func receber_ataque() -> void:
	if fase != Fase.EXPLORAR:
		return
	GameState.vida = maxf(0.0, GameState.vida - 25.0)
	_dano = 1.0
	camera.tremor = 0.8
	audio.tocar("dano", -4.0)
	audio.tocar("infectado-ataque", -8.0)
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(120)
	avisar("Um infectado atacou você! Afaste-se ou atire.")
	if GameState.vida <= 0:
		morrer("Os infectados pegaram você")


func infectado_ao_alcance() -> Node3D:
	var melhor: Node3D = null
	var menor := 6.5
	for z in infectados.get_children():
		if z.vivo:
			var d: float = z.position.distance_to(jogador.position)
			if d < menor:
				menor = d
				melhor = z
	return melhor


func atirar() -> void:
	if fase != Fase.EXPLORAR:
		return
	if GameState.municao <= 0:
		audio.tocar("arma-sem-municao", -6.0)
		return
	var z := infectado_ao_alcance()
	if z == null:
		return
	GameState.adicionar("municao", -1)
	var dir: Vector3 = z.position - jogador.position
	jogador.virar(dir.normalized(), 1.0)
	z.eliminar()
	audio.depois("infectado-atingido", 0.08, -8.0)
	audio.depois("infectado-morte", 0.3, -10.0)
	jogador.ruido = 1.0
	camera.tremor = 0.45
	audio.tocar("tiro", -3.0)
	for outro in infectados.get_children():
		if outro.vivo and outro.position.distance_to(jogador.position) < 9.0:
			outro.alertar()
	avisar("O tiro ecoou. Outros infectados podem ter ouvido.")


func abrir_mochila() -> void:
	if fase != Fase.EXPLORAR:
		return
	_congelar()
	ui.mostrar_mochila()


func usar(acao: String) -> void:
	match acao:
		"comer":
			if GameState.comida > 0 and GameState.fome < 100.0:
				GameState.adicionar("comida", -1)
				GameState.fome = minf(100.0, GameState.fome + 40.0)
		"dividir":
			if GameState.comida > 0:
				GameState.adicionar("comida", -1)
				GameState.vida_lia = minf(100.0, GameState.vida_lia + 10.0)
				if not GameState.alimentou_lia:
					GameState.alimentou_lia = true
					GameState.mudar_confianca(1)
		"curar":
			if GameState.remedios > 0 and GameState.vida < 100.0:
				GameState.adicionar("remedios", -1)
				GameState.vida = minf(100.0, GameState.vida + 50.0)
	audio.tocar("coleta", -10.0)
	GameState.mudou.emit()
	ui.mostrar_mochila()


func fechar_mochila() -> void:
	fase = Fase.EXPLORAR
	ui.fechar_modal()


func alternar_furtivo() -> void:
	jogador.furtivo = not jogador.furtivo
	avisar("Modo furtivo: mais lento e silencioso." if jogador.furtivo else "Caminhada normal: mais rápida, mas faz barulho.")


func morrer(motivo: String) -> void:
	if fase == Fase.FIM:
		return
	fase = Fase.FIM
	_congelar_final()
	GameState.motivo_morte = motivo
	GameState.registrar(false)
	audio.parar_ambiente()
	ui.mostrar_morte()


func _criar_infectado(pos: Vector3) -> void:
	var z := CENA_INFECTADO.instantiate()
	z.position = pos
	z.zona = self
	infectados.add_child(z)


func objetivo() -> String:
	if GameState.escolha != "":
		return "Volte ao abrigo com Lia"
	if GameState.remedios == 0:
		return "Procure remédio para Lia no posto"
	return "Investigue a oficina: há alguém esperando"


func avisar(mensagem: String) -> void:
	if ui:
		ui.avisar(mensagem)


func _anel_malha(raio: float, espessura: float, cor: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = raio - espessura
	t.outer_radius = raio
	t.rings = 48
	t.ring_segments = 4
	n.mesh = t
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = cor
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.scale.y = 0.08
	return n


func _criar_marcadores() -> void:
	_marcador = _anel_malha(0.32, 0.06, Color(0.9, 0.82, 0.6, 0.8))
	add_child(_marcador)
	_marcador.visible = false
	_anel = _anel_malha(1.0, 0.025, Color(0.85, 0.65, 0.35, 0.45))
	jogador.add_child(_anel)
	_anel.position.y = 0.04

	var marca := _anel_malha(1.25, 0.06, Color(0.65, 0.75, 0.48, 0.65))
	abrigo.add_child(marca)
	marca.position.y = 0.04
	var rotulo_abrigo := Arte.etiqueta(abrigo, "Abrigo", 1.0, "c4cfaa")
	rotulo_abrigo.position += Vector3(2.5, 0, 2.0)

	var lanterna := SpotLight3D.new()
	lanterna.name = "Lanterna"
	lanterna.position = Vector3(0, 1.5, 0)
	lanterna.light_color = Color("ffe6b8")
	lanterna.light_energy = 2.0
	lanterna.spot_range = 7.0
	lanterna.spot_angle = 38.0
	jogador.modelo.add_child(lanterna)
	lanterna.rotation_degrees = Vector3(-25, 180, 0)
	Arte.luz(jogador, Vector3(0, 2.0, 0), "f3dfb5", 0.65, 4.0)


func _atualizar_visuais() -> void:
	if _anel == null:
		return
	# Esconde árvores que ficam entre a câmera e o jogador.
	var tela_jogador := camera.unproject_position(jogador.global_position + Vector3(0, 1, 0))
	for arvore in cenario.get_children():
		if not str(arvore.name).begins_with("Arvore"):
			continue
		var delta: Vector3 = arvore.position - jogador.position
		var na_frente := delta.x + delta.z > 0.0
		var centro := camera.unproject_position(arvore.global_position + Vector3(0, 2.0 * arvore.scale.y, 0))
		var d := (centro - tela_jogador) / Vector2(100.0 * arvore.scale.x, 190.0 * arvore.scale.y)
		arvore.visible = not (na_frente and d.length() < 1.0)
	var r: float = 0.45 + jogador.ruido * 1.65
	_anel.scale = Vector3(r, 0.08, r)
	_anel.visible = jogador.ruido > 0.05
	if jogador.caminho.is_empty():
		_marcador.visible = false
	for s in suprimentos.get_children():
		if not s.coletado:
			s.visible = s.position.distance_to(jogador.position) < raio_visao() + 1.0

	# Evita que nomes e alertas fiquem sobre os controles da interface.
	var altura_tela := get_viewport().get_visible_rect().size.y
	for rotulo in find_children("*", "Label3D", true, false):
		var y := camera.unproject_position(rotulo.global_position).y
		rotulo.modulate.a = 0.0 if y < 40.0 or y > altura_tela - 100.0 else 1.0
		rotulo.outline_modulate.a = 0.0 if rotulo.modulate.a == 0.0 else 0.9
