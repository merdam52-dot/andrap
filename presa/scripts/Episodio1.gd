class_name Episodio1
extends RefCounted
## Roteiro do primeiro episódio. Edite as falas aqui para mudar a história.
## Cada fala é um Dictionary com "quem" e "texto".

static func fala(quem: String, texto: String) -> Dictionary:
	return {"quem": quem, "texto": texto}


static func abertura() -> Array:
	return [
		fala("Lia", "Não olha assim pro meu braço. É só um corte. Pelo menos foi o vidro, não uma mordida."),
		fala("Você", "O posto ainda pode ter remédio. A gente pega o que der e sai antes de escurecer."),
		fala("Lia", "Se os mortos ouvirem seus passos, vêm atrás. E se encontrar gente viva... não promete nada que a gente não possa dar."),
	]


static func rafa() -> Array:
	return [
		fala("Rafa", "Para aí. Eu não quero briga. Meu filho, Theo, está escondido na oficina. Febre desde ontem."),
		fala("Lia", "A gente também tem um ferido. Não abaixa a guarda."),
		fala("Rafa", "Tenho duas latas de comida. Troco por um remédio. É tudo o que me sobrou."),
	]


static func consequencia(escolha: String) -> Array:
	match escolha:
		"trocar":
			return [
				fala("Rafa", "Obrigado. A escola do outro lado da ponte... tem gente lá que aceita quem chega sem arma na mão. Talvez."),
				fala("Lia", "Você fez o que eu gostaria que fizessem por mim. Agora vamos voltar ao abrigo."),
			]
		"recusar":
			return [
				fala("Rafa", "Então vai embora! Some daqui!"),
				fala("Lia", "Ele gritou alto demais. Os mortos ouviram. Volta pro abrigo comigo!"),
			]
		"roubar":
			return [
				fala("Rafa", "Solta! É a comida do meu filho!"),
				fala("Lia", "Chega. Você conseguiu o que queria. Não espera que eu agradeça."),
			]
	return []


static func final() -> Dictionary:
	var titulo := ""
	var texto := ""
	match GameState.escolha:
		"trocar":
			titulo = "Ainda somos gente"
			texto = "Ao amanhecer, Rafa deixa uma marca na porta do abrigo: o caminho seguro até a ponte. Lia guarda o bilhete."
		"recusar":
			titulo = "Cada um por si"
			texto = "Antes do amanhecer, a oficina está vazia. Lia evita olhar para a porta. Vocês seguem sozinhos para a ponte."
		"roubar":
			titulo = "O preço da comida"
			texto = "Lia dorme com a mochila nos braços. Na estrada, ela caminha alguns passos atrás de você."
	if GameState.lia_tratada:
		texto += "\n\nO braço de Lia foi tratado. Ela tem forças para a viagem."
	else:
		texto += "\n\nO ferimento de Lia continua aberto. Ela vai precisar de ajuda antes da ponte."
	if GameState.alimentou_lia:
		texto += "\n\nLia lembra que você dividiu sua comida com ela."
	if GameState.helena_relacionamento == "namoro":
		texto += "\n\nHelena segura sua mão antes da partida. Vocês combinam de seguir juntos, e ela leva o rádio para que nunca percam o contato."
	elif GameState.helena_relacionamento == "amizade":
		texto += "\n\nHelena se despede como amiga e promete transmitir notícias pelo rádio."
	return {"titulo": titulo, "texto": texto}
