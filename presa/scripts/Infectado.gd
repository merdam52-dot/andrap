@tool
extends Personagem
## Infectado: vagueia, escuta o ruído do jogador e persegue quem se aproxima.

@export var velocidade_andar := 0.85
@export var velocidade_perseguir := 2.15

var bandido := false
var alerta := 0.0
var casa := Vector3.ZERO
var vivo := true
var _espera := 0.0
var _recalcular := 0.0
var _recarga_ataque := 0.0
var _ultimo_visto := Vector3.ZERO
var _sinal: Label3D
var _distracao := 0.0
var _local_distracao := Vector3.ZERO


func _ready() -> void:
	if not bandido:
		aparencia = "infectado"
	super._ready()
	casa = position
	_sinal = Arte.etiqueta(self, "!", 2.35, "ef8b50")
	_sinal.visible = false


func distrair(local: Vector3) -> void:
	if animacao_especial:
		return
	_distracao = 5.0
	_local_distracao = local
	alerta = 0.0
	_recalcular = 0.0
	ir_para(local)


func alertar() -> void:
	if animacao_especial or not vivo:
		return
	_distracao = 0.0
	alerta = 1.0
	if zona:
		_ultimo_visto = zona.jogador.position


func eliminar() -> void:
	vivo = false
	parar()
	visible = false
	queue_free()


# Quem carrega uma faca e se aproxima em silêncio pelas costas tem tempo para atacar.
func _aproximacao_silenciosa(jogador: Personagem) -> bool:
	if alerta > 0.35 or modelo == null or jogador.ruido > 0.15:
		return false
	var marcas = zona.get("marcas")
	if not marcas is Dictionary or not bool(marcas.get("faca", false)):
		return false
	var delta := jogador.global_position - global_position
	delta.y = 0.0
	if delta.length() < 0.001:
		return false
	var frente := modelo.global_transform.basis.z
	frente.y = 0.0
	return delta.normalized().dot(frente.normalized()) <= -0.25


func atualizar(dt: float) -> void:
	if not vivo or zona == null or animacao_especial:
		return
	var jogador: Personagem = zona.jogador
	var dist := position.distance_to(jogador.position)
	var silencioso := _aproximacao_silenciosa(jogador)
	if _distracao > 0.0:
		_distracao -= dt
		if dist < 1.3 and not silencioso:
			_distracao = 0.0
		else:
			_sinal.visible = false
			if position.distance_to(_local_distracao) > 0.5:
				seguir(dt, velocidade_perseguir)
			else:
				parar()
			modelo.visible = dist < zona.raio_visao()
			if _distracao <= 0.0:
				parar()
				_espera = 0.5
			return
	var alcance_som: float = 1.8 + jogador.ruido * 7.5
	var alcance_visao := 2.0 if jogador.furtivo else 3.0
	if (dist < alcance_visao and not silencioso) or (jogador.ruido > 0.15 and dist < alcance_som):
		alerta = minf(1.0, alerta + dt * 1.8)
		_ultimo_visto = jogador.position
	else:
		alerta = maxf(0.0, alerta - dt * 0.22)

	_recalcular -= dt
	_recarga_ataque -= dt
	_sinal.visible = alerta > 0.35

	if alerta > 0.35:
		if _recalcular <= 0.0:
			_recalcular = 0.35
			ir_para(_ultimo_visto)
		if dist > 0.65:
			seguir(dt, velocidade_perseguir)
		else:
			movendo = false
		if dist < 0.95 and _recarga_ataque <= 0.0:
			_recarga_ataque = 1.2
			if animador and animador.has_animation("Attack"):
				_animacao = "Attack"
				animador.speed_scale = 1.0
				animador.play("Attack", 0.1)
			zona.receber_ataque()
	else:
		_espera -= dt
		if caminho.is_empty() and _espera <= 0.0:
			_espera = randf_range(1.5, 3.5)
			var destino := casa + Vector3(randf_range(-2.2, 2.2), 0, randf_range(-2.2, 2.2))
			ir_para(destino)
		seguir(dt, velocidade_andar)

	# Fora do campo de visão, só os infectados em alerta deixam um sinal.
	var visivel: bool = dist < zona.raio_visao()
	modelo.visible = visivel
	if not visivel and alerta > 0.35:
		_sinal.visible = true
