extends "res://scripts/ato1/Faca.gd"
## Reaproveita a animação do ataque furtivo e mantém o corpo no chão.


func _atualizar_corpos(_delta: float) -> void:
	for c in _corpos:
		if _existe(c.r):
			var sombra := (c.r.p as Personagem).modelo.get_node_or_null("SombraDeContato") as Node3D
			if sombra:
				sombra.visible = false
			z.corpo_no_chao(c.r.p)
	_corpos.clear()


## Derruba um infectado abatido a tiro, usando as mesmas ferramentas de pose.
func derrubar(inf: Personagem, direcao: Vector3) -> void:
	if _esqueleto(inf) == null:
		inf.eliminar()
		return
	inf.vivo = false
	inf.parar()
	inf.set_meta("decorativo", true)
	var r := _preparar(inf)
	var sombra := inf.modelo.get_node_or_null("SombraDeContato") as Node3D
	if sombra:
		sombra.visible = false
	var d := Vector3(direcao.x, 0, direcao.z).normalized()
	if d == Vector3.ZERO:
		d = Vector3.BACK
	var origem := inf.global_position
	var base := Basis(Vector3.UP.cross(d).normalized(), Vector3.UP, d)
	var tw := inf.create_tween()
	tw.tween_method(func(t: float):
		var antes := [_origem, _base]
		_origem = origem
		_base = base
		_pose_queda(r, t)
		_origem = antes[0]
		_base = antes[1], 0.0, 1.0, 0.75)
	tw.tween_callback(func(): z.corpo_no_chao(inf))


func _pose_queda(r: Dictionary, t: float) -> void:
	_aplicar(r.sk, r.base)
	var ei := _escala(r.p)
	var dobra := _s(0.0, 0.35, t)
	var cai := clampf((t - 0.15) / 0.75, 0.0, 1.0)
	cai = cai * cai
	var quadril := _local(_osso(r, "root"))
	var deitado := Basis(Vector3.BACK.cross(Vector3.UP), Vector3.BACK, Vector3.UP)
	var orient := _interp_base(Basis(Vector3.RIGHT, 0.25 * dobra), deitado, cai)
	var y := lerpf(lerpf(quadril.y, 0.7, dobra), 0.15 * ei, cai)
	var novo := Vector3(quadril.x, y, quadril.z + 0.35 * cai)
	_raiz(r, novo, orient)
	for nome in ["spine05", "spine04", "spine03", "spine02", "spine01", "neck01", "neck02", "neck03", "head"]:
		_orientar(r, nome, orient, cai)
	_girar(r, "head", orient.y, 0.4 * cai)
	for n in 2:
		var lado := "L" if n == 0 else "R"
		var sinal := 1.0 if n == 0 else -1.0
		var pe := _mundo(novo + orient * Vector3(sinal * 0.2, -0.8, 0.0) * ei)
		pe.y = maxf(pe.y, 0.09)
		_perna(r, lado, pe, orient * Vector3(0, 0, 1), orient, maxf(cai, 0.01))
		var mao := _mundo(novo + orient * Vector3(sinal * 0.55, 0.05 + 0.2 * n, 0.0) * ei)
		mao.y = maxf(mao.y, 0.08)
		_braco(r, lado, mao, orient * Vector3(sinal, -0.5, 0), cai)
