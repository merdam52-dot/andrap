extends Node3D
## Menu inicial. O posto aparece ao fundo, atrás do título.

func _ready() -> void:
	var audio := preload("res://scripts/Audio.gd").new()
	audio.name = "Audio"
	add_child(audio)
	audio.iniciar_ambiente()
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = 16.0
	camera.position = Vector3(14, 19, 15)
	add_child(camera)
	camera.look_at(Vector3(-1, 0, -1), Vector3.UP)
	camera.current = true

	var camada := CanvasLayer.new()
	add_child(camada)
	var raiz := Estilo.raiz(camada)
	var sombra := ColorRect.new()
	sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sombra.color = Color(0.035, 0.04, 0.03, 0.58)
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(sombra)

	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 120)
	margem.add_theme_constant_override("margin_right", 120)
	margem.add_theme_constant_override("margin_top", 80)
	margem.add_theme_constant_override("margin_bottom", 80)
	raiz.add_child(margem)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 100)
	margem.add_child(linha)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 18)
	linha.add_child(col)
	Estilo.texto(col, "PRESA", 180, Estilo.OSSO, true)
	Estilo.paragrafo(col, "Os mortos escutam.\nOs vivos se lembram.", 40, Color("d7b88b"))

	var direita := VBoxContainer.new()
	direita.alignment = BoxContainer.ALIGNMENT_CENTER
	direita.custom_minimum_size.x = 760
	direita.add_theme_constant_override("separation", 16)
	linha.add_child(direita)

	var painel := PanelContainer.new()
	direita.add_child(painel)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 12)
	painel.add_child(info)
	Estilo.texto(info, "ATO 1 — UMA NOITE NO POSTO", 40, Estilo.OSSO, true)
	Estilo.paragrafo(info, "Você caminha sozinho pela cidade quando ouve os gritos de Helena. Encontre um caminho até o posto e ajude os dois a atravessar uma noite de frio intenso.", 26, Estilo.SUAVE)
	Estilo.paragrafo(info, "WASD ou clique para andar · E para interagir · C para andar em silêncio · X para trocar de arma · F para mirar e atirar", 22, Estilo.SUAVE)

	if FileAccess.file_exists(GameState.ARQUIVO_ATO1):
		var destino := _cena_salva()
		var rotulo := "Continuar o Ato 1"
		if destino.ends_with("Ato3.tscn"):
			rotulo = "Continuar o Ato 3"
		elif destino.ends_with("Ato2.tscn"):
			rotulo = "Continuar o Ato 2"
		Estilo.botao(direita, rotulo, _iniciar.bind(destino, true), true)
		Estilo.botao(direita, "Novo jogo — Ato 1", _iniciar.bind("res://scenes/Ato1.tscn", false))
	else:
		Estilo.botao(direita, "Começar o Ato 1", _iniciar.bind("res://scenes/Ato1.tscn", false), true)
	Estilo.botao(direita, "Episódio anterior — Lia e Rafa", _iniciar.bind("res://scenes/ZonaIso.tscn", false))
	if not OS.has_feature("web"):
		Estilo.botao(direita, "Sair do jogo", func(): get_tree().quit())
	if GameState.melhor_tempo > 0:
		var recorde := Estilo.texto(direita, "Recorde: %s    •    Episódios concluídos: %d" % [GameState.formatar_tempo(GameState.melhor_tempo), GameState.episodios_concluidos], 21, Estilo.SUAVE)
		recorde.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


var _iniciando := false

func _cena_salva() -> String:
	if not FileAccess.file_exists(GameState.ARQUIVO_ATO1):
		return "res://scenes/Ato1.tscn"
	var d = JSON.parse_string(FileAccess.get_file_as_string(GameState.ARQUIVO_ATO1))
	if d is Dictionary:
		var etapa := str(d.get("etapa", ""))
		if etapa.begins_with("ato3"):
			return "res://scenes/Ato3.tscn"
		if etapa.begins_with("ato2"):
			return "res://scenes/Ato2.tscn"
	return "res://scenes/Ato1.tscn"


func _jogar() -> void:
	_iniciar(_cena_salva(), FileAccess.file_exists(GameState.ARQUIVO_ATO1))


func _iniciar(caminho: String, continuar: bool) -> void:
	if _iniciando:
		return
	_iniciando = true
	GameState.ato1_continuar = continuar
	# Aguarda o término do evento antes de trocar a cena.
	await get_tree().process_frame
	get_tree().change_scene_to_file(caminho)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_jogar()
