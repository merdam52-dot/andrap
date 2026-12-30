extends Node
## Início jogável da nova história no posto 3D, seguindo o roteiro do ANDRAP.
## Etapas: abertura, ataque, chegar à loja, ferimento, casinha, bandidos, rádio e mensagem.

const PORTA := Vector3(2.0, 0, -8.9)
const DENTRO := Vector3(2.6, 0, -12.4)
const CHAVE := Vector3(5.6, 0, -16.2)
const CASINHA := Vector3(-14.5, 0, -8.2)
const GARRAFA := Vector3(-4.2, 0, 3.2)
const BALCAO := Vector3(-2.9, 0, -11.6)

var z: Node3D
var etapa := "abertura"
var inventario: Array[String] = []
var bandidos: Array[Node3D] = []
var reparo: CanvasLayer
var _helena_alvo := Vector3.ZERO
var _helena_correndo := false
var _tempo := 0.0
var _garrafa: Node3D
var _garrafa_na_mao := false
var _aviso_porta := 0.0


func iniciar() -> void:
	z.arma = ""
	z.pente = 0
	z.reserva = 0
	z.bandagens = 0
	z.marcas.erase("faca")
	z.helena.position = Vector3(1.2, 0, -3.4)
	z.helena.visible = false
	z.mapa.porta_da_casinha(true)
	_criar_garrafa()
	reparo = load("res://prototipo_3p/scripts/Reparo3P.gd").new()
	reparo.z = z
	z.add_child(reparo)
	reparo.terminou.connect(_radio_consertado)
	if z.has_meta("teste"):
		return
	z.mostrar("hq-abertura")


func _criar_garrafa() -> void:
	_garrafa = Node3D.new()
	_garrafa.position = GARRAFA
	z.add_child(_garrafa)
	z.mapa._cil(_garrafa, Vector3(0, 0.14, 0), 0.045, 0.28, "cromo")
	var luz := OmniLight3D.new()
	luz.position.y = 0.3
	luz.light_color = Color(0.7, 0.9, 0.8)
	luz.light_energy = 0.5
	luz.omni_range = 1.0
	_garrafa.add_child(luz)


func tem(item: String) -> bool:
	return item in inventario


func pegar(item: String) -> void:
	if not tem(item):
		inventario.append(item)


# ---------- Diálogos ----------

func fim_dialogo(id: String, acao: String) -> void:
	match id:
		"hq-abertura":
			etapa = "ataque"
			_comecar_ataque()
		"hq-ataque":
			etapa = "chegar"
			z.avisar("Desarmado. Agache com C, pegue a garrafa perto da bomba e jogue com G para distrair.")
		"porta":
			etapa = "dentro"
			z.mapa.porta_da_loja(false)
			z._criar_grade()
			z.jogador.position = PORTA + Vector3(0, 0, -1.4)
			z.helena.position = DENTRO
			z.helena.modelo.rotation.y = PI
			z.mostrar("ferimento")
		"ferimento":
			z.marcas["ferida_" + acao] = true
			etapa = "curativo"
			z.avisar("Helena precisa de curativo. Chegue perto dela e pressione E.")
		"curativo":
			etapa = "abrigo"
			z.mostrar("abrigo")
		"abrigo":
			etapa = "chave"
			z.mapa.chave_casinha.visible = true
			z.avisar("A chave está embaixo da caixa de luz, na parede dos fundos da loja.")
		"hq-bandidos":
			z.mostrar("bandidos")
		"bandidos":
			_resolver_bandidos(acao)
		"bandidos-fogem", "bandidos-levaram", "bandidos-tiro", "bandidos-ferido":
			etapa = "voltar"
			z.avisar("Leve os cobertores e o papelão para a loja e fale com Helena.")
		"radio":
			etapa = "reparo"
			reparo.abrir()
		"hq-final":
			etapa = "fim"
			z.fase = z.Fase.FIM
			z.hud.mostrar_menu("FIM DESTE TRECHO", false)
			z._capturar_mouse()


func _comecar_ataque() -> void:
	z.helena.visible = true
	z.audio.tocar("tiro", -2.0)
	z.audio.depois("tiro", 0.45, -3.0)
	Personagem._variantes = 0
	z._criar_infectado(Vector3(0.6, 0, -7.6), Vector3(0, 0, 1), [])
	z._criar_infectado(Vector3(3.6, 0, -7.4), Vector3(0, 0, 1), [])
	Personagem._variantes = 2
	z._criar_infectado(Vector3(-6.5, 0, -2.0), Vector3(1, 0, 0), [Vector3(-6.5, 0, -2.0), Vector3(-8.0, 0, 3.0)])
	z._criar_infectado(Vector3(8.5, 0, 1.5), Vector3(-1, 0, 0), [Vector3(8.5, 0, 1.5), Vector3(12.0, 0, -3.0), Vector3(9.0, 0, 5.0)])
	z._criar_infectado(Vector3(-1.0, 0, 4.5), Vector3(0, 0, -1), [Vector3(-1.0, 0, 4.5), Vector3(4.0, 0, 6.5)])
	_helena_alvo = Vector3(2.0, 0, -9.0)
	_helena_correndo = true
	_tempo = 0.0


# ---------- Quadro a quadro ----------

func atualizar(dt: float) -> void:
	_tempo += dt
	_aviso_porta = maxf(0.0, _aviso_porta - dt)
	if _helena_correndo:
		var d: Vector3 = _helena_alvo - z.helena.position
		d.y = 0
		if d.length() > 0.1:
			z.helena.position += d.normalized() * minf(d.length(), 3.2 * dt)
			z.helena.modelo.rotation.y = atan2(d.x, d.z)
			z.helena.movendo = true
		else:
			_helena_correndo = false
			z.helena.movendo = false
			z.helena.visible = false
			z.mapa.porta_da_loja(true)
			z._criar_grade()
			z.audio.tocar("porta-fechar", -4.0)
			z.mostrar("hq-ataque")
	if etapa == "ataque" and _tempo > 1.2 and z.fase == z.Fase.EXPLORAR and not z.dialogo.visible:
		pass
	if etapa == "bandidos" and z.fase == z.Fase.EXPLORAR:
		for b in bandidos:
			if is_instance_valid(b):
				var olhar: Vector3 = z.jogador.position - b.position
				b.modelo.rotation.y = lerp_angle(b.modelo.rotation.y, atan2(olhar.x, olhar.z), 1.0 - exp(-4.0 * dt))
	if etapa == "fuga":
		var todos_longe := true
		for b in bandidos:
			if is_instance_valid(b) and b.visible:
				var destino := Vector3(b.position.x, 0, 22.0)
				b.position = b.position.move_toward(destino, 3.0 * dt)
				b.modelo.rotation.y = 0.0
				if b.position.z < 21.0:
					todos_longe = false
				else:
					b.visible = false
		if todos_longe:
			etapa = "bandidos-fim"


func reparo_fechado() -> void:
	z._capturar_mouse()
	z.avisar("O rádio continua mudo. Volte ao balcão e pressione E para tentar de novo.")


func _radio_consertado() -> void:
	etapa = "mensagem"
	z._capturar_mouse()
	z.mostrar("hq-final")


# ---------- Interação ----------

func _perto(p: Vector3, raio := 1.9) -> bool:
	return z.jogador.position.distance_to(p) < raio


func acao_texto() -> String:
	match etapa:
		"chegar":
			if _perto(PORTA, 2.0):
				return "[E]  Bater na porta"
			if _garrafa and _perto(GARRAFA, 1.6) and not _garrafa_na_mao:
				return "[E]  Pegar a garrafa"
			if _garrafa_na_mao:
				return "[G]  Jogar a garrafa"
		"curativo":
			if _perto(z.helena.position, 2.2):
				return "[E]  Fazer o curativo"
		"chave":
			if _perto(CHAVE, 1.8):
				return "[E]  Procurar embaixo da caixa de luz"
		"casinha":
			if _perto(CASINHA, 2.0) and not tem("chave"):
				return "A casinha está trancada"
			if _perto(CASINHA, 2.0):
				return "[E]  Abrir a casinha"
		"coletar":
			if _perto(Vector3(-14.5, 0, -10.5), 2.2):
				if not tem("cobertores"):
					return "[E]  Pegar os cobertores"
				if not tem("papelao"):
					return "[E]  Pegar o papelão"
				if not tem("pistola"):
					return "[E]  Pegar a pistola e a faca"
		"voltar":
			if _perto(z.helena.position, 2.4):
				return "[E]  Entregar os cobertores"
		"reparo":
			if _perto(BALCAO, 2.2):
				return "[E]  Consertar o rádio"
	if _garrafa_na_mao:
		return "[G]  Jogar a garrafa"
	return ""


## Devolve true quando a interação foi tratada pela história.
func interagir() -> bool:
	match etapa:
		"chegar":
			if _perto(PORTA, 2.0):
				var perto_demais := false
				for inf in z.infectados.get_children():
					if inf.vivo and inf.position.distance_to(PORTA) < 3.2:
						perto_demais = true
				if perto_demais:
					if _aviso_porta <= 0.0:
						_aviso_porta = 3.0
						z.avisar("Os infectados estão na porta. Afaste-os com barulho antes de chegar.")
					return true
				z.audio.tocar("porta-fechar", -8.0)
				z.mostrar("porta")
				return true
			if _garrafa and _perto(GARRAFA, 1.6) and not _garrafa_na_mao:
				_garrafa_na_mao = true
				_garrafa.visible = false
				z.audio.tocar("coleta-geral", -10.0)
				z.avisar("Garrafa vazia. Pressione G para jogá-la longe e atrair os infectados.")
				return true
		"curativo":
			if _perto(z.helena.position, 2.2):
				z.audio.tocar("coleta-tecido", -8.0)
				z.mostrar("curativo")
				return true
		"chave":
			if _perto(CHAVE, 1.8):
				pegar("chave")
				z.mapa.chave_casinha.visible = false
				z.audio.tocar("coleta-geral", -8.0)
				etapa = "casinha"
				z.avisar("Chave pequena, com a etiqueta FERRAMENTAS. A casinha fica atrás da oficina.")
				return true
		"casinha":
			if _perto(CASINHA, 2.0):
				if not tem("chave"):
					z.avisar("Trancada. Helena falou de uma chave escondida.")
					return true
				z.mapa.porta_da_casinha(false)
				z._criar_grade()
				z.audio.tocar("porta-abrir", -6.0)
				etapa = "coletar"
				z.avisar("Dentro há cobertores, papelão e uma caixa com uma pistola.")
				return true
		"coletar":
			if _perto(Vector3(-14.5, 0, -10.5), 2.2):
				if not tem("cobertores"):
					pegar("cobertores")
					z.avisar("Dois cobertores.")
				elif not tem("papelao"):
					pegar("papelao")
					z.avisar("Folhas de papelão.")
				elif not tem("pistola"):
					pegar("pistola")
					pegar("faca")
					z.marcas["faca"] = true
					z.pente = 2
					z.reserva = 1
					z.arma = "pistola"
					z.avisar("Pistola com 2 balas no pente e 1 de reserva. Também uma faca. [1] faca, [2] pistola.")
					_surgir_bandidos()
				z.audio.tocar("coleta-geral", -8.0)
				return true
		"voltar":
			if _perto(z.helena.position, 2.4):
				z.mostrar("radio")
				return true
		"reparo":
			if _perto(BALCAO, 2.2):
				reparo.abrir()
				return true
	return false


func jogar_garrafa() -> void:
	if not _garrafa_na_mao:
		return
	_garrafa_na_mao = false
	var frente := Vector3(-sin(z.guinada), 0, -cos(z.guinada))
	if z.isometrico:
		frente = Vector3(-sin(PI * 0.25), 0, -cos(PI * 0.25))
	var alvo: Vector3 = z.jogador.position + frente * 9.0
	alvo = z.mapa.resolver(alvo, 0.3)
	z.audio.tocar_em(z.jogador, "infectado-atingido", 0.0)
	z.audio.tocar("coleta-geral", -2.0)
	for inf in z.infectados.get_children():
		if inf.vivo and inf.position.distance_to(alvo) < 14.0:
			inf.distrair(alvo)
	z.avisar("A garrafa quebra longe. Os infectados viram a cabeça para o barulho.")
	var marca := Node3D.new()
	marca.position = alvo
	z.add_child(marca)
	z.mapa._mancha(marca, Vector3(0, 0.02, 0), Vector2(0.8, 0.8), Color(0.6, 0.8, 0.7, 0.5), Vector3.ZERO, "mancha")
	get_tree().create_timer(6.0).timeout.connect(marca.queue_free)


# ---------- Bandidos ----------

func _surgir_bandidos() -> void:
	etapa = "bandidos-chegando"
	for i in 2:
		var b := Node3D.new()
		b.set_script(load("res://prototipo_3p/scripts/Bandido3P.gd"))
		b.name = "Bandido%d" % (i + 1)
		b.position = Vector3(-12.0 + i * 1.4, 0, -4.0 - i * 0.8)
		z.add_child(b)
		load("res://prototipo_3p/scripts/Visual3P.gd").aplicar(b, 0.1)
		if b.rotulo:
			b.rotulo.visible = false
		bandidos.append(b)
	z.audio.tocar("ui-abrir", -6.0)
	# Pequena pausa para o jogador ver a lanterna antes da conversa.
	get_tree().create_timer(1.2).timeout.connect(func():
		if etapa == "bandidos-chegando":
			etapa = "bandidos"
			z.jogador.position = Vector3(-13.6, 0, -7.6)
			z.mostrar("hq-bandidos"))


func _resolver_bandidos(acao: String) -> void:
	var municao: int = z.pente + z.reserva
	var sorte := randf()
	match acao:
		"blefar":
			# Blefar funciona melhor se a pistola estiver na mão, à vista.
			var chance := 0.45 + (0.3 if z.arma == "pistola" else 0.0) + (0.1 if z.marcas.has("ferida_cautela") else 0.0)
			if sorte < chance:
				z.mostrar("bandidos-fogem")
			else:
				_levar_itens()
				z.avisar("Eles não acreditaram e levaram os cobertores. Helena vai ter que passar frio.")
				z.mostrar("bandidos-levaram")
		"negociar":
			var chance := 0.8 if tem("pistola") else 0.5
			if sorte < chance:
				if tem("pistola"):
					inventario.erase("pistola")
					z.pente = 0
					z.reserva = 0
					z.arma = "faca"
				else:
					inventario.erase("cobertores")
				z.mostrar("bandidos-levaram")
			else:
				_levar_itens()
				z.receber_ataque()
				z.mostrar("bandidos-levaram")
		"atirar":
			if municao <= 0:
				z.avisar("A pistola está vazia. Eles riem e avançam.")
				z.receber_ataque()
				z.receber_ataque()
				_levar_itens()
				z.mostrar("bandidos-levaram")
				return
			z.pente = maxi(0, z.pente - 1)
			z.audio.tocar("tiro", -2.0)
			for inf in z.infectados.get_children():
				if inf.vivo:
					inf.ouvir(z.jogador.position)
			if is_instance_valid(bandidos[0]):
				bandidos[0].visible = false
			# O revólver do bandido pode estar carregado: mais chance se você hesitou antes.
			var revide := 0.3 + (0.15 if z.marcas.has("ferida_expulsar") else 0.0)
			if sorte < revide:
				z.receber_ataque()
				z.sangrando = true
				z.mostrar("bandidos-ferido")
			else:
				z.mostrar("bandidos-tiro")
	etapa = "fuga"


func _levar_itens() -> void:
	inventario.erase("cobertores")
	inventario.erase("papelao")
	# Sem os itens, a casinha ainda guarda um cobertor velho e papelão rasgado: a história segue, com menos conforto.
	pegar("cobertores")
	pegar("papelao")
	z.marcas["saqueado"] = true
