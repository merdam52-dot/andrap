extends SceneTree
## Testes sequenciais da história, da negociação e do Ato 3.
## Uso: godot --headless --path presa --script res://testes/historia_atos.gd -- --passo=1

func _initialize() -> void:
	var passo := 1
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--passo="):
			passo = int(str(a).trim_prefix("--passo="))
	# Autoloads só ficam visíveis depois do primeiro quadro.
	await process_frame
	var ok := false
	match passo:
		1:
			ok = _passo_json()
		2:
			ok = await _passo_ato1()
		3:
			ok = await _passo_negociacao()
		4:
			ok = await _passo_ato3()
		_:
			push_error("Passo inválido")
	print("PASSO_%d_%s" % [passo, "OK" if ok else "FALHOU"])
	quit(0 if ok else 1)


func _passo_json() -> bool:
	for caminho in ["res://historia/Ato1.json", "res://historia/Ato2.json", "res://historia/Ato3.json", "res://historia/gibi-imagens.json"]:
		var dados = JSON.parse_string(FileAccess.get_file_as_string(caminho))
		if not dados is Dictionary:
			push_error("JSON inválido: " + caminho)
			return false
	var gibi: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://historia/gibi-imagens.json"))
	for sid in ["neg-01", "neg-02", "neg-03", "a3-01", "a3-02", "a3-04", "a3-05", "a3-06"]:
		if not gibi.has(sid):
			push_error("Cena de gibi ausente: " + sid)
			return false
		var qs: Array = gibi[sid]["quadros"]
		for i in range(1, qs.size()):
			if str(qs[i]["arquivo"]) == str(qs[i - 1]["arquivo"]):
				push_error("Quadro repetido em " + sid)
				return false
	var ato1: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://historia/Ato1.json"))
	if not ato1.has("04") or not ato1["04"].has("escolhas"):
		return false
	if ato1["04"]["escolhas"].size() != 3:
		push_error("As escolhas do encontro com Helena mudaram.")
		return false
	var texto1 := FileAccess.get_file_as_string("res://historia/Ato1.json")
	if texto1.contains("vontade de te beijar") or texto1.contains("Eu também quero te beijar"):
		push_error("O beijo da noite ainda está antecipado.")
		return false
	if not texto1.contains("a mão de Helena esbarra na sua"):
		push_error("O interesse ainda não começa no toque sem querer.")
		return false
	if not texto1.contains("os dois se beijam, breve"):
		push_error("O beijo da manhã, depois da construção, sumiu.")
		return false
	if str(ato1["09-06"].get("imagem", "")) == "ato1-noite-06-beijo":
		push_error("A cena 09-06 ainda aponta para a arte do beijo.")
		return false
	if str(gibi["09-06"].get("imagem_anterior", "")) == "ato1-noite-06-beijo":
		push_error("O gibi da cena 09-06 ainda aponta para a arte do beijo.")
		return false
	for q in gibi["09-06"]["quadros"]:
		var arquivo := str(q.get("arquivo", ""))
		if arquivo in ["gibi-09-06-01", "gibi-09-06-02"] or arquivo.contains("beijo"):
			push_error("Um quadro da cena 09-06 ainda usa a arte do beijo.")
			return false
	if str(ato1["09-05"].get("imagem", "")) != "ato1-noite-05-testas":
		push_error("A cena 09-05 deixou de apontar para a imagem das testas.")
		return false
	print("JSON, escolhas e ritmo do romance conferidos.")
	return true


func _passo_ato1() -> bool:
	var packed := load("res://scenes/Ato1.tscn") as PackedScene
	if packed == null:
		push_error("Ato1.tscn não carregou.")
		return false
	var cena := packed.instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	if cena.get("dialogo") == null:
		push_error("Diálogo do Ato 1 ausente.")
		return false
	print("Ato 1 abriu: ", cena.get("etapa"))
	cena.queue_free()
	await process_frame
	return true


func _passo_negociacao() -> bool:
	var packed := load("res://scenes/Ato2.tscn") as PackedScene
	if packed == null:
		push_error("Ato2.tscn não carregou.")
		return false
	var cena := packed.instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	cena.set("comida", 2)
	cena.set("municao", 6)
	cena.set("conforto", 6)
	cena.set("vida", 80.0)
	cena.call("_resolver_negociacao", "neg_comida")
	if int(cena.get("comida")) != 1:
		push_error("A comida não foi cobrada na negociação.")
		return false
	cena.call("_resolver_veredito", "neg_poupar")
	if not bool(cena.get("marcas").get("bandido_poupado", false)):
		push_error("Poupar o bandido não gravou a marca.")
		return false
	cena.set("comida", 1)
	cena.set("municao", 4)
	cena.set("vida", 80.0)
	cena.get("marcas").erase("bandido_poupado")
	cena.get("marcas")["negociou_bandido"] = false
	cena.call("_resolver_negociacao", "neg_recusar")
	if float(cena.get("vida")) >= 80.0:
		push_error("Recusar o pedágio deveria ferir.")
		return false
	cena.call("_resolver_veredito", "neg_matar")
	if not bool(cena.get("marcas").get("bandido_morto", false)):
		push_error("Matar o bandido não gravou a marca.")
		return false
	if int(cena.get("municao")) < 4:
		push_error("Matar deveria devolver munição depois do tiro.")
		return false
	print("Negociação: poupar e matar aplicaram consequências.")
	cena.queue_free()
	await process_frame
	return true


func _passo_ato3() -> bool:
	var packed := load("res://scenes/Ato3.tscn") as PackedScene
	if packed == null:
		push_error("Ato3.tscn não carregou.")
		return false
	var cena := packed.instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	await process_frame
	if str(cena.get("etapa")) != "ato3-mapa":
		push_error("Ato 3 não iniciou no mapa: " + str(cena.get("etapa")))
		return false
	var mundo = cena.get("mundo")
	if mundo == null or not mundo.ato3():
		push_error("O mundo do Ato 3 não foi reconhecido.")
		return false
	if not mundo.livre(Vector3(50.0, 0, 0)):
		push_error("A estação não está caminhável no Ato 3.")
		return false
	cena.call("_resolver_sino", "a3_cortar")
	if not bool(cena.get("marcas").get("a3_cortou", false)):
		push_error("Cortar o sino não gravou consequência.")
		return false
	cena.call("_resolver_resgate", "a3_juntos")
	if not bool(cena.get("marcas").get("a3_sobreviventes", false)):
		push_error("O resgate não foi registrado.")
		return false
	print("Ato 3 jogável: mapa, sino e resgate.")
	cena.queue_free()
	await process_frame
	return true
