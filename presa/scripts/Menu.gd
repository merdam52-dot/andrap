extends Node3D
## Menu inicial. O posto aparece ao fundo, atrás do título.

func _ready() -> void:
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 22.0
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
	margem.add_theme_constant_override("margin_left", 44)
	margem.add_theme_constant_override("margin_right", 44)
	margem.add_theme_constant_override("margin_top", 80)
	margem.add_theme_constant_override("margin_bottom", 64)
	raiz.add_child(margem)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	margem.add_child(col)
	Estilo.texto(col, "MINHA APOSENTADORIA", 23, Estilo.SUAVE)
	var espaco := Control.new()
	espaco.custom_minimum_size.y = 100
	col.add_child(espaco)
	Estilo.texto(col, "PRESA", 156, Estilo.OSSO, true)
	Estilo.paragrafo(col, "Os mortos escutam.\nOs vivos se lembram.", 36, Color("d7b88b"))
	var flex := Control.new()
	flex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(flex)

	var painel := PanelContainer.new()
	col.add_child(painel)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 12)
	painel.add_child(info)
	Estilo.texto(info, "EPISÓDIO 1 — O POSTO", 36, Estilo.OSSO, true)
	Estilo.paragrafo(info, "Lia está ferida. Encontre comida e remédio, evite os infectados e leve sua companheira de volta ao abrigo.", 25, Estilo.SUAVE)
	Estilo.paragrafo(info, "Toque ou arraste para caminhar. Use o modo furtivo para passar perto dos infectados.", 23, Estilo.SUAVE)
	Estilo.botao(col, "Entrar na zona", _jogar, true)
	if GameState.melhor_tempo > 0:
		var recorde := Estilo.texto(col, "Recorde: %s    •    Episódios concluídos: %d" % [GameState.formatar_tempo(GameState.melhor_tempo), GameState.episodios_concluidos], 21, Estilo.SUAVE)
		recorde.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


var _iniciando := false

func _jogar() -> void:
	if _iniciando:
		return
	_iniciando = true
	# Aguarda o término do evento de toque antes de trocar a cena.
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/ZonaIso.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_jogar()
