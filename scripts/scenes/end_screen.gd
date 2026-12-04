extends Control
## Encerramento: licença, bioma visitado, os dois Fauns e o comentário de Felps.


func _ready() -> void:
	var b: Dictionary = GameData.bioma(Game.bioma_id)
	var bg := UIKit.imagem(GameData.tex(b["fundo"]), Vector2(1280, 720), true)
	bg.modulate = Color(0.35, 0.38, 0.48)
	add_child(bg)
	var t := UIKit.label("Primeira Expedição concluída!", 40, UIKit.DOURADO, true)
	t.position = Vector2(0, 14)
	t.size = Vector2(1280, 50)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(t)

	var lic := LicenseCard.new()
	lic.regiao = b["nome"]
	lic.position = Vector2(40, 84)
	add_child(lic)

	var bp := UIKit.painel(Color(0.05, 0.1, 0.2, 0.92), Color(b["cor"]), 3, 14)
	bp.position = Vector2(40, 424)
	add_child(bp)
	var bv := UIKit.vbox(6)
	bp.add_child(bv)
	bv.add_child(UIKit.label("REGIÃO VISITADA", 13, UIKit.DOURADO))
	var bh := UIKit.hbox(10)
	bv.add_child(bh)
	bh.add_child(UIKit.imagem(GameData.tex(GameData.elemento(b["elemento"])["icone"]), Vector2(40, 40)))
	bh.add_child(UIKit.label(b["nome"], 24, UIKit.MARFIM))
	bv.add_child(UIKit.imagem(GameData.tex(b["carta"]), Vector2(440, 130), true))

	var equipe_box := UIKit.hbox(24)
	equipe_box.position = Vector2(560, 84)
	equipe_box.name = "Equipe"
	add_child(equipe_box)
	var selv := ""
	for e in Game.equipe:
		var d: Dictionary = GameData.faun(e["id"])
		var p := UIKit.painel(Color(0.05, 0.1, 0.2, 0.92), GameData.elemento(d["elemento"])["cor"], 4, 16)
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		equipe_box.add_child(p)
		var v := UIKit.vbox(4)
		p.add_child(v)
		v.add_child(UIKit.imagem(GameData.tex(d["arte"]), Vector2(300, 250)))
		var h := UIKit.hbox(6)
		v.add_child(h)
		h.add_child(UIKit.imagem(GameData.tex(GameData.elemento(d["elemento"])["icone"]), Vector2(30, 30)))
		h.add_child(UIKit.label(d["nome"], 26, UIKit.MARFIM))
		v.add_child(UIKit.label(e["papel"], 18, UIKit.DOURADO))
		v.add_child(UIKit.label("Clique para abrir a ficha", 13, UIKit.TEXTO_SUAVE))
		var id: String = e["id"]
		UIKit.ignorar_filhos(p)
		p.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not Game.bloqueado():
				Game.abrir_faunpedia(id))
		if e["papel"] == "Primeira captura":
			selv = d["nome"]

	var fp := UIKit.painel(Color(0.05, 0.1, 0.2, 0.95), UIKit.DOURADO, 3, 14)
	fp.position = Vector2(560, 470)
	fp.custom_minimum_size = Vector2(680, 0)
	add_child(fp)
	var fh := UIKit.hbox(12)
	fp.add_child(fh)
	fh.add_child(UIKit.imagem(GameData.tex("res://assets/personagens/felps_retrato.png"), Vector2(110, 110)))
	var fv := UIKit.vbox(4)
	fh.add_child(fv)
	fv.add_child(UIKit.label("Dr. Felps", 18, UIKit.DOURADO))
	var fala := UIKit.label("“Então foi aqui que vocês encontraram %s? Quero ouvir essa história. Pela cara de %s, aconteceu bem mais do que cabe nessa ficha.”" % [selv, Game.nome_inicial()], 18)
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fala.custom_minimum_size = Vector2(520, 0)
	fv.add_child(fala)

	var bh2 := UIKit.hbox(14)
	bh2.position = Vector2(420, 646)
	add_child(bh2)
	var b1 := UIKit.botao("Equipe e Faunpedia", 18, Vector2(240, 50))
	b1.pressed.connect(func(): if not Game.bloqueado(): Game.abrir_faunpedia(Game.inicial_id))
	bh2.add_child(b1)
	if Game.modo_exploracao():
		var b3 := UIKit.botao("Continuar explorando", 18, Vector2(240, 50))
		b3.name = "ContinuarExplorando"
		b3.pressed.connect(func(): if not Game.bloqueado(): Game.ir(Game.cena_bioma()))
		bh2.add_child(b3)
	var b2 := UIKit.botao("Menu principal", 18, Vector2(200, 50))
	b2.pressed.connect(func(): if not Game.bloqueado(): Game.ir("menu"))
	bh2.add_child(b2)
	b1.grab_focus()
