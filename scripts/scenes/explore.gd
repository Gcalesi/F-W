extends WorldBase
## Exploração livre de um bioma em mapa 2D visto de cima (estilo Pokémon).
## O layout vem de um .txt editável (data/mapas/*.txt). Andar no capim seco pode gerar
## um encontro aleatório com um Faun do bioma.
##
## Legenda do mapa: # paredão  . chão  , trilha  " capim seco  o pedra  * cristal
##                  b arbusto  T árvore  S placa  ! pista  P início do explorador
## Blocos (assets/mapa/canion_grade.png, 4 colunas x 5 linhas de 64 px):
##   areia, trilha, chão do capim, topo do arenito, face de blocos — 4 variações por linha.

const T := 64
const BLOQUEIA := "#o*SbT"
const PLATO_TOM := Color(0.74, 0.63, 0.58)
const ATLAS_LINHA := {"chao": 0, "trilha": 1, "capim": 2, "topo": 3, "face": 4}

var b: Dictionary
var cfg_mapa: Dictionary
var grade: PackedStringArray = []
var W := 0
var H := 0
var tilemap: TileMapLayer
var capins := {}            # Vector2i -> Sprite2D
var _ultimo_tile := Vector2i(-99, -99)
var _graca := 0
var _encontrando := false
var _texs := {}
var pista_no: Node2D


func _ready() -> void:
	b = GameData.bioma(Game.bioma_id)
	cfg_mapa = b["mapa"]
	_preparar_mundo(null)
	_carregar(cfg_mapa["arquivo"])
	_montar_tiles()
	_montar_bordas()
	_montar_objetos()
	y_longe = 0.0
	y_perto = 1.0
	e_longe = 1.0
	e_perto = 1.0
	altura_jogador = 140.0
	altura_parceiro = 66.0
	velocidade = 235.0
	var inicio: Vector2 = Game.pos_mapa if Game.pos_mapa != Vector2.INF else _centro(_achar("P")) + Vector2(0, 20)
	criar_jogador(inicio)
	criar_parceiro(inicio + Vector2(-34, 24))
	var cam := Camera2D.new()
	cam.name = "Camera"
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = W * T
	cam.limit_bottom = H * T
	cam.position = Vector2(0, -40)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7.0
	jogador.add_child(cam)
	cam.make_current()
	_graca = int(cfg_mapa.get("passos_de_graca", 3)) if Game.pos_mapa != Vector2.INF else 0
	_ultimo_tile = _tile(jogador.position)

	var placa := _achar("S")
	var pista := _achar("!")
	interativos = [
		{"id": "placa", "pos": _centro(placa) + Vector2(0, 50), "raio": 80.0, "rotulo": "Ler a placa", "acao": _ler_placa, "prompt_pos": _centro(placa) + Vector2(0, -80)},
		{"id": "pista", "pos": _centro(pista), "raio": 100.0, "rotulo": "Examinar", "acao": _examinar, "ativo": func(): return not Game.pista_vista},
	]
	pista_no = _criar_pista(_centro(pista))
	if Game.pista_vista:
		pista_no.visible = false
	if "--debug-area" in OS.get_cmdline_user_args():
		_debug_grade()
	titulo_area(b["nome"], b["elemento"])
	_atualizar_objetivo()

	if Game.pos_mapa == Vector2.INF:  # nome do bioma só na chegada pela entrada
		var banner := UIKit.label(b["nome"], 48, Color(b["cor"]), true)
		banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		banner.size = Vector2(1280, 70)
		banner.position = Vector2(0, 220)
		_hud.add_child(banner)
		var tw := create_tween()
		tw.tween_interval(1.5)
		tw.tween_property(banner, "modulate:a", 0.0, 0.6)
		tw.tween_callback(banner.queue_free)

	if Game.aviso_mapa != "":
		var av := Game.aviso_mapa
		Game.aviso_mapa = ""
		_em_cena = true
		await get_tree().create_timer(0.5).timeout
		var d := DialogueBox.falar([{"quem": "narrador", "texto": av}])
		await d.terminou
		_em_cena = false
	elif not Game.visitou_mapa:
		Game.visitou_mapa = true
		_em_cena = true
		await get_tree().create_timer(1.2).timeout
		var d2 := DialogueBox.falar([
			{"quem": "narrador", "texto": "O Cânion Ancestral se abre em corredores de pedra, cristais e capim seco."},
			{"quem": "faunpedia", "texto": "Fauns adoram se esconder no capim seco! Ande por ele com %s e fique de olho." % Game.nome_inicial()},
		])
		await d2.terminou
		_em_cena = false


func _atualizar_objetivo() -> void:
	if Game.missao_concluida:
		objetivo("Explore o cânion · equipe: %d Fauns" % Game.equipe.size())
	else:
		objetivo("Ande pelo capim seco e encontre um Faun selvagem")


# ---------------- mapa ----------------
func _carregar(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	grade = PackedStringArray()
	for l in f.get_as_text().split("\n"):
		var linha := l.strip_edges(false, true)
		if linha != "":
			grade.append(linha)
	H = grade.size()
	W = 0
	for l in grade:
		W = maxi(W, l.length())


func ch(x: int, y: int) -> String:
	if y < 0 or y >= H or x < 0 or x >= grade[y].length():
		return "#"
	return grade[y][x]


func _tile(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / T), floori(p.y / T))


func _centro(t: Vector2i) -> Vector2:
	return Vector2(t.x * T + T / 2.0, t.y * T + T / 2.0)


func _achar(c: String) -> Vector2i:
	for y in H:
		var x := grade[y].find(c)
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i(W / 2, H - 2)


func _montar_tiles() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	var src := TileSetAtlasSource.new()
	src.texture = GameData.tex(cfg_mapa["atlas"])
	src.texture_region_size = Vector2i(T, T)
	for r in 5:
		for c in 4:
			src.create_tile(Vector2i(c, r))
	var sid := ts.add_source(src)
	tilemap = TileMapLayer.new()
	tilemap.name = "Blocos"
	tilemap.tile_set = ts
	add_child(tilemap)
	move_child(tilemap, 0)
	# topo dos platôs numa camada própria, um pouco mais escura, para separar do chão
	var platos := TileMapLayer.new()
	platos.name = "Platos"
	platos.tile_set = ts
	platos.modulate = PLATO_TOM
	add_child(platos)
	move_child(platos, 1)
	for y in H:
		for x in W:
			var c := ch(x, y)
			var v := (x * 7 + y * 13 + (x * y) % 5) % 4
			if c == "#":
				if _face(x, y):
					tilemap.set_cell(Vector2i(x, y), sid, Vector2i(x % 4, ATLAS_LINHA["face"]))
				else:
					platos.set_cell(Vector2i(x, y), sid, Vector2i(v, ATLAS_LINHA["topo"]))
				continue
			var linha := ATLAS_LINHA["chao"]
			match c:
				",", "P":
					linha = ATLAS_LINHA["trilha"]
				"\"":
					linha = ATLAS_LINHA["capim"]
			tilemap.set_cell(Vector2i(x, y), sid, Vector2i(v, linha))


## Muro visível: o bloco logo acima do chão, e mais um acima dele quando o platô é fundo (muro de 2 blocos).
func _face(x: int, y: int) -> bool:
	if ch(x, y) != "#":
		return false
	if ch(x, y + 1) != "#" and y + 1 < H:
		return true
	return ch(x, y + 2) != "#" and y + 2 < H and ch(x, y - 1) == "#" and ch(x, y - 2) == "#"


## Contornos e sombras dos paredões (dá volume ao mapa visto de cima).
func _montar_bordas() -> void:
	var n := Node2D.new()
	n.name = "Bordas"
	add_child(n)
	move_child(n, 1)
	n.draw.connect(func():
		var escuro := Color(0.22, 0.1, 0.05, 0.85)
		for y in H:
			for x in W:
				var c := ch(x, y)
				var o := Vector2(x * T, y * T)
				if c == "#":
					if _face(x, y):
						if not _face(x, y - 1) and ch(x, y - 1) == "#":
							n.draw_rect(Rect2(o, Vector2(T, 4)), Color(1, 0.85, 0.6, 0.55))  # aresta iluminada
						continue
					if ch(x - 1, y) != "#": n.draw_rect(Rect2(o, Vector2(4, T)), escuro)
					if ch(x + 1, y) != "#": n.draw_rect(Rect2(o + Vector2(T - 4, 0), Vector2(4, T)), escuro)
					if ch(x, y - 1) != "#" and y > 0: n.draw_rect(Rect2(o, Vector2(T, 4)), escuro)
				else:
					# sombra projetada pelo paredão acima e nas laterais
					if ch(x, y - 1) == "#":
						for k in 6:
							n.draw_rect(Rect2(o + Vector2(0, k * 3), Vector2(T, 3)), Color(0.15, 0.06, 0.02, 0.32 - k * 0.05))
					if ch(x - 1, y) == "#":
						for k in 4:
							n.draw_rect(Rect2(o + Vector2(k * 3, 0), Vector2(3, T)), Color(0.15, 0.06, 0.02, 0.22 - k * 0.05))
					if ch(x + 1, y) == "#":
						for k in 4:
							n.draw_rect(Rect2(o + Vector2(T - 3 - k * 3, 0), Vector2(3, T)), Color(0.15, 0.06, 0.02, 0.22 - k * 0.05))
	)
	n.queue_redraw()


func _tex(nome: String) -> Texture2D:
	if not _texs.has(nome):
		_texs[nome] = GameData.tex("res://assets/mapa/%s.png" % nome)
	return _texs[nome]


func _objeto(nome: String, t: Vector2i, desloc := Vector2.ZERO) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(nome)
	s.centered = true
	s.offset = Vector2(0, -s.texture.get_height() / 2.0)
	s.position = Vector2(t.x * T + T / 2.0, t.y * T + T - 2) + desloc
	mundo.add_child(s)
	return s


func _montar_objetos() -> void:
	for y in H:
		for x in W:
			var c := ch(x, y)
			var t := Vector2i(x, y)
			match c:
				"\"":
					var s := _objeto("capim_%d" % ((x * 7 + y * 3) % 3), t, Vector2(((x * 13 + y * 5) % 9) - 4, 0))
					s.flip_h = (x + y) % 2 == 0
					capins[t] = s
				"o":
					_objeto("pedra_%d" % ((x + y) % 2), t)
				"*":
					_objeto("cristal_%d" % ((x * 3 + y) % 2), t)
				"S":
					_objeto("placa", t)
				"b":
					_objeto("arbusto", t)
				"T":
					_objeto("arvore", t)
				"#":
					_decorar_plato(x, y, t)


## Árvores e arbustos sobre os platôs (só decoração; o platô já é bloqueado).
func _decorar_plato(x: int, y: int, t: Vector2i) -> void:
	if ch(x, y + 1) != "#" or ch(x, y - 1) != "#" or _face(x, y) or _face(x, y + 1):
		return
	var h := (x * 92821 + y * 68917) % 100
	if h < 5 and ch(x, y + 2) == "#" and ch(x - 1, y) == "#" and ch(x + 1, y) == "#" and ch(x - 1, y - 1) == "#" and ch(x + 1, y - 1) == "#":
		var a := _objeto("arvore", t)
		a.scale = Vector2(0.8, 0.8)
		a.flip_h = h % 2 == 0
	elif h < 16:
		var s := _objeto("arbusto" if h % 3 != 0 else "pedra_%d" % (h % 2), t, Vector2((h % 7) - 3, -8))
		s.scale = Vector2(0.8, 0.8)
		s.flip_h = h % 2 == 1


func _criar_pista(p: Vector2) -> Node2D:
	var n := Node2D.new()
	n.position = p
	n.z_index = 1
	add_child(n)
	var part := CPUParticles2D.new()
	part.amount = 14
	part.lifetime = 1.1
	part.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	part.emission_sphere_radius = 18.0
	part.direction = Vector2(0, -1)
	part.spread = 30.0
	part.initial_velocity_min = 15.0
	part.initial_velocity_max = 40.0
	part.gravity = Vector2.ZERO
	part.scale_amount_min = 2.0
	part.scale_amount_max = 4.0
	part.color = Color(1, 0.95, 0.7)
	n.add_child(part)
	return n


func _debug_grade() -> void:
	for y in H:
		for x in W:
			if ch(x, y) in BLOQUEIA:
				var r := ColorRect.new()
				r.color = Color(1, 0, 0, 0.18)
				r.position = Vector2(x * T, y * T)
				r.size = Vector2(T, T)
				r.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(r)


# ---------------- movimento e colisão ----------------
func escala_em(_y: float) -> float:
	return 1.0


func livre(p: Vector2) -> bool:
	# "pés" do explorador: caixa 26x14
	for d in [Vector2(-13, -10), Vector2(13, -10), Vector2(-13, 4), Vector2(13, 4)]:
		var t := _tile(p + d)
		if ch(t.x, t.y) in BLOQUEIA:
			return false
	return true


func _process(_dt: float) -> void:
	if jogador == null or _encontrando:
		return
	var t := _tile(jogador.position)
	if t == _ultimo_tile:
		return
	_ultimo_tile = t
	if ch(t.x, t.y) == "\"":
		_farfalhar(t)
		if _graca > 0:
			_graca -= 1
		elif not _em_cena and not Game.bloqueado() and Game.rng.randf() < float(cfg_mapa.get("chance_por_passo", 0.12)):
			_encontro(t)
	elif _graca > 0:
		_graca -= 1


func _farfalhar(t: Vector2i) -> void:
	var s: Sprite2D = capins.get(t)
	if s == null:
		return
	var tw := s.create_tween()
	tw.tween_property(s, "rotation", 0.12, 0.07)
	tw.tween_property(s, "rotation", -0.1, 0.1)
	tw.tween_property(s, "rotation", 0.0, 0.1)


# ---------------- encontro aleatório ----------------
func _encontro(t: Vector2i) -> void:
	_encontrando = true
	_em_cena = true
	jogador.andando = false
	Game.pos_mapa = jogador.position
	Game.novo_encontro()
	var ds: Dictionary = GameData.faun(Game.selvagem_id)
	var ja_visto: bool = Game.faunpedia.has(Game.selvagem_id)
	# "!" sobre o explorador
	var ex := UIKit.label("!", 54, UIKit.DOURADO, true)
	ex.position = jogador.position + Vector2(-12, -jogador.altura - 70)
	ex.z_index = 60
	add_child(ex)
	var tw := create_tween()
	ex.scale = Vector2(0.2, 0.2)
	tw.tween_property(ex, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	# o Faun salta do capim à frente
	var alvo := _tile_capim_vizinho(t)
	var a := Actor.new()
	a.largura_max = GameData.altura_faun(Game.selvagem_id, 76.0) * 1.45
	a.espelhar_base = GameData.olha_esquerda(Game.selvagem_id)
	a.setup(GameData.tex(ds["arte"]), GameData.altura_faun(Game.selvagem_id, 76.0))
	a.position = _centro(alvo) + Vector2(0, 36)
	a.name = "SelvagemMapa"
	a.z_index = 2  # salta à frente do capim
	a.modulate.a = 0.0
	mundo.add_child(a)
	a.olhar(jogador.position.x - a.position.x)
	var tw2 := create_tween()
	tw2.tween_property(a, "modulate:a", 1.0, 0.2)
	a.pular()
	_farfalhar(alvo)
	await get_tree().create_timer(0.6).timeout
	ex.queue_free()
	Game.avistar(Game.selvagem_id)
	var falas: Array = [{"quem": "narrador", "texto": "Um %s selvagem de nível %d saltou do capim!" % [ds["nome"], Game.selvagem_nivel]}]
	if not ja_visto:
		falas.append({"quem": "faunpedia", "texto": "Novo registro: %s, avistado. %s, é com você!" % [ds["nome"], Game.nome_inicial()]})
	var d := DialogueBox.falar(falas)
	await d.terminou
	# clarão de transição
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0)
	flash.size = Vector2(1280, 720)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(flash)
	var tw3 := create_tween()
	for k in 2:
		tw3.tween_property(flash, "color:a", 0.85, 0.08)
		tw3.tween_property(flash, "color:a", 0.0, 0.08)
	await tw3.finished
	Game.ir("batalha")


func _tile_capim_vizinho(t: Vector2i) -> Vector2i:
	var olhar := Vector2i(-1 if jogador.olhando_esq else 1, 0)
	for d in [olhar, Vector2i(0, -1), -olhar, Vector2i(0, 1)]:
		if ch(t.x + d.x, t.y + d.y) == "\"":
			return t + d
	return t + olhar


# ---------------- interações ----------------
func _ler_placa() -> void:
	DialogueBox.falar([{"quem": "narrador", "texto": "Cânion Ancestral, Mirante. \"Cuidado com o capim seco: os Fauns adoram se esconder nele.\" Assinado: Laboratório do Dr. Felps"}])


func _examinar() -> void:
	_em_cena = true
	var d := DialogueBox.falar([
		{"quem": "narrador", "texto": b["pista"]},
		{"quem": "parceiro", "texto": b["reacao_parceiro"] % Game.nome_inicial()},
	])
	parceiro.pular()
	await d.terminou
	Game.pista_vista = true
	pista_no.visible = false
	_em_cena = false
