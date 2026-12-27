@tool
extends Personagem
## Lia acompanha o jogador. Com confiança alta, ela avisa sobre infectados próximos.

var _recalcular := 0.0
var _aviso := 0.0


func atualizar(dt: float) -> void:
	var jogador: Personagem = zona.jogador
	var dist := position.distance_to(jogador.position)
	_recalcular -= dt
	if dist > 1.35:
		if _recalcular <= 0.0:
			_recalcular = 0.3
			ir_para(jogador.position)
		seguir(dt, 4.2 if dist > 3.0 else 3.3)
	else:
		parar()

	_aviso -= dt
	if GameState.confianca >= 3 and _aviso <= 0.0:
		for z in zona.infectados.get_children():
			if z.vivo and z.alerta > 0.35 and z.position.distance_to(jogador.position) < 6.0:
				zona.avisar("Lia: Cuidado! Um infectado ouviu a gente.")
				_aviso = 12.0
				break
