class_name UIKit
extends RefCounted
## Funções de construção de interface no estilo Faun World.
## Estilo dos painéis: cinza-grafite com borda e brilho (neon) da cor da tela, aba inclinada
## colorida com texto branco forte e contorno preto, botão vermelho redondo de fechar,
## espaços internos ("slots") escuros e botões verdes.

const AZUL_NOITE := Color("0d1a2e")
const AZUL_PAINEL := Color("13263f")
const DOURADO := Color("f2c230")
const MARFIM := Color("f4ecd8")
const TEXTO := Color("eef3ff")
const TEXTO_SUAVE := Color("a9b8d6")
const VERDE_BONUS := Color("7cf27a")
const VERMELHO := Color("ff6b5a")
const ROXO := Color("8b5cf6")
# cores das telas (abas e brilho da moldura), como no modelo de HUD
const COR_VERMELHO := Color("f0302d")
const COR_VERDE := Color("2fd24a")
const COR_AMARELO := Color("c4e21a")
const COR_AZUL := Color("1f8fe8")
const COR_LARANJA := Color("ffa514")
const GRAFITE := Color("303134")
const GRAFITE_ESCURO := Color("232427")
const BORDA_ESCURA := Color("151517")


## Converte os azuis-marinho antigos para grafite (mantém transparência e brilho relativo).
static func _neutro(c: Color) -> Color:
	if c.s > 0.18 and c.h > 0.5 and c.h < 0.72 and c.v < 0.5:
		var g := clampf(c.v * 0.9 + 0.1, 0.0, 1.0)
		return Color(g, g, g * 1.03, c.a)
	return c


## Bordas azuladas apagadas viram contorno escuro; bordas de destaque ganham brilho.
static func _borda(st: StyleBoxFlat, borda: Color) -> void:
	if borda.s > 0.15 and borda.h > 0.5 and borda.h < 0.72 and borda.v < 0.8 and borda.s < 0.85:
		st.border_color = BORDA_ESCURA
	else:
		st.border_color = borda
		if borda.s > 0.4 and borda.v > 0.55 and borda.a > 0.5:
			st.shadow_color = Color(borda.r, borda.g, borda.b, 0.45)
			st.shadow_size = 6


static func estilo(bg: Color = AZUL_PAINEL, borda: Color = Color("2f4a72"), raio: int = 10, bw: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = _neutro(bg)
	_borda(s, borda)
	s.set_border_width_all(bw)
	s.set_corner_radius_all(raio)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


## Painel em paralelogramo (estilo dos mockups de Faun World).
static func inclinado(bg: Color, borda: Color, bw: int = 3, inclinacao: float = 0.18) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = _neutro(bg)
	_borda(s, borda)
	s.set_border_width_all(bw)
	s.skew = Vector2(inclinacao, 0)
	s.set_corner_radius_all(3)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.anti_aliasing = true
	return s


## Aba de título inclinada e preenchida com a cor da tela (texto branco, forte, com contorno).
static func aba(texto: String, tam: int = 26, cor: Color = COR_AZUL) -> PanelContainer:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = cor
	st.border_color = Color(0, 0, 0, 0.9)
	st.set_border_width_all(3)
	st.skew = Vector2(0.3, 0)
	st.set_corner_radius_all(2)
	st.content_margin_left = 26
	st.content_margin_right = 34
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 4
	st.shadow_offset = Vector2(3, 3)
	st.anti_aliasing = true
	p.add_theme_stylebox_override("panel", st)
	var l := label(texto, tam, Color.WHITE, true)
	l.uppercase = true
	l.add_theme_constant_override("outline_size", 8)
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Moldura principal de uma janela: grafite com borda e brilho da cor da tela.
static func painel_jogo(cor: Color = COR_AZUL) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.19, 0.195, 0.205, 0.97)
	s.border_color = cor.lightened(0.15)
	s.set_border_width_all(3)
	s.set_corner_radius_all(6)
	s.skew = Vector2(0.04, 0)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 18
	s.content_margin_bottom = 16
	s.shadow_color = Color(cor.r, cor.g, cor.b, 0.55)
	s.shadow_size = 12
	s.anti_aliasing = true
	return s


## Botão redondo vermelho com X (fechar janela).
static func botao_fechar(tam: float = 38.0) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(tam, tam)
	b.size = Vector2(tam, tam)
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.draw.connect(func():
		var c := Vector2(tam, tam) / 2.0
		var hov := b.is_hovered()
		b.draw_circle(c + Vector2(1.5, 2), tam / 2.0, Color(0, 0, 0, 0.45))
		b.draw_circle(c, tam / 2.0, Color(0.08, 0.02, 0.02))
		b.draw_circle(c, tam / 2.0 - 3, Color("ff5a4a") if hov else Color("e8322a"))
		b.draw_circle(c + Vector2(-3, -4), tam / 2.0 - 10, Color(1, 1, 1, 0.12))
		var r := tam * 0.2
		b.draw_line(c + Vector2(-r, -r), c + Vector2(r, r), Color.WHITE, 4.0, true)
		b.draw_line(c + Vector2(r, -r), c + Vector2(-r, r), Color.WHITE, 4.0, true))
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	return b


## Moldura das telas: azul-noite com borda azul e cantos chanfrados (inclinação leve).
static func moldura_tela() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.19, 0.195, 0.205, 0.97)
	s.border_color = COR_AZUL
	s.set_border_width_all(3)
	s.set_corner_radius_all(14)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 16
	s.content_margin_bottom = 16
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 10
	return s


## Moldura de tela cheia com aba de título; devolve o painel de conteúdo.
## `cor` pinta a aba e o brilho da moldura; `fechar` (opcional) mostra o botão vermelho.
static func tela(pai: Control, titulo: String, rect: Rect2 = Rect2(20, 22, 1240, 676), cor: Color = COR_AZUL, fechar: Callable = Callable()) -> Control:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", painel_jogo(cor))
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(p)
	var conteudo := Control.new()
	conteudo.position = rect.position + Vector2(20, 46)
	conteudo.size = rect.size - Vector2(40, 62)
	conteudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(conteudo)
	var a := aba(titulo, 28, cor)
	a.position = rect.position + Vector2(-6, -22)
	pai.add_child(a)
	if fechar.is_valid():
		var bf := botao_fechar()
		bf.position = rect.position + Vector2(rect.size.x - 24, -16)
		bf.pressed.connect(fechar)
		pai.add_child(bf)
	return conteudo


## Linha de atributo com ícone da carta (Vida, Ataque, Defesa).
static func stat_linha(chave: String, valor, larg: float = 230.0, tam: int = 24) -> PanelContainer:
	var nomes := {"vida": "Vida", "ataque": "Ataque", "defesa": "Defesa"}
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", estilo(Color("0b1a30"), Color("2f5d8f"), 8, 2))
	p.custom_minimum_size = Vector2(larg, 0)
	var h := hbox(12)
	p.add_child(h)
	h.add_child(imagem(GameData.tex("res://assets/elementos/stat_%s.png" % chave), Vector2(34, 34)))
	var n := label(nomes[chave], tam - 2, TEXTO)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(n)
	var v := label(str(int(valor)) if (valor is float or valor is int) else str(valor), tam + 2, Color.WHITE)
	v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(v)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Pílula de status (ex.: "Parceiro inicial").
static func pilula(texto: String, cor: Color = DOURADO, tam: int = 18) -> PanelContainer:
	var p := PanelContainer.new()
	var st := estilo(Color("1b1708"), cor, 20, 2)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", st)
	p.add_child(label(texto, tam, cor))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Botão quadrado com ícone desenhado ("livro", "menu", "lupa").
static func botao_icone(tipo: String, tam: Vector2 = Vector2(62, 56)) -> Button:
	var b := Button.new()
	b.custom_minimum_size = tam
	b.size = tam
	b.focus_mode = Control.FOCUS_NONE
	var n := estilo(Color(0.05, 0.12, 0.24, 0.92), Color("3fb6e8"), 12, 3)
	var h := estilo(Color(0.08, 0.18, 0.34, 0.96), DOURADO, 12, 3)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var ic := Control.new()
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.size = tam
	ic.draw.connect(func(): desenhar_icone(ic, tipo, tam / 2.0, 1.0))
	b.add_child(ic)
	return b


static func desenhar_icone(c: CanvasItem, tipo: String, centro: Vector2, esc: float) -> void:
	var cor := Color.WHITE
	match tipo:
		"menu":
			for k in 3:
				c.draw_rect(Rect2(centro + Vector2(-15, -11 + k * 9) * esc, Vector2(30, 4) * esc), cor)
		"livro":
			var e := esc
			c.draw_colored_polygon(PackedVector2Array([centro + Vector2(-2, -10) * e, centro + Vector2(-18, -14) * e, centro + Vector2(-18, 12) * e, centro + Vector2(-2, 16) * e]), cor)
			c.draw_colored_polygon(PackedVector2Array([centro + Vector2(2, -10) * e, centro + Vector2(18, -14) * e, centro + Vector2(18, 12) * e, centro + Vector2(2, 16) * e]), cor)
			for k in 3:
				c.draw_line(centro + Vector2(-15, -7 + k * 6) * e, centro + Vector2(-5, -5 + k * 6) * e, Color("1b3354"), 2)
		"mochila":
			var e := esc
			c.draw_arc(centro + Vector2(0, -12) * e, 7 * e, PI, TAU, 12, cor, 3.0)
			c.draw_rect(Rect2(centro + Vector2(-15, -12) * e, Vector2(30, 28) * e), cor)
			c.draw_rect(Rect2(centro + Vector2(-10, 0) * e, Vector2(20, 11) * e), Color("1b3354"))
			c.draw_rect(Rect2(centro + Vector2(-3, -2) * e, Vector2(6, 5) * e), cor)
		"lupa":
			c.draw_arc(centro + Vector2(-3, -3) * esc, 9 * esc, 0, TAU, 24, cor, 3.5)
			c.draw_line(centro + Vector2(4, 4) * esc, centro + Vector2(12, 12) * esc, cor, 5)


static func _botao_verde(cor: Color, borda: Color, bw: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(bw)
	s.set_corner_radius_all(6)
	s.skew = Vector2(0.06, 0)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	# faixa de luz em cima (relevo do botão)
	s.expand_margin_top = 0
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_size = 2
	s.shadow_offset = Vector2(0, 3)
	s.anti_aliasing = true
	return s


static var _fonte_forte: FontVariation


## Fonte do jogo: a padrão engrossada (o modelo de HUD usa letra forte).
static func fonte_forte() -> FontVariation:
	if _fonte_forte == null:
		_fonte_forte = FontVariation.new()
		_fonte_forte.base_font = ThemeDB.fallback_font
		_fonte_forte.variation_embolden = 0.55
	return _fonte_forte


static func tema() -> Theme:
	var t := Theme.new()
	t.default_font_size = 18
	t.default_font = fonte_forte()
	var b_norm := _botao_verde(Color("27b83e"), Color("0e3d16"), 3)
	var b_hover := _botao_verde(Color("3ee058"), Color("e9ffe9"), 3)
	var b_press := _botao_verde(Color("1e9431"), Color("0e3d16"), 3)
	var b_dis := _botao_verde(Color("173a1d"), Color("0c2410"), 3)
	b_hover.shadow_color = Color(0.3, 1.0, 0.4, 0.55)
	b_hover.shadow_size = 7
	b_hover.shadow_offset = Vector2.ZERO
	t.set_stylebox("normal", "Button", b_norm)
	t.set_stylebox("hover", "Button", b_hover)
	t.set_stylebox("focus", "Button", b_hover)
	t.set_stylebox("pressed", "Button", b_press)
	t.set_stylebox("disabled", "Button", b_dis)
	t.set_color("font_color", "Button", Color.WHITE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("5f7a63"))
	t.set_constant("outline_size", "Button", 6)
	t.set_color("font_outline_color", "Button", Color(0, 0, 0, 0.85))
	t.set_stylebox("panel", "PanelContainer", estilo())
	t.set_stylebox("panel", "Panel", estilo())
	t.set_color("font_color", "Label", TEXTO)
	t.set_constant("outline_size", "Label", 4)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.75))
	t.set_color("default_color", "RichTextLabel", TEXTO)
	t.set_constant("outline_size", "RichTextLabel", 3)
	t.set_color("font_outline_color", "RichTextLabel", Color(0, 0, 0, 0.7))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("161618")
	sb.set_corner_radius_all(6)
	sb.border_color = Color("0a0a0b")
	sb.set_border_width_all(2)
	t.set_stylebox("background", "ProgressBar", sb)
	var sf := StyleBoxFlat.new()
	sf.bg_color = Color("49d16b")
	sf.set_corner_radius_all(6)
	t.set_stylebox("fill", "ProgressBar", sf)
	return t


static func label(texto: String, tam: int = 18, cor: Color = TEXTO, contorno: bool = false) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	if contorno:
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	return l


static func rich(bb: String, tam: int = 18) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = bb
	r.add_theme_font_size_override("normal_font_size", tam)
	r.add_theme_font_size_override("bold_font_size", tam)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func botao(texto: String, tam: int = 18, min_size: Vector2 = Vector2(0, 44)) -> Button:
	var b := Button.new()
	b.text = texto
	b.add_theme_font_size_override("font_size", tam)
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_ALL
	return b


## Seta dourada ▶ à esquerda do controle quando ele está em foco ou sob o mouse.
static func seta(c: Control) -> void:
	var s := Polygon2D.new()
	s.name = "Seta"
	s.polygon = PackedVector2Array([Vector2(0, 0), Vector2(16, 11), Vector2(0, 22)])
	s.color = DOURADO
	s.visible = false
	c.add_child(s)
	var mostrar := func(v: bool):
		s.visible = v
		s.position = Vector2(-24, c.size.y / 2.0 - 11)
	c.focus_entered.connect(mostrar.bind(true))
	c.focus_exited.connect(mostrar.bind(false))
	c.mouse_entered.connect(mostrar.bind(true))
	c.mouse_exited.connect(func(): if not c.has_focus(): s.visible = false)


static func imagem(tex: Texture2D, tam: Vector2, cobrir: bool = false) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cobrir else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = tam
	t.size = tam
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func painel(bg: Color = AZUL_PAINEL, borda: Color = Color("2f4a72"), bw: int = 3, raio: int = 12) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", estilo(bg, borda, raio, bw))
	return p


static func selo_elemento(el_id: String, tam: int = 28, com_nome: bool = true) -> HBoxContainer:
	var el: Dictionary = GameData.elemento(el_id)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := imagem(GameData.tex(el["icone"]), Vector2(tam, tam))
	h.add_child(ic)
	if com_nome:
		var l := label(el["nome"], int(tam * 0.7), el["cor"])
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(l)
	return h


static func vbox(sep: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


## Faz os filhos decorativos deixarem o toque/clique passar para o nó que trata a interação
## (sem isso, molduras e barras "seguram" o toque e o botão ou a fala não reagem).
static func ignorar_filhos(n: Node) -> void:
	for ch in n.get_children():
		if ch is BaseButton or ch is ScrollContainer:
			continue
		if ch is Control:
			(ch as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		ignorar_filhos(ch)


## Fundo escurecido que bloqueia cliques atrás de um painel modal.
static func veu(alpha: float = 0.6) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.02, 0.04, 0.09, alpha)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	return c
