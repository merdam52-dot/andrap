extends Camera3D
## Câmera ortográfica isométrica. Altere os valores no Inspetor para mudar o enquadramento.

@export var alvo: Node3D
@export var deslocamento := Vector3(14, 17, 14)
@export var zoom := 19.0

var tremor := 0.0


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
