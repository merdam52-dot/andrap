extends Camera3D
## Câmera ortográfica isométrica. Altere os valores no Inspetor para mudar o enquadramento.

@export var alvo: Node3D
@export var deslocamento := Vector3(14, 17, 14)
@export var zoom := 19.0

const Sombrios = preload("res://assets/visual/sombrios/integracao/AssetsSombrios.gd")
var fundo_sombrio := ""
var seguir_fundo_sombrio := false

var tremor := 0.0
var fixa := false
var largura_fixa := 15.0


func _ready() -> void:
	projection = Camera3D.PROJECTION_ORTHOGONAL
	keep_aspect = Camera3D.KEEP_HEIGHT
	size = zoom
	near = 0.1
	far = 120.0
	current = true
	_atualizar()


func _process(dt: float) -> void:
	_atualizar()
	tremor = maxf(0.0, tremor - dt * 1.8)
	h_offset = randf_range(-tremor, tremor) * 0.25
	v_offset = randf_range(-tremor, tremor) * 0.25


func _atualizar() -> void:
	if fundo_sombrio != "":
		var posicao := alvo.global_position if alvo != null else Vector3.ZERO
		Sombrios.posicionar_camera(self, fundo_sombrio, posicao, seguir_fundo_sombrio)
		return
	if fixa:
		var tela_fixa := get_viewport().get_visible_rect().size
		var aspecto := tela_fixa.x / maxf(1.0, tela_fixa.y)
		size = minf(largura_fixa * 9.0 / 16.0, largura_fixa / aspecto)
		var e := deg_to_rad(47.0)
		global_position = Vector3(cos(e) * sin(PI / 4.0), sin(e), cos(e) * cos(PI / 4.0)) * 40.0
		look_at(Vector3.ZERO, Vector3.UP)
		return
	if alvo == null:
		return
	# Em telas largas, aproxima um pouco para manter os personagens legíveis.
	var tela := get_viewport().get_visible_rect().size
	size = zoom if tela.x <= tela.y else zoom * 0.72
	global_position = alvo.global_position + deslocamento
	look_at(alvo.global_position + Vector3(0, 0.5, 0), Vector3.UP)


func ponto_no_chao(tela: Vector2) -> Vector3:
	var origem := project_ray_origin(tela)
	var direcao := project_ray_normal(tela)
	var plano := Plane(Vector3.UP, 0.0)
	var ponto = plano.intersects_ray(origem, direcao)
	if ponto == null:
		return Vector3.ZERO
	return ponto
