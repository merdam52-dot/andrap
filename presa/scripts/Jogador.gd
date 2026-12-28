@tool
extends Personagem
## O sobrevivente controlado pelo jogador.
## Andar normalmente faz barulho; o modo furtivo é mais lento e silencioso.

@export var velocidade := 3.6
@export var velocidade_furtiva := 2.0

var ruido := 0.0
var furtivo := false


func atualizar(dt: float, direcao_teclado: Vector3) -> void:
	var v := velocidade_furtiva if furtivo else velocidade
	var andou := 0.0
	if direcao_teclado.length() > 0.01:
		caminho = PackedVector3Array()
		var dir := direcao_teclado.normalized()
		var proxima := position + dir * v * dt
		if zona.livre(proxima):
			andou = position.distance_to(proxima)
			position = proxima
		virar(dir, dt)
		movendo = andou > 0.0
	else:
		andou = seguir(dt, v)

	velocidade_real = andou / dt if dt > 0.0 else 0.0
	if andou > 0.0001:
		var alvo_ruido := 0.12 if furtivo else 0.85
		ruido = move_toward(ruido, alvo_ruido, dt * 0.65)
	else:
		ruido = move_toward(ruido, 0.0, dt * 0.4)
