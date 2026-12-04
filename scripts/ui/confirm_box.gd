class_name ConfirmBox
extends Control
## Confirmação Sim/Não. Enter confirma, Esc cancela; setas trocam o foco.

signal respondeu(sim: bool)

var titulo := ""
var texto := ""
var imagem: Texture2D
var txt_sim := "Confirmar"
var txt_nao := "Voltar"
var _sim: Button
var _nao: Button
var _idade := 0.0
var cor := UIKit.COR_AZUL


static func perguntar(p_titulo: String, p_texto: String, p_img: Texture2D = null, p_sim := "Confirmar", p_nao := "Voltar", p_cor: Color = UIKit.COR_AZUL) -> ConfirmBox:
	var c := ConfirmBox.new()
	c.cor = p_cor
	c.titulo = p_titulo
	c.texto = p_texto
	c.imagem = p_img
	c.txt_sim = p_sim
	c.txt_nao = p_nao
	Game.camada_ui().add_child(c)
	return c


func _ready() -> void:
	Game.abrir_modal()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UIKit.veu(0.55))
	var p := PanelContainer.new()
	var st := UIKit.painel_jogo(cor)
	st.content_margin_top = 34
	st.content_margin_left = 26
	st.content_margin_right = 26
	p.add_theme_stylebox_override("panel", st)
	add_child(p)
	var v := UIKit.vbox(14)
	p.add_child(v)
	var t := UIKit.aba(titulo, 24, cor)  # título vai na aba colorida em cima da janela
	add_child(t)
	var bf := UIKit.botao_fechar()
	bf.pressed.connect(func(): _idade = 1.0; _responder(false))
	add_child(bf)
	if imagem:
		var img := UIKit.imagem(imagem, Vector2(420, 236), true)
		v.add_child(img)
	var l := UIKit.label(texto, 19)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(460, 0)
	v.add_child(l)
	var h := UIKit.hbox(16)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	_nao = UIKit.botao(txt_nao, 18, Vector2(170, 46))
	_sim = UIKit.botao(txt_sim, 18, Vector2(200, 46))
	h.add_child(_nao)
	h.add_child(_sim)
	_sim.pressed.connect(_responder.bind(true))
	_nao.pressed.connect(_responder.bind(false))
	await get_tree().process_frame
	p.position = (Vector2(1280, 720) - p.size) / 2.0
	t.position = p.position + Vector2(-8, -22)
	bf.position = p.position + Vector2(p.size.x - 22, -16)
	_sim.grab_focus()


func _process(dt: float) -> void:
	_idade += dt


func _exit_tree() -> void:
	Game.fechar_modal()


func _responder(sim: bool) -> void:
	if _idade < 0.15 or is_queued_for_deletion():
		return
	respondeu.emit(sim)
	queue_free()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("voltar"):
		get_viewport().set_input_as_handled()
		_responder(false)
	elif e.is_action_pressed("confirmar"):
		get_viewport().set_input_as_handled()
		var f := get_viewport().gui_get_focus_owner()
		_responder(f != _nao)
