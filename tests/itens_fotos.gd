extends "res://tests/demo_test.gd"
## Fotos do sistema de itens (sem asserts): -- --itens-fotos --toque shots=/tmp/x


func _rodar() -> void:
	Game.nova_aventura()
	Game.explorador_id = "gah"
	Game.definir_inicial("bullmor")
	Game.biomas_liberados = ["canion"]
	Game.destino = "canion"
	Game.bioma_id = "canion"
	Game.visitou_mapa = true
	Game.tutorial_bioma_visto = true
	Game.lutas = 1
	for k in {"carta_verde": 4, "carta_vermelha": 3, "carta_azul": 3, "pasta": 1, "faunpedia": 1, "protetor": 1, "capa": 1, "fragmento": 1}:
		Game.dar_item(k, {"carta_verde": 4, "carta_vermelha": 3, "carta_azul": 3, "pasta": 1, "faunpedia": 1, "protetor": 1, "capa": 1, "fragmento": 1}[k])
	Game.dar_item("carta_amarela", 1)
	Game.equipamentos["capa"] = "bullmor"
	get_tree().change_scene_to_file("res://scenes/world.tscn")
	await esperar(2.0)
	var w = cena()
	await passar_dialogos(6.0)
	w.teleportar_bioma("canion")
	await esperar(1.0)
	await passar_dialogos(6.0)
	w.selvagens.set_process(false)
	for s in w.selvagens.lista:
		s["a"].queue_free()
	w.selvagens.lista.clear()
	# baú perto
	var b0: Dictionary = w.itens_mapa.baus[0]
	w.jogador.position = b0["pos"] + Vector2(-110, 30)
	await esperar(1.2)
	await foto("01_bau_no_mapa")
	var s := _soltar_selvagem(w, "canion", "curioso", Vector2(300, -20))
	s["parado"] = true
	await esperar(1.0)
	await foto("02_mapa_botao_carta")
	w.captura.lancar()
	await esperar(0.8)
	await foto("03_escolher_cartinha")
	var sel = get_tree().root.find_child("SeletorItens", true, false)
	if sel:
		sel._fim("")
	await esperar(0.5)
	w.jogador.position = s["a"].position + Vector2(-80, 0)
	await esperar(0.6)
	var m = MenuAproximacao.abrir(w, s)
	await esperar(0.4)
	m._acao("diario")
	await esperar(0.3)
	await foto("04_aproximar")
	m._fechar()
	await esperar(0.3)
	# luta com toque: botão Carta
	s["agressivo"] = true
	s["parado"] = false
	w.iniciar_batalha(s["a"], s)
	await esperar(1.5)
	await foto("05_luta_toque")
	var bt = w.batalha
	bt.selvagem.f.vida = 0
	bt._checar_fim()
	await esperar(5.5)
	await foto("06_convite_cores")
	var mo = Game.abrir_mochila("itens")
	await esperar(0.6)
	await foto("07_mochila_itens")
	get_tree().quit()
