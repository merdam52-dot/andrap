extends RefCounted
## Troca o sombreado de desenho dos personagens por um que reage às luzes do posto.

const SHADER := preload("res://prototipo_3p/shaders/personagem.gdshader")


static func aplicar(p: Personagem, preenchimento: float) -> Array[ShaderMaterial]:
	var lista: Array[ShaderMaterial] = []
	for m in p.modelo.find_children("*", "MeshInstance3D", true, false):
		var malha := m as MeshInstance3D
		if malha.name == "SombraDeContato":
			malha.position.y = 0.02
			continue
		malha.extra_cull_margin = 1.5
		for i in malha.mesh.get_surface_count():
			var original := malha.mesh.surface_get_material(i) as BaseMaterial3D
			var mat := ShaderMaterial.new()
			mat.shader = SHADER
			if original and original.albedo_texture:
				mat.set_shader_parameter("texturizado", true)
				mat.set_shader_parameter("textura", original.albedo_texture)
			mat.set_shader_parameter("preenchimento", preenchimento)
			malha.set_surface_override_material(i, mat)
			lista.append(mat)
	var luz := p.get_node_or_null("LuzDoSobrevivente")
	if luz:
		luz.queue_free()
	return lista
