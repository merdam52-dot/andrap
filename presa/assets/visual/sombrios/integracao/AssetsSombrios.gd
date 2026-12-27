extends RefCounted
## Auxiliares para integrar os assets em res://assets/visual/sombrios/.

const BASE := "res://assets/visual/sombrios/"


static var _cache := {}

static func ler_json(nome: String) -> Dictionary:
	if not _cache.has(nome):
		_cache[nome] = JSON.parse_string(FileAccess.get_file_as_string(BASE + nome))
	return _cache[nome]


static func vetor(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func eixos() -> Array:
	var e := deg_to_rad(47.0)
	var d := Vector3(cos(e) * sqrt(0.5), sin(e), cos(e) * sqrt(0.5))
	var r := Vector3(sqrt(0.5), 0, -sqrt(0.5))
	var u := d.cross(r).normalized()
	return [d, r, u]


static func ocultar_cenario(mapa: Node3D, preservar: Array) -> void:
	for filho in mapa.get_children():
		if filho in preservar:
			continue
		_ocultar(filho)


static func _ocultar(n: Node) -> void:
	if n is GeometryInstance3D:
		n.visible = false
	for filho in n.get_children():
		_ocultar(filho)


static func criar_fundo(mapa: Node3D, id: String) -> MeshInstance3D:
	var dados: Dictionary = ler_json("mapas.json")[id]
	var cam: Dictionary = dados["camera"]
	var centro := vetor(cam["center_godot"])
	var e := eixos()
	var d: Vector3 = e[0]
	var r: Vector3 = e[1]
	var u: Vector3 = e[2]
	var w := float(cam["width_meters"])
	var h := float(cam["height_meters"])
	var c := centro - d * 30.0
	var cantos := [
		[Vector2(0, 0), c - r * w * 0.5 + u * h * 0.5],
		[Vector2(1, 0), c + r * w * 0.5 + u * h * 0.5],
		[Vector2(1, 1), c + r * w * 0.5 - u * h * 0.5],
		[Vector2(0, 1), c - r * w * 0.5 - u * h * 0.5],
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_uv(cantos[i][0])
		st.set_normal(d)
		st.add_vertex(cantos[i][1])
	var fundo := MeshInstance3D.new()
	fundo.name = "FundoIlustrado"
	fundo.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load(BASE + "integracao/fundo_sombrio.gdshader")
	m.set_shader_parameter("textura", load(BASE + "fundos/" + id + ".webp"))
	fundo.material_override = m
	fundo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mapa.add_child(fundo)
	return fundo


static func posicionar_camera(camera: Camera3D, id: String, alvo: Vector3, seguir: bool = false) -> void:
	var cam: Dictionary = ler_json("mapas.json")[id]["camera"]
	var centro := vetor(cam["center_godot"])
	var e := eixos()
	var d: Vector3 = e[0]
	var r: Vector3 = e[1]
	var u: Vector3 = e[2]
	var w := float(cam["width_meters"])
	var h := float(cam["height_meters"])
	var tela := camera.get_viewport().get_visible_rect().size
	var aspecto := tela.x / maxf(1.0, tela.y)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.far = maxf(camera.far, 160.0)
	var ponto := centro
	if seguir:
		var altura := minf(16.56, minf(h, w / aspecto))
		var largura := altura * aspecto
		var rel := alvo - centro
		var x := clampf(rel.dot(r), -maxf(0.0, (w - largura) * 0.5), maxf(0.0, (w - largura) * 0.5))
		var y := clampf(rel.dot(u), -maxf(0.0, (h - altura) * 0.5), maxf(0.0, (h - altura) * 0.5))
		ponto = centro + r * x + u * y
		camera.size = altura
	else:
		camera.size = maxf(h, w / aspecto)
	camera.global_position = ponto + d * 40.0
	camera.look_at(ponto, Vector3.UP)


static func textura_item(tipo: String) -> Texture2D:
	var itens := ler_json("itens.json")
	if not itens.has(tipo):
		return null
	return load(BASE + str(itens[tipo]["file"]))


static func criar_sprite(pai: Node3D, tipo: String) -> MeshInstance3D:
	var itens := ler_json("itens.json")
	if not itens.has(tipo):
		return null
	var dados: Dictionary = itens[tipo]
	var tex: Texture2D = load(BASE + str(dados["file"]))
	var largura := float(dados["world_width"])
	var altura := largura * float(tex.get_height()) / float(tex.get_width())
	var q := QuadMesh.new()
	q.size = Vector2(largura, altura)
	q.center_offset = Vector3(0, altura * 0.5 - altura * float(dados["bottom_padding"]), 0)
	var n := MeshInstance3D.new()
	n.name = "ItemIlustrado"
	n.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load(BASE + "integracao/sprite_sombrio.gdshader")
	m.set_shader_parameter("textura", tex)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(n)
	return n

static func substituir_item(n: Node3D, tipo: String) -> MeshInstance3D:
	var itens := ler_json("itens.json")
	if not itens.has(tipo):
		return null
	for filho in n.get_children():
		if filho is MeshInstance3D:
			if filho.mesh is TorusMesh:
				continue
			filho.visible = false
	return criar_sprite(n, tipo)
