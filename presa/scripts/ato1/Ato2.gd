extends "res://scripts/ato1/Ato1.gd"
## Abertura do Ato 2: travessia da ponte e chegada à clínica.

var marina: Personagem
var _seguir := 0.0
var _titulo_missao: Label


func _etapa_mapa() -> String:
	return "ato2-ponte"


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
	camera.zoom = 23.0
	add_child(camera)
	_criar_ui()
	for l in hud.find_children("*", "Label", true, false):
		if l.text == "ATO 1 — UMA NOITE NO POSTO":
			l.text = "ATO 2 — A CLÍNICA"
			_titulo_missao = l
	dialogo = preload("res://scripts/ato1/DialogoAto1.gd").new()
	dialogo.zona = self
	add_child(dialogo)
	dialogo.terminou.connect(_dialogo_terminou)

	var carregou := _carregar()
	GameState.ato1_continuar = false
	if carregou and etapa.begins_with("ato2"):
		_restaurar()
	else:
		if not carregou:
			municao = 12
		etapa = "ato2-ponte"
		for material in NECESSARIOS:
			inventario.erase(material)
		marcas.erase("mundo_pos")
		mundo_restaurar = false
		vida = maxf(vida, 70.0)
		fome = maxf(fome, 70.0)
		tempo = 0.0
		_criar_ponte()
		_salvar()
		mostrar("a2-01")


func _limpar_mapa() -> void:
	if camera:
		camera.alvo = jogador
	marina = null
	super._limpar_mapa()


func livre(p: Vector3) -> bool:
	return super.livre(p)


func _luz_do_dia(interior: bool = false) -> void:
	var we := WorldEnvironment.new()
	_ambiente = Environment.new()
	_ambiente.background_mode = Environment.BG_COLOR
	_ambiente.background_color = Color("080c12")
	_ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_ambiente.ambient_light_color = Color("7183a3")
	_ambiente.ambient_light_energy = 0.55
	_ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = _ambiente
	mapa.add_child(we)
	_sol = DirectionalLight3D.new()
	_sol.rotation_degrees = Vector3(-55, -30, 0)
	_sol.light_color = Color("8fa8cc")
	_sol.light_energy = 0.72
	_sol.shadow_enabled = true
	mapa.add_child(_sol)


func _companheira(pos: Vector3) -> void:
	helena = Personagem.new()
	helena.aparencia = "helena"
	helena.nome = "Helena"
	helena.position = pos
	helena.zona = self
	add_child(helena)


func _arvore(pos: Vector3, escala: float = 1.0) -> void:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	mapa.add_child(n)
	Arte.ilustracao(n, "arvore", Vector3.ZERO, 3.0, pos.x > 0, 0.48)
	obstaculos.append(Rect2(Vector2(pos.x - 0.25, pos.z - 0.25), Vector2(0.5, 0.5)))


func _rio_bloqueio(inicio: float, fim: float) -> void:
	obstaculos.append(Rect2(Vector2(inicio, 1.5), Vector2(fim - inicio, 3.0)))


func _ponte(x: float, largura: float, cor: String) -> void:
	Arte.caixa(mapa, Vector3(x, -0.10, 3.0), Vector3(largura, 0.22, 4.0), cor)
	for lado in [-1, 1]:
		var bx: float = x + lado * (largura * 0.5 - 0.08)
		Arte.caixa(mapa, Vector3(bx, 0.65, 3.0), Vector3(0.12, 0.12, 4.0), "6e5b43")
		for z in [1.2, 3.0, 4.8]:
			Arte.caixa(mapa, Vector3(bx, 0.35, z), Vector3(0.14, 0.75, 0.14), "5b4937")
	for i in 8:
		Arte.caixa(mapa, Vector3(x, 0.015, 1.25 + i * 0.5), Vector3(largura - 0.2, 0.02, 0.04), "514638")


func _criar_ponte() -> void:
	mundo.criar()


func _criar_ponte_anterior() -> void:
	_limpar_mapa()
	_luz_do_dia()
	Arte.caixa(mapa, Vector3(0, -0.5, 0), Vector3(100, 0.5, 100), "304e55")
	Arte.caixa(mapa, Vector3(0, -0.2, -23.5), Vector3(100, 0.4, 50), "59604a")
	Arte.caixa(mapa, Vector3(0, -0.2, 29.5), Vector3(100, 0.4, 50), "5d604b")
	Arte.caixa(mapa, Vector3(0, -0.24, 3.0), Vector3(100, 0.04, 3.0), "365d65")
	for i in 12:
		var x := -10.5 + float(i) * 1.9
		Arte.caixa(mapa, Vector3(x, -0.21, 2.2 + float(i % 3) * 0.7), Vector3(0.9, 0.01, 0.05), "64858a")
	_rio_bloqueio(-12, -4.7)
	_rio_bloqueio(-1.3, 5.3)
	_rio_bloqueio(5.3 + 2.4, 12)
	_ponte(-3.0, 3.4, "77736a")
	_ponte(6.5, 2.4, "8b7050")

	Arte.caixa(mapa, Vector3(-3, 0.005, 8.2), Vector3(3.4, 0.02, 7.4), "555650")
	Arte.caixa(mapa, Vector3(0, 0.005, -1.0), Vector3(18, 0.02, 2.4), "77776a")

	# Clínica.
	var clinica := _movel(Vector3(-1, 0, -9.0), Vector3(12, 3.2, 3.4), "b0aa96")
	Arte.caixa(clinica, Vector3(0, 3.3, 0), Vector3(12.4, 0.25, 3.8), "59615c")
	Arte.caixa(clinica, Vector3(0, 1.1, 1.73), Vector3(1.8, 2.2, 0.08), "3d5554")
	for x in [-4.5, -2.5, 2.5, 4.5]:
		Arte.caixa(clinica, Vector3(x, 1.7, 1.73), Vector3(1.3, 1.1, 0.08), "344b50")
	Arte.caixa(clinica, Vector3(0, 2.7, 1.76), Vector3(0.7, 0.2, 0.08), "9c4c3d")
	Arte.caixa(clinica, Vector3(0, 2.7, 1.77), Vector3(0.2, 0.7, 0.08), "9c4c3d")
	Arte.etiqueta(clinica, "CLÍNICA", 3.8, "e8dfc8")

	# Galpão e gerador.
	var galpao := _movel(Vector3(-9.0, 0, -5.5), Vector3(2.6, 2.2, 3.0), "6e5c46")
	Arte.caixa(galpao, Vector3(0, 2.3, 0), Vector3(2.9, 0.2, 3.3), "454b43")
	var gerador := _movel(Vector3(6.0, 0, -8.0), Vector3(1.8, 1.1, 1.2), "8b653d")
	Arte.cilindro(gerador, Vector3(0.5, 1.4, 0), 0.12, 0.6, "3d3d38")

	# Ambulância.
	var ambulancia := _movel(Vector3(8.5, 0, -3.5), Vector3(2.0, 1.7, 3.8), "c2bba5")
	Arte.caixa(ambulancia, Vector3(0, 0.9, 0), Vector3(2.03, 0.25, 3.82), "a04e40")
	Arte.caixa(ambulancia, Vector3(0, 1.3, 1.92), Vector3(1.6, 0.55, 0.04), "30434a")
	Arte.caixa(ambulancia, Vector3(0, 1.82, 0.8), Vector3(1.0, 0.2, 0.35), "a04e40")
	for x in [-1.0, 1.0]:
		for z in [-1.2, 1.2]:
			Arte.peca(ambulancia, "cilindro", Vector3(x, 0.3, z), Vector3(0.32, 0.2, 0.32), "292a27", Vector3(0, 0, 90))

	var carro := _movel(Vector3(3.0, 0, 8.5), Vector3(3.2, 0.8, 1.6), "765747")
	Arte.ocultar_pecas(carro)
	Arte.ilustracao(carro, "carro", Vector3(0.25, 0, 0.25), 3.65, false, 0.62)
	_movel(Vector3(-8.5, 0, 7.0), Vector3(1.2, 1.0, 1.2), "806444")

	# Sino pequeno junto à ponte, amarrado com uma corda.
	var sino := Node3D.new()
	sino.position = Vector3(-5.6, 0, 5.4)
	mapa.add_child(sino)
	Arte.caixa(sino, Vector3(0, 1.2, 0), Vector3(0.15, 2.4, 0.15), "5c4c38")
	Arte.caixa(sino, Vector3(0.35, 2.35, 0), Vector3(0.85, 0.12, 0.12), "5c4c38")
	Arte.peca(sino, "cone", Vector3(0.65, 1.95, 0), Vector3(0.3, 0.5, 0.3), "a58b52")

	for p in [Vector3(-10.5, 0, 10), Vector3(-10.5, 0, 0), Vector3(10.5, 0, 10.5), Vector3(10.5, 0, 6), Vector3(10.5, 0, -10), Vector3(-10.5, 0, -10), Vector3(9, 0, 0.2)]:
		_arvore(p, 0.9)

	jogador.position = Vector3(-2.0, 0, 9.5)
	jogador.parar()
	_companheira(Vector3(-0.8, 0, 10.2))
	camera.zoom = 23.0

	_ponto("clinica", "Porta da clínica", Vector3(-1, 0, -6.3), "78b5ad")
	_ponto("sino", "Sino da ponte", Vector3(-5.6, 0, 6.3), "d6b365")

	_item("fusivel", "fusível", 1, Vector3(-7.0, 0, -4.5))
	_item("antibioticos", "antibióticos", 1, Vector3(6.5, 0, -3.5))
	_item("carta", "carta", 1, Vector3(2.5, 0, -4.0))
	_item("a2-comida", "comida", 1, Vector3(-7.0, 0, 8.0))
	_item("a2-municao", "municao", 3, Vector3(7.5, 0, 6.5))
	_item("a2-remedio", "remedio", 1, Vector3(-9.0, 0, -0.5))

	_infectado(Vector3(-5.5, 0, -1.0), false)
	_infectado(Vector3(3.5, 0, -1.5), false)
	_infectado(Vector3(-8.5, 0, -2.5), false)
	for x in [-4.5, -2.5, 2.5, 4.5]:
		Arte.caixa(clinica, Vector3(x, 1.7, 1.80), Vector3(1.5, 0.14, 0.08), "5d4936", Vector3(0, 0, -12 if x < 0 else 10))
		Arte.caixa(clinica, Vector3(x, 1.4, 1.81), Vector3(1.45, 0.12, 0.08), "493c30", Vector3(0, 0, 8))
	for x in [-5.5, -3.0, 0.0, 3.0, 5.5]:
		Arte.caixa(clinica, Vector3(x, 3.46, 0), Vector3(0.12, 0.08, 3.8), "343d3b")
	Arte.caixa(clinica, Vector3(3.8, 3.46, -0.3), Vector3(2.0, 0.04, 1.8), "202522", Vector3(0, 8, 0))
	for i in 5:
		Arte.caixa(clinica, Vector3(-5.8 + i * 0.12, 0.3, 1.85), Vector3(0.5, 0.6, 0.04), "3b3b32")
	preload("res://scripts/Ruinas.gd").exterior(mapa)
	_criar_grade()
	_aplicar_fundo_sombrio("ato2-ponte-clinica")
	enigmas.preparar_mapa()


func _criar_clinica() -> void:
	_limpar_mapa()
	_luz_do_dia(true)
	Arte.caixa(mapa, Vector3(0, -0.15, 0), Vector3(22, 0.3, 17), "8b9187")
	_parede(Vector3(0, 0, -8.5), Vector3(22.4, 2.8, 0.3), "a7aa9b")
	_parede(Vector3(-11, 0, 0), Vector3(0.3, 2.8, 17), "a7aa9b")
	_parede(Vector3(11, 0, 0), Vector3(0.3, 0.65, 17), "8d9184")
	_parede(Vector3(0, 0, 8.5), Vector3(22.4, 0.65, 0.3), "8d9184")
	_parede(Vector3(2.5, 0, -5.5), Vector3(0.25, 1.5, 5.5), "969b8e")
	_parede(Vector3(2.5, 0, 5.5), Vector3(0.25, 0.8, 5.5), "969b8e")

	_movel(Vector3(-5.5, 0, 2.0), Vector3(4.0, 1.0, 1.2), "756b55")
	for x in [-8.0, -5.0]:
		var maca := _movel(Vector3(x, 0, -5.5), Vector3(1.5, 0.65, 2.8), "777f78")
		Arte.caixa(maca, Vector3(0, 0.72, 0), Vector3(1.4, 0.15, 2.7), "c6c2ad")
		Arte.caixa(maca, Vector3(0, 0.85, -0.9), Vector3(1.0, 0.12, 0.5), "ded8c4")
	for z in [-5.5, -1.5, 2.5]:
		var cadeira := _movel(Vector3(8.5, 0, z), Vector3(0.8, 0.5, 0.8), "4e6665")
		Arte.caixa(cadeira, Vector3(0.35, 0.8, 0), Vector3(0.12, 0.8, 0.8), "4e6665")
	_movel(Vector3(6.0, 0, -7.3), Vector3(3.0, 1.0, 1.0), "655b49")
	Arte.caixa(mapa, Vector3(6.0, 1.2, -7.3), Vector3(0.8, 0.4, 0.4), "343b36")
	_movel(Vector3(-9.8, 0, 5.0), Vector3(1.0, 1.8, 2.5), "7b8175")
	Arte.luz(mapa, Vector3(0, 3, 0), "ffe0ad", 0.5, 12)
	_sol.light_energy = 0.58
	_ambiente.ambient_light_energy = 0.52
	for i in 3:
		var banco := _movel(Vector3(-1.0 + i * 1.0, 0, 3.5), Vector3(0.8, 0.5, 0.7), "526b68")
		Arte.caixa(banco, Vector3(0, 0.75, 0.3), Vector3(0.8, 0.6, 0.1), "526b68")
	Arte.caixa(mapa, Vector3(-5.5, 1.03, 2.0), Vector3(0.7, 0.06, 0.5), "d5ccb0")
	Arte.caixa(mapa, Vector3(-6.8, 1.2, 2.0), Vector3(0.6, 0.4, 0.45), "3d4846")
	for x in [-8.0, -5.0, 0.0, 5.5, 8.5]:
		Arte.caixa(mapa, Vector3(x, 1.8, -8.32), Vector3(1.4, 1.0, 0.05), "526f78")
	Arte.caixa(mapa, Vector3(0, 0.015, 0), Vector3(1.8, 0.02, 15), "737f78")

	jogador.position = Vector3(0, 0, 6.5)
	jogador.parar()
	_companheira(Vector3(1.0, 0, 7.0))
	marina = Personagem.new()
	marina.aparencia = "lia"
	marina.nome = "Dra. Marina"
	marina.position = Vector3(-2.0, 0, -1.5)
	marina.zona = self
	mapa.add_child(marina)

	_ponto("radio", "Rádio do consultório", Vector3(6.0, 0, -5.8), "d6b365")
	_ponto("marina", "", marina.position, "78b5ad")
	_item("a2-comida2", "comida", 1, Vector3(-7.5, 0, 5.0))
	var centro := Node3D.new()
	centro.position = Vector3(0.3, 0, 0.8)
	mapa.add_child(centro)
	camera.alvo = centro
	camera.zoom = 28.0
	preload("res://scripts/Ruinas.gd").interior(mapa, true)
	_criar_grade()
	mundo.preparar_interiores()
	_aplicar_fundo_sombrio("ato2-clinica-interior")
	enigmas.preparar_mapa()
	if enigmas.resolvido("clinica"):
		var fundo := mapa.get_node_or_null("FundoIlustrado") as MeshInstance3D
		if fundo:
			(fundo.material_override as ShaderMaterial).set_shader_parameter("brilho", 1.3)


func _tem_suprimentos() -> bool:
	return int(inventario.get("fusível", 0)) > 0 and int(inventario.get("antibióticos", 0)) > 0


func _process(dt: float) -> void:
	super._process(dt)
	if helena == null or not is_instance_valid(helena):
		return
	if fase != Fase.EXPLORAR:
		helena.movendo = false
		return
	dt = minf(dt, 0.1)
	var distancia := helena.position.distance_to(jogador.position)
	if distancia > 12.0:
		helena.position = _posicao_livre(jogador.position)
		helena.parar()
	elif distancia > 1.6:
		_seguir -= dt
		if _seguir <= 0.0:
			_seguir = 0.3
			helena.ir_para(jogador.position)
		helena.seguir(dt, 4.2 if distancia > 3.0 else 3.2)
	else:
		helena.parar()


func _coletar(item: Node3D) -> void:
	var tipo := str(item.get_meta("tipo"))
	super._coletar(item)
	match tipo:
		"fusível":
			avisar("Você encontrou o fusível do gerador.")
		"antibióticos":
			avisar("Os antibióticos da ambulância ainda estão lacrados.")
		"carta":
			marcas["carta"] = true
			avisar("Carta de Antônio: \"Marina, cuide da minha família. Vou à estação buscar os outros.\"")
			_salvar()
		"remedio":
			marcas["remedio_clinica"] = true
			_salvar()


func _interagir_ponto(p: Node3D) -> void:
	if mundo.interagir(p):
		return
	if enigmas.interagir(p):
		return
	match str(p.get_meta("id")):
		"bandido_ponte":
			_abrir_negociacao()
		"clinica":
			if not marcas.has("marina"):
				mostrar("a2-02")
			elif not enigmas.resolvido("ponte"):
				avisar("A barreira da travessia ainda está fechada.")
			elif _tem_suprimentos():
				_entrar_clinica()
			else:
				audio.tocar("ui-erro", -10.0)
				avisar("Dra. Marina: Preciso do fusível do galpão e dos antibióticos da ambulância.")
		"sino":
			avisar("O sino está amarrado para não tocar. Há uma inscrição: \"Não soltar depois do pôr do sol.\"")
		"marina":
			if not enigmas.resolvido("clinica"):
				mundo.falar("Dra. Marina, 52 anos", "Precisamos ligar o quadro de energia. Deixei as instruções na enfermaria.")
			else:
				mundo.falar("Dra. Marina, 52 anos", "O rádio que Antônio usava está no consultório, à direita.")
		"radio":
			mostrar("a2-04")


func _entrar_clinica() -> void:
	if not enigmas.resolvido("ponte"):
		return
	enigmas.recompensa_clinica()
	marcas["retorno_ato2-clinica"] = [jogador.position.x, jogador.position.z]
	etapa = "ato2-clinica"
	_criar_clinica()
	_salvar()
	if marcas.has("clinica_intro"):
		_explorar()
	else:
		mostrar("a2-03")


func mostrar(id: String) -> void:
	var dados = JSON.parse_string(FileAccess.get_file_as_string("res://historia/Ato2.json"))
	if not dados is Dictionary or not dados.has(id):
		push_error("Cena inválida: " + id)
		return
	_congelar()
	_cena_atual = id
	hud.visible = false
	dialogo.abrir(dados[id], id)


func _dialogo_terminou(acao: String) -> void:
	match _cena_atual:
		"mundo":
			mundo.terminar_conversa(acao)
		"a2-01":
			_explorar()
			avisar("Atravesse a ponte ou a passarela e vá até a porta da clínica.")
		"a2-02":
			marcas["marina"] = true
			_salvar()
			if _tem_suprimentos() and enigmas.resolvido("ponte"):
				_entrar_clinica()
			else:
				_explorar()
				avisar("Procure o fusível perto do galpão e os antibióticos junto à ambulância.")
		"a2-03":
			marcas["clinica_intro"] = true
			_salvar()
			_explorar()
			avisar("Vá até o rádio no consultório. Você também pode conversar com a Dra. Marina.")
		"a2-04":
			marcas["transmitir"] = acao == "transmitir"
			marcas["proteger"] = acao != "transmitir"
			mostrar("a2-05")
		"a2-05":
			etapa = "ato2-fim"
			_salvar()
			_mostrar_fim()
		"neg-01":
			_resolver_negociacao(acao)
		"neg-02", "neg-03":
			_resolver_veredito(acao)


func condicao(c: String) -> bool:
	if c in ["namoro", "calma", "amizade"]:
		return relacionamento == c or (c == "amizade" and relacionamento == "")
	return super.condicao(c)


func resumo() -> String:
	return "Ato 2   •   A clínica"


func _guia() -> Node3D:
	if mundo != null:
		if mundo.externo() or mundo.submundo():
			return mundo.guia()
		var alvo: Node3D = enigmas.guia()
		return alvo if alvo else enigmas._buscar("radio")
	var alvo_enigma: Node3D = enigmas.guia() if enigmas else null
	if alvo_enigma:
		return alvo_enigma
	if etapa == "ato2-ponte":
		if marcas.has("marina") and not _tem_suprimentos():
			var melhor: Node3D = null
			var menor := INF
			for item in itens:
				if str(item.get_meta("tipo")) in ["fusível", "antibióticos"]:
					var d := jogador.position.distance_to(item.position)
					if d < menor:
						menor = d
						melhor = item
			return melhor
		return pontos[0] if not pontos.is_empty() else null
	if etapa == "ato2-clinica":
		return pontos[0] if not pontos.is_empty() else null
	return null


func _atualizar_ui() -> void:
	super._atualizar_ui()
	if etapa == "ato2-clinica":
		enigmas.atualizar_objetivo_sobrevivencia()
	var p := _ponto_perto()
	if p and botao_acao.text != "Vasculhar [E]":
		var acoes := {"clinica": "Bater na clínica", "sino": "Examinar o sino", "radio": "Ouvir o rádio", "marina": "Falar com Marina"}
		var id_ponto := str(p.get_meta("id"))
		if acoes.has(id_ponto):
			botao_acao.text = str(acoes[id_ponto]) + " [E]"


func _restaurar() -> void:
	if etapa in ["ato2-farmacia", "ato2-casa"]:
		mundo.criar_submundo(etapa)
		_explorar()
	elif etapa == "ato2-ponte":
		_criar_ponte()
		_explorar()
		if tempo <= 0.0 and coletados.is_empty():
			mostrar("a2-01")
	else:
		_criar_clinica()
		_explorar()
		if etapa == "ato2-fim":
			_mostrar_fim()
		elif not marcas.has("clinica_intro"):
			mostrar("a2-03")


func _mostrar_fim() -> void:
	fase = Fase.FIM
	get_viewport().disable_3d = false
	hud.visible = false
	var texto := "A clínica voltou a ter energia, e os sobreviventes estão protegidos."
	if marcas.get("transmitir", false):
		texto = "A mensagem chegou à estação de trem. Alguém respondeu pelo rádio."
	audio.narracao.efeito(self, texto, "narracao/radio.ogg" if marcas.get("transmitir", false) else "narracao/gerador.ogg")
	var col := _abrir_modal("A CLÍNICA", texto + "\n\nPróximo destino: a estação de trem.\nVocê concluiu a abertura do Ato 2.")
	Estilo.botao(col, "Continuar — Ato 3: o sino da estação", func():
		_salvar()
		GameState.ato1_continuar = true
		_trocar("res://scenes/Ato3.tscn")
	, true)
	Estilo.botao(col, "Menu inicial", _menu)


func _abrir_negociacao() -> void:
	if marcas.get("negociou_bandido", false):
		return
	mostrar("neg-01")


func _bandido_ponte() -> Node:
	if mundo == null:
		return null
	return mundo._achar_bandido("bandido_ponte")


func _alertar_perto() -> void:
	for inf in infectados.get_children():
		if is_instance_valid(inf) and inf.vivo and not inf.get_meta("decorativo", false):
			if inf.position.distance_to(jogador.position) < 16.0:
				inf.alertar()
	jogador.ruido = 1.0


func _resolver_negociacao(acao: String) -> void:
	marcas["neg_caminho"] = acao
	match acao:
		"neg_comida":
			comida = maxi(0, comida - 1)
			conforto = clampi(conforto - 1, 0, 10)
			mostrar("neg-02")
		"neg_municao":
			municao = maxi(0, municao - 2)
			conforto = clampi(conforto - 1, 0, 10)
			mostrar("neg-02")
		"neg_blefe":
			if municao >= 3:
				mostrar("neg-02")
			else:
				vida = maxf(1.0, vida - 12.0)
				dano = 1
				conforto = clampi(conforto - 1, 0, 10)
				avisar("O blefe falhou. O bandido acertou de raspão.")
				mostrar("neg-03")
		"neg_recusar", "neg_sem_comida":
			vida = maxf(1.0, vida - 14.0)
			dano = 1
			_alertar_perto()
			mostrar("neg-03")
		_:
			_explorar()
	_salvar()


func _resolver_veredito(acao: String) -> void:
	marcas["negociou_bandido"] = true
	var b = _bandido_ponte()
	if acao == "neg_matar":
		marcas["bandido_morto"] = true
		marcas["bandido_poupado"] = false
		if municao > 0:
			municao -= 1
			audio.tocar("tiro", -3)
			_alertar_perto()
		if b != null and is_instance_valid(b) and b.vivo:
			b.eliminar()
			mundo.registrar_bandidos()
		else:
			if not marcas.has("mortos"):
				marcas["mortos"] = {}
			marcas["mortos"]["bandido_ponte"] = true
		municao += 2
		conforto = clampi(conforto - 1, 0, 10)
		avisar("O bandido caiu. Você recuperou munição, mas o tiro — ou o corpo — não passou despercebido.")
	else:
		marcas["bandido_poupado"] = true
		marcas["bandido_morto"] = false
		if b != null and is_instance_valid(b):
			b.negociando = false
			b.vivo = false
			b.visible = false
			b.queue_free()
		conforto = mini(10, conforto + 1)
		avisar("O bandido foi embora. Ele pode voltar quando a fome apertar.")
		if str(marcas.get("neg_caminho", "")) in ["neg_recusar", "neg_sem_comida", "neg_blefe"]:
			vida = maxf(1.0, vida - 6.0)
			dano = 1
	_salvar()
	_explorar()
