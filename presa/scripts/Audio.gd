extends Node
## Ambientes, música e efeitos sonoros. Licenças em assets/audio/presa/licencas/.

const BASE := "res://assets/audio/presa/"

var ambiente_atual := ""
var musica_atual := ""
var ultimo_efeito := ""

var _cache := {}
var _variacoes := {}
var _pares := {}
var _efeitos: Array[AudioStreamPlayer] = []
var _ativo := false
var _iniciado := false
var _local_atual := "cidade"
var _local_processado := "cidade"
var _mapa_anterior := 0
var _combate := 0.0
var _gemido := 5.0
var _alerta_espera := 0.0
var _batimento := 0.0
var _porta := -1.0
var _passo_anterior := -1
var _alertas := {}
var _modal_anterior := false
var _reducao := 0.0
var _hover_espera := 0.0
var _ultimo_ui := {}
var _atrasados: Array[Dictionary] = []
var _tempo_musica := 18.0
var _saida_musica := 1.0
var _ultima_musica := ""
var _conversava := false
var narracao: Node
var _musica_na_conversa := false


func _ready() -> void:
	narracao = preload("res://scripts/SomNarracao.gd").new()
	narracao.name = "SomNarracao"
	add_child(narracao)
	for tipo in ["ambiente", "musica"]:
		var lista: Array[AudioStreamPlayer] = []
		for i in 2:
			var p := AudioStreamPlayer.new()
			p.name = "%s%d" % [tipo, i]
			p.volume_db = -80.0
			add_child(p)
			lista.append(p)
		_pares[tipo] = {"players": lista, "indice": -1, "ganhos": [0.0, 0.0]}
	for i in 20:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_efeitos.append(p)
	get_tree().node_added.connect(_novo_no)
	_conectar_existentes.call_deferred()


func _conectar_existentes() -> void:
	if not is_inside_tree():
		return
	var z := get_parent()
	for n in z.find_children("*", "BaseButton", true, false):
		_novo_no(n)


func _novo_no(n: Node) -> void:
	if not n is BaseButton or n.has_meta("audio_conectado"):
		return
	var z := get_parent()
	if z == null or not z.is_ancestor_of(n):
		return
	n.set_meta("audio_conectado", true)
	var b := n as BaseButton
	b.pressed.connect(_clique.bind(b))
	b.mouse_entered.connect(_passar.bind(b))
	b.focus_entered.connect(_passar.bind(b))


func _clique(b: BaseButton) -> void:
	var texto := ""
	if b is Button:
		texto = (b as Button).text.to_lower()
	if texto.begins_with("continuar") or texto.begins_with("1.") or texto.begins_with("2.") or texto.begins_with("3."):
		tocar("ui-confirmar", -12.0)
	elif texto.begins_with("voltar") or texto.begins_with("fechar"):
		tocar("ui-voltar", -12.0)
	else:
		tocar("ui-clique", -12.0)


func _passar(b: BaseButton) -> void:
	if _hover_espera > 0.0 or b.disabled or not b.is_visible_in_tree():
		return
	_hover_espera = 0.12
	tocar("ui-mover", -22.0)


func _carregar(caminho: String) -> AudioStream:
	if not _cache.has(caminho):
		_cache[caminho] = load(BASE + caminho)
	return _cache[caminho]


func iniciar_ambiente() -> void:
	_ativo = true


func parar_ambiente() -> void:
	_ativo = false
	if narracao:
		narracao.parar()
	_mudar("ambiente", "")
	_mudar("musica", "")


func _mudar(tipo: String, caminho: String) -> void:
	var atual := ambiente_atual if tipo == "ambiente" else musica_atual
	if atual == caminho:
		return
	if tipo == "ambiente":
		ambiente_atual = caminho
	else:
		musica_atual = caminho
	var par: Dictionary = _pares[tipo]
	if caminho == "":
		par["indice"] = -1
		return
	var novo := 0
	if int(par["indice"]) >= 0:
		novo = 1 - int(par["indice"])
	elif float(par["ganhos"][0]) > float(par["ganhos"][1]):
		novo = 1
	var p: AudioStreamPlayer = par["players"][novo]
	p.stop()
	var stream := _carregar(caminho) as AudioStreamOggVorbis
	stream.loop = tipo == "ambiente"
	p.stream = stream
	p.volume_db = -80.0
	par["ganhos"][novo] = 0.0
	par["indice"] = novo
	p.play()


func _variacao(grupo: String, quantidade: int) -> String:
	var anterior := int(_variacoes.get(grupo, 0))
	var escolhida := randi_range(1, quantidade)
	if escolhida == anterior:
		escolhida = escolhida % quantidade + 1
	_variacoes[grupo] = escolhida
	return "%s-%02d" % [grupo, escolhida]


func _interior() -> bool:
	return _local_atual in ["posto", "clinica"]


func coletar(tipo: String, volume: float = -6.0) -> void:
	var efeito := "coleta-geral"
	match tipo:
		"comida", "sopa":
			efeito = "coleta-comida"
		"corrente", "fusível", "fusivel", "pilha":
			efeito = "coleta-corrente"
		"tabua":
			efeito = "coleta-madeira"
		"municao":
			efeito = "coleta-municao"
		"papelao", "caderno", "carta", "memoria_cidade":
			efeito = "coleta-papel"
		"remedio", "remedios", "antibióticos", "antibioticos":
			efeito = "coleta-remedio"
		"cobertor", "almofada", "mochila":
			efeito = "coleta-tecido"
	tocar(efeito, volume)


func tocar(nome: String, volume: float = 0.0) -> void:
	_atualizar_local()
	var efeito := nome
	match nome:
		"passo":
			var superficie := "concreto"
			if _local_atual == "posto":
				superficie = "madeira"
			elif _local_atual == "clinica":
				superficie = "clinica"
			efeito = _variacao("passo-" + superficie, 4)
		"tiro":
			efeito = _variacao("tiro-interno" if _interior() else "tiro-externo", 3)
		"coleta":
			efeito = "coleta-geral"
		"alerta":
			efeito = "infectado-alerta"
		"gemido":
			efeito = _variacao("infectado-gemido", 3)
	if efeito.begins_with("ui-"):
		var agora := Time.get_ticks_msec()
		if _ultimo_ui.has(efeito) and agora - int(_ultimo_ui[efeito]) < 100:
			return
		_ultimo_ui[efeito] = agora
	var stream := _carregar("efeitos/%s.wav" % efeito)
	if stream == null:
		push_warning("Efeito sonoro não encontrado: " + efeito)
		return
	var p: AudioStreamPlayer = null
	for candidato in _efeitos:
		if not candidato.playing:
			p = candidato
			break
	if p == null:
		p = _efeitos[0]
		for candidato in _efeitos:
			if candidato.volume_db < p.volume_db:
				p = candidato
	p.stop()
	p.stream = stream
	p.volume_db = volume
	p.pitch_scale = randf_range(0.96, 1.04) if nome in ["passo", "tiro", "gemido"] else 1.0
	p.play()
	ultimo_efeito = efeito


func depois(nome: String, atraso: float, volume: float = 0.0) -> void:
	_atrasados.append({"nome": nome, "tempo": atraso, "volume": volume})


func _atualizar_local() -> void:
	var z := get_parent()
	if z == null:
		return
	var etapa = z.get("etapa")
	_local_atual = "cidade"
	if etapa != null:
		if etapa in ["interior", "noite", "manha", "fim"]:
			_local_atual = "posto"
		elif etapa in ["ato2-clinica", "ato2-fim"]:
			_local_atual = "clinica"


func _process(dt: float) -> void:
	var z := get_parent()
	if z == null:
		return
	_hover_espera -= dt
	for i in range(_atrasados.size() - 1, -1, -1):
		_atrasados[i]["tempo"] -= dt
		if float(_atrasados[i]["tempo"]) <= 0.0:
			var e: Dictionary = _atrasados[i]
			_atrasados.remove_at(i)
			tocar(str(e["nome"]), float(e["volume"]))

	var anterior := _local_processado
	_atualizar_local()
	_local_processado = _local_atual
	var principal: bool = z.get("etapa") != null
	var menu: bool = z.get("jogador") == null
	var explorando := false
	var conversando := false
	var pausado := false
	var romance := false
	var combate := false
	var perigo := 0.0

	if not menu:
		var fase = z.get("fase")
		if principal:
			explorando = fase == 0
			conversando = fase == 1
			pausado = fase == 2
		else:
			explorando = fase == 1
			conversando = fase == 0 or fase == 2
		var dialogo = z.get("dialogo")
		if dialogo != null and is_instance_valid(dialogo) and dialogo.visible:
			conversando = true
		if principal and conversando:
			var cena := str(z.get("_cena_atual"))
			romance = cena in ["06", "07", "10", "11", "12", "13a", "13b"] or cena.begins_with("09")
		var helena = z.get("helena")
		if not principal and helena != null and is_instance_valid(helena):
			var tela = helena.get("tela")
			if tela != null and is_instance_valid(tela) and tela.visible:
				conversando = true
				romance = true

		var mapa = z.get("mapa")
		if mapa != null and is_instance_valid(mapa):
			var id: int = mapa.get_instance_id()
			if _mapa_anterior != 0 and id != _mapa_anterior:
				if anterior != _local_atual and (anterior in ["posto", "clinica"] or _local_atual in ["posto", "clinica"]):
					tocar("porta-abrir", -7.0)
					_porta = 1.2
				_alertas.clear()
				_combate = 0.0
			_mapa_anterior = id

		var jogador = z.get("jogador")
		var infectados = z.get("infectados")
		_alerta_espera -= dt
		var proximos: Array = []
		if jogador != null and is_instance_valid(jogador) and infectados != null:
			for inf in infectados.get_children():
				if not is_instance_valid(inf) or not inf.get("vivo") or inf.get_meta("decorativo", false):
					continue
				var distancia: float = inf.position.distance_to(jogador.position)
				var alerta: bool = float(inf.get("alerta")) > 0.35
				var chave: int = inf.get_instance_id()
				if alerta and not bool(_alertas.get(chave, false)) and explorando:
					if _alerta_espera <= 0.0 and not bool(inf.get("bandido")):
						tocar("alerta", -7.0)
						_alerta_espera = 1.5
				_alertas[chave] = alerta
				if alerta and distancia < 12.0:
					combate = true
					perigo = maxf(perigo, clampf(1.0 - distancia / 8.0, 0.0, 1.0))
				if distancia < 14.0 and not bool(inf.get("bandido")):
					proximos.append(inf)

			if explorando and jogador.movendo and jogador.animador:
				var ap: AnimationPlayer = jogador.animador
				if ap.current_animation in ["Walk", "Run"]:
					var duracao := ap.get_animation(ap.current_animation).length
					var passo := int(fmod(ap.current_animation_position, duracao) / duracao * 2.0)
					if _passo_anterior == -1 or passo != _passo_anterior:
						tocar("passo", -20.0 if jogador.furtivo else -10.0)
					_passo_anterior = passo
			else:
				_passo_anterior = -1

			if principal and explorando:
				_batimento -= dt
				if (perigo > 0.35 or float(z.get("vida")) < 35.0) and _batimento <= 0.0:
					tocar("coracao", -15.0)
					_batimento = lerpf(1.1, 0.6, perigo)

		if explorando:
			_gemido -= dt
			if _gemido <= 0.0:
				_gemido = randf_range(6.0, 12.0)
				if not proximos.is_empty():
					var inf = proximos[randi() % proximos.size()]
					var d: float = inf.position.distance_to(jogador.position)
					tocar("gemido", lerpf(-9.0, -20.0, clampf(d / 14.0, 0.0, 1.0)))

		var modal = z.get("modal")
		if not principal:
			var ui = z.get("ui")
			modal = ui.get("modal") if ui != null else null
		var aberto: bool = modal != null and is_instance_valid(modal) and modal.visible
		if aberto != _modal_anterior:
			if _iniciado:
				tocar("ui-abrir" if aberto else "ui-fechar", -12.0)
			_modal_anterior = aberto

	if _porta >= 0.0:
		_porta -= dt
		if _porta < 0.0:
			tocar("porta-fechar", -10.0)

	if combate and explorando:
		_combate = 2.5
	elif explorando:
		_combate = maxf(0.0, _combate - dt)

	if _ativo:
		_mudar("ambiente", "ambientes/ambiente-%s.ogg" % _local_atual)
		_atualizar_musica(dt, romance, combate, conversando)
	_iniciado = true

	var alvo_reducao := 0.0
	if conversando:
		alvo_reducao = -8.0
	if pausado:
		alvo_reducao = -8.0
	_reducao = move_toward(_reducao, alvo_reducao, dt * 6.0)

	for tipo in _pares:
		var par: Dictionary = _pares[tipo]
		for i in 2:
			var p: AudioStreamPlayer = par["players"][i]
			var alvo := 1.0 if i == int(par["indice"]) else 0.0
			var velocidade := 0.35 if tipo == "musica" else 0.7
			var ganhos: float = move_toward(float(par["ganhos"][i]), alvo, dt * velocidade)
			par["ganhos"][i] = ganhos
			var base := -1.0 if tipo == "ambiente" else -20.0 + _reducao
			if tipo == "musica":
				# Termina cada trecho musical com uma saída suave.
				base += linear_to_db(maxf(0.001, _saida_musica))
			p.volume_db = linear_to_db(maxf(0.001, sin(ganhos * PI * 0.5))) + base
			if ganhos <= 0.0 and alvo == 0.0 and p.playing:
				p.stop()


# A ambiência permanece. A música entra em trechos curtos, separados por
# intervalos longos, e não recomeça enquanto a mesma conversa continua.
func _atualizar_musica(dt: float, romance: bool, combate: bool, conversando: bool) -> void:
	_tempo_musica -= dt
	if conversando and not _conversava:
		_musica_na_conversa = musica_atual != ""
	elif not conversando and _conversava:
		_musica_na_conversa = false
		if musica_atual == "":
			_tempo_musica = clampf(_tempo_musica, 12.0, 35.0)
	if musica_atual != "":
		if conversando and not _conversava:
			# Ao iniciar uma conversa, deixa a música terminar mais cedo.
			_tempo_musica = minf(_tempo_musica, 8.0)
		_saida_musica = clampf(_tempo_musica / 4.0, 0.0, 1.0)
		if _tempo_musica <= 0.0:
			var par: Dictionary = _pares["musica"]
			for i in 2:
				var p: AudioStreamPlayer = par["players"][i]
				p.stop()
				p.volume_db = -80.0
				par["ganhos"][i] = 0.0
			_mudar("musica", "")
			_tempo_musica = randf_range(35.0, 60.0)
	elif _tempo_musica <= 0.0:
		if conversando and _musica_na_conversa:
			# O restante da conversa fica apenas com os sons do ambiente.
			_tempo_musica = 12.0
		else:
			var escolha := "tensao"
			if romance:
				escolha = "romance"
			elif combate and not conversando:
				escolha = "combate"
			if escolha == _ultima_musica:
				escolha = "tensao" if escolha == "romance" else "romance"
			_ultima_musica = escolha
			_saida_musica = 1.0
			_mudar("musica", "musica/musica-%s.ogg" % escolha)
			_tempo_musica = 24.0 if conversando else randf_range(28.0, 38.0)
			if conversando:
				_musica_na_conversa = true
	_conversava = conversando
