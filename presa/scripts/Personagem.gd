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
var animador: AnimationPlayer
var _animacao := ""
var velocidade_real := 0.0
var animacao_especial := false
var _animador_ativo_antes := true
var _velocidades_animacao := {"Walk": 1.35, "Run": 3.84}

# Velocidade, em metros por segundo, com que o pé apoiado recua em cada animação.
const VELOCIDADES := {
	"protagonista": {"Walk": 1.349, "Run": 3.839},
	"helena": {"Walk": 1.214, "Run": 3.455},
	"infectado": {"Walk": 0.778, "Run": 2.143},
	"infectada": {"Walk": 0.700, "Run": 1.929},
}
var _materiais_personagem: Array[ShaderMaterial] = []
static var _variantes := 0


func _ready() -> void:
	modelo = Node3D.new()
	modelo.name = "Modelo"
	add_child(modelo)
	_montar_blender()
	if nome != "":
		rotulo = Arte.etiqueta(self, nome, 2.25, "e6a16c" if aparencia == "rafa" else "e8dfc8")


func _pivo(pai: Node3D, pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	pai.add_child(p)
	return p


func _montar_blender() -> void:
	# Os pivôs antigos continuam disponíveis para acessórios e cenas existentes.
	perna_e = _pivo(modelo, Vector3(-0.14, 0.78, 0))
	perna_d = _pivo(modelo, Vector3(0.14, 0.78, 0))
	torso = _pivo(modelo, Vector3(0, 0.78, 0))
	braco_e = _pivo(torso, Vector3(-0.37, 0.61, 0))
	braco_d = _pivo(torso, Vector3(0.37, 0.61, 0))

	var arquivo := "protagonista"
	match aparencia:
		"helena", "lia":
			arquivo = "helena"
		"infectado":
			_variantes += 1
			arquivo = "infectada" if _variantes % 3 == 0 else "infectado"
	var caminho_modelo := "res://assets/visual/%s.glb" % arquivo
	if aparencia == "infectado":
		caminho_modelo = "res://assets/visual/sombrios/personagens/%s.glb" % arquivo
	if get("bandido") == true:
		caminho_modelo = "res://assets/visual/bandido.glb"
	var cena: PackedScene = load(caminho_modelo)
	_velocidades_animacao = VELOCIDADES[arquivo]
	var corpo := cena.instantiate() as Node3D
	corpo.name = "CorpoBlender"
	modelo.add_child(corpo)

	var casaco := Color.WHITE
	var trocar := false
	var cabelo := Color("aaa69b")
	var trocar_cabelo := false
	match aparencia:
		"lia":
			casaco = Color("8c4e38")
			trocar = true
		"rafa":
			casaco = Color("4e625b")
			trocar = true
		"infectado":
			var cores := ["626653", "704b40", "4e5960", "756b50"]
			casaco = Color(cores[_variantes % cores.size()])
			trocar = true
	if nome.begins_with("Dra. Marina"):
		casaco = Color("b8b6a5")
		trocar = true
		trocar_cabelo = true

	var contorno := ShaderMaterial.new()
	contorno.shader = preload("res://assets/shaders/contorno.gdshader")
	if aparencia == "infectado":
		contorno.set_shader_parameter("cor", Color("100e0d"))
	for m in corpo.find_children("*", "MeshInstance3D", true, false):
		var malha := m as MeshInstance3D
		for i in malha.mesh.get_surface_count():
			var original := malha.mesh.surface_get_material(i) as BaseMaterial3D
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://assets/shaders/personagem.gdshader")
			if original and original.albedo_texture:
				mat.set_shader_parameter("rosto", true)
				mat.set_shader_parameter("textura", original.albedo_texture)
			mat.set_shader_parameter("cor_casaco", casaco)
			mat.set_shader_parameter("trocar_casaco", 1.0 if trocar else 0.0)
			mat.set_shader_parameter("cor_cabelo", cabelo)
			mat.set_shader_parameter("trocar_cabelo", 1.0 if trocar_cabelo else 0.0)
			mat.set_shader_parameter("infectado", 1.0 if aparencia == "infectado" else 0.0)
			mat.set_shader_parameter("jaleco", 1.0 if nome.begins_with("Dra. Marina") else 0.0)
			mat.next_pass = contorno
			if aparencia == "infectado" and original and original.albedo_texture:
				mat.shader = preload("res://assets/visual/sombrios/integracao/personagem_texturizado.gdshader")
				mat.set_shader_parameter("textura", original.albedo_texture)
				mat.set_shader_parameter("cor_casaco", casaco)
				mat.set_shader_parameter("variar_casaco", 0.35)
			malha.set_surface_override_material(i, mat)
			_materiais_personagem.append(mat)

	var esqueletos := corpo.find_children("*", "Skeleton3D", true, false)
	if not esqueletos.is_empty():
		var esqueleto := esqueletos[0] as Skeleton3D
		var cabeca := esqueleto.find_bone("head")
		if cabeca >= 0:
			# Cabeça um pouco maior para aproximar as proporções das ilustrações.
			esqueleto.set_bone_pose_scale(cabeca, Vector3.ONE * 1.10)

	var animadores := corpo.find_children("*", "AnimationPlayer", true, false)
	if not animadores.is_empty():
		animador = animadores[0] as AnimationPlayer
		for a in animador.get_animation_list():
			animador.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		if aparencia == "infectado" and animador.has_animation("Attack"):
			animador.get_animation("Attack").loop_mode = Animation.LOOP_NONE
		_animacao = "Idle"
		animador.play("Idle")
		animador.seek(float(abs(get_instance_id()) % 17) / 17.0 * 2.0, true)

	var sombra := MeshInstance3D.new()
	sombra.name = "SombraDeContato"
	var plano := PlaneMesh.new()
	plano.size = Vector2(0.95, 0.75)
	sombra.mesh = plano
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = preload("res://assets/visual/sombra.png")
	sm.albedo_color = Color(0, 0, 0, 0.85)
	sm.no_depth_test = false
	sombra.material_override = sm
	sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sombra.position.y = 0.035
	modelo.add_child(sombra)

	if aparencia == "sobrevivente":
		var luz := Arte.luz(self, Vector3(0, 2.3, 0), "e8d3ad", 1.05, 5.5)
		luz.name = "LuzDoSobrevivente"

	if aparencia == "infectado":
		corpo.scale = Vector3.ONE * (0.96 + float(_variantes % 4) * 0.025)
	elif aparencia == "rafa":
		corpo.scale = Vector3(1.03, 0.98, 1.03)


func iniciar_animacao_especial() -> void:
	if animacao_especial:
		return
	parar()
	velocidade_real = 0.0
	animacao_especial = true
	if animador:
		_animador_ativo_antes = animador.active
		animador.pause()
		animador.active = false


func terminar_animacao_especial() -> void:
	if not animacao_especial:
		return
	animacao_especial = false
	parar()
	velocidade_real = 0.0
	if animador:
		animador.active = _animador_ativo_antes
		animador.speed_scale = 1.0
		_animacao = "Idle"
		if animador.has_animation("Idle"):
			animador.stop(true)
			animador.play("Idle", 0.12)


func ir_para(destino: Vector3) -> void:
	if animacao_especial:
		return
	if zona:
		caminho = zona.calcular_caminho(position, destino)


func parar() -> void:
	caminho = PackedVector3Array()
	movendo = false


## Anda pelo caminho e devolve a distância percorrida neste quadro.
func seguir(dt: float, velocidade: float) -> float:
	if animacao_especial:
		return 0.0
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
	velocidade_real = percorrido / dt if dt > 0.0 else 0.0
	return percorrido


func virar(dir: Vector3, dt: float) -> void:
	if animacao_especial:
		return
	if dir.length() > 0.001:
		modelo.rotation.y = lerp_angle(modelo.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-18.0 * dt))


func _process(dt: float) -> void:
	if Engine.is_editor_hint() or modelo == null or animador == null or animacao_especial:
		return
	if aparencia == "infectado" and _animacao == "Attack":
		if animador.is_playing() and animador.current_animation == "Attack":
			return
		_animacao = ""
	var desejada := "Idle"
	var v := velocidade_real
	if movendo:
		if v <= 0.001:
			v = 0.85 if aparencia == "infectado" else 3.6
		var limite := 1.45 if aparencia == "infectado" else 2.65
		if _animacao == "Run":
			limite -= 0.15
		desejada = "Run" if v >= limite and animador.has_animation("Run") else "Walk"
	if desejada != _animacao:
		var anterior := _animacao
		var fase_ciclo := 0.0
		if anterior in ["Walk", "Run"]:
			var duracao := animador.get_animation(anterior).length
			fase_ciclo = fmod(animador.current_animation_position, duracao) / maxf(duracao, 0.001)
		_animacao = desejada
		animador.play(desejada, 0.18 if desejada != "Idle" else 0.26)
		if anterior in ["Walk", "Run"] and desejada in ["Walk", "Run"]:
			animador.seek(fase_ciclo * animador.get_animation(desejada).length, false)
	if movendo:
		var escala := 1.0
		var corpo := modelo.get_node_or_null("CorpoBlender") as Node3D
		if corpo:
			escala = corpo.scale.z
		var referencia := float(_velocidades_animacao.get(desejada, 1.0)) * escala
		animador.speed_scale = v / maxf(referencia, 0.01)
	else:
		animador.speed_scale = 1.0
