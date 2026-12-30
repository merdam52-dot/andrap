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
	peso = move_toward(peso, 1.0 if j.furtivo else 0.0, dt * 5.0)
	if peso <= 0.001:
		return
	var sk: Skeleton3D = _r.sk
	for n in ["root", "spine03", "head", "upperleg01.L", "lowerleg01.L", "foot.L", "upperleg01.R", "lowerleg01.R", "foot.R"]:
		var b := sk.find_bone(n)
		_salvo.append([b, sk.get_bone_pose_position(b), sk.get_bone_pose_rotation(b)])
	var pes := []
	var rots := []
	for l in ["L", "R"]:
		pes.append(f._osso(_r, "foot." + l))
		rots.append(sk.get_bone_global_pose(sk.find_bone("foot." + l)).basis.orthonormalized().get_rotation_quaternion())
	var base: Basis = j.modelo.global_transform.basis
	var raiz := sk.find_bone("root")
	var desce := sk.global_transform.basis.inverse() * (Vector3.DOWN * 0.28 * peso - base.z * 0.06 * peso)
	sk.set_bone_pose_position(raiz, sk.get_bone_pose_position(raiz) + desce)
	f._girar_mundo(_r, "spine03", Quaternion(base.x.normalized(), 0.4 * peso))
	f._girar_mundo(_r, "head", Quaternion(base.x.normalized(), -0.3 * peso))
	for i in 2:
		var l: String = ["L", "R"][i]
		f._ik(_r, "upperleg01." + l, "lowerleg01." + l, "foot." + l, pes[i], base.z, 1.0)
		f._set_q(sk, sk.find_bone("foot." + l), rots[i])
