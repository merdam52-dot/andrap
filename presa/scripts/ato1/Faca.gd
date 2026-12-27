extends Node
## Ataque furtivo com faca. A frente dos personagens é +Z; a esquerda é +X.

const ALCANCE := 1.8
const DURACAO := 1.9
const LIMITE_COSTAS := -0.25

var z: Node3D
var ativo := false

var _tempo := 0.0
var _p: Dictionary = {}
var _i: Dictionary = {}
var _origem := Vector3.ZERO
var _base := Basis.IDENTITY
var _lado := -1.0
var _inicio_jogador := Vector3.ZERO
var _contato := Vector3.ZERO
var _angulo_inicial := 0.0
var _lamina: Node3D
var _mapa_id := 0
var _etapa := ""
var _corpos: Array[Dictionary] = []
var _eventos := {}
var _pes_p: Array[Vector3] = []
var _pes_i: Array[Vector3] = []


func _ready() -> void:
	process_priority = 100
	if z == null and get_parent() is Node3D:
		z = get_parent() as Node3D


func tem_faca() -> bool:
	return is_instance_valid(z) and bool(z.marcas.get("faca", false))


func _valido(inf) -> bool:
	if inf == null or not is_instance_valid(inf) or not inf is Personagem:
		return false
	if not is_instance_valid(z) or not is_instance_valid(z.infectados):
		return false
	if not inf.is_inside_tree() or inf.is_queued_for_deletion():
		return false
	if inf.get_parent() != z.infectados or inf.get_meta("decorativo", false):
		return false
	return bool(inf.get("vivo")) and inf.modelo != null


func _distancia(inf: Node3D) -> float:
	var d: Vector3 = z.jogador.global_position - inf.global_position
	if absf(d.y) > 1.0:
		return INF
	d.y = 0.0
	return d.length()


func _frente(p: Personagem) -> Vector3:
	var f := p.modelo.global_transform.basis.z
	f.y = 0.0
	return f.normalized() if f.length_squared() > 0.0001 else Vector3.BACK


func _pelas_costas(inf: Personagem) -> bool:
	var d: Vector3 = z.jogador.global_position - inf.global_position
	d.y = 0.0
	if d.length_squared() < 0.0001:
		return false
	return d.normalized().dot(_frente(inf)) <= LIMITE_COSTAS


func _linha(a: Vector3, b: Vector3) -> bool:
	return z._linha_livre(z.to_local(a), z.to_local(b))


func _livre(p: Vector3) -> bool:
	return z.livre(z.to_local(p))


func pode_atacar(inf) -> bool:
	if ativo or not tem_faca() or not _valido(inf):
		return false
	if z.fase != z.Fase.EXPLORAR or get_tree().paused:
		return false
	if not is_instance_valid(z.jogador) or z.jogador.modelo == null:
		return false
	if z.jogador.animacao_especial or inf.animacao_especial:
		return false
	if float(inf.get("alerta")) > 0.35:
		return false
	if _distancia(inf) > ALCANCE or not _pelas_costas(inf):
		return false
	if not _linha(z.jogador.global_position, inf.global_position):
		return false
	return _esqueleto(z.jogador) != null and _esqueleto(inf) != null


func alvo() -> Node3D:
	if not is_instance_valid(z) or not is_instance_valid(z.jogador) or not is_instance_valid(z.infectados):
		return null
	var melhor: Node3D = null
	var menor := INF
	var melhor_possivel := false
	for inf in z.infectados.get_children():
		if not _valido(inf):
			continue
		var d := _distancia(inf)
		if d > ALCANCE or not _pelas_costas(inf):
			continue
		var possivel := pode_atacar(inf)
		if (possivel and not melhor_possivel) or (possivel == melhor_possivel and d < menor):
			melhor = inf
			menor = d
			melhor_possivel = possivel
	return melhor


func _proximo() -> Node3D:
	var melhor: Node3D = null
	var menor := INF
	for inf in z.infectados.get_children():
		if _valido(inf):
			var d := _distancia(inf)
			if d <= ALCANCE and d < menor:
				menor = d
				melhor = inf
	return melhor


func atacar() -> bool:
	if ativo or not is_instance_valid(z):
		return false
	if z.fase != z.Fase.EXPLORAR or get_tree().paused:
		return false
	if not tem_faca():
		z.avisar("Você ainda não tem uma faca. Procure uma pelo caminho.")
		return false
	var inf := alvo()
	if inf == null:
		inf = _proximo()
	if inf == null:
		z.avisar("Nenhum infectado ao alcance da faca. Aproxime-se em silêncio pelas costas.")
		return false
	if not pode_atacar(inf):
		if float(inf.get("alerta")) > 0.35:
			inf.alertar()
			z.avisar("O infectado percebeu você! Afaste-se ou use a arma de fogo.")
		elif not _pelas_costas(inf):
			inf.alertar()
			z.avisar("Ataque percebido! Use a faca somente pelas costas de um infectado distraído.")
		elif not _linha(z.jogador.global_position, inf.global_position):
			z.avisar("Há um obstáculo entre você e o infectado.")
		else:
			z.avisar("Não é possível usar a faca agora.")
		return false
	return _iniciar(inf)


func _esqueleto(p: Node) -> Skeleton3D:
	var lista := p.find_children("*", "Skeleton3D", true, false)
	if lista.is_empty():
		return null
	var sk := lista[0] as Skeleton3D
	for nome in ["root", "spine05", "spine03", "spine01", "head", "neck01", "upperarm01.L", "lowerarm01.L", "wrist.L", "upperarm01.R", "lowerarm01.R", "wrist.R", "upperleg01.L", "lowerleg01.L", "foot.L", "upperleg01.R", "lowerleg01.R", "foot.R"]:
		if sk.find_bone(nome) < 0:
			return null
	return sk


func _capturar(sk: Skeleton3D) -> Array:
	var pose := []
	for b in sk.get_bone_count():
		pose.append([sk.get_bone_pose_position(b), sk.get_bone_pose_rotation(b), sk.get_bone_pose_scale(b)])
	return pose


func _aplicar(sk: Skeleton3D, pose: Array) -> void:
	for b in pose.size():
		sk.set_bone_pose_position(b, pose[b][0])
		sk.set_bone_pose_rotation(b, pose[b][1])
		sk.set_bone_pose_scale(b, pose[b][2])


func _misturar(sk: Skeleton3D, de: Array, peso: float) -> void:
	if peso >= 0.999:
		return
	for b in de.size():
		sk.set_bone_pose_position(b, (de[b][0] as Vector3).lerp(sk.get_bone_pose_position(b), peso))
		sk.set_bone_pose_rotation(b, (de[b][1] as Quaternion).slerp(sk.get_bone_pose_rotation(b), peso))


func _preparar(p: Personagem) -> Dictionary:
	var sk := _esqueleto(p)
	var r := {
		"p": p,
		"sk": sk,
		"inicial": _capturar(sk),
		"modelo": p.modelo.transform,
		"pos": p.global_position,
		"margens": [],
	}
	if p.animador and p.animador.has_animation("Idle"):
		p.animador.stop(true)
		p.animador.play("Idle", 0.0)
		p.animador.seek(0.15, true)
	r["base"] = _capturar(sk)
	p.iniciar_animacao_especial()
	for m in p.modelo.find_children("*", "MeshInstance3D", true, false):
		r.margens.append([m, m.extra_cull_margin])
		m.extra_cull_margin = 2.0
	return r


func _iniciar(inf: Personagem) -> bool:
	var jogador: Personagem = z.jogador
	_origem = inf.global_position
	var frente := _frente(inf)
	_base = Basis(Vector3.UP.cross(frente).normalized(), Vector3.UP, frente)
	# X = Y × Z resulta na esquerda do personagem.
	var escala_i := _escala(inf)
	var escolhido := Vector3.INF
	for candidato in [Vector3(0.18, 0, -0.36), Vector3(0.10, 0, -0.39), Vector3(0.0, 0, -0.36), Vector3(-0.06, 0, -0.40), Vector3(0, 0, -0.46)]:
		var ponto := _mundo(candidato * Vector3(escala_i, 1, escala_i))
		ponto.y = jogador.global_position.y
		if _livre(ponto) and _linha(jogador.global_position, ponto):
			escolhido = ponto
			break
	if escolhido == Vector3.INF:
		z.avisar("Não há espaço para se aproximar pelas costas deste infectado.")
		return false

	_lado = -1.0
	var melhor_espaco := -1
	for lado in [-1.0, 1.0]:
		var espaco := 0
		for d in [0.35, 0.7, 1.05]:
			if _livre(_mundo(Vector3(lado * d, 0, 0.05))):
				espaco += 1
			if _livre(_mundo(Vector3(-lado * d * 0.8, 0, 0.05))):
				espaco += 1
		if espaco > melhor_espaco:
			melhor_espaco = espaco
			_lado = lado

	z.pendente = null
	jogador.parar()
	inf.parar()
	_inicio_jogador = jogador.global_position
	_contato = escolhido
	_mapa_id = z.mapa.get_instance_id() if is_instance_valid(z.mapa) else 0
	_etapa = str(z.etapa)
	_p = _preparar(jogador)
	_i = _preparar(inf)
	_angulo_inicial = jogador.modelo.rotation.y
	inf.modelo.visible = true
	if inf.get("_sinal") != null:
		inf.get("_sinal").visible = false
	if jogador.get("ruido") != null:
		jogador.ruido = 0.0

	_pes_p.clear()
	_pes_i.clear()
	for lado in ["L", "R"]:
		_pes_p.append(_osso(_p, "foot." + lado))
		_pes_i.append(_osso(_i, "foot." + lado))

	_lamina = _criar_faca()
	z.add_child(_lamina)
	_lamina.visible = false
	_tempo = 0.0
	_eventos.clear()
	ativo = true

	inf.tree_exiting.connect(_ao_sair.bind(inf.get_instance_id()), CONNECT_ONE_SHOT)
	if is_instance_valid(z.mapa):
		z.mapa.tree_exiting.connect(_ao_sair.bind(z.mapa.get_instance_id()), CONNECT_ONE_SHOT)
	_animar(0.0)
	_som("coleta-tecido", -20.0)
	return true


func _escala(p: Personagem) -> float:
	var corpo := p.modelo.get_node_or_null("CorpoBlender") as Node3D
	return corpo.scale.y if corpo else 1.0


func _mundo(p: Vector3) -> Vector3:
	return _origem + _base * p


func _local(p: Vector3) -> Vector3:
	return _base.transposed() * (p - _origem)


func _dir(p: Vector3) -> Vector3:
	return _base * p


func _osso(r: Dictionary, nome: String) -> Vector3:
	var sk: Skeleton3D = r.sk
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(nome)).origin


func _ponto(r: Dictionary, nome: String, deslocamento: Vector3) -> Vector3:
	var sk: Skeleton3D = r.sk
	var b := sk.find_bone(nome)
	var pose := sk.get_bone_global_pose(b)
	var rest := sk.get_bone_global_rest(b)
	var delta := pose.basis.orthonormalized() * rest.basis.orthonormalized().inverse()
	return sk.global_transform * (pose.origin + delta * deslocamento)


func _set_q(sk: Skeleton3D, b: int, q: Quaternion) -> void:
	var pai := sk.get_bone_parent(b)
	if pai >= 0:
		var pq := sk.get_bone_global_pose(pai).basis.orthonormalized().get_rotation_quaternion()
		sk.set_bone_pose_rotation(b, (pq.inverse() * q).normalized())
	else:
		sk.set_bone_pose_rotation(b, q.normalized())


func _arco(a: Vector3, b: Vector3) -> Quaternion:
	if a.length_squared() < 0.000001 or b.length_squared() < 0.000001:
		return Quaternion.IDENTITY
	a = a.normalized()
	b = b.normalized()
	var d := a.dot(b)
	if d > 0.99999:
		return Quaternion.IDENTITY
	if d < -0.9995:
		var eixo := a.cross(Vector3.UP)
		if eixo.length_squared() < 0.001:
			eixo = a.cross(Vector3.RIGHT)
		return Quaternion(eixo.normalized(), PI)
	return Quaternion(a, b)


func _girar_mundo(r: Dictionary, nome: String, q: Quaternion) -> void:
	var sk: Skeleton3D = r.sk
	var b := sk.find_bone(nome)
	var sb := sk.global_basis.orthonormalized().get_rotation_quaternion()
	var local_q := sb.inverse() * q * sb
	var atual := sk.get_bone_global_pose(b).basis.orthonormalized().get_rotation_quaternion()
	_set_q(sk, b, local_q * atual)


func _girar(r: Dictionary, nome: String, eixo: Vector3, angulo: float) -> void:
	if absf(angulo) < 0.00001:
		return
	_girar_mundo(r, nome, Quaternion(_dir(eixo).normalized(), angulo))


func _orientar(r: Dictionary, nome: String, orient: Basis, peso := 1.0) -> void:
	var sk: Skeleton3D = r.sk
	var b := sk.find_bone(nome)
	var sb := sk.global_basis.orthonormalized()
	var rest := sk.get_bone_global_rest(b).basis.orthonormalized()
	var desejada := (sb.inverse() * _base * orient * rest).orthonormalized().get_rotation_quaternion()
	var atual := sk.get_bone_global_pose(b).basis.orthonormalized().get_rotation_quaternion()
	_set_q(sk, b, atual.slerp(desejada, clampf(peso, 0.0, 1.0)))


func _raiz(r: Dictionary, local: Vector3, orient: Basis, peso := 1.0) -> void:
	var sk: Skeleton3D = r.sk
	var b := sk.find_bone("root")
	var atual := _osso(r, "root")
	sk.set_bone_pose_position(b, sk.global_transform.affine_inverse() * atual.lerp(_mundo(local), peso))
	_orientar(r, "root", orient, peso)


func _ik(r: Dictionary, a_nome: String, b_nome: String, c_nome: String, destino: Vector3, polo: Vector3, peso := 1.0) -> void:
	if peso <= 0.001:
		return
	var A := _osso(r, a_nome)
	var B := _osso(r, b_nome)
	var C := _osso(r, c_nome)
	var T := C.lerp(destino, clampf(peso, 0.0, 1.0))
	var l1 := A.distance_to(B)
	var l2 := B.distance_to(C)
	if T.distance_to(A) < 0.0001:
		return
	var direcao := (T - A).normalized()
	var d := clampf(A.distance_to(T), absf(l1 - l2) + 0.002, l1 + l2 - 0.002)
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, l1 * l1 - x * x))
	var perpendicular := polo - direcao * polo.dot(direcao)
	if perpendicular.length_squared() < 0.00001:
		perpendicular = direcao.cross(Vector3.FORWARD)
	perpendicular = perpendicular.normalized()
	var cotovelo := A + direcao * x + perpendicular * h
	var fim := A + direcao * d
	_girar_mundo(r, a_nome, _arco(B - A, cotovelo - A))
	B = _osso(r, b_nome)
	C = _osso(r, c_nome)
	_girar_mundo(r, b_nome, _arco(C - B, fim - B))


func _braco(r: Dictionary, lado: String, destino: Vector3, polo: Vector3, peso := 1.0) -> void:
	_ik(r, "upperarm01." + lado, "lowerarm01." + lado, "wrist." + lado, destino, _dir(polo), peso)


func _perna(r: Dictionary, lado: String, destino: Vector3, polo: Vector3, orient_pe: Basis, peso := 1.0) -> void:
	_ik(r, "upperleg01." + lado, "lowerleg01." + lado, "foot." + lado, destino, _dir(polo), peso)
	_orientar(r, "foot." + lado, orient_pe, peso)


func _mao(r: Dictionary, lado: String, direcao: Vector3, peso := 1.0) -> void:
	var sk: Skeleton3D = r.sk
	var b := sk.find_bone("wrist." + lado)
	var atual := (sk.global_basis * sk.get_bone_global_pose(b).basis.y).normalized()
	var q := _arco(atual, direcao.normalized())
	_girar_mundo(r, "wrist." + lado, Quaternion.IDENTITY.slerp(q, clampf(peso, 0, 1)))


func _s(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)


func _deitado() -> Basis:
	var y := Vector3(_lado, 0, 0)
	var frente := Vector3.UP
	return Basis(y.cross(frente), y, frente)


func _interp_base(a: Basis, b: Basis, peso: float) -> Basis:
	return Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), clampf(peso, 0, 1)))


func _angulo_modelo(p: Personagem) -> float:
	var f := p.global_transform.basis.inverse() * _base.z
	return atan2(f.x, f.z)


func _animar(t: float) -> void:
	var p: Personagem = _p.p
	var inf: Personagem = _i.p
	var ei := _escala(inf)
	var ep := _escala(p)

	var aproximar := _s(0.0, 0.32, t)
	var segurar := _s(0.20, 0.46, t)
	var baixar := _s(1.00, 1.50, t)
	var dobrar := _s(0.98, 1.24, t)
	var deitar := _s(1.12, 1.50, t)
	var levantar := _s(1.51, 1.80, t)
	var luta := _s(0.36, 0.48, t) * (1.0 - _s(0.91, 1.08, t))
	var tremor := sin((t - 0.36) * TAU * 3.6) * luta
	var impacto := _s(0.66, 0.73, t) * (1.0 - _s(0.73, 0.94, t))

	# O protagonista se desloca junto com o corpo enquanto o deposita no chão.
	var apoio := _mundo(Vector3(_lado * 0.30, 0, -0.48) * Vector3(ei, 1, ei))
	if not _livre(apoio) or not _linha(_contato, apoio):
		apoio = _contato
	var pos_p := _inicio_jogador.lerp(_contato, aproximar)
	pos_p = pos_p.lerp(apoio, baixar)
	p.global_position = pos_p
	inf.global_position = _origem
	p.modelo.rotation.y = lerp_angle(_angulo_inicial, _angulo_modelo(p), aproximar)
	inf.modelo.rotation.y = _angulo_modelo(inf)

	_aplicar(_p.sk, _p.base)
	_aplicar(_i.sk, _i.base)

	# Infectado: recua ao ser segurado, se debate e perde as forças.
	var orient_i := Basis(Vector3.RIGHT, -0.10 * segurar - 0.05 * impacto)
	orient_i = Basis(Vector3.UP, tremor * 0.13) * Basis(Vector3.FORWARD, tremor * 0.08) * orient_i
	var orient_final := _deitado()
	orient_i = _interp_base(orient_i, orient_final, deitar)
	var quadril_i := _local(_osso(_i, "root"))
	var altura_i := lerpf(quadril_i.y, 0.53 * ei, dobrar)
	altura_i = lerpf(altura_i, 0.15 * ei, deitar)
	var novo_i := Vector3(
		quadril_i.x + tremor * 0.035 + _lado * 0.12 * deitar,
		altura_i,
		lerpf(quadril_i.z, quadril_i.z - 0.07, segurar) + 0.10 * deitar
	)
	_raiz(_i, novo_i, orient_i, _s(0.0, 0.30, t))
	# Endireita a coluna enquanto o corpo é apoiado no chão.
	for nome in ["spine05", "spine04", "spine03", "spine02", "spine01", "neck01", "neck02", "neck03", "head"]:
		_orientar(_i, nome, orient_i, deitar)
	_girar(_i, "spine03", orient_i.x, 0.10 * luta - 0.06 * impacto)
	_girar(_i, "spine01", orient_i.y, -tremor * 0.20)
	_girar(_i, "neck01", orient_i.x, -0.12 * segurar * (1.0 - deitar))
	_girar(_i, "head", orient_i.y, tremor * 0.22 + _lado * 0.25 * deitar)
	_girar(_i, "head", orient_i.z, tremor * 0.12)

	for n in 2:
		var lado := "L" if n == 0 else "R"
		var sinal := 1.0 if n == 0 else -1.0
		var pe_inicial: Vector3 = _pes_i[n]
		var pe_final := _mundo(novo_i + Vector3(-_lado * 0.79 * ei, -0.06 * ei, sinal * 0.13 * ei))
		pe_final.y = _origem.y + 0.09 * ei
		var pe := pe_inicial.lerp(pe_final, deitar)
		pe.y += sin(deitar * PI) * 0.10
		var polo := Vector3(sinal * 0.15, 0, 1).lerp(Vector3(0, 1, 0), deitar)
		_perna(_i, lado, pe, polo, orient_i, _s(0.0, 0.25, t))

	# Braços do infectado tentam afastar a mão que cobre sua boca.
	for n in 2:
		var lado := "L" if n == 0 else "R"
		var sinal := 1.0 if n == 0 else -1.0
		var ombro := _osso(_i, "upperarm01." + lado)
		var onda := sin((t - 0.35) * TAU * 3.2 + float(n) * 2.1)
		var agarrar := ombro + _dir(orient_i * Vector3(sinal * (0.29 + 0.09 * onda), -0.04 + 0.13 * onda, 0.22 - 0.06 * onda))
		var relaxado := _mundo(novo_i + orient_i * Vector3(sinal * 0.36, -0.10, 0.02) * ei)
		relaxado.y = _origem.y + 0.10 * ei
		var atual := _osso(_i, "wrist." + lado)
		var peso_luta := _s(0.32, 0.48, t)
		var destino := atual.lerp(agarrar, peso_luta)
		destino = destino.lerp(relaxado, _s(1.00, 1.43, t))
		var polo_i := orient_i * Vector3(sinal, -0.65, -0.15)
		_braco(_i, lado, destino, polo_i, peso_luta)

	# Protagonista: passos curtos, inclinação para segurar e agachamento.
	var agachar := baixar * (1.0 - levantar)
	var inclinacao := 0.08 * aproximar + 0.16 * segurar + 0.08 * impacto
	inclinacao = lerpf(inclinacao, 0.95, agachar)
	inclinacao = lerpf(inclinacao, 0.0, levantar)
	# Ao baixar, vira levemente o tronco para o lado em que o corpo está.
	var virar_corpo := atan2(_lado * 0.30, 0.48) * agachar
	var orient_p := Basis(Vector3.UP, virar_corpo) * Basis(Vector3.RIGHT, inclinacao * 0.45)
	var local_p := _local(pos_p)
	var altura_p := lerpf(0.92, 0.86, aproximar)
	altura_p = lerpf(altura_p, 0.43, agachar)
	altura_p = lerpf(altura_p, 0.92, levantar)
	_raiz(_p, Vector3(local_p.x, altura_p * ep, local_p.z - 0.04), orient_p, _s(0, 0.18, t))
	_girar(_p, "spine05", Basis(Vector3.UP, virar_corpo) * Vector3.RIGHT, inclinacao * 0.28)
	_girar(_p, "spine02", Basis(Vector3.UP, virar_corpo) * Vector3.RIGHT, inclinacao * 0.27)
	_girar(_p, "spine01", Vector3.UP, -0.16 * _s(0.48, 0.65, t) * (1.0 - _s(0.66, 0.78, t)))
	_girar(_p, "head", Vector3.RIGHT, 0.12 * aproximar * (1.0 - levantar))

	for n in 2:
		var lado := "L" if n == 0 else "R"
		var sinal := 1.0 if n == 0 else -1.0
		var fase_pe := _s(0.0, 0.18, t) if n == 0 else _s(0.12, 0.32, t)
		var desloc := Vector3(sinal * 0.14 * ep, 0, 0.10 if n == 0 else -0.10)
		var pe_contato := _contato + _dir(desloc)
		var pe_apoio := apoio + _dir(Basis(Vector3.UP, atan2(_lado * 0.30, 0.48)) * Vector3(sinal * 0.17, 0, 0.13 if n == 0 else -0.12))
		var pe: Vector3 = _pes_p[n].lerp(pe_contato, fase_pe)
		pe = pe.lerp(pe_apoio, baixar)
		pe.y = _origem.y + 0.074 * ep
		pe.y += sin(fase_pe * PI) * 0.075 + sin(baixar * PI) * 0.035
		var orient_pe := Basis(Vector3.UP, virar_corpo)
		_perna(_p, lado, pe, Basis(Vector3.UP, virar_corpo) * Vector3(sinal * 0.18, 0, 1), orient_pe, _s(0, 0.12, t))

	# Mão esquerda contorna o lado esquerdo da cabeça e cobre a boca.
	var boca := _ponto(_i, "head", Vector3(0.0, 0.045, 0.165) * ei)
	var pulso_boca := _ponto(_i, "head", Vector3(0.065, 0.015, 0.185) * ei)
	var contorno := _ponto(_i, "head", Vector3(0.30, -0.08, -0.08) * ei)
	var mao_e := _osso(_p, "wrist.L")
	var alcance_e := _s(0.12, 0.43, t)
	var alvo_e: Vector3
	if alcance_e < 0.55:
		alvo_e = mao_e.lerp(contorno, _s(0.0, 0.55, alcance_e))
	else:
		alvo_e = contorno.lerp(pulso_boca, _s(0.55, 1.0, alcance_e))
	var peito_i := _ponto(_i, "spine01", Vector3(0.10, 0.03, 0.16) * ei)
	alvo_e = alvo_e.lerp(peito_i, _s(0.98, 1.22, t))
	var soltar := _s(1.49, 1.72, t)
	alvo_e = alvo_e.lerp(mao_e, soltar)
	var polo_e := Vector3(1.0, 0.25, -0.15).lerp(Vector3(1.0, -0.35, -0.25), baixar)
	_braco(_p, "L", alvo_e, polo_e, _s(0.10, 0.25, t) * (1.0 - _s(1.70, 1.82, t)))
	var dedos := (boca - _osso(_p, "wrist.L"))
	if dedos.length_squared() > 0.0001:
		_mao(_p, "L", dedos, segurar * (1.0 - soltar))

	# Mão direita: cintura, saque, preparação, golpe e retorno à cintura.
	var quadril_p := _local(_osso(_p, "root"))
	var cintura := _mundo(quadril_p + Vector3(-0.23, 0.02, 0.08) * ep)
	var ombro_d := _osso(_p, "upperarm01.R")
	var preparo := ombro_d + _dir(Vector3(-0.25, 0.20, 0.02))
	var golpe := _ponto(_i, "spine01", Vector3(-0.08, 0.10, 0.10) * ei)
	var golpe_pulso := _ponto(_i, "spine01", Vector3(-0.29, 0.12, -0.04) * ei)
	var costas_i := _ponto(_i, "spine03", Vector3(-0.19, 0.0, -0.10) * ei)
	var mao_d := _osso(_p, "wrist.R")
	var alvo_d := mao_d
	if t < 0.40:
		alvo_d = mao_d.lerp(cintura, _s(0.20, 0.40, t))
	elif t < 0.65:
		alvo_d = cintura.lerp(preparo, _s(0.40, 0.62, t))
	elif t < 0.76:
		var golpe_t := clampf((t - 0.65) / 0.11, 0.0, 1.0)
		alvo_d = preparo.lerp(golpe_pulso, golpe_t * golpe_t)
	elif t < 0.98:
		alvo_d = golpe_pulso + _dir(Vector3(0, tremor * 0.025, 0))
	elif t < 1.53:
		alvo_d = golpe_pulso.lerp(costas_i, _s(0.98, 1.16, t))
	elif t < 1.82:
		alvo_d = costas_i.lerp(cintura, _s(1.53, 1.80, t))
	else:
		alvo_d = cintura.lerp(mao_d, _s(1.82, DURACAO, t))
	var peso_d := _s(0.18, 0.32, t) * (1.0 - _s(1.82, DURACAO, t))
	_braco(_p, "R", alvo_d, Vector3(-1.0, -0.25, -0.35), peso_d)

	var para_golpe := (_base.transposed() * (golpe - _osso(_p, "wrist.R"))).normalized()
	var direcao_lamina := Vector3(0, -0.25, 1).lerp(Vector3(-0.1, 1, 0.25), _s(0.40, 0.60, t))
	direcao_lamina = direcao_lamina.lerp(para_golpe, _s(0.65, 0.74, t))
	direcao_lamina = direcao_lamina.lerp(Vector3(-0.55, 0.75, 0.35), _s(0.96, 1.16, t))
	direcao_lamina = direcao_lamina.lerp(Vector3(0, -1, 0.1), _s(1.53, 1.78, t))
	if direcao_lamina.length_squared() < 0.001:
		direcao_lamina = Vector3(-1, 0, 0)

	# Suaviza a entrada e devolve o protagonista à postura de repouso.
	_misturar(_p.sk, _p.inicial, _s(0.0, 0.16, t))
	_misturar(_i.sk, _i.inicial, _s(0.0, 0.20, t))
	if t > 1.76:
		var atual_pose := _capturar(_p.sk)
		_aplicar(_p.sk, _p.base)
		_misturar(_p.sk, atual_pose, _s(1.76, DURACAO, t))
	_atualizar_lamina(t, _dir(direcao_lamina).normalized())


func _material(cor: Color, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.38 if metal > 0.0 else 0.85
	m.metallic = metal
	if metal > 0.0:
		m.emission_enabled = true
		m.emission = cor * 0.32
	return m


func _peca(pai: Node3D, malha: Mesh, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	m.mesh = malha
	m.material_override = mat
	m.position = pos
	pai.add_child(m)


func _criar_faca() -> Node3D:
	var faca := Node3D.new()
	faca.name = "FacaNaMao"
	var cabo := CylinderMesh.new()
	cabo.top_radius = 0.025
	cabo.bottom_radius = 0.029
	cabo.height = 0.14
	cabo.radial_segments = 10
	_peca(faca, cabo, Vector3(0, -0.035, 0), _material(Color("493326")))

	var guarda := BoxMesh.new()
	guarda.size = Vector3(0.13, 0.025, 0.045)
	_peca(faca, guarda, Vector3(0, 0.045, 0), _material(Color("77736a"), 0.5))

	# Lâmina de seção losangular, com ponta definida.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(-0.038, 0.058, 0)
	var b := Vector3(0.038, 0.058, 0)
	var c := Vector3(0.034, 0.235, 0)
	var d := Vector3(-0.030, 0.255, 0)
	var ponta := Vector3(-0.005, 0.345, 0)
	var frente := Vector3(0, 0.16, 0.014)
	var tras := Vector3(0, 0.16, -0.014)
	var contorno := [a, b, c, ponta, d]
	for n in contorno.size():
		var v1: Vector3 = contorno[n]
		var v2: Vector3 = contorno[(n + 1) % contorno.size()]
		for v in [frente, v2, v1, tras, v1, v2]:
			st.add_vertex(v)
	st.generate_normals()
	var aco := _material(Color("d5dde0"), 0.65)
	aco.cull_mode = BaseMaterial3D.CULL_DISABLED
	_peca(faca, st.commit(), Vector3.ZERO, aco)
	return faca


func _atualizar_lamina(t: float, direcao: Vector3) -> void:
	if not is_instance_valid(_lamina):
		return
	_lamina.visible = t >= 0.36 and t < 1.81
	var sk: Skeleton3D = _p.sk
	var b := sk.find_bone("wrist.R")
	var eixo_mao := (sk.global_basis * sk.get_bone_global_pose(b).basis.y).normalized()
	var palma := _osso(_p, "wrist.R") + eixo_mao * 0.055
	var y := direcao.normalized()
	var x := y.cross(_base.x)
	if x.length_squared() < 0.01:
		x = y.cross(_base.z)
	x = x.normalized()
	var zz := x.cross(y).normalized()
	_lamina.global_transform = Transform3D(Basis(x, y, zz), palma)


func _som(nome: String, volume: float) -> void:
	if is_instance_valid(z) and is_instance_valid(z.audio):
		z.audio.tocar(nome, volume)


func _evento(nome: String, instante: float, som: String, volume: float) -> void:
	if _tempo >= instante and not _eventos.has(nome):
		_eventos[nome] = true
		_som(som, volume)


func _mesmo_mapa() -> bool:
	if not is_instance_valid(z):
		return false
	var atual: int = z.mapa.get_instance_id() if is_instance_valid(z.mapa) else 0
	return atual == _mapa_id and str(z.etapa) == _etapa


func _existe(r: Dictionary) -> bool:
	if r.is_empty():
		return false
	var p = r.get("p")
	return p != null and is_instance_valid(p)


func _process(delta: float) -> void:
	if not is_instance_valid(z):
		if ativo:
			cancelar()
		return

	if ativo:
		if not _mesmo_mapa() or not _existe(_p) or not _existe(_i):
			cancelar()
		elif not _p.p.is_inside_tree() or not _i.p.is_inside_tree() or _i.p.is_queued_for_deletion() or not bool(_i.p.get("vivo")):
			cancelar()
		elif z.fase == z.Fase.DIALOGO or z.fase == z.Fase.FIM:
			cancelar()

	if get_tree().paused or z.fase == z.Fase.PAUSA:
		return

	_atualizar_corpos(delta)
	if not ativo:
		return

	_tempo = minf(DURACAO, _tempo + minf(delta, 0.1))
	_evento("saque", 0.36, "coleta-corrente", -24.0)
	_evento("golpe", 0.73, "infectado-atingido", -17.0)
	_evento("queda", 1.46, "coleta-tecido", -15.0)
	_evento("guardar", 1.80, "coleta-tecido", -22.0)
	_animar(_tempo)
	if _tempo >= DURACAO:
		_concluir()


func _ao_sair(_id: int) -> void:
	if ativo:
		cancelar()


func _desconectar() -> void:
	if _existe(_i):
		var inf = _i.p
		var cb := _ao_sair.bind(inf.get_instance_id())
		if inf.tree_exiting.is_connected(cb):
			inf.tree_exiting.disconnect(cb)
	if _mapa_id != 0:
		var mapa = instance_from_id(_mapa_id)
		if mapa != null:
			var cb_mapa := _ao_sair.bind(_mapa_id)
			if mapa.tree_exiting.is_connected(cb_mapa):
				mapa.tree_exiting.disconnect(cb_mapa)


func _restaurar(r: Dictionary, manter_direcao: bool, manter_pose := false) -> void:
	if not _existe(r):
		return
	var p: Personagem = r.p
	var sk = r.sk
	if is_instance_valid(sk) and not manter_pose:
		_aplicar(sk, r.base)
	if is_instance_valid(p.modelo):
		var angulo: float = p.modelo.rotation.y
		p.modelo.transform = r.modelo
		if manter_direcao:
			p.modelo.rotation.y = angulo
	for item in r.margens:
		if is_instance_valid(item[0]) and not manter_pose:
			item[0].extra_cull_margin = item[1]
	if not manter_pose:
		p.terminar_animacao_especial()


func _limpar_lamina() -> void:
	if is_instance_valid(_lamina):
		_lamina.visible = false
		_lamina.queue_free()
	_lamina = null


func cancelar() -> void:
	if not ativo:
		return
	ativo = false
	_desconectar()
	_limpar_lamina()
	var mesmo := _mesmo_mapa()
	if _existe(_p):
		_restaurar(_p, mesmo)
		if mesmo and _p.p.is_inside_tree():
			if not _livre(_p.p.global_position):
				_p.p.global_position = _inicio_jogador
	if _existe(_i):
		var inf = _i.p
		_restaurar(_i, true)
		if inf.is_inside_tree() and not inf.is_queued_for_deletion() and bool(inf.get("vivo")):
			inf.global_position = _i.pos
			inf.modelo.rotation = (_i.modelo as Transform3D).basis.get_euler()
			if mesmo:
				inf.alertar()
	_p = {}
	_i = {}


func _concluir() -> void:
	ativo = false
	_desconectar()
	_limpar_lamina()
	_restaurar(_p, true)
	if _existe(_i):
		var inf = _i.p
		inf.vivo = false
		inf.parar()
		inf.set_meta("decorativo", true)
		_corpos.append({
			"r": _i,
			"tempo": 0.0,
			"mapa": _mapa_id,
			"pos": inf.global_position,
		})
	var era_bandido: bool = _existe(_i) and bool(_i.p.get("bandido"))
	_p = {}
	_i = {}
	if is_instance_valid(z):
		z.avisar("Bandido eliminado em silêncio." if era_bandido else "Infectado eliminado em silêncio.")
		z._salvar()


func _atualizar_corpos(delta: float) -> void:
	for n in range(_corpos.size() - 1, -1, -1):
		var c: Dictionary = _corpos[n]
		var r: Dictionary = c.r
		if not _existe(r):
			_corpos.remove_at(n)
			continue
		var inf = r.p
		var mapa_atual: int = z.mapa.get_instance_id() if is_instance_valid(z.mapa) else 0
		if not inf.is_inside_tree() or inf.is_queued_for_deletion() or mapa_atual != int(c.mapa):
			if not inf.is_queued_for_deletion():
				inf.queue_free()
			_corpos.remove_at(n)
			continue
		c.tempo = float(c.tempo) + delta
		var f := _s(0.35, 1.15, float(c.tempo))
		if f > 0.0 and not c.has("materiais"):
			c["materiais"] = _preparar_dissolucao(inf)
		if c.has("materiais"):
			for mat in c.materiais:
				mat.set_shader_parameter("desaparecer", f)
		var sombra := inf.modelo.get_node_or_null("SombraDeContato") as Node3D
		if sombra:
			sombra.visible = f < 0.5
		if float(c.tempo) >= 1.15:
			inf.eliminar()
			_corpos.remove_at(n)


func _preparar_dissolucao(inf: Personagem) -> Array:
	var resultado: Array = []
	var vistos := {}
	for m in inf.modelo.find_children("*", "MeshInstance3D", true, false):
		var malha := m as MeshInstance3D
		if malha.mesh == null:
			continue
		for n in malha.mesh.get_surface_count():
			var mat = malha.get_surface_override_material(n)
			while mat is ShaderMaterial and not vistos.has(mat.get_instance_id()):
				vistos[mat.get_instance_id()] = true
				var codigo: String = mat.shader.code
				codigo = codigo.replace("void vertex() {", "uniform float desaparecer = 0.0;\nvarying vec3 pos_dissolver;\nvoid vertex() {\n\tpos_dissolver = VERTEX;")
				codigo = codigo.replace("void fragment() {", "void fragment() {\n\tif (desaparecer > 0.0) {\n\t\tfloat ruido = fract(sin(dot(floor(pos_dissolver * 65.0), vec3(12.9898, 78.233, 37.719))) * 43758.5453);\n\t\tif (ruido < desaparecer) { discard; }\n\t}")
				var shader := Shader.new()
				shader.code = codigo
				mat.shader = shader
				resultado.append(mat)
				mat = mat.next_pass
	return resultado


func _exit_tree() -> void:
	cancelar()
	for c in _corpos:
		var r: Dictionary = c.r
		if _existe(r) and not r.p.is_queued_for_deletion():
			r.p.queue_free()
	_corpos.clear()
