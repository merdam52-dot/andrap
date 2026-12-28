extends CanvasLayer
## HUD, diálogos, mochila e telas de fim. Criada pela cena ZonaIso.

var zona: Node3D
var raiz: Control
var objetivo: Label
var recursos: Label
var lia_texto: Label
var vida: ProgressBar
var fome: ProgressBar
var ruido: ProgressBar
var aviso: Label
var botao_acao: Button
var botao_furtivo: Button
var botao_tiro: Button
var botao_mochila: Button
var modal: Control
var atmosfera: ShaderMaterial
var perigo := 0.0
var _tempo_aviso := 0.0
var _falas: Array = []
var _opcoes: Array = []
var _ao_terminar: Callable
var _indicador: Button
var painel_topo: VBoxContainer


func iniciar(z: Node3D) -> void:
	zona = z
	layer = 5
	raiz = Estilo.raiz(self)

	var tela := ColorRect.new()
	tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atmosfera = ShaderMaterial.new()
	atmosfera.shader = load("res://assets/shaders/atmosfera.gdshader")
	tela.material = atmosfera
	raiz.add_child(tela)

	var topo := VBoxContainer.new()
	topo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	topo.offset_left = 32
	topo.offset_right = -32
	topo.offset_top = 26
	painel_topo = topo
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_theme_constant_override("separation", 10)
	raiz.add_child(topo)

	var painel := PanelContainer.new()
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.custom_minimum_size.x = 760
	painel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	topo.add_child(painel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(col)

	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(linha)
	var titulo := Estilo.texto(linha, "PRESA", 42, Estilo.OSSO, true)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recursos = Estilo.texto(linha, "", 23)
	recursos.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 16)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(stats)
	vida = _stat(stats, "Vida", Color("b96b48"))
	fome = _stat(stats, "Fome", Color("c9ad68"))
	ruido = _stat(stats, "Ruído", Color("91a477"))

	lia_texto = Estilo.texto(col, "", 22, Estilo.SUAVE)

	objetivo = Estilo.paragrafo(col, "", 25)
	objetivo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	objetivo.add_theme_color_override("font_shadow_color", Color.BLACK)
	objetivo.add_theme_constant_override("shadow_offset_x", 2)
	objetivo.add_theme_constant_override("shadow_offset_y", 2)

	objetivo.add_theme_color_override("font_outline_color", Color(0.04, 0.045, 0.035, 1))
	objetivo.add_theme_constant_override("outline_size", 10)
	aviso = Estilo.paragrafo(topo, "", 23, Color("e4c995"))
	aviso.add_theme_color_override("font_outline_color", Color(0.04, 0.045, 0.035, 1))
	aviso.add_theme_constant_override("outline_size", 10)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.add_theme_color_override("font_shadow_color", Color.BLACK)
	aviso.add_theme_constant_override("shadow_offset_x", 2)
	aviso.add_theme_constant_override("shadow_offset_y", 2)

	var baixo := VBoxContainer.new()
	baixo.name = "Controles"
	baixo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	baixo.anchor_left = 0.5
	baixo.anchor_right = 0.5
	baixo.offset_left = -480
	baixo.offset_right = 480
	baixo.offset_top = -200
	baixo.offset_bottom = -28
	baixo.alignment = BoxContainer.ALIGNMENT_END
	baixo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	baixo.add_theme_constant_override("separation", 12)
	raiz.add_child(baixo)

	botao_acao = Estilo.botao(baixo, "", func(): zona.interagir(), true)
	_indicador = Estilo.botao(baixo, "", _ir_ao_objetivo)
	var botoes := HBoxContainer.new()
	botoes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	botoes.add_theme_constant_override("separation", 10)
	baixo.add_child(botoes)
	botao_furtivo = Estilo.botao(botoes, "Furtivo: não", func(): zona.alternar_furtivo())
	botao_mochila = Estilo.botao(botoes, "Mochila", func(): zona.abrir_mochila())
	botao_tiro = Estilo.botao(botoes, "Atirar", func(): zona.atirar())
	for b in [botao_furtivo, botao_mochila, botao_tiro]:
		b.add_theme_font_size_override("font_size", 23)

	modal = Control.new()
	modal.name = "Modal"
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.visible = false
	raiz.add_child(modal)
	_atualizar()


func _stat(pai: Node, nome: String, cor: Color) -> ProgressBar:
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_theme_constant_override("separation", 4)
	pai.add_child(c)
	Estilo.texto(c, nome, 20, Estilo.SUAVE)
	return Estilo.barra(c, cor)


func _process(dt: float) -> void:
	if zona == null:
		return
	_atualizar()
	_tempo_aviso -= dt
	aviso.visible = _tempo_aviso > 0.0 and not modal.visible
	var tamanho := raiz.size
	var centro: Vector2 = zona.camera.unproject_position(zona.jogador.global_position + Vector3(0, 0.8, 0))
	atmosfera.set_shader_parameter("centro", centro / tamanho)
	atmosfera.set_shader_parameter("aspecto", tamanho.x / maxf(1.0, tamanho.y))
	atmosfera.set_shader_parameter("perigo", perigo)
	atmosfera.set_shader_parameter("dano", zona._dano)
	atmosfera.set_shader_parameter("visao", 1.0 if GameState.fome > 25 else 0.8)


func _atualizar() -> void:
	recursos.text = "Comida %d   Remédio %d   Munição %d" % [GameState.comida, GameState.remedios, GameState.municao]
	vida.value = GameState.vida
	fome.value = GameState.fome
	ruido.value = zona.jogador.ruido * 100.0
	lia_texto.text = "Lia   •   Saúde %d%%   •   Confiança %d/5" % [int(GameState.vida_lia), GameState.confianca]
	objetivo.text = zona.objetivo()
	var explorando: bool = zona.fase == zona.Fase.EXPLORAR
	raiz.get_node("Controles").visible = explorando
	var alvo: Node3D = zona.alvo_interacao()
	botao_acao.visible = alvo != null
	if alvo == zona.helena:
		botao_acao.text = "Conversar com %s" % zona.helena.nome
	elif alvo == zona.rafa:
		botao_acao.text = "Conversar com Rafa"
	elif alvo == zona.abrigo:
		botao_acao.text = "Entrar no abrigo"
	_indicador.visible = alvo == null
	var destino: Vector3 = zona.rafa.position if GameState.escolha == "" else zona.abrigo.position
	var nome := "Rafa"
	if GameState.escolha == "" and GameState.remedios == 0:
		for s in zona.suprimentos.get_children():
			if not s.coletado and s.tipo == "remedios":
				destino = s.position
				nome = "Remédio"
				break
	elif GameState.escolha != "":
		nome = "Abrigo"
	var d: Vector3 = destino - zona.jogador.position
	var na_tela: Vector2 = zona.camera.unproject_position(destino) - zona.camera.unproject_position(zona.jogador.position)
	var seta := _direcao(na_tela)
	_indicador.text = "%s   %s   ·   %d m" % [nome, seta, int(round(d.length()))]
	botao_furtivo.text = "Furtivo: sim" if zona.jogador.furtivo else "Furtivo: não"
	botao_tiro.disabled = GameState.municao <= 0 or zona.infectado_ao_alcance() == null


func _direcao(v: Vector2) -> String:
	# Oito direções, relativas à tela.
	var direcoes := ["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"]
	var ang := atan2(v.y, v.x)
	var i := posmod(int(round(ang / (PI / 4.0))), 8)
	return direcoes[i]


func _ir_ao_objetivo() -> void:
	if zona.fase != zona.Fase.EXPLORAR:
		return
	var alvo: Node3D = zona.rafa if GameState.escolha == "" else zona.abrigo
	if GameState.escolha == "" and GameState.remedios == 0:
		for s in zona.suprimentos.get_children():
			if not s.coletado and s.tipo == "remedios":
				alvo = s
				break
	zona._pendente = alvo
	zona.mover_para(alvo.position)


func avisar(mensagem: String) -> void:
	aviso.text = mensagem
	_tempo_aviso = 3.5


func definir_perigo(valor: float) -> void:
	perigo = lerpf(perigo, valor, 0.1)


func fechar_modal() -> void:
	modal.visible = false
	for c in modal.get_children():
		# O botão pode estar processando o próprio toque.
		# Mantém o nó na árvore até o fim desse evento.
		c.hide()
		c.queue_free()


func _painel_modal(centralizado: bool = false) -> VBoxContainer:
	fechar_modal()
	modal.visible = true
	var fundo := ColorRect.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.color = Color(0.02, 0.025, 0.018, 0.72 if centralizado else 0.30)
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.add_child(fundo)

	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 24)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(margem)

	var alinhamento := VBoxContainer.new()
	alinhamento.alignment = BoxContainer.ALIGNMENT_CENTER if centralizado else BoxContainer.ALIGNMENT_END
	alinhamento.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margem.add_child(alinhamento)

	var painel := PanelContainer.new()
	painel.custom_minimum_size.x = 1100
	painel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	alinhamento.add_child(painel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	painel.add_child(col)
	return col


func mostrar_dialogo(falas: Array, ao_terminar: Callable, opcoes: Array = []) -> void:
	_falas = falas.duplicate()
	_opcoes = opcoes
	_ao_terminar = ao_terminar
	_proxima_fala()


func _proxima_fala() -> void:
	if _falas.is_empty():
		fechar_modal()
		var cb := _ao_terminar
		_ao_terminar = Callable()
		if cb.is_valid():
			if cb.get_argument_count() == 0:
				cb.call()
			else:
				cb.call("")
		return

	var fala: Dictionary = _falas.pop_front()
	var col := _painel_modal()
	var som = preload("res://scripts/SomNarracao.gd").obter(self)
	if som != null:
		som.fala(self, str(fala["quem"]), str(fala["texto"]))
	var cor := Color("d9ad70")
	if fala["quem"] == "Rafa":
		cor = Color("a8bdb0")
	elif fala["quem"] == "Lia":
		cor = Color("e09a70")
	Estilo.texto(col, str(fala["quem"]).to_upper(), 34, cor, true)
	Estilo.paragrafo(col, str(fala["texto"]), 29)
	if _falas.is_empty() and not _opcoes.is_empty():
		for op in _opcoes:
			var b := Estilo.botao(col, str(op["texto"]), _escolher.bind(str(op["id"])))
			b.disabled = not bool(op.get("ativo", true))
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		Estilo.botao(col, "Continuar", _proxima_fala, true)


func _escolher(id: String) -> void:
	fechar_modal()
	var cb := _ao_terminar
	_ao_terminar = Callable()
	if cb.is_valid():
		cb.call(id)


func mostrar_mochila() -> void:
	var col := _painel_modal(true)
	Estilo.texto(col, "MOCHILA", 48, Estilo.OSSO, true)
	Estilo.paragrafo(col, "Comida: %d     Remédios: %d     Munição: %d\nO jogo fica pausado enquanto a mochila está aberta." % [GameState.comida, GameState.remedios, GameState.municao], 24, Estilo.SUAVE)
	var comer := Estilo.botao(col, "Comer  ·  recupera 40 de fome", func(): zona.usar("comer"))
	comer.disabled = GameState.comida <= 0 or GameState.fome >= 100
	var dividir := Estilo.botao(col, "Dividir comida com Lia", func(): zona.usar("dividir"))
	dividir.disabled = GameState.comida <= 0
	var curar := Estilo.botao(col, "Usar remédio em você  ·  +50 vida", func(): zona.usar("curar"))
	curar.disabled = GameState.remedios <= 0 or GameState.vida >= 100
	Estilo.botao(col, "Voltar ao jogo", func(): zona.fechar_mochila(), true)


func mostrar_morte() -> void:
	var col := _painel_modal(true)
	Estilo.texto(col, "VOCÊ NÃO VOLTOU", 64, Color("d58a60"), true)
	Estilo.paragrafo(col, GameState.motivo_morte, 29)
	Estilo.paragrafo(col, "Tempo: %s     Recorde: %s" % [GameState.formatar_tempo(GameState.tempo), GameState.formatar_tempo(GameState.melhor_tempo)], 24, Estilo.SUAVE)
	_botoes_fim(col, "Tentar de novo")


func mostrar_final() -> void:
	var dados := Episodio1.final()
	var col := _painel_modal(true)
	var som = preload("res://scripts/SomNarracao.gd").obter(self)
	if som != null:
		var primeiro := str(dados["texto"]).split("\n")[0]
		som.fala(self, "Narrador", primeiro)
	Estilo.texto(col, "FIM DO EPISÓDIO 1", 28, Estilo.SUAVE, true)
	Estilo.paragrafo(col, dados["titulo"], 48)
	Estilo.paragrafo(col, dados["texto"], 27)
	Estilo.paragrafo(col, "Confiança de Lia: %d/5     Saúde de Lia: %d%%\nTempo: %s" % [GameState.confianca, int(GameState.vida_lia), GameState.formatar_tempo(GameState.tempo)], 24, Estilo.SUAVE)
	_botoes_fim(col, "Jogar novamente")


func _botoes_fim(col: VBoxContainer, texto_botao: String) -> void:
	Estilo.botao(col, texto_botao, func(): _trocar_cena(true), true)
	Estilo.botao(col, "Menu inicial", func(): _trocar_cena(false))


func _trocar_cena(reiniciar: bool) -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if reiniciar:
		get_tree().reload_current_scene()
	else:
		get_tree().change_scene_to_file("res://scenes/Menu.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if not modal.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
		# Atalho apenas para avançar falas; escolhas exigem um clique.
		for b in modal.find_children("*", "Button", true, false):
			if b.text == "Continuar":
				b.pressed.emit()
				get_viewport().set_input_as_handled()
				return
