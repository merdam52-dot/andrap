extends "res://scripts/ato1/Ato2.gd"
## Ato 3: da clínica até a estação de trem, o sino e a sala de espera.


func _etapa_mapa() -> String:
	return "ato3-mapa"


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
			l.text = "ATO 3 — A ESTAÇÃO"
			_titulo_missao = l
	dialogo = preload("res://scripts/ato1/DialogoAto1.gd").new()
	dialogo.zona = self
	add_child(dialogo)
	dialogo.terminou.connect(_dialogo_terminou)

	var carregou := _carregar()
	GameState.ato1_continuar = false
	if carregou and etapa.begins_with("ato3"):
		_restaurar()
	else:
		if not carregou:
			municao = maxi(municao, 8)
		etapa = "ato3-mapa"
		marcas.erase("mundo_pos")
		mundo_restaurar = false
		vida = maxf(vida, 65.0)
		fome = maxf(fome, 60.0)
		tempo = 0.0
		_criar_ponte()
		_salvar()
		mostrar("a3-01")


func mostrar(id: String) -> void:
	var dados = JSON.parse_string(FileAccess.get_file_as_string("res://historia/Ato3.json"))
	if not dados is Dictionary or not dados.has(id):
		push_error("Cena inválida: " + id)
		return
	_congelar()
	_cena_atual = id
	hud.visible = false
	dialogo.abrir(dados[id], id)


func resumo() -> String:
	return "Ato 3   •   A estação"


func _dialogo_terminou(acao: String) -> void:
	match _cena_atual:
		"mundo":
			mundo.terminar_conversa(acao)
		"a3-01":
			marcas["a3_intro"] = true
			_salvar()
			_explorar()
			avisar("Siga para o leste, além da clínica, até a estação de trem.")
		"a3-02":
			_resolver_encontro(acao)
		"a3-03":
			marcas["a3_chegou"] = true
			_salvar()
			_explorar()
			avisar("Entre na estação ou examine a corda do sino.")
		"a3-04":
			_resolver_sino(acao)
		"a3-05":
			_resolver_resgate(acao)
		"a3-06":
			marcas["a3_fim"] = true
			etapa = "ato3-fim"
			_salvar()
			_mostrar_fim_ato3()
		_:
			super._dialogo_terminou(acao)


func _entrar_estacao() -> void:
	if not marcas.get("a3_chegou", false):
		avisar("Aproxime-se da plataforma antes de forçar a porta.")
		return
	mundo.entrar_submundo("ato3-estacao")
	_salvar()
	if not marcas.has("a3_estacao_intro"):
		marcas["a3_estacao_intro"] = true
		mundo.conversar([
			["Narrador", "O saguão cheira a ferro molhado. Um infectado ainda anda entre os bancos, atraído pelo último toque do sino."],
			["Helena, 36 anos", "A sala de espera está no fundo. Três batidas, se alguém ainda puder responder."]
		])


func _interagir_sino_estacao() -> void:
	if marcas.get("a3_sino", false):
		if marcas.get("a3_cortou", false):
			avisar("A corda foi cortada. O sino não toca mais.")
		else:
			avisar("O sino já tocou. O pátio ainda lembra o som.")
		return
	mostrar("a3-04")


func _encontrar_sobreviventes() -> void:
	if not marcas.get("a3_sino", false):
		avisar("A porta não abre. Alguém do lado de dentro sussurra: \"Primeiro o sino. Se ele tocar de novo, eles vêm.\"")
		return
	if marcas.get("a3_sobreviventes", false):
		avisar("A sala de espera está vazia. Antônio e Rita já saíram com vocês.")
		return
	mostrar("a3-05")


func _resolver_encontro(acao: String) -> void:
	marcas["a3_encontro_bandido"] = true
	var b = mundo._achar_bandido("bandido_retorno")
	match acao:
		"a3_tregua":
			marcas["a3_tregua"] = true
			conforto = mini(10, conforto + 1)
			if b != null and is_instance_valid(b):
				b.negociando = false
			avisar("A trégua segura por agora. O bandido não ajuda a abrir a porta, mas também não atira.")
		"a3_expulsar":
			marcas["a3_vinganca_solta"] = true
			if b != null and is_instance_valid(b):
				b.negociando = false
				b.vivo = false
				b.queue_free()
			avisar("Ele foi embora. Homem expulso costuma voltar pelo outro lado do pátio.")
		"a3_passar":
			vida = maxf(1.0, vida - 8.0)
			dano = 1
			if b != null and is_instance_valid(b):
				b.negociando = false
			avisar("Ele baixou a arma e cobrou a passagem com um empurrão. O ombro reclama.")
		"a3_evitar":
			marcas["a3_vinganca_solta"] = true
			fome = maxf(0.0, fome - 12.0)
			if b != null and is_instance_valid(b):
				b.negociando = false
			avisar("O desvio pelo mato cansou e gastou tempo. Ele viu o caminho que vocês tomaram.")
		_:
			pass
	_salvar()
	if marcas.get("a3_vinganca_solta", false) and etapa == "ato3-mapa":
		marcas["mundo_pos"] = [jogador.position.x, jogador.position.z]
		mundo_restaurar = true
		mundo.criar()
	_explorar()


func _resolver_sino(acao: String) -> void:
	marcas["a3_sino"] = true
	if acao == "a3_tocar":
		marcas["a3_tocou"] = true
		marcas["a3_cortou"] = false
		audio.narracao.efeito(self, "O sino da estação toca.", "narracao/sino.ogg")
		_alertar_perto()
		conforto = clampi(conforto - 1, 0, 10)
		avisar("O sino chamou quem ainda podia ouvir — e também o que não devia.")
	else:
		marcas["a3_cortou"] = true
		marcas["a3_tocou"] = false
		conforto = mini(10, conforto + 1)
		avisar("A corda caiu. O silêncio protege a clínica e deixa a sala de espera sem voz.")
	_salvar()
	if etapa == "ato3-mapa":
		marcas["mundo_pos"] = [jogador.position.x, jogador.position.z]
		mundo_restaurar = true
		mundo.criar()
	_explorar()


func _resolver_resgate(acao: String) -> void:
	marcas["a3_sobreviventes"] = true
	marcas["a3_sala_limpa"] = true
	if acao == "a3_juntos":
		marcas["a3_juntos"] = true
		marcas["a3_dividiu"] = false
		conforto = mini(10, conforto + 1)
		fome = maxf(0.0, fome - 8.0)
		avisar("Vocês saem juntos. O grupo anda mais devagar, e ninguém fica para trás.")
	else:
		marcas["a3_dividiu"] = true
		marcas["a3_juntos"] = false
		conforto = clampi(conforto - 1, 0, 10)
		vida = maxf(1.0, vida - 10.0)
		dano = 1
		avisar("Helena leva Rita. Você fica com Antônio. A volta cobra o preço da pressa.")
	_salvar()
	mostrar("a3-06")


func _restaurar() -> void:
	if etapa == "ato3-estacao":
		mundo.criar_submundo(etapa)
		_explorar()
	elif etapa == "ato3-fim":
		_criar_ponte()
		_mostrar_fim_ato3()
	else:
		etapa = "ato3-mapa"
		_criar_ponte()
		_explorar()
		if not marcas.has("a3_intro"):
			mostrar("a3-01")


func _mostrar_fim_ato3() -> void:
	fase = Fase.FIM
	get_viewport().disable_3d = false
	hud.visible = false
	var texto := "Antônio e Rita saíram da sala de espera."
	if marcas.get("a3_juntos", false):
		texto += " Vocês voltaram juntos, mais lentos e inteiros."
	elif marcas.get("a3_dividiu", false):
		texto += " O grupo se dividiu, e a volta cobrou sangue e confiança."
	if marcas.get("a3_tocou", false):
		texto += " O sino chamou ajuda e também chamou os infectados."
	elif marcas.get("a3_cortou", false):
		texto += " A corda cortada calou o sino e o pedido de socorro."
	audio.narracao.efeito(self, texto, "narracao/sino.ogg")
	var col := _abrir_modal("A ESTAÇÃO", texto + "\n\nVocê concluiu o Ato 3.")
	Estilo.botao(col, "Menu inicial", _menu, true)


func _atualizar_ui() -> void:
	super._atualizar_ui()
	var p := _ponto_perto()
	if p and botao_acao.text != "Vasculhar [E]":
		var acoes := {
			"mundo:estacao": "Entrar na estação",
			"mundo:sino_estacao": "Examinar o sino",
			"mundo:sobreviventes": "Bater na sala de espera",
			"mundo:sair": "Voltar à plataforma"
		}
		var id_ponto := str(p.get_meta("id"))
		if acoes.has(id_ponto):
			botao_acao.text = str(acoes[id_ponto]) + " [E]"


func _guia() -> Node3D:
	if mundo != null:
		var alvo: Node3D = mundo.guia()
		if alvo:
			return alvo
	return super._guia()
