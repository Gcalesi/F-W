class_name DialogueBox
extends Control
## Caixa de diálogo com retrato. Avançar (E, Enter, Espaço ou clique) revela a fala inteira
## antes de passar à próxima. Emite "terminou" ao final.

signal terminou
signal fala_mostrada(indice: int)

var falas: Array = []
var indice := -1
var _rot: Label
var _texto: RichTextLabel
var _retrato: TextureRect
var _moldura: PanelContainer
var _aba: PanelContainer
var _aba_dx := 150.0
var _dica: Label
var _revelando := false
var _acc := 0.0
var _vel := 60.0
var _extra: Control  # conteúdo opcional acima da caixa (ex.: licença)
var _idade := 0.0


static func falar(linhas: Array) -> DialogueBox:
	var d := DialogueBox.new()
	d.falas = linhas
	Game.camada_ui().add_child(d)
	return d


func _ready() -> void:
	Game.abrir_modal()
	_vel = float(GameData.cfg("velocidade_texto", 60.0))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_moldura = PanelContainer.new()
	var est := UIKit.painel_jogo(UIKit.COR_AZUL)
	est.content_margin_top = 22
	_moldura.add_theme_stylebox_override("panel", est)
	_moldura.position = Vector2(110, 540)
	_moldura.size = Vector2(1060, 160)
	add_child(_moldura)
	var h := UIKit.hbox(16)
	_moldura.add_child(h)
	_retrato = UIKit.imagem(null, Vector2(136, 136))
	h.add_child(_retrato)
	var v := UIKit.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_rot = UIKit.label("", 20, UIKit.DOURADO)
	_aba = UIKit.aba("", 20)
	_rot = _aba.get_child(0)
	add_child(_aba)
	_texto = UIKit.rich("", 21)
	_texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texto.custom_minimum_size = Vector2(840, 0)
	v.add_child(_texto)
	UIKit.ignorar_filhos(_moldura)
	_moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dica = UIKit.label("Toque ▸" if Game.toque() else "E / Enter ▸", 14, UIKit.TEXTO_SUAVE)
	_dica.position = Vector2(1080, 676)
	add_child(_dica)
	_proxima()


func _exit_tree() -> void:
	Game.fechar_modal()


func definir_extra(c: Control) -> void:
	if _extra:
		_extra.queue_free()
	_extra = c
	if c:
		add_child(c)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIKit.ignorar_filhos(c)


func _proxima() -> void:
	indice += 1
	if indice >= falas.size():
		terminou.emit()
		queue_free()
		return
	var f: Dictionary = falas[indice]
	var quem: String = f.get("quem", "narrador")
	_rot.text = _nome(quem)
	_aba.visible = _rot.text != ""
	_aba.reset_size()
	_aba_dx = 150.0 if _tex(quem) else 30.0
	_retrato.texture = _tex(quem)
	_retrato.visible = _retrato.texture != null
	_texto.text = f["texto"]
	_texto.visible_characters = 0
	_revelando = true
	_acc = 0.0
	fala_mostrada.emit(indice)


## Falantes extras (NPCs): quem -> {"nome": ..., "retrato": caminho}
static var extras := {}


func _nome(quem: String) -> String:
	if extras.has(quem):
		return extras[quem]["nome"]
	match quem:
		"felps": return "Dr. Felps"
		"faunpedia": return "Faunpedia"
		"explorador": return Game.explorador().get("nome", "")
		"parceiro": return Game.nome_inicial()
		"narrador": return ""
	return GameData.faun(quem).get("nome", quem)


func _tex(quem: String) -> Texture2D:
	if extras.has(quem):
		return GameData.tex(extras[quem]["retrato"])
	match quem:
		"felps": return GameData.tex("res://assets/personagens/felps_retrato.png")
		"faunpedia": return GameData.tex("res://assets/personagens/faunpedia.png")
		"explorador": return GameData.tex(Game.explorador().get("retrato", ""))
		"parceiro": return GameData.tex(GameData.faun(Game.inicial_id).get("arte", ""))
		"narrador": return null
	return GameData.tex(GameData.faun(quem).get("arte", ""))


func _process(dt: float) -> void:
	_idade += dt
	_aba.position = _moldura.position + Vector2(_aba_dx, -22)
	if _revelando:
		_acc += dt * _vel
		_texto.visible_characters = int(_acc)
		if _texto.visible_characters >= _texto.get_total_character_count():
			_texto.visible_characters = -1
			_revelando = false
	_dica.modulate.a = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 250.0) if not _revelando else 0.0


func avancar() -> void:
	if _idade < 0.15:
		return
	if _revelando:
		_texto.visible_characters = -1
		_revelando = false
	else:
		_proxima()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("interagir") or e.is_action_pressed("confirmar") or e.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		avancar()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		avancar()
