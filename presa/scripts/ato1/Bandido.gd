extends "res://scripts/Infectado.gd"
## Saqueador armado. A linha vermelha avisa antes de cada disparo.
## Usa o modelo próprio do bandido, criado no Blender.

const ALCANCE := 8.5
const TEMPO_MIRA := 1.25

var mirando := false
var tempo_mira := 0.0
var ponto_mira := Vector3.ZERO
var disparos := 0
var acertos := 0
var negociando := false
var _espera_tiro := 0.0
var _memoria := 0.0
var _voltando := false


func _init() -> void:
	bandido = true
	aparencia = "rafa"
	nome = "Bandido"


func _ready() -> void:
	super._ready()
	for m in _materiais_personagem:
		m.set_shader_parameter("trocar_casaco", 0.0)
		m.set_shader_parameter("cor_cabelo", Color("30251f"))
		m.set_shader_parameter("trocar_cabelo", 1.0)
	if rotulo:
		rotulo.modulate = Color("ff806b")
	modelo.rotation.y = -PI * 0.5


func alertar() -> void:
	if animacao_especial or not vivo:
		return
	var novo := alerta <= 0.35
	super.alertar()
	_memoria = 4.0
	_voltando = false
	if novo and zona and is_instance_valid(zona.jogador):
		if position.distance_to(zona.jogador.position) < 14.0:
			zona.avisar("Um bandido viu você! Use carros e paredes para se proteger ou atire com a pistola [F].")
			var dialogo = zona.get("dialogo")
			if is_instance_valid(dialogo) and dialogo.has_method("balao_ambiente"):
				dialogo.balao_ambiente("Bandido", "Para aí! Essa área é minha.", 2.5)


func distrair(local: Vector3) -> void:
	if animacao_especial or not vivo:
		return
	# Depois de reconhecer o jogador, o bandido não abandona imediatamente o combate.
	if alerta > 0.35:
		return
	super.distrair(local)
	mirando = false
	tempo_mira = 0.0


func _pode_ver() -> bool:
	var j: Personagem = zona.jogador
	if position.distance_to(j.position) > ALCANCE:
		return false
	return zona._linha_livre(position, j.position)


func _ir(destino: Vector3, dt: float, velocidade: float) -> void:
	# Os bandidos defendem a própria área e não perseguem o jogador pelo mapa todo.
	var limite := destino - casa
	limite.y = 0
	if limite.length() > 6.0:
		destino = casa + limite.normalized() * 6.0
	_recalcular -= dt
	if _recalcular <= 0.0:
		_recalcular = 0.5
		ir_para(zona._posicao_livre(destino))
	seguir(dt, velocidade)


func atualizar(dt: float) -> void:
	if not vivo or zona == null or animacao_especial:
		return
	if negociando:
		parar()
		mirando = false
		tempo_mira = 0.0
		_sinal.visible = false
		return
	var j: Personagem = zona.jogador
	var dist := position.distance_to(j.position)
	_espera_tiro = maxf(0.0, _espera_tiro - dt)
	modelo.visible = dist < zona.raio_visao()
	if rotulo:
		rotulo.visible = modelo.visible

	if _distracao > 0.0:
		_distracao -= dt
		mirando = false
		_sinal.visible = false
		if position.distance_to(_local_distracao) > 0.5:
			_ir(_local_distracao, dt, 1.8)
		else:
			parar()
		if _distracao <= 0.0:
			_voltando = true
			parar()
		return

	var visao := 3.2 if j.furtivo else 6.5
	var ouve: bool = j.ruido > 0.15 and dist < 1.8 + j.ruido * 4.0
	var ve := _pode_ver()
	var silencioso := _aproximacao_silenciosa(j)
	var percebe := not silencioso and ((ve and dist < visao) or ouve)
	if alerta > 0.35 and ve:
		percebe = true

	if percebe:
		if alerta <= 0.35:
			alertar()
		alerta = 1.0
		_memoria = 4.0
		_ultimo_visto = j.position
	elif alerta > 0.35:
		_memoria -= dt

	# Fugir para longe encerra o combate.
	if alerta > 0.35 and (_memoria <= 0.0 or dist > 12.0):
		alerta = 0.0
		mirando = false
		tempo_mira = 0.0
		_voltando = true
		parar()

	_sinal.visible = alerta > 0.35
	if alerta > 0.35:
		if ve:
			parar()
			var dir := j.position - position
			dir.y = 0.0
			virar(dir, dt)
			if _espera_tiro <= 0.0:
				if not mirando:
					mirando = true
					tempo_mira = 0.0
					ponto_mira = j.position
				tempo_mira += dt
				# No fim da mira, a direção fica fixa para permitir que o jogador desvie.
				if tempo_mira < TEMPO_MIRA - 0.30:
					ponto_mira = j.position
				if tempo_mira >= TEMPO_MIRA:
					var frente := modelo.global_transform.basis.z
					frente.y = 0.0
					if dir.length() < 0.01 or frente.normalized().dot(dir.normalized()) > 0.94:
						_disparar()
		else:
			mirando = false
			tempo_mira = 0.0
			if position.distance_to(_ultimo_visto) > 0.7:
				_ir(_ultimo_visto, dt, 1.8)
			else:
				parar()
	else:
		mirando = false
		tempo_mira = 0.0
		if _voltando:
			if position.distance_to(casa) > 0.4:
				_ir(casa, dt, 1.4)
			else:
				_voltando = false
				parar()
		else:
			parar()


func _disparar() -> void:
	mirando = false
	tempo_mira = 0.0
	_espera_tiro = 1.35
	disparos += 1
	var j: Personagem = zona.jogador
	var desvio := j.position - ponto_mira
	desvio.y = 0.0
	var acertou := desvio.length() < 0.85 and _pode_ver()
	# Alguns disparos erram, principalmente quando o jogador está em movimento.
	if acertou:
		var chance := 0.55 if j.movendo else 0.80
		acertou = randf() < chance
	var destino := j.global_position + Vector3(0, 1.15, 0)
	if not acertou:
		var dir := destino - global_position
		dir.y = 0.0
		var lado := Vector3(-dir.z, 0, dir.x).normalized()
		destino = zona.to_global(ponto_mira) + Vector3(0, 1.0, 0) + lado * 1.1
	var d := position.distance_to(j.position)
	zona.audio.tocar("tiro", lerpf(-5.0, -14.0, clampf(d / 14.0, 0.0, 1.0)))
	if zona.combate:
		zona.combate.efeito_tiro(self, destino, Color("ff9a65"))
	for outro in zona.infectados.get_children():
		if outro != self and is_instance_valid(outro) and outro.vivo and not outro.get_meta("decorativo", false):
			if not bool(outro.get("bandido")) and outro.position.distance_to(position) < 9.0:
				outro.alertar()
	if acertou:
		acertos += 1
		zona.receber_tiro(self)


func eliminar() -> void:
	var estava_vivo := vivo
	vivo = false
	mirando = false
	if estava_vivo and zona and is_instance_valid(zona) and has_meta("mundo_id"):
		var id := str(get_meta("mundo_id"))
		if not zona.marcas.has("mortos"):
			zona.marcas["mortos"] = {}
		zona.marcas["mortos"][id] = true
	super.eliminar()
