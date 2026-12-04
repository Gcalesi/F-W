extends Node
## Confere que a cena editável (scenes/mapa/mundo.tscn) reproduz o mapa gerado.
##   godot --path . -- --teste-mapa


func _ready() -> void:
	await get_tree().process_frame
	var a := WorldGen.new()
	a.gerar(GameData.mundo)
	var b := WorldGen.new()
	var raiz: Node = (load("res://scenes/mapa/mundo.tscn") as PackedScene).instantiate()
	b.carregar_cena(raiz, GameData.mundo)
	raiz.free()
	var dif_t := 0
	var dif_b := 0
	for i in a.terreno.size():
		if a.terreno[i] != b.terreno[i]:
			dif_t += 1
			if dif_t < 6:
				print("  terreno ", i % a.W, ",", i / a.W, " gerado=", char(a.terreno[i]), " cena=", char(b.terreno[i]))
		if a.bioma[i] != b.bioma[i]:
			dif_b += 1
	print("TESTE_MAPA terreno_dif=", dif_t, " bioma_dif=", dif_b,
		" bv_igual=", a.borda_v == b.borda_v, " bh_igual=", a.borda_h == b.borda_h,
		" predios=", a.predios.size(), "/", b.predios.size(), " objetos=", a.objetos.size(), "/", b.objetos.size(),
		" npcs=", a.npcs.size(), "/", b.npcs.size(), " placas=", a.placas.size(), "/", b.placas.size(),
		" portoes=", a.portoes.size(), "/", b.portoes.size(), " pilares=", a.pilares.size(), "/", b.pilares.size(),
		" inicio=", a.inicio, "/", b.inicio, " centro=", a.centro, "/", b.centro, " porta_lab=", a.porta_lab, "/", b.porta_lab,
		" centros_iguais=", a.centros == b.centros)
	for k in a.predios.size():
		if a.predios[k] != b.predios[k]:
			print("  predio ", a.predios[k], " vs ", b.predios[k])
	get_tree().quit()
