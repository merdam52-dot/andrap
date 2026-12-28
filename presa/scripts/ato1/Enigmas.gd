extends CanvasLayer
## Enigmas, pistas e sobrevivência dos Atos 1 e 2.
## O progresso fica em zona.marcas e é salvo junto com o jogo.

const Sombrios = preload("res://assets/visual/sombrios/integracao/AssetsSombrios.gd")
const Teclado = preload("res://scripts/ato1/Teclado.gd")
const Solda = preload("res://scripts/ato1/SoldaRadio.gd")
const N := 1
const L := 2
const S := 4
const O := 8

const DADOS := {
	"cidade": {
		"titulo": "O PORTÃO DOS MORADORES",
		"intro": "Os moradores trancaram a saída norte para impedir a entrada dos infectados. Encontre as pistas e descubra o código do cadeado.",
		"objetivo": "Abra o portão norte da cidade.",
		"sucesso": "O cadeado se abre. Você deixa o portão encostado para que outros moradores ainda possam passar. O caminho para o posto está livre.",
		"dicas": [
			"Leia o mural dos moradores, a lista de residentes e o aviso no ponto de ônibus.",
			"Conte apenas os moradores que continuavam presentes. No ponto de ônibus, procure a linha que vai para a ponte.",
			"Restaram 5 moradores, a linha da ponte é a 34 e quem chega sozinho bate 3 vezes. O código é 5-4-3."
		]
	},
	"estrada": {
		"titulo": "A MENSAGEM DE HELENA",
		"intro": "Helena está transmitindo pelo rádio a senha da porta dos fundos. Solde os fios do rádio abandonado no pátio para conseguir ouvi-la.",
		"objetivo": "Decifre a mensagem de rádio de Helena.",
		"sucesso": "A trava da porta dos fundos se abre.",
		"dicas": [
			"Solde cada fio no terminal indicado pelo esquema do rádio, deixando o AUX vazio. Depois, procure a tabela de frequências e o bilhete de Helena no pátio do posto.",
			"Já escureceu: some 2,3 à frequência do dia. Depois, subtraia 1 de cada número recebido.",
			"Sintonize em 103,5 MHz. A mensagem 8-3-9-5, subtraindo 1, forma 7-2-8-4."
		]
	},
	"interior": {
		"titulo": "CALOR PARA A NOITE",
		"intro": "A temperatura continua caindo. Antes de descansar, leve o gás do botijão até o aquecedor do depósito. Clique nos canos para girá-los.",
		"objetivo": "Ligue os canos do aquecedor.",
		"sucesso": "O gás chega ao aquecedor. Uma chama pequena ilumina o depósito, e Helena aproxima as mãos do calor.",
		"dicas": [
			"Leia o manual do aquecedor, na oficina ou perto do depósito.",
			"Comece pela entrada à esquerda, na fileira do meio. Os canos conectados ficam alaranjados.",
			"Siga para cima na primeira coluna, atravesse a fileira de cima até a terceira coluna, desça até a fileira de baixo e siga para a direita. Na última coluna, suba uma casa e saia pela direita."
		]
	},
	"ponte": {
		"titulo": "AS ROLDANAS DA PONTE",
		"intro": "Uma barreira fecha a ponte e a passarela. O mesmo mecanismo de contrapesos controla as duas travessias.",
		"objetivo": "Equilibre as roldanas para abrir a travessia.",
		"sucesso": "Os contrapesos se equilibram e as barreiras se levantam. Helena atravessa ao seu lado.",
		"dicas": [
			"Leia o caderno do vigia e a placa perto do rio, deste lado da ponte.",
			"Experimente valores para a roldana B. Para cada valor, calcule A e C e confira a soma.",
			"Com B em 2, A fica em 3 e C fica em 4. A soma é 3 + 2 + 4 = 9."
		]
	},
	"clinica": {
		"titulo": "ENERGIA PARA A CLÍNICA",
		"intro": "O fusível foi instalado, mas a energia ainda precisa ser distribuída. Ligue os circuitos necessários sem sobrecarregar o gerador.",
		"objetivo": "Restabeleça a energia da clínica.",
		"sucesso": "O gerador estabiliza. As luzes de emergência acendem e o rádio começa a funcionar.",
		"dicas": [
			"Leia as instruções de Marina na enfermaria e a anotação sobre o alarme, perto da entrada.",
			"Rádio e geladeira consomem 7 kW juntos. Faltam 5 kW. Não ligue o alarme externo.",
			"Há duas soluções: rádio, geladeira e aquecedor; ou rádio, geladeira, iluminação e monitor."
		]
	},
	"farmacia": {
		"titulo": "O ARMÁRIO DA FARMÁCIA",
		"intro": "O armário de medicamentos controlados tem uma fechadura numérica de três algarismos.",
		"objetivo": "Abra o armário da farmácia.",
		"sucesso": "O armário se abre. Ainda restam alguns medicamentos nas prateleiras.",
		"dicas": ["Leia a agenda do farmacêutico e o quadro de plantões.", "Use o número de caixas que restaram, o dia do plantão e a quantidade de frascos entregues.", "O código é 3-1-6."]
	},
	"deposito": {
		"titulo": "O ARMÁRIO DA OFICINA",
		"intro": "Antônio trancou parte dos materiais neste armário. Na porta há um bilhete: \"A senha é o ano em que abri este posto. Nasci em 1960 e abri o posto 14 anos antes de completar 50 anos.\"",
		"objetivo": "Abra o armário da oficina.",
		"sucesso": "Você abre o armário e encontra os materiais guardados por Antônio.",
		"dicas": ["Calcule em que ano Antônio completou 50 anos.", "Antônio completou 50 anos em 2010. Volte 14 anos.", "A senha é 1996."]
	}
}

const PISTAS := {
	"cidade_mural": ["cidade", "Mural dos moradores", "carta", "PORTÃO NORTE — O código tem três algarismos.\n1º: quantos moradores ainda estavam aqui no último registro.\n2º: último algarismo da linha de ônibus que vai para a ponte.\n3º: número de batidas de quem chega sozinho."],
	"cidade_lista": ["cidade", "Lista de residentes", "caderno", "Último registro da Rua das Acácias:\nCélia — presente; Jorge — foi para a estação\nMarta — presente; Paulo — presente\nRita — foi para a estação; Luís — presente\nAna — presente"],
	"cidade_onibus": ["cidade", "Aviso do ponto", "papelao", "Linha 12 — Centro\nLinha 34 — Ponte\nLinha 48 — Estação\n\nEscrito a giz: \"No portão, quem chega sozinho bate 3 vezes. Um grupo bate 4 vezes. Em caso de perigo, bata sem parar.\""],
	"estrada_frequencia": ["estrada", "Tabela de frequências", "carta", "Rádio do posto:\nDurante o dia: 101,2 MHz.\nDepois que escurece: 2,3 MHz acima da frequência do dia.\nHelena: \"Vou transmitir na frequência da noite.\""],
	"estrada_codigo": ["estrada", "Código de Helena", "caderno", "Bilhete de Helena: \"Meu pai me ensinou a esconder números somando 1 a cada algarismo. 1 vira 2, 2 vira 3. Para ler, subtraia 1 de cada algarismo.\""],
	"farmacia_agenda": ["farmacia", "Agenda do farmacêutico", "caderno", "Senha do armário:\n1º algarismo: caixas de insulina que restaram.\n2º: dia da semana do meu plantão (segunda = 1, terça = 2...).\n3º: número de frascos que entreguei ontem.\n\nRestaram 3 caixas de insulina."],
	"farmacia_quadro": ["farmacia", "Quadro de plantões", "carta", "Plantão do farmacêutico: segunda-feira.\nEntregas de ontem: 6 frascos.\nHoje: nenhuma entrega."],
	"interior_manual": ["interior", "Manual do aquecedor", "caderno", "Manual de Antônio: gire os canos até ligar o botijão, à esquerda da fileira do meio, ao aquecedor, à direita da mesma fileira. Desligue qualquer outro aparelho antes de abrir o gás. Os canos que recebem gás ficam alaranjados."],
	"ponte_caderno": ["ponte", "Caderno do vigia", "caderno", "Para abrir a travessia, ajuste as roldanas:\n• A roldana A deve ficar uma marca acima da B.\n• A roldana C deve marcar o dobro da B.\nCada roldana vai de 1 a 5."],
	"ponte_placa": ["ponte", "Placa do contrapeso", "carta", "Placa enferrujada: \"O mecanismo só libera as duas travessias quando a soma das marcas das três roldanas for igual a 9.\""],
	"clinica_instrucoes": ["clinica", "Instruções de Marina", "caderno", "Marina: \"O gerador só estabiliza com exatamente 12 kW. Precisamos do rádio e da geladeira de remédios. A iluminação da enfermaria e o aquecedor usam o mesmo disjuntor e não podem funcionar juntos.\""],
	"clinica_alarme": ["clinica", "Aviso do alarme", "carta", "Aviso na parede: \"Mantenha o ALARME EXTERNO desligado. O som atrai os infectados que ficam perto do rio.\""]
}

const CIRCUITOS := [
	["Rádio", 3], ["Geladeira de remédios", 4], ["Iluminação da enfermaria", 2],
	["Aquecedor", 5], ["Monitor", 3], ["Alarme externo", 3]
]
const SOLUCAO_CANOS := [
	[S | L, O | L, O | S, N | L],
	[O | N, N | S, N | S, S | L],
	[L | S, O | L, N | L, O | N]
]
const LETRAS := ["R", "A", "S", "O", "B", "T", "G", "I", "U", "C"]

var z: Node3D
var raiz: Control
var conteudo: VBoxContainer
var rolagem: ScrollContainer
var aberto := false
var tela := ""
var mensagem := ""
var mirando := false
var status_sobrevivencia: Label
var aviso_sangramento: Control
var _bloqueios: Array[Rect2] = []
var _salvamento := 0.0
var _aviso_frio := false
var inventario: RefCounted
var painel: PanelContainer


class Tubo extends Button:
	var mascara := 0
	var ativo := false

	func _draw() -> void:
		var c := size * 0.5
		var cor := Color("e0a15e") if ativo else Color("8d9186")
		var pontas := {1: Vector2(c.x, 0), 2: Vector2(size.x, c.y), 4: Vector2(c.x, size.y), 8: Vector2(0, c.y)}
		for bit in pontas:
			if mascara & int(bit):
				draw_line(c, pontas[bit], Color("171b18"), 25.0)
				draw_line(c, pontas[bit], cor, 15.0)
		draw_circle(c, 14.0, Color("171b18"))
		draw_circle(c, 9.0, cor)


func _ready() -> void:
	layer = 8
	raiz = Estilo.raiz(self)
	raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	var fundo := ColorRect.new()
	fundo.color = Color(0.015, 0.02, 0.025, 0.82)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(centro)
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(1580, 0)
	painel.add_theme_stylebox_override("panel", Estilo.caixa(Color("171a17"), Color("75664b"), 30))
	centro.add_child(painel)
	conteudo = VBoxContainer.new()
	conteudo.add_theme_constant_override("separation", 14)
	rolagem = ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	painel.add_child(rolagem)
	conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(conteudo)
	conteudo.minimum_size_changed.connect(_ajustar_rolagem, CONNECT_DEFERRED)
	raiz.visible = false


func _ajustar_rolagem() -> void:
	if rolagem and conteudo:
		var limite := raiz.size.y - 100.0
		rolagem.custom_minimum_size.y = minf(conteudo.get_combined_minimum_size().y, limite)


func iniciar() -> void:
	if not z.marcas.has("sv_iniciado"):
		z.marcas["sv_iniciado"] = true
		z.marcas["sv_bandagens"] = 1
		z.marcas["sv_tecido"] = 1
		z.marcas["sv_pedras"] = 2
		z.marcas["sv_frio"] = 15.0
		z.marcas["sv_sangrando"] = false


func valor(chave: String) -> int:
	iniciar()
	return int(z.marcas.get("sv_" + chave, 0))


func somar(chave: String, quantidade: int) -> void:
	z.marcas["sv_" + chave] = maxi(0, valor(chave) + quantidade)


func atual() -> String:
	if z.mundo != null and z.mundo.externo():
		if str(z.etapa) == "ato2-ponte":
			var r: String = z.mundo.regiao_em(z.jogador.position)
			if r == "ponte":
				return "ponte"
		match str(z.mundo.regiao_em(z.jogador.position)):
			"cidade":
				return "cidade"
			"canal":
				return ""
			"posto":
				return "estrada"
		return ""
	match str(z.etapa):
		"cidade":
			return "cidade"
		"estrada":
			return "estrada"
		"interior":
			return "interior"
		"ato2-ponte":
			return "ponte"
		"ato2-clinica":
			return "clinica"
	return ""


func resolvido(id: String) -> bool:
	return bool(z.marcas.get("en_" + id, false))


func tem_pista(id: String) -> bool:
	return bool(z.marcas.get("pista_" + id, false))


func pistas_de(id: String) -> Array:
	var lista: Array = []
	for p in PISTAS:
		if PISTAS[p][0] == id:
			lista.append(p)
	return lista


func todas_pistas(id: String) -> bool:
	for p in pistas_de(id):
		if not tem_pista(p):
			return false
	return true


func estado(id: String) -> Dictionary:
	var chave := "estado_" + id
	if not z.marcas.has(chave):
		var inicial := {}
		match id:
			"cidade":
				inicial = {"digitos": [0, 0, 0]}
			"estrada":
				inicial = {"frequencia": 1000, "palavra": ""}
			"interior":
				var canos: Array = []
				for linha in SOLUCAO_CANOS:
					for m in linha:
						canos.append(girar(int(m)))
				inicial = {"canos": canos}
			"ponte":
				inicial = {"roldanas": [1, 1, 1]}
			"clinica":
				inicial = {"circuitos": [false, false, false, false, false, false]}
		z.marcas[chave] = inicial
	return z.marcas[chave]


static func girar(m: int) -> int:
	return ((m << 1) & 15) | (1 if (m & 8) != 0 else 0)


# --- Objetos no mapa ---

func preparar_mapa() -> void:
	iniciar()
	mirando = false
	_bloqueios.clear()
	if z.mundo != null:
		if inventario != null:
			inventario.iniciar()
			inventario.restaurar_largados()
		if z.mundo.externo():
			_preparar_mundo()
			return
		if z.mundo.submundo():
			return
	var id := atual()
	if id == "":
		return
	if id == "ponte" and not resolvido("ponte"):
		_bloqueios = [Rect2(-4.7, 1.5, 3.4, 3.0), Rect2(5.3, 1.5, 2.4, 3.0)]
		for r in _bloqueios:
			z.obstaculos.append(r)
		z._criar_grade()
		for x in [-3.0, 6.5]:
			var barreira := Node3D.new()
			barreira.name = "BarreiraPonte"
			barreira.position = Vector3(x, 0, 4.6)
			z.mapa.add_child(barreira)
			Arte.ilustracao_posto(barreira, "cerca-x", Vector3.ZERO, 1.5 if x < 0 else 1.2)
			barreira.add_to_group("barreiras_ponte")

	var alcance := _alcancaveis()
	var locais := {}
	match id:
		"cidade":
			locais = {
				"cidade_mural": z._ponto_cidade(0.40, 0.55),
				"cidade_lista": z._ponto_cidade(0.62, 0.76),
				"cidade_onibus": z._ponto_cidade(0.36, 0.43),
				"cache": z._ponto_cidade(0.70, 0.53)
			}
		"estrada":
			locais = {
				"estrada_frequencia": Vector3(1.5, 0, -1.0),
				"estrada_codigo": Vector3(-6.0, 0, 5.0),
				"cache": Vector3(7.5, 0, 6.5)
			}
		"interior":
			locais = {
				"interior_manual": Vector3(2.0, 0, 0.0),
				"aquecedor": Vector3(1.8, 0, 3.0),
				"cache": Vector3(-4.5, 0, 6.8)
			}
		"ponte":
			locais = {
				"ponte_caderno": Vector3(-7.0, 0, 6.0),
				"ponte_placa": Vector3(3.0, 0, 6.0),
				"mecanismo": Vector3(-0.5, 0, 6.0),
				"cache": Vector3(8.5, 0, 9.0)
			}
		"clinica":
			locais = {
				"clinica_instrucoes": Vector3(-9.0, 0, -1.5),
				"clinica_alarme": Vector3(3.5, 0, 5.5),
				"energia": Vector3(-0.5, 0, -6.0),
				"cache": Vector3(5.0, 0, 1.0)
			}
	for chave in locais:
		var pos := _local(locais[chave], alcance)
		if PISTAS.has(chave):
			var dados: Array = PISTAS[chave]
			_criar_ponto("pista:" + str(chave), str(dados[1]), pos, str(dados[2]), "a9bfd0")
		elif chave == "cache":
			if not z.marcas.has("cache_" + id):
				_criar_ponto("cache:" + id, _nome_cache(id), pos, "mochila", "b5c58d")
		else:
			var nomes := {"aquecedor": "Aquecedor", "mecanismo": "Roldanas da ponte", "energia": "Quadro de energia"}
			var imagens := {"aquecedor": "lampiao", "mecanismo": "corrente", "energia": "fusivel"}
			_criar_ponto("enigma:" + id, str(nomes[chave]), pos, str(imagens[chave]), "d6b365")
	_atualizar_marcadores()


func _preparar_mundo() -> void:
	var grupos := {
		"cidade": {
			"cidade_mural": Vector3(-25.0, 0, -5.0),
			"cidade_lista": Vector3(-30.0, 0, 5.5),
			"cidade_onibus": Vector3(-16.5, 0, -3.5),
			"cache": Vector3(-19.0, 0, 8.0)
		},
		"estrada": {
			"estrada_frequencia": Vector3(8.0, 0, -2.0),
			"estrada_codigo": Vector3(18.0, 0, 1.0),
			"cache": Vector3(11.5, 0, 7.5)
		}
	}
	if z.mundo.ato2():
		grupos["ponte"] = {
			"ponte_caderno": Vector3(23.5, 0, 4.0),
			"ponte_placa": Vector3(27.5, 0, -5.0),
			"mecanismo": Vector3(26.0, 0, 0.0),
			"cache": Vector3(23.0, 0, -4.0)
		}
	for grupo in grupos:
		for chave in grupos[grupo]:
			var desejada: Vector3 = grupos[grupo][chave]
			var pos: Vector3 = z._posicao_livre(desejada)
			# Mantém as pistas na região planejada, mesmo antes de abrir os portões.
			var melhor := INF
			for dx in range(-6, 7):
				for dz in range(-6, 7):
					var p := Vector3(roundf(desejada.x * 2) / 2 + dx * 0.5, 0, roundf(desejada.z * 2) / 2 + dz * 0.5)
					if not z.livre(p) or z.mundo.regiao_em(p) != z.mundo.regiao_em(desejada):
						continue
					var ok := true
					for n in z.pontos + z.itens:
						if p.distance_to(n.position) < 1.8:
							ok = false
							break
					if ok and p.distance_squared_to(desejada) < melhor:
						melhor = p.distance_squared_to(desejada)
						pos = p
			if PISTAS.has(chave):
				var dados: Array = PISTAS[chave]
				_criar_ponto("pista:" + str(chave), str(dados[1]), pos, str(dados[2]), "a9bfd0")
			elif chave == "cache":
				if not z.marcas.has("cache_" + str(grupo)):
					_criar_ponto("cache:" + str(grupo), _nome_cache(grupo), pos, "mochila", "b5c58d")
			else:
				_criar_ponto("enigma:" + str(grupo), "Roldanas da ponte", pos, "corrente", "d6b365")
	_atualizar_marcadores()


func _alcancaveis() -> Dictionary:
	return _alcancaveis_de(z.jogador.position)


func _alcancaveis_de(origem: Vector3) -> Dictionary:
	var inicio: Vector2i = z._celula(origem)
	var vistos := {inicio: true}
	var fila: Array[Vector2i] = [inicio]
	var i := 0
	while i < fila.size():
		var c := fila[i]
		i += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if vistos.has(n) or not z.grade.is_in_boundsv(n) or z.grade.is_point_solid(n):
				continue
			vistos[n] = true
			fila.append(n)
	return vistos


func _local(desejada: Vector3, alcance: Dictionary) -> Vector3:
	var melhor: Vector3 = z._posicao_livre(desejada)
	var menor := INF
	for c in alcance:
		var p := Vector3(c.x * 0.5, 0, c.y * 0.5)
		var d := p.distance_squared_to(desejada)
		if d >= menor or not z.livre(p):
			continue
		var ok := true
		for n in z.pontos:
			if p.distance_to(n.position) < 2.2:
				ok = false
				break
		if ok:
			for n in z.itens:
				if p.distance_to(n.position) < 2.0:
					ok = false
					break
		if ok:
			menor = d
			melhor = p
	return melhor


func _criar_ponto(id: String, texto: String, pos: Vector3, imagem: String, cor: String) -> void:
	var n: Node3D = z._ponto(id, texto, pos, cor)
	var sprite := Sombrios.criar_sprite(n, imagem)
	var interior: bool = z.etapa in ["interior", "ato2-clinica"]
	if sprite and interior:
		sprite.scale *= 1.2
	for c in n.get_children():
		if c is Label3D:
			c.position.y = 1.25
			c.font_size = 32
			if interior:
				c.pixel_size *= 1.8
				c.position.y += 0.35


func _buscar(id: String) -> Node3D:
	for p in z.pontos:
		if is_instance_valid(p) and str(p.get_meta("id")) == id:
			return p
	return null


func _alvo_enigma(id: String) -> Node3D:
	match id:
		"cidade":
			return _buscar("saida_cidade")
		"estrada":
			return _buscar("mundo:radio")
		"interior":
			return _buscar("enigma:interior")
		"ponte":
			return _buscar("enigma:ponte")
		"clinica":
			return _buscar("enigma:clinica")
	return null


func _atualizar_marcadores() -> void:
	for p in z.pontos:
		if not is_instance_valid(p):
			continue
		var id := str(p.get_meta("id"))
		var texto := ""
		if id.begins_with("pista:"):
			var pista := id.trim_prefix("pista:")
			texto = str(PISTAS[pista][1])
			if tem_pista(pista):
				texto += " (lida)"
		elif id.begins_with("enigma:"):
			var enigma := id.trim_prefix("enigma:")
			texto = str(p.get_meta("acao"))
			if resolvido(enigma):
				texto += " (resolvido)"
		else:
			continue
		for c in p.get_children():
			if c is Label3D:
				c.text = texto


func interagir(p: Node3D) -> bool:
	var id := str(p.get_meta("id"))
	if id.begins_with("pista:"):
		var pista := id.trim_prefix("pista:")
		if not tem_pista(pista):
			z.marcas["pista_" + pista] = true
			z.audio.tocar("coleta-papel", -8.0)
			z._salvar()
		_atualizar_marcadores()
		_abrir("pista:" + pista)
		return true
	if id.begins_with("enigma:"):
		abrir_enigma(id.trim_prefix("enigma:"))
		return true
	if id.begins_with("cache:"):
		_abrir("cache:" + id.trim_prefix("cache:"))
		return true
	if id.begins_with("mundo:"):
		return z.mundo.interagir(p)
	var bloqueios := {"saida_cidade": "cidade", "entrada": "estrada", "radio": "clinica"}
	if bloqueios.has(id):
		var enigma := str(bloqueios[id])
		if not resolvido(enigma):
			abrir_enigma(enigma)
			return true
	if id == "helena" and z.etapa == "interior" and z.completo() and not resolvido("interior"):
		_abrir("aviso_helena")
		return true
	return false


func guia() -> Node3D:
	var id := atual()
	if id == "" or resolvido(id):
		return null
	for p in pistas_de(id):
		if not tem_pista(p):
			return _buscar("pista:" + str(p))
	return _alvo_enigma(id)


func nome_guia(g: Node3D) -> String:
	if g == null or not g.has_meta("id"):
		return ""
	var id := str(g.get_meta("id"))
	if id.begins_with("pista:"):
		return "Ir até: " + str(PISTAS[id.trim_prefix("pista:")][1])
	if id.begins_with("enigma:"):
		return "Ir até: " + str(g.get_meta("acao"))
	if id.begins_with("cache:"):
		return "Ir até: suprimentos"
	return ""


func atualizar_objetivo() -> void:
	var id := atual()
	if id != "" and not resolvido(id):
		var encontradas := 0
		var lista := pistas_de(id)
		for p in lista:
			if tem_pista(p):
				encontradas += 1
		var linha := "%s Pistas: %d/%d" % [DADOS[id]["objetivo"], encontradas, lista.size()]
		if z.objetivos.text == "":
			z.objetivos.text = linha
		else:
			z.objetivos.text += "\n" + linha
	atualizar_objetivo_sobrevivencia()


func atualizar_objetivo_sobrevivencia() -> void:
	if status_sobrevivencia:
		iniciar()
		var texto := "Frio %d%%    Bandagens %d    Pedras %d" % [int(z.marcas.get("sv_frio", 0.0)), valor("bandagens"), valor("pedras")]
		if bool(z.marcas.get("sv_sangrando", false)):
			texto += "    SANGRANDO"
		if status_sobrevivencia.text != texto:
			status_sobrevivencia.text = texto
		status_sobrevivencia.modulate = Color("ef8b70") if bool(z.marcas.get("sv_sangrando", false)) or float(z.marcas.get("sv_frio", 0.0)) >= 80.0 else Color.WHITE




# --- Interface ---

func _limpar() -> void:
	for c in conteudo.get_children():
		conteudo.remove_child(c)
		c.queue_free()


func _abrir(nova: String) -> void:
	if not aberto:
		if z.fase != z.Fase.EXPLORAR:
			return
		z.fase = z.Fase.PAUSA
		z.pendente = null
		z.jogador.parar()
		mirando = false
	aberto = true
	tela = nova
	mensagem = ""
	raiz.visible = true
	_render()
	_som_da_tela(nova)


func _som_da_tela(nova: String) -> void:
	var s = z.audio.narracao
	var arquivo := ""
	var texto := nova
	if nova.begins_with("enigma:"):
		var id := nova.trim_prefix("enigma:")
		var sons: Dictionary
		if resolvido(id):
			sons = {
				"cidade": "efeitos/porta-abrir.wav",
				"estrada": "narracao/tranca.ogg",
				"interior": "narracao/chama.ogg",
				"ponte": "narracao/polia.ogg",
				"clinica": "narracao/gerador.ogg",
				"farmacia": "efeitos/coleta-remedio.wav",
				"deposito": "efeitos/coleta-madeira.wav"
			}
			texto = str(DADOS[id]["sucesso"])
		else:
			sons = {
				"cidade": "narracao/tranca.ogg",
				"estrada": "narracao/radio.ogg",
				"interior": "narracao/vento.ogg",
				"ponte": "narracao/rio.ogg",
				"clinica": "narracao/fio.ogg",
				"farmacia": "narracao/tranca.ogg",
				"deposito": "efeitos/coleta-papel.wav"
			}
			texto = str(DADOS[id]["intro"])
		arquivo = str(sons.get(id, ""))
	elif nova.begins_with("pista:"):
		arquivo = "efeitos/coleta-papel.wav"
	elif nova.begins_with("cache:"):
		var sons := {
			"cidade": "efeitos/coleta-tecido.wav",
			"estrada": "narracao/tranca.ogg",
			"interior": "efeitos/coleta-papel.wav",
			"ponte": "efeitos/coleta-tecido.wav",
			"clinica": "efeitos/coleta-remedio.wav"
		}
		arquivo = str(sons.get(nova.trim_prefix("cache:"), ""))
	if arquivo != "":
		s.efeito(self, texto, arquivo, 0.65)


func fechar() -> void:
	if not aberto:
		return
	z.audio.narracao.parar(self)
	aberto = false
	raiz.visible = false
	z.fase = z.Fase.EXPLORAR
	z._salvar()


func abrir_enigma(id: String) -> void:
	_abrir("enigma:" + id)


func abrir_diario() -> void:
	_abrir("diario")


func abrir_mochila() -> void:
	abrir_inventario()


func abrir_inventario() -> void:
	if z.faca != null and z.faca.ativo:
		return
	if inventario:
		inventario.selecionado = ""
		inventario.origem_selecionada = ""
	_abrir("mochila")


func _input(event: InputEvent) -> void:
	if not aberto:
		if mirando and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			mirando = false
			z.avisar("Você guardou a pedra.")
			get_viewport().set_input_as_handled()
		return
	if Teclado.entrada(self, event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or (event.keycode == KEY_J and tela == "diario") or (event.keycode in [KEY_I, KEY_TAB] and tela == "mochila"):
			fechar()
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_E, KEY_F, KEY_C, KEY_Q, KEY_R, KEY_J, KEY_I, KEY_TAB, KEY_V]:
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index in [JOY_BUTTON_B, JOY_BUTTON_START]:
			fechar()
			get_viewport().set_input_as_handled()


func _texto(pai: Node, texto: String, tamanho: int = 23, cor: Color = Estilo.OSSO) -> Label:
	var l := Estilo.paragrafo(pai, texto, tamanho, cor)
	return l


func _botao(pai: Node, texto: String, acao: Callable, principal: bool = false, desativado: bool = false) -> Button:
	var b := Estilo.botao(pai, texto, acao, principal)
	b.custom_minimum_size = Vector2(0, 54)
	b.add_theme_font_size_override("font_size", 21)
	b.disabled = desativado
	return b


func _linha(pai: Node, separacao: int = 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separacao)
	pai.add_child(h)
	return h


func _coluna(pai: Node, largura: float = 0) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = largura
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	pai.add_child(v)
	return v


func _cartao(pai: Node, titulo: String, texto: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Estilo.caixa(Color("24251e"), Color("4e4939"), 16))
	pai.add_child(p)
	var v := _coluna(p)
	v.add_theme_constant_override("separation", 5)
	_texto(v, titulo, 22, Color("e8c997"))
	_texto(v, texto, 20)


func _rodape(id: String = "") -> void:
	if mensagem != "":
		_texto(conteudo, mensagem, 22, Color("f0d6a8"))
	var h := _linha(conteudo)
	if id != "" and not resolvido(id):
		var nivel := int(z.marcas.get("dica_" + id, 0))
		var total: int = DADOS[id]["dicas"].size()
		_botao(h, "Pedir uma dica (%d/%d)" % [nivel, total], func():
			z.marcas["dica_" + id] = mini(total, nivel + 1)
			z._salvar()
			_render()
		, false, nivel >= total)
	_botao(h, "Voltar à exploração [Esc]", fechar, true)


func _mudou() -> void:
	mensagem = ""
	_render()


func _render() -> void:
	_limpar()
	if tela.begins_with("enigma:"):
		_render_enigma(tela.trim_prefix("enigma:"))
	elif tela.begins_with("pista:"):
		var p := tela.trim_prefix("pista:")
		_titulo(str(PISTAS[p][1]).to_upper())
		_cartao(conteudo, "Pista anotada no diário [J]", str(PISTAS[p][3]))
		var id := str(PISTAS[p][0])
		if todas_pistas(id) and not resolvido(id):
			_texto(conteudo, "Você encontrou todas as pistas deste local. Agora pode resolver o enigma.")
		_rodape()
	elif tela.begins_with("cache:"):
		_render_cache(tela.trim_prefix("cache:"))
	elif tela == "diario":
		_render_diario()
	elif tela == "mochila":
		inventario.renderizar()
	elif tela == "mundo:caixa":
		_render_caixa()
	elif tela == "aviso_helena":
		_titulo("AINDA ESTÁ MUITO FRIO")
		_texto(conteudo, "Helena: \"A cama está pronta, mas meus pés estão congelando. Você consegue ligar o aquecedor do depósito? Antônio deixou um manual em algum lugar aqui dentro.\"", 26)
		_rodape()


func _titulo(texto: String) -> void:
	Estilo.texto(conteudo, texto, 48, Color("e8c997"), true)


func _render_enigma(id: String) -> void:
	_titulo(str(DADOS[id]["titulo"]))
	if resolvido(id):
		_texto(conteudo, str(DADOS[id]["sucesso"]), 26)
		if id == "clinica":
			_texto(conteudo, _resultado_clinica(), 24)
		_rodape()
		return
	_texto(conteudo, str(DADOS[id]["intro"]), 23)
	var corpo := _linha(conteudo, 30)
	var esquerda := _coluna(corpo, 620)
	esquerda.size_flags_stretch_ratio = 1.0
	var direita := _coluna(corpo, 780)
	direita.size_flags_stretch_ratio = 1.2
	if id == "estrada" and not Solda.pronto(self):
		esquerda.custom_minimum_size.x = 480
		esquerda.size_flags_stretch_ratio = 1.0
		direita.custom_minimum_size.x = 960
		direita.size_flags_stretch_ratio = 2.0
	if id == "estrada" and not Solda.pronto(self):
		_texto(esquerda, "ESQUEMA DE LIGAÇÃO", 22, Color("e8c997"))
		var soldas_atuais: Array = estado(id).get("soldas", [false, false, false, false])
		for i in Solda.FIOS.size():
			var fio: Dictionary = Solda.FIOS[i]
			var marca := "   — soldado" if bool(soldas_atuais[i]) else ""
			Estilo.texto(esquerda, "%s  →  %s%s" % [fio["nome"], fio["terminal"], marca], 25, Color(str(fio["cor"])))
		_texto(esquerda, "AUX  →  não conectar", 23, Estilo.SUAVE)
	_texto(esquerda, "PISTAS ENCONTRADAS", 22, Color("a9bfd0"))
	var faltam := 0
	for p in pistas_de(id):
		if tem_pista(p):
			_cartao(esquerda, str(PISTAS[p][1]), str(PISTAS[p][3]))
		else:
			faltam += 1
	if faltam > 0:
		_texto(esquerda, "Ainda há %d pista(s) para encontrar nesta área. Um brilho discreto indica os objetos que você pode examinar." % faltam, 21, Estilo.SUAVE)
	var nivel := int(z.marcas.get("dica_" + id, 0))
	if nivel > 0:
		_cartao(esquerda, "Dica %d" % nivel, str(DADOS[id]["dicas"][nivel - 1]))
	match id:
		"cidade":
			_render_codigo(direita)
		"estrada":
			_render_radio(direita)
		"interior":
			_render_canos(direita)
		"ponte":
			_render_ponte(direita)
		"clinica":
			_render_energia(direita)
		"farmacia", "deposito":
			Teclado.renderizar(self, direita, id)
	_rodape(id)


func _seletor(pai: Node, nome: String, numero: int, minimo: int, maximo: int, mudar: Callable) -> void:
	var v := _coluna(pai)
	var l := _texto(v, nome, 22, Color("e8c997"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_botao(v, "+", func(): mudar.call(minimo if numero >= maximo else numero + 1))
	var n := Estilo.texto(v, str(numero), 64, Estilo.OSSO, true)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_botao(v, "−", func(): mudar.call(maximo if numero <= minimo else numero - 1))


func _render_codigo(pai: Node) -> void:
	Teclado.renderizar(self, pai, "cidade")


func _render_radio(pai: Node) -> void:
	var e := estado("estrada")
	if not bool(e.get("radio_soldado", false)):
		_texto(pai, "O rádio está com os fios soltos. Selecione um fio e clique no terminal para soldar.", 23)
		var solda := Solda.new()
		solda.e = self
		solda.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pai.add_child(solda)
		solda.aviso = _texto(pai, "Não ligue nada ao terminal AUX: ele está danificado.", 20, Estilo.SUAVE)
		return
	var f := int(e["frequencia"])
	_texto(pai, "1. Sintonize o rádio", 25, Color("e8c997"))
	var h := _linha(pai, 10)
	for delta in [-10, -1]:
		_botao(h, "−1" if delta == -10 else "−0,1", _ajustar_frequencia.bind(delta))
	var l := Estilo.texto(h, ("%.1f MHz" % (float(f) / 10.0)).replace(".", ","), 44, Estilo.OSSO, true)
	l.custom_minimum_size.x = 230
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for delta in [1, 10]:
		_botao(h, "+1" if delta == 10 else "+0,1", _ajustar_frequencia.bind(delta))
	var diferenca := absi(f - 1035)
	var sinal := "Sinal claro" if diferenca == 0 else ("Sinal fraco entre chiados" if diferenca <= 5 else ("Há uma voz muito distante" if diferenca <= 15 else "Apenas chiado"))
	_texto(pai, sinal, 21, Color("a9c58b") if diferenca == 0 else Estilo.SUAVE)
	if diferenca != 0:
		_texto(pai, "O rádio vai de 100,0 a 108,0 MHz.", 20, Estilo.SUAVE)
		return
	_cartao(pai, "Helena (rádio)", "\"...se for você, a senha da porta dos fundos é 8-3-9-5. Use a mesma regra do meu bilhete para ler os números. Desculpe pelo código. Alguém tentou entrar antes de você chegar.\"")
	_texto(pai, "2. Digite a senha na trava", 25, Color("e8c997"))
	Teclado.renderizar(self, pai, "estrada")


func _ajustar_frequencia(delta: int) -> void:
	var e := estado("estrada")
	e["frequencia"] = clampi(int(e["frequencia"]) + delta, 1000, 1080)
	mensagem = ""
	_render()


func canos_conectados() -> Dictionary:
	var canos: Array = estado("interior")["canos"]
	var conectados := {}
	if (int(canos[4]) & O) == 0:
		return conectados
	var fila: Array[int] = [4]
	conectados[4] = true
	var direcoes := [[N, S, 0, -1], [L, O, 1, 0], [S, N, 0, 1], [O, L, -1, 0]]
	while not fila.is_empty():
		var i: int = fila.pop_front()
		@warning_ignore("integer_division")
		var x := i % 4
		@warning_ignore("integer_division")
		var y := i / 4
		for d in direcoes:
			if (int(canos[i]) & int(d[0])) == 0:
				continue
			var nx: int = x + int(d[2])
			var ny: int = y + int(d[3])
			if nx < 0 or nx >= 4 or ny < 0 or ny >= 3:
				continue
			var j := ny * 4 + nx
			if not conectados.has(j) and (int(canos[j]) & int(d[1])) != 0:
				conectados[j] = true
				fila.append(j)
	return conectados


func _render_canos(pai: Node) -> void:
	var e := estado("interior")
	var conectados := canos_conectados()
	var h := _linha(pai, 8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var entrada := _coluna(h, 100)
	entrada.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	entrada.alignment = BoxContainer.ALIGNMENT_CENTER
	_texto(entrada, "BOTIJÃO →", 19, Color("e8c997"))
	var grade := GridContainer.new()
	grade.columns = 4
	grade.add_theme_constant_override("h_separation", 0)
	grade.add_theme_constant_override("v_separation", 0)
	h.add_child(grade)
	for i in 12:
		var t := Tubo.new()
		t.custom_minimum_size = Vector2(132, 132)
		t.focus_mode = Control.FOCUS_NONE
		t.mascara = int(e["canos"][i])
		t.ativo = conectados.has(i)
		t.add_theme_stylebox_override("normal", Estilo.caixa(Color("292b25"), Color("45463b"), 0))
		t.add_theme_stylebox_override("hover", Estilo.caixa(Color("3b3c30"), Color("a18b62"), 0))
		t.add_theme_stylebox_override("pressed", Estilo.caixa(Color("3b3c30"), Color("a18b62"), 0))
		t.tooltip_text = "Girar cano"
		t.pressed.connect(func():
			e["canos"][i] = girar(int(e["canos"][i]))
			z._salvar()
			_mudou()
		)
		grade.add_child(t)
	var saida := _coluna(h, 130)
	saida.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	saida.alignment = BoxContainer.ALIGNMENT_CENTER
	_texto(saida, "→ AQUECEDOR", 19, Color("e8c997"))
	_botao(pai, "Abrir o gás", func():
		if not tem_pista("interior_manual"):
			_erro("Você não conhece este aquecedor. Procure o manual de Antônio antes de abrir o gás.")
			return
		var c := canos_conectados()
		if c.has(7) and (int(e["canos"][7]) & L) != 0:
			_concluir("interior")
		else:
			_erro("O gás ainda não chega ao aquecedor. Você fecha o registro antes que haja vazamento.")
	, true)


func _render_ponte(pai: Node) -> void:
	var e := estado("ponte")
	_texto(pai, "Ajuste as três roldanas para equilibrar o contrapeso.", 24)
	var h := _linha(pai, 24)
	var soma := 0
	for i in 3:
		soma += int(e["roldanas"][i])
		_seletor(h, "Roldana " + ["A", "B", "C"][i], int(e["roldanas"][i]), 1, 5, func(v):
			e["roldanas"][i] = v
			_mudou()
		)
	_texto(pai, "Soma atual: %d" % soma, 25, Color("e8c997"))
	_botao(pai, "Acionar o mecanismo", func():
		var r: Array = e["roldanas"]
		if int(r[0]) == 3 and int(r[1]) == 2 and int(r[2]) == 4:
			_concluir("ponte")
		else:
			_erro("As roldanas travam e voltam a parar. Confira as anotações do vigia e a placa do contrapeso.")
	, true)


func carga() -> int:
	var total := 0
	var c: Array = estado("clinica")["circuitos"]
	for i in CIRCUITOS.size():
		if bool(c[i]):
			total += int(CIRCUITOS[i][1])
	return total


func _render_energia(pai: Node) -> void:
	var e := estado("clinica")
	var total := carga()
	_texto(pai, "Carga do gerador: %d / 12 kW" % total, 30, Color("ef8b70") if total > 12 else Color("e8c997"))
	var barra := ProgressBar.new()
	barra.max_value = 18
	barra.value = total
	barra.show_percentage = false
	barra.custom_minimum_size.y = 18
	pai.add_child(barra)
	for i in CIRCUITOS.size():
		var ligado := bool(e["circuitos"][i])
		var b := _botao(pai, "%s     %s   —   %d kW" % ["[LIGADO]" if ligado else "[desligado]", CIRCUITOS[i][0], CIRCUITOS[i][1]], func():
			e["circuitos"][i] = not bool(e["circuitos"][i])
			mensagem = ""
			_render()
		, ligado)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_botao(pai, "Ligar o gerador", func():
		var c: Array = e["circuitos"]
		if not todas_pistas("clinica"):
			_erro("Marina pediu que você leia as instruções dela e o aviso perto da entrada antes de ligar o gerador.")
		elif bool(c[5]):
			_erro("O alarme externo está selecionado. Ligá-lo atrairia os infectados do rio.")
		elif bool(c[2]) and bool(c[3]):
			_erro("A iluminação e o aquecedor usam o mesmo disjuntor. Escolha apenas um deles.")
		elif not bool(c[0]) or not bool(c[1]):
			_erro("O rádio e a geladeira de remédios precisam receber energia.")
		elif carga() != 12:
			_erro("O gerador não estabiliza com %d kW. A carga precisa ser de exatamente 12 kW." % carga())
		else:
			if bool(c[3]):
				z.marcas["clinica_calor"] = true
				z.conforto = mini(10, z.conforto + 1)
				z.marcas["sv_frio"] = 0.0
			elif bool(c[2]):
				z.marcas["clinica_luz"] = true
				z.vida = minf(100.0, z.vida + 30.0)
				z.marcas["sv_sangrando"] = false
				somar("bandagens", 1)
			else:
				z.marcas["clinica_luz"] = true
			_concluir("clinica")
	, true)


func _resultado_clinica() -> String:
	if z.marcas.has("clinica_calor"):
		return "Você escolheu aquecer a clínica. Helena ajuda a família de Antônio a se acomodar perto do aquecedor."
	return "Você escolheu iluminar a enfermaria. Com o monitor funcionando, Marina cuida dos seus ferimentos e lhe dá uma bandagem."


func _erro(texto: String) -> void:
	mensagem = texto
	z.audio.tocar("ui-erro", -12.0)
	z._salvar()
	_render()


func _concluir(id: String) -> void:
	if resolvido(id):
		return
	z.marcas["en_" + id] = true
	_som_da_tela("enigma:" + id)
	if id == "ponte":
		for r in _bloqueios:
			z.obstaculos.erase(r)
		_bloqueios.clear()
		for b in z.mapa.get_children():
			if b.is_in_group("barreiras_ponte"):
				b.queue_free()
		z._criar_grade()
	elif id == "interior":
		z.marcas["sv_frio"] = 0.0
		z.conforto = mini(10, z.conforto + 1)
	elif id == "clinica":
		var fundo := z.mapa.get_node_or_null("FundoIlustrado") as MeshInstance3D
		if fundo:
			(fundo.material_override as ShaderMaterial).set_shader_parameter("brilho", 1.3)
	if id in ["farmacia"]:
		z.mundo._criar_remedios()
	elif id == "deposito":
		z._item("deposito-tabuas", "tabua", 2, Vector3(5.0, 0, -5.0))
		z._item("deposito-corrente", "corrente", 1, Vector3(6.5, 0, -4.5))
		z._item("deposito-pilhas", "pilha", 2, Vector3(4.2, 0, -6.5))
	if z.mundo != null:
		z.mundo.atualizar_barreiras()
	mensagem = ""
	_atualizar_marcadores()
	z._salvar()
	_render()


func _render_caixa() -> void:
	_titulo("EMPURRAR A CAIXA")
	_texto(conteudo, "Leve a caixa até o círculo amarelo, junto ao poste, para alcançar a corda. Desvie do barril. Você também pode empurrar a caixa andando contra ela.", 24)
	var h := _linha(conteudo, 12)
	var direcoes := [
		["↗  Para o fundo", Vector3(0, 0, -1)],
		["↘  Para a direita", Vector3(1, 0, 0)],
		["↖  Para a esquerda", Vector3(-1, 0, 0)],
		["↙  Para a frente", Vector3(0, 0, 1)]
	]
	for d in direcoes:
		var dir: Vector3 = d[1]
		_botao(h, str(d[0]), func():
			fechar()
			z.mundo.empurrar(dir)
		, false, not z.mundo.pode_empurrar(dir))
	_botao(conteudo, "Voltar a caixa ao início", func():
		fechar()
		z.mundo.reiniciar_caixa()
	)
	_rodape()


# --- Exploração e escolhas ---

func _nome_cache(id: String) -> String:
	return str({
		"cidade": "Suprimentos de uma família",
		"estrada": "Porta-malas abandonado",
		"interior": "Reserva de Antônio",
		"ponte": "Mochila do vigia",
		"clinica": "Armário de curativos"
	}.get(id, "Suprimentos"))


func _render_cache(id: String) -> void:
	_titulo(_nome_cache(id).to_upper())
	match id:
		"cidade":
			_texto(conteudo, "Debaixo de uma lona há duas latas de comida e panos limpos. Um bilhete diz: \"Saí para buscar água. Se encontrar isto, por favor, deixe alguma coisa para meus filhos.\"", 25)
			_opcao_cache(id, "levar", "Levar tudo — 2 comidas e 2 tecidos")
			_opcao_cache(id, "dividir", "Dividir — 1 comida e 1 tecido")
			_opcao_cache(id, "deixar", "Deixar tudo e acrescentar 1 comida — Helena fica sabendo da sua atitude", z.comida < 1)
		"estrada":
			_texto(conteudo, "O porta-malas está preso. Você pode abri-lo devagar, aproveitando só o que está ao alcance, ou forçar a tampa. Forçar faz muito barulho e atrai infectados próximos.", 25)
			_opcao_cache(id, "silencio", "Abrir em silêncio — 1 tecido e 2 pedras")
			_opcao_cache(id, "barulho", "Forçar a tampa — 3 munições, 2 tecidos e 1 comida; atrai infectados")
		"interior":
			_texto(conteudo, "Antônio deixou uma pequena reserva com a etiqueta: \"Para quem precisar passar a noite.\"", 25)
			_opcao_cache(id, "guardar", "Guardar para a viagem — 2 comidas")
			_opcao_cache(id, "preparar", "Preparar uma refeição com Helena — recupera 35 de fome e 15 de vida; aumenta o conforto de Helena")
			_opcao_cache(id, "deixar", "Deixar a reserva para outros viajantes — aumenta o conforto de Helena")
		"ponte":
			_texto(conteudo, "A mochila do vigia contém um kit de primeiros socorros e uma bolsa com pedras e panos. Só há espaço para levar uma das partes sem abandonar seus equipamentos.", 25)
			_opcao_cache(id, "socorro", "Levar o kit — 2 bandagens")
			_opcao_cache(id, "distracao", "Levar a bolsa — 4 pedras e 2 tecidos")
		"clinica":
			_texto(conteudo, "Restam poucos curativos neste armário. Marina usa estes materiais para tratar quem chega à clínica.", 25)
			_opcao_cache(id, "levar", "Levar os curativos — 2 bandagens")
			_opcao_cache(id, "deixar", "Deixar os curativos para os pacientes — Marina agradece")
	_botao(conteudo, "Voltar sem mexer [Esc]", fechar)


func _opcao_cache(id: String, escolha: String, texto: String, desativado: bool = false) -> void:
	_botao(conteudo, texto, escolher_cache.bind(id, escolha), false, desativado)


func escolher_cache(id: String, escolha: String) -> void:
	if z.marcas.has("cache_" + id):
		return
	if id == "cidade" and escolha == "deixar" and z.comida < 1:
		return
	z.marcas["cache_" + id] = escolha
	var texto := ""
	match id + ":" + escolha:
		"cidade:levar":
			z.comida += 2
			somar("tecido", 2)
			texto = "Você leva tudo. O bilhete continua debaixo da lona."
		"cidade:dividir":
			z.comida += 1
			somar("tecido", 1)
			texto = "Você divide os suprimentos e cobre novamente o que ficou."
		"cidade:deixar":
			z.comida -= 1
			z.conforto = mini(10, z.conforto + 1)
			texto = "Você deixa mais uma lata. Mais tarde, terá uma história para contar a Helena."
		"estrada:silencio":
			somar("tecido", 1)
			somar("pedras", 2)
			texto = "Você abre o porta-malas sem fazer barulho."
		"estrada:barulho":
			z.municao += 3
			somar("tecido", 2)
			z.comida += 1
			z.audio.tocar("porta-abrir", -3.0)
			for inf in z.infectados.get_children():
				if inf.vivo and not inf.get_meta("decorativo", false) and inf.position.distance_to(z.jogador.position) < 14.0:
					inf.alertar()
			texto = "A tampa se abre com um estrondo. Os infectados próximos ouviram você!"
		"interior:guardar":
			z.comida += 2
			texto = "Você guarda duas latas para a viagem da manhã."
		"interior:preparar":
			z.fome = minf(100.0, z.fome + 35.0)
			z.vida = minf(100.0, z.vida + 15.0)
			z.conforto = mini(10, z.conforto + 1)
			texto = "Helena divide a refeição em duas canecas. Por alguns minutos, vocês esquecem o frio."
		"interior:deixar":
			z.conforto = mini(10, z.conforto + 1)
			texto = "Helena: \"Antônio deixou isso para quem chegasse depois. Gosto de saber que ainda vai estar aqui.\""
		"ponte:socorro":
			somar("bandagens", 2)
			texto = "Você leva o kit de primeiros socorros."
		"ponte:distracao":
			somar("pedras", 4)
			somar("tecido", 2)
			texto = "Você leva as pedras e os panos. Use R para jogar uma pedra e distrair infectados."
		"clinica:levar":
			somar("bandagens", 2)
			texto = "Você leva os últimos curativos do armário."
		"clinica:deixar":
			z.conforto = mini(10, z.conforto + 1)
			texto = "Marina: \"Obrigada. Nunca sabemos quantas pessoas vão bater nesta porta.\""
	z.audio.tocar("coleta-geral", -8.0)
	var p := _buscar("cache:" + id)
	if p:
		z.pontos.erase(p)
		p.queue_free()
	fechar()
	z.avisar(texto)


func solidariedade() -> int:
	var total := 0
	for id in ["cidade", "interior", "clinica"]:
		if str(z.marcas.get("cache_" + id, "")) in ["deixar", "dividir"]:
			total += 1
	return total


func recompensa_clinica() -> void:
	if z.marcas.has("recompensa_solidariedade"):
		return
	z.marcas["recompensa_solidariedade"] = true
	if solidariedade() > 0:
		somar("bandagens", 1)
		z.comida += 1


# --- Sobrevivência ---

func ferir() -> void:
	iniciar()
	if not bool(z.marcas.get("sv_sangrando", false)):
		z.marcas["sv_sangrando"] = true
		z.avisar("Você está sangrando! Abra a mochila [I] e use uma bandagem.")


func recuperar() -> void:
	iniciar()
	z.marcas["sv_sangrando"] = false
	z.marcas["sv_frio"] = minf(float(z.marcas.get("sv_frio", 0.0)), 20.0)
	_aviso_frio = false


func atualizar(dt: float) -> void:
	iniciar()
	var frio := float(z.marcas.get("sv_frio", 0.0))
	var externo: bool = z.etapa in ["cidade", "estrada", "ato2-ponte"]
	if externo:
		var protecao := 0.5 if inventario != null and inventario.equipado("corpo") == "casaco" else 1.0
		frio += dt * 0.30 * protecao
	elif z.etapa == "interior" and not resolvido("interior"):
		frio += dt * 0.08
	else:
		frio -= dt * 2.0
	frio = clampf(frio, 0.0, 100.0)
	z.marcas["sv_frio"] = frio
	if frio >= 80.0 and not _aviso_frio:
		_aviso_frio = true
		z.avisar("Você está com muito frio. Use a mochila [I] para se aquecer com tecido ou entre em um abrigo.")
	elif frio < 60.0:
		_aviso_frio = false
	var perda := 0.0
	if bool(z.marcas.get("sv_sangrando", false)):
		perda += 0.5
	if frio >= 100.0:
		perda += 0.4
	if perda > 0.0:
		z.vida = maxf(0.0, z.vida - perda * dt)
		if z.vida <= 0.0:
			z._morrer("Você perdeu forças por causa do sangramento." if bool(z.marcas.get("sv_sangrando", false)) else "Você não resistiu ao frio.")
			return
	_salvamento += dt
	if _salvamento >= 15.0:
		_salvamento = 0.0
		z._salvar()


func _render_mochila() -> void:
	iniciar()
	_titulo("MOCHILA")
	var sangrando := bool(z.marcas.get("sv_sangrando", false))
	_texto(conteudo, "Vida %d    Fome %d    Frio %d%%    %s" % [int(z.vida), int(z.fome), int(z.marcas["sv_frio"]), "Você está sangrando." if sangrando else "Sem sangramento."], 25)
	_texto(conteudo, "Comida %d    Munição %d    Bandagens %d    Tecido %d    Pedras %d" % [z.comida, z.municao, valor("bandagens"), valor("tecido"), valor("pedras")], 23, Color("e8c997"))
	_texto(conteudo, "Do lado de fora, o frio aumenta com o tempo. O frio extremo e o sangramento tiram vida. Lugares aquecidos reduzem o frio.", 21, Estilo.SUAVE)
	_botao(conteudo, "Usar bandagem — para o sangramento e recupera 20 de vida", func():
		if valor("bandagens") > 0:
			somar("bandagens", -1)
			z.marcas["sv_sangrando"] = false
			z.vida = minf(100.0, z.vida + 20.0)
			z.audio.tocar("coleta-tecido", -8.0)
			mensagem = "Você fez um curativo."
			z._salvar()
			_render()
	, true, valor("bandagens") <= 0 or (not sangrando and z.vida >= 100.0))
	_botao(conteudo, "Fazer uma bandagem — usa 2 tecidos", func():
		if valor("tecido") >= 2:
			somar("tecido", -2)
			somar("bandagens", 1)
			z.audio.tocar("coleta-tecido", -8.0)
			mensagem = "Você fez uma bandagem."
			z._salvar()
			_render()
	, false, valor("tecido") < 2)
	_botao(conteudo, "Proteger-se do frio — usa 1 tecido e reduz o frio em 45", func():
		if valor("tecido") > 0:
			somar("tecido", -1)
			z.marcas["sv_frio"] = maxf(0.0, float(z.marcas["sv_frio"]) - 45.0)
			z.audio.tocar("coleta-tecido", -8.0)
			mensagem = "Você enrola o tecido nas mãos e no pescoço."
			z._salvar()
			_render()
	, false, valor("tecido") < 1 or float(z.marcas["sv_frio"]) <= 0.0)
	_botao(conteudo, "Comer — recupera 40 de fome e reduz o frio em 10", func():
		z._comer()
		mensagem = "Você comeu alguma coisa."
		_render()
	, false, z.comida <= 0 or z.fome >= 100.0)
	var pode_dividir: bool = z.helena != null and is_instance_valid(z.helena) and not z.marcas.has("dividiu_" + str(z.etapa))
	if z.helena != null and is_instance_valid(z.helena):
		_botao(conteudo, "Dividir comida com Helena — usa 1 comida e aumenta o conforto dela", func():
			if z.comida > 0 and not z.marcas.has("dividiu_" + str(z.etapa)):
				z.comida -= 1
				z.marcas["dividiu_" + str(z.etapa)] = true
				z.conforto = mini(10, z.conforto + 1)
				mensagem = "Helena: \"Você também precisa comer... obrigada por pensar em mim.\""
				z._salvar()
				_render()
		, false, not pode_dividir or z.comida <= 0)
	_botao(conteudo, "Jogar uma pedra [R] — distrai os infectados próximos", func():
		fechar()
		preparar_pedra()
	, false, valor("pedras") <= 0)
	_rodape()


func _render_diario() -> void:
	_titulo("DIÁRIO")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 650)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	conteudo.add_child(scroll)
	var v := _coluna(scroll)
	_texto(v, "MISSÕES", 26, Color("e8c997"))
	for m in z.mundo.missoes():
		_cartao(v, "%s — %s%s" % [m[0], m[1], " (concluída)" if m[3] else ""], str(m[2]))
	_texto(v, "PISTAS", 26, Color("e8c997"))
	var id := atual()
	var ordem: Array = []
	if id != "":
		ordem.append(id)
	for outro in DADOS:
		if outro != id:
			ordem.append(outro)
	var algum := false
	for enigma in ordem:
		var encontradas: Array = []
		for p in pistas_de(enigma):
			if tem_pista(p):
				encontradas.append(p)
		if encontradas.is_empty():
			continue
		algum = true
		_texto(v, str(DADOS[enigma]["titulo"]) + (" — resolvido" if resolvido(enigma) else ""), 26, Color("e8c997"))
		for p in encontradas:
			_cartao(v, str(PISTAS[p][1]), str(PISTAS[p][3]))
	if not algum:
		_texto(v, "Você ainda não encontrou pistas. Examine os objetos com marcadores azuis.", 24)
	_texto(v, "DECISÕES", 26, Color("e8c997"))
	var decisoes := {
		"cidade": {"levar": "Você levou todos os suprimentos de uma família.", "dividir": "Você dividiu os suprimentos deixados por uma família.", "deixar": "Você deixou comida para uma família na cidade."},
		"estrada": {"silencio": "Você abriu o porta-malas do posto em silêncio.", "barulho": "Você forçou o porta-malas e atraiu infectados."},
		"interior": {"guardar": "Você guardou a reserva de Antônio para a viagem.", "preparar": "Você preparou uma refeição com Helena.", "deixar": "Você deixou a reserva de Antônio para outros viajantes."},
		"ponte": {"socorro": "Você levou o kit de primeiros socorros do vigia.", "distracao": "Você levou as pedras e os panos do vigia."},
		"clinica": {"levar": "Você levou os últimos curativos da clínica.", "deixar": "Você deixou os curativos para os pacientes de Marina."}
	}
	var registrou := false
	for chave in decisoes:
		var escolha := str(z.marcas.get("cache_" + chave, ""))
		if decisoes[chave].has(escolha):
			_texto(v, "• " + str(decisoes[chave][escolha]), 21)
			registrou = true
	if not registrou:
		_texto(v, "Suas decisões durante a exploração aparecerão aqui.", 21, Estilo.SUAVE)
	_rodape()


func preparar_pedra() -> void:
	if z.fase != z.Fase.EXPLORAR:
		return
	if valor("pedras") <= 0:
		z.avisar("Você não tem pedras para jogar.")
		z.audio.tocar("ui-erro", -12.0)
		return
	mirando = true
	z.avisar("Clique em um lugar a até 9 metros para jogar a pedra. Esc ou botão direito cancela.")


func jogar_pedra(destino: Vector3) -> bool:
	if valor("pedras") <= 0:
		return false
	var origem: Vector3 = z.jogador.position
	destino.y = 0
	if origem.distance_to(destino) > 9.0:
		destino = origem + (destino - origem).normalized() * 9.0
	destino = z._posicao_livre(destino)
	somar("pedras", -1)
	mirando = false
	var atraidos := 0
	for inf in z.infectados.get_children():
		if inf.vivo and not inf.get_meta("decorativo", false) and inf.position.distance_to(destino) < 10.0:
			inf.distrair(destino)
			atraidos += 1
	z.avisar("A pedra bate no chão. %d infectado(s) vão investigar o barulho." % atraidos if atraidos > 0 else "A pedra bate no chão. Nenhum infectado próximo reagiu.")
	z._salvar()
	return true
