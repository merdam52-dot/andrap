extends CanvasLayer
## Tela de visual novel. O layout pode ser editado em scenes/VisualNovel.tscn.
## Os textos ficam em historia/Helena.tres.

signal terminou

var historia: HistoriaRomance
var cena: CenaRomance
var modo := "principal"
var fila: Array[FalaRomance] = []
var atual: FalaRomance
var pausado := false
var beijou := false
var _ocupado := false

var _nome_npc := ""
var _nome_jogador := ""
var _transicao: Tween

@onready var titulo: Label = $Raiz/Margem/Coluna/Topo/Conteudo/Titulo
@onready var confianca: Label = $Raiz/Margem/Coluna/Topo/Conteudo/Confianca
@onready var barra: ProgressBar = $Raiz/Margem/Coluna/Topo/Conteudo/Barra
@onready var cenario: TextureRect = $Raiz/Cenario
@onready var retrato_jogador: TextureRect = $Raiz/RetratoJogador
@onready var retrato_npc: TextureRect = $Raiz/RetratoNPC
@onready var ilustracao: TextureRect = $Raiz/Ilustracao
@onready var escolhas: VBoxContainer = $Raiz/Margem/Coluna/Escolhas
@onready var dialogo: PanelContainer = $Raiz/Margem/Coluna/Dialogo
@onready var falante: Label = $Raiz/Margem/Coluna/Dialogo/Conteudo/Falante
@onready var texto: Label = $Raiz/Margem/Coluna/Dialogo/Conteudo/Texto
@onready var continuar: Button = $Raiz/Margem/Coluna/Dialogo/Conteudo/Continuar


func _ready() -> void:
	$Raiz.theme = Estilo.tema()
	continuar.pressed.connect(avancar)
	$Raiz/Fundo.gui_input.connect(_tocar_fundo)
	visible = false


func _process(_dt: float) -> void:
	if not visible:
		return
	_ajustar_retrato(retrato_npc)
	_ajustar_retrato(retrato_jogador)


func _ajustar_retrato(imagem: TextureRect) -> void:
	if imagem.texture == null:
		return
	var tela: Vector2 = $Raiz.size
	var topo: float = 40.0
	# A parte inferior do personagem fica atrás da caixa de diálogo.
	var base: float = dialogo.position.y + 20.0 + minf(80.0, dialogo.size.y * 0.3)
	var original := imagem.texture.get_size()
	var altura := maxf(1.0, base - topo)
	var largura := altura * original.x / original.y
	if largura > tela.x * 0.48:
		largura = tela.x * 0.48
		altura = largura * original.y / original.x
	imagem.set_anchors_preset(Control.PRESET_TOP_LEFT)
	imagem.size = Vector2(largura, altura)
	var centro := tela.x * (0.73 if imagem == retrato_jogador else 0.27)
	imagem.position = Vector2(centro - largura * 0.5, base - altura)


func abrir(dados: HistoriaRomance, capitulo: CenaRomance, tipo: String) -> void:
	historia = dados
	cena = capitulo
	modo = tipo
	fila = capitulo.falas.duplicate()
	pausado = false
	beijou = false
	_ocupado = false
	retrato_jogador.texture = historia.retrato_jogador
	retrato_npc.texture = historia.retrato_npc
	cenario.texture = capitulo.fundo if capitulo.fundo else historia.fundo_padrao
	_nome_jogador = "%s, %d anos" % [historia.nome_jogador, historia.idade_jogador]
	_nome_npc = "%s, %d anos" % [historia.nome_npc, historia.idade_npc]
	if modo == "principal":
		titulo.text = "%d/%d  •  %s" % [GameState.helena_capitulo + 1, historia.cenas.size(), cena.titulo]
	else:
		titulo.text = cena.titulo
	visible = true
	_atualizar_confianca(0)
	_proxima()
	var transicao: ColorRect = $Raiz/Transicao
	if _transicao and _transicao.is_valid():
		_transicao.kill()
	transicao.visible = true
	transicao.color.a = 1.0
	_transicao = create_tween()
	_transicao.tween_property(transicao, "color:a", 0.0, 0.35)
	_transicao.tween_callback(transicao.hide)


func _tocar_fundo(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		avancar()


func _limpar_escolhas() -> void:
	for filho in escolhas.get_children():
		filho.hide()
		filho.queue_free()
	escolhas.visible = false


func _proxima() -> void:
	_limpar_escolhas()
	if fila.is_empty():
		_fechar()
		return
	atual = fila.pop_front()
	texto.text = atual.texto
	var som = preload("res://scripts/SomNarracao.gd").obter(self)
	if som != null:
		som.fala(self, "Narrador" if atual.falante == FalaRomance.Falante.NARRADOR else "Personagem", atual.texto)
	match atual.falante:
		FalaRomance.Falante.NPC:
			falante.text = _nome_npc
			if atual.retrato:
				retrato_npc.texture = atual.retrato
		FalaRomance.Falante.JOGADOR:
			falante.text = _nome_jogador
			if atual.retrato:
				retrato_jogador.texture = atual.retrato
		_:
			falante.text = "Narrador"
	var tem_ilustracao := atual.ilustracao != null
	var fala_jogador := atual.falante == FalaRomance.Falante.JOGADOR
	ilustracao.visible = tem_ilustracao
	ilustracao.texture = atual.ilustracao
	retrato_jogador.visible = not tem_ilustracao
	retrato_npc.visible = not tem_ilustracao
	retrato_jogador.modulate = Color.WHITE if fala_jogador else Color(0.65, 0.65, 0.65)
	retrato_npc.modulate = Color(0.65, 0.65, 0.65) if fala_jogador else Color.WHITE

	if atual.escolhas.is_empty():
		continuar.visible = true
		continuar.text = "Voltar ao mapa" if fila.is_empty() else "Continuar"
	else:
		continuar.visible = false
		escolhas.visible = true
		for escolha in atual.escolhas:
			var disponivel: bool = GameState.helena_confianca >= escolha.confianca_minima
			var rotulo := escolha.texto
			if not disponivel:
				rotulo += " (confiança %d)" % escolha.confianca_minima
			var b := Estilo.botao(escolhas, rotulo, escolher.bind(escolha))
			b.custom_minimum_size.y = 64
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.disabled = not disponivel


func avancar() -> void:
	if not visible or _ocupado:
		return
	if atual != null and not atual.escolhas.is_empty():
		return
	_proxima()


func escolher(escolha: EscolhaRomance) -> void:
	if not visible or _ocupado or atual == null or not escolha in atual.escolhas:
		return
	if GameState.helena_confianca < escolha.confianca_minima:
		return
	var antes: int = GameState.helena_confianca
	GameState.helena_confianca = clampi(antes + escolha.mudanca_confianca, 0, 10)
	GameState.mudou.emit()
	var diferenca: int = GameState.helena_confianca - antes

	var respostas: Array[FalaRomance] = []
	if escolha.resposta_jogador != "":
		var fala_jogador := FalaRomance.new()
		fala_jogador.falante = FalaRomance.Falante.JOGADOR
		fala_jogador.texto = escolha.resposta_jogador
		respostas.append(fala_jogador)
	if escolha.resposta_npc != "":
		var fala_npc := FalaRomance.new()
		fala_npc.falante = FalaRomance.Falante.NPC
		fala_npc.texto = escolha.resposta_npc
		respostas.append(fala_npc)

	match escolha.efeito:
		EscolhaRomance.Efeito.BEIJO:
			beijou = true
			GameState.helena_relacionamento = "namoro"
			respostas.append_array(historia.falas_do_beijo)
			fila.clear()
		EscolhaRomance.Efeito.PAUSAR:
			pausado = true
			fila.clear()
		EscolhaRomance.Efeito.AMIZADE:
			GameState.helena_relacionamento = "amizade"
			fila.clear()
		EscolhaRomance.Efeito.RELACIONAMENTO:
			GameState.helena_relacionamento = "namoro"
	respostas.append_array(fila)
	fila = respostas
	_atualizar_confianca(diferenca)
	_proxima()


func _atualizar_confianca(delta: int) -> void:
	var estado := "Desconhecidos"
	if GameState.helena_relacionamento == "namoro":
		estado = "Em um relacionamento"
	elif GameState.helena_relacionamento == "amizade":
		estado = "Amizade"
	elif GameState.helena_confianca >= 6:
		estado = "Muita confiança"
	elif GameState.helena_confianca >= 3:
		estado = "Construindo confiança"
	elif GameState.helena_confianca > 0:
		estado = "Primeiros contatos"
	var mudanca := ""
	if delta > 0:
		mudanca = "   (+%d)" % delta
	elif delta < 0:
		mudanca = "   (%d)" % delta
	confianca.text = "Confiança de %s: %d/10   •   %s%s" % [historia.nome_npc, GameState.helena_confianca, estado, mudanca]
	barra.max_value = 10
	barra.value = GameState.helena_confianca


func _fechar() -> void:
	var som = preload("res://scripts/SomNarracao.gd").obter(self)
	if som != null:
		som.parar(self)
	_ocupado = true
	visible = false
	atual = null
	terminou.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			avancar()
			get_viewport().set_input_as_handled()
