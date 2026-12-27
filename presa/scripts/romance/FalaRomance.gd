@tool
class_name FalaRomance
extends Resource
## Uma fala da visual novel. Edite os campos no Inspetor.

enum Falante { NPC, JOGADOR, NARRADOR }

@export var falante: Falante = Falante.NPC
@export_multiline var texto := ""
## Opcional: substitui o retrato de quem está falando.
@export var retrato: Texture2D
## Opcional: mostra uma ilustração grande, como a do beijo.
@export var ilustracao: Texture2D
## Se houver escolhas, elas aparecem depois desta fala.
@export var escolhas: Array[EscolhaRomance] = []
