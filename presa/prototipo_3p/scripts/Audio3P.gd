extends "res://scripts/Audio.gd"
## Mesmo sistema de áudio do jogo, com o ambiente do posto e sons posicionados.


func _ready() -> void:
	super._ready()
	_tempo_musica = 10.0
	_gemido = 999999.0


func _atualizar_local() -> void:
	_local_atual = "posto"


func _interior() -> bool:
	return false


func tocar(nome: String, volume: float = 0.0) -> void:
	if nome == "passo":
		nome = _variacao("passo-concreto", 4)
	super.tocar(nome, volume)


func _atualizar_musica(dt: float, romance: bool, combate: bool, conversando: bool) -> void:
	if _ultima_musica == "tensao":
		_ultima_musica = ""
	super._atualizar_musica(dt, romance, combate, conversando)


func tocar_em(onde: Node3D, nome: String, volume := 0.0) -> void:
	var efeito := _variacao("infectado-gemido", 3) if nome == "gemido" else nome
	var p := AudioStreamPlayer3D.new()
	p.stream = _carregar("efeitos/%s.wav" % efeito)
	p.volume_db = volume
	p.unit_size = 5.0
	p.max_distance = 35.0
	p.position.y = 1.5
	p.pitch_scale = randf_range(0.92, 1.05)
	onde.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
