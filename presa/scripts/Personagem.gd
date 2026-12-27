@tool
class_name Personagem
extends Node3D
## Base dos personagens: monta um corpo articulado e segue caminhos no mapa.
## A frente do modelo aponta para +Z.

@export_enum("sobrevivente", "lia", "rafa", "infectado", "helena") var aparencia := "sobrevivente"
@export var nome := ""

var modelo: Node3D
var perna_e: Node3D
var perna_d: Node3D
var braco_e: Node3D
var braco_d: Node3D
var torso: Node3D
var rotulo: Label3D
var caminho := PackedVector3Array()
var zona: Node3D
var _passo := 0.0
var movendo := false


func _ready() -> void:
	modelo = Node3D.new()
	modelo.name = "Modelo"
	add_child(modelo)
	_montar()
	if nome != "":
		rotulo = Arte.etiqueta(self, nome, 2.25, "e6a16c" if aparencia == "rafa" else "e8dfc8")


func _pivo(pai: Node3D, pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	pai.add_child(p)
	return p


func _montar() -> void:
	var casaco := "b9a77e"
	var calca := "343b32"
	var pele := "b98d68"
	var cabelo := "30271e"
	match aparencia:
		"lia":
			casaco = "9b5136"
			calca = "3d4037"
			pele = "8e6247"
			cabelo = "211b16"
		"helena":
			casaco = "3f6f6b"
			calca = "343b3d"
			pele = "a87555"
			cabelo = "2b211c"
		"rafa":
			casaco = "596b68"
			calca = "4a4034"
			pele = "a77956"
			cabelo = "4b4540"
		"infectado":
			casaco = "626653"
			calca = "3b3930"
			pele = "92977a"
			cabelo = "34362b"

	perna_e = _pivo(modelo, Vector3(-0.14, 0.78, 0))
	perna_d = _pivo(modelo, Vector3(0.14, 0.78, 0))
	for perna in [perna_e, perna_d]:
		Arte.caixa(perna, Vector3(0, -0.34, 0), Vector3(0.21, 0.68, 0.24), calca)
		Arte.caixa(perna, Vector3(0, -0.71, 0.05), Vector3(0.23, 0.14, 0.34), "26241e")

	torso = _pivo(modelo, Vector3(0, 0.78, 0))
	Arte.caixa(torso, Vector3(0, 0.34, 0), Vector3(0.56, 0.68, 0.32), casaco)
	Arte.caixa(torso, Vector3(0, 0.03, 0), Vector3(0.57, 0.09, 0.34), "2d2921")
	Arte.esfera(torso, Vector3(0, 0.91, 0), Vector3(0.34, 0.39, 0.34), pele)
	Arte.esfera(torso, Vector3(0, 1.02, -0.035), Vector3(0.36, 0.23, 0.35), cabelo)

	braco_e = _pivo(torso, Vector3(-0.37, 0.61, 0))
	braco_d = _pivo(torso, Vector3(0.37, 0.61, 0))
	for braco in [braco_e, braco_d]:
		Arte.caixa(braco, Vector3(0, -0.25, 0), Vector3(0.17, 0.52, 0.19), casaco)
		Arte.esfera(braco, Vector3(0, -0.55, 0), Vector3(0.15, 0.17, 0.15), pele)

	match aparencia:
		"sobrevivente":
			Arte.caixa(torso, Vector3(0, 0.35, -0.25), Vector3(0.43, 0.52, 0.23), "4d5540")
			Arte.caixa(torso, Vector3(0, 0.66, -0.25), Vector3(0.48, 0.13, 0.26), "77745a")
			Arte.caixa(torso, Vector3(0, 0.68, 0), Vector3(0.4, 0.12, 0.36), "8c4b30")
			Arte.caixa(braco_d, Vector3(0, -0.55, 0.12), Vector3(0.07, 0.07, 0.26), "c8b98e")
		"lia":
			Arte.esfera(torso, Vector3(0, 0.85, -0.15), Vector3(0.36, 0.52, 0.17), cabelo)
			Arte.caixa(torso, Vector3(0, 0.32, -0.22), Vector3(0.34, 0.4, 0.17), "6c6045")
			Arte.caixa(braco_e, Vector3(0, -0.38, 0), Vector3(0.19, 0.15, 0.21), "d8cfb5")
		"helena":
			Arte.esfera(torso, Vector3(0, 0.94, -0.19), Vector3(0.27, 0.34, 0.25), cabelo)
			Arte.caixa(torso, Vector3(0.12, 0.32, 0.17), Vector3(0.09, 0.65, 0.04), "5c4030", Vector3(0, 0, -30))
			Arte.caixa(braco_e, Vector3(0, -0.62, 0.08), Vector3(0.23, 0.15, 0.12), "33332c")
		"rafa":
			Arte.cilindro(torso, Vector3(0, 1.1, 0), 0.2, 0.12, "3e4035")
			Arte.caixa(torso, Vector3(0, 1.06, 0.17), Vector3(0.32, 0.04, 0.22), "3e4035")
			Arte.caixa(torso, Vector3(0.3, 0.05, 0.05), Vector3(0.2, 0.3, 0.3), "756044")
		"infectado":
			torso.rotation.x = 0.28
			Arte.caixa(torso, Vector3(0.1, 0.3, 0.165), Vector3(0.23, 0.3, 0.015), "6e3023")
			for x in [-0.075, 0.075]:
				Arte.esfera(torso, Vector3(x, 0.94, 0.16), Vector3(0.055, 0.045, 0.04), "e0a04a", 1.5)


func ir_para(destino: Vector3) -> void:
	if zona:
		caminho = zona.calcular_caminho(position, destino)


func parar() -> void:
	caminho = PackedVector3Array()
	movendo = false


## Anda pelo caminho e devolve a distância percorrida neste quadro.
func seguir(dt: float, velocidade: float) -> float:
	var restante := velocidade * dt
	var percorrido := 0.0
	while restante > 0.0001 and not caminho.is_empty():
		var alvo := caminho[0]
		var delta := alvo - position
		delta.y = 0
		var d := delta.length()
		if d < 0.025:
			caminho.remove_at(0)
			continue
		var passo := minf(restante, d)
		var dir := delta / d
		position += dir * passo
		virar(dir, dt)
		restante -= passo
		percorrido += passo
		if passo >= d - 0.0001:
			caminho.remove_at(0)
	movendo = percorrido > 0.0001
	return percorrido


func virar(dir: Vector3, dt: float) -> void:
	if dir.length() > 0.001:
		modelo.rotation.y = lerp_angle(modelo.rotation.y, atan2(dir.x, dir.z), minf(1.0, dt * 12.0))


func _process(dt: float) -> void:
	if Engine.is_editor_hint() or modelo == null:
		return
	if movendo:
		_passo += dt * (6.0 if aparencia == "infectado" else 10.0)
	else:
		_passo = lerpf(_passo, round(_passo / PI) * PI, minf(1.0, dt * 8.0))
	var amp := sin(_passo) * (0.65 if movendo else 0.0)
	perna_e.rotation.x = amp
	perna_d.rotation.x = -amp
	if aparencia == "infectado":
		braco_e.rotation.x = -1.35 + amp * 0.2
		braco_d.rotation.x = -1.2 - amp * 0.2
		modelo.rotation.z = sin(_passo * 0.5) * 0.08
	else:
		braco_e.rotation.x = -amp * 0.8
		braco_d.rotation.x = amp * 0.8
	torso.position.y = 0.78 + (absf(cos(_passo)) * 0.035 if movendo else sin(Time.get_ticks_msec() * 0.002) * 0.008)
