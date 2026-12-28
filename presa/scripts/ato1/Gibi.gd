extends Control
## Página de quadrinhos centralizada. Cada fala acrescenta um quadro,
## recortado da imagem real do mapa no momento da cena.

const Balao = preload("res://scripts/ato1/Balao.gd")
const MAXIMO := 4

var pagina: PanelContainer
var area: Control
var rodape: VBoxContainer
var titulo: Label
var quadros: Array[Dictionary] = []
var imagem: Texture2D
var zona: Node3D


func construir() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)

	pagina = PanelContainer.new()
	pagina.custom_minimum_size = Vector2(1460, 0)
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
	area.custom_minimum_size = Vector2(1414, 790)
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(area)
	rodape = VBoxContainer.new()
	rodape.add_theme_constant_override("separation", 6)
	v.add_child(rodape)
	visible = false


func limpar() -> void:
	for q in quadros:
		if is_instance_valid(q["painel"]):
			q["painel"].queue_free()
	quadros.clear()
	imagem = null


func definir_imagem(tex: Texture2D) -> void:
	imagem = tex
	for q in quadros:
		if not q.has("imagem"):
			q["imagem"] = tex
		_aplicar_imagem(q)


func adicionar(quem: String, fala: String, ilustracao: Texture2D = null) -> void:
	if quadros.size() >= MAXIMO:
		var anterior := imagem
		limpar()
		imagem = anterior
	var indice := quadros.size()
	var painel := Panel.new()
	painel.clip_contents = true
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color("24231e")
	painel.add_theme_stylebox_override("panel", fundo)
	area.add_child(painel)

	var foto := TextureRect.new()
	foto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/gibi.gdshader")
	foto.material = mat
	painel.add_child(foto)

	var narrador: bool = Balao.narrador(quem) if Balao else quem == "Narrador"
	var legenda := PanelContainer.new()
	legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("f3d98d") if narrador else Color(1, 0.985, 0.94, 0.97)
	estilo.border_color = Color("171512")
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(0 if narrador else 18)
	estilo.content_margin_left = 16
	estilo.content_margin_right = 16
	estilo.content_margin_top = 9
	estilo.content_margin_bottom = 10
	legenda.add_theme_stylebox_override("panel", estilo)
	painel.add_child(legenda)

	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	legenda.add_child(h)
	var retrato: Texture2D = Balao.obter_retrato(quem)
	if retrato:
		var r := TextureRect.new()
		r.texture = retrato
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.custom_minimum_size = Vector2(64, 76)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(r)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override("separation", 0)
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(textos)
	if not narrador:
		Estilo.texto(textos, quem, 19, Color("8b3d2b"), true)
	var l := Estilo.paragrafo(textos, fala, 23, Color("1c1915"))

	var borda := Panel.new()
	borda.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	borda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var contorno := StyleBoxFlat.new()
	contorno.bg_color = Color(0, 0, 0, 0)
	contorno.border_color = Color("171512")
	contorno.set_border_width_all(5)
	borda.add_theme_stylebox_override("panel", contorno)
	painel.add_child(borda)

	var q := {"painel": painel, "foto": foto, "legenda": legenda, "quem": quem, "indice": indice, "texto": l}
	if ilustracao != null:
		q["imagem"] = ilustracao
		q["ilustracao"] = true
		foto.material = null
	quadros.append(q)
	_organizar(true)
	painel.modulate.a = 0.0
	var tw := painel.create_tween()
	tw.tween_property(painel, "modulate:a", 1.0, 0.28)


func _organizar(animar: bool) -> void:
	var n := quadros.size()
	var w := 1414.0
	var g := 14.0
	var h := 790.0
	var rects: Array[Rect2] = []
	match n:
		1:
			h = 650.0
			rects = [Rect2(0, 0, w, h)]
		2:
			h = 650.0
			rects = [Rect2(0, 0, (w - g) / 2, h), Rect2((w + g) / 2, 0, (w - g) / 2, h)]
		3:
			var a := (h - g) * 0.48
			var b := h - g - a
			rects = [
				Rect2(0, 0, w, a),
				Rect2(0, a + g, (w - g) / 2, b),
				Rect2((w + g) / 2, a + g, (w - g) / 2, b)
			]
		_:
			var a := (h - g) / 2
			rects = [
				Rect2(0, 0, (w - g) * 0.56, a),
				Rect2((w - g) * 0.56 + g, 0, (w - g) * 0.44, a),
				Rect2(0, a + g, (w - g) * 0.44, a),
				Rect2((w - g) * 0.44 + g, a + g, (w - g) * 0.56, a)
			]
	area.custom_minimum_size.y = h
	for i in n:
		var q: Dictionary = quadros[i]
		var p: Panel = q["painel"]
		var r := rects[i]
		p.position = r.position
		p.size = r.size
		var legenda: PanelContainer = q["legenda"]
		var l: Label = q["texto"]
		var narrador := Balao.narrador(str(q["quem"]))
		var fonte := l.get_theme_font("font")
		var tamanho := l.get_theme_font_size("font_size")
		var extra := 40.0 if narrador else 116.0
		var natural := fonte.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
		var desejada := natural + extra
		if natural > 520.0:
			desejada = maxf(560.0, natural * 0.55 + extra)
		var largura := minf(r.size.x - 32.0, minf(900.0, maxf(300.0, desejada)))
		l.custom_minimum_size.x = largura - extra
		legenda.custom_minimum_size = Vector2(largura, 0)
		legenda.reset_size()
		legenda.size = Vector2(largura, 0)
		legenda.position = Vector2(16, 16) if i % 2 == 0 else Vector2(r.size.x - largura - 16, 16)
		_aplicar_imagem(q)


func ajustar_espaco(com_escolhas: int) -> void:
	# Reduz a área das imagens quando há escolhas, mantendo a página na tela.
	var limite := 1010.0
	var extra := 110.0 + float(com_escolhas) * 66.0
	var escala := minf(1.0, (limite - extra) / maxf(1.0, area.custom_minimum_size.y))
	if com_escolhas <= 0:
		escala = 1.0
	area.custom_minimum_size.y = area.custom_minimum_size.y * escala
	if escala < 1.0:
		for q in quadros:
			var p: Panel = q["painel"]
			p.position.y *= escala
			p.size.y *= escala
			_aplicar_imagem(q)


func _aplicar_imagem(q: Dictionary) -> void:
	var foto: TextureRect = q["foto"]
	var fonte: Texture2D = q.get("imagem", imagem)
	if fonte == null:
		foto.texture = null
		return
	var tam := fonte.get_size()
	if tam.x <= 0 or tam.y <= 0:
		return
	var p: Panel = q["painel"]
	var aspecto := p.size.x / maxf(1.0, p.size.y)
	var quem := str(q["quem"])
	var centro := tam * 0.5
	var zoom := 1.0
	var alvo: Node3D = null
	if is_instance_valid(zona) and not Balao.narrador(quem):
		var localizador = get_parent().get_parent()
		alvo = _localizar(quem)
	if alvo == null and is_instance_valid(zona):
		alvo = zona.get("jogador")
	if int(q["indice"]) > 0 or not Balao.narrador(quem):
		zoom = 1.65 if int(q["indice"]) % 2 == 1 else 1.9
	if alvo != null and is_instance_valid(zona):
		var cam = zona.get("camera")
		if cam != null:
			var tela: Vector2 = cam.unproject_position(alvo.global_position + Vector3(0, 0.9, 0))
			var vp: Vector2 = cam.get_viewport().get_visible_rect().size
			centro = tela / vp * tam
	if int(q["indice"]) == 0:
		zoom = 1.0
		centro = tam * 0.5
	if bool(q.get("ilustracao", false)):
		# Preserva a composição da ilustração gerada.
		zoom = 1.0 if int(q["indice"]) % 2 == 0 else 1.12
		centro = tam * 0.5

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
	# Desloca o enquadramento para que a legenda não cubra o rosto.
	centro.y -= ch * 0.12
	var x := clampf(centro.x - cw * 0.5, 0.0, tam.x - cw)
	var y := clampf(centro.y - ch * 0.5, 0.0, tam.y - ch)
	var atlas := AtlasTexture.new()
	atlas.atlas = fonte
	atlas.region = Rect2(x, y, cw, ch)
	atlas.filter_clip = true
	foto.texture = atlas


var localizador: Control

func _localizar(quem: String) -> Node3D:
	if localizador != null and is_instance_valid(localizador):
		return localizador.localizar(quem)
	return null
