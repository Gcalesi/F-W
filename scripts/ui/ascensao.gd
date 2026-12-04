class_name AscensaoFX
extends Control
## Cena de ascensão: "Parece que seu X vai ascender!" e a metamorfose da forma atual para a próxima
## (silhueta brilhante, as duas formas se alternando cada vez mais rápido, clarão e revelação).
## Uso: var a := AscensaoFX.tocar(id, forma_antes, forma_nova); await a.terminou

signal terminou

var id := ""
var forma_antes := ""
var forma_nova := ""
var _pular := false
var _pode_pular := false
var _texto: Label
var _antes: TextureRect
var _depois: TextureRect
var _raios: Control
var _ang := 0.0
var _cor: Color

const CENTRO := Vector2(640, 380)
const CAIXA := Vector2(420, 380)


static func arte_da_forma(fid: String, forma: String) -> String:
	var d: Dictionary = GameData.faun(fid)
	for s in d.get("estagios", []):
		if s["estagio"] == forma:
			return s["arte"]
	return d["arte"]


static func tocar(fid: String, p_antes: String, p_nova: String) -> AscensaoFX:
	var a := AscensaoFX.new()
	a.id = fid
	a.forma_antes = p_antes
	a.forma_nova = p_nova
	Game.camada_ui().add_child(a)
	return a


func _ready() -> void:
	Game.abrir_modal()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var d: Dictionary = GameData.faun(id)
	_cor = GameData.elemento(d["elemento"])["cor"]
	var veu := ColorRect.new()
	veu.color = Color(0.02, 0.03, 0.07, 0.0)
	veu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veu)
	_raios = Control.new()
	_raios.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raios.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raios.modulate.a = 0.0
	_raios.draw.connect(_desenhar_raios)
	add_child(_raios)
	_antes = _arte(arte_da_forma(id, forma_antes))
	_depois = _arte(arte_da_forma(id, forma_nova))
	_depois.visible = false
	_texto = UIKit.label("Parece que seu %s vai ascender!" % d["nome"], 34, Color.WHITE, true)
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.add_theme_constant_override("outline_size", 10)
	_texto.position = Vector2(0, 600)
	_texto.size = Vector2(1280, 60)
	_texto.modulate.a = 0.0
	add_child(_texto)
	_rodar(veu, d["nome"])


func _arte(caminho: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = GameData.tex(caminho)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size = CAIXA
	t.position = CENTRO - CAIXA / 2.0
	t.pivot_offset = CAIXA / 2.0
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/silhueta.gdshader")
	t.material = m
	add_child(t)
	return t


func _branco(v: float, t: TextureRect) -> void:
	(t.material as ShaderMaterial).set_shader_parameter("branco", v)


func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _rodar(veu: ColorRect, nome: String) -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(veu, "color:a", 0.88, 0.4)
	tw.tween_property(_texto, "modulate:a", 1.0, 0.4)
	_antes.scale = Vector2(0.9, 0.9)
	tw.tween_property(_antes, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	_pode_pular = true
	await _esperar_ou_toque(1.6)
	_pode_pular = false
	# a forma atual vira luz
	var tb := create_tween().set_parallel(true)
	tb.tween_method(_branco.bind(_antes), 0.0, 1.0, 0.7)
	tb.tween_property(_raios, "modulate:a", 0.6, 0.7)
	tb.tween_property(_texto, "modulate:a", 0.0, 0.4)
	await tb.finished
	_branco(1.0, _depois)
	# metamorfose: as duas silhuetas se alternam cada vez mais rápido
	var intervalo := 0.42
	var mostra_nova := false
	while intervalo > 0.045:
		mostra_nova = not mostra_nova
		_antes.visible = not mostra_nova
		_depois.visible = mostra_nova
		var alvo := _depois if mostra_nova else _antes
		alvo.scale = Vector2(1.08, 1.08)
		var tp := create_tween()
		tp.tween_property(alvo, "scale", Vector2.ONE, intervalo * 0.9)
		await _esperar(intervalo)
		intervalo *= 0.8
	_antes.visible = false
	_depois.visible = true
	# clarão
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.0)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	var tf := create_tween()
	tf.tween_property(flash, "color:a", 1.0, 0.12)
	tf.tween_property(flash, "color:a", 0.0, 0.7)
	_explosao()
	await _esperar(0.15)
	_raios.modulate.a = 1.0
	_depois.scale = Vector2(1.15, 1.15)
	var tr := create_tween().set_parallel(true)
	tr.tween_method(_branco.bind(_depois), 1.0, 0.0, 0.9)
	tr.tween_property(_depois, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tr.tween_property(_raios, "modulate:a", 0.45, 1.2)
	_texto.text = "%s ascendeu para a forma %s!" % [nome, forma_nova]
	_texto.add_theme_color_override("font_color", Color("ffd23f"))
	tr.tween_property(_texto, "modulate:a", 1.0, 0.5)
	await tr.finished
	_pode_pular = true
	await _esperar_ou_toque(2.2)
	var tsai := create_tween().set_parallel(true)
	tsai.tween_property(self, "modulate:a", 0.0, 0.5)
	await tsai.finished
	Game.fechar_modal()
	terminou.emit()
	queue_free()


func _esperar_ou_toque(max_t: float) -> void:
	_pular = false
	var t := 0.0
	while t < max_t and not _pular:
		await get_tree().process_frame
		t += get_process_delta_time()


func _gui_input(e: InputEvent) -> void:
	if _pode_pular and (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
		_pular = true


func _unhandled_input(e: InputEvent) -> void:
	if _pode_pular and (e.is_action_pressed("confirmar") or e.is_action_pressed("interagir")):
		_pular = true


func _process(dt: float) -> void:
	_ang += dt * 0.5
	_raios.queue_redraw()


func _desenhar_raios() -> void:
	var n := 14
	for i in n:
		var a := _ang + TAU * i / n
		var a1 := a - 0.07
		var a2 := a + 0.07
		var r := 900.0
		var pts := PackedVector2Array([CENTRO, CENTRO + Vector2(cos(a1), sin(a1)) * r, CENTRO + Vector2(cos(a2), sin(a2)) * r])
		var c := _cor.lightened(0.3)
		_raios.draw_polygon(pts, PackedColorArray([Color(c.r, c.g, c.b, 0.55), Color(c.r, c.g, c.b, 0.0), Color(c.r, c.g, c.b, 0.0)]))
	_raios.draw_circle(CENTRO, 150, Color(_cor.r, _cor.g, _cor.b, 0.18))


func _explosao() -> void:
	var p := CPUParticles2D.new()
	p.position = CENTRO
	p.amount = 70
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 1.4
	p.spread = 180.0
	p.initial_velocity_min = 220.0
	p.initial_velocity_max = 520.0
	p.gravity = Vector2(0, 160)
	p.damping_min = 80.0
	p.damping_max = 140.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 9.0
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(_cor.r, _cor.g, _cor.b, 0.0))
	p.color_ramp = g
	add_child(p)
	p.emitting = true
