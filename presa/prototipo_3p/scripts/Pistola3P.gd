extends "res://scripts/ato1/Combate.gd"
## Usa o modelo e as animações da pistola com mira livre.

var mira: Node3D


func _ready() -> void:
	super._ready()
	mira = Node3D.new()
	z.add_child(mira)


func pistola_equipada() -> bool:
	return z.arma == "pistola"


func alinhado(_p: Personagem, _destino: Vector3) -> bool:
	return true


func _visual(p: Personagem) -> Dictionary:
	var novo := not _visuais.has(p.get_instance_id())
	var v := super._visual(p)
	if novo:
		for m in v.arma.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				var mat = m.get_surface_override_material(i)
				if mat:
					mat.emission *= 0.2
	return v


func _process(delta: float) -> void:
	if not is_instance_valid(z) or not is_instance_valid(z.jogador):
		return
	var j: Personagem = z.jogador
	var mostrar: bool = pistola_equipada() and not z.faca.ativo and z.vida > 0.0
	var destino: Node3D = null
	if mostrar and z.arma_erguida():
		var frente := j.modelo.global_transform.basis.z
		var ombro := j.global_position + Vector3(0, 1.42, 0) - j.modelo.global_transform.basis.x * 0.18
		var d: Vector3 = z.ponto_mira - ombro
		var plano := Vector3(d.x, 0, d.z)
		var dist := maxf(plano.length(), 1.5)
		var horiz := frente
		if plano.length() > 0.5:
			var desvio := clampf(frente.signed_angle_to(plano.normalized(), Vector3.UP), -0.35, 0.35)
			horiz = frente.rotated(Vector3.UP, desvio)
		var inclinacao := clampf(d.y / dist, -0.7, 0.7)
		mira.global_position = ombro + (horiz + Vector3.UP * inclinacao) * 6.0 - Vector3(0, 1.25, 0)
		destino = mira
	_atualizar_visual(j, mostrar, destino, minf(delta, 0.1), z.fase == z.Fase.PAUSA)
	var v = _visuais.get(j.get_instance_id())
	if v:
		v.linha.visible = false
		v.marca.visible = false


func cano() -> Vector3:
	var v = _visuais.get(z.jogador.get_instance_id())
	if v and is_instance_valid(v.arma):
		return (v.arma as Node3D).global_transform * Vector3(0, 0.039, 0.267)
	return z.jogador.global_position + Vector3(0, 1.4, 0)


func disparar() -> void:
	var v := _visual(z.jogador)
	v.recuo = 1.0
	v.disparo = 0.0
	v.peso = maxf(float(v.peso), 0.85)
