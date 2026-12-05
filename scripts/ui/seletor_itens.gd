class_name SeletorItens
extends CanvasLayer
## Faixa de escolha rápida (cartas, itens de batalha, tratamentos da maleta). Funciona com toque e mouse.
## Uso: var s := SeletorItens.abrir(pai, "Qual carta?", opcoes); var chave: String = await s.escolhido
## opcoes: [{chave, rotulo, sub, arte, ativo, fraco}]. Cancelar devolve "".

signal escolhido(chave: String)

var titulo := ""
var opcoes: Array = []
var lento := 1.0     # câmera lenta enquanto escolhe (batalha)
var _feito := false


static func abrir(pai: Node, p_titulo: String, p_opcoes: Array, p_lento := 1.0) -> SeletorItens:
	var s := SeletorItens.new()
	s.titulo = p_titulo
	s.opcoes = p_opcoes
	s.lento = p_lento
	pai.add_child(s)
	return s


func _ready() -> void:
	layer = 12
	name = "SeletorItens"
	if lento < 1.0:
		Engine.time_scale = lento
	var raiz := Control.new()
	raiz.theme = get_tree().root.theme
	raiz.size = Vector2(1280, 720)
	add_child(raiz)
	var veu := ColorRect.new()
	veu.color = Color(0, 0, 0, 0.35)
	veu.size = raiz.size
	veu.gui_input.connect(func(e): if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed): _fim(""))
	raiz.add_child(veu)
	var p := PanelContainer.new()
	var st := UIKit.painel_jogo(UIKit.DOURADO)
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.content_margin_top = 12
	st.content_margin_bottom = 14
	p.add_theme_stylebox_override("panel", st)
	raiz.add_child(p)
	var v := UIKit.vbox(10)
	p.add_child(v)
	var t := UIKit.label(titulo, 22, UIKit.MARFIM)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var h := UIKit.hbox(12)
	v.add_child(h)
	if opcoes.is_empty():
		v.add_child(UIKit.label("Nada disponível.", 18, UIKit.TEXTO_SUAVE))
	for o in opcoes:
		var b := Button.new()
		b.name = "Op_" + String(o["chave"])
		b.custom_minimum_size = Vector2(150, 176)
		b.focus_mode = Control.FOCUS_ALL
		b.disabled = not o.get("ativo", true)
		var cor := Color("ff8d8d") if o.get("fraco", false) else Color("3fb6e8")
		b.add_theme_stylebox_override("normal", UIKit.estilo(Color(0.04, 0.09, 0.18, 0.95), cor, 12, 3))
		b.add_theme_stylebox_override("hover", UIKit.estilo(Color(0.08, 0.18, 0.34, 0.98), UIKit.DOURADO, 12, 4))
		b.add_theme_stylebox_override("pressed", UIKit.estilo(Color(0.08, 0.18, 0.34, 0.98), UIKit.DOURADO, 12, 4))
		b.add_theme_stylebox_override("focus", UIKit.estilo(Color(0.08, 0.18, 0.34, 0.98), UIKit.DOURADO, 12, 4))
		var col := UIKit.vbox(2)
		col.position = Vector2(6, 6)
		col.custom_minimum_size = Vector2(138, 0)
		b.add_child(col)
		var arte: String = o.get("arte", "")
		if arte != "" and GameData.tex(arte):
			var im := UIKit.imagem(GameData.tex(arte), Vector2(138, 96))
			col.add_child(im)
		else:
			var vaz := Control.new()
			vaz.custom_minimum_size = Vector2(138, 96)
			col.add_child(vaz)
		var l := UIKit.label(String(o["rotulo"]), 16, Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(138, 0)
		col.add_child(l)
		var sl := UIKit.label(String(o.get("sub", "")), 13, Color("ff9a8a") if o.get("fraco", false) else Color("9fe39b"))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.custom_minimum_size = Vector2(138, 0)
		col.add_child(sl)
		UIKit.ignorar_filhos(b)
		b.pressed.connect(_fim.bind(String(o["chave"])))
		h.add_child(b)
	var canc := UIKit.botao("Cancelar", 16, Vector2(160, 40))
	canc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	canc.pressed.connect(_fim.bind(""))
	v.add_child(canc)
	p.reset_size()
	await get_tree().process_frame
	p.position = Vector2(640 - p.size.x / 2.0, 360 - p.size.y / 2.0 - 40)
	if h.get_child_count() > 0:
		(h.get_child(0) as Control).grab_focus()


func _fim(chave: String) -> void:
	if _feito:
		return
	_feito = true
	if lento < 1.0:
		Engine.time_scale = 1.0
	escolhido.emit(chave)
	queue_free()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("voltar"):
		get_viewport().set_input_as_handled()
		_fim("")
