extends Control
## Nova aventura: escolher Gah, Jux ou Luke (nome e retrato), com confirmação.

var ids: Array = []
var foco := 0
var _cartoes: Array = []
var _confirmando := false


func _ready() -> void:
	ids = GameData.exploradores["ordem"]
	var bg := UIKit.imagem(GameData.tex("res://assets/lab/laboratorio.jpg"), Vector2(1280, 720), true)
	bg.modulate = Color(0.35, 0.4, 0.55)
	add_child(bg)
	var area := UIKit.tela(self, "Escolha seu explorador", Rect2(60, 60, 1160, 600), UIKit.COR_AZUL, func(): Game.ir("menu"))
	for i in ids.size():
		var ex: Dictionary = GameData.exploradores[ids[i]]
		var card := PanelContainer.new()
		card.position = area.position + Vector2(20 + i * 375, 10)
		card.custom_minimum_size = Vector2(340, 420)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(card)
		var v := UIKit.vbox(0)
		card.add_child(v)
		# retrato de meio corpo recortado da arte inteira
		var arte: Texture2D = GameData.tex(ex["arte"])
		var at := AtlasTexture.new()
		at.atlas = arte
		var hh := arte.get_height() * 0.46
		at.region = Rect2(0, 0, arte.get_width(), hh)
		var img := UIKit.imagem(at, Vector2(316, 340), true)
		v.add_child(img)
		var n := UIKit.label(ex["nome"], 36, Color.WHITE)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(n)
		card.mouse_entered.connect(_focar.bind(i))
		card.gui_input.connect(_clique.bind(i))
		UIKit.ignorar_filhos(card)
		_cartoes.append(card)
	var conf := UIKit.botao("Confirmar", 28, Vector2(320, 62))
	conf.name = "Confirmar"
	conf.position = Vector2(480, 572)
	conf.pressed.connect(_confirmar)
	conf.focus_mode = Control.FOCUS_NONE
	add_child(conf)
	_focar(0)


func _focar(i: int) -> void:
	foco = i
	for j in _cartoes.size():
		var c: PanelContainer = _cartoes[j]
		var sel := j == i
		c.add_theme_stylebox_override("panel", UIKit.estilo(Color("16325a") if sel else Color("102440"), UIKit.DOURADO if sel else Color("2f5d8f"), 12, 5 if sel else 3))
		c.pivot_offset = c.size / 2
		c.scale = Vector2(1.03, 1.03) if sel else Vector2.ONE


func _clique(e: InputEvent, i: int) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if i == foco:
			_confirmar()
		else:
			_focar(i)


func _confirmar() -> void:
	if _confirmando or Game.bloqueado():
		return
	_confirmando = true
	Game.explorador_id = ids[foco]
	Game.ir("lab")


func _unhandled_input(e: InputEvent) -> void:
	if Game.bloqueado():
		return
	if e.is_action_pressed("mover_esq") or e.is_action_pressed("ui_left"):
		_focar((foco + ids.size() - 1) % ids.size())
	elif e.is_action_pressed("mover_dir") or e.is_action_pressed("ui_right"):
		_focar((foco + 1) % ids.size())
	elif e.is_action_pressed("confirmar") or e.is_action_pressed("interagir"):
		_confirmar()
	elif e.is_action_pressed("voltar"):
		Game.ir("menu")
