extends Node
## Pistola equipada, mira e disparos. As armas e animações provisórias
## serão substituídas pelos recursos produzidos no Blender.

const ALCANCE := 8.5
const TEMPO_MIRA := 0.42
const OSSOS := ["upperarm01.R", "lowerarm01.R", "wrist.R", "upperarm01.L", "lowerarm01.L", "wrist.L"]

var z: Node3D
var alvo_tiro = null
var selecionado = null
var tempo_tiro := 0.0
var _origem := Vector3.ZERO
var _manter := 0.0
var _alvo_visual = null
var _visuais := {}
var _restaurados: Array = []


class Restaurador extends Node:
	var combate: Node

	func _process(_delta: float) -> void:
		combate.restaurar_poses()


func _ready() -> void:
	process_priority = 50
	var r := Restaurador.new()
	r.combate = self
	r.process_priority = -100
	add_child(r)


func pistola_equipada() -> bool:
	return is_instance_valid(z) and z.enigmas != null and z.enigmas.inventario != null and z.enigmas.inventario.equipado("maos") == "pistola"


func valido(inf) -> bool:
	if inf == null or not is_instance_valid(inf):
		return false
	if not inf.is_inside_tree() or inf.is_queued_for_deletion():
		return false
	if inf.get_parent() != z.infectados or inf.get_meta("decorativo", false):
		return false
	return bool(inf.get("vivo"))


func alcancavel(inf) -> bool:
	if not valido(inf):
		return false
	return inf.position.distance_to(z.jogador.position) < ALCANCE and z._linha_livre(z.jogador.position, inf.position)


func alvos() -> Array:
	var lista: Array = []
	for inf in z.infectados.get_children():
		if alcancavel(inf):
			lista.append(inf)
	lista.sort_custom(func(a, b): return a.position.distance_to(z.jogador.position) < b.position.distance_to(z.jogador.position))
	return lista


func alvo() -> Node3D:
	if alcancavel(alvo_tiro):
		return alvo_tiro
	if alcancavel(selecionado):
		return selecionado
	var lista := alvos()
	if lista.is_empty():
		return null
	# Dá preferência a quem está atirando no jogador, sem ignorar um infectado muito próximo.
	var perto: Node3D = lista[0]
	if perto.position.distance_to(z.jogador.position) < 1.8:
		return perto
	for inf in lista:
		if bool(inf.get("bandido")) and float(inf.alerta) > 0.35:
			return inf
	return perto


func tem_pistola() -> bool:
	return z.enigmas.inventario.quantidade("pistola") > 0


func equipar(tipo: String) -> bool:
	cancelar("" )
	var inv = z.enigmas.inventario
	if inv.quantidade(tipo) <= 0:
		z.avisar("Você não tem esse equipamento.")
		return false
	inv.equipar(tipo)
	if inv.equipado("maos") != tipo:
		z.avisar(str(inv.e.mensagem))
		return false
	z.avisar("Pistola equipada. F atira na direção do alvo; T troca o alvo." if tipo == "pistola" else "Faca equipada. Aproxime-se pelas costas e pressione V.")
	z._salvar()
	return true


func alternar_arma() -> void:
	if z.fase != z.Fase.EXPLORAR or z.faca.ativo:
		return
	if pistola_equipada() and z.faca.tem_faca():
		equipar("faca")
	else:
		equipar("pistola")


func botao() -> void:
	if not pistola_equipada():
		if z.fase == z.Fase.EXPLORAR and not z.faca.ativo:
			equipar("pistola")
		return
	z.atirar()


func trocar_alvo() -> void:
	if z.fase != z.Fase.EXPLORAR or z.faca.ativo:
		return
	if not pistola_equipada():
		z.avisar("Equipe a pistola com X ou pela mochila [I].")
		return
	var lista := alvos()
	if lista.is_empty():
		z.avisar("Nenhum inimigo ao alcance da pistola.")
		return
	var atual = alvo()
	var i := lista.find(atual)
	selecionar(lista[(i + 1) % lista.size()])


func selecionar(inf: Node3D) -> void:
	cancelar("")
	selecionado = inf
	_manter = 3.0
	z.avisar("Mirando em: %s." % ("bandido" if bool(inf.get("bandido")) else "infectado"))


func selecionar_mouse(pos: Vector2) -> bool:
	if not pistola_equipada():
		return false
	var melhor: Node3D = null
	var menor := 75.0
	for inf in alvos():
		var d: float = z.camera.unproject_position(inf.global_position + Vector3(0, 1.0, 0)).distance_to(pos)
		if d < menor:
			menor = d
			melhor = inf
	if melhor == null:
		return false
	selecionar(melhor)
	return true


func preparando() -> bool:
	return alvo_tiro != null


func iniciar_tiro(inf: Node3D) -> void:
	alvo_tiro = inf
	tempo_tiro = 0.0
	_origem = z.jogador.position
	z.pendente = null
	z.jogador.parar()


func cancelar(mensagem: String = "") -> void:
	if alvo_tiro != null:
		alvo_tiro = null
		tempo_tiro = 0.0
		if mensagem != "":
			z.avisar(mensagem)


func limpar() -> void:
	cancelar("")
	selecionado = null
	_alvo_visual = null
	_manter = 0.0


func alinhado(p: Personagem, destino: Vector3) -> bool:
	var d := destino - p.position
	d.y = 0.0
	if d.length() < 0.01:
		return true
	return absf(angle_difference(p.modelo.rotation.y, atan2(d.x, d.z))) <= 0.10


func _virar(p: Personagem, destino: Vector3, dt: float) -> void:
	var d := destino - p.position
	d.y = 0.0
	if d.length() > 0.01 and not p.animacao_especial:
		p.modelo.rotation.y = lerp_angle(p.modelo.rotation.y, atan2(d.x, d.z), 1.0 - exp(-16.0 * dt))


func atualizar(dt: float) -> void:
	_manter = maxf(0.0, _manter - dt)
	if selecionado != null and not alcancavel(selecionado):
		selecionado = null
	if alvo_tiro == null:
		return
	if not pistola_equipada():
		cancelar("Tiro cancelado: a pistola não está equipada.")
		return
	if z.faca.ativo or z.mundo._movendo_caixa:
		cancelar("")
		return
	if z.jogador.position.distance_to(_origem) > 0.15:
		cancelar("Tiro cancelado. Pare para mirar e pressione F.")
		return
	if not alcancavel(alvo_tiro):
		cancelar("Tiro cancelado: o alvo saiu do alcance ou ficou atrás de um obstáculo.")
		return
	tempo_tiro += dt
	_virar(z.jogador, alvo_tiro.position, dt)
	if tempo_tiro >= TEMPO_MIRA and alinhado(z.jogador, alvo_tiro.position):
		var inf: Node3D = alvo_tiro
		alvo_tiro = null
		tempo_tiro = 0.0
		_manter = 1.0
		z._executar_tiro(inf)
	elif tempo_tiro > 1.5:
		cancelar("Não foi possível mirar no alvo. Pressione F novamente.")


func _material(cor: Color, transparente := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if transparente:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _peca(pai: Node3D, pos: Vector3, tam: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	m.mesh = b
	m.material_override = mat
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(m)
	return m


func _visual(p: Personagem) -> Dictionary:
	var id := p.get_instance_id()
	if _visuais.has(id):
		return _visuais[id]
	var arma := Node3D.new()
	arma.name = "PistolaNaMao"
	z.add_child(arma)
	arma.top_level = true
	var metal := _material(Color("777b7d"))
	var escuro := _material(Color("302a25"))
	_peca(arma, Vector3(0, 0.035, 0.10), Vector3(0.065, 0.075, 0.30), metal)
	var cabo := _peca(arma, Vector3(0, -0.045, 0.015), Vector3(0.055, 0.14, 0.075), escuro)
	cabo.rotation.x = -0.18
	_peca(arma, Vector3(0, -0.015, 0.09), Vector3(0.025, 0.025, 0.10), escuro)

	var linha := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3.ONE
	linha.mesh = caixa
	linha.material_override = _material(Color(0.95, 0.82, 0.45, 0.55) if p == z.jogador else Color(1.0, 0.22, 0.15, 0.75), true)
	linha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	z.add_child(linha)
	linha.top_level = true
	linha.visible = false

	var marca := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.40
	toro.outer_radius = 0.47
	marca.mesh = toro
	marca.material_override = _material(Color(0.98, 0.82, 0.38, 0.85), true)
	marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	z.add_child(marca)
	marca.top_level = true
	marca.visible = false

	var esqueletos := p.find_children("*", "Skeleton3D", true, false)
	var v := {"p": p, "arma": arma, "linha": linha, "marca": marca, "peso": 0.0, "recuo": 0.0, "sk": esqueletos[0] if not esqueletos.is_empty() else null}
	_visuais[id] = v
	return v


func _segmento(m: MeshInstance3D, a: Vector3, b: Vector3, espessura: float) -> void:
	var d := b - a
	if d.length() < 0.01:
		m.visible = false
		return
	var frente := d.normalized()
	var direita := Vector3.UP.cross(frente)
	if direita.length() < 0.01:
		direita = Vector3.RIGHT
	direita = direita.normalized()
	var cima := frente.cross(direita).normalized()
	m.global_transform = Transform3D(Basis(direita * espessura, cima * espessura, d), (a + b) * 0.5)
	m.visible = true


func _orientar(n: Node3D, pos: Vector3, dir: Vector3) -> void:
	var frente := dir.normalized() if dir.length() > 0.001 else Vector3.BACK
	var direita := Vector3.UP.cross(frente)
	if direita.length() < 0.01:
		direita = Vector3.LEFT
	direita = direita.normalized()
	var cima := frente.cross(direita).normalized()
	n.global_transform = Transform3D(Basis(direita, cima, frente), pos)


func restaurar_poses() -> void:
	for r in _restaurados:
		var sk = r[0]
		if is_instance_valid(sk):
			var b: int = r[1]
			if sk.get_bone_pose_rotation(b).is_equal_approx(r[3]):
				sk.set_bone_pose_rotation(b, r[2])
	_restaurados.clear()


func _process(delta: float) -> void:
	if not is_instance_valid(z) or not is_instance_valid(z.jogador) or not is_instance_valid(z.infectados):
		return
	if not is_instance_valid(z.faca) or not is_instance_valid(z.mundo):
		return
	var dt := minf(delta, 0.1)
	var explorando: bool = z.fase == z.Fase.EXPLORAR
	var pausado: bool = z.fase == z.Fase.PAUSA
	if not explorando and not pausado:
		cancelar("")

	for id in _visuais.keys():
		var v: Dictionary = _visuais[id]
		var p = v["p"]
		if not is_instance_valid(p) or not p.is_inside_tree() or p.is_queued_for_deletion() or (p != z.jogador and not bool(p.get("vivo"))):
			for chave in ["arma", "linha", "marca"]:
				if is_instance_valid(v[chave]):
					v[chave].queue_free()
			_visuais.erase(id)

	var j: Personagem = z.jogador
	var destino_j: Node3D = null
	if explorando and pistola_equipada() and not z.faca.ativo and not z.mundo._movendo_caixa:
		destino_j = alvo()
		if destino_j != null and alvo_tiro == null:
			var ameaca: bool = float(destino_j.alerta) > 0.35
			if j.movendo or (j.furtivo and not ameaca and _manter <= 0.0 and selecionado == null):
				destino_j = null
		if destino_j != null and alvo_tiro == null and not j.movendo:
			_virar(j, destino_j.position, dt)
	_alvo_visual = destino_j
	_atualizar_visual(j, pistola_equipada() and not z.faca.ativo and z.fase != z.Fase.FIM, destino_j, dt, pausado)

	for inf in z.infectados.get_children():
		if is_instance_valid(inf) and bool(inf.get("bandido")) and inf.vivo:
			var mostrar: bool = inf.modelo.visible and not inf.animacao_especial
			var alvo_b: Node3D = j if bool(inf.mirando) and (explorando or pausado) else null
			_atualizar_visual(inf, mostrar, alvo_b, dt, pausado)


func _atualizar_visual(p: Personagem, mostrar: bool, destino: Node3D, dt: float, pausado: bool) -> void:
	if not mostrar and not _visuais.has(p.get_instance_id()):
		return
	var v := _visual(p)
	var arma: Node3D = v["arma"]
	var linha: MeshInstance3D = v["linha"]
	var marca: MeshInstance3D = v["marca"]
	arma.visible = mostrar
	linha.visible = false
	marca.visible = false
	var sk = v["sk"]
	if not mostrar:
		v["peso"] = 0.0
		return
	if sk == null or not is_instance_valid(sk):
		return
	for nome in OSSOS:
		if sk.find_bone(nome) < 0:
			return

	if not pausado:
		v["peso"] = move_toward(float(v["peso"]), 1.0 if destino != null else 0.0, dt / 0.25)
		v["recuo"] = maxf(0.0, float(v["recuo"]) - dt * 6.0)
	var peso := float(v["peso"])
	var r := {"sk": sk}
	var f = z.faca

	var frente := p.modelo.global_transform.basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var esquerda := Vector3.UP.cross(frente).normalized()
	var direcao := frente
	if destino != null:
		var ombro_atual: Vector3 = f._osso(r, "upperarm01.R")
		var d := destino.global_position + Vector3(0, 1.25, 0) - ombro_atual
		# A arma acompanha o giro do corpo; só aponta diretamente ao terminar de virar.
		if alinhado(p, destino.position):
			direcao = d.normalized()

	if peso > 0.001 and not p.animacao_especial:
		var antes := []
		for nome in OSSOS:
			var b: int = sk.find_bone(nome)
			antes.append(sk.get_bone_pose_rotation(b))
		var ombro_d: Vector3 = f._osso(r, "upperarm01.R")
		var cotovelo_d: Vector3 = f._osso(r, "lowerarm01.R")
		var pulso_d: Vector3 = f._osso(r, "wrist.R")
		var comprimento := ombro_d.distance_to(cotovelo_d) + cotovelo_d.distance_to(pulso_d)
		var mao_d := ombro_d + direcao * comprimento * (0.90 - 0.12 * float(v["recuo"])) + esquerda * 0.06
		f._ik(r, "upperarm01.R", "lowerarm01.R", "wrist.R", mao_d, (-esquerda - Vector3.UP * 0.6).normalized(), peso)
		var mao_e := mao_d + esquerda * 0.055 - direcao * 0.04 - Vector3.UP * 0.035
		f._ik(r, "upperarm01.L", "lowerarm01.L", "wrist.L", mao_e, (esquerda - Vector3.UP * 0.6).normalized(), peso)
		f._mao(r, "R", direcao, peso)
		for i in OSSOS.size():
			var b: int = sk.find_bone(OSSOS[i])
			_restaurados.append([sk, b, antes[i], sk.get_bone_pose_rotation(b)])

	var pulso: Vector3 = f._osso(r, "wrist.R")
	var eixo: Vector3 = (sk.global_basis * sk.get_bone_global_pose(sk.find_bone("wrist.R")).basis.y).normalized()
	var baixa := (frente * 0.65 - Vector3.UP * 0.75).normalized()
	var dir_arma := baixa.lerp(direcao, peso).normalized()
	var palma := pulso + eixo * 0.045
	_orientar(arma, palma, dir_arma)

	if destino != null and peso > 0.5:
		var inicio := arma.global_transform * Vector3(0, 0.035, 0.25)
		var fim := destino.global_position + Vector3(0, 1.2, 0)
		if p != z.jogador and bool(p.get("mirando")):
			fim = z.to_global(p.ponto_mira) + Vector3(0, 1.2, 0)
		_segmento(linha, inicio, fim, 0.025 if p == z.jogador else 0.035)
		if p == z.jogador:
			marca.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3(1, 0.15, 1)), destino.global_position + Vector3(0, 0.06, 0))
			marca.visible = true


func efeito_tiro(p: Personagem, destino: Vector3, cor: Color) -> void:
	var inicio := p.global_position + Vector3(0, 1.35, 0)
	if _visuais.has(p.get_instance_id()):
		var v: Dictionary = _visuais[p.get_instance_id()]
		v["recuo"] = 1.0
		if is_instance_valid(v["arma"]):
			inicio = (v["arma"] as Node3D).global_transform * Vector3(0, 0.035, 0.26)
	var traco := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3.ONE
	traco.mesh = b
	traco.material_override = _material(cor)
	traco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	z.add_child(traco)
	traco.top_level = true
	_segmento(traco, inicio, destino, 0.045)

	var clarao := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.13
	s.height = 0.26
	clarao.mesh = s
	clarao.material_override = _material(Color("ffe3a0"))
	clarao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	z.add_child(clarao)
	clarao.global_position = inicio
	var tw := traco.create_tween()
	tw.tween_interval(0.12)
	tw.tween_callback(func():
		traco.queue_free()
		clarao.queue_free()
	)
