extends "res://scripts/Infectado.gd"
## Infectado do teste em terceira pessoa: enxerga à frente e escuta passos e tiros.

var vida := 100.0
var rota: Array[Vector3] = []
var olhar := Vector3.FORWARD
var _indice := 0
var _perseguindo := false
var _sem_ver := 0.0
var _gemido := 3.0
var _atordoado := 0.0
var _golpe := -1.0
var _materiais: Array[ShaderMaterial] = []
var _flash := 0.0


func _ready() -> void:
	super._ready()
	_materiais = preload("res://prototipo_3p/scripts/Visual3P.gd").aplicar(self, 0.1)
	_sinal.pixel_size = 0.005
	_sinal.position.y = 2.1
	_espera = 2.0
	_gemido = randf_range(2.0, 6.0)
	modelo.rotation.y = atan2(olhar.x, olhar.z)


func frente() -> Vector3:
	return modelo.global_transform.basis.z


func alertar() -> void:
	if animacao_especial or not vivo:
		return
	alerta = 1.0
	_perseguindo = true
	_sem_ver = 0.0
	_recalcular = 0.0
	_ultimo_visto = zona.jogador.position


func ouvir(local: Vector3) -> void:
	if animacao_especial or not vivo:
		return
	if local.distance_to(position) < 40.0:
		alertar()
		_ultimo_visto = local


func ferir(dano: float, direcao: Vector3) -> void:
	if not vivo:
		return
	vida -= dano
	_flash = 1.0
	if vida <= 0.0:
		_sinal.visible = false
		zona.audio.tocar_em(self, "infectado-morte", 2.0)
		for m in _materiais:
			m.set_shader_parameter("ferido", 0.0)
		zona.faca.derrubar(self, direcao)
		return
	zona.audio.tocar_em(self, "infectado-atingido", 2.0)
	_atordoado = 0.45
	_golpe = -1.0
	alertar()


func atualizar(dt: float) -> void:
	if not vivo or animacao_especial:
		return
	_flash = maxf(0.0, _flash - dt * 5.0)
	for m in _materiais:
		m.set_shader_parameter("ferido", _flash * 0.5)

	var j = zona.jogador
	var d: Vector3 = j.position - position
	d.y = 0
	var dist := d.length()
	var dir := d / maxf(dist, 0.001)
	var ve_livre: bool = zona.mapa.linha_livre(position, j.position, 1.4)

	_gemido -= dt
	if _gemido <= 0.0:
		_gemido = randf_range(3.0, 5.0) if _perseguindo else randf_range(5.0, 10.0)
		zona.audio.tocar_em(self, "gemido", 3.0)

	if _atordoado > 0.0:
		_atordoado -= dt
		movendo = false
		return

	# Barulho de garrafa: vai até o local e fareja antes de voltar a rondar.
	if _distracao > 0.0 and not _perseguindo:
		_distracao -= dt
		_sinal.visible = true
		_sinal.text = "?"
		if position.distance_to(_local_distracao) > 0.6:
			if _recalcular <= 0.0:
				_recalcular = 0.5
				ir_para(_local_distracao)
			seguir(dt, 1.6)
		else:
			movendo = false
			virar(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized(), dt * 0.05)
		if _distracao <= 0.0:
			_espera = 1.0
		return

	var alcance_visao := 6.0 if j.furtivo else 10.0
	var vendo: bool = ve_livre and dist < alcance_visao and frente().dot(dir) > 0.35
	var ouvindo: bool = dist < zona.raio_ruido()
	if not _perseguindo:
		if vendo or ouvindo or dist < 0.7:
			var ganho := 1.2 if dist > 5.0 else 2.5
			alerta = minf(1.0, alerta + dt * ganho)
			if alerta > 0.3:
				virar(dir, dt * 0.15)
			if alerta >= 1.0 or (vendo and dist < 2.5):
				alertar()
		else:
			alerta = maxf(0.0, alerta - dt * 0.3)

	_sinal.visible = alerta > 0.3
	_sinal.text = "!" if _perseguindo else "?"
	_sinal.modulate = Color("ef6b40") if _perseguindo else Color("e0c070")
	_recarga_ataque -= dt
	_recalcular -= dt

	if _golpe >= 0.0:
		_golpe -= dt
		movendo = false
		virar(dir, dt * 0.5)
		if _golpe < 0.0 and dist < 1.6:
			zona.receber_ataque()
		return

	if _perseguindo:
		if ve_livre or ouvindo:
			_ultimo_visto = j.position
			_sem_ver = 0.0
		else:
			_sem_ver += dt
		if _sem_ver > 8.0:
			_perseguindo = false
			alerta = 0.0
			parar()
			_espera = 2.0
			return
		if dist < 1.15:
			movendo = false
			virar(dir, dt)
			if _recarga_ataque <= 0.0:
				_recarga_ataque = 1.6
				_golpe = 0.45
				_animacao = "Attack"
				animador.speed_scale = 1.0
				animador.play("Attack", 0.1)
				zona.audio.tocar_em(self, "infectado-ataque", 2.0)
			return
		if _recalcular <= 0.0:
			_recalcular = 0.4
			ir_para(_ultimo_visto)
		seguir(dt, 2.5)
		return

	if alerta > 0.3:
		movendo = false
		return
	if rota.is_empty():
		movendo = false
		virar(olhar, dt * 0.08)
		return
	if caminho.is_empty():
		movendo = false
		_espera -= dt
		if _espera <= 0.0:
			_indice = (_indice + 1) % rota.size()
			ir_para(rota[_indice])
			_espera = randf_range(3.0, 5.0)
		return
	seguir(dt, 0.8)
