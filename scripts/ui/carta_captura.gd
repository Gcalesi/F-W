class_name CartaCaptura
extends RefCounted
## Revelação da carta do Faun convidado (usada pela batalha no mapa e pela cena de batalha antiga).


static func revelar(no: Node, id: String, nome: String, novo: bool, bioma_nome: String) -> void:
	var b := {"nome": bioma_nome}
	var d: Dictionary = GameData.faun(id)
	var veu := UIKit.veu(0.35)
	veu.name = "VeuCaptura"
	Game.camada_ui().add_child(veu)
	# raios de luz girando atrás das cartas
	var raios := Node2D.new()
	raios.position = Vector2(640, 330)
	veu.add_child(raios)
	for k in 14:
		var r := Polygon2D.new()
		var a := TAU * k / 14.0
		r.polygon = PackedVector2Array([Vector2.ZERO, Vector2(cos(a - 0.09), sin(a - 0.09)) * 900, Vector2(cos(a + 0.09), sin(a + 0.09)) * 900])
		r.color = Color(1, 0.86, 0.4, 0.22)
		raios.add_child(r)
	var brilho := Polygon2D.new()
	var pts := PackedVector2Array()
	for k in 32:
		pts.append(Vector2(cos(TAU * k / 32.0), sin(TAU * k / 32.0)) * 260)
	brilho.polygon = pts
	brilho.color = Color(1, 0.92, 0.6, 0.35)
	raios.add_child(brilho)
	raios.create_tween().set_loops().tween_property(raios, "rotation", TAU, 30.0).from(0.0)
	var cor: Color = GameData.elemento(d["elemento"])["cor"]
	var moldura := PanelContainer.new()
	moldura.add_theme_stylebox_override("panel", UIKit.estilo(Color(0.04, 0.07, 0.13, 0.0), cor, 0, 0))
	moldura.name = "CartaCaptura"
	veu.add_child(moldura)
	var h := UIKit.hbox(40)
	moldura.add_child(h)
	var frente := PanelContainer.new()
	frente.add_theme_stylebox_override("panel", UIKit.estilo(Color("0b1628"), UIKit.DOURADO, 16, 6))
	h.add_child(frente)
	if d.get("carta", "") != "":
		frente.add_child(UIKit.imagem(GameData.tex(d["carta"]), Vector2(300, 418)))
	else:
		# Nimbaru: carta provisória montada na engine
		var c := UIKit.vbox(6)
		frente.add_child(c)
		c.add_child(UIKit.selo_elemento(d["elemento"], 30))
		c.add_child(UIKit.imagem(GameData.tex(d["arte"]), Vector2(300, 270)))
		c.add_child(UIKit.label("%s · Bebê" % d["nome"], 24, UIKit.MARFIM))
		c.add_child(UIKit.label("Vida %d · Ataque %d · Defesa %d · Carga %d" % [d["vida"], d["ataque"], d["defesa"], d["carga"]], 15))
		c.add_child(UIKit.label("%s (carta provisória)" % d["especial"]["nome"], 15, Color("c9a7ff")))
	var verso := UIKit.imagem(GameData.tex("res://assets/cartas/verso.png"), Vector2(300, 420))
	verso.pivot_offset = Vector2(150, 210)
	verso.rotation = 0.12
	h.add_child(verso)
	# faixa com a mensagem
	var faixa := PanelContainer.new()
	var sf := UIKit.inclinado(Color("0f2340"), UIKit.DOURADO, 3, 0.0)
	sf.content_margin_left = 60
	sf.content_margin_right = 60
	sf.expand_margin_left = 30
	sf.expand_margin_right = 30
	faixa.add_theme_stylebox_override("panel", sf)
	var msg := UIKit.label("%s entrou para a equipe!" % nome if novo else "Vocês já têm um %s. Ele se despede e volta para o capim." % nome, 32 if novo else 22, Color.WHITE, true)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	faixa.add_child(msg)
	veu.add_child(faixa)
	var sub := UIKit.label("Faunpedia: %s · Avistado → Capturado (%s)" % [nome, b["nome"]] if novo else "Faunpedia: %s já registrado" % nome, 16, Color("7fe8ff"), true)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.size = Vector2(1280, 24)
	sub.position = Vector2(0, 618)
	veu.add_child(sub)
	var bt := UIKit.botao("Continuar", 26, Vector2(260, 56))
	bt.name = "ContinuarCaptura"
	bt.position = Vector2(510, 650)
	veu.add_child(bt)
	await no.get_tree().process_frame
	moldura.position = Vector2((1280 - moldura.size.x) / 2.0, 70)
	moldura.pivot_offset = moldura.size / 2.0
	moldura.scale = Vector2(0.1, 0.1)
	no.create_tween().tween_property(moldura, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK)
	faixa.reset_size()
	faixa.position = Vector2((1280 - faixa.size.x) / 2.0, 540)
	bt.grab_focus()
	await bt.pressed
	veu.queue_free()
