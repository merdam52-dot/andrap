extends CanvasLayer
## Interface mínima do teste.

var z: Node3D
var raiz: Control
var tela: ShaderMaterial
var _mira: Control
var _vida: ProgressBar
var _folego: ProgressBar
var _arma: Label
var _estado: Label
var _aviso: Label
var _acao: Label
var _sangue: PanelContainer
var _sangue_txt: Label
var _ajuda: Label
var _camera: Label
var _menu: Control
var _menu_titulo: Label
var _continuar: Button
var _tempo_aviso := 0.0
var _tempo_ajuda := 14.0
var acerto := 0.0

const AJUDA := "WASD  andar     Shift  correr     C  agachar\nMouse  olhar     Botão direito  mirar\nBotão esquerdo  atirar     V  ataque furtivo\n1 / 2 / X  trocar arma     R  recarregar\nE  pegar     B  bandagem     L  lanterna\nTab  trocar câmera     Q  trocar ombro     K  cena do abraço     Esc  pausa"


func _ready() -> void:
	raiz = Estilo.raiz(self)
	var veu := ColorRect.new()
	veu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela = ShaderMaterial.new()
	tela.shader = preload("res://prototipo_3p/shaders/tela.gdshader")
	veu.material = tela
	raiz.add_child(veu)

	_mira = Control.new()
	_mira.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mira.draw.connect(_desenhar_mira)
	raiz.add_child(_mira)

	var canto := VBoxContainer.new()
	_ancorar(canto, Vector2(0, 1), Vector2(48, -150), Vector2(320, 110))
	_estado = _rotulo(canto, "", 22, Estilo.SUAVE)
	_vida = Estilo.barra(canto, Color("b8473a"))
	_vida.custom_minimum_size.y = 10
	_folego = Estilo.barra(canto, Color("b9b39c"))
	_folego.custom_minimum_size.y = 5

	_arma = _rotulo(raiz, "", 30)
	_ancorar(_arma, Vector2(1, 1), Vector2(-548, -100), Vector2(500, 50))
	_arma.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_camera = _rotulo(raiz, "", 20, Estilo.SUAVE)
	_ancorar(_camera, Vector2(1, 0), Vector2(-548, 32), Vector2(500, 30))
	_camera.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_ajuda = _rotulo(raiz, AJUDA, 21, Estilo.OSSO)
	_ancorar(_ajuda, Vector2(0, 0), Vector2(48, 32), Vector2(700, 220))

	_acao = _rotulo(raiz, "", 26)
	_ancorar(_acao, Vector2(0.5, 0.5), Vector2(-400, 90), Vector2(800, 40))
	_acao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_aviso = _rotulo(raiz, "", 26)
	_ancorar(_aviso, Vector2(0.5, 1), Vector2(-560, -190), Vector2(1120, 40))
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_sangue = PanelContainer.new()
	_sangue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sangue.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.25, 0.025, 0.03, 0.92), Color("ff5148"), 18))
	_ancorar(_sangue, Vector2(0.5, 0), Vector2(-260, 80), Vector2(520, 0))
	var col := VBoxContainer.new()
	_sangue.add_child(col)
	var t := Estilo.texto(col, "VOCÊ ESTÁ SANGRANDO!", 40, Color("fff0e8"), true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sangue_txt = Estilo.texto(col, "", 22, Color("ffe0d6"))
	_sangue_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_criar_menu()


func _ancorar(c: Control, a: Vector2, pos: Vector2, tam: Vector2) -> void:
	if c.get_parent() == null:
		raiz.add_child(c)
	c.anchor_left = a.x
	c.anchor_right = a.x
	c.anchor_top = a.y
	c.anchor_bottom = a.y
	c.offset_left = pos.x
	c.offset_top = pos.y
	c.offset_right = pos.x + tam.x
	c.offset_bottom = pos.y + tam.y


func _rotulo(pai: Node, txt: String, tam: int, cor := Estilo.OSSO) -> Label:
	var l := Estilo.texto(pai, txt, tam, cor)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	return l


func _criar_menu() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.6)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	_menu = fundo
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.add_child(centro)
	var painel := PanelContainer.new()
	painel.custom_minimum_size.x = 640
	centro.add_child(painel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	painel.add_child(col)
	_menu_titulo = Estilo.texto(col, "", 64, Estilo.OSSO, true)
	_menu_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ajuda := Estilo.texto(col, AJUDA, 22, Estilo.SUAVE)
	ajuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continuar = Estilo.botao(col, "Continuar", func(): z.pausar(false), true)
	Estilo.botao(col, "Cena do abraço", func(): z.abrir_cena_romance())
	Estilo.botao(col, "Reiniciar teste", func(): z.reiniciar())
	Estilo.botao(col, "Sair", func(): get_tree().quit())
	for b in col.get_children():
		if b is Button:
			b.custom_minimum_size.y = 60
	_menu.visible = false


func mostrar_menu(titulo: String, pode_continuar: bool) -> void:
	_menu.visible = titulo != ""
	_menu_titulo.text = titulo
	_continuar.visible = pode_continuar


func avisar(txt: String, dur := 3.5) -> void:
	_aviso.text = txt
	_tempo_aviso = dur


func alternar_ajuda() -> void:
	_tempo_ajuda = 0.0 if _tempo_ajuda > 0.0 else 9999.0


func _process(dt: float) -> void:
	if z.jogador == null:
		return
	acerto = maxf(0.0, acerto - dt * 4.0)
	_tempo_aviso -= dt
	_tempo_ajuda -= dt
	_aviso.modulate.a = clampf(_tempo_aviso, 0.0, 1.0)
	_ajuda.modulate.a = clampf(_tempo_ajuda, 0.0, 0.85)
	_vida.value = z.vida
	_folego.value = z.folego
	_folego.modulate.a = 1.0 if z.folego < 99.0 else 0.25
	_estado.text = "%s   ·   Bandagens: %d" % [z.estado_texto(), z.bandagens]
	if z.arma == "pistola":
		_arma.text = "Recarregando…" if z.recarga > 0.0 else "Pistola   %d / %d" % [z.pente, z.reserva]
	elif z.arma == "faca":
		_arma.text = "Faca"
	else:
		_arma.text = "Desarmado" + ("   ·   Garrafa  [G]" if z.historia and z.historia._garrafa_na_mao else "")
	_camera.text = ("Câmera isométrica" if z.isometrico else ("Câmera em primeira pessoa" if z.primeira_pessoa else "Câmera em terceira pessoa")) + "   [Tab] trocar   [H] ajuda"
	_acao.text = z.acao_texto()
	_sangue.visible = z.sangrando and z.vida > 0.0
	_sangue_txt.text = "Pressione B para usar uma bandagem (%d)" % z.bandagens if z.bandagens > 0 else "Sem bandagens. Evite novos ataques."
	tela.set_shader_parameter("dano", z.dano)
	tela.set_shader_parameter("sangue", 1.0 if z.sangrando else 0.0)
	tela.set_shader_parameter("mira", z.peso_mira)
	_mira.queue_redraw()


func _desenhar_mira() -> void:
	if z.fase != 0 or z.faca.ativo:
		return
	var c := _mira.size * 0.5
	if z.isometrico:
		c = _mira.get_local_mouse_position()
	var cor := Color(1, 1, 1, 0.85)
	if z.mira_no_alvo:
		cor = Color(1.0, 0.35, 0.25, 0.95)
	if z.arma_erguida() or z.isometrico:
		var a: float = lerpf(22.0, 9.0, z.peso_mira) + z.recuo * 14.0
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			_mira.draw_line(c + d * a, c + d * (a + 10), Color(0, 0, 0, 0.6), 4)
			_mira.draw_line(c + d * a, c + d * (a + 10), cor, 2)
		_mira.draw_circle(c, 2.0, cor)
	else:
		_mira.draw_circle(c, 2.5, Color(1, 1, 1, 0.35))
	if acerto > 0.0:
		for d in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			_mira.draw_line(c + d * 8, c + d * 15, Color(1, 1, 1, acerto), 3)
