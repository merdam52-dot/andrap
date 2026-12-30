extends CanvasLayer
## Reparo do rádio: solde cada fio solto no terminal certo e troque o capacitor estufado.

signal terminou

const FIOS := [
	{"nome": "Vermelho", "cor": Color("d8483a"), "terminal": 0},
	{"nome": "Preto", "cor": Color("30302c"), "terminal": 1},
	{"nome": "Amarelo", "cor": Color("e0b840"), "terminal": 2},
]
const TERMINAIS := ["B+", "GND", "SPK", "ANT"]
const CAPACITORES := [
	{"rotulo": "C1  100µF", "bom": true},
	{"rotulo": "C2  47µF", "bom": false},
	{"rotulo": "C3  10µF", "bom": true},
]

var z: Node3D
var raiz: Control
var _soldados := [false, false, false]
var _escolhido := -1
var _fase_capacitor := false
var _aviso: Label
var _botoes: Array[Button] = []
var _area: Control


func _ready() -> void:
	layer = 12
	raiz = Estilo.raiz(self)
	raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.025, 0.02, 0.82)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	var painel := PanelContainer.new()
	painel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	painel.offset_left = -520
	painel.offset_right = 520
	painel.offset_top = -330
	painel.offset_bottom = 330
	painel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	painel.grow_vertical = Control.GROW_DIRECTION_BOTH
	painel.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.05, 0.055, 0.045, 0.97), Color("b89c70"), 26))
	raiz.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	painel.add_child(coluna)
	var titulo := Estilo.texto(coluna, "O RÁDIO DE HELENA", 34, Color("e8c997"), true)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso = Estilo.paragrafo(coluna, "", 22, Color("f2ebdc"))
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_area = Control.new()
	_area.custom_minimum_size = Vector2(980, 440)
	_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.draw.connect(_desenhar)
	coluna.add_child(_area)
	Estilo.botao(coluna, "Deixar o rádio para depois  [Esc]", fechar)
	visible = false


func abrir() -> void:
	visible = true
	_escolhido = -1
	_fase_capacitor = _soldados.all(func(s): return s)
	_montar_botoes()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func fechar() -> void:
	visible = false
	z.historia.reparo_fechado()


func _montar_botoes() -> void:
	for b in _botoes:
		b.queue_free()
	_botoes.clear()
	if not _fase_capacitor:
		_aviso.text = "Clique num fio solto e depois no terminal certo. O esquema na tampa diz: vermelho em B+, preto em GND, amarelo em SPK."
		for i in FIOS.size():
			if _soldados[i]:
				continue
			var b := Estilo.botao(raiz, "Fio " + FIOS[i]["nome"], _escolher.bind(i))
			b.position = Vector2(500, 330 + i * 70)
			b.size = Vector2(190, 52)
			_botoes.append(b)
		for j in TERMINAIS.size():
			var t := Estilo.botao(raiz, TERMINAIS[j], _soldar.bind(j))
			t.position = Vector2(1230, 300 + j * 70)
			t.size = Vector2(150, 52)
			_botoes.append(t)
	else:
		_aviso.text = "Os fios estão firmes. Um dos capacitores está estufado em cima: escolha o estragado para trocar."
		for k in CAPACITORES.size():
			var c := Estilo.botao(raiz, "Trocar " + CAPACITORES[k]["rotulo"], _trocar.bind(k))
			c.position = Vector2(560 + k * 280, 640)
			c.size = Vector2(240, 56)
			_botoes.append(c)
	_area.queue_redraw()


func _escolher(i: int) -> void:
	_escolhido = i
	z.audio.tocar("ui-clique", -12.0)
	_area.queue_redraw()


func _soldar(j: int) -> void:
	if _escolhido < 0:
		_aviso.text = "Escolha primeiro um fio solto."
		return
	if FIOS[_escolhido]["terminal"] == j:
		_soldados[_escolhido] = true
		z.audio.tocar("solda", -6.0)
		_escolhido = -1
		if _soldados.all(func(s): return s):
			_fase_capacitor = true
		_montar_botoes()
	else:
		z.audio.tocar("curto-circuito", -6.0)
		_aviso.text = "Faísca! Esse fio não vai nesse terminal. Confira o esquema."
		_escolhido = -1


func _trocar(k: int) -> void:
	if CAPACITORES[k]["bom"]:
		z.audio.tocar("ui-erro", -8.0)
		_aviso.text = "Esse está bom: topo reto e sem vazamento. O estragado está estufado."
		return
	z.audio.tocar("solda", -6.0)
	visible = false
	terminou.emit()


func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
		fechar()
		get_viewport().set_input_as_handled()


func _desenhar() -> void:
	var placa := Rect2(250, 20, 480, 400)
	_area.draw_rect(placa, Color(0.08, 0.22, 0.12))
	_area.draw_rect(placa, Color("b89c70"), false, 2.0)
	for j in TERMINAIS.size():
		var p := Vector2(690, 40 + j * 70)
		_area.draw_circle(p, 12, Color("d8c27a"))
	for i in FIOS.size():
		var inicio := Vector2(290, 70 + i * 70)
		var cor: Color = FIOS[i]["cor"]
		if _soldados[i]:
			var fim := Vector2(690, 40 + int(FIOS[i]["terminal"]) * 70)
			_area.draw_line(inicio, fim, cor, 6.0)
			_area.draw_circle(fim, 9, Color("cfd3c8"))
		else:
			var meio := inicio + Vector2(120, 30 if i != _escolhido else -10)
			_area.draw_line(inicio, meio, Color.WHITE if i == _escolhido else cor, 6.0)
	if _fase_capacitor:
		for k in CAPACITORES.size():
			var base := Vector2(110 + k * 280 - 250 + 250, 250)
			base = Vector2(placa.position.x + 70 + k * 150, 300)
			var alto := 70.0
			_area.draw_rect(Rect2(base.x, base.y - alto, 60, alto), Color("2c4a7a"))
			if CAPACITORES[k]["bom"]:
				_area.draw_rect(Rect2(base.x, base.y - alto - 4, 60, 6), Color("c9ccd0"))
			else:
				_area.draw_circle(Vector2(base.x + 30, base.y - alto), 30, Color("c9ccd0"))
				_area.draw_line(Vector2(base.x + 30, base.y - alto - 26), Vector2(base.x + 30, base.y - alto + 4), Color("555a60"), 2.0)
