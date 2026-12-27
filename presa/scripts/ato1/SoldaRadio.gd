extends Control
## Reparo do rádio: selecione um fio e solde-o no terminal indicado pelo esquema.

const FIOS := [
	{"nome": "Alimentação", "cor": "e05245", "terminal": "B+", "simbolo": "+"},
	{"nome": "Antena", "cor": "4d9de0", "terminal": "ANT", "simbolo": "Y"},
	{"nome": "Alto-falante", "cor": "e6c04f", "terminal": "SP", "simbolo": "♪"},
	{"nome": "Terra", "cor": "65b878", "terminal": "GND", "simbolo": "⏚"}
]
const TERMINAIS := ["ANT", "GND", "AUX", "B+", "SP"]

var e: CanvasLayer
var selecionado := -1
var soldando := -1
var tempo_solda := 0.0
var tempo := 0.0
var erro_terminal := -1
var tempo_erro := 0.0
var ferro := Vector2(700, 500)
var origem_ferro := Vector2(700, 500)
var _particulas: Array[Dictionary] = []
var _concluindo := false

const DURACAO := 1.15
const ESCALA := 1.23


func _ready() -> void:
	custom_minimum_size = Vector2(780, 570) * ESCALA
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _estado() -> Dictionary:
	var s: Dictionary = e.estado("estrada")
	if not s.has("soldas"):
		s["soldas"] = [false, false, false, false]
	return s


static func pronto(en: CanvasLayer) -> bool:
	return bool(en.estado("estrada").get("radio_soldado", false))


func inicio(i: int) -> Vector2:
	return Vector2(125, 150 + i * 100)


func ponta(i: int) -> Vector2:
	return Vector2(300, 150 + i * 100)


func terminal(j: int) -> Vector2:
	return Vector2(555, 110 + j * 85)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = event.position / ESCALA
		if soldando >= 0 or _concluindo:
			accept_event()
			return
		for i in FIOS.size():
			if p.distance_to(ponta(i)) < 43.0 or p.distance_to(inicio(i)) < 43.0:
				selecionar(i)
				accept_event()
				return
		for j in TERMINAIS.size():
			if p.distance_to(terminal(j)) < 40.0:
				soldar(j)
				accept_event()
				return
		accept_event()
	elif event is InputEventMouseMotion:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func selecionar(i: int) -> void:
	if bool(_estado()["soldas"][i]) or soldando >= 0:
		return
	selecionado = i
	e.z.audio.tocar("ui-clique", -12)
	queue_redraw()


func soldar(j: int) -> void:
	if selecionado < 0:
		e.z.avisar("Selecione primeiro um dos fios.")
		_mensagem("Selecione um fio à esquerda e depois o terminal.")
		return
	if soldando >= 0 or _concluindo:
		return
	if str(FIOS[selecionado]["terminal"]) != str(TERMINAIS[j]):
		erro_terminal = j
		tempo_erro = 0.8
		_faiscas(terminal(j), Color("ff6a4d"), 14)
		e.z.audio.tocar("curto-circuito", -9)
		_mensagem("Faísca! Esse terminal não corresponde ao fio. Confira o esquema.")
		return
	soldando = selecionado
	tempo_solda = 0.0
	origem_ferro = ferro
	e.z.audio.tocar("solda", -7)
	_mensagem("Soldando: %s → %s" % [FIOS[selecionado]["nome"], TERMINAIS[j]])


var aviso: Label

func _mensagem(t: String) -> void:
	if aviso:
		aviso.text = t


func _faiscas(p: Vector2, cor: Color, n: int) -> void:
	for i in n:
		var a := randf() * TAU
		_particulas.append({"p": p, "v": Vector2(cos(a), sin(a)) * randf_range(60, 190), "vida": randf_range(0.2, 0.55), "max": 0.55, "cor": cor, "fumaca": false})


func _process(dt: float) -> void:
	tempo += dt
	tempo_erro = maxf(0.0, tempo_erro - dt)
	if soldando >= 0:
		tempo_solda += dt
		var j := TERMINAIS.find(str(FIOS[soldando]["terminal"]))
		var alvo := terminal(j)
		ferro = origem_ferro.lerp(alvo, smoothstep(0.0, 0.3, tempo_solda))
		if tempo_solda > 0.3:
			if randf() < dt * 22.0:
				_faiscas(alvo, Color("ffd27a"), 1)
			if randf() < dt * 12.0:
				_particulas.append({"p": alvo + Vector2(randf_range(-5, 5), -4), "v": Vector2(randf_range(-12, 18), randf_range(-65, -35)), "vida": 1.1, "max": 1.1, "cor": Color(0.8, 0.8, 0.78, 0.4), "fumaca": true})
		if tempo_solda >= DURACAO:
			var s := _estado()
			s["soldas"][soldando] = true
			soldando = -1
			selecionado = -1
			e.z.audio.tocar("ui-confirmar", -13)
			e.z._salvar()
			var todos := true
			for b in s["soldas"]:
				if not bool(b):
					todos = false
			if todos:
				s["radio_soldado"] = true
				_concluindo = true
				_mensagem("Rádio reparado! O visor acende e começa a captar um sinal.")
				e.z._salvar()
				_finalizar()
			else:
				_mensagem("Solda firme. Selecione o próximo fio.")
	else:
		ferro = ferro.lerp(Vector2(710, 525), 1.0 - exp(-dt * 5.0))
	for i in range(_particulas.size() - 1, -1, -1):
		var p: Dictionary = _particulas[i]
		p["vida"] = float(p["vida"]) - dt
		p["p"] = Vector2(p["p"]) + Vector2(p["v"]) * dt
		if not bool(p["fumaca"]):
			p["v"] = Vector2(p["v"]) + Vector2(0, 300) * dt
		if float(p["vida"]) <= 0:
			_particulas.remove_at(i)
	queue_redraw()


func _finalizar() -> void:
	await get_tree().create_timer(1.0).timeout
	if is_inside_tree() and e.aberto and e.tela == "enigma:estrada":
		e.mensagem = ""
		e._render()


func _caixa(r: Rect2, cor: Color, borda: Color = Color(0, 0, 0, 0), raio: int = 8, largura: int = 2) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(raio)
	if borda.a > 0:
		s.border_color = borda
		s.set_border_width_all(largura)
	draw_style_box(s, r)


func _texto(p: Vector2, t: String, tam: int, cor: Color, centro: bool = false) -> void:
	var fonte: Font = load("res://assets/fonts/DMSans-Regular.ttf")
	if centro:
		p.x -= fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x * 0.5
	draw_string(fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _curva(a: Vector2, b: Vector2, cor: Color, largura: float) -> void:
	var pontos := PackedVector2Array()
	var c1 := a + Vector2(100, 35)
	var c2 := b + Vector2(-100, 35)
	for k in 25:
		var t := float(k) / 24.0
		pontos.append(a.bezier_interpolate(c1, c2, b, t))
	draw_polyline(pontos, Color("10120f"), largura + 5.0, true)
	draw_polyline(pontos, cor, largura, true)
	var brilho := PackedVector2Array()
	for p in pontos:
		brilho.append(p + Vector2(0, -2))
	draw_polyline(brilho, cor.lightened(0.4), 2.0, true)


func _draw() -> void:
	if e == null:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(ESCALA, ESCALA))
	var s := _estado()
	var soldas: Array = s["soldas"]
	# Carcaça do rádio.
	_caixa(Rect2(8, 12, 764, 548), Color("3b3026"), Color("8b7250"), 22, 4)
	_caixa(Rect2(25, 29, 730, 514), Color("1d3d32"), Color("10251e"), 12, 3)
	draw_line(Vector2(650, 30), Vector2(710, 0), Color("aaa99d"), 6, true)

	# Trilhas da placa.
	var trilhas := [
		[Vector2(70, 80), Vector2(200, 80), Vector2(240, 110), Vector2(450, 110)],
		[Vector2(60, 510), Vector2(250, 510), Vector2(300, 470), Vector2(480, 470), Vector2(480, 530)],
		[Vector2(650, 90), Vector2(700, 90), Vector2(700, 300), Vector2(660, 340)],
		[Vector2(360, 60), Vector2(360, 100), Vector2(420, 160)],
		[Vector2(80, 480), Vector2(80, 440)],
		[Vector2(620, 500), Vector2(720, 500), Vector2(720, 380)]
	]
	for t in trilhas:
		draw_polyline(PackedVector2Array(t), Color("3d6850"), 5.0, true)
		for p in [t[0], t[-1]]:
			draw_circle(p, 6, Color("b49b62"))
	for p in [Vector2(43, 47), Vector2(737, 47), Vector2(43, 525), Vector2(737, 525)]:
		draw_circle(p, 9, Color("aaa69a"))
		draw_line(p - Vector2(5, 0), p + Vector2(5, 0), Color("44443d"), 2)

	# Componentes eletrônicos.
	_caixa(Rect2(365, 245, 105, 80), Color("202321"), Color("555850"), 4)
	for k in 5:
		var x := 375.0 + k * 21.0
		draw_rect(Rect2(x, 233, 9, 12), Color("b8b5a5"))
		draw_rect(Rect2(x, 325, 9, 12), Color("b8b5a5"))
	_texto(Vector2(417, 292), "FM-82", 18, Color("a6a69a"), true)
	for p in [Vector2(390, 405), Vector2(445, 405)]:
		draw_circle(p, 22, Color("304c68"))
		draw_arc(p, 22, 0, TAU, 32, Color("9aa6aa"), 3, true)
		draw_line(p + Vector2(-10, 0), p + Vector2(10, 0), Color("aab4b5"), 3)
	for k in 3:
		var y := 175.0 + k * 0
		var x := 350.0 + k * 48
		draw_line(Vector2(x - 12, y), Vector2(x + 34, y), Color("aaa99b"), 3)
		_caixa(Rect2(x, y - 8, 23, 16), Color("c7ad7d"), Color(0, 0, 0, 0), 4)
		draw_rect(Rect2(x + 5, y - 8, 3, 16), Color("8b3d2b"))
		draw_rect(Rect2(x + 13, y - 8, 3, 16), Color("3d5e8b"))

	var reparado := bool(s.get("radio_soldado", false))
	_caixa(Rect2(625, 105, 112, 190), Color("17201c"), Color("6e6b58"), 6)
	var led := Color("8be28f") if reparado else Color("d6a24b")
	for k in 4:
		var aceso := bool(soldas[k])
		draw_circle(Vector2(681, 135 + k * 42), 11, led if aceso else Color("3b4038"))
	_texto(Vector2(681, 325), "SINAL", 16, Color("d8d0b5"), true)

	for i in FIOS.size():
		var cor := Color(str(FIOS[i]["cor"]))
		var a := inicio(i)
		var b := ponta(i)
		var conectado := bool(soldas[i])
		if conectado or (soldando == i and tempo_solda >= 0.3):
			b = terminal(TERMINAIS.find(str(FIOS[i]["terminal"])))
		elif selecionado == i:
			b = b + Vector2(15 + sin(tempo * 5.0) * 4.0, 0)
		draw_circle(a, 19, Color("151713"))
		draw_circle(a, 13, cor.darkened(0.25))
		_curva(a, b, cor, 10.0)
		if not conectado:
			draw_line(b - Vector2(5, 0), b + Vector2(22, 0), Color("d9a66b"), 6, true)
			for k in 3:
				draw_line(b + Vector2(18, 0), b + Vector2(29, -5 + k * 5), Color("e8bd85"), 2, true)
		if selecionado == i:
			draw_arc(b, 30 + sin(tempo * 6) * 3, 0, TAU, 40, Color("fff0bd"), 3, true)
		_texto(a + Vector2(-5, -29), str(FIOS[i]["nome"]), 17, Color("f0e6cc"), false)

	for j in TERMINAIS.size():
		var p := terminal(j)
		var nome := str(TERMINAIS[j])
		var feito := false
		for i in FIOS.size():
			if bool(soldas[i]) and str(FIOS[i]["terminal"]) == nome:
				feito = true
		draw_circle(p, 27, Color("c7aa70"))
		draw_circle(p, 20, Color("8d7448"))
		draw_circle(p, 10, Color("17251e"))
		if feito:
			draw_circle(p, 17, Color("c9ccca"))
			draw_circle(p + Vector2(-5, -5), 6, Color("f5f5ed"))
		if selecionado >= 0 and not feito:
			draw_arc(p, 32, 0, TAU, 40, Color(1, 1, 1, 0.25 + 0.15 * sin(tempo * 4)), 2, true)
		if erro_terminal == j and tempo_erro > 0:
			draw_arc(p, 35, 0, TAU, 40, Color("ff6a4d"), 4, true)
		_texto(p + Vector2(39, 7), nome, 21, Color("f0e6cc"))

	# Ferro de solda.
	var aquecido := soldando >= 0 and tempo_solda > 0.3
	if aquecido:
		draw_circle(ferro, 25 + sin(tempo * 30) * 4, Color(1.0, 0.65, 0.2, 0.28))
		draw_circle(ferro, 11, Color(1.0, 0.9, 0.55, 0.85))
	var dir := Vector2(0.85, 0.53).normalized() if ferro.y < 500.0 and soldando >= 0 else Vector2(0.72, -0.69).normalized()
	var normal := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([ferro, ferro + dir * 28 + normal * 6, ferro + dir * 28 - normal * 6]), Color("d0cfc4"))
	draw_line(ferro + dir * 26, ferro + dir * 65, Color("8f918b"), 12, true)
	draw_line(ferro + dir * 62, ferro + dir * 135, Color("a84535"), 25, true)
	draw_line(ferro + dir * 70, ferro + dir * 82, Color("e0c08a"), 27, true)
	for k in 3:
		var p := ferro + dir * (94 + k * 12)
		draw_line(p - normal * 11, p + normal * 11, Color("6e2d25"), 3, true)
	var cabo := ferro + dir * 135
	draw_polyline(PackedVector2Array([cabo, cabo + Vector2(25, -10), Vector2(minf(cabo.x + 45, 770), cabo.y + 20)]), Color("171714"), 6, true)

	for p in _particulas:
		var vida := clampf(float(p["vida"]) / float(p["max"]), 0, 1)
		var cor: Color = p["cor"]
		if bool(p["fumaca"]):
			cor.a *= vida
			draw_circle(p["p"], 5 + (1.0 - vida) * 18, cor)
		else:
			cor.a = vida
			draw_circle(p["p"], 3, cor)
