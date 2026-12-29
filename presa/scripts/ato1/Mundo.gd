extends Node
## Mundo externo contínuo. Os interiores são submundos ligados a portas deste mapa.

const Sombrios = preload("res://assets/visual/sombrios/integracao/AssetsSombrios.gd")
const INICIO := Vector3(-29.0, 0, 2.0)
const PASSO_CAIXA := 1.5
const CAIXA_INICIAL := Vector3(-9.0, 0, 4.0)
const CAIXA_ALVO := Vector3(-6.0, 0, 1.0)

var z: Node3D
var caixa: Node3D
var corda: Node3D
var portao_cidade: Node3D
var portao_posto: Node3D
var barreiras_rio: Node3D
var grandes: Array[MeshInstance3D] = []
var _recarga_caixa := 0.0
var _grito := 0.0
var _alarme := 0.0
var regiao := ""
var _contador := 0


func ato2() -> bool:
	var e := str(z.etapa)
	return e.begins_with("ato2") or e.begins_with("ato3")


func ato3() -> bool:
	return str(z.etapa).begins_with("ato3")


func externo() -> bool:
	return str(z.etapa) in ["cidade", "estrada", "ato2-ponte", "ato3-mapa"]


func submundo() -> bool:
	return str(z.etapa) in ["farmacia", "casa", "ato3-estacao"]


func feito(chave: String) -> bool:
	return bool(z.marcas.get(chave, false))


func regiao_em(p: Vector3) -> String:
	if p.x < -13.0:
		return "cidade"
	if p.x < 5.0:
		return "canal"
	if p.x < 21.0:
		return "posto"
	if p.x < 44.0:
		return "ponte"
	return "estacao"


func nome_regiao(r: String) -> String:
	return str({"cidade": "Cidade abandonada", "canal": "Estrada do canal", "posto": "Posto da estrada velha", "ponte": "Ponte e clínica", "estacao": "Estação de trem"}.get(r, ""))


func livre(p: Vector3) -> bool:
	if submundo():
		if absf(p.x) > 7.0 or absf(p.z) > 5.5:
			return false
	else:
		var limite_leste := 64.0 if ato3() else 44.0
		if p.x < -34.0 or p.x > limite_leste or absf(p.z) > 11.0:
			return false
		if p.x > 43.65 and p.x < 44.35:
			if not ato3() or absf(p.z) > 2.0:
				return false
		if p.x > -2.5 and p.x < 0.5:
			if not feito("mundo_corda") or absf(p.z + 1.0) > 0.85:
				return false
		if p.x > 29.5 and p.x < 33.5:
			if not z.enigmas.resolvido("ponte"):
				return false
			if absf(p.z + 3.0) > 1.25 and absf(p.z - 5.0) > 0.85:
				return false
		if p.x > -13.35 and p.x < -12.65:
			if not z.enigmas.resolvido("cidade") or absf(p.z) > 1.6:
				return false
		if p.x > 4.65 and p.x < 5.35:
			if not feito("mundo_posto") or absf(p.z) > 1.6:
				return false
		if p.x > 20.65 and p.x < 21.35:
			if not ato2() or absf(p.z) > 2.0:
				return false
	for r in z.obstaculos:
		if r.grow(0.28).has_point(Vector2(p.x, p.z)):
			return false
	return true


func criar() -> void:
	z._limpar_mapa()
	grandes.clear()
	_contador = 0
	regiao = ""
	var manha := ato2()
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("18202a") if manha else Color("080c12")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a0a5ae") if manha else Color("7183a3")
	env.ambient_light_energy = 0.65 if manha else 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	z.mapa.add_child(we)
	z._ambiente = env
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52, -35, 0)
	sol.light_color = Color("ffe0b5") if manha else Color("8fa8cc")
	sol.light_energy = 0.85 if manha else 0.65
	sol.shadow_enabled = true
	z.mapa.add_child(sol)
	z._sol = sol

	var chao := MeshInstance3D.new()
	chao.name = "ChaoDoMundo"
	var plano := PlaneMesh.new()
	plano.size = Vector2(130, 70)
	chao.mesh = plano
	chao.position = Vector3(5, 0, 0)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/mundo.gdshader")
	mat.set_shader_parameter("manha", 1.0 if manha else 0.0)
	chao.material_override = mat
	z.mapa.add_child(chao)

	_decorar()
	_criar_barreiras()

	if ato3():
		z.jogador.position = Vector3(38.5, 0, 0.5)
		z._companheira(Vector3(37.6, 0, 1.6))
	elif manha:
		z.jogador.position = Vector3(16.0, 0, 1.0)
		z._companheira(Vector3(15.0, 0, 2.0))
	elif z.etapa == "estrada":
		z.jogador.position = Vector3(8.0, 0, 1.0)
	else:
		z.jogador.position = INICIO
	var salvo = z.marcas.get("mundo_pos", [])
	if z.mundo_restaurar and salvo is Array and salvo.size() == 2:
		z.jogador.position = Vector3(float(salvo[0]), 0, float(salvo[1]))
	z.mundo_restaurar = false

	_criar_conteudo()
	z.jogador.position = z._posicao_livre(z.jogador.position)
	z.jogador.parar()
	z.camera.fixa = false
	z.camera.alvo = z.jogador
	z.camera.zoom = 20.0
	z.camera.far = 160.0
	z.camera._atualizar()
	z._criar_grade()
	z.enigmas.preparar_mapa()
	_atualizar_regiao(true)


func _obj(nome: String, pos: Vector3, largura: float, bloqueio: Vector2 = Vector2.ZERO, posto: bool = false) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	z.mapa.add_child(n)
	var s: MeshInstance3D
	if posto:
		s = Arte.ilustracao_posto(n, nome, Vector3.ZERO, largura, 0.9 if ato2() else 0.78)
	else:
		s = Arte.ilustracao(n, nome, Vector3.ZERO, largura, false, 0.85 if ato2() else 0.68)
	if bloqueio != Vector2.ZERO:
		z.obstaculos.append(Rect2(Vector2(pos.x, pos.z) - bloqueio * 0.5, bloqueio))
	if s and (largura >= 4.0 and not posto or nome in ["posto", "oficina", "cobertura", "tenda"]):
		grandes.append(s)
	return n


func _decorar() -> void:
	# Cidade: prédios ilustrados atrás da rua para manter o personagem visível.
	_obj("predio-esquerda", Vector3(-31.5, 0, -9.0), 8.0, Vector2(5.5, 3.0))
	_obj("predio-centro", Vector3(-23.0, 0, -9.2), 10.0, Vector2(7.0, 3.0))
	_obj("predio-direita", Vector3(-16.0, 0, -9.2), 6.5, Vector2(4.5, 3.0))
	_obj("carro", Vector3(-27.0, 0, -1.5), 3.6, Vector2(2.8, 1.5))
	_obj("carro", Vector3(-18.5, 0, 2.8), 3.6, Vector2(2.8, 1.5))
	_obj("carro", Vector3(-32.0, 0, 7.5), 3.6, Vector2(2.8, 1.5))
	_obj("tenda", Vector3(-25.0, 0, 9.0), 0.75, Vector2(3.0, 2.0), true)

	# Canal e acampamento.
	_obj("oficina", Vector3(-8.5, 0, -9.0), 0.9, Vector2(4.5, 2.8), true)
	_obj("tenda", Vector3(-10.0, 0, 9.0), 0.8, Vector2(3.0, 2.0), true)
	_obj("barril", Vector3(-7.5, 0, 2.5), 1.0, Vector2(0.7, 0.7), true)
	_obj("carro", Vector3(2.5, 0, 8.5), 3.6, Vector2(2.8, 1.4))
	_obj("caixote", Vector3(-11.0, 0, -4.5), 1.0, Vector2(0.9, 0.9), true)
	_obj("barril", Vector3(3.0, 0, -8.0), 1.0, Vector2(0.8, 0.8), true)

	# Posto.
	_obj("posto", Vector3(12.0, 0, -8.8), 1.15, Vector2(7.0, 3.0), true)
	_obj("bomba", Vector3(10.0, 0, -3.8), 1.0, Vector2(0.8, 0.8), true)
	_obj("bomba", Vector3(14.0, 0, -3.8), 1.0, Vector2(0.8, 0.8), true)
	_obj("oficina", Vector3(18.5, 0, 8.8), 0.65, Vector2(3.0, 2.0), true)
	_obj("carro", Vector3(9.0, 0, 5.5), 3.6, Vector2(2.8, 1.5))
	_obj("pneu", Vector3(17.5, 0, -2.0), 1.0, Vector2.ZERO, true)
	_obj("barril", Vector3(19.0, 0, -7.5), 1.0, Vector2(0.8, 0.8), true)

	# Ponte e clínica.
	_obj("tenda", Vector3(24.0, 0, -8.5), 0.75, Vector2(3.0, 2.0), true)
	_obj("predio-centro", Vector3(39.0, 0, -9.0), 10.0, Vector2(7.0, 3.0))
	_obj("oficina", Vector3(35.5, 0, 8.8), 0.6, Vector2(2.8, 2.0), true)
	_obj("carro", Vector3(41.5, 0, 3.5), 3.6, Vector2(2.8, 1.5))
	_obj("caixote", Vector3(27.0, 0, -7.0), 1.0, Vector2(0.9, 0.9), true)
	if ato3():
		_obj("predio-direita", Vector3(54.0, 0, -9.0), 8.0, Vector2(6.0, 3.0))
		_obj("oficina", Vector3(50.0, 0, 8.6), 0.7, Vector2(3.0, 2.0), true)
		_obj("carro", Vector3(47.5, 0, 3.2), 3.6, Vector2(2.8, 1.5))
		_obj("caixote", Vector3(52.5, 0, 4.5), 1.0, Vector2(0.9, 0.9), true)
		_obj("barril", Vector3(57.0, 0, -4.0), 1.0, Vector2(0.8, 0.8), true)
		var trilho := Node3D.new()
		trilho.position = Vector3(54.0, 0, 0)
		z.mapa.add_child(trilho)
		Arte.caixa(trilho, Vector3(0, 0.03, -1.1), Vector3(18.0, 0.06, 0.12), "4a4338")
		Arte.caixa(trilho, Vector3(0, 0.03, 1.1), Vector3(18.0, 0.06, 0.12), "4a4338")
		var sino_est := Node3D.new()
		sino_est.position = Vector3(56.2, 0, -5.4)
		z.mapa.add_child(sino_est)
		Arte.caixa(sino_est, Vector3(0, 1.4, 0), Vector3(0.16, 2.8, 0.16), "5c4c38")
		Arte.caixa(sino_est, Vector3(0.4, 2.7, 0), Vector3(0.95, 0.12, 0.12), "5c4c38")
		Arte.peca(sino_est, "cone", Vector3(0.7, 2.2, 0), Vector3(0.34, 0.55, 0.34), "a58b52")
		Arte.etiqueta(sino_est, "ESTAÇÃO", 3.2, "e8dfc8")

	var cruz := Node3D.new()
	cruz.position = Vector3(39.0, 0, -7.2)
	z.mapa.add_child(cruz)
	Arte.caixa(cruz, Vector3(0, 2.0, 0), Vector3(0.15, 1.1, 0.15), "8d3f35")
	Arte.caixa(cruz, Vector3(0, 2.0, 0), Vector3(0.85, 0.25, 0.18), "8d3f35")
	Arte.etiqueta(cruz, "CLÍNICA", 3.0, "d8c9a5")

	var rng := RandomNumberGenerator.new()
	rng.seed = 481
	for i in 46:
		var x := -34.0 + float(i) * 1.75
		if (x > -3.5 and x < 1.5) or (x > 28.5 and x < 34.5):
			continue
		if i % 2 == 0 and (x > -12.0 or i % 4 == 0):
			var fundo := Vector3(x + rng.randf_range(-0.5, 0.5), 0, -12.0 - rng.randf_range(0.0, 2.0))
			if x > -12.0 and not (x > 7.0 and x < 17.0) and x < 34.0:
				_obj("arvore-seca" if i % 4 == 0 else "arvore", fundo, rng.randf_range(3.0, 4.5))
		if i % 3 == 0:
			_obj("arvore-seca", Vector3(x, 0, 12.5 + rng.randf_range(0.0, 1.5)), rng.randf_range(2.4, 3.3))
		var detalhe := Vector3(x, 0, rng.randf_range(-10.0, 10.0))
		if absf(detalhe.z) > 5.5:
			_obj(["mato", "entulho", "mato"][i % 3], detalhe, 0.8, Vector2.ZERO, true)

	for x in [-33.0, -20.0, -14.5, -5.0, 3.5, 7.0, 16.0, 23.0, 36.0, 43.0]:
		var pos := Vector3(float(x), 0, -5.8 if int(x) % 2 == 0 else 6.8)
		_obj("poste", pos, 1.0)
		Arte.luz(z.mapa, pos + Vector3(0, 3.0, 0), "e0b77d" if not ato2() else "c9c5b0", 1.3, 7.0)


func _cerca(pai: Node3D, x: float, inicio: float, fim: float) -> void:
	var c := inicio
	while c < fim:
		var comprimento := minf(1.8, fim - c)
		var n := Node3D.new()
		n.position = Vector3(x, 0, c + comprimento * 0.5)
		pai.add_child(n)
		Arte.ilustracao_posto(n, "cerca-z", Vector3.ZERO, comprimento / 1.8, 0.8)
		c += 1.8


func _grupo() -> Node3D:
	var n := Node3D.new()
	z.mapa.add_child(n)
	return n


func _criar_barreiras() -> void:
	var fixas := _grupo()
	_cerca(fixas, -13.0, -11.5, -1.8)
	_cerca(fixas, -13.0, 1.8, 11.5)
	_cerca(fixas, 5.0, -11.5, -1.8)
	_cerca(fixas, 5.0, 1.8, 11.5)
	_cerca(fixas, 21.0, -11.5, -2.2)
	_cerca(fixas, 21.0, 2.2, 11.5)
	_cerca(fixas, 44.0, -11.5, -2.2)
	_cerca(fixas, 44.0, 2.2, 11.5)
	if not ato3():
		_cerca(fixas, 44.0, -2.2, 2.2)
		var placa_est := Node3D.new()
		placa_est.position = Vector3(42.8, 0, -2.8)
		z.mapa.add_child(placa_est)
		Arte.etiqueta(placa_est, "Estação — depois da clínica", 1.8, "b5ae98")
	if not ato2():
		_cerca(fixas, 21.0, -2.2, 2.2)
		var placa := Node3D.new()
		placa.position = Vector3(20.0, 0, -2.8)
		z.mapa.add_child(placa)
		Arte.etiqueta(placa, "Ponte — atravessar ao amanhecer", 1.8, "b5ae98")

	portao_cidade = _grupo()
	_cerca(portao_cidade, -13.0, -1.8, 1.8)
	portao_posto = _grupo()
	_cerca(portao_posto, 5.0, -1.8, 1.8)

	# Poste alto onde a corda ficou presa.
	var poste := Node3D.new()
	poste.position = Vector3(-6.0, 0, 0.0)
	z.mapa.add_child(poste)
	Arte.caixa(poste, Vector3(0, 1.5, 0), Vector3(0.22, 3.0, 0.22), "6b5840")
	Arte.caixa(poste, Vector3(0, 2.8, 0), Vector3(1.2, 0.18, 0.18), "6b5840")

	var alvo := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.55
	toro.outer_radius = 0.68
	alvo.mesh = toro
	alvo.material_override = Arte.material("d6b365", 0.7)
	alvo.scale.y = 0.1
	alvo.position = CAIXA_ALVO + Vector3(0, 0.04, 0)
	z.mapa.add_child(alvo)

	caixa = Node3D.new()
	caixa.name = "CaixaEmpurravel"
	z.mapa.add_child(caixa)
	var cp = z.marcas.get("mundo_caixa", [CAIXA_INICIAL.x, CAIXA_INICIAL.z])
	caixa.position = Vector3(float(cp[0]), 0, float(cp[1]))
	Arte.ilustracao_posto(caixa, "caixote", Vector3.ZERO, 0.85, 0.95)
	caixa.set_meta("id", "mundo:caixa")
	caixa.set_meta("acao", "Empurrar caixa")
	z.pontos.append(caixa)
	z.obstaculos.append(_ret_caixa())

	corda = _grupo()
	_passarela(corda, -2.5, 0.5, -1.0, 1.8, true)
	var pontes := _grupo()
	_passarela(pontes, 29.5, 33.5, -3.0, 2.8, false)
	_passarela(pontes, 29.5, 33.5, 5.0, 1.8, false)
	barreiras_rio = _grupo()
	for zz in [-3.0, 5.0]:
		Arte.caixa(barreiras_rio, Vector3(29.4, 0.65, zz), Vector3(0.25, 1.3, 2.6), "6e4b35")
	atualizar_barreiras(false)


func _passarela(pai: Node3D, x0: float, x1: float, zz: float, largura: float, de_corda: bool) -> void:
	var x := x0
	while x < x1 - 0.01:
		Arte.caixa(pai, Vector3(x + 0.2, 0.02, zz), Vector3(0.34, 0.10, largura), "806444")
		x += 0.4
	for lado in [-1.0, 1.0]:
		var y := 0.85 if de_corda else 0.7
		Arte.caixa(pai, Vector3((x0 + x1) * 0.5, y, zz + lado * largura * 0.5), Vector3(x1 - x0 + 0.8, 0.07, 0.07), "c2a878" if de_corda else "6b5840")
		for xx in [x0 - 0.2, x1 + 0.2]:
			Arte.caixa(pai, Vector3(xx, 0.5, zz + lado * largura * 0.5), Vector3(0.18, 1.1, 0.18), "5d4935")


func _ret_caixa() -> Rect2:
	return Rect2(Vector2(caixa.position.x, caixa.position.z) - Vector2(0.45, 0.45), Vector2(0.9, 0.9))


func atualizar_barreiras(reconstruir: bool = true) -> void:
	if not externo() or z.mapa == null:
		return
	if is_instance_valid(portao_cidade):
		portao_cidade.visible = not z.enigmas.resolvido("cidade")
	if is_instance_valid(portao_posto):
		portao_posto.visible = not feito("mundo_posto")
	if is_instance_valid(corda):
		corda.visible = feito("mundo_corda")
	if is_instance_valid(barreiras_rio):
		barreiras_rio.visible = not z.enigmas.resolvido("ponte")
	if reconstruir:
		z._criar_grade()


func ponto(id: String, texto: String, pos: Vector3, imagem: String = "", cor: String = "d6b365") -> Node3D:
	var n: Node3D = z._ponto(id, texto, pos, cor)
	if imagem != "":
		Sombrios.criar_sprite(n, imagem)
	for c in n.get_children():
		if c is Label3D:
			c.position.y = 1.6
			c.font_size = 30
	return n


func _zumbi(pos: Vector3, guarda: bool = false) -> void:
	_contador += 1
	var id := "zumbi_%d" % _contador
	if z.marcas.get("mortos", {}).has(id):
		return
	z._infectado(pos, false)
	var inf = z.infectados.get_child(z.infectados.get_child_count() - 1)
	inf.set_meta("mundo_id", id)
	if guarda:
		inf.set_meta("guarda_posto", true)
		inf.modelo.rotation.y = -PI * 0.5


func _bandido(id: String, pos: Vector3, direcao: float) -> void:
	if z.marcas.get("mortos", {}).has(id):
		_saque_bandido(id, pos)
		return
	var b = preload("res://scripts/ato1/Bandido.gd").new()
	b.position = z._posicao_livre(pos)
	b.zona = z
	b.set_meta("mundo_id", id)
	b.set_meta("saque_pos", b.position)
	z.infectados.add_child(b)
	b.modelo.rotation.y = direcao


func _saque_bandido(id: String, pos: Vector3) -> void:
	var salvos: Dictionary = z.marcas.get("saques_bandidos", {})
	if salvos.has(id):
		var p: Array = salvos[id]
		pos = Vector3(float(p[0]), 0, float(p[1]))
	var item_id := id + "-municao"
	for item in z.itens:
		if is_instance_valid(item) and str(item.get_meta("id")) == item_id:
			return
	z._item(item_id, "municao", 2, pos)


func registrar_bandidos() -> void:
	if not externo():
		return
	for inf in z.infectados.get_children():
		if is_instance_valid(inf) and bool(inf.get("bandido")) and not inf.vivo and not inf.get_meta("saque_criado", false):
			inf.set_meta("saque_criado", true)
			var id := str(inf.get_meta("mundo_id"))
			if not z.marcas.has("mortos"):
				z.marcas["mortos"] = {}
			z.marcas["mortos"][id] = true
			if not z.marcas.has("saques_bandidos"):
				z.marcas["saques_bandidos"] = {}
			z.marcas["saques_bandidos"][id] = [inf.position.x, inf.position.z]
			_saque_bandido(id, inf.position)


func _criar_conteudo() -> void:
	ponto("saida_cidade", "Portão da cidade", Vector3(-14.3, 0, 0), "", "78b5ad")
	ponto("mundo:corda", "Poste da corda", Vector3(-5.0, 0, -1.0), "corrente")
	ponto("mundo:reiniciar", "Reiniciar caixa", Vector3(-10.5, 0, 5.5), "", "a9b8cf")
	ponto("mundo:posto", "Entrada do posto", Vector3(3.7, 0, 0), "", "78b5ad")
	ponto("mundo:alarme", "Painel do alarme", Vector3(1.8, 0, -6.0), "fusivel", "d6b365")
	ponto("mundo:ancora", "Margem do canal", Vector3(-3.4, 0, -1.0), "", "78b5ad")
	var cabo := Node3D.new()
	z.mapa.add_child(cabo)
	Arte.caixa(cabo, Vector3(4.3, 0.025, 0.8), Vector3(0.06, 0.04, 13.6), "34302a")
	Arte.caixa(cabo, Vector3(3.05, 0.025, -6.0), Vector3(2.5, 0.04, 0.06), "34302a")
	Arte.caixa(cabo, Vector3(3.4, 0.025, 7.6), Vector3(1.8, 0.04, 0.06), "34302a")
	if not feito("mundo_pegou_corda"):
		var pendurada := Node3D.new()
		pendurada.name = "CordaNoPoste"
		pendurada.position = Vector3(-5.5, 0, 0)
		z.mapa.add_child(pendurada)
		Arte.caixa(pendurada, Vector3(0, 2.2, 0), Vector3(0.09, 1.2, 0.09), "c2a878")
	ponto("entrada", "Porta dos fundos do posto", Vector3(17.0, 0, -6.5), "", "78b5ad")
	var radio := ponto("mundo:radio", "Rádio de Helena", Vector3(12.0, 0, 1.5), "fusivel", "a9bfd0")
	radio.set_meta("acao", "Ouvir o rádio de Helena")

	ponto("mundo:farmacia", "Farmácia", Vector3(-23.0, 0, -6.7), "", "78b5ad")
	ponto("mundo:casa", "Casa abandonada", Vector3(-8.5, 0, -6.7), "", "78b5ad")

	var sobrevivente := Personagem.new()
	sobrevivente.aparencia = "rafa"
	sobrevivente.nome = "Tomás"
	sobrevivente.position = Vector3(-8.0, 0, 8.0)
	sobrevivente.zona = z
	z.mapa.add_child(sobrevivente)
	ponto("mundo:tomas", "", sobrevivente.position + Vector3(0, 0, -0.8), "", "78b5ad").set_meta("acao", "Conversar com Tomás")

	if not feito("faca"):
		z._item("faca-inicial", "faca", 1, Vector3(-27.5, 0, 4.0))
	z._item("cidade-municao1", "municao", 3, Vector3(-20.0, 0, -3.5))
	z._item("cidade-comida", "comida", 1, Vector3(-30.5, 0, -4.5))
	z._item("cidade-pedras", "pedras", 3, Vector3(-24.0, 0, 5.0))
	z._item("a1", "municao", 3, Vector3(2.0, 0, -5.0))
	z._item("a2", "municao", 3, Vector3(18.0, 0, 4.5))
	z._item("comida1", "comida", 1, Vector3(-4.5, 0, 8.5))
	z._item("canal-pedras", "pedras", 3, Vector3(1.5, 0, 3.5))
	z._item("posto-tecido", "tecido", 2, Vector3(15.5, 0, 6.0))
	z._item("posto-bandagem", "bandagens", 1, Vector3(7.0, 0, -6.0))

	if ato2():
		ponto("clinica", "Porta da clínica", Vector3(39.0, 0, -6.5), "", "78b5ad")
		ponto("sino", "Sino da ponte", Vector3(27.5, 0, 6.5))
		z._item("fusivel", "fusível", 1, Vector3(36.0, 0, 6.0))
		z._item("antibioticos", "antibióticos", 1, Vector3(41.5, 0, 1.0))
		z._item("carta", "carta", 1, Vector3(37.0, 0, -3.0))
		z._item("a2-comida", "comida", 1, Vector3(24.0, 0, 8.0))

	_zumbi(Vector3(-22.0, 0, 0.5))
	_zumbi(Vector3(-16.5, 0, 5.5))
	_zumbi(Vector3(-4.0, 0, 6.0))
	_zumbi(Vector3(2.0, 0, -3.0))
	if not feito("mundo_posto"):
		_zumbi(Vector3(3.0, 0, -0.8), true)
		_zumbi(Vector3(3.0, 0, 1.5), true)
		_zumbi(Vector3(2.0, 0, 0.3), true)
	_zumbi(Vector3(15.0, 0, -1.0))
	_zumbi(Vector3(8.0, 0, 8.0))
	if ato2():
		_zumbi(Vector3(25.0, 0, -2.0))
		_zumbi(Vector3(36.0, 0, 0.0))
		_zumbi(Vector3(41.0, 0, -3.0))

	# Bandidos ficam nas laterais, permitindo contorná-los ou enfrentá-los.
	_bandido("bandido_cidade", Vector3(-17.0, 0, -5.0), PI * 0.5)
	if not ato2():
		_bandido("bandido_posto", Vector3(18.5, 0, 3.0), PI * 0.5)
	else:
		if z.marcas.get("mortos", {}).has("bandido_posto"):
			_saque_bandido("bandido_posto", Vector3(18.5, 0, 3.0))
		if not feito("bandido_poupado"):
			_bandido("bandido_ponte", Vector3(26.5, 0, -5.5), PI * 0.5)
		_bandido("bandido_clinica", Vector3(37.5, 0, 4.5), PI * 0.5)
	if ato3():
		ponto("mundo:estacao", "Porta da estação", Vector3(54.0, 0, -6.2), "", "78b5ad")
		ponto("mundo:sino_estacao", "Corda do sino", Vector3(56.2, 0, -4.4), "", "d6b365")
		z._item("a3-comida", "comida", 1, Vector3(48.0, 0, 7.5))
		z._item("a3-municao", "municao", 2, Vector3(58.5, 0, 6.0))
		z._item("a3-bandagem", "bandagens", 1, Vector3(51.0, 0, -3.5))
		_zumbi(Vector3(49.0, 0, -1.5))
		_zumbi(Vector3(53.5, 0, 2.0))
		_zumbi(Vector3(58.0, 0, -2.5))
		if feito("a3_tocou"):
			_zumbi(Vector3(46.5, 0, 1.0))
			_zumbi(Vector3(55.0, 0, 5.5))
		if (feito("bandido_poupado") or feito("bandido_morto")) and not feito("a3_encontro_bandido"):
			_bandido("bandido_retorno", Vector3(47.8, 0, -4.8), PI * 0.5)
		if feito("a3_vinganca_solta"):
			_bandido("bandido_retorno", Vector3(52.0, 0, 6.5), PI)

# --- Conversas e transições ---

var _ao_terminar := Callable()
var _inicio_caminhada := Vector3.ZERO
var _alarm_tick := 0.0
var _visibilidade := 0.0
var _corda_solta: Node3D
var _movendo_caixa := false


func conversar(falas: Array, escolhas: Array = [], ao_terminar: Callable = Callable()) -> void:
	var lista: Array = []
	for f in falas:
		if f is Array:
			lista.append({"quem": str(f[0]), "texto": str(f[1])})
		else:
			lista.append(f)
	_ao_terminar = ao_terminar
	z._congelar()
	z._cena_atual = "mundo"
	z.hud.visible = false
	z.get_viewport().disable_3d = false
	z.dialogo.abrir({"titulo": "", "imagem": "", "ao_vivo": true, "balao": true, "falas": lista, "escolhas": escolhas})


func terminar_conversa(acao: String) -> void:
	var cb := _ao_terminar
	_ao_terminar = Callable()
	z._explorar()
	if cb.is_valid():
		cb.call(acao)
	z._salvar()


func falar(quem: String, texto: String, duracao: float = 5.0) -> void:
	if z.dialogo and z.dialogo.has_method("balao_ambiente"):
		z.dialogo.balao_ambiente(quem, texto, duracao)
	else:
		z.avisar(quem + ": " + texto)


func _atualizar_regiao(inicial: bool = false) -> void:
	if not externo():
		return
	var nova := regiao_em(z.jogador.position)
	if nova == regiao:
		return
	regiao = nova
	if not inicial:
		z.avisar(nome_regiao(nova))
		z._salvar()


func entrar_submundo(id: String) -> void:
	if externo():
		z.marcas["retorno_" + id] = [z.jogador.position.x, z.jogador.position.z]
		z.marcas["retorno_etapa_" + id] = z.etapa
	z.etapa = id
	criar_submundo(id)
	z._explorar()
	z._salvar()
	if not feito("visitou_" + id):
		z.marcas["visitou_" + id] = true
		if id == "farmacia":
			conversar([
				["Você, 38 anos", "A maior parte das prateleiras foi saqueada. Tem um infectado nos fundos."],
				["Você, 38 anos", "O armário de remédios tem um teclado. Talvez o farmacêutico tenha anotado a senha em algum lugar."]
			])
		elif id == "casa":
			conversar([
				["Você, 38 anos", "Ainda há pratos na mesa. Quem morava aqui saiu às pressas."],
				["Você, 38 anos", "Tomás disse que deixou a fotografia da filha nesta casa."]
			])


func sair_submundo() -> void:
	var id := str(z.etapa)
	var destino := Vector3.ZERO
	match id:
		"farmacia", "ato2-farmacia":
			destino = Vector3(-23.0, 0, -5.5)
		"casa", "ato2-casa":
			destino = Vector3(-8.5, 0, -5.5)
		"interior":
			destino = Vector3(17.0, 0, -5.2)
		"ato2-clinica":
			destino = Vector3(39.0, 0, -5.2)
		"ato3-estacao":
			destino = Vector3(54.0, 0, -5.2)
	var salvo = z.marcas.get("retorno_" + id, [])
	if salvo is Array and salvo.size() == 2:
		destino = Vector3(float(salvo[0]), 0, float(salvo[1]))
	if z.has_method("_etapa_mapa"):
		z.etapa = z._etapa_mapa()
	elif z.has_method("_criar_ponte"):
		z.etapa = "ato2-ponte"
	else:
		z.etapa = "cidade"
	z.marcas["mundo_pos"] = [destino.x, destino.z]
	z.mundo_restaurar = true
	criar()
	z._explorar()
	z._salvar()


func _tipo_submundo() -> String:
	return str(z.etapa).trim_prefix("ato2-")


func criar_submundo(id: String) -> void:
	z._limpar_mapa()
	grandes.clear()
	var farmacia := id.ends_with("farmacia")
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("080c12")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8190a5")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	z.mapa.add_child(we)
	z._ambiente = env
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, -30, 0)
	sol.light_color = Color("a6b4cc")
	sol.light_energy = 0.65
	sol.shadow_enabled = true
	z.mapa.add_child(sol)
	z._sol = sol

	Arte.caixa(z.mapa, Vector3(0, -0.15, 0), Vector3(15, 0.3, 12), "59605b" if farmacia else "6b5038")
	z._parede(Vector3(0, 0, -6), Vector3(15.3, 2.8, 0.3), "778078" if farmacia else "756b55")
	z._parede(Vector3(-7.5, 0, 0), Vector3(0.3, 2.8, 12), "6c746d" if farmacia else "655b49")
	z._parede(Vector3(7.5, 0, 0), Vector3(0.3, 0.55, 12), "55534b")
	z._parede(Vector3(0, 0, 6), Vector3(15.3, 0.55, 0.3), "55534b")

	if farmacia:
		for x in [-5.0, -1.5, 2.0]:
			var prateleira: Node3D = z._movel(Vector3(x, 0, -1.0), Vector3(1.0, 1.5, 3.4), "5b6b65")
			for y in [0.4, 0.9, 1.4]:
				Arte.caixa(prateleira, Vector3(0, y, 0), Vector3(1.15, 0.08, 3.5), "a1a69a")
				for k in 5:
					Arte.caixa(prateleira, Vector3(0.1, y + 0.14, -1.3 + k * 0.62), Vector3(0.3, 0.22, 0.25), ["b9b5a0", "7d9b91", "a67d62"][k % 3])
		z._movel(Vector3(4.8, 0, 0.5), Vector3(2.8, 1.0, 1.0), "756b55")
		var armario: Node3D = z._movel(Vector3(5.5, 0, -5.2), Vector3(2.0, 2.0, 0.8), "4d6260")
		Arte.caixa(armario, Vector3(0, 1.3, 0.42), Vector3(0.7, 0.2, 0.04), "c6c2ad")
		Arte.caixa(armario, Vector3(0, 1.3, 0.43), Vector3(0.2, 0.7, 0.04), "c6c2ad")
		ponto("mundo:armario", "Armário de remédios", Vector3(5.5, 0, -3.8), "", "d6b365")
		ponto("mundo:agenda", "Agenda do farmacêutico", Vector3(-5.8, 0, -4.3), "caderno", "a9bfd0")
		ponto("mundo:quadro", "Quadro de plantões", Vector3(0.5, 0, -4.8), "carta", "a9bfd0")
		ponto("mundo:vidro", "Rádio portátil", Vector3(-5.8, 0, 3.8), "fusivel", "d6b365")
		if feito("en_farmacia"):
			_criar_remedios()
		z._item("farmacia-tecido", "tecido", 2, Vector3(3.5, 0, 3.8))
		z._item("farmacia-pedras", "pedras", 2, Vector3(-2.0, 0, 4.5))
		_zumbi_sub("farmacia", Vector3(3.5, 0, -2.5))
	elif id.ends_with("estacao"):
		for x in [-4.5, -1.5, 1.5, 4.5]:
			var banco: Node3D = z._movel(Vector3(x, 0, 1.8), Vector3(1.6, 0.45, 0.7), "5a5348")
			Arte.caixa(banco, Vector3(0, 0.55, 0.28), Vector3(1.6, 0.7, 0.12), "4a453c")
		z._movel(Vector3(-5.5, 0, -3.8), Vector3(2.4, 0.9, 1.2), "6a5a42")
		z._movel(Vector3(5.4, 0, -4.2), Vector3(1.8, 1.6, 0.8), "4d463c")
		Arte.caixa(z.mapa, Vector3(0, 0.02, -2.4), Vector3(4.2, 0.04, 2.2), "3f4744")
		ponto("mundo:sobreviventes", "Sala de espera", Vector3(0.0, 0, -3.4), "", "d6b365")
		z._item("a3-remedio", "remedio", 1, Vector3(4.6, 0, 3.4))
		if not feito("a3_sala_limpa"):
			_zumbi_sub("estacao", Vector3(2.4, 0, -0.6))
	else:
		var cama: Node3D = z._movel(Vector3(-5.0, 0, -3.8), Vector3(2.2, 0.5, 3.0), "6e5940")
		Arte.ocultar_pecas(cama)
		Sombrios.criar_sprite(cama, "abrigo-cama")
		var mesa: Node3D = z._movel(Vector3(2.5, 0, 0.5), Vector3(2.6, 0.85, 1.5), "806444")
		Arte.cilindro(mesa, Vector3(-0.5, 0.88, 0), 0.22, 0.05, "b5ae98")
		Arte.cilindro(mesa, Vector3(0.5, 0.88, 0.2), 0.22, 0.05, "b5ae98")
		z._movel(Vector3(5.8, 0, -4.8), Vector3(2.0, 1.8, 1.0), "5d4935")
		z._movel(Vector3(-5.5, 0, 2.0), Vector3(1.2, 0.8, 2.8), "654b43")
		Arte.caixa(z.mapa, Vector3(0, 0.015, -1.5), Vector3(3.5, 0.03, 2.5), "46545a")
		ponto("mundo:fotografia", "Porta-retrato", Vector3(4.8, 0, -3.5), "carta", "a9bfd0")
		ponto("mundo:despensa", "Despensa bloqueada", Vector3(-1.0, 0, -4.8), "mochila", "d6b365")
		ponto("mundo:movel", "Estante caída", Vector3(-2.8, 0, -2.0), "", "d6b365")
		z._item("casa-comida", "comida", 1, Vector3(5.5, 0, 3.0))
		z._item("casa-casaco", "casaco", 1, Vector3(-2.8, 0, -4.0))
		_zumbi_sub("casa", Vector3(0.0, 0, -1.0))
		if not feito("casa_estante"):
			var estante := Node3D.new()
			estante.name = "EstanteCaida"
			estante.position = Vector3(-1.0, 0, -3.6)
			z.mapa.add_child(estante)
			Arte.caixa(estante, Vector3(0, 0.35, 0), Vector3(2.4, 0.7, 0.6), "6e5940", Vector3(0, 0, 8))
	for x in [-4.5, 0.0, 4.5]:
		Arte.caixa(z.mapa, Vector3(x, 1.7, -5.83), Vector3(1.6, 1.1, 0.05), "30485b")
	Arte.luz(z.mapa, Vector3(0, 3.2, 0), "e0bd8a", 1.5, 10.0)
	ponto("mundo:sair", "Voltar à rua", Vector3(0, 0, 5.0), "", "78b5ad")
	z.jogador.position = Vector3(0, 0, 4.0)
	z.jogador.parar()
	if ato2():
		z._companheira(Vector3(1.0, 0, 4.5))
	var centro := Node3D.new()
	z.mapa.add_child(centro)
	z.camera.alvo = centro
	z.camera.zoom = 21.0
	z.camera._atualizar()
	z._criar_grade()
	z.enigmas.preparar_mapa()


func _criar_remedios() -> void:
	z._item("farmacia-remedio", "remedio", 1, Vector3(4.0, 0, -4.5))
	z._item("farmacia-insulina", "insulina", 1, Vector3(6.3, 0, -2.5))
	z._item("farmacia-bandagem", "bandagens", 1, Vector3(3.0, 0, -4.8))


func _zumbi_sub(id: String, pos: Vector3) -> void:
	var chave := "sub_" + id
	if z.marcas.get("mortos", {}).has(chave):
		return
	z._infectado(pos, false)
	var inf = z.infectados.get_child(z.infectados.get_child_count() - 1)
	inf.set_meta("mundo_id", chave)
	inf.modelo.rotation.y = PI


func preparar_interiores() -> void:
	if z.etapa == "interior":
		ponto("mundo:sair", "Voltar ao pátio", Vector3(1.5, 0, 7.2), "", "78b5ad")
		ponto("mundo:deposito", "Armário da oficina", Vector3(6.0, 0, -6.5), "mochila", "d6b365")
		if not feito("interior_limpo"):
			_zumbi_sub("interior", Vector3(6.5, 0, -0.5))
	elif z.etapa == "ato2-clinica":
		ponto("mundo:sair", "Voltar à rua", Vector3(-1.5, 0, 7.2), "", "78b5ad")
	elif z.etapa == "ato3-estacao":
		ponto("mundo:sair", "Voltar à plataforma", Vector3(0, 0, 5.0), "", "78b5ad")
		ponto("mundo:sobreviventes", "Sala de espera", Vector3(0.0, 0, -3.6), "", "d6b365")
		z._item("a3-remedio", "remedio", 1, Vector3(4.5, 0, -3.5))
		if not feito("a3_sala_limpa"):
			_zumbi_sub("estacao", Vector3(2.5, 0, -1.0))


# --- Interações ---

func interagir(p: Node3D) -> bool:
	var id := str(p.get_meta("id"))
	if id == "saida_cidade" and externo():
		if not z.enigmas.resolvido("cidade"):
			z.enigmas.abrir_enigma("cidade")
		else:
			z.avisar("O portão está aberto. Siga pela estrada.")
		return true
	if not id.begins_with("mundo:"):
		return false
	match id.trim_prefix("mundo:"):
		"caixa":
			if feito("mundo_corda") or feito("mundo_pegou_corda"):
				z.avisar("Você já pegou a corda que estava no alto do poste.")
			elif caixa.position.distance_to(CAIXA_ALVO) < 0.1:
				_pegar_corda()
			else:
				z.enigmas._abrir("mundo:caixa")
		"reiniciar":
			if feito("mundo_pegou_corda") or feito("mundo_corda"):
				z.avisar("A caixa já serviu para alcançar a corda.")
			else:
				reiniciar_caixa()
		"corda":
			if feito("mundo_corda"):
				z.avisar("A corda está firme. Você pode atravessar o canal.")
			elif feito("mundo_pegou_corda"):
				esticar_corda()
			elif caixa.position.distance_to(CAIXA_ALVO) < 0.1:
				_pegar_corda()
			else:
				conversar([["Você, 38 anos", "A corda está presa no alto do poste. Se eu empurrar aquela caixa até o círculo amarelo, consigo subir e alcançá-la."]])
		"ancora":
			if feito("mundo_corda"):
				z.avisar("A corda está firme. Você pode atravessar o canal.")
			elif feito("mundo_pegou_corda"):
				esticar_corda()
			else:
				conversar([["Você, 38 anos", "O canal é fundo demais para atravessar. Há uma corda presa no alto daquele poste."]])
		"alarme":
			ativar_alarme()
		"posto":
			if feito("mundo_posto"):
				z.avisar("A entrada do posto está aberta.")
			elif _guardas_na_entrada() > 0:
				z.audio.tocar("ui-erro", -10)
				conversar([["Você, 38 anos", "Tem infectados demais na entrada. Preciso afastá-los. O painel elétrico aqui perto deve acionar o alarme daquele carro."]])
			else:
				abrir_posto()
		"radio":
			if z.enigmas.resolvido("estrada"):
				falar("Helena (rádio)", "Estou na porta dos fundos. Venha logo.")
			else:
				z.enigmas.abrir_enigma("estrada")
		"farmacia":
			entrar_submundo("ato2-farmacia" if ato2() else "farmacia")
		"casa":
			entrar_submundo("ato2-casa" if ato2() else "casa")
		"sair":
			sair_submundo()
		"estacao":
			if z.has_method("_entrar_estacao"):
				z._entrar_estacao()
			else:
				z.avisar("A estação ainda está fechada.")
		"sino_estacao":
			if z.has_method("_interagir_sino_estacao"):
				z._interagir_sino_estacao()
			else:
				z.avisar("A corda do sino está gasta. Um bilhete diz para não tocar.")
		"sobreviventes":
			if z.has_method("_encontrar_sobreviventes"):
				z._encontrar_sobreviventes()
			else:
				z.avisar("A sala de espera está em silêncio.")
		"tomas":
			_falar_tomas()
		"agenda":
			z.marcas["pista_farmacia_agenda"] = true
			z.enigmas._abrir("pista:farmacia_agenda")
		"quadro":
			z.marcas["pista_farmacia_quadro"] = true
			z.enigmas._abrir("pista:farmacia_quadro")
		"armario":
			if z.enigmas.resolvido("farmacia"):
				z.enigmas.abrir_inventario()
			else:
				z.enigmas.abrir_enigma("farmacia")
		"vidro":
			var alvo := Vector3(-5.5, 0, 3.5)
			z.audio.tocar("alarme-carro", -12)
			for inf in z.infectados.get_children():
				if inf.vivo:
					_atrair(inf, Vector3(-3.5, 0, 4.0), 12.0)
			z.avisar("O rádio toca alto. O infectado vem investigar a entrada. Aproveite para passar pelo outro lado.")
			if z.jogador.position.distance_to(alvo) < 2.0:
				z.avisar("O rádio toca alto e atrai o infectado. Afaste-se pelo lado direito!")
		"fotografia":
			if feito("tomas_foto") or int(z.inventario.get("fotografia", 0)) > 0:
				z.avisar("O porta-retrato está vazio.")
			else:
				z._item("foto-tomas", "fotografia", 1, Vector3(4.0, 0, -2.5))
				z.enigmas.abrir_inventario()
		"movel":
			if feito("casa_estante"):
				z.avisar("A passagem para a despensa está livre.")
			else:
				z.marcas["casa_estante"] = true
				var estante = z.mapa.get_node_or_null("EstanteCaida")
				if estante:
					var tw := create_tween()
					tw.tween_property(estante, "position", estante.position + Vector3(-2.0, 0, 0.5), 0.7)
				z.audio.tocar("coleta-madeira", -4)
				for inf in z.infectados.get_children():
					if inf.vivo:
						_atrair(inf, Vector3(5.0, 0, -2.0), 8.0)
				z.avisar("Você arrasta a estante. O barulho faz o infectado se mexer; espere ele se afastar.")
				z._salvar()
		"despensa":
			if not feito("casa_estante"):
				z.avisar("Uma estante caída bloqueia a despensa. Arraste a estante para abrir caminho.")
			elif not feito("casa_despensa"):
				z.marcas["casa_despensa"] = true
				z._item("casa-despensa-comida", "comida", 2, Vector3(-0.5, 0, -3.8))
				z._item("casa-despensa-municao", "municao", 2, Vector3(0.3, 0, -4.3))
				z._item("casa-despensa-bandagem", "bandagens", 1, Vector3(-1.3, 0, -3.5))
				z.enigmas.abrir_inventario()
			else:
				z.enigmas.abrir_inventario()
		"deposito":
			if z.enigmas.resolvido("deposito"):
				z.enigmas.abrir_inventario()
			else:
				z.enigmas.abrir_enigma("deposito")
		_:
			return false
	return true


func _falar_tomas() -> void:
	var quem := "Tomás"
	if not feito("tomas_conheceu"):
		z.marcas["tomas_conheceu"] = true
		conversar([
			[quem, "Calma, não vou te fazer mal. Ouvi os gritos no posto também."],
			[quem, "O canal cortou a estrada. Tem uma corda presa naquele poste, mas está alta demais para alcançar."],
			[quem, "Se puder, me ajuda? Preciso da insulina que ficou na farmácia da cidade. E deixei a foto da minha filha na casa aqui perto do canal."]
		], [
			{"texto": "Vou procurar as duas coisas.", "acao": "aceitar"},
			{"texto": "Agora preciso chegar ao posto.", "acao": "depois"}
		])
		z._salvar()
		return
	var tem_insulina := int(z.inventario.get("insulina", 0)) > 0
	var tem_foto := int(z.inventario.get("fotografia", 0)) > 0
	if tem_insulina or tem_foto:
		var falas: Array = []
		if tem_insulina:
			z.inventario["insulina"] = int(z.inventario["insulina"]) - 1
			z.marcas["tomas_insulina"] = true
			z.marcas["mochila_ampliada"] = true
			falas.append([quem, "Minha insulina! Você me salvou. Leve esta bolsa; assim sua mochila carrega mais coisas."])
		if tem_foto:
			z.inventario["fotografia"] = int(z.inventario["fotografia"]) - 1
			z.marcas["tomas_foto"] = true
			z.enigmas.somar("bandagens", 2)
			z.conforto = mini(10, z.conforto + 1)
			falas.append([quem, "É a minha Clara... Achei que nunca mais veria essa foto. Fique com minhas bandagens extras."])
		z.audio.tocar("ui-confirmar", -10)
		z._salvar()
		conversar(falas)
	elif feito("tomas_insulina") and feito("tomas_foto"):
		conversar([[quem, "Quando amanhecer, vou tentar chegar à clínica. Obrigado por parar para me ouvir."]])
	else:
		conversar([[quem, "A farmácia fica na cidade, e a casa onde deixei a foto fica ao norte daqui. Cuidado: tem infectados lá dentro."]])


func reiniciar_caixa() -> void:
	if not is_instance_valid(caixa) or _movendo_caixa:
		return
	z.obstaculos.erase(_ret_caixa())
	caixa.position = CAIXA_INICIAL
	z.obstaculos.append(_ret_caixa())
	z.marcas["mundo_caixa"] = [caixa.position.x, caixa.position.z]
	if not z.livre(z.jogador.position):
		z.jogador.position = z._posicao_livre(z.jogador.position)
	z.jogador.parar()
	z._criar_grade()
	z._salvar()
	z.avisar("Você arrastou a caixa de volta ao lugar inicial.")


func pode_empurrar(dir: Vector3) -> bool:
	if not is_instance_valid(caixa) or _movendo_caixa:
		return false
	var destino := caixa.position + dir * PASSO_CAIXA
	if destino.x < -12.0 or destino.x > -3.5 or destino.z < -0.5 or destino.z > 7.0:
		return false
	var r: Rect2 = _ret_caixa()
	z.obstaculos.erase(r)
	var ok := true
	for i in range(1, 5):
		var p := caixa.position.lerp(destino, float(i) / 4.0)
		if not z.livre(p):
			ok = false
	z.obstaculos.append(r)
	return ok


func empurrar(dir: Vector3) -> bool:
	if not pode_empurrar(dir):
		z.avisar("Não dá para empurrar a caixa nessa direção.")
		return false
	var atras := caixa.position - dir * 1.15
	var r: Rect2 = _ret_caixa()
	z.obstaculos.erase(r)
	var destino := caixa.position + dir * PASSO_CAIXA
	z.jogador.parar()
	z.jogador.position = atras
	z.jogador.modelo.rotation.y = atan2(dir.x, dir.z)
	_movendo_caixa = true
	z.audio.tocar("coleta-madeira", -8.0)
	caixa.position = destino
	z.obstaculos.append(_ret_caixa())
	z.marcas["mundo_caixa"] = [destino.x, destino.z]
	# Anima a partir da posição anterior.
	caixa.position = destino - dir * PASSO_CAIXA
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(caixa, "position", destino, 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(z.jogador, "position", atras + dir * PASSO_CAIXA, 0.45).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_callback(func():
		_movendo_caixa = false
		if is_instance_valid(caixa):
			z._criar_grade()
			if caixa.position.distance_to(CAIXA_ALVO) < 0.1:
				z.avisar("A caixa chegou ao poste. Pressione E para subir e pegar a corda.")
	)
	z.marcas["mundo_caixa"] = [destino.x, destino.z]
	z._criar_grade()
	z._salvar()
	return true


func _pegar_corda() -> void:
	z.marcas["mundo_pegou_corda"] = true
	z.inventario["corda"] = 1
	z.audio.tocar("corda", -8)
	var poste = z.mapa.get_node_or_null("CordaNoPoste")
	if poste:
		poste.queue_free()
	conversar([["Você, 38 anos", "Consegui soltar a corda. Agora vou estendê-la até a outra margem do canal."]])
	z._salvar()


func esticar_corda() -> void:
	if not feito("mundo_pegou_corda") or feito("mundo_corda"):
		return
	if z.jogador.position.x < -4.2:
		var ancora = z.enigmas._buscar("mundo:ancora")
		if ancora:
			z._ir(ancora)
			z.avisar("Leve a corda até a margem do canal.")
		return
	z.marcas["mundo_corda"] = true
	z.inventario["corda"] = 0
	z.audio.tocar("corda", -5)
	atualizar_barreiras()
	if is_instance_valid(corda):
		corda.scale = Vector3(0.05, 1, 1)
		# Expande a passarela a partir da margem esquerda.
		corda.position.x = -2.5 * (1.0 - 0.05)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(corda, "scale:x", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
		tw.tween_property(corda, "position:x", 0.0, 1.1).set_trans(Tween.TRANS_SINE)
	falar("Você, 38 anos", "Pronto. A corda está esticada e segura as tábuas.")
	z._salvar()


func _atrair(inf: Node, local: Vector3, duracao: float) -> void:
	if inf == null or not is_instance_valid(inf) or not inf.vivo:
		return
	inf.distrair(local)
	inf._distracao = duracao


func ativar_alarme() -> void:
	_alarme = 14.0
	_alarm_tick = 0.0
	z.audio.tocar("alarme-carro", -5.0)
	for inf in z.infectados.get_children():
		if inf.vivo and inf.position.x > 0.5 and inf.position.x < 5.0:
			_atrair(inf, Vector3(2.5, 0, 6.8) + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.5, 0.3)), 14.0)
	z.avisar("O alarme do carro disparou. Os infectados vão até o som; corra para a entrada do posto.")


func _guardas_na_entrada() -> int:
	var total := 0
	for inf in z.infectados.get_children():
		if is_instance_valid(inf) and inf.vivo and not inf.get_meta("decorativo", false):
			if inf.position.distance_to(Vector3(4.0, 0, 0)) < 3.5:
				total += 1
	return total


func abrir_posto() -> void:
	z.marcas["mundo_posto"] = true
	z.audio.tocar("porta-abrir", -6)
	atualizar_barreiras()
	falar("Você, 38 anos", "A entrada está livre. Preciso achar Helena antes que eles voltem.")
	z._salvar()


func atualizar(dt: float) -> void:
	registrar_bandidos()
	# Registra infectados eliminados para que não reapareçam ao voltar de um submundo.
	for inf in z.infectados.get_children():
		if is_instance_valid(inf) and inf.has_meta("mundo_id") and not inf.vivo:
			if not z.marcas.has("mortos"):
				z.marcas["mortos"] = {}
			z.marcas["mortos"][str(inf.get_meta("mundo_id"))] = true

	if externo():
		_atualizar_regiao()
		if not ato2() and not feito("ouviu_grito"):
			if z.jogador.position.distance_to(INICIO) > 2.0:
				z.marcas["ouviu_grito"] = true
				z.audio.tocar("grito-posto", -3.0)
				_grito = 25.0
				conversar([
					["Helena (ao longe)", "Socorro! Tem alguém aí? Estou no posto!"],
					["Você, 38 anos", "Esse grito veio do posto da estrada velha. Alguém precisa de ajuda."],
					["Você, 38 anos", "Os moradores trancaram o portão da cidade. Vou procurar o código e chegar até lá sem fazer barulho."]
				])
				z._salvar()
				return
		elif not ato2() and not feito("mundo_posto") and feito("ouviu_grito"):
			_grito -= dt
			if _grito <= 0.0:
				_grito = 35.0
				var d: float = z.jogador.position.distance_to(Vector3(12, 0, -6))
				z.audio.tocar("grito-posto", lerpf(-4.0, -13.0, clampf(d / 45.0, 0, 1)))
				z.avisar("Helena (ao longe): \"Socorro! Estou no posto!\"")

		if _alarme > 0.0:
			_alarme -= dt
			_alarm_tick -= dt
			if _alarm_tick <= 0.0 and _alarme > 0.0:
				_alarm_tick = 2.5
				if _alarme < 12.0:
					z.audio.tocar("alarme-carro", -12.0)
			for inf in z.infectados.get_children():
				if inf.vivo and inf.position.x > 0.5 and inf.position.x < 5.0 and inf.position.distance_to(z.jogador.position) > 1.5:
					if inf._distracao < 0.5:
						_atrair(inf, Vector3(2.5, 0, 6.8), maxf(0.5, _alarme))
			if _alarme <= 0.0:
				z.avisar("O alarme parou. Os infectados estão voltando.")

		if str(z.etapa) == "ato2-ponte":
			_tentar_negociacao()
		if ato3():
			_eventos_ato3()

	_visibilidade -= dt
	if _visibilidade <= 0.0:
		_visibilidade = 0.1
		var mouse: Vector2 = z.get_viewport().get_mouse_position()
		for item in z.itens:
			if not is_instance_valid(item):
				continue
			var destaque = item.get_node_or_null("Destaque")
			var perto: bool = item.position.distance_to(z.jogador.position) < 8.0
			var sobre: bool = z.camera.unproject_position(item.global_position + Vector3(0, 0.3, 0)).distance_to(mouse) < 45.0
			if destaque:
				destaque.visible = perto
				var pulso := 0.25 + 0.10 * sin(z.tempo * 2.5 + item.position.x)
				destaque.material_override.set_shader_parameter("intensidade", 0.6 if sobre else pulso)
		for p in z.pontos:
			if not is_instance_valid(p):
				continue
			var pid := str(p.get_meta("id"))
			for c in p.get_children():
				if c is Label3D:
					if pid.begins_with("pista:") or pid.begins_with("cache:"):
						c.visible = false
					else:
						c.visible = p.position.distance_to(z.jogador.position) < 5.0
				elif c is MeshInstance3D and c.mesh is TorusMesh:
					if pid.begins_with("pista:") or pid.begins_with("cache:"):
						c.visible = false
						var brilho = p.get_node_or_null("Destaque")
						if brilho == null:
							brilho = MeshInstance3D.new()
							brilho.name = "Destaque"
							var plano := PlaneMesh.new()
							plano.size = Vector2(1.15, 1.15)
							brilho.mesh = plano
							var mat := ShaderMaterial.new()
							mat.shader = preload("res://assets/shaders/destaque_item.gdshader")
							brilho.material_override = mat
							brilho.position.y = 0.035
							p.add_child(brilho)
						brilho.visible = p.position.distance_to(z.jogador.position) < 8.0
		if externo():
			for s in grandes:
				if not is_instance_valid(s):
					continue
				var base: Vector3 = s.global_position
				var jp: Vector3 = z.jogador.global_position
				var atras: bool = (base.x + base.z) > (jp.x + jp.z) + 0.5
				var centro: Vector2 = z.camera.unproject_position(base + Vector3(0, 1.5, 0))
				var tela: Vector2 = z.camera.unproject_position(jp + Vector3(0, 1, 0))
				s.visible = not (atras and absf(centro.x - tela.x) < 180.0 and absf(centro.y - tela.y) < 220.0)


# --- Missões ---

func objetivo() -> String:
	if ato3():
		if z.etapa == "ato3-estacao":
			if not feito("a3_sino"):
				return "Volte à plataforma e decida o que fazer com o sino."
			if not feito("a3_sobreviventes"):
				return "Abra a sala de espera e encontre quem ainda responde."
			return "Saia da estação. O caminho de volta ainda não acabou."
		if not feito("a3_intro"):
			return "Fale com Marina e siga para a estação de trem."
		if (feito("bandido_poupado") or feito("bandido_morto")) and not feito("a3_encontro_bandido"):
			return "Atravesse a estrada de cascalho até a estação."
		if not feito("a3_chegou"):
			return "Siga os trilhos até a plataforma da estação."
		if not feito("visitou_ato3-estacao"):
			return "Entre na estação e procure a sala de espera."
		if not feito("a3_sino"):
			return "Examine a corda do sino na plataforma."
		if not feito("a3_sobreviventes"):
			return "Volte à sala de espera."
		return "Leve a notícia de volta. O Ato 3 se encerra na plataforma."
	if ato2():
		if z.etapa == "ato2-clinica":
			return "Restabeleça a energia e ouça a gravação no rádio." if not z.enigmas.resolvido("clinica") else "Ouça a gravação no rádio do consultório."
		if submundo():
			return "Volte à rua e siga com Helena até a clínica."
		if not z.enigmas.resolvido("ponte"):
			return "Atravesse o rio com Helena.\nEquilibre as roldanas da ponte."
		if not z.marcas.has("marina"):
			return "Vá até a porta da clínica."
		if int(z.inventario.get("fusível", 0)) > 0 and int(z.inventario.get("antibióticos", 0)) > 0:
			return "Volte à porta da clínica."
		return "Encontre o fusível e os antibióticos.\nFusível %d/1 · Antibióticos %d/1" % [int(z.inventario.get("fusível", 0)), int(z.inventario.get("antibióticos", 0))]
	if submundo():
		return "Explore este lugar e volte à rua para continuar até o posto."
	if z.etapa == "interior":
		return ""
	if not feito("ouviu_grito"):
		return "Explore a cidade em busca de abrigo."
	if not z.enigmas.resolvido("cidade"):
		return "Alguém gritou por socorro no posto.\nAbra o portão da cidade. Pistas: %d/3" % _qtd_pistas("cidade")
	if not feito("mundo_corda"):
		if feito("mundo_pegou_corda"):
			return "Leve a corda até a margem do canal e estenda-a."
		if is_instance_valid(caixa) and caixa.position.distance_to(CAIXA_ALVO) < 0.1:
			return "Suba na caixa para pegar a corda."
		return "Empurre a caixa até o círculo amarelo\npara alcançar a corda do poste."
	if not feito("mundo_posto"):
		return "Afaste os infectados da entrada do posto.\nUse o painel do alarme, pedras [R] ou a faca [V]."
	if not z.enigmas.resolvido("estrada"):
		return "Ouça o rádio no pátio do posto para descobrir a senha.\nPistas: %d/2" % _qtd_pistas("estrada")
	return "Entre pela porta dos fundos e encontre Helena."


func _qtd_pistas(id: String) -> int:
	var n := 0
	for p in z.enigmas.pistas_de(id):
		if z.enigmas.tem_pista(p):
			n += 1
	return n


func missoes() -> Array:
	var lista: Array = []
	if ato3():
		lista.append(["PRINCIPAL", "O sino da estação", objetivo(), feito("a3_fim")])
		lista.append(["SECUNDÁRIA", "Antônio e Rita", "Encontre quem ainda está preso na sala de espera.", feito("a3_sobreviventes")])
	elif ato2():
		lista.append(["PRINCIPAL", "A clínica", objetivo(), false])
		if not feito("negociou_bandido"):
			lista.append(["SECUNDÁRIA", "Pedágio na ponte", "O homem de casaco vermelho cobra a passagem. Negocie ou lute.", false])
	elif z.etapa in ["interior", "noite", "manha", "fim"]:
		lista.append(["PRINCIPAL", "Uma noite no posto", "Prepare o abrigo com Helena: cama, luz, proteção e aquecimento.", z.etapa != "interior"])
	else:
		lista.append(["PRINCIPAL", "Gritos no posto", objetivo(), false])
	if feito("tomas_conheceu"):
		lista.append(["SECUNDÁRIA", "A insulina de Tomás", "Abra o armário da farmácia na cidade e leve a insulina a Tomás.", feito("tomas_insulina")])
		lista.append(["SECUNDÁRIA", "Uma lembrança", "Encontre a fotografia de Clara na casa abandonada perto do canal.", feito("tomas_foto")])
	else:
		lista.append(["SECUNDÁRIA", "Sobreviventes", "Explore a farmácia da cidade e a casa abandonada perto do canal.", feito("visitou_farmacia") and feito("visitou_casa")])
	if feito("mundo_posto") or z.etapa == "interior":
		lista.append(["SECUNDÁRIA", "O caderno de Antônio", "Encontre o caderno de Antônio dentro do posto.", feito("caderno")])
	return lista


func texto_missoes() -> String:
	var linhas: Array[String] = []
	for m in missoes():
		linhas.append("%s — %s%s\n%s" % [m[0], m[1], " (concluída)" if m[3] else "", m[2]])
	return "\n\n".join(linhas)


func guia() -> Node3D:
	var e = z.enigmas
	if submundo():
		if str(z.etapa) == "ato3-estacao":
			if not feito("a3_sobreviventes"):
				return e._buscar("mundo:sobreviventes")
			return e._buscar("mundo:sair")
		if _tipo_submundo() == "farmacia":
			for p in ["farmacia_agenda", "farmacia_quadro"]:
				if not e.tem_pista(p):
					return e._buscar("mundo:agenda" if p == "farmacia_agenda" else "mundo:quadro")
			if not e.resolvido("farmacia"):
				return e._buscar("mundo:armario")
		else:
			if not feito("casa_estante"):
				return e._buscar("mundo:movel")
			if not feito("casa_despensa"):
				return e._buscar("mundo:despensa")
		return e._buscar("mundo:sair")
	if not externo():
		return null
	if ato3():
		if not feito("a3_chegou"):
			return e._buscar("mundo:estacao")
		if not feito("a3_sino"):
			return e._buscar("mundo:sino_estacao")
		return e._buscar("mundo:estacao")
	if ato2():
		if not e.resolvido("ponte"):
			return e.guia()
		if not z.marcas.has("marina"):
			return e._buscar("clinica")
		for item in z.itens:
			if str(item.get_meta("tipo")) in ["fusível", "antibióticos"]:
				return item
		return e._buscar("clinica")
	if not feito("ouviu_grito"):
		return e._buscar("pista:cidade_lista")
	if not e.resolvido("cidade"):
		return e.guia()
	if not feito("mundo_corda"):
		if feito("mundo_pegou_corda"):
			return e._buscar("mundo:ancora")
		return caixa
	if not feito("mundo_posto"):
		if _guardas_na_entrada() > 0:
			return e._buscar("mundo:alarme")
		return e._buscar("mundo:posto")
	if not e.resolvido("estrada"):
		return e.guia()
	return e._buscar("entrada")


func nome_guia(g: Node3D) -> String:
	if g == null:
		return ""
	var id := str(g.get_meta("id", ""))
	if g in z.itens:
		return "Ir até um objeto"
	var texto := str(g.get_meta("acao", ""))
	if id == "saida_cidade":
		texto = "Portão da cidade"
	elif id == "entrada":
		texto = "Porta dos fundos"
	elif id == "helena":
		texto = "Helena"
	if texto != "":
		return "Ir até: " + texto
	return "Ir até o objetivo"


func _achar_bandido(id: String) -> Node:
	for inf in z.infectados.get_children():
		if is_instance_valid(inf) and bool(inf.get("bandido")) and str(inf.get_meta("mundo_id", "")) == id:
			return inf
	return null


func _tentar_negociacao() -> void:
	if feito("negociou_bandido") or z.fase != 0:
		return
	if z.marcas.get("mortos", {}).has("bandido_ponte"):
		z.marcas["negociou_bandido"] = true
		z.marcas["bandido_morto"] = true
		return
	var b = _achar_bandido("bandido_ponte")
	if b == null or not b.vivo:
		return
	if z.jogador.position.distance_to(b.position) > 5.4:
		return
	b.negociando = true
	b.alerta = 0.0
	if z.has_method("_abrir_negociacao"):
		z._abrir_negociacao()


func _eventos_ato3() -> void:
	if z.fase != 0:
		return
	if z.jogador.position.x > 46.0 and not feito("a3_chegou"):
		z.marcas["a3_chegou"] = true
		if z.has_method("mostrar"):
			z.mostrar("a3-03")
		z._salvar()
		return
	if (feito("bandido_poupado") or feito("bandido_morto")) and not feito("a3_encontro_bandido"):
		var b = _achar_bandido("bandido_retorno")
		if b != null and b.vivo and z.jogador.position.distance_to(b.position) < 4.4:
			b.negociando = true
			b.alerta = 0.0
			if z.has_method("mostrar"):
				z.mostrar("a3-02")


func migrar_salvamento() -> void:
	if int(z.marcas.get("mundo_versao", 0)) >= 1:
		return
	var etapa := str(z.etapa)
	# Saves anteriores à unificação mantêm os caminhos já percorridos.
	if etapa in ["estrada", "interior", "noite", "manha", "fim"] or etapa.begins_with("ato2"):
		z.marcas["en_cidade"] = true
		z.marcas["mundo_corda"] = true
		z.marcas["mundo_pegou_corda"] = true
		z.marcas["mundo_posto"] = true
		z.marcas["ouviu_grito"] = true
	z.marcas.erase("mundo_pos")
	z.marcas["mundo_versao"] = 1
