class_name Faunpedia
extends Control
## A Faunpedia: fichas da equipe e dos Fauns avistados, mais registros especiais.
## Mostra sempre os atributos BASE da ficha (bônus de bioma só aparecem na batalha).

signal fechada

var foco := ""
var so_ficha := false      # abre direto numa ficha (ex.: apresentação no laboratório)
var _lista: VBoxContainer
var _det: VBoxContainer
var _ids: Array = []
var _botoes := {}
var _habs_reveladas := false
var _ver_carta := false


func _ready() -> void:
	Game.abrir_modal()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UIKit.veu(0.7))
	var area := UIKit.tela(self, "Faunpedia", Rect2(20, 22, 1240, 676), UIKit.COR_AMARELO, _fechar)
	var sc_l := ScrollContainer.new()
	sc_l.position = area.position + Vector2(4, 4)
	sc_l.size = Vector2(300, area.size.y - 8)
	sc_l.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc_l)
	_lista = UIKit.vbox(8)
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_l.add_child(_lista)
	var det_p := PanelContainer.new()
	det_p.add_theme_stylebox_override("panel", UIKit.estilo(Color("0b1a30"), Color("2f78b8"), 14, 3))
	det_p.position = area.position + Vector2(320, 0)
	det_p.size = Vector2(area.size.x - 320, area.size.y)
	add_child(det_p)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	det_p.add_child(sc)
	_det = UIKit.vbox(8)
	_det.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_det)
	_montar_lista()
	if foco == "" and not _ids.is_empty():
		foco = _ids[0]
	_habs_reveladas = not so_ficha
	_mostrar(foco)


func _exit_tree() -> void:
	Game.fechar_modal()


func _montar_lista() -> void:
	_ids.clear()
	for e in Game.equipe:
		_ids.append(e["id"])
	for id in Game.faunpedia.keys():
		if not _ids.has(id):
			_ids.append(id)
	var na_equipe := Game.equipe.size()
	if na_equipe > 0:
		_lista.add_child(UIKit.label("EQUIPE", 14, UIKit.DOURADO))
		_lista.add_child(_grade(_ids.slice(0, na_equipe)))
	if _ids.size() > na_equipe:
		_lista.add_child(UIKit.label("AVISTADOS", 14, UIKit.DOURADO))
		_lista.add_child(_grade(_ids.slice(na_equipe)))
	if not Game.registros.is_empty():
		_lista.add_child(UIKit.label("REGISTROS", 14, UIKit.DOURADO))
		for r in Game.registros:
			var b := UIKit.botao(r["titulo"], 16, Vector2(260, 44))
			b.pressed.connect(_mostrar_registro.bind(r))
			_lista.add_child(b)
	if _ids.is_empty() and Game.registros.is_empty():
		_lista.add_child(UIKit.label("Nenhum registro ainda.", 16, UIKit.TEXTO_SUAVE))


func _grade(lista: Array) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	for id in lista:
		g.add_child(_item(id))
	return g


func _item(id: String) -> Control:
	var d: Dictionary = GameData.faun(id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(128, 128)
	b.name = "item_" + id
	b.tooltip_text = d["nome"]
	b.focus_mode = Control.FOCUS_NONE
	var cor: Color = GameData.elemento(d["elemento"])["cor"]
	b.add_theme_stylebox_override("normal", UIKit.estilo(cor.darkened(0.6), Color("3a5f8f"), 10, 3))
	b.add_theme_stylebox_override("hover", UIKit.estilo(cor.darkened(0.5), UIKit.DOURADO, 10, 4))
	b.add_theme_stylebox_override("pressed", UIKit.estilo(cor.darkened(0.5), UIKit.DOURADO, 10, 4))
	var ic := UIKit.imagem(GameData.tex(d["arte"]), Vector2(116, 116))
	ic.position = Vector2(6, 6)
	b.add_child(ic)
	b.pressed.connect(func(): _habs_reveladas = true; _ver_carta = false; _mostrar(id))
	_botoes[id] = b
	return b


func _status_txt(id: String) -> String:
	var s: Dictionary = Game.faunpedia.get(id, {})
	var st: String = s.get("status", "")
	if s.get("bioma", "") != "":
		st += " · " + GameData.bioma(s["bioma"])["nome"]
	return st


func _mostrar(id: String) -> void:
	for ch in _det.get_children():
		ch.queue_free()
	if id == "" or not GameData.fauns.has(id):
		return
	foco = id
	var d: Dictionary = GameData.faun(id)
	var capturado: bool = (Game.faunpedia.get(id, {}).get("status", "") in ["Capturado", "Parceiro inicial"])
	var topo := UIKit.hbox(18)
	_det.add_child(topo)
	var ret := PanelContainer.new()
	ret.add_theme_stylebox_override("panel", UIKit.estilo(Color("13263f"), GameData.elemento(d["elemento"])["cor"], 14, 4))
	ret.mouse_filter = Control.MOUSE_FILTER_STOP
	ret.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ret.name = "Retrato"
	topo.add_child(ret)
	var tex_path: String = d["carta"] if (_ver_carta and capturado and d.get("carta", "") != "") else d["arte"]
	ret.add_child(UIKit.imagem(GameData.tex(tex_path), Vector2(260, 260 if not _ver_carta else 340)))
	UIKit.ignorar_filhos(ret)
	ret.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_habs_reveladas = true
			_mostrar(id))
	var info := UIKit.vbox(8)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(info)
	info.add_child(UIKit.label(d["nome"], 40, Color.WHITE))
	var lin := UIKit.hbox(10)
	info.add_child(lin)
	var st := UIKit.pilula(_status_txt(id))
	st.name = "Status"
	lin.add_child(st)
	info.add_child(UIKit.selo_elemento(d["elemento"], 34))
	var m: Dictionary = Game.membro(id)
	if not m.is_empty():
		# Faun da equipe: nível, forma, XP e vínculo; atributos já escalados pelo nível
		var nv: int = int(m.get("nivel", 6))
		lin.add_child(UIKit.pilula("Nv %d · %s" % [nv, Progressao.forma(nv)]))
		for k in ["vida", "ataque", "defesa"]:
			info.add_child(UIKit.stat_linha(k, Progressao.atributo(int(d[k]), nv), 320, 22))
		var prox := Progressao.xp_para_subir(nv)
		var bx := ProgressBar.new()
		bx.custom_minimum_size = Vector2(320, 14)
		bx.show_percentage = false
		bx.max_value = prox
		bx.value = float(m.get("xp", 0.0))
		var fx := StyleBoxFlat.new()
		fx.bg_color = Color("3fb6e8")
		fx.set_corner_radius_all(6)
		bx.add_theme_stylebox_override("fill", fx)
		var hx := UIKit.hbox(10)
		hx.add_child(UIKit.label("XP", 16, Color("7fe0ff")))
		hx.add_child(bx)
		hx.add_child(UIKit.label("%d/%d" % [int(m.get("xp", 0.0)), prox], 15, UIKit.TEXTO_SUAVE))
		info.add_child(hx)
		info.add_child(UIKit.rich("[color=#c9a7ff]Carga do especial[/color] [b]%d[/b]   [color=#9fe39b]Vínculo[/color] [b]%s[/b]%s" % [d["carga"], String.num(float(m.get("vinculo", 0.0)), 1), "   [color=#8a9bbb][font_size=13](anda com você: +10%)[/font_size][/color]" if Game.equipe[0]["id"] == id else ""], 17))
	else:
		for k in ["vida", "ataque", "defesa"]:
			info.add_child(UIKit.stat_linha(k, d[k], 320, 22))
		info.add_child(UIKit.rich("[color=#c9a7ff]Carga do especial[/color] [b]%d[/b]   [color=#8a9bbb][font_size=13]Atributos da ficha (nível 6) · forma Bebê[/font_size][/color]" % d["carga"], 17))
	var desc := UIKit.label(d.get("descricao", ""), 16, UIKit.TEXTO)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(500, 0)
	_det.add_child(desc)
	if capturado and d.get("carta", "") != "":
		var bc := UIKit.botao("Ver ilustração" if _ver_carta else "Ver carta", 15, Vector2(170, 36))
		bc.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		bc.pressed.connect(func(): _ver_carta = not _ver_carta; _mostrar(id))
		_det.add_child(bc)
	for k in _botoes:
		var sel: bool = k == id
		var cor: Color = GameData.elemento(GameData.faun(k)["elemento"])["cor"]
		_botoes[k].add_theme_stylebox_override("normal", UIKit.estilo(cor.darkened(0.6), UIKit.DOURADO if sel else Color("3a5f8f"), 10, 5 if sel else 3))

	var e: Dictionary = d["especial"]
	_det.add_child(UIKit.rich("[color=#c9a7ff]Especial carregado · carga %d[/color]\n[b]%s[/b]: %s" % [d["carga"], e["nome"], e["texto"]], 18))
	if e.get("leitura", "") != "":
		_det.add_child(UIKit.rich("[color=#8a9bbb][font_size=14]Leitura na demo: %s[/font_size][/color]" % e["leitura"], 14))
	if d.has("habilidades"):
		if _habs_reveladas:
			var hb := "[color=#f2c230]Três habilidades[/color]"
			if d.get("provisorio", false):
				hb += " [color=#8a9bbb][font_size=13](provisórias)[/font_size][/color]"
			_det.add_child(UIKit.rich(hb, 19))
			for h in d["habilidades"]:
				_det.add_child(UIKit.rich("• [b]%s[/b]: %s" % [h["nome"], h["texto"]], 17))
		else:
			var dica := UIKit.label("Toque no retrato de %s pra conhecer as três habilidades." % d["nome"], 18, UIKit.DOURADO)
			dica.name = "DicaRetrato"
			_det.add_child(dica)
	if d.has("estagios"):
		_det.add_child(UIKit.rich("[color=#f2c230]Progressão[/color]", 19))
		var hs := UIKit.hbox(14)
		_det.add_child(hs)
		for s in d["estagios"]:
			var p := UIKit.painel(Color("102038"), Color("2f4a72"), 2, 10)
			p.custom_minimum_size = Vector2(395, 0)
			hs.add_child(p)
			var v := UIKit.vbox(4)
			p.add_child(v)
			var hh := UIKit.hbox(8)
			v.add_child(hh)
			hh.add_child(UIKit.imagem(GameData.tex(s["arte"]), Vector2(110, 110)))
			var vv := UIKit.vbox(2)
			hh.add_child(vv)
			vv.add_child(UIKit.label("%s %s" % [d["nome"], s["estagio"]], 18, UIKit.MARFIM))
			var nv_asc: int = int(Progressao.cfg("ascensoes").get(s["estagio"], 0))
			if nv_asc > 0:
				vv.add_child(UIKit.label("Ascende no nível %d" % nv_asc, 14, UIKit.TEXTO_SUAVE))
			if s.has("vida"):
				vv.add_child(UIKit.label("Vida %d · Atq %d · Def %d · Carga %d" % [s["vida"], s["ataque"], s["defesa"], s["carga"]], 14))
			if s.has("especial"):
				var tx := UIKit.rich("[b]%s[/b]: %s" % [s["especial"], s["texto"]], 14)
				tx.custom_minimum_size = Vector2(370, 0)
				v.add_child(tx)
	if d.get("arte_provisoria", "") != "":
		_det.add_child(UIKit.label("Arte na demo: " + d["arte_provisoria"], 13, UIKit.TEXTO_SUAVE))


func _mostrar_registro(r: Dictionary) -> void:
	for ch in _det.get_children():
		ch.queue_free()
	_det.add_child(UIKit.label(r["titulo"], 32, UIKit.MARFIM))
	_det.add_child(UIKit.label(r.get("sub", ""), 18, Color("7fe8ff")))
	var h := UIKit.hbox(14)
	_det.add_child(h)
	h.add_child(UIKit.imagem(GameData.tex(r["imagem"]), Vector2(300, 300)))
	if r.has("fundo"):
		h.add_child(UIKit.imagem(GameData.tex(r["fundo"]), Vector2(480, 300), true))
	var tx := UIKit.label(r["texto"], 18)
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tx.custom_minimum_size = Vector2(800, 0)
	_det.add_child(tx)


func _fechar() -> void:
	if is_queued_for_deletion():
		return
	fechada.emit()
	queue_free()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("voltar") or e.is_action_pressed("faunpedia"):
		get_viewport().set_input_as_handled()
		_fechar()
