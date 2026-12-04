class_name Actor
extends Node2D
## Personagem ou Faun no cenário a partir de uma ilustração fornecida.
## Proposta provisória de animação: pose única com balanço ao andar, respiração parada e pulinhos.
## Origem do nó = pés (para ordenação por profundidade).

var sprite: Sprite2D
var sombra: Polygon2D
var sombra_proj: Sprite2D   # sombra projetada da silhueta (luz de cima à esquerda)
var altura := 150.0
var escala_prof := 1.0
var andando := false
var olhando_esq := false
var espelhar_base := false  # se a arte original olha para a esquerda
var largura_max := INF     # limita criaturas compridas (proporção da altura)
var _t := 0.0
var _tag: Label
var _pulo := 0.0
var folha := false        # folha de animação 4x4 (linhas: frente, costas, esquerda, direita)
var dir_linha := 0
var _anim_t := 0.0
const CICLO := [1, 2, 3, 2]


static var _mat_volume: ShaderMaterial
static var _mat_volume_folha: ShaderMaterial


## Materiais compartilhados do "efeito 3D" (relevo e luz): um para pose única, outro para folha 4×4.
## Desligado: o Gah pediu as artes sem o efeito 3D (retorna null = desenho original).
static func material_volume(de_folha := false) -> ShaderMaterial:
	if not bool(GameData.cfg("efeito_volume", false)):
		return null
	if _mat_volume == null:
		_mat_volume = ShaderMaterial.new()
		_mat_volume.shader = load("res://shaders/volume.gdshader")
		_mat_volume_folha = ShaderMaterial.new()
		_mat_volume_folha.shader = _mat_volume.shader
		_mat_volume_folha.set_shader_parameter("quadros", Vector2(4, 4))
	return _mat_volume_folha if de_folha else _mat_volume


func setup(tex: Texture2D, p_altura: float) -> Actor:
	altura = p_altura
	sombra = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(Vector2(cos(a) * 0.36, sin(a) * 0.09))
	sombra.polygon = pts
	sombra.color = Color(0, 0, 0, 0.32)
	add_child(sombra)
	sombra_proj = Sprite2D.new()
	sombra_proj.texture = tex
	sombra_proj.centered = true
	sombra_proj.modulate = Color(0, 0, 0, 0.26)
	add_child(sombra_proj)
	sprite = Sprite2D.new()
	sprite.texture = tex
	sprite.centered = true
	sprite.material = material_volume()
	add_child(sprite)
	_aplicar_escala()
	return self


## Usa uma folha de animação 4x4 no lugar da pose única.
func setup_folha(tex: Texture2D, p_altura: float) -> Actor:
	folha = true
	setup(tex, p_altura)
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.material = material_volume(true)
	sombra_proj.hframes = 4
	sombra_proj.vframes = 4
	sprite.frame = 0
	_aplicar_escala()
	return self


func _alt_quadro() -> float:
	var h := sprite.texture.get_height() / (4.0 if folha else 1.0)
	if largura_max < INF and not folha:
		# se a arte for mais larga que o limite, reduz como se fosse mais alta
		var w := float(sprite.texture.get_width())
		var lim := largura_max / maxf(altura, 1.0)
		if w / h > lim:
			h = w / lim
	return h


func _aplicar_escala() -> void:
	if sprite == null or sprite.texture == null:
		return
	var s := altura * escala_prof / _alt_quadro()
	var espelho := -1.0 if (not folha and olhando_esq != espelhar_base) else 1.0
	sprite.scale = Vector2(s * espelho, s)
	sprite.offset = Vector2(0, -_alt_quadro() / 2.0 + (6.0 if folha else 0.0))
	var larg := sprite.texture.get_width() / (4.0 if folha else 1.0) * s * (0.55 if folha else 1.0)
	sombra.scale = Vector2(larg, larg)


func definir_prof(e: float) -> void:
	escala_prof = e
	_aplicar_escala()
	if _tag:
		_tag.position = Vector2(-100, -altura * escala_prof - 34)


func olhar(dx: float) -> void:
	if absf(dx) < 0.01:
		return
	olhando_esq = dx < 0
	if folha:
		dir_linha = 2 if dx < 0 else 3
	_aplicar_escala()


## Vira para a direção do movimento (4 direções na folha; espelho na pose única).
func direcao(v: Vector2) -> void:
	if v.length() < 0.01:
		return
	if not folha:
		olhar(v.x)
		return
	if absf(v.x) > absf(v.y) * 1.1:
		dir_linha = 3 if v.x > 0 else 2
	else:
		dir_linha = 0 if v.y > 0 else 1
	olhando_esq = v.x < 0


func etiqueta(texto: String, cor: Color = Color.WHITE) -> void:
	if _tag == null:
		_tag = UIKit.label("", 17, cor, true)
		_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tag.size = Vector2(200, 26)
		add_child(_tag)
	_tag.text = texto
	_tag.add_theme_color_override("font_color", cor)
	_tag.visible = texto != ""
	_tag.position = Vector2(-100, -altura * escala_prof - 34)


## Sombra no chão encolhe e clareia quando o corpo sobe (sensação de altura).
func _sombra_altura(y: float) -> void:
	var f := clampf(1.0 + y / (60.0 * maxf(escala_prof, 0.3)), 0.45, 1.0)
	sombra.modulate.a = f
	if sombra_proj:
		# silhueta deitada no chão, para baixo e à direita (oposto à luz), presa aos pés
		sombra_proj.frame = sprite.frame
		sombra_proj.offset = sprite.offset
		sombra_proj.scale = Vector2(sprite.scale.x, -absf(sprite.scale.y) * 0.32)
		sombra_proj.skew = -0.75
		sombra_proj.position = Vector2(0, -2)
		sombra_proj.modulate.a = 0.26 * f


func pular() -> void:
	_pulo = 1.0


func _process(dt: float) -> void:
	_t += dt
	if sprite == null:
		return
	if folha:
		var col := 0
		if andando:
			_anim_t += dt * 9.0
			col = CICLO[int(_anim_t) % 4]
		else:
			_anim_t = 0.0
		sprite.frame = dir_linha * 4 + col
		var yf := 0.0
		if _pulo > 0.0:
			_pulo = maxf(0.0, _pulo - dt * 2.5)
			yf -= sin((1.0 - _pulo) * PI) * 26.0 * escala_prof
		sprite.position.y = yf
		_sombra_altura(yf)
		var bf := altura * escala_prof / _alt_quadro()
		sprite.scale = Vector2(bf, bf)
		return
	var y := 0.0
	var rot := 0.0
	var sy := 1.0
	if andando:
		y = -absf(sin(_t * 11.0)) * 6.0 * escala_prof
		rot = sin(_t * 11.0) * 0.04
	else:
		sy = 1.0 + sin(_t * 2.2) * 0.012
	if _pulo > 0.0:
		_pulo = maxf(0.0, _pulo - dt * 2.5)
		y -= sin((1.0 - _pulo) * PI) * 26.0 * escala_prof
	sprite.position.y = y
	_sombra_altura(y)
	sprite.rotation = rot
	var base := altura * escala_prof / _alt_quadro()
	sprite.scale.y = base * sy
	sprite.scale.x = base * (-1.0 if (olhando_esq != espelhar_base) else 1.0) * (2.0 - sy)
