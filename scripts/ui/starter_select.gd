class_name StarterSelect
extends Control
## "Escolha seu parceiro": seis iniciais em duas fileiras de três. Focar amplia a ficha
## no painel (elemento, números, três habilidades e especial). Escolher é um comando
## distinto (Enter ou botão), seguido de confirmação. Voltar preserva o foco.

signal escolhido(id: String)
signal cancelado

const ORDEM := ["hanabum", "ponchetos", "bullmor", "forjagro", "piglek", "cotilim"]
var foco := 0
var _cartas: Array = []
var _det: VBoxContainer
var _btn: Button
var _confirmando := false


func _ready() -> void:
	Game.abrir_modal()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UIKit.veu(0.6))
	var area := UIKit.tela(self, "Escolha seu parceiro", Rect2(20, 22, 1240, 676), UIKit.COR_LARANJA, func(): cancelado.emit(); queue_free())
	for i in ORDEM.size():
		var d: Dictionary = GameData.faun(ORDEM[i])
		var el: Dictionary = GameData.elemento(d["elemento"])
		var c := PanelContainer.new()
		c.position = area.position + Vector2(10 + (i % 3) * 196, 6 + (i / 3) * 290)
		c.custom_minimum_size = Vector2(182, 270)
		c.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(c)
		var v := UIKit.vbox(4)
		c.add_child(v)
		var topo := PanelContainer.new()
		var st := UIKit.estilo(Color("0b1a30"), el["cor"], 6, 2)
		st.content_margin_top = 2
		st.content_margin_bottom = 2
		st.content_margin_left = 6
		topo.add_theme_stylebox_override("panel", st)
		v.add_child(topo)
		var th := UIKit.hbox(6)
		topo.add_child(th)
		th.add_child(UIKit.imagem(GameData.tex(el["icone"]), Vector2(22, 22)))
		th.add_child(UIKit.label(d["nome"].to_upper(), 16, Color.WHITE))
		var fundo := PanelContainer.new()
		var sf := UIKit.estilo((el["cor"] as Color).darkened(0.55), (el["cor"] as Color).darkened(0.2), 8, 0)
		sf.set_content_margin_all(4)
		fundo.add_theme_stylebox_override("panel", sf)
		v.add_child(fundo)
		fundo.add_child(UIKit.imagem(GameData.tex(d["arte"]), Vector2(160, 160)))
		var s := UIKit.hbox(4)
		s.alignment = BoxContainer.ALIGNMENT_CENTER
		for k in ["vida", "ataque", "defesa"]:
			s.add_child(UIKit.imagem(GameData.tex("res://assets/elementos/stat_%s.png" % k), Vector2(22, 22)))
			s.add_child(UIKit.label("%d  " % d[k], 17, Color.WHITE))
		v.add_child(s)
		c.mouse_entered.connect(_focar.bind(i))
		c.gui_input.connect(_clique.bind(i))
		UIKit.ignorar_filhos(c)
		_cartas.append(c)
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", UIKit.estilo(Color("0b1a30"), Color("2f78b8"), 14, 3))
	painel.position = area.position + Vector2(612, 0)
	painel.custom_minimum_size = Vector2(588, 590)
	add_child(painel)
	_det = UIKit.vbox(8)
	painel.add_child(_det)
	var dica := UIKit.label("Toque numa carta para comparar · “Escolher” confirma" if Game.toque() else "Setas ou mouse para comparar · Enter / “Escolher” confirma · Esc volta", 14, UIKit.TEXTO_SUAVE)
	dica.position = Vector2(60, 694)
	add_child(dica)
	_focar(0)


func _exit_tree() -> void:
	Game.fechar_modal()


func _focar(i: int) -> void:
	foco = i
	for j in _cartas.size():
		var sel := j == i
		var cor: Color = GameData.elemento(GameData.faun(ORDEM[j])["elemento"])["cor"]
		_cartas[j].add_theme_stylebox_override("panel", UIKit.estilo(Color("16325a") if sel else Color("102440"), UIKit.DOURADO if sel else cor.darkened(0.35), 10, 5 if sel else 2))
	for ch in _det.get_children():
		ch.queue_free()
	var id: String = ORDEM[i]
	var d: Dictionary = GameData.faun(id)
	var n := UIKit.label(d["nome"], 40, Color.WHITE)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_det.add_child(n)
	var topo := UIKit.hbox(14)
	_det.add_child(topo)
	topo.add_child(UIKit.imagem(GameData.tex(d["arte"]), Vector2(200, 190)))
	var info := UIKit.vbox(6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(info)
	info.add_child(UIKit.selo_elemento(d["elemento"], 34))
	for k in ["vida", "ataque", "defesa"]:
		info.add_child(UIKit.stat_linha(k, d[k], 300, 20))
	var hb := "[color=#f2c230]Habilidades[/color]"
	if d.get("provisorio", false):
		hb += " [color=#8a9bbb][font_size=13](provisórias)[/font_size][/color]"
	_det.add_child(UIKit.rich(hb, 18))
	for h in d["habilidades"]:
		_det.add_child(UIKit.rich("• [b]%s[/b]: %s" % [h["nome"], h["texto"]], 15))
	var e: Dictionary = d["especial"]
	_det.add_child(UIKit.rich("[color=#c9a7ff]Especial (carga %d)[/color]  [b]%s[/b]: %s" % [d["carga"], e["nome"], e["texto"]], 15))
	_btn = UIKit.botao("Escolher %s" % d["nome"], 24, Vector2(330, 56))
	_btn.pressed.connect(_confirmar)
	_btn.focus_mode = Control.FOCUS_NONE
	var hb2 := UIKit.hbox(0)
	hb2.alignment = BoxContainer.ALIGNMENT_CENTER
	hb2.add_child(_btn)
	_det.add_child(hb2)


func _clique(e: InputEvent, i: int) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_focar(i)  # clicar só foca; escolher é um comando distinto


func _confirmar() -> void:
	if _confirmando:
		return
	_confirmando = true
	var id: String = ORDEM[foco]
	escolhido.emit(id)
	queue_free()


func _unhandled_input(e: InputEvent) -> void:
	if _confirmando:
		return
	var f := foco
	if e.is_action_pressed("mover_esq"):
		f = foco - 1 if foco % 3 > 0 else foco + 2
	elif e.is_action_pressed("mover_dir"):
		f = foco + 1 if foco % 3 < 2 else foco - 2
	elif e.is_action_pressed("mover_cima") or e.is_action_pressed("mover_baixo"):
		f = (foco + 3) % 6
	elif e.is_action_pressed("confirmar"):
		get_viewport().set_input_as_handled()
		_confirmar()
		return
	elif e.is_action_pressed("voltar"):
		get_viewport().set_input_as_handled()
		cancelado.emit()
		queue_free()
		return
	else:
		return
	get_viewport().set_input_as_handled()
	_focar(f)
