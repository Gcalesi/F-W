class_name MenuAproximacao
extends CanvasLayer
## Menu ao se aproximar de um Faun selvagem: carinho, petisco, fruta, presente, lançar carta ou lutar.
## O ganho de vínculo depende da personalidade (hostis são mais difíceis de agradar e podem atacar).
## Com vínculo 100, a carta recruta o Faun (rota da amizade).

var w
var s: Dictionary
var _barra: ColorRect
var _txt_vinc: Label
var _msg: RichTextLabel
var _botoes := {}
var _rng := RandomNumberGenerator.new()


static func abrir(p_w, p_s: Dictionary) -> MenuAproximacao:
	var m := MenuAproximacao.new()
	m.w = p_w
	m.s = p_s
	p_w.add_child(m)
	return m


func _ready() -> void:
	layer = 9
	_rng.randomize()
	Game.abrir_modal()
	s["parado"] = true
	var a: Actor = s["a"]
	a.olhar(w.jogador.position.x - a.position.x)
	var dcfg: Dictionary = GameData.cfg("demo", {})
	var ds: Dictionary = GameData.faun(s["id"])
	var inf := SelvagensMapa.info_pers(s["pers"])
	var raiz := Control.new()
	raiz.theme = get_tree().root.theme
	raiz.size = Vector2(1280, 720)
	add_child(raiz)
	var painel := PanelContainer.new()
	var st := UIKit.painel_jogo(Color("ff8fc8"))
	st.content_margin_left = 22
	st.content_margin_right = 22
	st.content_margin_top = 14
	st.content_margin_bottom = 16
	painel.add_theme_stylebox_override("panel", st)
	painel.position = Vector2(780, 150)
	painel.custom_minimum_size = Vector2(460, 0)
	raiz.add_child(painel)
	var v := UIKit.vbox(10)
	painel.add_child(v)
	var topo := UIKit.hbox(14)
	v.add_child(topo)
	var img := TextureRect.new()
	img.texture = GameData.tex(ds["arte"])
	img.custom_minimum_size = Vector2(110, 96)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	topo.add_child(img)
	var col := UIKit.vbox(4)
	topo.add_child(col)
	col.add_child(UIKit.label("%s  Nv %d" % [ds["nome"], int(s["nivel"])], 24, Color.WHITE))
	col.add_child(UIKit.label(inf["nome"], 18, Color(inf["cor"])))
	_txt_vinc = UIKit.label("", 16, Color("ffb3dc"))
	col.add_child(_txt_vinc)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.5)
	fundo.custom_minimum_size = Vector2(230, 12)
	col.add_child(fundo)
	_barra = ColorRect.new()
	_barra.color = Color("ff8fc8")
	_barra.position = Vector2(2, 2)
	_barra.size = Vector2(0, 8)
	fundo.add_child(_barra)
	_msg = UIKit.rich("", 17)
	_msg.custom_minimum_size = Vector2(416, 48)
	v.add_child(_msg)
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 8)
	v.add_child(grade)
	for d in [["carinho", "Carinho"], ["petisco", "Petisco"], ["fruta", "Fruta"], ["presente", "Presente"], ["carta", "Lançar carta"], ["lutar", "Lutar"]]:
		var b := UIKit.botao(d[1], 18, Vector2(204, 48))
		b.pressed.connect(_acao.bind(d[0]))
		grade.add_child(b)
		_botoes[d[0]] = b
	var sair := UIKit.botao("Sair", 16, Vector2(418, 38))
	sair.pressed.connect(_fechar)
	v.add_child(sair)
	_botoes["carinho"].grab_focus()
	_msg.text = _dica_pers()
	_atualizar()


func _dica_pers() -> String:
	match s["pers"]:
		"hostil":
			return "[color=#ff9a8a]Rosna para você. Agradar um Faun hostil é difícil e ele pode atacar.[/color]"
		"arisco":
			return "[color=#ffd27a]Desconfiado. Vai devagar.[/color]"
		"curioso":
			return "[color=#8fd0ff]Curioso, chega perto para cheirar sua mochila.[/color]"
	return "[color=#9fe39b]Tranquilo, nem liga muito para você.[/color]"


func _atualizar() -> void:
	var vinc: float = s["vinculo"]
	_barra.size.x = 226.0 * clampf(vinc / 100.0, 0, 1)
	_txt_vinc.text = "Vínculo %d/100" % int(vinc)
	for k in ["petisco", "fruta", "presente"]:
		var n := int(Game.itens.get(k, 0))
		_botoes[k].text = "%s (%d)" % [k.capitalize(), n]
		_botoes[k].disabled = n <= 0
	_botoes["carinho"].disabled = s["carinho_cd"] > 0.0
	var nc := int(Game.itens.get("carta", 0))
	_botoes["carta"].text = "Lançar carta (%d)" % nc
	_botoes["carta"].disabled = nc <= 0
	_botoes["carta"].modulate = Color(1.3, 1.2, 0.7) if vinc >= 100.0 else Color.WHITE


func _process(_dt: float) -> void:
	if is_instance_valid(_botoes.get("carinho")):
		_botoes["carinho"].disabled = s["carinho_cd"] > 0.0


func _acao(tipo: String) -> void:
	var dcfg: Dictionary = GameData.cfg("demo", {})
	var inf := SelvagensMapa.info_pers(s["pers"])
	var a: Actor = s["a"]
	match tipo:
		"lutar":
			_fechar()
			w.iniciar_batalha(a, s)
			return
		"carta":
			Game.itens["carta"] = int(Game.itens.get("carta", 0)) - 1
			if s["vinculo"] >= 100.0:
				_recrutar()
			else:
				_msg.text = "[color=#ffb3dc]A carta brilha, mas %s não aceita. Falta vínculo (%d/100).\nVença-o em combate para capturar, ou continue criando laços.[/color]" % [GameData.faun(s["id"])["nome"], int(s["vinculo"])]
			_atualizar()
			return
	if tipo != "carinho":
		Game.itens[tipo] = int(Game.itens.get(tipo, 0)) - 1
	else:
		s["carinho_cd"] = 2.5
	# hostis (e às vezes ariscos) podem se irritar e atacar
	var irrita: float = float(inf["irrita"]) * (1.0 - float(s["vinculo"]) / 120.0)
	if _rng.randf() < irrita:
		_msg.text = "[color=#ff7a6a]%s se irritou e ataca![/color]" % GameData.faun(s["id"])["nome"]
		a.pular()
		await get_tree().create_timer(0.8).timeout
		_fechar()
		w.iniciar_batalha(a, s)
		return
	var ganho := float(dcfg.get("ganho", {}).get(tipo, 10)) * float(inf["mult"])
	s["vinculo"] = minf(100.0, s["vinculo"] + ganho)
	a.pular()
	var frases := {"carinho": "Você faz carinho.", "petisco": "Ele aceita o petisco.", "fruta": "Ele adora a fruta!", "presente": "O presente o deixa radiante!"}
	_msg.text = "%s [color=#ffb3dc]Vínculo +%d[/color]%s" % [frases[tipo], int(ganho),
		"\n[color=#ffe27a]Vínculo máximo! Lance a carta para recrutá-lo.[/color]" if s["vinculo"] >= 100.0 else ""]
	_coracao(a)
	_atualizar()


func _coracao(a: Actor) -> void:
	var l := UIKit.label("♥", 40, Color("ff6fb0"), true)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	add_child(l)
	var p: Vector2 = w.projetar.call(a.position, 1.6) if w.projetar.is_valid() else Vector2(640, 300)
	l.position = p - Vector2(12, 40)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 50, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)


func _recrutar() -> void:
	var id: String = s["id"]
	var nome: String = GameData.faun(id)["nome"]
	Game.bioma_id = s["bioma"]
	Game.selvagem_nivel = int(s["nivel"])
	var primeira := not Game.missao_concluida
	var novo := Game.capturar(id, "vinculo")
	visible = false
	await CartaCaptura.revelar(self, id, nome, novo, GameData.bioma(s["bioma"]).get("nome", ""))
	if novo:
		Game.missoes["amizade"] = true
	w.selvagens.remover(s["a"])
	_fechar()
	if novo:
		w.aviso("%s veio por amizade, com vínculo máximo: ganha +%d%% de XP nas lutas." % [nome, int(Progressao.bonus_xp_vinculo(100.0) * 100)])
	else:
		w.aviso("Você já tem um %s na equipe." % nome)
	w.atualizar_missoes()


func _fechar() -> void:
	if is_queued_for_deletion():
		return
	s["parado"] = false
	Game.fechar_modal()
	queue_free()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("voltar"):
		_fechar()
		get_viewport().set_input_as_handled()
