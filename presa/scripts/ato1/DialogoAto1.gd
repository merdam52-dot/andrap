extends CanvasLayer
## Cena de visual novel do Ato 1. Os textos ficam em historia/Ato1.json.
## Coloque as imagens em assets/ato1/ com os nomes indicados no roteiro.

signal terminou(acao: String)

var raiz: Control
var fundo: TextureRect
var retrato_h: TextureRect
var retrato_p: TextureRect
var titulo: Label
var estado: Label
var falante: Label
var texto: Label
var continuar: Button
var escolhas: VBoxContainer
var dialogo: PanelContainer
var video: VideoStreamPlayer
var pular_video: Button

var fila: Array = []
var opcoes: Array = []
var cena := {}
var zona: Node3D
var _cache := {}
var preto: ColorRect
var historico: Array[String] = []
var painel_historico: PanelContainer
var texto_historico: RichTextLabel
var _animacao: Tween


func _ready() -> void:
	layer = 10
	raiz = Estilo.raiz(self)
	raiz.mouse_filter = Control.MOUSE_FILTER_STOP

	preto = ColorRect.new()
	preto.color = Color("11130f")
	preto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(preto)
	preto.gui_input.connect(_clicar_fundo)

	fundo = _imagem()
	retrato_h = _imagem()
	retrato_p = _imagem()
	retrato_h.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retrato_p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	video = VideoStreamPlayer.new()
	video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	video.expand = true
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(video)
	video.visible = false
	video.finished.connect(_fim_video)

	var topo := PanelContainer.new()
	topo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	topo.offset_left = -260
	topo.offset_right = 260
	topo.offset_top = 30
	topo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	topo.custom_minimum_size = Vector2(520, 0)
	topo.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.035, 0.04, 0.032, 0.78), Color(0.5, 0.43, 0.3, 0.5), 20))
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(topo)
	var tc := VBoxContainer.new()
	tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(tc)
	titulo = Estilo.texto(tc, "", 38, Color("e8c997"), true)
	estado = Estilo.texto(tc, "", 21, Estilo.OSSO)

	var coluna := VBoxContainer.new()
	coluna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	coluna.offset_left = 240
	coluna.offset_right = -240
	coluna.offset_top = 30
	coluna.offset_bottom = -32
	coluna.alignment = BoxContainer.ALIGNMENT_END
	coluna.add_theme_constant_override("separation", 12)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(coluna)

	escolhas = VBoxContainer.new()
	escolhas.custom_minimum_size.x = 850
	escolhas.size_flags_horizontal = Control.SIZE_SHRINK_END
	escolhas.add_theme_constant_override("separation", 8)
	escolhas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(escolhas)

	dialogo = PanelContainer.new()
	dialogo.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.035, 0.04, 0.035, 0.94), Color("b89c70"), 28))
	coluna.add_child(dialogo)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 28)
	dialogo.add_child(linha)
	var conteudo := VBoxContainer.new()
	conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conteudo.add_theme_constant_override("separation", 8)
	linha.add_child(conteudo)
	falante = Estilo.texto(conteudo, "", 30, Color("e8c997"), true)
	texto = Estilo.paragrafo(conteudo, "", 29, Color("f2ebdc"))
	texto.custom_minimum_size.y = 88
	continuar = Estilo.botao(linha, "Continuar  ›", avancar, true)
	continuar.custom_minimum_size = Vector2(220, 64)
	continuar.size_flags_horizontal = Control.SIZE_SHRINK_END
	continuar.size_flags_vertical = Control.SIZE_SHRINK_END

	pular_video = Estilo.botao(raiz, "Pular vídeo", _fim_video)
	pular_video.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pular_video.offset_left = -236
	pular_video.offset_right = -36
	pular_video.offset_top = 30
	pular_video.offset_bottom = 94
	pular_video.visible = false
	_criar_historico()
	visible = false


func _criar_historico() -> void:
	var b := Estilo.botao(raiz, "Histórico [H]", alternar_historico)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	b.offset_left = -236
	b.offset_right = -36
	b.offset_top = 108
	b.offset_bottom = 164
	b.add_theme_font_size_override("font_size", 21)

	painel_historico = PanelContainer.new()
	painel_historico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	painel_historico.offset_left = 360
	painel_historico.offset_right = -360
	painel_historico.offset_top = 100
	painel_historico.offset_bottom = -100
	painel_historico.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.035, 0.04, 0.035, 0.98), Color("b89c70"), 28))
	raiz.add_child(painel_historico)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	painel_historico.add_child(col)
	Estilo.texto(col, "HISTÓRICO DA CONVERSA", 38, Color("e8c997"), true)
	texto_historico = RichTextLabel.new()
	texto_historico.size_flags_vertical = Control.SIZE_EXPAND_FILL
	texto_historico.add_theme_font_size_override("normal_font_size", 25)
	texto_historico.add_theme_color_override("default_color", Estilo.OSSO)
	col.add_child(texto_historico)
	Estilo.botao(col, "Fechar [H]", alternar_historico, true)
	painel_historico.visible = false


func alternar_historico() -> void:
	painel_historico.visible = not painel_historico.visible
	if zona and zona.audio:
		zona.audio.tocar("ui-abrir" if painel_historico.visible else "ui-fechar", -12.0)
	if painel_historico.visible:
		texto_historico.text = "\n\n".join(historico)
		_rolar_historico()


func _rolar_historico() -> void:
	await get_tree().process_frame
	if is_instance_valid(texto_historico):
		var barra := texto_historico.get_v_scroll_bar()
		barra.value = barra.max_value


func _imagem() -> TextureRect:
	var t := TextureRect.new()
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(t)
	return t


func _carregar(caminho: String) -> Resource:
	if not _cache.has(caminho):
		_cache[caminho] = load(caminho) if ResourceLoader.exists(caminho) else null
	return _cache[caminho]


func abrir(dados: Dictionary) -> void:
	cena = dados
	fila = []
	for fala in dados.get("falas", []):
		if zona.condicao(str(fala.get("se", ""))):
			fila.append(fala)
	opcoes = []
	for op in dados.get("escolhas", []):
		if zona.condicao(str(op.get("se", ""))):
			opcoes.append(op)
	titulo.text = str(dados.get("titulo", ""))
	var nome := str(dados.get("imagem", ""))
	var ao_vivo := bool(dados.get("ao_vivo", false))
	preto.color = Color(0.02, 0.025, 0.02, 0.25) if ao_vivo else Color("11130f")
	fundo.visible = not ao_vivo
	if _animacao and _animacao.is_valid():
		_animacao.kill()
	fundo.scale = Vector2.ONE
	var imagem = _carregar("res://assets/ato1/%s.png" % nome)
	for extensao in ["jpg", "jpeg", "webp"]:
		if imagem == null:
			imagem = _carregar("res://assets/ato1/%s.%s" % [nome, extensao])
	if imagem != null:
		fundo.texture = imagem
		fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		retrato_h.visible = false
		retrato_p.visible = false
		fundo.pivot_offset = raiz.size * 0.5
		_animacao = create_tween()
		_animacao.tween_property(fundo, "scale", Vector2(1.035, 1.035), 18.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	elif ao_vivo:
		retrato_h.visible = false
		retrato_p.visible = false
	else:
		# Enquanto a ilustração não estiver disponível, usa o cenário e os retratos existentes.
		var noite := nome in ["ato1-03-porta", "ato1-04-encontro", "ato1-05-materiais", "ato1-06-cama", "ato1-07-lampiao", "ato1-08-infectados", "ato1-09-calor", "ato1-10-madrugada"]
		fundo.texture = _carregar("res://assets/retratos/fundo-noite.jpg" if noite else "res://assets/retratos/fundo-tarde.jpg")
		retrato_h.texture = _carregar("res://assets/retratos/helena-sprite.webp")
		retrato_p.texture = _carregar("res://assets/retratos/sobrevivente-sprite.webp")
		if nome == "ato1-13a-beijo":
			fundo.texture = _carregar("res://assets/retratos/beijo.jpg")
		var tem_h := false
		for fala in dados.get("falas", []):
			if str(fala.get("quem", "")).begins_with("Helena,"):
				tem_h = true
		if nome in ["ato1-09-calor", "ato1-10-madrugada", "ato1-13b-partida"]:
			tem_h = true
		retrato_h.visible = tem_h and nome != "ato1-13a-beijo"
		retrato_p.visible = nome != "ato1-13a-beijo"
	visible = true
	raiz.modulate.a = 0.0
	create_tween().tween_property(raiz, "modulate:a", 1.0, 0.3)

	var caminho_video := "res://assets/ato1/%s.ogv" % nome
	video.visible = false
	if ResourceLoader.exists(caminho_video):
		video.stream = load(caminho_video)
		video.visible = true
		video.play()
		pular_video.visible = true
	else:
		pular_video.visible = false
	_proxima()


func _process(_dt: float) -> void:
	if not visible:
		return
	var tela := raiz.size
	for par in [[retrato_h, 0.27], [retrato_p, 0.73]]:
		var r: TextureRect = par[0]
		if r.texture == null:
			continue
		var base := dialogo.position.y + 65.0
		var altura := maxf(100.0, base - 40.0)
		var tam := r.texture.get_size()
		var largura := altura * tam.x / tam.y
		r.set_anchors_preset(Control.PRESET_TOP_LEFT)
		r.size = Vector2(largura, altura)
		r.position = Vector2(tela.x * float(par[1]) - largura * 0.5, base - altura)


func _limpar() -> void:
	for c in escolhas.get_children():
		c.hide()
		c.queue_free()


func _proxima() -> void:
	_limpar()
	estado.text = zona.resumo()
	if fila.is_empty():
		if not opcoes.is_empty():
			continuar.visible = false
			for i in opcoes.size():
				var op: Dictionary = opcoes[i]
				var b := Estilo.botao(escolhas, "%d.  %s" % [i + 1, str(op["texto"])], escolher.bind(op))
				b.custom_minimum_size.y = 60
				b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			return
		_fechar("")
		return
	var fala: Dictionary = fila.pop_front()
	falante.text = str(fala.get("quem", "Narrador"))
	texto.text = str(fala.get("texto", ""))
	historico.append(falante.text + "\n" + texto.text)
	if historico.size() > 100:
		historico.pop_front()
	continuar.visible = true
	var quem := str(fala.get("quem", ""))
	retrato_h.modulate = Color.WHITE if quem.begins_with("Helena,") or quem == "Narrador" else Color(0.68, 0.68, 0.68)
	retrato_p.modulate = Color.WHITE if quem.begins_with("Você") or quem == "Narrador" else Color(0.68, 0.68, 0.68)
	if fila.is_empty() and not opcoes.is_empty():
		_proxima()


func avancar() -> void:
	if not visible or (painel_historico and painel_historico.visible):
		return
	if fila.is_empty() and not opcoes.is_empty():
		return
	if zona.audio:
		zona.audio.tocar("ui-confirmar", -14.0)
	_proxima()


func escolher(op: Dictionary) -> void:
	if not visible or not op in opcoes:
		return
	opcoes = []
	var acao := str(op.get("acao", ""))
	zona.aplicar_escolha(op)
	for fala in op.get("resposta", []):
		if zona.condicao(str(fala.get("se", ""))):
			fila.append(fala)
	_acao = acao
	if fila.is_empty():
		_fechar(acao)
	else:
		_proxima()


var _acao := ""

# A ação escolhida é entregue ao controlador depois das respostas.
func _fechar(acao: String) -> void:
	if acao == "":
		acao = _acao
	_acao = ""
	_limpar()
	video.stop()
	video.visible = false
	visible = false
	terminou.emit(acao)


func _fim_video() -> void:
	video.stop()
	video.visible = false
	pular_video.visible = false


func _clicar_fundo(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		avancar()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_H or (event.keycode == KEY_ESCAPE and painel_historico.visible):
			alternar_historico()
			get_viewport().set_input_as_handled()
			return
	if painel_historico.visible:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			avancar()
			get_viewport().set_input_as_handled()
		elif not continuar.visible and event.keycode >= KEY_1 and event.keycode <= KEY_9:
			var indice: int = event.keycode - KEY_1
			if indice < opcoes.size():
				escolher(opcoes[indice])
				get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		if not continuar.visible and not opcoes.is_empty():
			var botoes := escolhas.get_children().filter(func(c): return not c.is_queued_for_deletion())
			if botoes.is_empty():
				return
			var atual := -1
			for i in botoes.size():
				if botoes[i].has_focus():
					atual = i
			match event.button_index:
				JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN:
					for b in botoes:
						b.focus_mode = Control.FOCUS_ALL
					var passo := -1 if event.button_index == JOY_BUTTON_DPAD_UP else 1
					var proximo := 0 if atual < 0 else posmod(atual + passo, botoes.size())
					botoes[proximo].grab_focus()
					get_viewport().set_input_as_handled()
				JOY_BUTTON_A:
					if atual >= 0:
						escolher(opcoes[atual])
					else:
						for b in botoes:
							b.focus_mode = Control.FOCUS_ALL
						botoes[0].grab_focus()
					get_viewport().set_input_as_handled()
		elif event.button_index == JOY_BUTTON_A:
			avancar()
			get_viewport().set_input_as_handled()
