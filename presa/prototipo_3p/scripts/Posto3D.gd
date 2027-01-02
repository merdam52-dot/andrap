extends Node3D
## Monta o posto de gasolina em 3D: geometria, materiais, luzes e colisão.

const BASE := "res://prototipo_3p/"
const LIMITE := Rect2(-19.0, -17.0, 38.0, 36.0)

# Cada obstáculo: centro (x, z), meia extensão, ângulo, base e topo.
var obstaculos: Array[Dictionary] = []
var ambiente: Environment
var cobertura: Node3D
var efeitos_3p: Node3D
var arvores_frente: Node3D
var teto_loja: Node3D
var porta_loja: Node3D
var porta_casinha: Node3D
var chave_casinha: Node3D
var radio_no_balcao: Node3D
var _bloqueio_porta := {}
var _bloqueio_casinha := {}
var sol: DirectionalLight3D
var _mats := {}
var _malhas := {}
var _cenas := {}
var _pisca: Array = []
var _fogo: OmniLight3D
var _tempo := 0.0
var _rng := RandomNumberGenerator.new()
var _ruido: Texture2D


func construir() -> void:
	_rng.seed = 2026
	_ruido = load(BASE + "assets/gerados/ruido.png")
	efeitos_3p = _grupo(self, Vector3.ZERO, 0.0, "Efeitos3P")
	arvores_frente = _grupo(self, Vector3.ZERO, 0.0, "ArvoresFrente")
	_atmosfera()
	_materiais()
	_chao()
	_cobertura()
	_loja()
	_oficina()
	_objetos()
	_densidade()
	_cercas()
	_vegetacao()
	_nevoa()


func modo_isometrico(iso: bool) -> void:
	efeitos_3p.visible = not iso
	arvores_frente.visible = not iso
	if teto_loja:
		teto_loja.visible = not iso
	for m in cobertura.find_children("*", "GeometryInstance3D", true, false):
		m.visible = not iso
	ambiente.fog_enabled = not iso
	ambiente.ambient_light_energy = 1.3 if iso else 0.75
	sol.directional_shadow_max_distance = 70.0 if iso else 40.0


func _process(dt: float) -> void:
	_tempo += dt
	for p in _pisca:
		var t: float = _tempo + p.fase
		var ciclo := fmod(t, 7.0)
		var v := 1.0
		if ciclo > 5.6:
			v = 1.0 if sin(t * 47.0) + sin(t * 13.0) > 0.3 else 0.08
		p.luz.light_energy = p.energia * v
		p.mat.emission_energy_multiplier = 3.0 * v + 0.1
		if p.has("feixe"):
			p.feixe.set_shader_parameter("forca", p.forca * v)
		if p.has("halo"):
			p.halo.modulate.a = 0.5 * v
	if _fogo:
		_fogo.light_energy = 2.2 + sin(_tempo * 9.0) * 0.25 + sin(_tempo * 23.0) * 0.18 + sin(_tempo * 3.1) * 0.3


# ---------- Colisão ----------

func bloquear(centro: Vector3, tam: Vector3, ang := 0.0, bloqueia_passos := true) -> void:
	obstaculos.append({"c": Vector2(centro.x, centro.z), "m": Vector2(tam.x, tam.z) * 0.5,
		"cos": cos(ang), "sin": sin(ang), "y0": centro.y - tam.y * 0.5, "y1": centro.y + tam.y * 0.5, "anda": bloqueia_passos})


func _local(o: Dictionary, p: Vector2) -> Vector2:
	var d: Vector2 = p - o.c
	return Vector2(d.x * o.cos - d.y * o.sin, d.x * o.sin + d.y * o.cos)


func _mundo(o: Dictionary, l: Vector2) -> Vector2:
	return o.c + Vector2(l.x * o.cos + l.y * o.sin, -l.x * o.sin + l.y * o.cos)


func livre(p: Vector3, raio := 0.3) -> bool:
	var q := Vector2(p.x, p.z)
	if not LIMITE.has_point(q):
		return false
	for o in obstaculos:
		if not o.anda:
			continue
		var l := _local(o, q)
		var m: Vector2 = o.m
		var perto := Vector2(clampf(l.x, -m.x, m.x), clampf(l.y, -m.y, m.y))
		if perto.distance_squared_to(l) < raio * raio:
			return false
	return true


## Empurra um círculo para fora dos obstáculos, permitindo deslizar nas paredes.
func resolver(p: Vector3, raio := 0.32) -> Vector3:
	var q := Vector2(p.x, p.z)
	for _i in 2:
		for o in obstaculos:
			if not o.anda:
				continue
			var l := _local(o, q)
			var m: Vector2 = o.m
			if absf(l.x) > m.x + raio or absf(l.y) > m.y + raio:
				continue
			var perto := Vector2(clampf(l.x, -m.x, m.x), clampf(l.y, -m.y, m.y))
			var d := l - perto
			var dist := d.length()
			if dist >= raio:
				continue
			if dist > 0.0001:
				l = perto + d / dist * raio
			elif m.x - absf(l.x) < m.y - absf(l.y):
				l.x = signf(l.x + 0.0001) * (m.x + raio)
			else:
				l.y = signf(l.y + 0.0001) * (m.y + raio)
			q = _mundo(o, l)
	q.x = clampf(q.x, LIMITE.position.x, LIMITE.end.x)
	q.y = clampf(q.y, LIMITE.position.y, LIMITE.end.y)
	return Vector3(q.x, 0.0, q.y)


## Distância até o primeiro obstáculo ao longo de um raio, ou INF.
func raio(origem: Vector3, dir: Vector3, alcance: float, margem := 0.0) -> float:
	var melhor := alcance
	var achou := false
	if dir.y < -0.0001:
		var t := (margem - origem.y) / dir.y
		if t >= 0.0 and t < melhor:
			melhor = t
			achou = true
	for o in obstaculos:
		var l := _local(o, Vector2(origem.x, origem.z))
		var ld := Vector2(dir.x * o.cos - dir.z * o.sin, dir.x * o.sin + dir.z * o.cos)
		var lo := Vector3(l.x, origem.y, l.y)
		var d3 := Vector3(ld.x, dir.y, ld.y)
		var mn := Vector3(-o.m.x - margem, o.y0 - margem, -o.m.y - margem)
		var mx := Vector3(o.m.x + margem, o.y1 + margem, o.m.y + margem)
		var t0 := 0.0
		var t1 := melhor
		var ok := true
		for e in 3:
			if absf(d3[e]) < 0.000001:
				if lo[e] < mn[e] or lo[e] > mx[e]:
					ok = false
					break
			else:
				var a := (mn[e] - lo[e]) / d3[e]
				var b := (mx[e] - lo[e]) / d3[e]
				t0 = maxf(t0, minf(a, b))
				t1 = minf(t1, maxf(a, b))
				if t0 > t1:
					ok = false
					break
		if ok:
			melhor = t0
			achou = true
	return melhor if achou else INF


func linha_livre(a: Vector3, b: Vector3, altura := 1.2) -> bool:
	var o := Vector3(a.x, altura, a.z)
	var d := Vector3(b.x, altura, b.z) - o
	var n := d.length()
	if n < 0.01:
		return true
	return raio(o, d / n, n) == INF


# ---------- Peças ----------

func _grupo(pai: Node3D, pos: Vector3, ang := 0.0, nome := "") -> Node3D:
	var g := Node3D.new()
	if nome != "":
		g.name = nome
	g.position = pos
	g.rotation.y = ang
	pai.add_child(g)
	return g


func _inst(pai: Node3D, malha: Mesh, pos: Vector3, mat, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = malha
	n.material_override = _mats[mat] if mat is String else mat
	n.position = pos
	n.rotation_degrees = rot
	pai.add_child(n)
	return n


func _cx(pai: Node3D, pos: Vector3, tam: Vector3, mat, rot := Vector3.ZERO) -> MeshInstance3D:
	var k := "c%s" % tam
	if not _malhas.has(k):
		var b := BoxMesh.new()
		b.size = tam
		_malhas[k] = b
	return _inst(pai, _malhas[k], pos, mat, rot)


func _cil(pai: Node3D, pos: Vector3, r: float, h: float, mat, rot := Vector3.ZERO, r_topo := -1.0) -> MeshInstance3D:
	if r_topo < 0.0:
		r_topo = r
	var k := "y%s|%s|%s" % [r, h, r_topo]
	if not _malhas.has(k):
		var c := CylinderMesh.new()
		c.bottom_radius = r
		c.top_radius = r_topo
		c.height = h
		c.radial_segments = 16 if r > 0.08 else 8
		c.rings = 1
		_malhas[k] = c
	return _inst(pai, _malhas[k], pos, mat, rot)


func _barra(pai: Node3D, a: Vector3, b: Vector3, r: float, mat) -> MeshInstance3D:
	var d := b - a
	var n := _cil(pai, (a + b) * 0.5, r, snappedf(d.length(), 0.01), mat)
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	n.basis = Basis(x, y, x.cross(y))
	return n


func _tubo(pai: Node3D, pts: PackedVector3Array, r: float, mat, lados := 6, r_fim := -1.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tubo_st(st, pts, r, r if r_fim < 0.0 else r_fim, lados)
	st.generate_tangents()
	return _inst(pai, st.commit(), Vector3.ZERO, mat)


func _tubo_st(st: SurfaceTool, pts: PackedVector3Array, r0: float, r1: float, lados: int) -> void:
	var aneis := []
	var ref := Vector3.RIGHT
	for i in pts.size():
		var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if i == 0 and absf(t.dot(ref)) > 0.9:
			ref = Vector3.FORWARD
		var x := (ref - t * ref.dot(t)).normalized()
		ref = x
		var z := t.cross(x)
		var r := lerpf(r0, r1, float(i) / float(pts.size() - 1))
		var anel := []
		for j in lados + 1:
			var a := TAU * j / lados
			var n := x * cos(a) + z * sin(a)
			anel.append([pts[i] + n * r, n, Vector2(float(j) / lados, i * 0.5)])
		aneis.append(anel)
	for i in pts.size() - 1:
		for j in lados:
			for v in [aneis[i][j], aneis[i + 1][j], aneis[i][j + 1], aneis[i][j + 1], aneis[i + 1][j], aneis[i + 1][j + 1]]:
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])


func _modelo(pai: Node3D, nome: String, pos: Vector3, ang := 0.0, esc := 1.0) -> Node3D:
	if not _cenas.has(nome):
		var caminho := BASE + "assets/modelos/%s/%s.gltf" % [nome, nome]
		if not ResourceLoader.exists(caminho):
			caminho = BASE + "assets/modelos/%s/%s.glb" % [nome, nome]
		_cenas[nome] = load(caminho)
	var n: Node3D = _cenas[nome].instantiate()
	n.position = pos
	n.rotation_degrees.y = ang
	n.scale = Vector3.ONE * esc
	pai.add_child(n)
	return n


func _prop(nome: String, pos: Vector3, ang: float, tam: Vector3, esc := 1.0) -> Node3D:
	var n := _modelo(self, nome, pos, ang, esc)
	if tam != Vector3.ZERO:
		bloquear(Vector3(pos.x, tam.y * 0.5, pos.z), tam, deg_to_rad(ang))
	return n


func _texto(pai: Node3D, txt: String, pos: Vector3, tam: float, cor: Color, ang := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = txt
	l.font = load("res://assets/fonts/BebasNeue-Regular.ttf")
	l.font_size = 128
	l.pixel_size = tam / 128.0
	l.outline_size = 0
	l.modulate = cor
	l.shaded = true
	l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.position = pos
	l.rotation_degrees.y = ang
	pai.add_child(l)
	return l


# ---------- Materiais ----------

func _sup(nome: String, tex: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(BASE + "shaders/superficie.gdshader")
	m.set_shader_parameter("cor_tex", load(BASE + "assets/texturas/%s_cor.jpg" % tex))
	m.set_shader_parameter("nor_tex", load(BASE + "assets/texturas/%s_normal.jpg" % tex))
	m.set_shader_parameter("arm_tex", load(BASE + "assets/texturas/%s_arm.jpg" % tex))
	m.set_shader_parameter("desgaste_tex", load(BASE + "assets/texturas/ferrugem_cor.jpg"))
	m.set_shader_parameter("ruido", _ruido)
	for k in params:
		m.set_shader_parameter(k, params[k])
	_mats[nome] = m
	return m


func _liso(nome: String, cor: Color, rug := 0.8, metal := 0.0, emissao := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rug
	m.metallic = metal
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = emissao
	_mats[nome] = m
	return m


func _materiais() -> void:
	_sup("parede", "reboco", {"escala": 0.28, "tinta": Color(0.85, 0.82, 0.74), "saturacao": 0.3, "sujeira": 0.9})
	_sup("concreto", "concreto", {"escala": 0.35, "saturacao": 0.3, "ganho": 0.8, "sujeira": 0.5})
	_sup("concreto_escuro", "concreto", {"escala": 0.35, "saturacao": 0.3, "ganho": 0.5})
	_sup("vermelho", "metal", {"escala": 0.8, "tinta": Color(0.48, 0.11, 0.07), "pintura": 1.0, "desgaste": 0.35, "rugosidade": 0.9, "relevo": 0.5})
	_sup("branco", "metal", {"escala": 0.8, "tinta": Color(0.62, 0.6, 0.55), "pintura": 1.0, "desgaste": 0.18, "sujeira": 0.8, "relevo": 0.5})
	_sup("azul", "metal", {"escala": 0.8, "tinta": Color(0.12, 0.2, 0.3), "pintura": 1.0, "desgaste": 0.3, "relevo": 0.5})
	_sup("amarelo", "metal", {"escala": 1.0, "tinta": Color(0.6, 0.42, 0.08), "pintura": 1.0, "desgaste": 0.45})
	_sup("aco", "metal", {"escala": 1.0, "tinta": Color(0.16, 0.17, 0.18), "pintura": 1.0, "desgaste": 0.25, "metal": 0.4, "rugosidade": 0.8})
	_sup("ferrugem", "ferrugem", {"escala": 0.7, "tinta": Color(0.7, 0.6, 0.55), "saturacao": 0.8})
	_sup("telha", "telha", {"escala": 0.6, "tinta": Color(0.7, 0.72, 0.72), "saturacao": 0.5, "metal": 0.3, "sujeira": 0.7})
	_sup("madeira", "madeira", {"escala": 0.9, "tinta": Color(1.0, 0.9, 0.8), "ganho": 1.6, "sujeira": 0.4})
	_sup("casca", "casca", {"escala": 1.2, "saturacao": 0.4, "ganho": 0.8, "sujeira": 0.2})
	_sup("carro_a", "metal", {"escala": 0.7, "tinta": Color(0.36, 0.1, 0.07), "pintura": 1.0, "desgaste": 0.25, "rugosidade": 0.6, "relevo": 0.3, "local_uv": true, "sujeira": 0.8})
	_sup("carro_b", "metal", {"escala": 0.7, "tinta": Color(0.25, 0.32, 0.36), "pintura": 1.0, "desgaste": 0.22, "rugosidade": 0.6, "relevo": 0.3, "local_uv": true, "sujeira": 0.8})
	_sup("carro_c", "metal", {"escala": 0.7, "tinta": Color(0.45, 0.42, 0.33), "pintura": 1.0, "desgaste": 0.3, "rugosidade": 0.6, "relevo": 0.3, "local_uv": true, "sujeira": 0.8})
	_liso("borracha", Color(0.03, 0.03, 0.03), 0.9)
	_liso("escuro", Color(0.02, 0.02, 0.02), 1.0)
	_liso("vidro", Color(0.04, 0.06, 0.07), 0.12, 0.6)
	_liso("cromo", Color(0.5, 0.5, 0.5), 0.35, 0.8)
	_liso("farol", Color(0.55, 0.55, 0.5), 0.2, 0.3)
	_liso("lanterna_carro", Color(0.3, 0.02, 0.02), 0.3)
	_liso("janela_acesa", Color(0.45, 0.24, 0.1), 0.5, 0.0, 0.35)
	var jan := StandardMaterial3D.new()
	jan.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	jan.albedo_texture = load(BASE + "assets/gerados/janela.jpg")
	_mats["janela"] = jan
	

func _mancha(pai: Node3D, pos: Vector3, tam: Vector2, cor: Color, rot := Vector3(-90, 0, 0), tex := "mancha") -> MeshInstance3D:
	var k := "m%s%s" % [cor, tex]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(BASE + "assets/gerados/%s.png" % tex)
		m.albedo_color = cor
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.35 if cor.r > cor.g * 2.0 else 0.9
		m.metallic_specular = 0.3
		_mats[k] = m
	var q := QuadMesh.new()
	q.size = tam
	var n := _inst(pai, q, pos, _mats[k], rot)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func sangue(pos: Vector3, tam := 1.3) -> void:
	_mancha(self, Vector3(pos.x, 0.012, pos.z), Vector2(tam, tam), Color(0.22, 0.015, 0.01, 0.85), Vector3(-90, randf() * 360.0, 0))


# ---------- Luz e atmosfera ----------

func _atmosfera() -> void:
	var ceu_mat := ShaderMaterial.new()
	ceu_mat.shader = load(BASE + "shaders/ceu.gdshader")
	ceu_mat.set_shader_parameter("ruido", _ruido)
	var ceu := Sky.new()
	ceu.sky_material = ceu_mat
	ceu.radiance_size = Sky.RADIANCE_SIZE_64
	ambiente = Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = ceu
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.42, 0.5, 0.64)
	ambiente.ambient_light_energy = 0.75
	ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.tonemap_exposure = 1.45
	ambiente.tonemap_white = 6.0
	ambiente.glow_enabled = true
	ambiente.glow_intensity = 0.7
	ambiente.glow_bloom = 0.08
	ambiente.glow_hdr_threshold = 0.9
	ambiente.fog_enabled = true
	ambiente.fog_light_color = Color(0.16, 0.19, 0.23)
	ambiente.fog_light_energy = 1.0
	ambiente.fog_density = 0.032
	ambiente.fog_sky_affect = 0.35
	ambiente.adjustment_enabled = true
	ambiente.adjustment_contrast = 1.08
	ambiente.adjustment_saturation = 0.85
	var we := WorldEnvironment.new()
	we.environment = ambiente
	add_child(we)

	sol = DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-38, 150, 0)
	sol.light_color = Color(0.55, 0.66, 0.9)
	sol.light_energy = 0.4
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 40.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sol)


func _omni(pos: Vector3, cor: Color, energia: float, alcance: float, sombra := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = cor
	l.light_energy = energia
	l.omni_range = alcance
	l.omni_attenuation = 1.3
	l.shadow_enabled = sombra
	add_child(l)
	return l


func _spot(pos: Vector3, cor: Color, energia: float, alcance: float, ang: float, sombra := false) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.position = pos
	l.rotation_degrees.x = -90
	l.light_color = cor
	l.light_energy = energia
	l.spot_range = alcance
	l.spot_angle = ang
	l.spot_attenuation = 0.9
	l.spot_angle_attenuation = 1.2
	l.shadow_enabled = sombra
	add_child(l)
	return l


func _feixe(topo: Vector3, altura: float, raio_b: float, cor: Color, forca: float) -> ShaderMaterial:
	var c := CylinderMesh.new()
	c.top_radius = 0.25
	c.bottom_radius = raio_b
	c.height = altura
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 24
	c.rings = 1
	var m := ShaderMaterial.new()
	m.shader = load(BASE + "shaders/feixe.gdshader")
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("forca", forca)
	m.set_shader_parameter("altura", altura)
	m.set_shader_parameter("ruido", _ruido)
	var n := _inst(efeitos_3p, c, topo - Vector3(0, altura * 0.5, 0), m)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _halo(pos: Vector3, tam: float, cor: Color, alfa := 0.5) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = load(BASE + "assets/gerados/brilho.png")
	s.pixel_size = tam / 256.0
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.modulate = Color(cor.r, cor.g, cor.b, alfa)
	s.shaded = false
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = s.texture
	m.disable_fog = true
	s.material_override = m
	s.position = pos
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	efeitos_3p.add_child(s)
	return s


func _chao() -> void:
	var m := ShaderMaterial.new()
	m.shader = load(BASE + "shaders/chao.gdshader")
	for t in ["asfalto", "concreto", "terra"]:
		m.set_shader_parameter(t + "_cor", load(BASE + "assets/texturas/%s_cor.jpg" % t))
		m.set_shader_parameter(t + "_nor", load(BASE + "assets/texturas/%s_normal.jpg" % t))
	m.set_shader_parameter("ruido", _ruido)
	# Ladrilhos separados respeitam o limite de luzes por malha do renderizador.
	var p := PlaneMesh.new()
	p.size = Vector2(12, 12)
	for x in range(-6, 6):
		for z in range(-6, 6):
			var n := _inst(self, p, Vector3(x * 12 + 6, 0, z * 12 + 6), m)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------- Cobertura e bombas ----------

func _cobertura() -> void:
	cobertura = _grupo(self, Vector3.ZERO, 0.0, "Cobertura")
	var h := 4.6
	var w := 13.0
	var d := 7.0
	_cx(cobertura, Vector3(0, h + 0.35, 0), Vector3(w, 0.7, d), "branco")
	_cx(cobertura, Vector3(0, h + 0.42, 0), Vector3(w + 0.06, 0.26, d + 0.06), "vermelho")
	_cx(cobertura, Vector3(0, h + 0.2, 0), Vector3(w + 0.05, 0.08, d + 0.05), "azul")
	_cx(cobertura, Vector3(0, h + 0.72, 0), Vector3(w + 0.12, 0.06, d + 0.12), "aco")
	_cx(cobertura, Vector3(0, h - 0.01, 0), Vector3(w - 0.3, 0.04, d - 0.3), "telha")
	for i in 7:
		_cx(cobertura, Vector3(-6 + i * 2, h - 0.05, 0), Vector3(0.08, 0.08, d - 0.3), "aco")
	# Placa pendurada, meio solta.
	_cx(cobertura, Vector3(4.6, h - 0.5, 3.3), Vector3(1.6, 0.04, 1.0), "telha", Vector3(55, 8, 12))
	for lado in [1.0, -1.0]:
		var placa := _grupo(cobertura, Vector3(0, h + 0.4, lado * (d * 0.5 + 0.05)), 0.0 if lado > 0 else PI)
		_cx(placa, Vector3.ZERO, Vector3(4.4, 0.62, 0.06), "aco")
		_texto(placa, "ESTRADA VELHA", Vector3(0, 0, 0.04), 0.62, Color(0.85, 0.8, 0.7))
	bloquear(Vector3(0, h + 0.35, 0), Vector3(w, 0.7, d), 0.0, false)

	var fria := Color(0.78, 0.9, 1.0)
	var i := 0
	for x in [-4.0, 0.0, 4.0]:
		for z in [-2.0, 2.0]:
			_cx(cobertura, Vector3(x, h - 0.08, z), Vector3(1.3, 0.08, 0.4), "aco")
			var acesa := i in [1, 2, 5]
			var mat: Material = _liso("lamp%d" % i, fria, 0.5, 0.0, 3.0) if acesa else _mats["farol"]
			_cx(cobertura, Vector3(x, h - 0.13, z), Vector3(1.2, 0.03, 0.3), mat)
			if acesa:
				var pos := Vector3(x, h - 0.2, z)
				var luz := _spot(pos, fria, 3.2, 11.0, 62.0, i == 1)
				var f := _feixe(pos, h - 0.2, 2.6, fria, 0.12)
				var halo := _halo(pos - Vector3(0, 0.1, 0), 2.4, fria)
				if i == 5:
					_pisca.append({"luz": luz, "energia": 3.2, "mat": mat, "feixe": f, "forca": 0.12, "halo": halo, "fase": 0.0})
			i += 1
	_omni(Vector3(-1.0, 2.6, 0.5), fria, 0.9, 9.0)

	for x in [-3.6, 3.6]:
		# Ilha de concreto.
		_cx(self, Vector3(x, 0.09, 0), Vector3(1.1, 0.18, 4.2), "concreto")
		for s in [-1.0, 1.0]:
			_cil(self, Vector3(x, 0.09, s * 2.1), 0.55, 0.18, "concreto")
			_cil(self, Vector3(x, 0.6, s * 2.25), 0.07, 0.9, "amarelo")
			_cil(self, Vector3(x, 0.85, s * 2.25), 0.073, 0.1, "borracha")
			# Pilar.
			_cx(self, Vector3(x, h * 0.5, s * 1.5), Vector3(0.32, h, 0.32), "branco")
			_cx(self, Vector3(x, 0.7, s * 1.5), Vector3(0.36, 1.1, 0.36), "vermelho")
			_cx(self, Vector3(x, h - 0.2, s * 1.5), Vector3(0.5, 0.3, 0.5), "aco")
		bloquear(Vector3(x, 1.0, 0), Vector3(1.0, 2.0, 4.6))
		_bomba(Vector3(x, 0.18, 0), x < 0)


func _bomba(pos: Vector3, acesa: bool) -> void:
	var g := _grupo(self, pos)
	_cx(g, Vector3(0, 0.06, 0), Vector3(0.62, 0.12, 1.1), "aco")
	_cx(g, Vector3(0, 0.6, 0), Vector3(0.5, 1.0, 0.95), "vermelho")
	_cx(g, Vector3(0, 1.45, 0), Vector3(0.46, 0.72, 0.9), "branco")
	_cx(g, Vector3(0, 1.9, 0), Vector3(0.56, 0.2, 1.04), "vermelho")
	_cx(g, Vector3(0, 1.1, 0), Vector3(0.54, 0.05, 1.0), "aco")
	for s in [-1.0, 1.0]:
		var f := _grupo(g, Vector3(s * 0.235, 0, 0), s * PI * 0.5)
		_cx(f, Vector3(0, 1.52, 0.005), Vector3(0.7, 0.36, 0.02), "escuro")
		var t := _texto(f, "0.00" if acesa else "-- --", Vector3(0, 1.56, 0.02), 0.2, Color(0.4, 1.0, 0.6) if acesa else Color(0.3, 0.3, 0.3))
		t.shaded = not acesa
		_cx(f, Vector3(0, 1.24, 0.02), Vector3(0.7, 0.1, 0.02), "aco")
		for k in 3:
			_cx(f, Vector3(-0.2 + k * 0.2, 1.24, 0.035), Vector3(0.12, 0.06, 0.01), ["amarelo", "vermelho", "azul"][k])
		_cx(f, Vector3(0, 0.6, 0.02), Vector3(0.75, 0.75, 0.02), "branco")
		_texto(f, "DIESEL" if acesa else "GASOLINA", Vector3(-0.08, 0.75, 0.035), 0.13, Color(0.1, 0.1, 0.1))
		# Bico e mangueira.
		_cx(f, Vector3(0.36, 1.0, 0.06), Vector3(0.1, 0.22, 0.1), "aco")
		_cx(f, Vector3(0.36, 1.05, 0.13), Vector3(0.06, 0.2, 0.08), "borracha", Vector3(-20, 0, 0))
		var pts := PackedVector3Array()
		for k in 13:
			var u := k / 12.0
			var y := lerpf(1.75, 0.95, u) - sin(u * PI) * 1.15
			pts.append(Vector3(lerpf(0.44, 0.36, u) + sin(u * PI) * 0.2, y, lerpf(-0.1, 0.14, u) + sin(u * PI) * 0.12))
		_tubo(f, pts, 0.022, "borracha")


# ---------- Loja ----------

func _janela(g: Node3D, x: float, largura: float, acesa: bool) -> void:
	var y := 1.65
	var h := 1.5
	if acesa:
		var q := QuadMesh.new()
		q.size = Vector2(largura, h)
		_inst(g, q, Vector3(x, y, 0.02), "janela")
	else:
		_cx(g, Vector3(x, y, 0.01), Vector3(largura, h, 0.04), "vidro")
	for s in [-1.0, 1.0]:
		_cx(g, Vector3(x, y + s * h * 0.5, 0.05), Vector3(largura + 0.16, 0.1, 0.12), "aco")
		_cx(g, Vector3(x + s * largura * 0.5, y, 0.05), Vector3(0.1, h, 0.12), "aco")
	_cx(g, Vector3(x, y, 0.04), Vector3(0.06, h, 0.08), "aco")
	_cx(g, Vector3(x, y + 0.2, 0.04), Vector3(largura, 0.05, 0.08), "aco")
	_cx(g, Vector3(x, y - h * 0.5 - 0.08, 0.1), Vector3(largura + 0.3, 0.08, 0.24), "concreto")
	for k in 4:
		_cx(g, Vector3(x + _rng.randf_range(-0.1, 0.1), y - 0.55 + k * 0.38 + _rng.randf_range(-0.08, 0.08), 0.13 + k * 0.012),
			Vector3(largura + _rng.randf_range(0.1, 0.5), 0.2, 0.04), "madeira", Vector3(0, 0, _rng.randf_range(-14, 14)))


func _loja() -> void:
	var c := Vector3(2.0, 0, -12.5)
	var w := 11.0
	var d := 6.0
	var h := 3.6
	var g := _grupo(self, c)
	# Paredes com a porta aberta na frente, para entrar no depósito onde Helena espera.
	var e := 0.3
	var porta_l := 1.4
	for s in [-1.0, 1.0]:
		_cx(g, Vector3(s * (w * 0.5 - e * 0.5), h * 0.5, 0), Vector3(e, h, d), "parede")
	_cx(g, Vector3(0, h * 0.5, -(d * 0.5 - e * 0.5)), Vector3(w, h, e), "parede")
	var frente_l := (w - porta_l) * 0.5
	for s in [-1.0, 1.0]:
		_cx(g, Vector3(s * (porta_l * 0.5 + frente_l * 0.5), h * 0.5, d * 0.5 - e * 0.5), Vector3(frente_l, h, e), "parede")
	_cx(g, Vector3(0, 2.3 + (h - 2.3) * 0.5, d * 0.5 - e * 0.5), Vector3(porta_l, h - 2.3, e), "parede")
	_cx(g, Vector3(0, 0.01, 0), Vector3(w - e * 2.0, 0.02, d - e * 2.0), "concreto_escuro")
	teto_loja = _grupo(g, Vector3.ZERO, 0.0, "TetoLoja")
	_cx(teto_loja, Vector3(0, h - 0.02, 0), Vector3(w - e * 2.0, 0.04, d - e * 2.0), "concreto_escuro")
	# Rodapé só por fora: dentro do depósito o piso fica rente ao chão, sob os pés.
	for s in [-1.0, 1.0]:
		_cx(g, Vector3(0, 0.3, s * (d * 0.5 + 0.01)), Vector3(w + 0.08, 0.6, 0.06), "concreto_escuro")
		_cx(g, Vector3(s * (w * 0.5 + 0.01), 0.3, 0), Vector3(0.06, 0.6, d + 0.08), "concreto_escuro")
	# Faixa vermelha só por fora, para não atravessar o depósito.
	for s in [-1.0, 1.0]:
		_cx(g, Vector3(0, 3.15, s * d * 0.5), Vector3(w + 0.06, 0.3, 0.06), "vermelho")
		_cx(g, Vector3(s * w * 0.5, 3.15, 0), Vector3(0.06, 0.3, d + 0.06), "vermelho")
	_cx(teto_loja, Vector3(0, h + 0.05, 0), Vector3(w + 0.3, 0.18, d + 0.3), "concreto")
	_cx(teto_loja, Vector3(0, h + 0.15, 0), Vector3(w - 0.2, 0.04, d - 0.2), "concreto_escuro")
	for s in [-1.0, 1.0]:
		_cx(teto_loja, Vector3(0, h + 0.3, s * d * 0.5), Vector3(w + 0.2, 0.35, 0.2), "concreto")
		_cx(teto_loja, Vector3(s * w * 0.5, h + 0.3, 0), Vector3(0.2, 0.35, d), "concreto")
	_cx(teto_loja, Vector3(-2.5, h + 0.55, -1.0), Vector3(1.8, 0.8, 1.2), "telha")
	_cil(teto_loja, Vector3(-2.5, h + 0.97, -1.0), 0.45, 0.05, "escuro")
	_cil(teto_loja, Vector3(3.5, h + 0.6, -1.5), 0.15, 0.9, "aco")
	_cil(teto_loja, Vector3(3.5, h + 1.08, -1.5), 0.3, 0.15, "aco", Vector3.ZERO, 0.05)
	for s in [-1.0, 1.0]:
		bloquear(c + Vector3(s * (w * 0.5 - e * 0.5), 2.0, 0), Vector3(e, 4.0, d))
		bloquear(c + Vector3(s * (porta_l * 0.5 + frente_l * 0.5), 2.0, d * 0.5 - e * 0.5), Vector3(frente_l, 4.0, e))
	bloquear(c + Vector3(0, 2.0, -(d * 0.5 - e * 0.5)), Vector3(w, 4.0, e))
	_deposito(g, w, d)

	var f := _grupo(g, Vector3(0, 0, d * 0.5))
	_cx(f, Vector3(0, 0.04, 0.8), Vector3(w + 0.4, 0.08, 1.6), "concreto")
	_janela(f, -3.0, 3.0, true)
	_janela(f, 3.0, 3.0, false)
	# Porta aberta: batente e folha encostada na parede.
	for s in [-1.0, 1.0]:
		_cx(f, Vector3(s * 0.68, 1.15, 0.03), Vector3(0.08, 2.3, 0.1), "aco")
	_cx(f, Vector3(0, 2.32, 0.03), Vector3(1.44, 0.08, 0.1), "aco")
	_cx(f, Vector3(1.25, 1.1, 0.1), Vector3(1.1, 2.2, 0.06), "madeira", Vector3(0, 0, 0))
	_cx(f, Vector3(1.25, 1.6, 0.135), Vector3(0.6, 0.6, 0.02), "janela_acesa")
	_cx(f, Vector3(0, 2.55, 0.45), Vector3(2.2, 0.08, 0.9), "telha", Vector3(8, 0, 0))
	# Letreiro no telhado.
	_cx(f, Vector3(0, h + 0.95, -0.3), Vector3(5.0, 1.1, 0.2), "aco")
	_cx(f, Vector3(0, h + 0.95, -0.19), Vector3(4.8, 0.9, 0.04), "vermelho")
	var letreiro := _texto(f, "POSTO 24H", Vector3(0, h + 0.95, -0.16), 0.95, Color(1.0, 0.82, 0.6))
	letreiro.shaded = false
	for s in [-1.8, 1.8]:
		_cx(f, Vector3(s, h + 0.3, -0.3), Vector3(0.1, 0.5, 0.1), "aco")
	for x in [-5.0, -1.1, 1.2, 4.9]:
		_mancha(f, Vector3(x, 2.3, 0.006), Vector2(1.4, 1.4), Color(0.05, 0.04, 0.03, 0.55), Vector3.ZERO, "escorrido")
	_cil(f, Vector3(w * 0.5 - 0.1, h * 0.5, 0.1), 0.06, h, "aco")

	var quente := Color(1.0, 0.62, 0.3)
	var frente := c + Vector3(0, 0, d * 0.5)
	_modelo(self, "industrial_wall_lamp", frente + Vector3(1.05, 2.3, 0.0))
	_omni(frente + Vector3(1.05, 2.3, 0.6), quente, 2.4, 8.0, true)
	_halo(frente + Vector3(1.05, 2.3, 0.2), 1.3, quente, 0.6)
	_omni(frente + Vector3(-3.0, 1.6, 0.8), quente, 1.2, 5.0)

	# Lateral direita.
	var l := _grupo(g, Vector3(w * 0.5, 0, 0), PI * 0.5)
	var porta := _modelo(l, "rollershutter_door", Vector3(-1.0, 0, 0))
	porta.get_node("rollershutter_door_graffiti").queue_free()
	var ar := _modelo(l, "exterior_aircon_unit", Vector3(1.0, 2.2, 0.22))
	ar.get_node("exterior_aircon_unit").queue_free()


## Interior simples: balcão, prateleiras, a cama de papelão e o lampião de Helena.
func _deposito(g: Node3D, w: float, d: float) -> void:
	var xi := w * 0.5 - 0.3
	var zi := d * 0.5 - 0.3
	# Balcão e prateleiras da loja, à esquerda.
	_cx(g, Vector3(-xi + 1.3, 0.5, 0.9), Vector3(2.2, 1.0, 0.7), "madeira")
	bloquear(g.position + Vector3(-xi + 1.3, 0.5, 0.9), Vector3(2.2, 1.0, 0.7))
	_cx(g, Vector3(-xi + 1.3, 1.02, 0.9), Vector3(2.3, 0.04, 0.8), "aco")
	_modelo(g, "wooden_crate_02", Vector3(-xi + 0.8, 1.04, 0.9), 20, 0.6)
	for k in 3:
		_cx(g, Vector3(-xi + 0.2, 0.5 + k * 0.55, -1.6), Vector3(0.4, 0.04, 2.2), "madeira")
	_cx(g, Vector3(-xi + 0.2, 0.85, -1.6), Vector3(0.4, 1.7, 0.04), "aco")
	bloquear(g.position + Vector3(-xi + 0.2, 0.85, -1.6), Vector3(0.4, 1.7, 2.2))
	for k in 5:
		_cx(g, Vector3(-xi + 0.2, 0.62 + (k % 3) * 0.55, -2.4 + k * 0.4), Vector3(0.18, 0.2, 0.14), "ferrugem" if k % 2 == 0 else "vermelho")
	# Depósito ao fundo: papelão, cobertores e a parede com as marcas de lápis.
	_cx(g, Vector3(1.6, 0.03, -zi + 1.1), Vector3(2.2, 0.04, 1.5), "madeira")
	_cx(g, Vector3(1.6, 0.07, -zi + 1.1), Vector3(2.0, 0.05, 1.3), "concreto")
	_cx(g, Vector3(1.3, 0.12, -zi + 0.75), Vector3(0.6, 0.1, 0.4), "telha")
	for k in 4:
		_cx(g, Vector3(0.2 + k * 0.12, 1.3, -zi + 0.01), Vector3(0.02, 0.22, 0.01), "escuro")
	_cx(g, Vector3(0.38, 1.3, -zi + 0.01), Vector3(0.5, 0.02, 0.01), "escuro", Vector3(0, 0, -20))
	# Corrente e tábuas na porta lateral, por dentro.
	_cx(g, Vector3(xi - 0.02, 1.1, -1.0), Vector3(0.04, 0.1, 1.6), "aco")
	for k in 3:
		_cx(g, Vector3(xi - 0.06, 0.5 + k * 0.6, -1.0), Vector3(0.06, 0.2, 2.0), "madeira")
	# Lampião sobre um caixote e luz quente.
	_modelo(g, "wooden_crate_02", Vector3(3.1, 0, -zi + 0.6), -15, 0.9)
	bloquear(g.position + Vector3(3.1, 0.3, -zi + 0.6), Vector3(0.7, 0.6, 0.7))
	_modelo(g, "wooden_lantern_01", Vector3(3.1, 0.55, -zi + 0.6), 0, 1.0)
	var quente := Color(1.0, 0.66, 0.34)
	_omni(g.position + Vector3(3.1, 1.0, -zi + 0.6), quente, 2.2, 7.0, true)
	_halo(g.position + Vector3(3.1, 0.85, -zi + 0.6), 0.8, quente, 0.7)
	_omni(g.position + Vector3(-1.5, 2.8, 0.5), Color(0.8, 0.85, 1.0), 0.5, 6.0)
	_modelo(g, "trashbag", Vector3(xi - 0.6, 0, zi - 0.7), 40, 1.0)
	_modelo(g, "metal_jerrycan_green", Vector3(-xi + 0.6, 0, zi - 0.6), 10, 1.0)
	# Porta da loja: folha que fecha a entrada enquanto Helena se esconde.
	# A folha do modelo começa na dobradiça (x = 0) e vai até x = 1,26.
	porta_loja = _modelo(g, "porta_loja", Vector3(-0.63, 0, d * 0.5 + 0.02))
	porta_loja.name = "PortaLoja"
	porta_loja.visible = false
	# Rádio quebrado de Helena sobre o balcão, com o capacitor estufado à vista.
	radio_no_balcao = _modelo(g, "radio_mesa", Vector3(-xi + 1.3, 1.04, 0.9), 180)
	radio_no_balcao.name = "Radio"
	_casinha()
	# Caixa de luz na parede dos fundos, com a chave da casinha escondida embaixo.
	var cx_luz: Vector3 = g.position + Vector3(3.6, 0, -d * 0.5 - 0.12)
	_cx(self, cx_luz + Vector3(0, 1.4, 0), Vector3(0.5, 0.6, 0.18), "aco")
	chave_casinha = _grupo(self, cx_luz + Vector3(0, 0.25, -0.2), 0.0, "Chave")
	_cx(chave_casinha, Vector3.ZERO, Vector3(0.12, 0.02, 0.04), "cromo")
	var luz_chave := OmniLight3D.new()
	luz_chave.light_color = Color(1.0, 0.9, 0.6)
	luz_chave.light_energy = 0.6
	luz_chave.omni_range = 1.2
	chave_casinha.add_child(luz_chave)
	chave_casinha.visible = false


## Casinha de ferramentas atrás da oficina. Provisória, feita de caixas, até o modelo do Blender.
func _casinha() -> void:
	var c := Vector3(-14.5, 0, -10.5)
	var g := _modelo(self, "casinha_ferramentas", c)
	g.name = "Casinha"
	# Colisão: paredes, porta e telhado. A porta some quando é aberta.
	for sx in [-1.0, 1.0]:
		bloquear(c + Vector3(sx * 1.76, 1.5, 0), Vector3(0.1, 3.0, 3.0))
		bloquear(c + Vector3(sx * 1.17, 1.5, 1.46), Vector3(1.25, 3.0, 0.1))
	bloquear(c + Vector3(0, 1.5, -1.46), Vector3(3.6, 3.0, 0.1))
	bloquear(c + Vector3(0, 2.3, 0), Vector3(3.6, 0.5, 3.0), 0.0, false)
	porta_casinha = g.get_node_or_null("Porta")
	for peca in ["CadeadoArco", "CadeadoCorpo"]:
		var n := g.get_node_or_null(peca)
		if n and porta_casinha:
			n.reparent(porta_casinha, true)
	_omni(c + Vector3(0, 2.0, 0), Color(1.0, 0.8, 0.55), 0.9, 4.0)
	var tabua := _texto(g, "FERRAMENTAS", Vector3(0, 2.2, 1.52), 0.5, Color(0.9, 0.85, 0.7))
	tabua.shaded = false


## Fecha ou abre a porta da loja, bloqueando a passagem.
func porta_da_loja(fechada: bool) -> void:
	if porta_loja:
		porta_loja.visible = fechada
	if fechada and _bloqueio_porta.is_empty():
		bloquear(Vector3(2.0, 1.2, -9.55), Vector3(1.4, 2.4, 0.3))
		_bloqueio_porta = obstaculos.back()
	elif not fechada and not _bloqueio_porta.is_empty():
		obstaculos.erase(_bloqueio_porta)
		_bloqueio_porta = {}


func porta_da_casinha(fechada: bool) -> void:
	if porta_casinha:
		porta_casinha.visible = fechada
	if fechada and _bloqueio_casinha.is_empty():
		bloquear(Vector3(-14.5, 1.2, -9.07), Vector3(1.1, 2.4, 0.3))
		_bloqueio_casinha = obstaculos.back()
	elif not fechada and not _bloqueio_casinha.is_empty():
		obstaculos.erase(_bloqueio_casinha)
		_bloqueio_casinha = {}


func _oficina() -> void:
	var c := Vector3(-14.5, 0, -3.0)
	var w := 7.0
	var d := 5.0
	var h := 3.4
	var g := _grupo(self, c, PI * 0.5)
	_cx(g, Vector3(0, h * 0.5, 0), Vector3(w, h, d), "telha")
	_cx(g, Vector3(0, 0.4, 0), Vector3(w + 0.06, 0.8, d + 0.06), "concreto_escuro")
	_cx(g, Vector3(0, h + 0.1, 0.2), Vector3(w + 0.6, 0.1, d + 0.9), "ferrugem", Vector3(5, 0, 0))
	for s in [-1.0, 1.0]:
		_cx(g, Vector3(s * w * 0.5, h * 0.5, d * 0.5), Vector3(0.15, h, 0.15), "aco")
	bloquear(c + Vector3(0, 1.8, 0), Vector3(w, 3.6, d), PI * 0.5)
	var f := _grupo(g, Vector3(0, 0, d * 0.5))
	# Portão entreaberto.
	_cx(f, Vector3(-0.8, 1.35, 0.02), Vector3(3.4, 2.7, 0.06), "escuro")
	for k in 13:
		_cx(f, Vector3(-0.8, 1.0 + k * 0.13, 0.07), Vector3(3.3, 0.11, 0.05), "azul")
	_cx(f, Vector3(-0.8, 2.8, 0.15), Vector3(3.7, 0.3, 0.3), "aco")
	for s in [-1.0, 1.0]:
		_cx(f, Vector3(-0.8 + s * 1.72, 1.35, 0.08), Vector3(0.12, 2.7, 0.14), "aco")
	_cx(f, Vector3(2.2, 1.05, 0.04), Vector3(1.0, 2.1, 0.08), "vermelho")
	_cx(f, Vector3(2.2, 2.75, 0.05), Vector3(2.0, 0.55, 0.06), "branco")
	_texto(f, "OFICINA", Vector3(2.2, 2.75, 0.09), 0.48, Color(0.12, 0.1, 0.1))


# ---------- Objetos ----------

func _casco(secoes: Array) -> ArrayMesh:
	# secoes: [z, meia largura, y base, y topo, afunilamento do topo]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var aneis := []
	for s in secoes:
		var z: float = s[0]
		var w: float = s[1]
		var y0: float = s[2]
		var y1: float = s[3]
		var k: float = s[4]
		var b := minf(0.08, (y1 - y0) * 0.3)
		var wt := w * k
		aneis.append([Vector3(-w * 0.92, y0, z), Vector3(-w, y0 + b, z), Vector3(-w, lerpf(y0, y1, 0.6), z), Vector3(-wt, y1 - b * 0.5, z),
			Vector3(-wt * 0.85, y1, z), Vector3(wt * 0.85, y1, z), Vector3(wt, y1 - b * 0.5, z), Vector3(w, lerpf(y0, y1, 0.6), z),
			Vector3(w, y0 + b, z), Vector3(w * 0.92, y0, z)])
	var n: int = aneis[0].size()
	for i in aneis.size() - 1:
		for j in n:
			var a: Vector3 = aneis[i][j]
			var b: Vector3 = aneis[i][(j + 1) % n]
			var c: Vector3 = aneis[i + 1][j]
			var d: Vector3 = aneis[i + 1][(j + 1) % n]
			for v in [a, b, c, b, d, c]:
				st.set_uv(Vector2(v.z + v.x, v.y + v.x * 0.5))
				st.add_vertex(v)
	for e in [0, aneis.size() - 1]:
		var centro := Vector3(0, (secoes[e][2] + secoes[e][3]) * 0.5, secoes[e][0])
		for j in n:
			var a: Vector3 = aneis[e][j]
			var b: Vector3 = aneis[e][(j + 1) % n]
			for v in ([centro, b, a] if e == 0 else [centro, a, b]):
				st.set_uv(Vector2(v.x, v.y))
				st.add_vertex(v)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


func _carro(pos: Vector3, ang: float, mat: String) -> void:
	if not _malhas.has("carro"):
		_malhas["carro"] = _casco([[-2.2, 0.78, 0.38, 0.78, 0.95], [-2.05, 0.88, 0.3, 0.9, 0.95], [-1.2, 0.9, 0.28, 0.94, 0.95],
			[0.8, 0.9, 0.28, 0.92, 0.95], [1.9, 0.87, 0.3, 0.8, 0.95], [2.2, 0.78, 0.36, 0.68, 0.95]])
		_malhas["cabine"] = _casco([[-1.45, 0.8, 0.9, 0.93, 0.95], [-0.85, 0.8, 0.9, 1.4, 0.82], [0.25, 0.8, 0.9, 1.42, 0.82], [0.95, 0.8, 0.88, 0.92, 0.95]])
		_malhas["teto"] = _casco([[-0.88, 0.67, 1.37, 1.43, 0.97], [0.28, 0.67, 1.39, 1.45, 0.97]])
	var g := _grupo(self, pos, deg_to_rad(ang))
	_inst(g, _malhas["carro"], Vector3.ZERO, mat)
	_inst(g, _malhas["cabine"], Vector3.ZERO, "vidro")
	_inst(g, _malhas["teto"], Vector3.ZERO, mat)
	for s in [-1.0, 1.0]:
		_barra(g, Vector3(s * 0.8, 0.9, 0.93), Vector3(s * 0.65, 1.41, 0.25), 0.04, mat)
		_barra(g, Vector3(s * 0.8, 0.92, -1.42), Vector3(s * 0.65, 1.39, -0.85), 0.06, mat)
		_barra(g, Vector3(s * 0.81, 0.92, -0.3), Vector3(s * 0.66, 1.41, -0.3), 0.04, "borracha")
		_cx(g, Vector3(s * 0.55, 0.6, 2.2), Vector3(0.36, 0.13, 0.04), "farol")
		_cx(g, Vector3(s * 0.55, 0.68, -2.2), Vector3(0.36, 0.12, 0.04), "lanterna_carro")
		_cx(g, Vector3(s * 0.905, 0.62, -0.3), Vector3(0.01, 0.55, 0.02), "escuro")
		_cx(g, Vector3(s * 0.98, 0.98, 0.7), Vector3(0.14, 0.1, 0.08), mat)
		for z in [-1.35, 1.35]:
			_cil(g, Vector3(s * 0.815, 0.32, z), 0.32, 0.2, "borracha", Vector3(0, 0, 90))
			_cil(g, Vector3(s * 0.82, 0.32, z), 0.17, 0.2, "aco", Vector3(0, 0, 90))
	_cx(g, Vector3(0, 0.58, 2.2), Vector3(0.6, 0.12, 0.04), "escuro")
	_cx(g, Vector3(0, 0.4, 2.22), Vector3(1.6, 0.14, 0.14), "aco")
	_cx(g, Vector3(0, 0.42, -2.22), Vector3(1.6, 0.14, 0.14), "aco")
	_mancha(g, Vector3(0, 0.015, 0), Vector2(2.8, 5.6), Color(0, 0, 0, 0.8), Vector3(-90, 0, 0), "brilho")
	bloquear(pos + Vector3(0, 0.7, 0), Vector3(1.8, 1.4, 4.4), deg_to_rad(ang))


func _barreira(pos: Vector3, ang: float) -> void:
	if not _malhas.has("barreira"):
		_malhas["barreira"] = _casco([[-1.2, 0.3, 0.0, 0.85, 0.35], [1.2, 0.3, 0.0, 0.85, 0.35]])
	_inst(self, _malhas["barreira"], pos, "concreto", Vector3(0, ang, 0))
	bloquear(pos + Vector3(0, 0.42, 0), Vector3(0.55, 0.85, 2.4), deg_to_rad(ang))


func _pneus(pos: Vector3, n: int) -> void:
	for i in n:
		var p := _modelo(self, "old_tyre", pos + Vector3(_rng.randf_range(-0.05, 0.05), 0.09 + i * 0.17, _rng.randf_range(-0.05, 0.05)))
		p.rotation_degrees = Vector3(90, _rng.randf() * 360, 0)
	bloquear(pos + Vector3(0, n * 0.085, 0), Vector3(0.6, n * 0.17, 0.6))


func _objetos() -> void:
	var barril := Vector3(0.62, 0.93, 0.62)
	_carro(Vector3(6.2, 0, 0.6), 8, "carro_a")
	_carro(Vector3(-9.0, 0, 11.6), 72, "carro_b")
	_carro(Vector3(13.5, 0, 14.8), -100, "carro_c")
	_carro(Vector3(-26.0, 0, 12.0), 80, "carro_a")
	_carro(Vector3(27.0, 0, 14.5), 110, "carro_b")
	_prop("covered_car", Vector3(11.5, 0, -8.5), -12, Vector3(1.8, 1.4, 4.3))

	_prop("barrel_03", Vector3(-11.3, 0, -7.2), 20, barril)
	_prop("barrel_03", Vector3(-10.6, 0, -7.5), 140, barril)
	var deitado := _modelo(self, "barrel_03", Vector3(-10.2, 0.32, -6.4), 40)
	deitado.rotation_degrees.x = 90
	bloquear(Vector3(-9.9, 0.3, -6.05), Vector3(0.7, 0.6, 0.7))
	_prop("barrel_03", Vector3(8.2, 0, -10.2), 70, barril)
	_pneus(Vector3(-11.4, 0, 1.3), 4)
	_pneus(Vector3(-10.7, 0, 1.6), 2)
	_pneus(Vector3(-11.3, 0, 2.1), 3)

	var caixote := Vector3(0.55, 0.9, 1.2)
	_prop("wooden_crate_02", Vector3(6.0, 0, -8.9), 90, caixote)
	_modelo(self, "wooden_crate_02", Vector3(6.1, 0.45, -8.9), 84)
	_prop("wooden_crate_02", Vector3(-1.6, 0, -8.9), 95, Vector3(0.55, 0.46, 1.2))
	_modelo(self, "wooden_lantern_01", Vector3(-1.3, 0.53, -8.9), 20, 0.8)
	_omni(Vector3(-1.3, 0.9, -8.6), Color(1.0, 0.6, 0.25), 1.0, 4.0)
	_halo(Vector3(-1.3, 0.7, -8.8), 0.7, Color(1.0, 0.6, 0.25), 0.5)

	_prop("portable_generator", Vector3(8.3, 0, -13.6), 80, Vector3(0.85, 0.6, 0.6))
	_modelo(self, "metal_jerrycan_green", Vector3(8.4, 0, -12.8), 30)
	_modelo(self, "metal_jerrycan_green", Vector3(4.0, 0.18, 0.9), 70)
	_modelo(self, "propane_tank", Vector3(-3.0, 0.08, -9.2), 10)
	_modelo(self, "propane_tank", Vector3(-2.6, 0.08, -9.25), 80)
	_prop("utility_box_01", Vector3(-4.0, 0, -10.5), -90, Vector3(0.55, 1.1, 0.45))
	_modelo(self, "trashbag", Vector3(7.9, 0, -14.6), 0, 1.2)
	_modelo(self, "trashbag", Vector3(8.3, 0, -15.1), 120)
	_modelo(self, "trashbag", Vector3(-11.5, 0, -0.2), 200, 1.1)
	_modelo(self, "trashbag", Vector3(9.5, 0, 8.6), 50)

	# Fogueira num tambor.
	var fogo := Vector3(-7.5, 0, -9.5)
	_prop("barrel_stove", fogo, 0, barril)
	_fogo = _omni(fogo + Vector3(0, 1.4, 0), Color(1.0, 0.5, 0.18), 2.2, 9.0)
	_halo(fogo + Vector3(0, 1.05, 0), 1.8, Color(1.0, 0.5, 0.15), 0.55)
	_chamas(fogo + Vector3(0, 0.85, 0))

	# Totem de preços.
	var t := _grupo(self, Vector3(12.0, 0, 7.5), deg_to_rad(-30))
	for s in [-0.6, 0.6]:
		_cx(t, Vector3(s, 2.5, 0), Vector3(0.2, 5.0, 0.2), "aco")
	_cx(t, Vector3(0, 0.25, 0), Vector3(1.8, 0.5, 0.6), "concreto")
	_cx(t, Vector3(0, 4.6, 0), Vector3(2.2, 2.6, 0.4), "branco")
	_cx(t, Vector3(0, 5.5, 0), Vector3(2.24, 0.8, 0.44), "vermelho")
	for lado in [0.0, 180.0]:
		var f := _grupo(t, Vector3.ZERO, deg_to_rad(lado))
		_texto(f, "POSTO", Vector3(0, 5.5, 0.23), 0.7, Color(0.9, 0.85, 0.75))
		for k in 3:
			_cx(f, Vector3(0, 4.75 - k * 0.55, 0.205), Vector3(1.9, 0.45, 0.02), "escuro")
			var tx := _texto(f, ["6.49", "5.89", "4.79"][k], Vector3(0.4, 4.75 - k * 0.55, 0.22), 0.42, Color(1.0, 0.35, 0.2) if k != 1 else Color(0.2, 0.1, 0.1))
			tx.shaded = k == 1
	bloquear(Vector3(12.0, 1.5, 7.5), Vector3(1.8, 3.0, 0.6), deg_to_rad(-30))

	# Poste de rua com luz de sódio.
	var sodio := Color(1.0, 0.58, 0.25)
	var pp := Vector3(-13.0, 0, 8.6)
	_cil(self, pp + Vector3(0, 3.2, 0), 0.11, 6.4, "aco", Vector3.ZERO, 0.07)
	_barra(self, pp + Vector3(0, 6.3, 0), pp + Vector3(0, 6.6, 1.8), 0.05, "aco")
	_cx(self, pp + Vector3(0, 6.6, 2.0), Vector3(0.35, 0.12, 0.7), "aco")
	var lm := _liso("sodio", sodio, 0.5, 0.0, 3.0)
	_cx(self, pp + Vector3(0, 6.53, 2.0), Vector3(0.28, 0.03, 0.6), lm)
	var lp := pp + Vector3(0, 6.45, 2.0)
	var luz := _spot(lp, sodio, 6.0, 14.0, 55.0)
	var fx := _feixe(lp, 6.45, 3.4, sodio, 0.25)
	var hl := _halo(lp, 3.0, sodio)
	_pisca.append({"luz": luz, "energia": 6.0, "mat": lm, "feixe": fx, "forca": 0.25, "halo": hl, "fase": 3.3})
	bloquear(pp + Vector3(0, 3, 0), Vector3(0.25, 6, 0.25))

	# Postes de energia ao longo da estrada.
	var anterior := Vector3.INF
	for x in range(-48, 60, 16):
		var b := Vector3(x + 4, 0, 18.5)
		_cil(self, b + Vector3(0, 4.5, 0), 0.15, 9.0, "madeira", Vector3.ZERO, 0.1)
		_cx(self, b + Vector3(0, 8.4, 0), Vector3(0.12, 0.12, 1.8), "madeira")
		bloquear(b + Vector3(0, 4, 0), Vector3(0.3, 8, 0.3))
		if anterior != Vector3.INF:
			for o in [-0.8, 0.0, 0.8]:
				var pts := PackedVector3Array()
				for k in 9:
					var u := k / 8.0
					pts.append(anterior.lerp(b, u) + Vector3(0, 8.5 - sin(u * PI) * 0.7, o))
				_tubo(self, pts, 0.015, "borracha", 3).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		anterior = b

	# Bloqueios nas pontas da estrada.
	for s in [-1.0, 1.0]:
		_barreira(Vector3(s * 19.6, 0, 11.0), 5 * s)
		_barreira(Vector3(s * 19.8, 0, 13.6), -8 * s)
		_barreira(Vector3(s * 19.6, 0, 16.0), 12)
	_barreira(Vector3(-15.5, 0, 5.5), 70)

	# Entulho e manchas.
	for i in 14:
		var p := Vector3(_rng.randf_range(-16, 14), 0.03, _rng.randf_range(-8, 16))
		if livre(p, 0.5):
			_cx(self, p, Vector3(_rng.randf_range(0.1, 0.3), 0.06, _rng.randf_range(0.08, 0.2)), "concreto_escuro", Vector3(0, _rng.randf() * 180, 0))
	sangue(Vector3(1.0, 0, -5.5), 1.6)
	sangue(Vector3(1.6, 0, -6.6), 0.8)
	sangue(Vector3(-8.0, 0, -1.5), 1.2)


## Mais volume no que mais aparece: loja, bombas, oficina e casinha.
## Os pontos da história (porta, garrafa, chave, balcão) ficam livres.
func _densidade() -> void:
	var loja := Vector3(2.0, 0, -12.5)
	# Prateleira da direita, longe da porta, do balcão e da chave.
	for k in 4:
		_cx(self, loja + Vector3(4.55, 0.38 + k * 0.42, -0.35), Vector3(0.42, 0.04, 2.6), "madeira")
	_cx(self, loja + Vector3(4.78, 1.05, -0.35), Vector3(0.05, 1.85, 2.6), "aco")
	bloquear(loja + Vector3(4.55, 0.95, -0.35), Vector3(0.5, 1.9, 2.6))
	for k in 12:
		var cor: String = ["vermelho", "amarelo", "azul", "ferrugem"][k % 4]
		_cx(self, loja + Vector3(4.5, 0.52 + (k % 4) * 0.42, -1.45 + (k % 6) * 0.42), Vector3(0.16, 0.2, 0.12), cor)
		_cil(self, loja + Vector3(4.42, 0.5 + (k % 4) * 0.42, -1.2 + (k % 5) * 0.38), 0.045, 0.16, "cromo")
	# Mais latas na prateleira da esquerda, sem tapar o rádio.
	for k in 8:
		_cx(self, loja + Vector3(-4.85, 0.62 + (k % 3) * 0.55, -2.5 + k * 0.28), Vector3(0.14, 0.18, 0.12), "amarelo" if k % 2 == 0 else "vermelho")
	_modelo(self, "wooden_crate_02", loja + Vector3(3.5, 0, 1.7), 18, 0.72)
	_modelo(self, "wooden_crate_02", loja + Vector3(3.15, 0.42, 1.55), -8, 0.5)
	bloquear(loja + Vector3(3.4, 0.4, 1.65), Vector3(0.7, 0.85, 0.7))
	_modelo(self, "ammo_box", loja + Vector3(3.45, 0.78, 1.7), 25, 0.9)
	_modelo(self, "trashbag", loja + Vector3(-3.7, 0, 1.85), 70, 0.95)
	_modelo(self, "trashbag", loja + Vector3(4.3, 0, 1.9), 140, 0.8)
	_modelo(self, "metal_jerrycan_green", loja + Vector3(-4.6, 0, 1.7), 12)
	_cx(self, loja + Vector3(1.8, 0.22, -2.3), Vector3(0.7, 0.44, 0.45), "madeira", Vector3(0, 16, 0))
	_mancha(self, loja + Vector3(0.4, 0.03, 0.2), Vector2(2.2, 1.5), Color(0.04, 0.035, 0.03, 0.62))
	_mancha(self, loja + Vector3(-1.6, 0.03, -1.4), Vector2(1.4, 1.0), Color(0.05, 0.04, 0.03, 0.5))
	_mancha(self, loja + Vector3(2.4, 0.03, 1.2), Vector2(1.6, 1.1), Color(0.035, 0.03, 0.025, 0.48))
	_mancha(self, loja + Vector3(-2.2, 1.6, -2.85), Vector2(1.8, 1.4), Color(0.08, 0.06, 0.04, 0.45), Vector3.ZERO, "escorrido")
	_mancha(self, loja + Vector3(3.6, 1.8, 0.2), Vector2(1.5, 1.6), Color(0.07, 0.05, 0.035, 0.4), Vector3(0, 90, 0), "escorrido")
	var lamp := loja + Vector3(0.2, 3.15, 0.3)
	_cx(self, lamp, Vector3(1.1, 0.06, 0.32), "aco")
	_cx(self, lamp + Vector3(0, -0.04, 0), Vector3(0.95, 0.03, 0.22), _liso("tubo_loja", Color(1.0, 0.86, 0.62), 0.4, 0.0, 2.4))
	_omni(lamp + Vector3(0, -0.25, 0), Color(1.0, 0.78, 0.5), 1.7, 7.0)
	_halo(lamp + Vector3(0, -0.15, 0), 1.1, Color(1.0, 0.78, 0.5), 0.5)
	_omni(loja + Vector3(-2.4, 2.6, 0.6), Color(1.0, 0.7, 0.4), 0.7, 4.5)

	# Fachada: caixotes e sujeira ao lado da porta, sem fechar a entrada.
	_modelo(self, "wooden_crate_02", Vector3(-1.5, 0, -8.7), 12, 0.7)
	_modelo(self, "propane_tank", Vector3(-2.3, 0.08, -8.9), 30)
	_modelo(self, "trashbag", Vector3(5.4, 0, -8.8), 40, 1.05)
	_mancha(self, Vector3(0.2, 0.02, -8.4), Vector2(2.4, 1.3), Color(0.04, 0.035, 0.03, 0.5))
	_omni(Vector3(-1.2, 2.5, -8.6), Color(1.0, 0.68, 0.36), 0.9, 4.5)

	# Bombas: óleo, balde, galão, extintor e placa, fora do ponto da garrafa.
	for x in [-3.6, 3.6]:
		_mancha(self, Vector3(x, 0.2, 0.15), Vector2(1.5, 2.4), Color(0.025, 0.024, 0.02, 0.78))
		_mancha(self, Vector3(x + 0.15, 0.2, 1.5), Vector2(1.2, 1.1), Color(0.03, 0.028, 0.02, 0.6))
		_cil(self, Vector3(x + (0.95 if x > 0.0 else -0.95), 0.22, 1.55), 0.16, 0.28, "ferrugem")
		_cil(self, Vector3(x + (1.15 if x > 0.0 else -1.15), 0.18, 1.15), 0.12, 0.22, "amarelo")
		_cx(self, Vector3(x, 1.98, 0.50), Vector3(0.58, 0.18, 0.04), "amarelo")
		_cx(self, Vector3(x, 1.98, 0.525), Vector3(0.42, 0.04, 0.01), "escuro")
		_cx(self, Vector3(x + (0.28 if x > 0.0 else -0.28), 1.15, 1.55), Vector3(0.16, 0.42, 0.12), "vermelho")
		_modelo(self, "metal_jerrycan_green", Vector3(x + (1.35 if x > 0.0 else -1.35), 0.18, -1.35), 20 if x > 0.0 else -30)
	_modelo(self, "propane_tank", Vector3(5.15, 0.08, 1.7), 40)
	_modelo(self, "propane_tank", Vector3(5.45, 0.08, 1.35), 95)
	_pneus(Vector3(5.3, 0, -1.6), 3)
	_mancha(self, Vector3(0.2, 0.02, 0.4), Vector2(2.6, 3.2), Color(0.03, 0.028, 0.022, 0.42))
	_cx(self, Vector3(1.6, 0.05, 2.4), Vector3(0.4, 0.08, 0.25), "concreto_escuro", Vector3(0, 30, 0))
	_cx(self, Vector3(-1.1, 0.04, -2.6), Vector3(0.32, 0.07, 0.2), "ferrugem", Vector3(0, -22, 0))

	# Oficina: bancada cheia, tambores, pneus e luz quente na frente do portão.
	var ofi := Vector3(-11.6, 0, -3.0)
	_cx(self, ofi + Vector3(0, 0.45, 0.2), Vector3(1.8, 0.9, 0.75), "madeira")
	_cx(self, ofi + Vector3(0, 0.92, 0.2), Vector3(1.9, 0.05, 0.85), "aco")
	bloquear(ofi + Vector3(0, 0.5, 0.2), Vector3(1.9, 1.0, 0.85))
	_modelo(self, "wooden_crate_02", ofi + Vector3(0.35, 0.95, 0.15), 12, 0.45)
	_modelo(self, "ammo_box", ofi + Vector3(-0.45, 0.95, 0.1), -20, 0.85)
	_cx(self, ofi + Vector3(0.05, 1.02, 0.35), Vector3(0.28, 0.08, 0.12), "ferrugem")
	_cil(self, ofi + Vector3(-0.15, 1.05, -0.05), 0.05, 0.22, "cromo", Vector3(0, 0, 90))
	_prop("barrel_03", Vector3(-12.4, 0, -0.6), 30, Vector3(0.62, 0.93, 0.62))
	_prop("barrel_03", Vector3(-12.9, 0, -1.3), 80, Vector3(0.62, 0.93, 0.62))
	_pneus(Vector3(-12.6, 0, -5.4), 4)
	_pneus(Vector3(-10.4, 0, -5.6), 2)
	_modelo(self, "utility_box_01", Vector3(-10.3, 0, -1.5), 90, 0.85)
	bloquear(Vector3(-10.3, 0.5, -1.5), Vector3(0.5, 1.0, 0.45))
	_modelo(self, "metal_jerrycan_green", Vector3(-10.6, 0, -4.6), 15)
	_mancha(self, Vector3(-11.8, 0.02, -1.4), Vector2(2.8, 2.0), Color(0.03, 0.028, 0.02, 0.7))
	_mancha(self, Vector3(-11.2, 0.02, -4.2), Vector2(1.8, 1.4), Color(0.035, 0.03, 0.022, 0.55))
	_modelo(self, "industrial_wall_lamp", Vector3(-11.9, 2.4, -0.4), 90)
	_omni(Vector3(-11.4, 2.3, -0.2), Color(1.0, 0.7, 0.38), 2.1, 6.5)
	_halo(Vector3(-11.7, 2.35, -0.3), 1.15, Color(1.0, 0.7, 0.38), 0.55)
	_omni(Vector3(-12.2, 1.6, -3.4), Color(1.0, 0.62, 0.3), 0.8, 4.0)

	# Casinha: caixotes, galão e luz na porta, sem fechar a passagem nem o interior.
	_modelo(self, "wooden_crate_02", Vector3(-16.5, 0, -8.2), 8, 0.78)
	_modelo(self, "wooden_crate_02", Vector3(-16.35, 0.42, -8.05), -14, 0.5)
	bloquear(Vector3(-16.45, 0.4, -8.15), Vector3(0.7, 0.85, 0.75))
	_modelo(self, "metal_jerrycan_green", Vector3(-12.55, 0, -8.5), 50)
	_modelo(self, "propane_tank", Vector3(-12.7, 0.08, -9.3), 20)
	_modelo(self, "trashbag", Vector3(-16.6, 0, -9.6), 70, 0.9)
	_pneus(Vector3(-16.4, 0, -11.6), 2)
	_mancha(self, Vector3(-14.5, 0.02, -7.6), Vector2(2.0, 1.4), Color(0.05, 0.04, 0.03, 0.55))
	_mancha(self, Vector3(-15.6, 0.02, -8.8), Vector2(1.3, 1.0), Color(0.04, 0.035, 0.028, 0.45))
	_modelo(self, "industrial_wall_lamp", Vector3(-14.5, 2.35, -8.95), 180)
	_omni(Vector3(-14.5, 2.25, -7.5), Color(1.0, 0.74, 0.42), 1.15, 5.0)
	_halo(Vector3(-14.5, 2.3, -8.7), 0.8, Color(1.0, 0.74, 0.42), 0.45)

	# Pátio: sujeira, sacos e entulho nas bordas, longe da garrafa e do caminho da porta.
	for p in [Vector3(-6.8, 0.02, 1.4), Vector3(5.6, 0.02, 4.6), Vector3(1.8, 0.02, 7.2), Vector3(-2.4, 0.02, -5.2), Vector3(7.8, 0.02, -2.4), Vector3(-8.2, 0.02, 4.8)]:
		_mancha(self, p, Vector2(1.7, 1.2), Color(0.035, 0.03, 0.025, 0.52))
	_modelo(self, "trashbag", Vector3(5.8, 0, -6.4), 15, 1.05)
	_modelo(self, "trashbag", Vector3(-7.4, 0, 6.2), 80, 0.95)
	_modelo(self, "wooden_crate_02", Vector3(8.6, 0, -6.8), 25, 0.7)
	_cx(self, Vector3(-6.2, 0.08, 6.4), Vector3(0.5, 0.16, 0.32), "concreto_escuro", Vector3(0, 25, 0))
	_cx(self, Vector3(7.6, 0.06, 3.1), Vector3(0.38, 0.12, 0.24), "ferrugem", Vector3(0, -18, 0))
	_cx(self, Vector3(4.4, 0.05, 6.6), Vector3(0.28, 0.08, 0.18), "aco", Vector3(0, 40, 0))


func _chamas(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 28
	p.lifetime = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.16
	p.direction = Vector3.UP
	p.spread = 12
	p.gravity = Vector3(0, 1.2, 0)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 0.9
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.1
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = curva
	var gr := Gradient.new()
	gr.set_color(0, Color(1.0, 0.7, 0.3, 0.9))
	gr.set_color(1, Color(0.8, 0.15, 0.02, 0.0))
	p.color_ramp = gr
	var q := QuadMesh.new()
	q.size = Vector2(0.45, 0.55)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load(BASE + "assets/gerados/brilho.png")
	q.material = m
	p.mesh = q
	p.preprocess = 1.0
	add_child(p)


func _cerca(a: Vector3, b: Vector3) -> void:
	if not _mats.has("tela"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(BASE + "assets/gerados/tela.png")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.25
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.metallic = 0.5
		m.roughness = 0.6
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_mats["tela"] = m
	var d := b - a
	var n := d.length()
	var ang := atan2(-d.z, d.x)
	var g := _grupo(self, (a + b) * 0.5, ang)
	var m: StandardMaterial3D = _mats["tela"].duplicate()
	m.uv1_scale = Vector3(n / 0.5, 4.0, 1)
	var q := QuadMesh.new()
	q.size = Vector2(n, 2.0)
	_inst(g, q, Vector3(0, 1.05, 0), m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cx(g, Vector3(0, 2.05, 0), Vector3(n, 0.05, 0.05), "aco")
	var postes := int(ceil(n / 3.0))
	for i in postes + 1:
		_cil(g, Vector3(-n * 0.5 + n * i / postes, 1.1, 0), 0.04, 2.2, "aco")


func _cercas() -> void:
	_cerca(Vector3(-19.5, 0, -17.5), Vector3(19.5, 0, -17.5))
	_cerca(Vector3(-19.5, 0, -17.5), Vector3(-19.5, 0, 9.0))
	_cerca(Vector3(19.5, 0, -17.5), Vector3(19.5, 0, 9.0))


# ---------- Vegetação ----------

func _cruz(largura: float, altura: float, planos := 3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in planos:
		var a := PI * i / planos
		var r := Vector3(cos(a), 0, sin(a)) * largura * 0.5
		var u := Vector3(0, altura, 0)
		var vs := [[-r + u, Vector2(0, 0)], [r + u, Vector2(1, 0)], [r, Vector2(1, 1)], [-r, Vector2(0, 1)]]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(vs[k][1])
			st.add_vertex(vs[k][0])
	return st.commit()


func _veg(tex: String, tinta: Color, vento: float, brilho := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(BASE + "shaders/vegetacao.gdshader")
	m.set_shader_parameter("tex", load(BASE + "assets/gerados/%s.png" % tex))
	m.set_shader_parameter("tinta", tinta)
	m.set_shader_parameter("vento", vento)
	m.set_shader_parameter("brilho", brilho)
	return m


func _espalhar(pai: Node3D, malha: Mesh, mat: Material, lista: Array[Transform3D]) -> void:
	if lista.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = lista.size()
	for i in lista.size():
		mm.set_instance_transform(i, lista[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(n)


func _tr(p: Vector3, s: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), p)


func _no_asfalto(x: float, z: float) -> bool:
	return absf(z - 13.0) < 3.8 or (x > -16.8 and x < 14.8 and z > -14.3 and z < 11.3)


func _galho(st: SurfaceTool, p: Vector3, dir: Vector3, comp: float, r: float, nivel: int) -> void:
	var pts := PackedVector3Array([p])
	var d := dir
	for i in 3:
		d = (d + Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.1, 0.25), _rng.randf_range(-0.3, 0.3))).normalized()
		p += d * comp / 3.0
		pts.append(p)
	_tubo_st(st, pts, r, r * 0.55, 6 if nivel > 1 else 3)
	if nivel == 0:
		return
	for k in (3 if nivel > 1 else 2):
		var eixo := d.cross(Vector3(_rng.randf_range(-1, 1), 0.2, _rng.randf_range(-1, 1))).normalized()
		var nd := d.rotated(eixo, _rng.randf_range(0.4, 0.85))
		_galho(st, pts[3 if k < 2 else 2], nd, comp * _rng.randf_range(0.6, 0.8), r * 0.6, nivel - 1)


func _vegetacao() -> void:
	var capim: Array[Transform3D] = []
	var tentativas := 0
	while capim.size() < 900 and tentativas < 6000:
		tentativas += 1
		var x := _rng.randf_range(-30, 30)
		var z := _rng.randf_range(-28, 30)
		if _no_asfalto(x, z) and _rng.randf() > 0.02:
			continue
		if not livre(Vector3(clampf(x, -18, 18), 0, clampf(z, -16, 18)), 0.3):
			continue
		capim.append(_tr(Vector3(x, -0.03, z), _rng.randf_range(0.5, 1.2)))
	_espalhar(self, _cruz(1.0, 0.7, 2), _veg("capim", Color(0.75, 0.72, 0.62), 0.06), capim)

	# Árvores secas em 3D perto da área jogável.
	var modelos := []
	for i in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_galho(st, Vector3(0, -0.2, 0), Vector3.UP, 3.0, 0.22, 4)
		st.generate_tangents()
		modelos.append(st.commit())
	var perto := [Vector3(-18, 0, -15), Vector3(-9, 0, -15.5), Vector3(16.5, 0, -14), Vector3(17.5, 0, -2), Vector3(-22, 0, 4), Vector3(22, 0, 5), Vector3(-6, 0, 22), Vector3(10, 0, 22.5), Vector3(-24, 0, 21)]
	for i in perto.size():
		var p: Vector3 = perto[i]
		var pai: Node3D = arvores_frente if (p.x > 19 or p.z > 19) else self
		var n := _inst(pai, modelos[i % 3], p, "casca", Vector3(0, i * 70, 0))
		n.scale = Vector3.ONE * _rng.randf_range(0.9, 1.3)
		bloquear(p + Vector3(0, 2, 0), Vector3(0.45, 4, 0.45))

	# Mata ao fundo.
	var fundo := {"pinheiro": [], "arvore1": [], "arvore2": []}
	var frente := {"pinheiro": [], "arvore1": [], "arvore2": []}
	for i in 230:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(26, 58)
		var p := Vector3(cos(a) * r, -0.2, sin(a) * r)
		if absf(p.z - 13.0) < 6.0:
			continue
		var tipo: String = "pinheiro" if _rng.randf() < 0.7 else ("arvore1" if i % 2 == 0 else "arvore2")
		var alvo: Dictionary = frente if (p.x > 10 or p.z > 10) else fundo
		alvo[tipo].append(_tr(p, _rng.randf_range(0.8, 1.5)))
	for par in [[self, fundo], [arvores_frente, frente]]:
		for tipo in par[1]:
			var lista: Array[Transform3D] = []
			lista.assign(par[1][tipo])
			var malha := _cruz(6.0, 12.0, 2) if tipo == "pinheiro" else _cruz(9.0, 9.0, 2)
			_espalhar(par[0], malha, _veg(tipo, Color(0.45, 0.5, 0.5), 0.03, 0.05), lista)


func _nevoa() -> void:
	var m := ShaderMaterial.new()
	m.shader = load(BASE + "shaders/nevoa.gdshader")
	m.set_shader_parameter("tex", load(BASE + "assets/gerados/nevoa.png"))
	m.set_shader_parameter("cor", Color(0.3, 0.35, 0.42))
	m.set_shader_parameter("opacidade", 0.22)
	var q := QuadMesh.new()
	q.size = Vector2(14, 4)
	for i in 34:
		var a := TAU * i / 34.0 + _rng.randf() * 0.2
		var r := _rng.randf_range(14, 34)
		var n := _inst(efeitos_3p, q, Vector3(cos(a) * r, 1.0, sin(a) * r), m)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.extra_cull_margin = 8.0
