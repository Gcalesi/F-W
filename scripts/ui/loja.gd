class_name Loja
extends Control
## Loja da Cidade Central: compra de itens com moedas (preços provisórios em config → itens_regras.loja).

var w
var _lista: VBoxContainer
var _moedas: Label


static func abrir(p_w) -> Loja:
	var l := Loja.new()
	l.w = p_w
	Game.camada_ui().add_child(l)
	return l


func _ready() -> void:
	Game.abrir_modal()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UIKit.veu(0.7))
	var area := UIKit.tela(self, "Loja da Cidade Central", Rect2(140, 40, 1000, 640), UIKit.COR_AMARELO, _fechar)
	var topo := UIKit.hbox(14)
	topo.position = area.position
	add_child(topo)
	topo.add_child(UIKit.label("Atendente: \"Cartinhas, petiscos e equipamentos pra expedição!\"", 18, UIKit.TEXTO))
	_moedas = UIKit.label("", 22, UIKit.DOURADO)
	topo.add_child(_moedas)
	var sc := ScrollContainer.new()
	sc.position = area.position + Vector2(0, 44)
	sc.size = area.size - Vector2(0, 44)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	_lista = UIKit.vbox(8)
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_lista)
	_montar()


func _montar() -> void:
	for c in _lista.get_children():
		c.queue_free()
	_moedas.text = "   Moedas: %d" % Game.moedas
	var precos: Dictionary = Game.regra("loja", {})
	var cat: Dictionary = GameData.cfg("itens", {})
	for k in precos:
		var it: Dictionary = cat.get(k, {})
		var p := UIKit.painel(Color("102038"), Color("2f4a72"), 2, 10)
		p.name = "Loja_" + k
		_lista.add_child(p)
		var h := UIKit.hbox(14)
		p.add_child(h)
		var arte: String = it.get("arte", "")
		h.add_child(UIKit.imagem(GameData.tex(arte), Vector2(64, 64)) if arte != "" else Control.new())
		var v := UIKit.vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(UIKit.label("%s   (tem %d)" % [it.get("nome", k), Game.qtd(k)], 19, Color.WHITE))
		var ds := UIKit.label(String(it.get("descricao", "")), 14, UIKit.TEXTO_SUAVE)
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.custom_minimum_size = Vector2(640, 0)
		v.add_child(ds)
		var b := UIKit.botao("%d moedas" % int(precos[k]), 17, Vector2(150, 44))
		b.name = "Comprar_" + k
		b.disabled = Game.moedas < int(precos[k])
		b.pressed.connect(comprar.bind(k))
		h.add_child(b)


func comprar(k: String) -> bool:
	var preco := int(Game.regra("loja", {}).get(k, 0))
	if Game.moedas < preco:
		return false
	Game.moedas -= preco
	Game.dar_item(k, 1)
	_montar()
	return true


func _fechar() -> void:
	if is_queued_for_deletion():
		return
	Game.fechar_modal()
	queue_free()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("voltar"):
		get_viewport().set_input_as_handled()
		_fechar()
