extends RefCounted
## Painel numérico usado em todas as fechaduras com senha.

const SENHAS := {"cidade": "543", "estrada": "7284", "farmacia": "316", "deposito": "1996"}


static func renderizar(e: CanvasLayer, pai: Node, id: String) -> void:
	var estado: Dictionary = e.estado(id)
	var senha := str(SENHAS[id])
	var digitado := str(estado.get("teclado", ""))
	var centro := CenterContainer.new()
	centro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pai.add_child(centro)
	var painel := PanelContainer.new()
	painel.name = "PainelSenha"
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("d9dad6")
	estilo.border_color = Color("f2f2ed")
	estilo.set_border_width_all(5)
	estilo.corner_radius_top_left = 18
	estilo.corner_radius_top_right = 18
	estilo.corner_radius_bottom_left = 95
	estilo.corner_radius_bottom_right = 95
	estilo.content_margin_left = 30
	estilo.content_margin_right = 30
	estilo.content_margin_top = 16
	estilo.content_margin_bottom = 30
	estilo.shadow_color = Color(0, 0, 0, 0.5)
	estilo.shadow_size = 12
	painel.add_theme_stylebox_override("panel", estilo)
	centro.add_child(painel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	painel.add_child(v)
	var leds := HBoxContainer.new()
	leds.alignment = BoxContainer.ALIGNMENT_CENTER
	leds.add_theme_constant_override("separation", 16)
	v.add_child(leds)
	var nomes := ["● Power", "● Lock", "● Open"]
	for i in 3:
		var cor := Color("555b55")
		if i == 0:
			cor = Color("3d8b4f")
		elif i == 1 and e.mensagem != "":
			cor = Color("c43c32")
		Estilo.texto(leds, nomes[i], 15, cor)

	var visor := PanelContainer.new()
	visor.add_theme_stylebox_override("panel", Estilo.caixa(Color("26332b"), Color("777c75"), 10))
	v.add_child(visor)
	var mostrado := ""
	for i in senha.length():
		mostrado += (digitado[i] if i < digitado.length() else "–")
		if i < senha.length() - 1:
			mostrado += "  "
	var l := Estilo.texto(visor, mostrado, 42, Color("c5e5b5"), true)
	l.name = "VisorSenha"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var grade := GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 12)
	grade.add_theme_constant_override("v_separation", 10)
	v.add_child(grade)
	for tecla in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "apagar", "0", "confirmar"]:
		var texto: String = tecla
		var cor := Color("a7aaa7")
		if tecla == "apagar":
			texto = "←"
			cor = Color("a84440")
		elif tecla == "confirmar":
			texto = "→"
			cor = Color("4d8c45")
		var b := Button.new()
		b.name = "Tecla_" + str(tecla)
		b.text = texto
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(100, 76)
		b.add_theme_font_size_override("font_size", 34)
		for estado_botao in ["normal", "hover", "pressed"]:
			var s := StyleBoxFlat.new()
			s.bg_color = cor
			if estado_botao == "hover":
				s.bg_color = cor.lightened(0.18)
			elif estado_botao == "pressed":
				s.bg_color = cor.darkened(0.2)
			s.set_corner_radius_all(12)
			s.border_color = Color("777a76")
			s.border_width_bottom = 4
			s.border_width_top = 1
			s.border_width_left = 1
			s.border_width_right = 1
			b.add_theme_stylebox_override(estado_botao, s)
		var fonte := Color("20221f") if tecla not in ["apagar", "confirmar"] else Color("f5f3e9")
		for c in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, fonte)
		b.pressed.connect(pressionar.bind(e, id, str(tecla)))
		grade.add_child(b)


static func pressionar(e: CanvasLayer, id: String, tecla: String) -> void:
	if e.resolvido(id) or not SENHAS.has(id):
		return
	var estado: Dictionary = e.estado(id)
	var digitado := str(estado.get("teclado", ""))
	var senha := str(SENHAS[id])
	e.mensagem = ""
	match tecla:
		"apagar":
			if digitado.length() > 0:
				digitado = digitado.left(digitado.length() - 1)
		"limpar":
			digitado = ""
		"confirmar":
			if digitado == senha:
				estado["teclado"] = ""
				e._concluir(id)
				return
			estado["teclado"] = ""
			e._erro("Senha incorreta. Confira as pistas e tente novamente.")
			return
		_:
			if tecla.length() == 1 and tecla.is_valid_int() and digitado.length() < senha.length():
				digitado += tecla
	estado["teclado"] = digitado
	e._render()


static func entrada(e: CanvasLayer, event: InputEvent) -> bool:
	if not e.tela.begins_with("enigma:") or not event is InputEventKey:
		return false
	var id: String = e.tela.trim_prefix("enigma:")
	if not SENHAS.has(id) or e.resolvido(id):
		return false
	if id == "estrada" and (int(e.estado(id)["frequencia"]) != 1035 or not bool(e.estado(id).get("radio_soldado", false))):
		return false
	var k := event as InputEventKey
	if not k.pressed:
		return false
	var tecla := ""
	if k.keycode >= KEY_0 and k.keycode <= KEY_9:
		tecla = str(k.keycode - KEY_0)
	elif k.keycode >= KEY_KP_0 and k.keycode <= KEY_KP_9:
		tecla = str(k.keycode - KEY_KP_0)
	elif k.keycode == KEY_BACKSPACE:
		tecla = "apagar"
	elif k.keycode == KEY_DELETE:
		tecla = "limpar"
	elif k.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		tecla = "confirmar"
	if tecla == "":
		return false
	if not k.echo or tecla == "apagar":
		pressionar(e, id, tecla)
	return true
