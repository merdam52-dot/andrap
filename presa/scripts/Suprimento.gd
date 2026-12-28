@tool
extends Node3D
## Um ponto de saque. Escolha o tipo de item no Inspetor.

@export_enum("comida", "remedios", "municao") var tipo := "comida"
@export var quantidade := 1

var coletado := false
var _item: Node3D
var _rotulo: Label3D
var _t := 0.0


func _ready() -> void:
	_t = randf() * TAU
	_item = Node3D.new()
	add_child(_item)
	var cor := "d6b365"
	match tipo:
		"comida":
			for x in [-0.13, 0.13]:
				Arte.cilindro(_item, Vector3(x, 0.2, 0), 0.12, 0.32, "b59a57")
				Arte.cilindro(_item, Vector3(x, 0.37, 0), 0.125, 0.03, "d8d0b8")
		"remedios":
			cor = "a9c58b"
			Arte.caixa(_item, Vector3(0, 0.22, 0), Vector3(0.55, 0.38, 0.38), "d5d0b8")
			Arte.caixa(_item, Vector3(0, 0.42, 0), Vector3(0.3, 0.025, 0.1), "a34832")
			Arte.caixa(_item, Vector3(0, 0.42, 0), Vector3(0.1, 0.025, 0.28), "a34832")
		"municao":
			cor = "d59a70"
			Arte.caixa(_item, Vector3(0, 0.2, 0), Vector3(0.5, 0.32, 0.32), "596044")
			Arte.caixa(_item, Vector3(0, 0.38, 0), Vector3(0.52, 0.06, 0.34), "8c8058")
	Arte.caixa(self, Vector3(0, 0.015, 0), Vector3(0.8, 0.03, 0.65), "3f392b")
	var l := Arte.luz(self, Vector3(0, 0.7, 0), cor, 0.8, 1.8)
	l.shadow_enabled = false
	_rotulo = Arte.etiqueta(self, {"comida": "Comida", "remedios": "Remédio", "municao": "Munição"}.get(tipo, tipo), 0.95, cor)
	_rotulo.font_size = 32
	preload("res://assets/visual/sombrios/integracao/AssetsSombrios.gd").substituir_item(_item, tipo)
	for filho in get_children():
		if filho is MeshInstance3D:
			filho.visible = false


func _process(dt: float) -> void:
	_t += dt
	_item.position.y = 0.08 + sin(_t * 2.5) * 0.06
	_item.rotation.y += dt * 0.8


func coletar() -> void:
	if coletado:
		return
	coletado = true
	GameState.adicionar(tipo, quantidade)
	visible = false
