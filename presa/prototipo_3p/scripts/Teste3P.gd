extends Node3D
## Protótipo isolado de câmera em terceira pessoa no posto de gasolina.
## Expõe a mesma interface mínima de Ato1.gd para reaproveitar Faca, Combate e Audio.

enum Fase { EXPLORAR, DIALOGO, PAUSA, FIM }

const S := "res://prototipo_3p/scripts/"
const INICIO := Vector3(-1.0, 0, 9.0)
const PENTE := 6

var fase := Fase.EXPLORAR
var etapa := "teste3p"
var marcas := {"faca": true}
var pendente = null
var mapa: Node3D
var jogador
var infectados: Node3D
var faca
var combate
var agachar
var audio
var hud
var camera: Camera3D

var vida := 100.0
var folego := 100.0
var dano := 0.0
var sangrando := false
var bandagens := 2
var arma := "faca"
var pente := 4
var reserva := 3
var recarga := 0.0
var recuo := 0.0
var peso_mira := 0.0
var isometrico := false
var primeira_pessoa := true
var _cabeca := -1
var ponto_mira := Vector3.ZERO
var mira_no_alvo := false
var mirando := false

var guinada := 0.0
var arfagem := -0.12
var _ombro := 1.0
var _ombro_atual := 1.0
var _dist_cam := 2.7
var _foco := Vector3.ZERO
var _vel := Vector3.ZERO
var _tremor := 0.0
var _intervalo := 0.0
var _erguida := 0.0
var _exausto := false
var _lanterna: SpotLight3D
var _preenchimento: OmniLight3D
var _clarao: OmniLight3D
var _itens: Array[Node3D] = []
var _grade := AStarGrid2D.new()
var _fim_anunciado := false
var _balanco := 0.0
var entrada_teste := Vector2.ZERO

# Diálogos do posto com Helena (roteiro revisado, gibi de um quadro por tela).
const CENAS_POSTO := ["04", "05", "06", "07", "08", "08b", "09", "09-02", "09-03", "09-04", "09-05",
	"09-06", "09-07", "09-08", "09-09", "09-recusa", "10", "11", "12", "13a", "13b"]
var helena: Node3D
var dialogo
var conforto := 2
var conforto_escolhas := 0
var relacionamento := ""
var comida := 1
var municao := 7
var _roteiro := {}
var _cena_atual := ""
var _proxima_cena := "04"
var historia
var _romance: Node3D


func _ready() -> void:
	# A câmera em primeira pessoa lê o osso da cabeça depois da pose agachada.
	process_priority = 50
	mapa = load(S + "Posto3D.gd").new()
	mapa.name = "Mapa"
	add_child(mapa)
	mapa.construir()
	_criar_grade()

	jogador = Node3D.new()
	jogador.set_script(load("res://scripts/Jogador.gd"))
	jogador.name = "Jogador"
	jogador.position = INICIO
	add_child(jogador)
	jogador.zona = self
	jogador.modelo.rotation.y = PI
	load(S + "Visual3P.gd").aplicar(jogador, 0.09)
	_cabeca = jogador.find_children("*", "Skeleton3D", true, false)[0].find_bone("head")
	jogador.find_children("*", "Skeleton3D", true, false)[0].set_bone_pose_scale(_cabeca, Vector3.ONE * 0.01)

	infectados = Node3D.new()
	infectados.name = "Infectados"
	add_child(infectados)
	_criar_helena()
	var lido = JSON.parse_string(FileAccess.get_file_as_string("res://prototipo_3p/historia/Nova.json"))
	_roteiro = lido if lido is Dictionary else {}

	audio = load(S + "Audio3P.gd").new()
	add_child(audio)
	audio.iniciar_ambiente()
	faca = load(S + "Faca3P.gd").new()
	faca.z = self
	add_child(faca)
	combate = load(S + "Pistola3P.gd").new()
	combate.z = self
	add_child(combate)
	agachar = load(S + "Agachar3P.gd").new()
	agachar.z = self
	add_child(agachar)

	camera = Camera3D.new()
	camera.near = 0.08
	camera.far = 140.0
	camera.fov = 62.0
	add_child(camera)
	camera.current = true
	mapa.modo_isometrico(false)
	_foco = jogador.position

	_lanterna = SpotLight3D.new()
	_lanterna.light_color = Color(1.0, 0.93, 0.8)
	_lanterna.light_energy = 7.0
	_lanterna.spot_range = 28.0
	_lanterna.spot_angle = 26.0
	_lanterna.spot_attenuation = 0.6
	_lanterna.shadow_enabled = true
	_lanterna.visible = false
	add_child(_lanterna)
	_preenchimento = OmniLight3D.new()
	_preenchimento.light_color = Color(0.7, 0.78, 0.95)
	_preenchimento.light_energy = 0.5
	_preenchimento.omni_range = 4.0
	add_child(_preenchimento)
	_clarao = OmniLight3D.new()
	_clarao.light_color = Color(1.0, 0.7, 0.35)
	_clarao.omni_range = 9.0
	_clarao.light_energy = 0.0
	add_child(_clarao)

	hud = load(S + "Hud3P.gd").new()
	hud.z = self
	add_child(hud)
	dialogo = load(S + "Dialogo3P.gd").new()
	dialogo.zona = self
	add_child(dialogo)
	dialogo.terminou.connect(_fim_dialogo)
	historia = load(S + "Historia3P.gd").new()
	historia.z = self
	add_child(historia)
	historia.iniciar()
	_capturar_mouse()
	_atualizar_camera(1.0)
	_olhos(1.0)
	hud.avisar("O vento corta o posto. Algo geme perto das bombas.")
	_som_narracao("vento")
	get_tree().create_timer(6.5).timeout.connect(func():
		if hud._tempo_aviso <= 0.5:
			hud.avisar("Agache com C para andar sem fazer barulho."))


func _som_narracao(nome: String) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load("res://assets/audio/presa/narracao/%s.ogg" % nome)
	p.volume_db = -10.0
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _criar_infectado(pos: Vector3, olhar: Vector3, rota: Array) -> void:
	var inf = Node3D.new()
	inf.set_script(load(S + "Infectado3P.gd"))
	inf.position = pos
	inf.olhar = olhar.normalized()
	inf.rota.assign(rota)
	inf.zona = self
	infectados.add_child(inf)


func _criar_helena() -> void:
	helena = Node3D.new()
	helena.set_script(load("res://scripts/Personagem.gd"))
	helena.name = "Helena"
	helena.aparencia = "helena"
	helena.nome = "Helena"
	helena.position = Vector3(3.4, 0, -13.6)
	add_child(helena)
	helena.modelo.rotation.y = 0.4
	load(S + "Visual3P.gd").aplicar(helena, 0.12)
	if helena.rotulo:
		helena.rotulo.visible = false


## Interface que DialogoAto1 espera da zona.
func condicao(c: String) -> bool:
	match c:
		"":
			return true
		"tem_pistola":
			return historia != null and historia.tem("pistola")
		"sem_pistola":
			return historia == null or not historia.tem("pistola")
		"tem_municao":
			return pente + reserva >= 3
		"conforto_alto":
			return conforto >= 9
		"conforto_baixo":
			return conforto < 9
		"namoro", "calma", "amizade":
			return relacionamento == c
		"separados":
			return not marcas.has("juntos")
		"noite_continua":
			return marcas.has("noite_beijou") and relacionamento in ["namoro", "calma"]
		"sem_caderno":
			return not marcas.has("caderno")
		"levou_familia", "deixou_familia", "dividiu_familia":
			return false
	return bool(marcas.get(c, false))


func aplicar_escolha(op: Dictionary) -> void:
	var ganho := int(op.get("conforto", 0))
	ganho = mini(ganho, 2 - conforto_escolhas)
	conforto_escolhas += maxi(ganho, 0)
	conforto = clampi(conforto + ganho, 0, 10)
	match str(op.get("acao", "")):
		"brusco":
			marcas["brusco"] = true
		"disparo":
			marcas["fez_disparo"] = true
			pente = maxi(0, pente - 3)
			audio.tocar("tiro", -3)
		"garrafa":
			marcas["desvio"] = true
			audio.tocar("coleta-geral", -4.0)
		"juntos":
			marcas["juntos"] = true
		"noite_aproximar":
			marcas["noite_aproximou"] = true
		"noite_beijo":
			marcas["noite_beijou"] = true
		"noite_recusar":
			marcas["noite_recusou"] = true
		"beijo":
			relacionamento = "namoro"
		"calma":
			relacionamento = "calma"
		"amizade":
			relacionamento = "amizade"


func resumo() -> String:
	return "Posto 24H   •   " + str(historia.etapa).capitalize() if historia else ""


func _helena_perto() -> bool:
	return helena != null and _proxima_cena != "" and helena.position.distance_to(jogador.position) < 2.4


func mostrar(id: String) -> void:
	if not _roteiro.has(id):
		return
	if id == "08b":
		for marca in ["juntos", "noite_aproximou", "noite_beijou", "noite_recusou"]:
			marcas.erase(marca)
	_cena_atual = id
	fase = Fase.DIALOGO
	jogador.parar()
	_vel = Vector3.ZERO
	mirando = false
	hud.visible = false
	dialogo.abrir(_roteiro[id], id)
	_capturar_mouse()


func _fim_dialogo(acao: String) -> void:
	var id := _cena_atual
	_cena_atual = ""
	fase = Fase.EXPLORAR
	hud.visible = true
	_capturar_mouse()
	if historia:
		historia.fim_dialogo(id, acao)


func _criar_item(pos: Vector3, qtd: int) -> void:
	var n := Node3D.new()
	n.position = pos
	n.set_meta("qtd", qtd)
	add_child(n)
	mapa._modelo(n, "ammo_box", Vector3.ZERO, 35, 1.4)
	var l := OmniLight3D.new()
	l.position.y = 0.5
	l.light_color = Color(1.0, 0.85, 0.6)
	l.light_energy = 0.8
	l.omni_range = 1.2
	n.add_child(l)
	_itens.append(n)


# ---------- Interface usada pelos scripts do jogo principal ----------

func livre(p: Vector3) -> bool:
	return mapa.livre(p, 0.25)


func _linha_livre(a: Vector3, b: Vector3) -> bool:
	return mapa.linha_livre(a, b, 1.0)


func avisar(txt: String) -> void:
	if hud:
		hud.avisar(txt)


func _salvar() -> void:
	pass


func corpo_no_chao(inf: Node3D) -> void:
	mapa.sangue(inf.position, 1.5)


func _celula(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x * 2.0), roundi(p.z * 2.0))


func _criar_grade() -> void:
	_grade.region = Rect2i(-38, -34, 77, 73)
	_grade.cell_size = Vector2(0.5, 0.5)
	_grade.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grade.update()
	for x in range(-38, 39):
		for y in range(-34, 39):
			if not mapa.livre(Vector3(x * 0.5, 0, y * 0.5), 0.35):
				_grade.set_point_solid(Vector2i(x, y))


func _celula_livre(p: Vector3) -> Vector2i:
	var c := _celula(p).clamp(_grade.region.position, _grade.region.end - Vector2i.ONE)
	for r in 6:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var q := c + Vector2i(x, y)
				if _grade.is_in_boundsv(q) and not _grade.is_point_solid(q):
					return q
	return c


func calcular_caminho(a: Vector3, b: Vector3) -> PackedVector3Array:
	var saida := PackedVector3Array()
	var d := b - a
	var passos := int(d.length() / 0.3) + 1
	var direto := true
	for i in range(1, passos + 1):
		if not mapa.livre(a + d * (float(i) / passos), 0.3):
			direto = false
			break
	if direto:
		saida.append(b)
		return saida
	var pts := _grade.get_point_path(_celula_livre(a), _celula_livre(b))
	var i := 0
	var atual := a
	while i < pts.size():
		var k := mini(i + 8, pts.size() - 1)
		while k > i and not _trecho_livre(atual, Vector3(pts[k].x, 0, pts[k].y)):
			k -= 1
		atual = Vector3(pts[k].x, 0, pts[k].y)
		saida.append(atual)
		i = k + 1
	return saida


func _trecho_livre(a: Vector3, b: Vector3) -> bool:
	var n := int(a.distance_to(b) / 0.25) + 1
	for i in range(1, n + 1):
		if not mapa.livre(a.lerp(b, float(i) / n), 0.3):
			return false
	return true


# ---------- Entrada ----------

func _capturar_mouse() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var preso := fase == Fase.EXPLORAR and not isometrico
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if preso else Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and fase == Fase.EXPLORAR and hud and not has_meta("teste"):
		pausar(true)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_F11:
			var cheia := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if cheia else DisplayServer.WINDOW_MODE_FULLSCREEN)
			return
		if e.physical_keycode == KEY_ESCAPE:
			if _romance:
				fechar_cena_romance()
			elif fase != Fase.FIM:
				pausar(fase == Fase.EXPLORAR)
			return
	if _romance:
		return
	if fase == Fase.DIALOGO:
		# Tab troca a câmera também durante a conversa, para comparar a imersão.
		if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_TAB:
			alternar_camera()
		return
	if fase != Fase.EXPLORAR:
		return
	if e is InputEventMouseMotion and not isometrico:
		var sens := lerpf(0.0025, 0.0014, peso_mira)
		guinada -= e.relative.x * sens
		arfagem = clampf(arfagem - e.relative.y * sens, -1.1, 0.75)
	elif e is InputEventMouseButton:
		if not isometrico and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and e.pressed and not has_meta("teste"):
			_capturar_mouse()
			return
		if e.button_index == MOUSE_BUTTON_RIGHT:
			mirando = e.pressed
			if mirando and arma != "pistola" and (historia == null or historia.tem("pistola")):
				equipar("pistola")
		elif e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			if arma == "pistola":
				atirar()
			elif arma == "faca":
				usar_faca()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_1: equipar("faca")
			KEY_2: equipar("pistola")
			KEY_X: equipar("pistola" if arma == "faca" else "faca")
			KEY_V, KEY_F:
				if arma == "faca":
					usar_faca()
			KEY_R: recarregar()
			KEY_E: interagir()
			KEY_G:
				if historia:
					historia.jogar_garrafa()
			KEY_B: tratar()
			KEY_C, KEY_CTRL: jogador.furtivo = not jogador.furtivo
			KEY_L:
				_lanterna.visible = not _lanterna.visible
				audio.tocar("ui-clique", -10.0)
			KEY_Q: _ombro = -_ombro
			KEY_TAB: alternar_camera()
			KEY_H: hud.alternar_ajuda()
			KEY_K: abrir_cena_romance()


func abrir_cena_romance() -> void:
	if _romance:
		return
	if fase == Fase.PAUSA:
		pausar(false)
	fase = Fase.PAUSA
	mirando = false
	hud.visible = false
	_romance = load(S + "CenaRomance3P.gd").new()
	_romance.voltar = fechar_cena_romance
	add_child(_romance)
	camera.current = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func fechar_cena_romance() -> void:
	if _romance == null:
		return
	_romance.queue_free()
	_romance = null
	camera.current = true
	fase = Fase.EXPLORAR
	hud.visible = true
	_capturar_mouse()


func pausar(sim: bool) -> void:
	fase = Fase.PAUSA if sim else Fase.EXPLORAR
	mirando = false
	for p in [jogador] + infectados.get_children():
		if not p.animacao_especial:
			p.animador.active = not sim
	hud.mostrar_menu("PAUSA" if sim else "", true)
	_capturar_mouse()


func reiniciar() -> void:
	get_tree().reload_current_scene()


func alternar_camera() -> void:
	# Ciclo: primeira pessoa, terceira pessoa, isométrica.
	if primeira_pessoa:
		primeira_pessoa = false
	elif not isometrico:
		isometrico = true
	else:
		isometrico = false
		primeira_pessoa = true
	jogador.find_children("*", "Skeleton3D", true, false)[0].set_bone_pose_scale(_cabeca, Vector3.ONE * (0.01 if primeira_pessoa else 1.0))
	mapa.modo_isometrico(isometrico)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL if isometrico else Camera3D.PROJECTION_PERSPECTIVE
	camera.size = 14.4
	camera.h_offset = 0
	camera.v_offset = 0
	mirando = false
	if fase != Fase.DIALOGO:
		_capturar_mouse()
	_atualizar_camera(1.0)


func equipar(tipo: String) -> void:
	if faca.ativo or arma == tipo:
		return
	if historia and not historia.tem(tipo):
		avisar("Você está desarmado. Procure algo para se defender.")
		return
	arma = tipo
	recarga = 0.0
	_erguida = 0.0
	if tipo == "faca":
		mirando = false
	audio.tocar("coleta-geral", -16.0)


func arma_erguida() -> bool:
	return arma == "pistola" and fase == Fase.EXPLORAR and recarga <= 0.0 and not faca.ativo and (mirando or _erguida > 0.0)


# ---------- Ações ----------

func usar_faca() -> void:
	if faca.ativo:
		return
	var alvo = faca.alvo()
	if alvo and faca.pode_atacar(alvo):
		recarga = 0.0
		mirando = false
		_vel = Vector3.ZERO
		combate.restaurar_poses()
		agachar.restaurar()
	faca.atacar()


func recarregar() -> void:
	if arma != "pistola" or recarga > 0.0 or pente >= PENTE or faca.ativo:
		return
	if reserva <= 0:
		avisar("Sem munição reserva. Procure perto da oficina.")
		return
	recarga = 1.5
	audio.tocar("arma-recarregar", -8.0)


func _raio_mira() -> Array:
	var tela := get_viewport().get_visible_rect().size * 0.5
	if isometrico:
		tela = get_viewport().get_mouse_position()
	var o := camera.project_ray_origin(tela)
	var d := camera.project_ray_normal(tela)
	if not isometrico:
		# Começa à frente do personagem para ignorar o que está atrás dele.
		o += d * maxf(0.0, (jogador.position + Vector3(0, 1.5, 0) - o).dot(d))
	return [o, d]


## Interseção do raio com cabeça e corpo. Devolve [distância, infectado, cabeça].
func _alvo_no_raio(o: Vector3, d: Vector3, limite: float) -> Array:
	var res := [limite, null, false]
	for inf in infectados.get_children():
		if not inf.vivo or inf.animacao_especial:
			continue
		var base: Vector3 = inf.position + inf.frente() * 0.08
		for parte in [[1.62, 0.17, true], [1.3, 0.26, false], [1.0, 0.25, false], [0.65, 0.2, false], [0.3, 0.18, false]]:
			var c: Vector3 = base + Vector3(0, parte[0], 0)
			var t := (c - o).dot(d)
			if t < 0.0 or t > res[0]:
				continue
			if (o + d * t).distance_to(c) < parte[1] * (1.5 if isometrico else 1.0):
				res = [t, inf, parte[2]]
				break
	return res


func _atualizar_mira() -> void:
	var r := _raio_mira()
	var o: Vector3 = r[0]
	var d: Vector3 = r[1]
	var t: float = minf(mapa.raio(o, d, 80.0), 80.0)
	var alvo := _alvo_no_raio(o, d, t)
	mira_no_alvo = alvo[1] != null and arma == "pistola"
	ponto_mira = o + d * float(alvo[0])
	if isometrico and alvo[1] == null:
		var p = Plane(Vector3.UP, 1.2).intersects_ray(o, d)
		if p != null:
			ponto_mira = p


func atirar() -> void:
	if arma != "pistola" or _intervalo > 0.0 or recarga > 0.0 or faca.ativo:
		return
	if pente <= 0:
		audio.tocar("arma-sem-municao", -6.0)
		_intervalo = 0.3
		if reserva > 0:
			recarregar()
		else:
			avisar("Sem munição.")
		return
	pente -= 1
	_intervalo = 0.4
	_erguida = 1.2
	_atualizar_mira()
	var dir_corpo: Vector3 = ponto_mira - jogador.position
	jogador.modelo.rotation.y = atan2(dir_corpo.x, dir_corpo.z)

	var o: Vector3 = jogador.position + Vector3(0, 1.45, 0)
	var d := (ponto_mira - o).normalized()
	var espalhar := 0.004 if peso_mira > 0.7 else 0.035
	d = (d + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * espalhar).normalized()
	var t: float = minf(mapa.raio(o, d, 60.0), 60.0)
	var alvo := _alvo_no_raio(o, d, t + 0.3)
	var fim: Vector3 = o + d * float(alvo[0])
	if alvo[1]:
		hud.acerto = 1.0
		_faisca(fim, Color(0.35, 0.02, 0.02))
		alvo[1].ferir(100.0 if alvo[2] else 50.0, d)
	elif t < 60.0:
		_faisca(fim - d * 0.05, Color(0.6, 0.55, 0.45))

	combate.disparar()
	_clarao.position = combate.cano() + d * 0.2
	_clarao.light_energy = 5.0
	recuo = 1.0
	_tremor = 0.25
	if not isometrico:
		arfagem = minf(0.75, arfagem + 0.025)
	audio.tocar("tiro", -4.0)
	for inf in infectados.get_children():
		inf.ouvir(jogador.position)
	if pente == 0 and reserva > 0:
		avisar("Pente vazio. Pressione R para recarregar.")
	else:
		avisar("O tiro ecoou pelo posto.")


func _faisca(pos: Vector3, cor: Color) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 10
	p.lifetime = 0.45
	p.spread = 180
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0, -6, 0)
	var m := BoxMesh.new()
	m.size = Vector3.ONE * 0.035
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.emission_enabled = true
	mat.emission = cor
	mat.emission_energy_multiplier = 0.6
	m.material = mat
	p.mesh = m
	p.position = pos
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


func _item_perto() -> Node3D:
	for i in _itens:
		if i.position.distance_to(jogador.position) < 1.8:
			return i
	return null


func interagir() -> void:
	if historia and historia.interagir():
		return
	var i := _item_perto()
	if i == null:
		return
	var q: int = i.get_meta("qtd")
	reserva += q
	_itens.erase(i)
	i.queue_free()
	audio.tocar("coleta-municao", -6.0)
	avisar("+%d munições de pistola." % q)


func tratar() -> void:
	if not sangrando:
		return
	if bandagens <= 0:
		avisar("Você não tem mais bandagens.")
		return
	bandagens -= 1
	sangrando = false
	vida = minf(100.0, vida + 10.0)
	audio.tocar("coleta-tecido", -8.0)
	avisar("Sangramento estancado.")


func receber_ataque() -> void:
	if fase != Fase.EXPLORAR:
		return
	vida = maxf(0.0, vida - 20.0)
	dano = 1.0
	_tremor = 0.7
	sangrando = true
	audio.tocar("dano", -4.0)
	if vida <= 0.0:
		_morrer()


func _morrer() -> void:
	faca.cancelar()
	fase = Fase.FIM
	jogador.parar()
	mirando = false
	hud.mostrar_menu("VOCÊ NÃO SOBREVIVEU", false)
	_capturar_mouse()


func raio_ruido() -> float:
	if not jogador.movendo:
		return 0.0
	if jogador.furtivo:
		return 0.0
	return 9.0 if _vel.length() > 2.6 else 2.6


func estado_texto() -> String:
	if jogador.furtivo:
		return "Furtivo"
	if _vel.length() > 2.6:
		return "Correndo (barulho)"
	return "Em pé"


func acao_texto() -> String:
	if fase != Fase.EXPLORAR or faca.ativo:
		return ""
	var alvo = faca.alvo()
	if alvo and faca.pode_atacar(alvo):
		return "[V]  Ataque furtivo"
	if _item_perto():
		return "[E]  Pegar"
	if historia:
		return historia.acao_texto()
	return ""


# ---------- Quadro a quadro ----------

func _tecla(a: Key, b: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if fase == Fase.PAUSA or _romance:
		return
	dano = maxf(0.0, dano - dt * 1.5)
	recuo = maxf(0.0, recuo - dt * 5.0)
	_tremor = maxf(0.0, _tremor - dt * 2.0)
	_clarao.light_energy = maxf(0.0, _clarao.light_energy - dt * 60.0)
	_intervalo -= dt
	_erguida -= dt
	if historia and fase != Fase.DIALOGO:
		historia.atualizar(dt)
	if fase == Fase.EXPLORAR:
		if sangrando:
			vida = maxf(0.0, vida - dt * 1.5)
			if vida <= 0.0:
				_morrer()
		if recarga > 0.0:
			recarga -= dt
			if recarga <= 0.0:
				var n := mini(PENTE - pente, reserva)
				pente += n
				reserva -= n
		_atualizar_mira()
		if not faca.ativo:
			_mover(dt)
		var vivos := 0
		for inf in infectados.get_children():
			inf.atualizar(dt)
			if inf.vivo:
				vivos += 1
		if vivos == 0 and not _fim_anunciado and not faca.ativo:
			_fim_anunciado = true
			hud.avisar("O posto ficou em silêncio. Esc para reiniciar o teste.")
	peso_mira = move_toward(peso_mira, 1.0 if mirando and arma_erguida() else 0.0, dt * 6.0)
	_atualizar_camera(dt)


func _mover(dt: float) -> void:
	var e := Vector2(_tecla(KEY_D, KEY_RIGHT) - _tecla(KEY_A, KEY_LEFT), _tecla(KEY_W, KEY_UP) - _tecla(KEY_S, KEY_DOWN)) + entrada_teste
	e = e.limit_length(1.0)
	var ang := PI * 0.25 if isometrico else guinada
	var frente := Vector3(-sin(ang), 0, -cos(ang))
	var direita := Vector3(cos(ang), 0, -sin(ang))
	var dir := frente * e.y + direita * e.x

	var erguida := arma_erguida()
	var correr := Input.is_physical_key_pressed(KEY_SHIFT) and e.length() > 0.1 and not erguida and not _exausto
	if correr:
		jogador.furtivo = false
		folego = maxf(0.0, folego - dt * 16.0)
		if folego <= 0.0:
			_exausto = true
			_som_narracao("respiracao")
	else:
		folego = minf(100.0, folego + dt * 12.0)
		if folego > 30.0:
			_exausto = false
	var v := 1.55
	if correr:
		v = 3.9
	elif jogador.furtivo or erguida:
		v = 0.95
	# Acelera e freia com limite, para a troca entre parado, andar e correr não ser seca.
	var alvo_vel := dir * v
	var taxa := 9.0
	if e.length() <= 0.1:
		taxa = 11.0
	elif correr:
		taxa = 6.2
	elif jogador.furtivo:
		taxa = 7.0
	_vel = _vel.move_toward(alvo_vel, taxa * dt)

	var antes: Vector3 = jogador.position
	var novo: Vector3 = mapa.resolver(antes + _vel * dt, 0.32)
	for inf in infectados.get_children():
		if inf.vivo:
			var sep: Vector3 = novo - inf.position
			if sep.length() < 0.6 and sep.length() > 0.001:
				novo = mapa.resolver(inf.position + sep.normalized() * 0.6, 0.32)
	jogador.position = novo
	var real := antes.distance_to(novo) / maxf(dt, 0.0001)
	jogador.movendo = real > 0.12
	jogador.velocidade_real = real
	jogador.ruido = 0.0 if jogador.furtivo else (0.8 if correr else 0.3)

	if erguida:
		var alvo: Vector3 = ponto_mira - novo
		jogador.modelo.rotation.y = lerp_angle(jogador.modelo.rotation.y, atan2(alvo.x, alvo.z), 1.0 - exp(-20.0 * dt))
	elif dir.length() > 0.1:
		var giro := 8.0 if correr else 10.0
		jogador.modelo.rotation.y = lerp_angle(jogador.modelo.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-giro * dt))


func _atualizar_camera(dt: float) -> void:
	var k := 1.0 - exp(-14.0 * dt) if dt < 1.0 else 1.0
	_foco = _foco.lerp(jogador.position, k)
	var frente_j: Vector3 = jogador.modelo.global_transform.basis.z
	if isometrico:
		camera.global_position = _foco + Vector3(14, 17, 14) * 1.5
		camera.look_at(_foco + Vector3(0, 0.5, 0))
		camera.h_offset = randf_range(-1, 1) * _tremor * 0.2
		camera.v_offset = randf_range(-1, 1) * _tremor * 0.2
		jogador.modelo.visible = true
		_lanterna.look_at_from_position(jogador.position + Vector3(0, 1.5, 0) + frente_j * 0.3, jogador.position + frente_j * 6.0 + Vector3(0, 0.6, 0))
		_preenchimento.position = jogador.position + Vector3(1, 2.5, 1)
		return

	if primeira_pessoa:
		_olhos(dt)
		return

	if faca.ativo:
		# Durante o golpe, a câmera gira para mostrar a ação de lado.
		var f: Vector3 = faca._base.z
		var desejada := atan2(-f.x, -f.z) + 0.9
		guinada = lerp_angle(guinada, desejada, 1.0 - exp(-3.0 * dt))
		arfagem = lerpf(arfagem, -0.25, 1.0 - exp(-3.0 * dt))

	var m := smoothstep(0.0, 1.0, peso_mira)
	_ombro_atual = lerpf(_ombro_atual, _ombro, 1.0 - exp(-10.0 * dt) if dt < 1.0 else 1.0)
	var base := Basis.from_euler(Vector3(arfagem, guinada, 0))
	var altura: float = 1.62 - 0.38 * agachar.peso
	_balanco += dt * _vel.length() * 4.5
	var pivo := _foco + Vector3(0, altura + sin(_balanco) * 0.012 * (1.0 - m), 0)
	var lado := base.x * lerpf(0.7, 0.62, m) * _ombro_atual
	var tl: float = mapa.raio(pivo, lado.normalized(), lado.length(), 0.15)
	if tl != INF:
		lado = lado.normalized() * tl
	var origem := pivo + lado
	var desejado := lerpf(2.9, 1.6, m)
	if faca.ativo:
		desejado = 2.4
	var tras := base.z
	var livre_t: float = minf(desejado, mapa.raio(origem, tras, desejado, 0.18))
	if livre_t < _dist_cam or dt >= 1.0:
		_dist_cam = livre_t
	else:
		_dist_cam = lerpf(_dist_cam, livre_t, 1.0 - exp(-8.0 * dt))
	var tremor := Basis.from_euler(Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _tremor * 0.03 + Vector3(recuo * 0.02, 0, 0))
	camera.global_transform = Transform3D(base * tremor, origem + tras * _dist_cam)
	camera.fov = lerpf(64.0 if _vel.length() > 3.0 else 60.0, 45.0, m) if dt >= 1.0 else lerpf(camera.fov, lerpf(64.0 if _vel.length() > 3.0 else 60.0, 45.0, m), k)
	# Perto demais o corpo entra na câmera; some até haver espaço de novo.
	var corpo: Vector3 = jogador.position + Vector3(0, 1.15 - 0.35 * float(agachar.peso), 0)
	jogador.modelo.visible = _dist_cam > 0.55 and camera.global_position.distance_to(corpo) > 0.42

	var dir_l := (-base.z + Vector3(0, -0.08, 0)).normalized()
	var pos_l: Vector3 = jogador.position + Vector3(0, 1.45, 0) + dir_l * 0.35
	_lanterna.look_at_from_position(pos_l, pos_l + dir_l)
	_preenchimento.position = camera.global_position + Vector3(0, 0.4, 0)


## Câmera nos olhos: o corpo acompanha o olhar e a cabeça fica oculta.
func _olhos(dt: float) -> void:
	var k := 1.0 - exp(-25.0 * dt) if dt < 1.0 else 1.0
	var alvo_rot := guinada + PI
	var alvo_arf := arfagem
	jogador.modelo.rotation.y = lerp_angle(jogador.modelo.rotation.y, alvo_rot, k)
	var frente: Vector3 = jogador.modelo.global_transform.basis.z
	_balanco += dt * _vel.length() * 4.5
	# Os olhos seguem o osso da cabeça, inclusive com o tronco inclinado ao agachar.
	var sk: Skeleton3D = jogador.find_children("*", "Skeleton3D", true, false)[0]
	var cabeca: Vector3 = sk.to_global(sk.get_bone_global_pose(_cabeca).origin)
	var olhos: Vector3 = cabeca + Vector3(0, 0.028 + sin(_balanco) * 0.015 * (1.0 - peso_mira), 0) + frente * 0.09
	if faca.ativo:
		# Durante o golpe, a câmera sai um pouco dos olhos para mostrar a faca e a vítima.
		var d: Vector3 = faca._origem + Vector3(0, 1.0, 0) - olhos
		var fv: Vector3 = faca._base.z
		olhos = faca._origem - fv * 1.25 + Vector3(0, 1.85, 0) + jogador.modelo.global_transform.basis.x * 0.3
		d = faca._origem + Vector3(0, 1.05, 0) - olhos
		alvo_arf = atan2(d.y, Vector2(d.x, d.z).length())
		camera.global_transform = Transform3D(Basis.from_euler(Vector3(alvo_arf, atan2(-d.x, -d.z), 0)), olhos)
	else:
		var tremor := Basis.from_euler(Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _tremor * 0.03 + Vector3(recuo * 0.03, 0, 0))
		camera.global_transform = Transform3D(Basis.from_euler(Vector3(alvo_arf, alvo_rot + PI, 0)) * tremor, olhos)
	var fov_alvo := lerpf(75.0 if _vel.length() > 3.0 else 70.0, 55.0, smoothstep(0.0, 1.0, peso_mira))
	camera.fov = fov_alvo if dt >= 1.0 else lerpf(camera.fov, fov_alvo, k)
	jogador.modelo.visible = true
	var dir_l := (-camera.global_transform.basis.z + Vector3(0, -0.08, 0)).normalized()
	_lanterna.look_at_from_position(olhos + dir_l * 0.2 - Vector3(0, 0.15, 0), olhos + dir_l * 5.0)
	_preenchimento.position = olhos
