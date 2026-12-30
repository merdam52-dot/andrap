extends SceneTree
## Verificação automática: godot --headless --path presa -s res://prototipo_3p/testes/teste_logica.gd

var j
var falhas := 0


func _initialize() -> void:
	_rodar.call_deferred()


func ok(c: bool, nome: String) -> void:
	print(("OK    " if c else "FALHA ") + nome)
	if not c:
		falhas += 1


func esperar(s: float) -> void:
	await create_timer(s).timeout


func mirar(alvo: Vector3) -> void:
	for i in 6:
		var d: Vector3 = alvo - j.camera.global_position
		j.guinada = atan2(-d.x, -d.z)
		j.arfagem = atan2(d.y, Vector2(d.x, d.z).length())
		j._atualizar_camera(1.0)


func _rodar() -> void:
	Engine.time_scale = 1.0
	j = load("res://prototipo_3p/Teste3P.tscn").instantiate()
	j.set_meta("teste", true)
	root.add_child(j)
	current_scene = j
	await esperar(0.3)
	var a = j.infectados.get_child(0)
	var b = j.infectados.get_child(1)

	var p0: Vector3 = j.jogador.position
	j.entrada_teste = Vector2(0, 1)
	await esperar(1.0)
	j.entrada_teste = Vector2.ZERO
	ok(j.jogador.position.z < p0.z - 1.0, "andar para frente")
	ok(j.jogador._animacao == "Walk", "animação de andar")

	j.jogador.position = Vector3(0.8, 0, -3.2)
	j.jogador.furtivo = true
	await esperar(0.3)
	ok(a.alerta == 0.0, "aproximação silenciosa")
	j.usar_faca()
	ok(j.faca.ativo, "ataque furtivo inicia")
	await esperar(2.3)
	ok(not a.vivo and not j.faca.ativo and not j.jogador.animacao_especial, "ataque furtivo conclui")

	j.jogador.furtivo = false
	j.equipar("pistola")
	b.position = Vector3(9.5, 0, 1.0)
	b.parar()
	b._espera = 10.0
	j.jogador.position = Vector3(9.5, 0, 6.0)
	j._foco = j.jogador.position
	j.mirando = true
	await esperar(0.4)
	mirar(b.position + b.frente() * 0.08 + Vector3(0, 1.3, 0))
	j._atualizar_mira()
	ok(j.mira_no_alvo, "mira sobre o infectado")
	j.atirar()
	ok(j.pente == 3, "tiro gasta munição")
	ok(b.vida < 100.0, "tiro acerta")
	await esperar(0.5)
	mirar(b.position + b.frente() * 0.08 + Vector3(0, 1.62, 0))
	j.atirar()
	ok(not b.vivo, "infectado abatido")
	j.recarregar()
	await esperar(1.7)
	ok(j.pente == 5 and j.reserva == 0, "recarga")

	j.receber_ataque()
	ok(j.sangrando and j.vida == 80.0, "dano e sangramento")
	j.tratar()
	ok(not j.sangrando, "bandagem")

	j.jogador.position = Vector3(-10.0, 0, -1.6)
	j.interagir()
	ok(j.reserva == 4, "pegar munição")
	ok(j.calcular_caminho(Vector3(-5, 0, 0), Vector3(-2, 0, 0)).size() > 1, "caminho contorna a bomba")

	ok(j.primeira_pessoa, "começa em primeira pessoa")
	j.alternar_camera()
	ok(not j.primeira_pessoa and not j.isometrico, "Tab vai para terceira pessoa")
	j.alternar_camera()
	await esperar(0.1)
	ok(j.camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "câmera isométrica")
	j.alternar_camera()
	ok(j.primeira_pessoa and j.camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "volta à primeira pessoa")
	j.pausar(true)
	ok(j.fase == j.Fase.PAUSA, "pausa")
	j.pausar(false)
	j.reiniciar()
	await esperar(0.5)
	j = current_scene
	j.set_meta("teste", true)
	j.pausar(false)
	ok(j.vida == 100.0 and j.pente == 4, "reinício")
	var c = j.infectados.get_child(0)
	j.jogador.position = Vector3(-5.5, 0, 0.0)
	c.position = Vector3(-1.5, 0, 0.0)
	c.alertar()
	await esperar(6.0)
	ok(j.vida < 100.0, "infectado contorna obstáculo e ataca")
	print("falhas: ", falhas)
	quit(1 if falhas else 0)
