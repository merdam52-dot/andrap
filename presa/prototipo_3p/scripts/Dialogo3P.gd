extends CanvasLayer
## Cópia de scripts/ato1/DialogoAto1.gd para o teste, com o gibi de um quadro por tela
## (branch cursor/gibi-pagina-df9a) e o roteiro revisado em prototipo_3p/historia.

const Balao = preload("res://scripts/ato1/Balao.gd")
const CENAS_TELA_CHEIA := [
	"hq-abertura", "hq-ataque", "ferimento", "hq-bandidos", "bandidos-tiro", "bandidos-ferido", "hq-final",
	"04", "08", "09-04", "09-06", "09-07", "09-08", "13a", "13b",
	"a2-04", "a2-05"
]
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
var _transicao: Tween
var _topo: PanelContainer
var _coluna: VBoxContainer
var _conteudo: VBoxContainer
var _linha: HBoxContainer
var _botao_historico: Button
var balao: Control
var em_balao := false
var _capturando := false
var _geracao := 0
var _inicio_captura := 0
var _interface_oculta: Array[int] = []
var _camada_ambiente: CanvasLayer
var _ambientes: Array = []
var gibi: Control
var em_gibi := false
var _linha_gibi: HBoxContainer
var _rotulos_ocultos: Array[int] = []
var _pagina_pendente := false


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
	_topo = topo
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
	_coluna = coluna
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
	_linha = linha
	linha.add_theme_constant_override("separation", 28)
	dialogo.add_child(linha)
	var conteudo := VBoxContainer.new()
	_conteudo = conteudo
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
	balao = Balao.new()
	balao.zona = zona
	balao.construir(false)
	raiz.add_child(balao)
	raiz.move_child(balao, _botao_historico.get_index())
	balao.painel.gui_input.connect(_clicar_fundo)
	balao.visible = false
	gibi = preload("res://prototipo_3p/scripts/Gibi3P.gd").new()
	gibi.zona = zona
	gibi.localizador = balao
	gibi.construir()
	raiz.add_child(gibi)
	raiz.move_child(gibi, _botao_historico.get_index())
	gibi.pagina.gui_input.connect(_clicar_fundo)
	_linha_gibi = HBoxContainer.new()
	_linha_gibi.alignment = BoxContainer.ALIGNMENT_END
	gibi.rodape.add_child(_linha_gibi)
	visible = false


func _criar_historico() -> void:
	var b := Estilo.botao(raiz, "Histórico [H]", alternar_historico)
	_botao_historico = b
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


static func cena_importante(id: String) -> bool:
	return id in CENAS_TELA_CHEIA


var _som_pendente: Dictionary = {}

func _som():
	if is_instance_valid(zona) and is_instance_valid(zona.get("audio")):
		return zona.audio.narracao
	return null


func _tocar_som_da_fala(fala: Dictionary) -> void:
	var s = _som()
	if s == null:
		return
	s.parar()
	_som_pendente = {}
	var quem := str(fala.get("quem", "Narrador"))
	var t := str(fala.get("texto", ""))
	var explicito: Array = fala.get("sons", [])
	if _capturando:
		_som_pendente = {"quem": quem, "texto": t, "sons": explicito}
	else:
		s.fala(self, quem, t, explicito)


func _liberar_som() -> void:
	if _som_pendente.is_empty():
		return
	var f := _som_pendente
	_som_pendente = {}
	var s = _som()
	if s != null and visible:
		s.fala(self, str(f["quem"]), str(f["texto"]), f["sons"])


func abrir(dados: Dictionary, id: String = "") -> void:
	_som_pendente = {}
	var som_anterior = _som()
	if som_anterior != null:
		som_anterior.parar()
	_cancelar_captura()
	_geracao += 1
	if id == "":
		id = str(dados.get("id", ""))
	var mapa_visivel := not get_viewport().disable_3d
	cena = dados
	painel_historico.visible = false
	video.stop()
	video.visible = false
	pular_video.visible = false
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
	var forcado_balao := bool(dados.get("balao", false))
	var importante := not forcado_balao and (cena_importante(id) or bool(dados.get("captura", false)))
	var capturar := importante
	var continuar_pagina := importante and em_gibi and _pagina_pendente
	_pagina_pendente = false
	em_gibi = importante
	if not continuar_pagina:
		gibi.limpar()
	em_balao = not importante
	_definir_modo(em_balao)
	gibi.titulo.text = str(dados.get("titulo", "")).to_upper()
	var ao_vivo := bool(dados.get("ao_vivo", false)) or em_balao or capturar
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fundo.pivot_offset = Vector2.ZERO
	preto.color = Color(0.02, 0.025, 0.02, 0.25) if ao_vivo else Color("11130f")
	if em_balao or capturar:
		preto.color = Color(0, 0, 0, 0)
	if em_gibi:
		preto.color = Color(0.01, 0.012, 0.015, 0.38)
	fundo.visible = not ao_vivo
	if _animacao and _animacao.is_valid():
		_animacao.kill()
	fundo.scale = Vector2.ONE
	var imagem = null
	if importante and not capturar:
		imagem = _carregar("res://assets/ato1/%s.png" % nome)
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
	raiz.visible = true
	if _transicao and _transicao.is_valid():
		_transicao.kill()
	raiz.modulate.a = 0.0
	_transicao = create_tween()
	_transicao.tween_property(raiz, "modulate:a", 1.0, 0.3)

	# Mantém o mapa sob a ilustração durante a transição, preservando a continuidade.
	if ao_vivo or mapa_visivel:
		get_viewport().disable_3d = false
	if not ao_vivo:
		if mapa_visivel:
			_transicao.tween_callback(_desativar_mapa)
		else:
			get_viewport().disable_3d = true

	var caminho_video := "res://assets/ato1/%s.ogv" % nome
	video.visible = false
	if importante and not capturar and ResourceLoader.exists(caminho_video):
		video.stream = load(caminho_video)
		video.visible = true
		video.play()
		pular_video.visible = true
	else:
		pular_video.visible = false
	_id_gibi = id
	if capturar:
		if _todas_ilustracoes_prontas(dados):
			_usar_mapa_ao_vivo()
			preto.color = Color(0.01, 0.012, 0.015, 0.38)
		else:
			_iniciar_captura()
	_proxima()


# Ilustrações dos quadrinhos, carregadas automaticamente quando existem.
# Consulte PENDENCIAS-OUTRO-COMPUTADOR.md na raiz do repositório.
var _id_gibi := ""
var _manifesto_gibi: Dictionary = {}

func _ilustracao_gibi(fala: Dictionary) -> Texture2D:
	if _manifesto_gibi.is_empty():
		var arquivo := FileAccess.open("res://prototipo_3p/historia/gibi-imagens.json", FileAccess.READ)
		if arquivo:
			var lido = JSON.parse_string(arquivo.get_as_text())
			if lido is Dictionary:
				_manifesto_gibi = lido
	var cena_gibi: Dictionary = _manifesto_gibi.get(_id_gibi, {})
	for q in cena_gibi.get("quadros", []):
		if str(q.get("texto", "")) == str(fala.get("texto", "")) and str(q.get("quem", "")) == str(fala.get("quem", "Narrador")):
			for extensao in ["webp", "png", "jpg"]:
				for pasta in ["res://prototipo_3p/assets/gibi/", "res://assets/gibi/"]:
					var caminho: String = pasta + "%s.%s" % [str(q["arquivo"]), extensao]
					if ResourceLoader.exists(caminho):
						return load(caminho) as Texture2D
	return null


func _todas_ilustracoes_prontas(dados: Dictionary) -> bool:
	var todas: Array = fila.duplicate()
	for op in dados.get("escolhas", []):
		if zona.condicao(str(op.get("se", ""))):
			for fala in op.get("resposta", []):
				if zona.condicao(str(fala.get("se", ""))):
					todas.append(fala)
	if todas.is_empty():
		return false
	for fala in todas:
		if _ilustracao_gibi(fala) == null:
			return false
	return true


func _desativar_mapa() -> void:
	if visible and not em_balao and not _capturando and fundo.visible:
		get_viewport().disable_3d = true


func _mover(controle: Control, destino: Node) -> void:
	if controle.get_parent() != destino:
		controle.reparent(destino, false)


func _definir_modo(usar_balao: bool) -> void:
	_topo.visible = not usar_balao and not em_gibi
	_coluna.visible = not usar_balao and not em_gibi
	balao.visible = usar_balao
	gibi.visible = em_gibi
	if em_gibi:
		_mover(escolhas, gibi.rodape)
		gibi.rodape.move_child(escolhas, 0)
		_mover(continuar, _linha_gibi)
		escolhas.custom_minimum_size.x = 0
		escolhas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		continuar.custom_minimum_size = Vector2(190, 46)
		continuar.add_theme_font_size_override("font_size", 21)
	elif usar_balao:
		_mover(falante, balao.conteudo)
		_mover(texto, balao.conteudo)
		_mover(escolhas, balao.conteudo)
		_mover(continuar, balao.rodape)
		balao.conteudo.move_child(falante, 0)
		balao.conteudo.move_child(texto, 1)
		balao.conteudo.move_child(escolhas, 2)
		balao.conteudo.move_child(balao.rodape, 3)
		texto.custom_minimum_size.y = 0
		escolhas.custom_minimum_size.x = 0
		escolhas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		continuar.custom_minimum_size = Vector2(170, 48)
		continuar.add_theme_font_size_override("font_size", 22)
	else:
		_mover(falante, _conteudo)
		_mover(texto, _conteudo)
		_conteudo.move_child(falante, 0)
		_conteudo.move_child(texto, 1)
		_mover(escolhas, _coluna)
		_coluna.move_child(escolhas, 0)
		_mover(continuar, _linha)
		texto.custom_minimum_size.y = 88
		escolhas.custom_minimum_size.x = 850
		escolhas.size_flags_horizontal = Control.SIZE_SHRINK_END
		continuar.custom_minimum_size = Vector2(220, 64)
		continuar.remove_theme_font_size_override("font_size")


func _process(dt: float) -> void:
	_atualizar_ambientes(dt)
	if _capturando:
		if not visible:
			_cancelar_captura()
		elif Time.get_ticks_msec() - _inicio_captura > 8000:
			_concluir_captura(null)
	if not visible:
		return
	if em_balao:
		_atualizar_balao()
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


func _retangulo(c: Control) -> Rect2:
	var t := balao.get_global_transform().affine_inverse()
	return t * c.get_global_rect()


func _atualizar_balao() -> void:
	if balao == null:
		return
	balao.definir_falante(falante.text)
	if not continuar.visible and not opcoes.is_empty():
		balao.dica.text = "1–9 / Setas + Enter  •  Direcional + A  •  Histórico: H / Y"
	else:
		balao.dica.text = "Espaço / Enter / A  •  Histórico: H / Y"
	var obstaculos: Array = []
	if _botao_historico.visible:
		obstaculos.append(_retangulo(_botao_historico))
	balao.atualizar(obstaculos)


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
				if em_gibi:
					b.custom_minimum_size.y = 48
					b.add_theme_font_size_override("font_size", 22)
					b.autowrap_mode = TextServer.AUTOWRAP_OFF
					if str(op["texto"]).length() > 100:
						b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
						b.custom_minimum_size.x = 1200
			if em_gibi:
				_linha_gibi.visible = false
				gibi._organizar(false)
				gibi.ajustar_espaco(opcoes.size())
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
	_tocar_som_da_fala(fala)
	var quem := str(fala.get("quem", ""))
	if em_gibi:
		_linha_gibi.visible = true
		gibi.adicionar(quem, texto.text, _ilustracao_gibi(fala))
	retrato_h.modulate = Color.WHITE if quem.begins_with("Helena,") or quem == "Narrador" else Color(0.68, 0.68, 0.68)
	retrato_p.modulate = Color.WHITE if quem.begins_with("Você") or quem == "Narrador" else Color(0.68, 0.68, 0.68)
	if em_balao:
		for b in escolhas.get_children():
			if b is Button and not b.is_queued_for_deletion():
				b.custom_minimum_size.y = 52
				b.add_theme_font_size_override("font_size", 24)
		_atualizar_balao()
	if fila.is_empty() and not opcoes.is_empty():
		_proxima()


func avancar() -> void:
	if not visible or _capturando or (painel_historico and painel_historico.visible):
		return
	if em_gibi and gibi != null and gibi.ocupado():
		return
	if fila.is_empty() and not opcoes.is_empty():
		return
	if zona.audio:
		zona.audio.tocar("ui-confirmar", -14.0)
	_proxima()


func escolher(op: Dictionary) -> void:
	if not visible or _capturando or not op in opcoes:
		return
	if em_gibi and gibi != null and gibi.ocupado():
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
	_som_pendente = {}
	var s = _som()
	if s != null:
		s.parar(self)
	if acao == "":
		acao = _acao
	_acao = ""
	_cancelar_captura()
	_geracao += 1
	if _transicao and _transicao.is_valid():
		_transicao.kill()
	_limpar()
	video.stop()
	video.visible = false
	pular_video.visible = false
	painel_historico.visible = false
	balao.visible = false
	gibi.visible = false
	visible = false
	get_viewport().disable_3d = false
	_pagina_pendente = em_gibi
	terminou.emit(acao)
	if _pagina_pendente:
		_pagina_pendente = false
		em_gibi = false
		gibi.limpar()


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
	if _capturando:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_H or (event.keycode == KEY_ESCAPE and painel_historico.visible):
			alternar_historico()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_Y or (painel_historico.visible and event.button_index == JOY_BUTTON_B):
			alternar_historico()
			get_viewport().set_input_as_handled()
			return
		if painel_historico.visible and event.button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			var barra := texto_historico.get_v_scroll_bar()
			var direcao := -1.0 if event.button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_LEFT_SHOULDER] else 1.0
			barra.value += direcao * 100.0
			get_viewport().set_input_as_handled()
			return
	if painel_historico.visible:
		if event is InputEventKey and event.pressed:
			var barra := texto_historico.get_v_scroll_bar()
			match event.keycode:
				KEY_UP:
					barra.value -= 80
				KEY_DOWN:
					barra.value += 80
				KEY_PAGEUP:
					barra.value -= 500
				KEY_PAGEDOWN:
					barra.value += 500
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
		elif not continuar.visible and not opcoes.is_empty() and event.keycode in [KEY_UP, KEY_DOWN]:
			var botoes := escolhas.get_children().filter(func(c): return not c.is_queued_for_deletion())
			if not botoes.is_empty():
				var atual := -1
				for i in botoes.size():
					if botoes[i].has_focus():
						atual = i
				var passo := -1 if event.keycode == KEY_UP else 1
				var proximo := (botoes.size() - 1 if passo < 0 else 0) if atual < 0 else posmod(atual + passo, botoes.size())
				for b in botoes:
					b.focus_mode = Control.FOCUS_ALL
				botoes[proximo].grab_focus()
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


func _iniciar_captura() -> void:
	if DisplayServer.get_name() == "headless":
		_usar_mapa_ao_vivo()
		return
	_capturando = true
	_inicio_captura = Time.get_ticks_msec()
	get_viewport().disable_3d = false
	if _transicao and _transicao.is_valid():
		_transicao.kill()
	raiz.modulate.a = 1.0
	_esconder_interface(get_tree().root)
	if is_instance_valid(zona):
		for rotulo in zona.find_children("*", "Label3D", true, false):
			if rotulo.visible:
				rotulo.visible = false
				_rotulos_ocultos.append(rotulo.get_instance_id())
	_executar_captura(_geracao)


func _ocultar(n: Node) -> void:
	if n is CanvasLayer or n is CanvasItem:
		if n.visible:
			_interface_oculta.append(n.get_instance_id())
			n.visible = false


func _esconder_interface(n: Node) -> void:
	for filho in n.get_children():
		if filho is SubViewport or filho is Window:
			continue
		if filho == self:
			_ocultar(raiz)
			continue
		if is_instance_valid(zona):
			var ui_zona = zona.get("ui")
			if ui_zona != null and is_instance_valid(ui_zona):
				if filho == ui_zona.get_parent():
					_esconder_interface(filho)
					continue
				if filho == ui_zona:
					for item in filho.get_children():
						if item is ColorRect and item.material == zona.get("atmosfera"):
							continue
						_ocultar(item)
					continue
		if filho is CanvasLayer:
			_ocultar(filho)
			_esconder_interface(filho)
			continue
		if filho is CanvasItem:
			_ocultar(filho)
			_esconder_camadas(filho)
			continue
		_esconder_interface(filho)


func _esconder_camadas(n: Node) -> void:
	for filho in n.get_children():
		if filho is CanvasLayer:
			_ocultar(filho)
		_esconder_camadas(filho)


func _executar_captura(geracao: int) -> void:
	# Aguarda a câmera e os mapas recém-criados antes de ler o quadro renderizado.
	for i in 2:
		await get_tree().process_frame
		if not is_inside_tree() or geracao != _geracao or not _capturando:
			return
		if is_instance_valid(zona):
			var cam = zona.get("camera")
			if cam != null and is_instance_valid(cam) and cam.has_method("_atualizar"):
				cam._atualizar()
		_esconder_interface(get_tree().root)
	await RenderingServer.frame_post_draw
	if not is_inside_tree() or geracao != _geracao or not _capturando:
		return
	if not visible:
		_cancelar_captura()
		return
	var textura := get_viewport().get_texture()
	var imagem: Image = null
	if textura != null:
		imagem = textura.get_image()
	_concluir_captura(imagem)


func _restaurar_interface() -> void:
	for id in _interface_oculta:
		var n = instance_from_id(id)
		if n != null and is_instance_valid(n):
			n.visible = true
	_interface_oculta.clear()
	for id in _rotulos_ocultos:
		var rotulo = instance_from_id(id)
		if rotulo != null and is_instance_valid(rotulo):
			rotulo.visible = true
	_rotulos_ocultos.clear()


func _cancelar_captura() -> void:
	if _capturando:
		_capturando = false
		_geracao += 1
	_restaurar_interface()


func _usar_mapa_ao_vivo() -> void:
	fundo.visible = false
	retrato_h.visible = false
	retrato_p.visible = false
	preto.color = Color(0.02, 0.025, 0.02, 0.25)
	get_viewport().disable_3d = false


func _concluir_captura(imagem: Image) -> void:
	_capturando = false
	_restaurar_interface()
	_liberar_som()
	if imagem == null or imagem.is_empty():
		_usar_mapa_ao_vivo()
		return
	if imagem.detect_alpha() != Image.ALPHA_NONE:
		imagem = imagem.duplicate()
		imagem.convert(Image.FORMAT_RGB8)
	fundo.texture = ImageTexture.create_from_image(imagem)
	fundo.scale = Vector2.ONE
	fundo.pivot_offset = Vector2.ZERO
	fundo.visible = false
	retrato_h.visible = false
	retrato_p.visible = false
	preto.color = Color(0.01, 0.012, 0.015, 0.38)
	raiz.modulate.a = 1.0
	get_viewport().disable_3d = false
	gibi.definir_imagem(fundo.texture)


## Comentário não bloqueante durante a exploração. Não altera a fase do jogo.
func balao_ambiente(quem: String, texto_fala: String, duracao: float = 4.0) -> void:
	if not is_inside_tree() or not is_instance_valid(zona):
		return
	for b in _ambientes.duplicate():
		if not is_instance_valid(b) or b.quem == quem:
			_ambientes.erase(b)
			if is_instance_valid(b):
				b.queue_free()
	if texto_fala.strip_edges() == "" or duracao <= 0.0:
		return
	if _camada_ambiente == null or not is_instance_valid(_camada_ambiente):
		_camada_ambiente = CanvasLayer.new()
		_camada_ambiente.name = "BaloesAmbiente"
		_camada_ambiente.layer = 7
		zona.add_child(_camada_ambiente)
		var r := Estilo.raiz(_camada_ambiente)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	while _ambientes.size() >= 3:
		var antigo = _ambientes.pop_front()
		if is_instance_valid(antigo):
			antigo.queue_free()
	var novo := Balao.new()
	novo.zona = zona
	novo.construir(true)
	novo.definir_falante(quem)
	novo.falante.text = quem if quem != "" else "Narrador"
	novo.texto.text = texto_fala
	novo.duracao = duracao
	novo.restante = duracao
	_camada_ambiente.get_child(0).add_child(novo)
	_ambientes.append(novo)
	var s = _som()
	if s != null and not preload("res://scripts/SomNarracao.gd").cues(quem, texto_fala).is_empty():
		s.fala(self, quem, texto_fala)
	_atualizar_ambientes(0.0)


func _atualizar_ambientes(dt: float) -> void:
	if _camada_ambiente == null or not is_instance_valid(_camada_ambiente):
		return
	var explorando := true
	var pausado := false
	if is_instance_valid(zona):
		var fase = zona.get("fase")
		if fase != null:
			explorando = int(fase) == 0
			pausado = int(fase) == 2
		var en = zona.get("enigmas")
		if en != null and is_instance_valid(en) and bool(en.get("aberto")):
			explorando = false
			pausado = true
	_camada_ambiente.visible = explorando and not visible
	var obstaculos: Array = []
	if is_instance_valid(zona):
		var hud = zona.get("hud")
		if hud != null and is_instance_valid(hud) and hud.is_visible_in_tree():
			for c in hud.get_children():
				if c is PanelContainer and c.is_visible_in_tree():
					obstaculos.append(c.get_global_rect())
				elif c is HBoxContainer and c.is_visible_in_tree():
					for botao in c.get_children():
						if botao is Control and botao.is_visible_in_tree():
							obstaculos.append(botao.get_global_rect())
	for b in _ambientes.duplicate():
		if not is_instance_valid(b):
			_ambientes.erase(b)
			continue
		if not pausado:
			b.restante -= dt
		if b.restante <= 0.0:
			_ambientes.erase(b)
			b.queue_free()
			continue
		b.modulate.a = clampf(b.restante / minf(0.35, b.duracao), 0.0, 1.0)
		if _camada_ambiente.visible:
			# O tamanho do controle recém-criado pode ainda não estar disponível.
			if b.size.x <= 0 or b.size.y <= 0:
				b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			b.atualizar(obstaculos)
			obstaculos.append(Rect2(b.painel.position, b.painel.size).grow(12))


func _exit_tree() -> void:
	_cancelar_captura()
	_geracao += 1
	if _camada_ambiente != null and is_instance_valid(_camada_ambiente):
		_camada_ambiente.queue_free()
	_camada_ambiente = null
	_ambientes.clear()
