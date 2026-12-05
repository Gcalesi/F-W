class_name TouchControls
extends CanvasLayer
## Controles de toque para celular: joystick virtual (esquerda), botão de interação (direita)
## e atalhos de Faunpedia e menu. Usam as mesmas ações do teclado.

const RAIO_BASE := 95.0
const RAIO_PINO := 42.0

var _centro := Vector2(150, 580)
var _vetor := Vector2.ZERO
var _dedo := -1
var _joy: Control
var _btn_e: Button
var _btn_fp: Button
var _btn_menu: Button
var _btn_c: Button
var em_batalha := false  # na luta, o lado direito é do HUD de batalha


func _ready() -> void:
	layer = 6
	var raiz := Control.new()
	raiz.theme = get_tree().root.theme
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.size = Vector2(1280, 720)
	add_child(raiz)
	_joy = Control.new()
	_joy.position = Vector2.ZERO
	_joy.size = Vector2(1280, 720)
	_joy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy.draw.connect(_desenhar)
	raiz.add_child(_joy)
	_btn_e = Button.new()
	_btn_e.custom_minimum_size = Vector2(300, 76)
	_btn_e.size = Vector2(300, 76)
	_btn_e.position = Vector2(962, 612)
	_btn_e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_e.name = "BotaoInteragir"
	_btn_e.focus_mode = Control.FOCUS_NONE
	_btn_e.add_theme_font_size_override("font_size", 20)
	_btn_e.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var n := UIKit.estilo(Color(0.04, 0.1, 0.2, 0.92), Color("3fb6e8"), 38, 4)
	n.content_margin_left = 66
	var hv := UIKit.estilo(Color(0.08, 0.18, 0.34, 0.96), UIKit.DOURADO, 38, 4)
	hv.content_margin_left = 66
	_btn_e.add_theme_stylebox_override("normal", n)
	_btn_e.add_theme_stylebox_override("hover", hv)
	_btn_e.add_theme_stylebox_override("pressed", hv)
	_btn_e.add_theme_stylebox_override("disabled", n)
	_btn_e.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_btn_e.add_theme_color_override("font_color", Color.WHITE)
	_btn_e.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.6))
	var lupa := Control.new()
	lupa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lupa.position = Vector2(14, 14)
	lupa.size = Vector2(48, 48)
	lupa.draw.connect(func(): UIKit.desenhar_icone(lupa, "lupa", Vector2(24, 24), 1.3))
	_btn_e.add_child(lupa)
	_btn_e.pressed.connect(_enviar.bind("interagir"))
	raiz.add_child(_btn_e)
	# Cartinha Faun: lançamento à distância no Faun mais perto
	_btn_c = Button.new()
	_btn_c.name = "BotaoCarta"
	_btn_c.custom_minimum_size = Vector2(96, 96)
	_btn_c.size = Vector2(96, 96)
	_btn_c.position = Vector2(1166, 500)
	_btn_c.focus_mode = Control.FOCUS_NONE
	var nc := UIKit.estilo(Color(0.04, 0.1, 0.2, 0.92), UIKit.DOURADO, 48, 4)
	_btn_c.add_theme_stylebox_override("normal", nc)
	_btn_c.add_theme_stylebox_override("hover", nc)
	_btn_c.add_theme_stylebox_override("pressed", UIKit.estilo(Color(0.12, 0.2, 0.34, 0.96), UIKit.DOURADO, 48, 4))
	_btn_c.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var ic := TextureRect.new()
	ic.texture = GameData.tex("res://assets/itens/carta_azul.png")
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = Vector2(20, 12)
	ic.size = Vector2(56, 62)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn_c.add_child(ic)
	var lc := UIKit.label("Carta", 14, Color.WHITE, true)
	lc.position = Vector2(0, 72)
	lc.size = Vector2(96, 20)
	lc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn_c.add_child(lc)
	_btn_c.pressed.connect(_enviar.bind("lancar_carta"))
	raiz.add_child(_btn_c)
	definir_acao("")


func definir_acao(rotulo: String) -> void:
	_btn_e.disabled = rotulo == ""
	_btn_e.text = rotulo if rotulo != "" else "Interagir"
	_btn_e.modulate.a = 1.0 if rotulo != "" else 0.45


func _process(_dt: float) -> void:
	var livre := not Game.bloqueado()
	visible = livre
	_btn_e.visible = not em_batalha
	_btn_c.visible = not em_batalha and Game.total_cartas() > 0
	if not livre and _dedo != -1:
		_soltar()


func _enviar(acao: String) -> void:
	var ev := InputEventAction.new()
	ev.action = acao
	ev.pressed = true
	Input.parse_input_event(ev)
	var ev2 := InputEventAction.new()
	ev2.action = acao
	ev2.pressed = false
	Input.parse_input_event(ev2)


func _input(e: InputEvent) -> void:
	if not visible:
		return
	var vp := get_viewport()
	if e is InputEventScreenTouch:
		var p: Vector2 = e.position  # coordenadas da tela (independem da câmera)
		if e.pressed and _dedo == -1 and p.x < 560 and p.y > 300:
			_dedo = e.index
			_centro = p
			_atualizar(p)
			vp.set_input_as_handled()
		elif not e.pressed and e.index == _dedo:
			_soltar()
			vp.set_input_as_handled()
	elif e is InputEventScreenDrag and e.index == _dedo:
		_atualizar(e.position)
		vp.set_input_as_handled()


func _atualizar(p: Vector2) -> void:
	var d := p - _centro
	if d.length() > RAIO_BASE:
		d = d.normalized() * RAIO_BASE
	_vetor = d / RAIO_BASE
	_aplicar("mover_dir", maxf(0.0, _vetor.x))
	_aplicar("mover_esq", maxf(0.0, -_vetor.x))
	_aplicar("mover_baixo", maxf(0.0, _vetor.y))
	_aplicar("mover_cima", maxf(0.0, -_vetor.y))
	_joy.queue_redraw()


func _aplicar(acao: String, forca: float) -> void:
	if forca > 0.15:
		Input.action_press(acao, minf(1.0, forca * 1.2))
	else:
		Input.action_release(acao)


func _soltar() -> void:
	_dedo = -1
	_vetor = Vector2.ZERO
	for a in ["mover_dir", "mover_esq", "mover_cima", "mover_baixo"]:
		Input.action_release(a)
	_centro = Vector2(150, 580)
	_joy.queue_redraw()


func _desenhar() -> void:
	_joy.draw_circle(_centro, RAIO_BASE, Color(0.05, 0.1, 0.2, 0.45))
	_joy.draw_arc(_centro, RAIO_BASE, 0, TAU, 48, Color(0.95, 0.76, 0.19, 0.7), 3.0)
	for k in 4:
		var a := TAU * k / 4.0
		var d := Vector2(cos(a), sin(a))
		var ponta := _centro + d * (RAIO_BASE - 10)
		var lado := Vector2(-d.y, d.x) * 9
		_joy.draw_colored_polygon(PackedVector2Array([ponta, ponta - d * 12 + lado, ponta - d * 12 - lado]), Color(1, 1, 1, 0.75))
	_joy.draw_circle(_centro + _vetor * RAIO_BASE, RAIO_PINO, Color(0.92, 0.94, 0.98, 0.85))
