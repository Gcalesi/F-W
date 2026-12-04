extends SceneTree
func _init() -> void:
	var f := FileAccess.open("res://data/mundo.json", FileAccess.READ)
	var cfg = JSON.parse_string(f.get_as_text())
	var t0 := Time.get_ticks_msec()
	var g := WorldGen.new()
	g.gerar(cfg)
	print("gerado em ", Time.get_ticks_msec() - t0, " ms")
	var cont := {}
	for i in g.W * g.H:
		var c := char(g.terreno[i])
		cont[c] = cont.get(c, 0) + 1
	print(cont)
	var img := Image.create(g.W, g.H, false, Image.FORMAT_RGB8)
	var cores := [Color("d9cfb8"), Color("4caf3a"), Color("f2c230"), Color("3a9ad9"), Color("c9dcef"), Color("e2502a"), Color("d08a42"), Color("2f6fb0")]
	for y in g.H:
		for x in g.W:
			var c := g.ch(x, y)
			var col: Color = cores[g.bi(x, y)]
			match c:
				"~": col = Color("1d5f9e") if g.bi(x, y) != 5 else Color("ff7a00")
				"#": col = col.darkened(0.45)
				",": col = col.lightened(0.5)
				"F": col = Color("6b3e1c")
				"V": col = Color("1e5e1a")
				"P": col = Color.WHITE
				"Q": col = Color.MAGENTA
				"H": col = Color("5a3a2a")
				"T": col = col.darkened(0.25)
				".": col = col.lightened(0.15) if g.bi(x, y) == 0 else col
			img.set_pixel(x, y, col)
	for y in g.H:
		for x in g.W:
			if g.bv(x, y) == 1 or g.bh(x, y) == 1: img.set_pixel(x, y, Color("5a3418"))
			if g.bv(x, y) == 2 or g.bh(x, y) == 2: img.set_pixel(x, y, Color.WHITE)
	img.resize(768, 768, Image.INTERPOLATE_NEAREST)
	img.save_png("/tmp/mundo_debug.png")
	print("portoes ", g.portoes.size(), " placas ", g.placas.size(), " npcs ", g.npcs.size())
	quit()
