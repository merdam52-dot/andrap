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


func passar_dialogo(limite := 200) -> void:
	var passos := 0
	while j.dialogo.visible and passos < limite:
		passos += 1
		if j.dialogo.em_gibi:
			j.dialogo.gibi._fim_virada()
		if j.dialogo.opcoes.is_empty():
			j.dialogo.avancar()
		else:
			j.dialogo.escolher(j.dialogo.opcoes[0])
		await esperar(0.02)
	await esperar(0.05)


func _rodar() -> void:
	seed(7)
	j = load("res://prototipo_3p/Teste3P.tscn").instantiate()
	j.set_meta("teste", true)
	root.add_child(j)
	current_scene = j
	await esperar(0.3)
	var h = j.historia

	ok(j.arma == "" and j.infectados.get_child_count() == 0, "começa desarmado e sem infectados")
	var p0: Vector3 = j.jogador.position
	j.entrada_teste = Vector2(0, 1)
	await esperar(1.0)
	j.entrada_teste = Vector2.ZERO
	ok(j.jogador.position.z < p0.z - 1.0, "andar para frente")

	j.mostrar("hq-abertura")
	await esperar(0.1)
	ok(j.dialogo.em_gibi and j.dialogo.gibi._foto.texture != null, "abertura em quadrinhos")
	await passar_dialogo()
	ok(h.etapa == "ataque" and j.infectados.get_child_count() == 5, "ataque traz cinco infectados")
	await esperar(3.0)
	ok(j._cena_atual == "hq-ataque", "ataque vira quadrinhos")
	await passar_dialogo()
	ok(h.etapa == "chegar" and j.mapa.porta_loja.visible and not j.helena.visible, "Helena entra e fecha a porta")
	ok(not j.mapa.livre(Vector3(2.0, 0, -9.5), 0.3), "porta fechada bloqueia")

	j.jogador.position = Vector3(-4.2, 0, 3.6)
	j.interagir()
	ok(h._garrafa_na_mao, "pega a garrafa")
	for inf in j.infectados.get_children():
		inf.distrair(Vector3(2.0, 0, 2.0))
	await esperar(4.5)
	var longe := true
	for inf in j.infectados.get_children():
		if inf.position.z < -6.0:
			longe = false
	ok(longe, "infectados seguem o barulho")
	for inf in j.infectados.get_children():
		inf.position = Vector3(-15.0 + inf.get_index() * 1.5, 0, 12.0)
		inf.parar()
	j.jogador.position = Vector3(2.0, 0, -8.6)
	ok(h.acao_texto() == "[E]  Bater na porta", "aviso da porta")
	j.interagir()
	await esperar(0.1)
	ok(j._cena_atual == "porta" and j.dialogo.em_balao, "conversa na porta usa balão")
	await passar_dialogo()
	ok(h.etapa == "curativo" and j.mapa.livre(Vector3(2.0, 0, -9.5), 0.3), "ferimento decidido e porta aberta")
	j.jogador.position = j.helena.position + Vector3(0.8, 0, 0.8)
	j.interagir()
	await esperar(0.1)
	await passar_dialogo()
	ok(h.etapa == "chave" and j.mapa.chave_casinha.visible, "Helena fala da chave")

	j.jogador.position = Vector3(5.6, 0, -16.0)
	j.interagir()
	ok(h.tem("chave"), "pega a chave")
	ok(not j.mapa.livre(Vector3(-14.5, 0, -9.0), 0.3), "casinha trancada bloqueia")
	j.jogador.position = Vector3(-14.5, 0, -8.0)
	j.interagir()
	ok(h.etapa == "coletar" and j.mapa.livre(Vector3(-14.5, 0, -9.0), 0.3), "casinha abre com a chave")
	j.jogador.position = Vector3(-14.5, 0, -10.0)
	for i in 3:
		j.interagir()
	ok(h.tem("cobertores") and h.tem("papelao") and j.pente == 2 and j.marcas.has("faca"), "itens, pistola e faca")
	await esperar(1.4)
	ok(h.bandidos.size() == 2 and j._cena_atual == "hq-bandidos", "bandidos aparecem em quadrinhos")
	await passar_dialogo()
	ok(not j.dialogo.visible, "confronto resolvido: " + h.etapa)
	j.jogador.position = j.helena.position + Vector3(0.6, 0, 0.6)
	j.interagir()
	await esperar(0.1)
	await passar_dialogo()
	ok(h.etapa == "reparo" and h.reparo.visible, "reparo do rádio abre")
	var r = h.reparo
	r._escolher(0)
	r._soldar(3)
	ok(not r._soldados[0], "terminal errado não solda")
	for i in 3:
		r._escolher(i)
		r._soldar(r.FIOS[i]["terminal"])
	ok(r._fase_capacitor, "três fios soldados")
	r._trocar(0)
	ok(h.etapa == "reparo", "capacitor bom não é trocado")
	r._trocar(1)
	await esperar(0.1)
	ok(j._cena_atual == "hq-final", "rádio consertado traz a mensagem")
	await passar_dialogo()
	ok(h.etapa == "fim", "história termina na farmácia")

	j.reiniciar()
	await esperar(0.5)
	j = current_scene
	j.set_meta("teste", true)
	ok(j.primeira_pessoa, "começa em primeira pessoa")
	j.alternar_camera()
	ok(not j.primeira_pessoa and not j.isometrico, "Tab vai para terceira pessoa")
	j.alternar_camera()
	await esperar(0.1)
	ok(j.camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "câmera isométrica")
	j.alternar_camera()
	ok(j.primeira_pessoa and j.camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "volta à primeira pessoa")
	j.fase = j.Fase.EXPLORAR
	j.receber_ataque()
	ok(j.sangrando and j.vida == 80.0, "dano e sangramento")
	j.bandagens = 1
	j.tratar()
	ok(not j.sangrando, "bandagem")
	print("falhas: ", falhas)
	quit(1 if falhas else 0)
