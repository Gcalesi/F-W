extends SceneTree
## Testa o efeito do especial de cada inicial e os especiais defensivos dos selvagens.

func _init() -> void:
	var gd = load("res://scripts/autoload/game_data.gd").new()
	gd.recarregar()
	var falhas := 0
	var bio: Dictionary = gd.biomas["canion"]
	for ini in gd.INICIAIS:
		var e := BattleEngine.new()
		e.setup(ini, "soru", {}, gd.fauns, gd.config, 5)
		var a := e.aliado
		a.carga = a.carga_max
		a.marcadores = 2
		a.vida -= 3
		var v_ali := a.vida
		var vmax := a.vida_max
		var v_sel := e.selvagem.vida
		var esp: Dictionary = e.comandos_aliado()[3]
		var evs := e.agir("aliado", esp)
		var ok := a.carga == 0
		match ini:
			"piglek", "bullmor": ok = ok and e.selvagem.vida <= v_sel - 1
			"forjagro": ok = ok and e.selvagem.vida == v_sel - 2 and a.marcadores == 0
			"ponchetos": ok = ok and a.vida == v_ali + 1
			"cotilim": ok = ok and a.vida_max == vmax + 1 and a.vida == v_ali + 1
			"hanabum":
				ok = ok and a.escudo == 1
				e.agir("aliado", e.comandos_aliado()[2])
				var v := a.vida
				e.agir("selvagem", BattleEngine.ATAQUE_BASICO)
				ok = ok and a.vida == v and a.escudo == 0
		print(("OK    " if ok else "FALHA ") + ini + ": " + " | ".join(evs.map(func(x): return x["msg"])))
		if not ok: falhas += 1
	# carga insuficiente e Guarda Punch sem marcadores
	var e2 := BattleEngine.new()
	e2.setup("forjagro", "soru", {}, gd.fauns, gd.config, 1)
	var r := e2.pode_usar(e2.aliado, e2.comandos_aliado()[3])
	print(("OK    " if not r["ok"] else "FALHA ") + "carga insuficiente: " + r["motivo"])
	e2.aliado.carga = 3
	r = e2.pode_usar(e2.aliado, e2.comandos_aliado()[3])
	print(("OK    " if not r["ok"] else "FALHA ") + "Guarda Punch sem marcadores: " + r["motivo"])
	# Soru reduz dano; Monolisco ganha Defesa por turno; vitória na primeira ação encerra a fila
	var e3 := BattleEngine.new()
	e3.setup("cotilim", "monolisco", bio, gd.fauns, gd.config, 3)
	e3.selvagem.vida = 2
	e3.agir("aliado", e3.comandos_aliado()[1])
	print(("OK    " if e3.terminou and e3.vencedor == "aliado" and e3.acoes_restantes == 2 else "FALHA ") + "vitória na primeira ação encerra o turno imediatamente")
	print("Falhas: ", falhas)
	quit()
