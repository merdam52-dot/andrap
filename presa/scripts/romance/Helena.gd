@tool
extends Personagem
## Helena fica no mapa isométrico e inicia a visual novel.
## Mova este nó em scenes/ZonaIso.tscn para mudar onde ela aparece.

@export var historia: HistoriaRomance

var tela: CanvasLayer
var atalho: Button
var _renderizacao_3d_desativada := false


func _exit_tree() -> void:
	if not Engine.is_editor_hint() and is_instance_valid(tela) and tela.visible:
		get_viewport().disable_3d = _renderizacao_3d_desativada


func _ready() -> void:
	aparencia = "helena"
	if historia:
		nome = historia.nome_npc
	super._ready()
	modelo.rotation.y = PI * 0.25
	var anel := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.55
	toro.outer_radius = 0.62
	toro.rings = 32
	toro.ring_segments = 4
	anel.mesh = toro
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("78b5ad")
	anel.material_override = material
	anel.position.y = 0.04
	anel.scale.y = 0.15
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(anel)


func iniciar(z: Node3D) -> void:
	zona = z
	tela = preload("res://scenes/VisualNovel.tscn").instantiate()
	z.add_child(tela)
	tela.terminou.connect(_terminou)

	atalho = Estilo.botao(z.ui.raiz, "", _usar_atalho)
	atalho.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	atalho.offset_left = -312
	atalho.offset_right = -32
	atalho.offset_top = 26
	atalho.offset_bottom = 86
	z.ui.raiz.move_child(atalho, z.ui.modal.get_index())
	atalho.name = "AtalhoHelena"
	atalho.size_flags_horizontal = Control.SIZE_SHRINK_END
	atalho.custom_minimum_size = Vector2(280, 60)
	atalho.add_theme_font_size_override("font_size", 22)
	atalho.add_theme_stylebox_override("normal", Estilo.caixa(Color(0.08, 0.16, 0.14, 0.94), Color("78b5ad"), 12))


func perto() -> bool:
	return zona != null and zona.jogador.position.distance_to(position) < 1.8


func _usar_atalho() -> void:
	if zona.fase != zona.Fase.EXPLORAR:
		return
	if perto():
		conversar()
	else:
		zona._pendente = self
		zona.mover_para(position)


func conversar() -> void:
	if zona.fase != zona.Fase.EXPLORAR or historia == null or historia.cenas.is_empty():
		return
	var capitulo: CenaRomance
	var modo := "principal"
	if GameState.helena_relacionamento == "amizade":
		capitulo = historia.depois_da_amizade
		modo = "depois"
	elif GameState.helena_reconciliando:
		capitulo = historia.reconciliacao
		modo = "reconciliacao"
	elif GameState.helena_capitulo < historia.cenas.size():
		capitulo = historia.cenas[GameState.helena_capitulo]
	elif not historia.depois_do_relacionamento.is_empty():
		capitulo = historia.depois_do_relacionamento[GameState.helena_conversas % historia.depois_do_relacionamento.size()]
		modo = "depois"
	if capitulo == null:
		return

	zona._congelar()
	zona.ui.raiz.visible = false
	_renderizacao_3d_desativada = zona.get_viewport().disable_3d
	zona.get_viewport().disable_3d = true
	var direcao: Vector3 = zona.jogador.position - position
	if direcao.length() > 0.01:
		modelo.rotation.y = atan2(direcao.x, direcao.z)
		zona.jogador.modelo.rotation.y = atan2(-direcao.x, -direcao.z)
	tela.abrir(historia, capitulo, modo)


func _concluir_capitulo() -> String:
	var capitulo: CenaRomance = historia.cenas[GameState.helena_capitulo]
	GameState.helena_capitulo += 1
	GameState.helena_reconciliando = false
	var mensagem := ""
	if capitulo.recompensa != "nenhuma" and capitulo.quantidade_recompensa > 0:
		GameState.adicionar(capitulo.recompensa, capitulo.quantidade_recompensa)
		mensagem = "+%d %s. " % [capitulo.quantidade_recompensa, GameState.nome_item(capitulo.recompensa)]
	if GameState.helena_relacionamento == "amizade":
		return mensagem + "Você e %s continuam amigos." % historia.nome_npc
	if GameState.helena_capitulo < historia.cenas.size():
		return mensagem + "Volte a falar com %s para continuar a história." % historia.nome_npc
	return mensagem + "Você e %s decidiram seguir juntos." % historia.nome_npc


func _terminou() -> void:
	var mensagem := ""
	if tela.pausado:
		mensagem = "%s vai esperar. Volte quando quiser conversar." % historia.nome_npc
	elif tela.modo == "depois":
		GameState.helena_conversas += 1
		mensagem = "Você pode voltar a conversar com %s quando quiser." % historia.nome_npc
	else:
		var capitulo: CenaRomance = historia.cenas[GameState.helena_capitulo]
		if GameState.helena_relacionamento == "amizade" or GameState.helena_confianca >= capitulo.confianca_para_avancar:
			mensagem = _concluir_capitulo()
		else:
			GameState.helena_reconciliando = true
			mensagem = "%s precisa recuperar a confiança em você. Converse com ela novamente." % historia.nome_npc
	zona.get_viewport().disable_3d = _renderizacao_3d_desativada
	zona.ui.raiz.visible = true
	zona.fase = zona.Fase.EXPLORAR
	zona.avisar(mensagem)
	GameState.mudou.emit()


func _process(dt: float) -> void:
	super._process(dt)
	if Engine.is_editor_hint() or atalho == null or zona == null:
		return
	atalho.visible = zona.fase == zona.Fase.EXPLORAR
	if perto():
		atalho.text = "Conversar com %s" % historia.nome_npc
	else:
		atalho.text = "%s  •  %d m" % [historia.nome_npc, int(round(zona.jogador.position.distance_to(position)))]
