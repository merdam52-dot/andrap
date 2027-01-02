extends Node3D
## Cena separada: o protagonista e a Helena, adultos, se aproximam, se abraçam e se beijam.
## Fica fora da história jogável. Esc volta ao posto.

const Visual := preload("res://prototipo_3p/scripts/Visual3P.gd")

var voltar: Callable
var _ele: Personagem
var _ela: Personagem
var _camera: Camera3D
var _legenda: Label
var _tempo := 0.0
var _fase := "chegar"
var _poses := {}
var _abraco := 0.0
var _beijo := 0.0


func _ready() -> void:
	_montar_cenario()
	_ele = _pessoa("sobrevivente", Vector3(-1.7, 0, 0.15), PI * 0.5)
	_ela = _pessoa("helena", Vector3(1.7, 0, -0.15), -PI * 0.5)
	_camera = Camera3D.new()
	_camera.fov = 42.0
	_camera.near = 0.05
	add_child(_camera)
	_camera.current = true
	_camera.position = Vector3(0.15, 1.48, 3.4)
	_camera.look_at(Vector3(0, 1.25, 0))
	var camada := CanvasLayer.new()
	add_child(camada)
	_legenda = Label.new()
	_legenda.text = "Esc volta ao posto"
	_legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legenda.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_legenda.offset_top = -72
	_legenda.offset_bottom = -28
	_legenda.add_theme_font_size_override("font_size", 26)
	_legenda.add_theme_color_override("font_color", Color("f2ebdc"))
	_legenda.add_theme_color_override("font_outline_color", Color.BLACK)
	_legenda.add_theme_constant_override("outline_size", 8)
	camada.add_child(_legenda)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _montar_cenario() -> void:
	var ambiente := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.08, 0.11)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.42, 0.4)
	env.ambient_light_energy = 0.7
	ambiente.environment = env
	add_child(ambiente)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(12, 12)
	chao.mesh = plano
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.15, 0.14)
	mat.roughness = 0.9
	chao.material_override = mat
	add_child(chao)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-42, 35, 0)
	luz.light_energy = 1.15
	luz.light_color = Color(1.0, 0.93, 0.84)
	luz.shadow_enabled = true
	add_child(luz)
	var frente := OmniLight3D.new()
	frente.position = Vector3(0, 2.1, 2.2)
	frente.light_energy = 1.4
	frente.omni_range = 6.0
	frente.light_color = Color(1.0, 0.86, 0.72)
	add_child(frente)


func _pessoa(aparencia: String, pos: Vector3, giro: float) -> Personagem:
	var p := Personagem.new()
	p.aparencia = aparencia
	p.position = pos
	add_child(p)
	p.modelo.rotation.y = giro
	Visual.aplicar(p, 0.12)
	if p.rotulo:
		p.rotulo.visible = false
	return p


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if voltar.is_valid():
			voltar.call()


func _process(dt: float) -> void:
	_tempo += dt
	match _fase:
		"chegar":
			_andar(_ele, Vector3(-0.22, 0, 0.03), dt)
			_andar(_ela, Vector3(0.22, 0, -0.03), dt)
			if _ele.position.distance_to(_ela.position) < 0.52:
				_parar_em_pe(_ele)
				_parar_em_pe(_ela)
				_fase = "pose"
				_tempo = 0.0
		"pose":
			if _tempo > 0.2:
				_guardar(_ele)
				_guardar(_ela)
				_fase = "abraco"
				_tempo = 0.0
		"abraco":
			_abraco = move_toward(_abraco, 1.0, dt * 0.7)
			_posar()
			if _abraco >= 1.0 and _tempo > 2.2:
				_fase = "beijo"
				_tempo = 0.0
		"beijo":
			_abraco = 1.0
			_beijo = move_toward(_beijo, 1.0, dt * 0.55)
			var perto := _ele.position.distance_to(_ela.position)
			if perto > 0.40:
				var passo := minf(perto - 0.40, 0.25 * dt)
				var dir := (_ela.position - _ele.position).normalized()
				_ele.position += dir * passo * 0.5
				_ela.position -= dir * passo * 0.5
			_posar()
	var meio := (_ele.position + _ela.position) * 0.5
	var perto_beijo := _beijo
	_camera.position = meio + Vector3(0.05, 1.52, lerpf(2.7, 1.85, perto_beijo))
	_camera.look_at(meio + Vector3(0, lerpf(1.35, 1.48, perto_beijo), 0))


func _andar(p: Personagem, alvo: Vector3, dt: float) -> void:
	var d := alvo - p.position
	d.y = 0.0
	if d.length() < 0.02:
		p.movendo = false
		p.velocidade_real = 0.0
		return
	var passo := minf(d.length(), 1.15 * dt)
	p.position += d.normalized() * passo
	p.movendo = true
	p.velocidade_real = 1.15
	p.modelo.rotation.y = lerp_angle(p.modelo.rotation.y, atan2(d.x, d.z), 1.0 - exp(-8.0 * dt))


func _parar_em_pe(p: Personagem) -> void:
	p.movendo = false
	p.velocidade_real = 0.0
	if p.animador:
		p.animador.active = true
		p.animador.play("Idle", 0.15)
		p.animador.seek(0.2, true)
	p.iniciar_animacao_especial()
	var olhar: Vector3 = (_ela.position if p == _ele else _ele.position) - p.position
	p.modelo.rotation.y = atan2(olhar.x, olhar.z)


func _guardar(p: Personagem) -> void:
	var sk := _esqueleto(p)
	var pose := []
	for b in sk.get_bone_count():
		pose.append([sk.get_bone_pose_position(b), sk.get_bone_pose_rotation(b)])
	_poses[p] = pose


func _esqueleto(p: Personagem) -> Skeleton3D:
	return p.find_children("*", "Skeleton3D", true, false)[0]


func _posar() -> void:
	_restaurar(_ele)
	_restaurar(_ela)
	_abracar(_ele, _ela, 1.0)
	_abracar(_ela, _ele, -1.0)
	if _beijo > 0.0:
		_beijar(_ele, _ela)
		_beijar(_ela, _ele)


func _restaurar(p: Personagem) -> void:
	var sk := _esqueleto(p)
	var pose: Array = _poses[p]
	for b in pose.size():
		sk.set_bone_pose_position(b, pose[b][0])
		sk.set_bone_pose_rotation(b, pose[b][1])


func _abracar(p: Personagem, outro: Personagem, lado: float) -> void:
	var base: Basis = p.modelo.global_transform.basis
	var peso := _abraco
	_girar(p, "spine03", base.x.normalized(), 0.12 * peso)
	_girar(p, "spine01", base.x.normalized(), 0.08 * peso)
	var costas := outro.global_position - outro.modelo.global_transform.basis.z * 0.05 + Vector3(0, 1.20, 0)
	var eixo: Vector3 = outro.modelo.global_transform.basis.x
	_braco(p, "L", costas + eixo * 0.16, base.x * 0.8 + Vector3.UP * 0.2, peso)
	_braco(p, "R", costas - eixo * 0.16, -base.x * 0.8 + Vector3.UP * 0.2, peso)


func _beijar(p: Personagem, outro: Personagem) -> void:
	var minha := _osso(p, "head")
	var dela := _osso(outro, "head")
	var para := dela - minha
	if para.length() < 0.001:
		return
	var base: Basis = p.modelo.global_transform.basis
	var inclinacao := 0.22 if minha.y > dela.y else -0.18
	_girar(p, "neck01", base.x.normalized(), inclinacao * 0.6 * _beijo)
	_girar(p, "head", base.x.normalized(), inclinacao * _beijo)
	# Vira o rosto para o outro, para o beijo aparecer de perfil.
	var frente: Vector3 = base.z
	frente.y = 0.0
	var desejo := Vector3(para.x, 0.0, para.z)
	if frente.length() > 0.01 and desejo.length() > 0.01:
		var ang := frente.normalized().signed_angle_to(desejo.normalized(), Vector3.UP)
		_girar(p, "head", Vector3.UP, clampf(ang, -0.7, 0.7) * _beijo)


func _osso(p: Personagem, nome: String) -> Vector3:
	var sk := _esqueleto(p)
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(nome)).origin


func _girar(p: Personagem, nome: String, eixo: Vector3, angulo: float) -> void:
	if absf(angulo) < 0.0001 or eixo.length() < 0.001:
		return
	var sk := _esqueleto(p)
	var b := sk.find_bone(nome)
	if b < 0:
		return
	var q := Quaternion(eixo.normalized(), angulo)
	var sb := sk.global_basis.orthonormalized().get_rotation_quaternion()
	var local_q := sb.inverse() * q * sb
	var atual := sk.get_bone_global_pose(b).basis.orthonormalized().get_rotation_quaternion()
	_set_q(sk, b, local_q * atual)


func _set_q(sk: Skeleton3D, b: int, q: Quaternion) -> void:
	var pai := sk.get_bone_parent(b)
	if pai >= 0:
		var pq := sk.get_bone_global_pose(pai).basis.orthonormalized().get_rotation_quaternion()
		sk.set_bone_pose_rotation(b, (pq.inverse() * q).normalized())
	else:
		sk.set_bone_pose_rotation(b, q.normalized())


func _braco(p: Personagem, lado: String, destino: Vector3, polo: Vector3, peso: float) -> void:
	_ik(p, "upperarm01." + lado, "lowerarm01." + lado, "wrist." + lado, destino, polo, peso)


func _ik(p: Personagem, a_nome: String, b_nome: String, c_nome: String, destino: Vector3, polo: Vector3, peso: float) -> void:
	if peso <= 0.001:
		return
	var a := _osso(p, a_nome)
	var b := _osso(p, b_nome)
	var c := _osso(p, c_nome)
	var t := c.lerp(destino, clampf(peso, 0.0, 1.0))
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(c)
	if t.distance_to(a) < 0.0001:
		return
	var direcao := (t - a).normalized()
	var d := clampf(a.distance_to(t), absf(l1 - l2) + 0.002, l1 + l2 - 0.002)
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, l1 * l1 - x * x))
	var perpendicular := polo - direcao * polo.dot(direcao)
	if perpendicular.length_squared() < 0.00001:
		perpendicular = direcao.cross(Vector3.FORWARD)
	perpendicular = perpendicular.normalized()
	var cotovelo := a + direcao * x + perpendicular * h
	var fim := a + direcao * d
	_girar(p, a_nome, (b - a).cross(cotovelo - a), (b - a).angle_to(cotovelo - a))
	b = _osso(p, b_nome)
	c = _osso(p, c_nome)
	_girar(p, b_nome, (c - b).cross(fim - b), (c - b).angle_to(fim - b))
