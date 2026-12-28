@tool
class_name EscolhaRomance
extends Resource
## Uma opção de resposta e suas consequências.

enum Efeito { NENHUM, BEIJO, PAUSAR, AMIZADE, RELACIONAMENTO }

@export var texto := ""
@export_range(-10, 10) var mudanca_confianca := 0
## Confiança mínima para esta opção ficar disponível.
@export_range(0, 10) var confianca_minima := 0
@export_multiline var resposta_jogador := ""
@export_multiline var resposta_npc := ""
## Efeito especial: pausar encerra a conversa e permite repetir esta cena depois.
@export var efeito: Efeito = Efeito.NENHUM
