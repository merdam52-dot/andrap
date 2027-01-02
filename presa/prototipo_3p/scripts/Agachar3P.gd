extends Node
## Postura agachada procedural sobre as animações de andar e parado.

var z: Node3D
var peso := 0.0
var _r := {}
var _salvo := []


class Restaurador extends Node:
	var dono: Node

	func _process(_dt: float) -> void:
		dono.restaurar()


func _ready() -> void:
	process_priority = 40
	var sk: Skeleton3D = z.faca._esqueleto(z.jogador)
	_r = {"sk": sk}
	var r := Restaurador.new()
	r.dono = self
	r.process_priority = -90
	add_child(r)


func restaurar() -> void:
	var sk: Skeleton3D = _r.sk
	for s in _salvo:
		sk.set_bone_pose_position(s[0], s[1])
		sk.set_bone_pose_rotation(s[0], s[2])
	_salvo.clear()


func _process(dt: float) -> void:
	var j = z.jogador
	var f = z.faca
	if j.animacao_especial:
		peso = 0.0
		return
	peso = move_toward(peso, 1.0 if j.furtivo else 0.0, dt * 4.2)
	var vel: float = z._vel.length()
	var corrida := 0.0
	var passo := 0.0
	if vel > 2.3 and not j.furtivo:
		corrida = clampf((vel - 2.3) / 1.6, 0.0, 1.0)
	elif vel > 0.35 and not j.furtivo:
		corrida = 0.22
	if j.movendo and j.animador:
		passo = sin(j.animador.current_animation_position * TAU * (2.4 if corrida > 0.6 else 1.7))
	if peso <= 0.001 and corrida <= 0.001:
		return
	var sk: Skeleton3D = _r.sk
	var ossos := ["root", "spine03", "spine01", "head", "upperleg01.L", "lowerleg01.L", "foot.L", "upperleg01.R", "lowerleg01.R", "foot.R"]
	if peso > 0.001 or corrida > 0.001:
		ossos.append_array(["upperarm01.L", "lowerarm01.L", "wrist.L", "upperarm01.R", "lowerarm01.R", "wrist.R"])
	for n in ossos:
		var b := sk.find_bone(n)
		if b >= 0:
			_salvo.append([b, sk.get_bone_pose_position(b), sk.get_bone_pose_rotation(b)])
	var pes := []
	var rots := []
	for l in ["L", "R"]:
		pes.append(f._osso(_r, "foot." + l))
		rots.append(sk.get_bone_global_pose(sk.find_bone("foot." + l)).basis.orthonormalized().get_rotation_quaternion())
	var base: Basis = j.modelo.global_transform.basis
	f._base = base
	if corrida > 0.001:
		f._girar_mundo(_r, "spine01", Quaternion(base.x.normalized(), (0.10 + 0.12 * corrida)))
		f._girar_mundo(_r, "spine03", Quaternion(base.x.normalized(), (0.06 + 0.10 * corrida)))
		f._girar_mundo(_r, "head", Quaternion(base.x.normalized(), -0.06 * corrida))
		# Braços um pouco mais fechados na corrida, sem travar o balanço da animação.
		for l in ["L", "R"]:
			var lado := 1.0 if l == "L" else -1.0
			f._girar_mundo(_r, "upperarm01." + l, Quaternion(base.z.normalized(), -0.12 * corrida * lado))
	if peso <= 0.001:
		return
	var raiz := sk.find_bone("root")
	var sobe := passo * 0.025 * peso if j.movendo else 0.0
	var desce := sk.global_transform.basis.inverse() * (Vector3.DOWN * (0.36 * peso - sobe) - base.z * 0.10 * peso)
	sk.set_bone_pose_position(raiz, sk.get_bone_pose_position(raiz) + desce)
	f._girar_mundo(_r, "spine03", Quaternion(base.x.normalized(), 0.50 * peso))
	f._girar_mundo(_r, "spine01", Quaternion(base.x.normalized(), 0.12 * peso))
	f._girar_mundo(_r, "head", Quaternion(base.x.normalized(), -0.36 * peso))
	for i in 2:
		var l: String = ["L", "R"][i]
		f._ik(_r, "upperleg01." + l, "lowerleg01." + l, "foot." + l, pes[i], base.z, 1.0)
		f._set_q(sk, sk.find_bone("foot." + l), rots[i])
		var lado := 1.0 if l == "L" else -1.0
		var avanco := 0.30 + passo * 0.04 * lado
		var mao: Vector3 = j.global_position + base.z * avanco + base.x * 0.20 * lado + Vector3(0, 0.68 + sobe, 0)
		f._braco(_r, l, mao, Vector3(lado, -0.35, 0.15), peso)
