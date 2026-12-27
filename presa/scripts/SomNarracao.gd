extends Node
## Efeitos sincronizados com cada trecho de narração.

const BASE := "res://assets/audio/presa/"
static var _dados: Dictionary = {}

var _pendentes: Array[Dictionary] = []
var _ativos: Array[Dictionary] = []
var _dono: WeakRef
var ultimo_texto := ""
var tocados: Array[String] = []


static func dados() -> Dictionary:
	if _dados.is_empty():
		var lido = JSON.parse_string(FileAccess.get_file_as_string("res://historia/sons-narracao.json"))
		if lido is Dictionary:
			_dados = lido
	return _dados


static func obter(n: Node):
	var atual := n
	while atual != null:
		var a = atual.get("audio")
		if a != null and is_instance_valid(a) and a is Node:
			return a.get("narracao")
		atual = atual.get_parent()
	return null


static func cues(quem: String, texto: String) -> Array:
	var d := dados()
	var n := quem.strip_edges().to_lower()
	if n in ["", "narrador", "narradora", "narração", "narracao", "rádio", "gravação de antônio"]:
		return d.get("falas", {}).get(texto, [])
	if n.begins_with("você"):
		var obs: Dictionary = d.get("observacoes", {})
		for prefixo in obs:
			if texto.begins_with(prefixo):
				return obs[prefixo]
	return []


func fala(dono: Node, quem: String, texto: String, explicito: Array = []) -> void:
	parar()
	var lista := explicito if not explicito.is_empty() else cues(quem, texto)
	if not lista.is_empty():
		tocar(dono, texto, lista)


func aviso(dono: Node, texto: String) -> void:
	var avisos: Dictionary = dados().get("avisos", {})
	for prefixo in avisos:
		if texto.begins_with(prefixo):
			tocar(dono, texto, avisos[prefixo])
			return


func efeito(dono: Node, texto: String, arquivo: String, volume := 0.8) -> void:
	tocar(dono, texto, [[arquivo, 0.0, volume]])


func tocar(dono: Node, texto: String, lista: Array) -> void:
	parar()
	_dono = weakref(dono)
	ultimo_texto = texto
	for c in lista:
		var item := {"arquivo": str(c[0]), "tempo": float(c[1]), "volume": float(c[2])}
		if float(c[1]) <= 0.0:
			_iniciar(item)
		else:
			_pendentes.append(item)


func _iniciar(item: Dictionary) -> void:
	var caminho := BASE + str(item["arquivo"])
	if not ResourceLoader.exists(caminho):
		push_warning("Som de narração não encontrado: " + caminho)
		return
	var stream: AudioStream = load(caminho)
	if stream is AudioStreamOggVorbis:
		stream.loop = false
	var p := AudioStreamPlayer.new()
	p.stream = stream
	var volume := -10.0 + linear_to_db(maxf(0.001, float(item["volume"])))
	p.volume_db = volume
	add_child(p)
	p.play()
	_ativos.append({"p": p, "volume": volume, "saindo": false})
	tocados.append(str(item["arquivo"]))
	if tocados.size() > 200:
		tocados.pop_front()


func parar(dono: Node = null) -> void:
	if dono != null:
		if _dono == null or _dono.get_ref() != dono:
			return
	_pendentes.clear()
	for a in _ativos:
		a["saindo"] = true
	_dono = null


func _process(dt: float) -> void:
	for i in range(_pendentes.size() - 1, -1, -1):
		var item: Dictionary = _pendentes[i]
		item["tempo"] = float(item["tempo"]) - dt
		if float(item["tempo"]) <= 0.0:
			_pendentes.remove_at(i)
			_iniciar(item)
	for i in range(_ativos.size() - 1, -1, -1):
		var a: Dictionary = _ativos[i]
		var p: AudioStreamPlayer = a["p"]
		if bool(a["saindo"]):
			p.volume_db -= dt * 240.0
		if not p.playing or p.volume_db < -60.0:
			p.queue_free()
			_ativos.remove_at(i)
