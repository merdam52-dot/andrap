extends Node
## Sons do jogo. Os arquivos ficam em assets/audio/.

var _ambiente: AudioStreamPlayer
var _sons := {}

func _ready() -> void:
	for nome in ["passo", "coleta", "dano", "tiro", "coracao", "alerta"]:
		_sons[nome] = load("res://assets/audio/%s.wav" % nome)
	_ambiente = AudioStreamPlayer.new()
	var stream: AudioStreamWAV = load("res://assets/audio/ambiente.wav")
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_ambiente.stream = stream
	_ambiente.volume_db = -12.0
	add_child(_ambiente)

func iniciar_ambiente() -> void:
	_ambiente.play()

func parar_ambiente() -> void:
	_ambiente.stop()

func tocar(nome: String, volume: float = 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = _sons[nome]
	p.volume_db = volume
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
