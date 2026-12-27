extends Control
## Aviso persistente e efeitos visuais enquanto o jogador está sangrando.

var z: Node3D
var e: CanvasLayer
var painel: PanelContainer
var titulo: Label
var detalhe: Label
var acao: Button
var bordas: ColorRect
var material_bordas: ShaderMaterial
var marcador: Control
var estilo: StyleBoxFlat
var tempo := 0.0
var rastro: Array[Dictionary] = []
var intervalo := 0.0
var batida := 0.0
var mapa_anterior: Node3D
var estava_sangrando := false
var fonte: Font


func _ready() -> void:
	name = "AvisoSangramento"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fonte = load("res://assets/fonts/DMSans-Regular.ttf")

	bordas = ColorRect.new()
	bordas.name = "BordasSangramento"
	bordas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bordas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float intensidade = 0.5;
void fragment() {
	vec2 p = abs(UV - vec2(0.5)) * 2.0;
	float borda = smoothstep(0.62, 1.0, max(p.x, p.y));
	COLOR = vec4(0.65, 0.015, 0.025, borda * intensidade);
}
"""
	material_bordas = ShaderMaterial.new()
	material_bordas.shader = shader
	bordas.material = material_bordas
	z.ui.add_child(bordas)
	z.ui.move_child(bordas, 1)
	bordas.visible = false

	marcador = Control.new()
	marcador.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marcador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marcador.draw.connect(_desenhar)
	add_child(marcador)
	# Desenha o efeito do personagem abaixo dos demais elementos da interface.
	z.hud.move_child(self, 0)

	painel = PanelContainer.new()
	painel.name = "PainelSangramento"
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	estilo = Estilo.caixa(Color(0.25, 0.025, 0.03, 0.96), Color("ff5148"), 20)
	estilo.set_border_width_all(3)
	painel.add_theme_stylebox_override("panel", estilo)
	z.hud.add_child(painel)
	painel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	painel.offset_left = -350
	painel.offset_right = 350
	painel.offset_top = 26
	painel.offset_bottom = 26
	painel.grow_vertical = Control.GROW_DIRECTION_END

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(linha)
	var icone := Control.new()
	icone.custom_minimum_size = Vector2(48, 76)
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(icone)
	icone.draw.connect(func(): _gota(icone, icone.size * 0.5, 21.0, Color("ff6b5e")))

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(col)
	titulo = Estilo.texto(col, "VOCÊ ESTÁ SANGRANDO!", 44, Color("fff0e8"), true)
	detalhe = Estilo.paragrafo(col, "", 21, Color("ffe0d6"))
	detalhe.custom_minimum_size.x = 580

	acao = Estilo.botao(col, "", tratar, true)
	acao.custom_minimum_size = Vector2(0, 46)
	acao.add_theme_font_size_override("font_size", 21)
	painel.visible = false


func sangrando() -> bool:
	return bool(z.marcas.get("sv_sangrando", false))


func tratar() -> void:
	if z.fase != z.Fase.EXPLORAR or not sangrando():
		return
	if e.valor("bandagens") > 0:
		e.somar("bandagens", -1)
		z.marcas["sv_sangrando"] = false
		z.vida = minf(100.0, z.vida + 20.0)
		z.audio.tocar("coleta-tecido", -8.0)
		z.avisar("Curativo feito. O sangramento parou.")
		z._salvar()
	elif e.valor("tecido") >= 2:
		e.somar("tecido", -2)
		z.marcas["sv_sangrando"] = false
		z.vida = minf(100.0, z.vida + 20.0)
		z.audio.tocar("coleta-tecido", -8.0)
		z.avisar("Você usou 2 tecidos para fazer um curativo. O sangramento parou.")
		z._salvar()
	else:
		e.abrir_mochila()
	_atualizar(0.0)


func _process(dt: float) -> void:
	_atualizar(dt)


func _atualizar(dt: float) -> void:
	if z == null or z.jogador == null or z.camera == null:
		return
	var ativo := sangrando()
	var visivel: bool = ativo and z.hud.visible and z.fase == z.Fase.EXPLORAR and not e.aberto
	if mapa_anterior != z.mapa:
		mapa_anterior = z.mapa
		rastro.clear()
		intervalo = 0.0
	if not ativo:
		rastro.clear()
		estava_sangrando = false
	elif not estava_sangrando:
		estava_sangrando = true
		intervalo = 0.0
		batida = 0.0
		tempo = 0.0

	painel.visible = visivel
	bordas.visible = visivel
	marcador.visible = visivel
	if not visivel:
		return

	tempo += dt
	intervalo -= dt
	batida -= dt
	for g in rastro:
		g["idade"] = float(g["idade"]) + dt
	rastro = rastro.filter(func(g): return float(g["idade"]) < 8.0)
	if intervalo <= 0.0:
		intervalo = 0.65
		var angulo := tempo * 2.4
		rastro.append({
			"pos": z.jogador.global_position + Vector3(cos(angulo) * 0.28, 0.02, sin(angulo) * 0.28),
			"idade": 0.0
		})
		if rastro.size() > 16:
			rastro.pop_front()
	if batida <= 0.0:
		batida = 2.5 if z.vida <= 35.0 else 4.0
		z.audio.tocar("coracao", -16.0)

	var critico: bool = z.vida <= 35.0
	var pulso := 0.5 + 0.5 * sin(tempo * (5.0 if critico else 3.2))
	material_bordas.set_shader_parameter("intensidade", (0.58 if critico else 0.40) + pulso * 0.25)
	estilo.border_color = Color("b8322d").lerp(Color("ff7565"), pulso)
	titulo.text = "SANGRAMENTO CRÍTICO!" if critico else "VOCÊ ESTÁ SANGRANDO!"
	var texto := "Você está perdendo vida continuamente. Vida: %d" % ceili(z.vida)
	var botao := ""
	if e.valor("bandagens") > 0:
		botao = "Usar bandagem [B] — %s" % ("1 disponível" if e.valor("bandagens") == 1 else "%d disponíveis" % e.valor("bandagens"))
	elif e.valor("tecido") >= 2:
		botao = "Fazer curativo com 2 tecidos [B]"
	else:
		texto += "\nSem bandagens: procure suprimentos com tecido ou bandagens."
		botao = "Abrir mochila [I]"
	if detalhe.text != texto:
		detalhe.text = texto
	if acao.text != botao:
		acao.text = botao
	painel.size = Vector2(700, 0)
	painel.position = Vector2((z.hud.size.x - painel.size.x) * 0.5, 26)
	marcador.queue_redraw()


func _gota(c: Control, centro: Vector2, r: float, cor: Color) -> void:
	var pontos := PackedVector2Array()
	pontos.append(centro + Vector2(0, -r * 1.6))
	for i in range(0, 17):
		var a := lerpf(-PI * 0.15, PI * 1.15, float(i) / 16.0)
		pontos.append(centro + Vector2(cos(a), sin(a)) * r)
	c.draw_colored_polygon(pontos, cor)


func _desenhar() -> void:
	if z == null or z.camera == null or not is_instance_valid(z.jogador):
		return
	for i in rastro.size():
		var g := rastro[i]
		var p: Vector2 = z.camera.unproject_position(g["pos"])
		var alfa := clampf((8.0 - float(g["idade"])) / 2.0, 0.0, 1.0)
		var elipse := PackedVector2Array()
		for j in 12:
			var a := TAU * float(j) / 12.0
			elipse.append(p + Vector2(cos(a) * (10 + i % 3 * 3), sin(a) * (4 + i % 2 * 2)))
		marcador.draw_colored_polygon(elipse, Color(0.85, 0.04, 0.04, 0.9 * alfa))

	var corpo: Vector2 = z.camera.unproject_position(z.jogador.global_position + Vector3(0, 1.0, 0))
	for i in 3:
		var fase := fmod(tempo * 1.2 + float(i) / 3.0, 1.0)
		var lado := -1.0 if i == 1 else 1.0
		var p := corpo + Vector2(lado * (12.0 + fase * 24.0) + float(i - 1) * 4.0, -8.0 + fase * fase * 55.0)
		_gota(marcador, p, 5.0, Color(1.0, 0.12, 0.10, 1.0 - fase * 0.65))

	var texto := "SANGRANDO"
	var largura := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
	var caixa := Rect2(corpo + Vector2(42, -48), Vector2(largura + 43, 36))
	if caixa.end.x > size.x - 20:
		caixa.position.x = corpo.x - 42 - caixa.size.x
	caixa.position.y = clampf(caixa.position.y, 20, size.y - 140)
	marcador.draw_style_box(Estilo.caixa(Color(0.35, 0.02, 0.03, 0.94), Color("ff6255"), 4), caixa)
	_gota(marcador, Vector2(caixa.position.x + 16, caixa.position.y + 21), 6.0, Color("ffb0a3"))
	marcador.draw_string(fonte, Vector2(caixa.position.x + 31, caixa.position.y + 26), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("fff4ed"))
