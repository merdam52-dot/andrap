extends RefCounted
## Inventário em grade: proximidades, equipamentos e mochila.

const Sombrios = preload("res://assets/visual/sombrios/integracao/AssetsSombrios.gd")
const COLUNAS := 6
const CELULA := 76

# Tamanho na grade, peso por unidade, máximo por pilha e descrição.
const DADOS := {
	"faca": [1, 2, 0.4, 1, "Faca de cozinha. Equipe nas mãos e aproxime-se por trás de um infectado. Pressione V."],
	"pistola": [2, 1, 0.9, 1, "Equipe e pressione F para mirar e atirar. Use somente em último recurso. O disparo atrai infectados de longe."],
	"casaco": [2, 2, 1.4, 1, "Casaco grosso. Quando vestido, reduz pela metade o frio ao ar livre."],
	"municao": [1, 1, 0.03, 6, "Cartuchos para a pistola. Cada tiro faz muito barulho."],
	"comida": [1, 1, 0.4, 3, "Comida enlatada. Recupera 40 de fome."],
	"remedio": [1, 1, 0.2, 3, "Medicamento. Recupera 40 de vida."],
	"bandagens": [1, 1, 0.1, 3, "Para o sangramento e recupera 20 de vida."],
	"tecido": [1, 1, 0.1, 4, "Dois tecidos fazem uma bandagem. Um tecido protege do frio."],
	"pedras": [1, 1, 0.2, 5, "Jogue com R para atrair infectados para outro lugar."],
	"papelao": [2, 2, 0.5, 2, "Isola a cama do chão frio."],
	"almofada": [2, 1, 0.4, 1, "Almofada para a cama de Helena."],
	"cobertor": [2, 2, 1.0, 2, "Mantém Helena aquecida durante a noite."],
	"lampiao": [1, 2, 0.8, 1, "Ilumina o abrigo quando tem pilhas."],
	"pilha": [1, 1, 0.1, 4, "Pilhas para o lampião."],
	"tabua": [1, 3, 1.5, 2, "Madeira para reforçar a porta do abrigo."],
	"corrente": [1, 2, 1.2, 1, "Corrente para prender a porta."],
	"sopa": [1, 1, 0.4, 3, "Sopa em lata. Recupera 50 de fome e reduz o frio."],
	"caderno": [1, 1, 0.2, 1, "Caderno do Seu Antônio. Ele levou a família para a clínica."],
	"corda": [2, 1, 0.8, 1, "Corda resistente. Leve até a margem do canal para montar uma travessia."],
	"insulina": [1, 1, 0.1, 1, "Medicamento de Tomás, o sobrevivente acampado perto do canal."],
	"fotografia": [1, 1, 0.05, 1, "Fotografia de Clara, filha de Tomás."],
	"fusível": [1, 1, 0.2, 1, "Fusível do gerador da clínica."],
	"antibióticos": [1, 1, 0.2, 3, "Antibióticos que a Dra. Marina precisa."],
	"carta": [1, 1, 0.05, 1, "Carta de Antônio para Marina."]
}

var z: Node3D
var e: CanvasLayer
var selecionado := ""
var origem_selecionada := ""


class Arrastavel extends PanelContainer:
	var dados := {}
	var destino := ""
	var inventario: RefCounted

	func _get_drag_data(_pos: Vector2) -> Variant:
		if dados.is_empty():
			return null
		var previa := Label.new()
		previa.text = str(dados.get("nome", ""))
		previa.add_theme_font_override("font", load("res://assets/fonts/DMSans-Regular.ttf"))
		previa.add_theme_font_size_override("font_size", 22)
		previa.add_theme_color_override("font_color", Color("f2ebdc"))
		previa.add_theme_color_override("font_outline_color", Color.BLACK)
		previa.add_theme_constant_override("outline_size", 8)
		set_drag_preview(previa)
		return dados

	func _can_drop_data(_pos: Vector2, data: Variant) -> bool:
		return data is Dictionary and data.has("tipo") and destino != ""

	func _drop_data(_pos: Vector2, data: Variant) -> void:
		inventario.transferir.call_deferred(str(data["origem"]), str(data["tipo"]), str(data.get("id", "")), destino)

	func _gui_input(event: InputEvent) -> void:
		if dados.is_empty():
			return
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if event.double_click:
					if str(dados["origem"]) == "chao":
						inventario.transferir.call_deferred("chao", str(dados["tipo"]), str(dados.get("id", "")), "mochila")
					elif str(dados["origem"]) == "equipamento":
						inventario.transferir.call_deferred("equipamento", str(dados["tipo"]), "", "mochila")
					else:
						inventario.selecionado = str(dados["tipo"])
						inventario.origem_selecionada = "mochila"
						inventario.usar_selecionado.call_deferred()
				else:
					inventario.selecionar.call_deferred(str(dados["origem"]), str(dados["tipo"]), str(dados.get("id", "")))
				accept_event()
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				inventario.selecionar(str(dados["origem"]), str(dados["tipo"]), str(dados.get("id", "")))
				inventario.usar_selecionado.call_deferred()
				accept_event()


func iniciar() -> void:
	e.iniciar()
	if not z.marcas.has("equipamentos"):
		z.marcas["equipamentos"] = {"maos": "pistola", "corpo": ""}
		z.inventario["pistola"] = 1


func nome(tipo: String) -> String:
	var itens: Dictionary = Sombrios.ler_json("itens.json")
	if itens.has(tipo):
		return str(itens[tipo]["name"])
	return str(z.NOMES.get(tipo, tipo)).capitalize()


func dados(tipo: String) -> Array:
	return DADOS.get(tipo, [1, 1, 0.3, 3, "Objeto encontrado durante a exploração."])


func quantidade(tipo: String) -> int:
	match tipo:
		"municao":
			return int(z.municao)
		"comida":
			return int(z.comida)
		"bandagens", "tecido", "pedras":
			return int(e.valor(tipo))
	return int(z.inventario.get(tipo, 0))


func alterar(tipo: String, delta: int) -> void:
	var novo := maxi(0, quantidade(tipo) + delta)
	match tipo:
		"municao":
			z.municao = novo
		"comida":
			z.comida = novo
		"bandagens", "tecido", "pedras":
			z.marcas["sv_" + tipo] = novo
		_:
			z.inventario[tipo] = novo
	if tipo == "faca":
		z.marcas["faca"] = novo > 0
	if novo == 0:
		for slot in z.marcas.get("equipamentos", {}):
			if str(z.marcas["equipamentos"][slot]) == tipo:
				z.marcas["equipamentos"][slot] = ""


func equipado(slot: String) -> String:
	return str(z.marcas.get("equipamentos", {}).get(slot, ""))


func slot_de(tipo: String) -> String:
	if tipo in ["faca", "pistola"]:
		return "maos"
	if tipo == "casaco":
		return "corpo"
	return ""


func linhas() -> int:
	return 6 if bool(z.marcas.get("mochila_ampliada", false)) else 5


func tipos() -> Array:
	var lista: Array = []
	for t in ["municao", "comida", "bandagens", "tecido", "pedras"]:
		if quantidade(t) > 0:
			lista.append(t)
	for t in z.inventario:
		if not str(t) in lista and int(z.inventario[t]) > 0:
			lista.append(str(t))
	return lista


func distribuir(extra: String = "", qtd_extra: int = 0) -> Dictionary:
	var contagem := {}
	for t in tipos():
		contagem[t] = quantidade(t)
	if extra != "":
		contagem[extra] = int(contagem.get(extra, 0)) + qtd_extra
	var pilhas: Array = []
	for t in contagem:
		var q := int(contagem[t])
		if t in [equipado("maos"), equipado("corpo")]:
			q -= 1
		var limite := int(dados(t)[3])
		while q > 0:
			var n := mini(q, limite)
			var d := dados(t)
			pilhas.append({"tipo": t, "qtd": n, "w": int(d[0]), "h": int(d[1])})
			q -= n
	pilhas.sort_custom(func(a, b):
		var aa := int(a["w"]) * int(a["h"])
		var bb := int(b["w"]) * int(b["h"])
		if aa != bb:
			return aa > bb
		return str(a["tipo"]) < str(b["tipo"])
	)
	var altura := linhas()
	var ocupado := {}
	var cabe := true
	for p in pilhas:
		var colocado := false
		var orientacoes := [[int(p["w"]), int(p["h"])]]
		if int(p["w"]) != int(p["h"]):
			orientacoes.append([int(p["h"]), int(p["w"])])
		for o in orientacoes:
			if colocado:
				break
			for y in range(altura - int(o[1]) + 1):
				if colocado:
					break
				for x in range(COLUNAS - int(o[0]) + 1):
					var livre := true
					for yy in int(o[1]):
						for xx in int(o[0]):
							if ocupado.has(Vector2i(x + xx, y + yy)):
								livre = false
					if livre:
						for yy in int(o[1]):
							for xx in int(o[0]):
								ocupado[Vector2i(x + xx, y + yy)] = true
						p["x"] = x
						p["y"] = y
						p["w"] = int(o[0])
						p["h"] = int(o[1])
						colocado = true
						break
		if not colocado:
			cabe = false
	return {"cabe": cabe, "pilhas": pilhas}


func cabe(tipo: String, qtd: int) -> bool:
	iniciar()
	return bool(distribuir(tipo, qtd)["cabe"])


func area() -> String:
	if str(z.etapa) in ["cidade", "estrada", "ato2-ponte"]:
		return "mundo"
	return str(z.etapa).trim_prefix("ato2-") if str(z.etapa) in ["ato2-farmacia", "ato2-casa"] else str(z.etapa)


func restaurar_largados() -> void:
	var lista: Array = z.marcas.get("itens_largados", [])
	for d in lista:
		if str(d["area"]) == area():
			z._item(str(d["id"]), str(d["tipo"]), int(d["qtd"]), Vector3(float(d["x"]), 0, float(d["z"])))


func proximos() -> Array:
	var lista: Array = []
	for item in z.itens:
		if is_instance_valid(item) and not item.is_queued_for_deletion():
			var d: float = z.jogador.position.distance_to(item.position)
			if d <= 2.6:
				lista.append(item)
	lista.sort_custom(func(a, b): return z.jogador.position.distance_to(a.position) < z.jogador.position.distance_to(b.position))
	return lista


func item_perto() -> Node3D:
	var lista := proximos()
	if not lista.is_empty() and z.jogador.position.distance_to(lista[0].position) < 1.9:
		return lista[0]
	return null


func _buscar_item(id: String) -> Node3D:
	for item in z.itens:
		if is_instance_valid(item) and str(item.get_meta("id")) == id:
			return item
	return null


func pegar(item: Node3D) -> bool:
	if item == null or not is_instance_valid(item) or not item in z.itens:
		return false
	iniciar()
	var tipo := str(item.get_meta("tipo"))
	var qtd := int(item.get_meta("qtd"))
	var slot := slot_de(tipo)
	var anterior := equipado(slot) if slot != "" else ""
	var auto_equipar := slot != "" and (anterior == "" or tipo == "faca") and quantidade(tipo) == 0
	if auto_equipar:
		z.marcas["equipamentos"][slot] = tipo
	if not cabe(tipo, qtd):
		if auto_equipar:
			z.marcas["equipamentos"][slot] = anterior
		e.mensagem = "Mochila cheia. Largue ou use algum item para abrir espaço."
		z.audio.tocar("ui-erro", -10)
		z.avisar(e.mensagem)
		return false
	z._coletar(item)
	return true


func largar(tipo: String) -> void:
	if quantidade(tipo) <= 0:
		return
	var qtd := mini(quantidade(tipo), int(dados(tipo)[3]))
	# Larga primeiro o que está guardado; se só houver o equipamento, desequipa.
	alterar(tipo, -qtd)
	var numero := int(z.marcas.get("contador_largados", 0)) + 1
	z.marcas["contador_largados"] = numero
	var id := "largado_%d" % numero
	var angulo := float(numero) * 2.4
	var pos: Vector3 = z._posicao_livre(z.jogador.position + Vector3(cos(angulo), 0, sin(angulo)) * 0.8)
	if not z.marcas.has("itens_largados"):
		z.marcas["itens_largados"] = []
	z.marcas["itens_largados"].append({"id": id, "tipo": tipo, "qtd": qtd, "area": area(), "x": pos.x, "z": pos.z})
	z._item(id, tipo, qtd, pos)
	z.audio.tocar("coleta-geral", -12)
	e.mensagem = "Você largou: %s." % nome(tipo)


func remover_largado(id: String) -> void:
	var lista: Array = z.marcas.get("itens_largados", [])
	for i in range(lista.size() - 1, -1, -1):
		if str(lista[i]["id"]) == id:
			lista.remove_at(i)


func equipar(tipo: String) -> void:
	var slot := slot_de(tipo)
	if slot == "" or quantidade(tipo) <= 0:
		e.mensagem = "Este item não pode ser equipado."
		return
	var anterior := equipado(slot)
	if anterior == tipo:
		return
	z.marcas["equipamentos"][slot] = tipo
	if not bool(distribuir()["cabe"]):
		z.marcas["equipamentos"][slot] = anterior
		e.mensagem = "Não há espaço na mochila para guardar o equipamento atual."
		return
	e.mensagem = "Equipado: %s." % nome(tipo)


func desequipar(tipo: String) -> void:
	var slot := slot_de(tipo)
	if slot == "" or equipado(slot) != tipo:
		return
	z.marcas["equipamentos"][slot] = ""
	if not bool(distribuir()["cabe"]):
		z.marcas["equipamentos"][slot] = tipo
		e.mensagem = "Não há espaço na mochila."


func transferir(origem: String, tipo: String, id: String, destino: String) -> void:
	e.mensagem = ""
	if origem == destino:
		return
	if origem == "chao":
		var item := _buscar_item(id)
		if item == null:
			return
		if destino == "maos" or destino == "corpo":
			if slot_de(tipo) != destino:
				e.mensagem = "Este item não vai nesse espaço."
			elif pegar(item):
				equipar(tipo)
		elif destino == "mochila":
			pegar(item)
	elif destino == "chao":
		largar(tipo)
	elif destino in ["maos", "corpo"]:
		if slot_de(tipo) == destino:
			equipar(tipo)
		else:
			e.mensagem = "Este item não vai nesse espaço."
	elif destino == "mochila" and origem == "equipamento":
		desequipar(tipo)
	selecionado = ""
	origem_selecionada = ""
	_atualizar()


func selecionar(origem: String, tipo: String, id: String = "") -> void:
	origem_selecionada = origem
	selecionado = id if origem == "chao" else tipo
	e._render()


func _atualizar() -> void:
	if z.etapa == "interior":
		z._atualizar_abrigo()
	z._salvar()
	if e.aberto:
		e._render()


func usar_selecionado() -> void:
	if origem_selecionada == "chao":
		transferir("chao", "", selecionado, "mochila")
		return
	var tipo := selecionado
	if quantidade(tipo) <= 0:
		return
	match tipo:
		"faca", "pistola", "casaco":
			if origem_selecionada == "equipamento":
				desequipar(tipo)
			else:
				equipar(tipo)
		"comida":
			if z.fome < 100:
				z._comer()
				e.mensagem = "Você comeu alguma coisa."
			else:
				e.mensagem = "Você não está com fome."
		"sopa":
			alterar("sopa", -1)
			z.fome = minf(100, z.fome + 50)
			z.marcas["sv_frio"] = maxf(0, float(z.marcas.get("sv_frio", 0)) - 20)
			z.audio.coletar("sopa", -8)
			e.mensagem = "Você tomou a sopa."
		"remedio":
			if z.vida < 100:
				alterar("remedio", -1)
				z.vida = minf(100, z.vida + 40)
				z.audio.coletar("remedio", -8)
				e.mensagem = "Você tomou o remédio e recuperou 40 de vida."
			else:
				e.mensagem = "Sua vida já está completa."
		"bandagens":
			if bool(z.marcas.get("sv_sangrando", false)) or z.vida < 100:
				alterar("bandagens", -1)
				z.marcas["sv_sangrando"] = false
				z.vida = minf(100, z.vida + 20)
				z.audio.tocar("coleta-tecido", -8)
				e.mensagem = "Você fez um curativo."
			else:
				e.mensagem = "Você não precisa de um curativo agora."
		"tecido":
			if float(z.marcas.get("sv_frio", 0)) > 0:
				alterar("tecido", -1)
				z.marcas["sv_frio"] = maxf(0, float(z.marcas["sv_frio"]) - 45)
				z.audio.tocar("coleta-tecido", -8)
				e.mensagem = "Você enrola o tecido nas mãos e no pescoço."
		"pedras":
			e.fechar()
			e.preparar_pedra()
			return
		_:
			e.mensagem = str(dados(tipo)[4])
	if quantidade(tipo) <= 0:
		selecionado = ""
	elif origem_selecionada == "equipamento" and equipado(slot_de(tipo)) != tipo:
		origem_selecionada = "mochila"
	elif origem_selecionada == "mochila" and slot_de(tipo) != "" and equipado(slot_de(tipo)) == tipo:
		origem_selecionada = "equipamento"
	_atualizar()


func _painel(pai: Node, destino: String, largura: float) -> VBoxContainer:
	var p := Arrastavel.new()
	p.inventario = self
	p.destino = destino
	p.custom_minimum_size.x = largura
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", Estilo.caixa(Color(0.07, 0.075, 0.065, 0.97), Color("514c3e"), 16))
	pai.add_child(p)
	return e._coluna(p)


func _icone(tipo: String, tamanho: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Sombrios.textura_item(tipo)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = tamanho
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _cartao(origem: String, tipo: String, qtd: int, id: String = "") -> PanelContainer:
	var p := Arrastavel.new()
	p.inventario = self
	p.dados = {"origem": origem, "tipo": tipo, "id": id, "nome": nome(tipo)}
	p.destino = "mochila" if origem == "mochila" else origem
	if origem == "equipamento":
		p.destino = slot_de(tipo)
	var ativo: bool = origem_selecionada == origem and selecionado == (id if origem == "chao" else tipo)
	var cor := Color("34382b") if ativo else Color("22251f")
	p.add_theme_stylebox_override("panel", Estilo.caixa(cor, Color("d6b365") if ativo else Color("66604c"), 6))
	p.tooltip_text = nome(tipo) + "\n" + str(dados(tipo)[4])
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var icone := _icone(tipo, Vector2(0, 36))
	icone.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(icone)
	var texto := nome(tipo)
	if qtd > 1:
		texto += " ×%d" % qtd
	var l := Estilo.texto(v, texto, 15, Estilo.OSSO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return p


func _linha_item(pai: Node, origem: String, tipo: String, qtd: int, id: String = "") -> void:
	var p := Arrastavel.new()
	p.inventario = self
	p.dados = {"origem": origem, "tipo": tipo, "id": id, "nome": nome(tipo)}
	p.destino = origem if origem != "equipamento" else slot_de(tipo)
	var ativo: bool = origem_selecionada == origem and selecionado == (id if origem == "chao" else tipo)
	p.add_theme_stylebox_override("panel", Estilo.caixa(Color("34382b") if ativo else Color("22251f"), Color("d6b365") if ativo else Color("514c3e"), 8))
	p.custom_minimum_size.y = 72
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pai.add_child(p)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	h.add_child(_icone(tipo, Vector2(56, 56)))
	var l := Estilo.texto(h, nome(tipo) + ("  ×%d" % qtd if qtd > 1 else ""), 21)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var peso := float(dados(tipo)[2]) * qtd
	var pl := Estilo.texto(h, ("%.1f kg" % peso).replace(".", ","), 17, Estilo.SUAVE)
	pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func renderizar() -> void:
	iniciar()
	var topo: HBoxContainer = e._linha(e.conteudo)
	var titulo := Estilo.texto(topo, "INVENTÁRIO", 44, Color("e8c997"), true)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var peso := 0.0
	for t in tipos():
		peso += float(dados(t)[2]) * quantidade(t)
	var resumo := Estilo.texto(topo, "Peso %.1f kg     Vida %d     Fome %d     Frio %d%%" % [peso, int(z.vida), int(z.fome), int(z.marcas.get("sv_frio", 0))], 22)
	resumo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	var corpo: HBoxContainer = e._linha(e.conteudo, 16)
	var esquerda := _painel(corpo, "chao", 430)
	e._texto(esquerda, "PROXIMIDADES", 25, Color("e8c997"))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 490)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	esquerda.add_child(scroll)
	var lista: VBoxContainer = e._coluna(scroll)
	var perto := proximos()
	for item in perto:
		_linha_item(lista, "chao", str(item.get_meta("tipo")), int(item.get_meta("qtd")), str(item.get_meta("id")))
	if perto.is_empty():
		e._texto(lista, "Nenhum item ao seu alcance.", 20, Estilo.SUAVE)
	else:
		e._botao(esquerda, "Pegar tudo", func():
			for item in proximos():
				if not pegar(item):
					break
			_atualizar()
		)
	e._texto(esquerda, "Arraste itens para cá para largá-los no chão.", 17, Estilo.SUAVE)

	var centro := _painel(corpo, "", 350)
	centro.get_parent().size_flags_stretch_ratio = 0.8
	e._texto(centro, "PERSONAGEM", 25, Color("e8c997"))
	var retrato := TextureRect.new()
	retrato.texture = load("res://assets/retratos/sobrevivente-sprite.webp")
	retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retrato.custom_minimum_size = Vector2(0, 190)
	retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.add_child(retrato)
	for slot in ["maos", "corpo"]:
		var area_slot := Arrastavel.new()
		area_slot.inventario = self
		area_slot.destino = slot
		area_slot.add_theme_stylebox_override("panel", Estilo.caixa(Color("191c17"), Color("514c3e"), 8))
		centro.add_child(area_slot)
		var v: VBoxContainer = e._coluna(area_slot)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		e._texto(v, "NAS MÃOS" if slot == "maos" else "ROUPA", 17, Estilo.SUAVE)
		var eq := equipado(slot)
		if eq != "":
			_linha_item(v, "equipamento", eq, 1)
		else:
			e._texto(v, "Vazio — arraste um item para cá", 18, Estilo.SUAVE)
	var sangrando := bool(z.marcas.get("sv_sangrando", false))
	e._texto(centro, "SANGRANDO — use uma bandagem" if sangrando else "Sem sangramento", 21, Color("ff796b") if sangrando else Color("a9c58b"))

	var direita := _painel(corpo, "mochila", 570)
	direita.get_parent().size_flags_stretch_ratio = 1.4
	var dist := distribuir()
	e._texto(direita, "MOCHILA   %d × %d" % [COLUNAS, linhas()], 25, Color("e8c997"))
	var grade := Control.new()
	grade.custom_minimum_size = Vector2(COLUNAS * CELULA, linhas() * CELULA)
	grade.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	direita.add_child(grade)
	var fundo := Arrastavel.new()
	fundo.inventario = self
	fundo.destino = "mochila"
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.add_theme_stylebox_override("panel", Estilo.caixa(Color("121410"), Color("3d3b30"), 0))
	grade.add_child(fundo)
	for y in linhas():
		for x in COLUNAS:
			var c := ColorRect.new()
			c.position = Vector2(x * CELULA + 2, y * CELULA + 2)
			c.size = Vector2(CELULA - 4, CELULA - 4)
			c.color = Color("1d201b")
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			grade.add_child(c)
	for p in dist["pilhas"]:
		if not p.has("x"):
			continue
		var cartao := _cartao("mochila", str(p["tipo"]), int(p["qtd"]))
		cartao.position = Vector2(int(p["x"]) * CELULA + 2, int(p["y"]) * CELULA + 2)
		cartao.size = Vector2(int(p["w"]) * CELULA - 4, int(p["h"]) * CELULA - 4)
		grade.add_child(cartao)
	if not bool(dist["cabe"]):
		e._texto(direita, "Você está carregando mais do que a mochila comporta. Largue alguns itens.", 18, Color("ff796b"))

	var detalhes: HBoxContainer = e._linha(e.conteudo, 12)
	var tipo_sel := ""
	if origem_selecionada == "chao":
		var item := _buscar_item(selecionado)
		if item:
			tipo_sel = str(item.get_meta("tipo"))
	elif selecionado != "" and quantidade(selecionado) > 0:
		tipo_sel = selecionado
	if tipo_sel != "":
		var desc: Label = e._texto(detalhes, nome(tipo_sel) + " — " + str(dados(tipo_sel)[4]), 20)
		desc.custom_minimum_size.x = 500
		if origem_selecionada == "chao":
			e._botao(detalhes, "Pegar", transferir.bind("chao", tipo_sel, selecionado, "mochila"), true)
		else:
			var acao := ""
			if slot_de(tipo_sel) != "":
				acao = "Guardar na mochila" if origem_selecionada == "equipamento" else "Equipar"
			elif tipo_sel in ["comida", "sopa"]:
				acao = "Comer"
			elif tipo_sel in ["remedio", "bandagens"]:
				acao = "Usar"
			elif tipo_sel == "tecido":
				acao = "Proteger-se do frio"
			elif tipo_sel == "pedras":
				acao = "Jogar pedra"
			if acao != "":
				e._botao(detalhes, acao, usar_selecionado, true)
			if tipo_sel == "tecido":
				e._botao(detalhes, "Fazer bandagem (2 tecidos)", func():
					if quantidade("tecido") >= 2:
						alterar("tecido", -2)
						alterar("bandagens", 1)
						e.mensagem = "Você fez uma bandagem."
						z.audio.tocar("coleta-tecido", -8)
						if quantidade("tecido") == 0:
							selecionado = ""
						_atualizar()
				, false, quantidade("tecido") < 2)
			if tipo_sel == "comida" and z.helena != null and is_instance_valid(z.helena):
				var chave := "dividiu_" + str(z.etapa)
				e._botao(detalhes, "Dividir com Helena", func():
					if z.comida > 0 and not z.marcas.has(chave):
						z.comida -= 1
						z.marcas[chave] = true
						z.conforto = mini(10, z.conforto + 1)
						e.mensagem = "Helena: \"Você também precisa comer... obrigada por pensar em mim.\""
						_atualizar()
				, false, z.marcas.has(chave))
			e._botao(detalhes, "Largar", func():
				largar(tipo_sel)
				selecionado = ""
				_atualizar()
			)
	else:
		e._texto(detalhes, "Clique para selecionar. Arraste entre as áreas ou dê dois cliques para transferir. Botão direito usa o item.", 19, Estilo.SUAVE)
	e._rodape()
