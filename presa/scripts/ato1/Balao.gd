extends Control
## Balão de fala posicionado sobre o mapa, compartilhado por diálogos e comentários.

const MARGEM := 28.0

var zona: Node3D
var painel: PanelContainer
var retrato_caixa: Panel
var retrato: TextureRect
var inicial: Label
var conteudo: VBoxContainer
var falante: Label
var texto: Label
var rodape: HBoxContainer
var dica: Label
var cauda: Control

var ambiente := false
var quem := ""
var restante := 4.0
var duracao := 4.0
var _alvo := Vector2.ZERO
var _tem_alvo := false
var _cor := Color(0.055, 0.058, 0.048, 0.97)
var _borda := Color("c4aa7e")
var _retrato_atual := "\u0001"
static var _cache := {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func construir(eh_ambiente: bool = false) -> void:
	ambiente = eh_ambiente
	theme = Estilo.tema()

	painel = PanelContainer.new()
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE if ambiente else Control.MOUSE_FILTER_STOP
	add_child(painel)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16 if ambiente else 22)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(linha)

	retrato_caixa = Panel.new()
	var lado := Vector2(76, 88) if ambiente else Vector2(142, 166)
	retrato_caixa.custom_minimum_size = lado
	retrato_caixa.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	retrato_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	retrato_caixa.clip_contents = true
	var moldura := Estilo.caixa(Color("292b23"), Color(0.65, 0.57, 0.42, 0.8), 0)
	moldura.set_corner_radius_all(10)
	retrato_caixa.add_theme_stylebox_override("panel", moldura)
	linha.add_child(retrato_caixa)

	inicial = Estilo.texto(retrato_caixa, "", 40 if ambiente else 68, Color("e8c997"), true)
	inicial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inicial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inicial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	retrato = TextureRect.new()
	retrato.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	retrato.offset_left = 2
	retrato.offset_top = 2
	retrato.offset_right = -2
	retrato.offset_bottom = -2
	retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	retrato_caixa.add_child(retrato)

	conteudo = VBoxContainer.new()
	conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conteudo.add_theme_constant_override("separation", 4 if ambiente else 8)
	conteudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(conteudo)

	if ambiente:
		falante = Estilo.texto(conteudo, "", 25, Color("e8c997"), true)
		texto = Estilo.paragrafo(conteudo, "", 25, Color("f2ebdc"))

	cauda = Control.new()
	cauda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cauda.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cauda)
	cauda.draw.connect(_desenhar_cauda)

	if not ambiente:
		rodape = HBoxContainer.new()
		rodape.add_theme_constant_override("separation", 12)
		rodape.mouse_filter = Control.MOUSE_FILTER_IGNORE
		conteudo.add_child(rodape)
		dica = Estilo.texto(rodape, "", 19, Color("c5bca6"))
		dica.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dica.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


static func normalizar(s: String) -> String:
	var n := s.strip_edges().to_lower()
	var de := "áàâãäéèêëíìîïóòôõöúùûüç"
	var para := "aaaaaeeeeiiiiooooouuuuc"
	for i in de.length():
		n = n.replace(de[i], para[i])
	return n


static func chave(s: String) -> String:
	var n := normalizar(s).split(",")[0].split("(")[0].strip_edges()
	for prefixo in ["dra. ", "dr. ", "seu ", "dona "]:
		if n.begins_with(prefixo):
			n = n.substr(prefixo.length()).strip_edges()
	return n


static func narrador(s: String) -> bool:
	return chave(s) in ["", "narrador", "narradora", "narracao"]


static func remoto(s: String) -> bool:
	var n := normalizar(s)
	return "radio" in n or "gravacao" in n or "transmissao" in n


static func valido(n) -> bool:
	if n == null or not is_instance_valid(n):
		return false
	return n is Node3D and n.is_inside_tree() and not n.is_queued_for_deletion() and n.is_visible_in_tree()


var _localizado = null
var _localizado_quem := ""
var _proxima_busca := 0

func localizar(s: String) -> Node3D:
	var agora := Time.get_ticks_msec()
	if s == _localizado_quem and agora < _proxima_busca:
		if _localizado == null:
			return null
		if valido(_localizado):
			return _localizado
	_localizado = _buscar(s)
	_localizado_quem = s
	_proxima_busca = agora + 250
	return _localizado


func _buscar(s: String) -> Node3D:
	if zona == null or not is_instance_valid(zona) or narrador(s) or remoto(s):
		return null
	var k := chave(s)
	var jogador = zona.get("jogador")
	if k in ["voce", "jogador", "protagonista", "sobrevivente"]:
		return jogador if valido(jogador) else null
	if k == "helena" or k.begins_with("helena "):
		var h = zona.get("helena")
		return h if valido(h) else null

	var melhor: Node3D = null
	var menor := INF
	var candidatos: Array = zona.find_children("*", "Node3D", true, false)
	for n in candidatos:
		if not n is Personagem or not valido(n):
			continue
		var p := n as Personagem
		var corresponde := chave(p.nome) == k and k != ""
		if k in ["infectado", "infectada", "infectados", "zumbi", "zumbis"] and p.aparencia == "infectado":
			corresponde = p.get("vivo") == null or bool(p.get("vivo"))
		if not corresponde and p.nome == "" and p.aparencia == k:
			corresponde = true
		if corresponde:
			var d := 0.0
			if valido(jogador):
				d = p.global_position.distance_squared_to(jogador.global_position)
			if d < menor:
				menor = d
				melhor = p
	return melhor


static func _textura(caminho: String) -> Texture2D:
	if not _cache.has(caminho):
		_cache[caminho] = load(caminho) if ResourceLoader.exists(caminho) else null
	return _cache[caminho] as Texture2D


static func obter_retrato(s: String) -> Texture2D:
	if narrador(s):
		return null
	var k := chave(s)
	var arquivo := ""
	var regiao := Rect2()
	if k == "helena" or k.begins_with("helena "):
		arquivo = "helena-sprite.webp"
		regiao = Rect2(0.273, 0.034, 0.453, 0.397)
	elif k in ["voce", "jogador", "protagonista", "sobrevivente"]:
		arquivo = "sobrevivente-sprite.webp"
		regiao = Rect2(0.247, 0.088, 0.495, 0.435)
	elif k in ["bandido", "bandidos"]:
		arquivo = "bandido-sprite.webp"
		regiao = Rect2(0.235, 0.065, 0.53, 0.465)
	else:
		var slug := k.replace(" ", "-").replace("/", "-")
		for extensao in ["webp", "png", "jpg"]:
			var caminho := "res://assets/retratos/%s.%s" % [slug, extensao]
			if ResourceLoader.exists(caminho):
				return _textura(caminho)
		return null
	var id := arquivo
	if _cache.has("atlas:" + id):
		return _cache["atlas:" + id]
	var tex := _textura("res://assets/retratos/" + arquivo)
	if tex == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	var tam := tex.get_size()
	atlas.region = Rect2(regiao.position * tam, regiao.size * tam)
	atlas.filter_clip = true
	_cache["atlas:" + id] = atlas
	return atlas


func definir_falante(s: String) -> void:
	quem = s
	if _retrato_atual == s:
		return
	_retrato_atual = s
	var tex := obter_retrato(s)
	retrato.texture = tex
	retrato.visible = tex != null
	inicial.visible = tex == null
	var k := chave(s)
	if narrador(s):
		inicial.text = "…"
	elif k == "radio":
		inicial.text = "R"
	else:
		inicial.text = k.left(1).to_upper() if k != "" else "?"
	var cor_fundo := Color("292b23")
	if remoto(s):
		cor_fundo = Color("203033")
	elif tex == null and not narrador(s):
		cor_fundo = Color.from_hsv(float(abs(k.hash()) % 100) / 100.0, 0.22, 0.25)
	var moldura := Estilo.caixa(cor_fundo, Color(0.65, 0.57, 0.42, 0.8), 0)
	moldura.set_corner_radius_all(10)
	retrato_caixa.add_theme_stylebox_override("panel", moldura)

	_cor = Color(0.055, 0.058, 0.048, 0.97)
	_borda = Color("c4aa7e")
	if narrador(s):
		_cor = Color(0.045, 0.052, 0.055, 0.96)
		_borda = Color("858b83")
	elif remoto(s):
		_cor = Color(0.045, 0.075, 0.078, 0.97)
		_borda = Color("83aaa5")
	var estilo := Estilo.caixa(_cor, _borda, 16 if ambiente else 22)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(10 if narrador(s) else 24)
	estilo.shadow_color = Color(0, 0, 0, 0.42)
	estilo.shadow_size = 12
	estilo.shadow_offset = Vector2(0, 5)
	painel.add_theme_stylebox_override("panel", estilo)


func _quebrar(s: String, fonte: Font, fs: int, largura: float) -> String:
	var linhas: Array[String] = []
	for paragrafo in s.split("\n"):
		var linha := ""
		for palavra in paragrafo.split(" "):
			var tentativa := palavra if linha == "" else linha + " " + palavra
			if linha != "" and fonte.get_string_size(tentativa, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > largura:
				linhas.append(linha)
				linha = palavra
			else:
				linha = tentativa
		linhas.append(linha)
	return "\n".join(linhas)


func _projetar(cam: Camera3D, p: Vector3) -> Vector2:
	var ponto := cam.unproject_position(p)
	return get_global_transform().affine_inverse() * ponto


func atualizar(obstaculos: Array = []) -> void:
	if not is_visible_in_tree():
		return
	var tela := size
	if tela.x <= 0 or tela.y <= 0:
		tela = get_viewport_rect().size
	var largura := 560.0 if ambiente else 900.0
	if texto != null:
		var fonte := texto.get_theme_font("font")
		var fs := texto.get_theme_font_size("font_size")
		var natural := fonte.get_string_size(texto.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var extra := 190.0 if ambiente else 260.0
		largura = clampf(natural + extra, 360.0 if ambiente else 650.0, largura)
		if not ambiente and conteudo.get_child_count() > 0:
			for c in conteudo.get_children():
				if c is VBoxContainer and c.visible:
					for b in c.get_children():
						if b is Button and b.visible:
							largura = 900.0
	largura = minf(largura, tela.x - MARGEM * 2.0)
	if not ambiente:
		# Quebra manual evita o cálculo incorreto de altura de botões com autowrap.
		var disponivel := largura - 44.0 - 142.0 - 22.0 - 48.0
		for c in conteudo.get_children():
			if c is VBoxContainer and c.visible:
				for b in c.get_children():
					if b is Button and b.visible and not b.is_queued_for_deletion():
						if not b.has_meta("texto_original"):
							b.set_meta("texto_original", b.text)
						var original := str(b.get_meta("texto_original"))
						var fonte_b: Font = b.get_theme_font("font")
						var fs_b: int = b.get_theme_font_size("font_size")
						b.autowrap_mode = TextServer.AUTOWRAP_OFF
						var quebrado := _quebrar(original, fonte_b, fs_b, maxf(100.0, disponivel))
						if b.text != quebrado:
							b.text = quebrado
						var linhas := quebrado.count("\n") + 1
						b.custom_minimum_size.y = maxf(52.0, linhas * fonte_b.get_height(fs_b) + 26.0)
	painel.custom_minimum_size = Vector2(largura, 0)
	painel.size = Vector2(largura, 0)
	var altura := painel.get_combined_minimum_size().y
	painel.size = Vector2(largura, altura)
	var tam := painel.size

	var cam: Camera3D = null
	if zona != null and is_instance_valid(zona):
		cam = zona.get("camera") as Camera3D
		if cam == null:
			cam = zona.get_viewport().get_camera_3d()

	var personagem := localizar(quem)
	_tem_alvo = false
	var corpo := Rect2()
	var pes := Vector2.ZERO
	if personagem != null and cam != null:
		var cabeca := personagem.global_position + Vector3(0, 1.85, 0)
		_alvo = _projetar(cam, cabeca)
		pes = _projetar(cam, personagem.global_position)
		_tem_alvo = true
		var rotulo = personagem.get("rotulo")
		if rotulo != null and is_instance_valid(rotulo) and rotulo is Label3D and rotulo.is_visible_in_tree():
			var p_rotulo := _projetar(cam, rotulo.global_position)
			_alvo.y = minf(_alvo.y, p_rotulo.y - 24.0)
		var topo := minf(_alvo.y, pes.y)
		var baixo := maxf(_alvo.y, pes.y)
		corpo = Rect2(Vector2(_alvo.x - 42, topo - 12), Vector2(84, maxf(40, baixo - topo + 24)))
		if cam.is_position_behind(cabeca):
			_alvo = tela - _alvo
		_alvo = _alvo.clamp(Vector2(MARGEM, MARGEM), tela - Vector2(MARGEM, MARGEM))

	var candidatos: Array[Vector2] = []
	if _tem_alvo:
		candidatos = [
			Vector2(_alvo.x - tam.x * 0.5, _alvo.y - tam.y - 58),
			Vector2(_alvo.x + 85, _alvo.y - tam.y * 0.55),
			Vector2(_alvo.x - tam.x - 85, _alvo.y - tam.y * 0.55),
			Vector2(_alvo.x - tam.x * 0.5, maxf(pes.y, _alvo.y) + 55),
			Vector2(_alvo.x - tam.x + 100, _alvo.y - tam.y - 58),
			Vector2(_alvo.x - 100, _alvo.y - tam.y - 58),
			Vector2(_alvo.x + 85, pes.y + 30),
			Vector2(_alvo.x - tam.x - 85, pes.y + 30),
			Vector2(_alvo.x - tam.x * 0.5, _alvo.y + 58),
		]
	else:
		var x := (tela.x - tam.x) * 0.5
		if remoto(quem):
			x = tela.x - tam.x - 64
		candidatos = [
			Vector2(x, tela.y - tam.y - (150.0 if ambiente else 64.0)),
			Vector2(x, 190.0 if ambiente else 64.0),
			Vector2(64, tela.y - tam.y - (150.0 if ambiente else 64.0)),
			Vector2(64, 190.0 if ambiente else 64.0),
		]
		if cam != null and zona != null:
			var jogador = zona.get("jogador")
			if valido(jogador):
				var p := _projetar(cam, jogador.global_position + Vector3(0, 1.0, 0))
				corpo = Rect2(p - Vector2(55, 100), Vector2(110, 200))

	var melhor := Vector2.ZERO
	var menor := INF
	var limite := (tela - tam - Vector2(MARGEM, MARGEM)).max(Vector2(MARGEM, MARGEM))
	for i in candidatos.size():
		var pos := candidatos[i].clamp(Vector2(MARGEM, MARGEM), limite)
		var r := Rect2(pos, tam)
		var custo := float(i) * 35.0
		if corpo.has_area():
			custo += _sobreposicao(r.grow(12), corpo) * 2.0
		for o in obstaculos:
			custo += _sobreposicao(r, o as Rect2) * 1.5
		if _tem_alvo:
			var proximo := _alvo.clamp(r.position, r.end)
			custo += proximo.distance_to(_alvo) * 0.65
		if custo < menor:
			menor = custo
			melhor = pos
	painel.position = melhor.round()
	cauda.queue_redraw()


func _sobreposicao(a: Rect2, b: Rect2) -> float:
	if not a.intersects(b):
		return 0.0
	var r := a.intersection(b)
	return r.size.x * r.size.y / 20.0


func _desenhar_cauda() -> void:
	if not _tem_alvo or painel == null:
		return
	var r := Rect2(painel.position, painel.size)
	if r.grow(4).has_point(_alvo):
		return
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var centro := Vector2.ZERO
	var dentro := Vector2.ZERO
	var meia := 15.0 if ambiente else 21.0

	# Escolhe o lado do balão voltado para quem está falando.
	var relativo := (_alvo - r.get_center()) / (r.size * 0.5)
	if absf(relativo.y) >= absf(relativo.x):
		var x := clampf(_alvo.x, r.position.x + 42, r.end.x - 42)
		var sinal_y := 1.0 if relativo.y > 0 else -1.0
		centro = Vector2(x, r.end.y if sinal_y > 0 else r.position.y)
		dentro = Vector2(0, -sinal_y * 5)
		a = centro + Vector2(-meia, 0)
		b = centro + Vector2(meia, 0)
	else:
		var y := clampf(_alvo.y, r.position.y + 36, r.end.y - 36)
		var sinal_x := 1.0 if relativo.x > 0 else -1.0
		centro = Vector2(r.end.x if sinal_x > 0 else r.position.x, y)
		dentro = Vector2(-sinal_x * 5, 0)
		a = centro + Vector2(0, -meia)
		b = centro + Vector2(0, meia)

	var distancia := centro.distance_to(_alvo)
	if distancia < 8:
		return
	var comprimento := minf(distancia - 4.0, 70.0)
	var ponta := centro + (_alvo - centro).normalized() * comprimento
	var preenchimento := _cor
	preenchimento.a = 1.0
	cauda.draw_colored_polygon(PackedVector2Array([a + dentro, ponta, b + dentro]), preenchimento)
	cauda.draw_line(a, ponta, _borda, 2.0, true)
	cauda.draw_line(b, ponta, _borda, 2.0, true)
