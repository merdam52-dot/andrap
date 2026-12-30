extends Control
## Um quadro de quadrinho por tela. A imagem ocupa o alto da página
## e a fala fica numa faixa abaixo, sem cobrir o rosto. Ao avançar,
## a página vira para o quadro seguinte.

const Balao = preload("res://scripts/ato1/Balao.gd")

var pagina: PanelContainer
var area: Control
var faixa: PanelContainer
var rodape: VBoxContainer
var titulo: Label
var imagem: Texture2D
var zona: Node3D
var localizador: Control

var _painel: Panel
var _foto: TextureRect
var _retrato: TextureRect
var _quem: Label
var _fala: Label
var _atual: Dictionary = {}
var _sombra_virada: ColorRect
var _virando := false
var _tween_virada: Tween
var _pendente: Dictionary = {}


func ocupado() -> bool:
	return _virando


func construir() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)

	pagina = PanelContainer.new()
	pagina.custom_minimum_size = Vector2(1480, 0)
	var papel := StyleBoxFlat.new()
	papel.bg_color = Color("eee3c8")
	papel.border_color = Color("171512")
	papel.set_border_width_all(5)
	papel.set_content_margin_all(18)
	papel.shadow_color = Color(0, 0, 0, 0.65)
	papel.shadow_size = 18
	papel.shadow_offset = Vector2(8, 10)
	pagina.add_theme_stylebox_override("panel", papel)
	centro.add_child(pagina)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pagina.add_child(v)
	titulo = Estilo.texto(v, "", 34, Color("211c16"), true)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	area = Control.new()
	area.custom_minimum_size = Vector2(1280, 720)
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.clip_contents = true
	v.add_child(area)

	_painel = Panel.new()
	_painel.clip_contents = true
	_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color("24231e")
	_painel.add_theme_stylebox_override("panel", fundo)
	area.add_child(_painel)

	_foto = TextureRect.new()
	_foto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel.add_child(_foto)

	var borda := Panel.new()
	borda.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	borda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var contorno := StyleBoxFlat.new()
	contorno.bg_color = Color(0, 0, 0, 0)
	contorno.border_color = Color("171512")
	contorno.set_border_width_all(5)
	borda.add_theme_stylebox_override("panel", contorno)
	_painel.add_child(borda)

	_sombra_virada = ColorRect.new()
	_sombra_virada.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sombra_virada.color = Color(0.08, 0.07, 0.05, 0)
	_sombra_virada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel.add_child(_sombra_virada)

	faixa = PanelContainer.new()
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("f3d98d")
	estilo.border_color = Color("171512")
	estilo.set_border_width_all(3)
	estilo.content_margin_left = 16
	estilo.content_margin_right = 16
	estilo.content_margin_top = 10
	estilo.content_margin_bottom = 12
	faixa.add_theme_stylebox_override("panel", estilo)
	v.add_child(faixa)

	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 14)
	faixa.add_child(h)
	_retrato = TextureRect.new()
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_retrato.custom_minimum_size = Vector2(72, 86)
	_retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_retrato.visible = false
	h.add_child(_retrato)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override("separation", 2)
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(textos)
	_quem = Estilo.texto(textos, "", 20, Color("8b3d2b"), true)
	_fala = Estilo.paragrafo(textos, "", 26, Color("1c1915"))
	_fala.custom_minimum_size.y = 72

	rodape = VBoxContainer.new()
	rodape.add_theme_constant_override("separation", 6)
	v.add_child(rodape)
	visible = false


func limpar() -> void:
	if _tween_virada and _tween_virada.is_valid():
		_tween_virada.kill()
	_virando = false
	_pendente.clear()
	_atual.clear()
	imagem = null
	if _foto:
		_foto.texture = null
		_foto.material = null
	if _fala:
		_fala.text = ""
	if _quem:
		_quem.text = ""
	if _retrato:
		_retrato.texture = null
		_retrato.visible = false
	if pagina:
		pagina.scale = Vector2.ONE
		pagina.modulate = Color.WHITE
		pagina.rotation_degrees = 0.0
	if _sombra_virada:
		_sombra_virada.color.a = 0.0
	area.custom_minimum_size = Vector2(1280, 720)


func definir_imagem(tex: Texture2D) -> void:
	imagem = tex
	if _atual.is_empty() or not bool(_atual.get("ilustracao", false)):
		_aplicar_imagem()


func adicionar(quem: String, fala: String, ilustracao: Texture2D = null) -> void:
	var dados := {"quem": quem, "fala": fala, "ilustracao": ilustracao}
	if _atual.is_empty():
		_mostrar(dados)
		_painel.modulate.a = 0.0
		faixa.modulate.a = 0.0
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_painel, "modulate:a", 1.0, 0.28)
		tw.tween_property(faixa, "modulate:a", 1.0, 0.28)
		return
	if _virando:
		_pendente = dados
		return
	_virar_para(dados)


func _mostrar(dados: Dictionary) -> void:
	_atual = dados
	var quem := str(dados["quem"])
	var fala := str(dados["fala"])
	var ilustracao: Texture2D = dados.get("ilustracao")
	var narrador: bool = Balao.narrador(quem) if Balao else quem == "Narrador"
	var estilo := faixa.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	estilo.bg_color = Color("f3d98d") if narrador else Color(1, 0.985, 0.94, 0.97)
	estilo.set_corner_radius_all(0 if narrador else 10)
	faixa.add_theme_stylebox_override("panel", estilo)
	_quem.visible = not narrador
	_quem.text = "" if narrador else quem
	_fala.text = fala
	var retrato: Texture2D = Balao.obter_retrato(quem)
	_retrato.texture = retrato
	_retrato.visible = retrato != null and not narrador
	if ilustracao != null:
		_atual["imagem"] = ilustracao
		_atual["ilustracao"] = true
		_foto.material = null
	else:
		_atual["ilustracao"] = false
		if not _atual.has("imagem"):
			_atual["imagem"] = imagem
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://assets/shaders/gibi.gdshader")
		_foto.material = mat
	_aplicar_imagem()


func _virar_para(dados: Dictionary) -> void:
	_virando = true
	_pendente.clear()
	if _tween_virada and _tween_virada.is_valid():
		_tween_virada.kill()
	pagina.pivot_offset = Vector2(0.0, pagina.size.y * 0.5)
	_tween_virada = create_tween()
	_tween_virada.set_trans(Tween.TRANS_SINE)
	_tween_virada.tween_property(pagina, "scale:x", 0.04, 0.22).set_ease(Tween.EASE_IN)
	_tween_virada.parallel().tween_property(pagina, "rotation_degrees", -7.0, 0.22).set_ease(Tween.EASE_IN)
	_tween_virada.parallel().tween_property(_sombra_virada, "color:a", 0.45, 0.22)
	_tween_virada.tween_callback(_mostrar.bind(dados))
	_tween_virada.tween_property(pagina, "scale:x", 1.0, 0.24).set_ease(Tween.EASE_OUT)
	_tween_virada.parallel().tween_property(pagina, "rotation_degrees", 0.0, 0.24).set_ease(Tween.EASE_OUT)
	_tween_virada.parallel().tween_property(_sombra_virada, "color:a", 0.0, 0.24)
	_tween_virada.tween_callback(_fim_virada)


func _fim_virada() -> void:
	_virando = false
	pagina.scale = Vector2.ONE
	pagina.rotation_degrees = 0.0
	_sombra_virada.color.a = 0.0
	if not _pendente.is_empty():
		var proxima := _pendente.duplicate()
		_pendente.clear()
		_virar_para(proxima)


func _organizar(_animar: bool) -> void:
	_aplicar_imagem()


func ajustar_espaco(com_escolhas: int) -> void:
	# Reduz a área da imagem quando há escolhas, mantendo a página na tela.
	var altura := 720.0
	if com_escolhas > 0:
		altura = maxf(480.0, 720.0 - 70.0 - float(com_escolhas) * 52.0)
	area.custom_minimum_size.y = altura
	area.custom_minimum_size.x = altura * 16.0 / 9.0
	_aplicar_imagem()


func _aplicar_imagem() -> void:
	var fonte: Texture2D = _atual.get("imagem", imagem)
	if fonte == null:
		_foto.texture = null
		return
	var tam := fonte.get_size()
	if tam.x <= 0 or tam.y <= 0:
		return
	# Mostra a ilustração inteira o bastante para o rosto ficar no alto,
	# acima da faixa de texto.
	if bool(_atual.get("ilustracao", false)):
		_foto.texture = fonte
		_foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		return
	var aspecto := area.custom_minimum_size.x / maxf(1.0, area.custom_minimum_size.y)
	var zoom := 1.0
	var centro := tam * 0.5
	var quem := str(_atual.get("quem", "Narrador"))
	var alvo: Node3D = null
	if is_instance_valid(zona) and not Balao.narrador(quem):
		alvo = _localizar(quem)
	if alvo == null and is_instance_valid(zona):
		alvo = zona.get("jogador")
	if alvo != null and is_instance_valid(zona):
		var cam = zona.get("camera")
		if cam != null:
			var tela: Vector2 = cam.unproject_position(alvo.global_position + Vector3(0, 0.9, 0))
			var vp: Vector2 = cam.get_viewport().get_visible_rect().size
			centro = tela / vp * tam
			zoom = 1.35
	var cw := tam.x / zoom
	var ch := cw / aspecto
	if ch > tam.y / zoom:
		ch = tam.y / zoom
		cw = ch * aspecto
	if cw > tam.x:
		cw = tam.x
		ch = cw / aspecto
	if ch > tam.y:
		ch = tam.y
		cw = ch * aspecto
	# Enquadra um pouco acima do centro para o rosto não ficar na borda de baixo.
	centro.y -= ch * 0.08
	var x := clampf(centro.x - cw * 0.5, 0.0, tam.x - cw)
	var y := clampf(centro.y - ch * 0.5, 0.0, tam.y - ch)
	var atlas := AtlasTexture.new()
	atlas.atlas = fonte
	atlas.region = Rect2(x, y, cw, ch)
	atlas.filter_clip = true
	_foto.texture = atlas
	_foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED


func _localizar(quem: String) -> Node3D:
	if localizador != null and is_instance_valid(localizador):
		return localizador.localizar(quem)
	return null
