extends "res://scripts/Personagem.gd"
## Bandido da nova história. Usa o modelo próprio; fica parado durante a conversa.

var bandido := true


func _ready() -> void:
	aparencia = "sobrevivente"
	super._ready()
