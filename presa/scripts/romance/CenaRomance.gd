@tool
class_name CenaRomance
extends Resource
## Um capítulo da história. Ao terminar, o jogador volta ao mapa isométrico.

@export var titulo := ""
## Imagem de fundo deste capítulo. Se ficar vazia, usa o fundo padrão da história.
@export var fundo: Texture2D
## Confiança necessária ao final para liberar o próximo capítulo.
@export_range(0, 10) var confianca_para_avancar := 0
@export var falas: Array[FalaRomance] = []
## Itens recebidos uma única vez, ao concluir o capítulo.
@export_enum("nenhuma", "comida", "remedios", "municao") var recompensa := "nenhuma"
@export var quantidade_recompensa := 0
