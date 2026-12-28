@tool
class_name HistoriaRomance
extends Resource
## História completa de um relacionamento. Abra historia/Helena.tres para editar.

@export var nome_npc := "Helena"
@export_range(21, 100) var idade_npc := 36
@export var nome_jogador := "Você"
@export_range(21, 100) var idade_jogador := 38
@export var retrato_npc: Texture2D
@export var retrato_jogador: Texture2D
@export var fundo_padrao: Texture2D

@export var cenas: Array[CenaRomance] = []
## Usada quando a confiança ficou abaixo do necessário para avançar.
@export var reconciliacao: CenaRomance
## Conversas disponíveis depois do último capítulo.
@export var depois_do_relacionamento: Array[CenaRomance] = []
@export var depois_da_amizade: CenaRomance
## Falas exibidas quando uma escolha tem o efeito "Beijo".
@export var falas_do_beijo: Array[FalaRomance] = []
