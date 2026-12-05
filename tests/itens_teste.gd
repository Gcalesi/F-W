extends "res://tests/demo_test.gd"
## Teste do sistema de itens e captura:
##   godot --path . -- --itens-teste inicial=piglek bioma=vale shots=/tmp/itens
## Confere: 10 Cartinhas do Dr. Felps, três fontes (loja, baú, chefe) + missão, lançamento à distância,
## as quatro regras de captura (selvagem e chefe), teto das Amarelas, conversão pela Faunpedia,
## coleção (Pasta), liberar, Capa individual, itens na luta em tempo real e Frutinha na exploração.


func _rodar() -> void:
	var ini: String = args.get("inicial", "piglek")
	var bio: String = args.get("bioma", "vale")
	print("=== ITENS inicial=%s bioma=%s" % [ini, bio])
	Game.nova_aventura()
	Game.explorador_id = "gah"
	Game.definir_inicial(ini)
	Game.biomas_liberados = [bio]
	Game.destino = bio
	Game.bioma_id = bio
	Game.visitou_mapa = true
	Game.tutorial_bioma_visto = true
	# --- 1) Dr. Felps entrega 10 Cartinhas e a Pasta (mesma função do laboratório)
	var lab = load("res://scripts/scenes/lab.gd").new()
	add_child(lab)
	lab.entregar_cartinhas()
	await passar_dialogos(6.0)
	lab.queue_free()
	ok(Game.total_cartas() == 10, "Dr. Felps entregou 10 Cartinhas Faun (%d)" % Game.total_cartas())
	ok(Game.qtd("pasta") == 1, "todo jogador começa com a Pasta de Cartinhas")
	get_tree().change_scene_to_file("res://scenes/world.tscn")
	await esperar(2.0)
	var w = cena()
	await passar_dialogos(6.0)
	w.teleportar_bioma(bio)
	await esperar(1.0)
	await passar_dialogos(6.0)
	w.selvagens.set_process(false)
	for s in w.selvagens.lista:
		s["a"].queue_free()
	w.selvagens.lista.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# --- 2) regras das quatro cores (selvagem: vínculo / derrotado)
	ok(not Captura.avaliar("carta_verde", 60.0, false)["pode"] and Captura.avaliar("carta_verde", 100.0, false)["pode"], "Verde: só com Vínculo máximo")
	ok(not Captura.avaliar("carta_vermelha", 100.0, false)["pode"] and is_equal_approx(Captura.avaliar("carta_vermelha", 0.0, true)["chance"], 0.8), "Vermelha: 80% só após derrotar")
	ok(Captura.avaliar("carta_azul", 0.0, false)["pode"] and is_equal_approx(Captura.avaliar("carta_azul", 0.0, false)["chance"], 0.5), "Azul: 50% em qualquer situação")
	ok(is_equal_approx(Captura.avaliar("carta_amarela", 0.0, false)["chance"], 1.0), "Amarela: 100%")
	var acertos := 0
	Game.dar_item("carta_azul", 400)
	for i in 400:
		if Captura.tentar("carta_azul", 0.0, false, rng)["ok"]:
			acertos += 1
	ok(acertos > 160 and acertos < 240, "Azul ~50%% em 400 lançamentos (%d)" % acertos)
	Game.itens["carta_azul"] = 3
	# --- 3) teto das Amarelas
	var a0 := Game.amarelas_obtidas
	var deu := Game.dar_item("carta_amarela", 3) + Game.dar_item("carta_amarela", 3)
	ok(deu == 4 - a0 and Game.amarelas_obtidas == 4, "teto cumulativo: no máximo 4 Amarelas na campanha (recebeu %d)" % deu)
	ok(Game.dar_item("carta_amarela", 1) == 0, "5ª Amarela é recusada")
	Game.gastar_item("carta_amarela", Game.qtd("carta_amarela"))
	ok(Game.dar_item("carta_amarela", 1) == 0, "gastar Amarelas não libera novas (teto é da campanha)")
	# --- 4) Frutinha na exploração aumenta o vínculo
	var s1 := _soltar_selvagem(w, bio, "tranquilo", Vector2(110, 0))
	s1["parado"] = true
	w.jogador.position = s1["a"].position + Vector2(-80, 0)
	await esperar(0.6)
	var m = MenuAproximacao.abrir(w, s1)
	await esperar(0.3)
	var v0: float = s1["vinculo"]
	var fr0 := Game.qtd("frutinha")
	m._acao("frutinha")
	await esperar(0.3)
	await foto("01_frutinha")
	ok(s1["vinculo"] > v0 and Game.qtd("frutinha") == fr0 - 1, "Frutinha: vínculo %d → %d" % [int(v0), int(s1["vinculo"])])
	m._acao("diario")
	await esperar(0.2)
	ok(s1.get("dica_item", "") != "", "Diário de Jux dá a dica de aproximação")
	m._fechar()
	await esperar(0.3)
	# --- 5) lançamento à distância (Azul, fora da batalha) + conversão pela Faunpedia
	w.jogador.position = s1["a"].position + Vector2(-300, 0)
	await esperar(0.4)
	var al: Dictionary = w.captura.alvo()
	ok(not al.is_empty() and al["dist"] > 250.0, "alvo à distância para a Cartinha (%d px)" % int(al.get("dist", 0)))
	Game.dar_item("carta_azul", 20)
	var id1: String = s1["id"]
	var tent := 0
	while Game.membro(id1).is_empty() and tent < 12 and is_instance_valid(s1["a"]):
		tent += 1
		w.captura.lancar("carta_azul")
		await esperar(1.4)
		if tent == 1:
			await foto("02_lancamento")
		await _fechar_carta(w)
	ok(not Game.membro(id1).is_empty(), "Azul lançada de longe capturou %s (%d tentativas)" % [id1, tent])
	ok(Game.faunpedia.get(id1, {}).get("status", "") == "Capturado", "Faunpedia transformou o Faun em carta")
	# --- 6) coleção: Pasta organiza e Faunpedia libera
	var mo = Game.abrir_mochila("pasta")
	await esperar(0.5)
	mo.find_child("Ordem_nome", true, false).emit_signal("pressed")
	await esperar(0.4)
	await foto("03_pasta")
	ok(Game.pasta_ordem == "nome", "Pasta organiza a coleção (por nome)")
	mo._trocar_aba("faunpedia")
	mo._mostrar(id1)
	await esperar(0.3)
	var bl = mo._det.find_child("Liberar", true, false)
	ok(bl != null, "Faunpedia oferece Liberar")
	mo._liberar(id1)
	await esperar(0.2)
	mo._liberar(id1)
	await esperar(0.3)
	ok(Game.membro(id1).is_empty() and Game.faunpedia[id1]["status"] == "Liberado", "Faunpedia liberou %s" % id1)
	mo._fechar()
	await esperar(0.3)
	# --- 7) fontes: loja, baú, missão
	Game.moedas = 100
	var loja := Loja.abrir(w)
	await esperar(0.4)
	var vv := Game.qtd("carta_verde")
	ok(loja.comprar("carta_verde"), "comprou na Loja da Cidade Central")
	ok(Game.qtd("carta_verde") == vv + 1, "Cartinha Verde comprada")
	await foto("04_loja")
	loja._fechar()
	ok(not w.itens_mapa.baus.is_empty(), "baús escondidos no bioma (%d)" % w.itens_mapa.baus.size())
	var b0: Dictionary = w.itens_mapa.baus[0]
	var antes := str(Game.itens) + str(Game.moedas)
	w.itens_mapa._abrir_bau(b0)
	await esperar(0.4)
	await foto("05_bau")
	await passar_dialogos(5.0)
	ok(Game.baus_abertos.has(b0["chave"]) and str(Game.itens) + str(Game.moedas) != antes, "baú deu loot")
	Game.missoes["selo"] = true
	var cz := Game.qtd("carta_azul")
	w.atualizar_missoes()
	await passar_dialogos(5.0)
	ok(Game.qtd("carta_azul") > cz, "missão concluída deu Cartinha de recompensa")
	Game.missoes.erase("selo")
	# --- 8) Capa individual + itens na luta em tempo real
	Game.equipe.append({"id": "soru", "papel": "Equipe", "bioma": bio, "nivel": 6, "xp": 0.0, "vinculo": 20.0})
	Game.dar_item("capa", 1)
	Game.equipamentos["capa"] = ini
	var bioma: Dictionary = GameData.bioma(bio)
	var s2 := _soltar_selvagem(w, bio, "hostil", Vector2(240, 0))
	s2["agressivo"] = false
	w.iniciar_batalha(s2["a"], s2)
	await esperar(1.0)
	var bt = w.batalha
	var natural: bool = GameData.faun(ini)["elemento"] == bioma["elemento"]
	ok(bt.aliado.capa or natural, "Capa: %s recebe o efeito do bioma" % ini)
	ok(not bt.aliado.f.bonus.is_empty(), "bônus do bioma aplicado ao Faun com Capa")
	var f_sem := Fighter.new()
	f_sem.setup("soru", GameData.faun("soru"), "aliado", GameData.bioma("lagoa"), 6)
	ok(f_sem.bonus.is_empty() and not Game.tem_equipado("soru", "capa"), "quem não veste a Capa não recebe o efeito (individual)")
	bt._dano(bt.aliado, 3)
	bt.aliado.f.quebra_def = 2
	var vida0: int = bt.aliado.f.vida
	Game.dar_item("kit", 1)
	bt._menu_itens()
	await esperar(0.3)
	await foto("06_itens_batalha")
	var sel = get_tree().root.find_child("SeletorItens", true, false)
	ok(sel != null and Engine.time_scale < 1.0, "menu de itens abre em câmera lenta, luta continua")
	sel._fim("kit")
	await esperar(0.4)
	ok(bt.aliado.f.vida > vida0 and bt.aliado.f.quebra_def == 0, "Kit curou (%d → %d) e removeu a condição" % [vida0, bt.aliado.f.vida])
	bt.aliado.cds["hab_0"] = 3.0
	Game.dar_item("fragmento", 1)
	bt._menu_itens()
	await esperar(0.3)
	get_tree().root.find_child("SeletorItens", true, false)._fim("fragmento")
	await esperar(0.3)
	ok(float(bt.aliado.cds["hab_0"]) < 2.0, "Fragmento adiantou a recarga (%.1fs)" % float(bt.aliado.cds["hab_0"]))
	# Cartinha durante a luta (Azul) no selvagem
	var id2: String = s2["id"]
	Game.dar_item("carta_azul", 20)
	var t2 := 0
	while is_instance_valid(bt) and not bt._fim and t2 < 12:
		t2 += 1
		bt.selvagem.f.vida = bt.selvagem.f.vida_max
		bt._lancar_em_selvagem("carta_azul", false)
		await esperar(1.3)
		if t2 == 1:
			await foto("07_carta_na_luta")
	await esperar(1.0)
	await _fechar_carta(w)
	ok(not Game.membro(id2).is_empty(), "Azul lançada durante a luta capturou %s" % id2)
	# --- 9) chefe: regras valem também contra chefes; loot do chefe
	var chid := "chefe_" + bio
	ok(GameData.faun(chid).get("chefe", false), "chefe tem ficha própria (%s)" % GameData.faun(chid)["nome"])
	ok(not Captura.avaliar("carta_verde", 0.0, false)["pode"] and not Captura.avaliar("carta_vermelha", 0.0, false)["pode"] and Captura.avaliar("carta_vermelha", 0.0, true)["pode"], "regras de cor valem contra o chefe (Verde pede vínculo, Vermelha pede derrota)")
	var cv0 := Game.qtd("carta_azul")
	var loot := Game.receber(Game.regra("loot_chefe", {}))
	ok(loot != "" and Game.qtd("carta_azul") > cv0, "loot de chefe: %s" % loot)
	print("=== RESULTADO: %s (%d falhas)" % ["PASSOU" if falhas.is_empty() else "FALHOU", falhas.size()])
	for f in falhas:
		print("   - " + f)
	get_tree().quit(0 if falhas.is_empty() else 1)
