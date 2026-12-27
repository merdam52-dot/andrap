extends Node
## Autoload: existe durante todo o jogo e guarda inventário, personagens e recorde.

signal mudou

const ARQUIVO := "user://presa_rpg.cfg"
const ARQUIVO_ATO1 := "user://presa_ato1.json"
var ato1_continuar := false

var comida := 1
var remedios := 0
var municao := 1
var fome := 80.0
var vida := 100.0
var vida_lia := 55.0
var confianca := 3
var escolha := ""
var tempo := 0.0
var melhor_tempo := 0.0
var episodios_concluidos := 0
var motivo_morte := ""
var lia_tratada := false
var alimentou_lia := false
var helena_confianca := 0
var helena_capitulo := 0
var helena_reconciliando := false
var helena_relacionamento := ""
var helena_conversas := 0


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(ARQUIVO) == OK:
		melhor_tempo = float(cfg.get_value("recorde", "melhor_tempo", 0.0))
		episodios_concluidos = int(cfg.get_value("recorde", "episodios", 0))


func nova_partida() -> void:
	comida = 1
	remedios = 0
	municao = 1
	fome = 80.0
	vida = 100.0
	vida_lia = 55.0
	confianca = 3
	escolha = ""
	tempo = 0.0
	motivo_morte = ""
	lia_tratada = false
	alimentou_lia = false
	helena_confianca = 0
	helena_capitulo = 0
	helena_reconciliando = false
	helena_relacionamento = ""
	helena_conversas = 0
	mudou.emit()


func adicionar(tipo: String, quantidade: int = 1) -> void:
	match tipo:
		"comida":
			comida = clampi(comida + quantidade, 0, 6)
		"remedios":
			remedios = clampi(remedios + quantidade, 0, 6)
		"municao":
			municao = clampi(municao + quantidade, 0, 6)
	mudou.emit()


func mudar_confianca(delta: int) -> void:
	confianca = clampi(confianca + delta, 0, 5)
	mudou.emit()


func registrar(concluiu: bool = false) -> void:
	melhor_tempo = maxf(melhor_tempo, tempo)
	if concluiu:
		episodios_concluidos += 1
	var cfg := ConfigFile.new()
	cfg.set_value("recorde", "melhor_tempo", melhor_tempo)
	cfg.set_value("recorde", "episodios", episodios_concluidos)
	cfg.save(ARQUIVO)


static func formatar_tempo(segundos: float) -> String:
	var s := int(maxf(0.0, segundos))
	return "%d:%02d" % [floori(s / 60.0), s % 60]


static func nome_item(tipo: String) -> String:
	match tipo:
		"comida":
			return "comida"
		"remedios":
			return "remédio"
		"municao":
			return "munição"
	return tipo
