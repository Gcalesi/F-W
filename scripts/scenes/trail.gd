extends WorldBase
## Primeira trilha: entrada (parceiro indicado), curva com pista opcional e o Faun selvagem.

var b: Dictionary
var selvagem: Actor
var casa_selvagem := Vector2.ZERO
var pista_no: Node2D
var _notou := false
var _banner: Label
var _t_idle := 0.0
var _ind_t := 6.0


func _ready() -> void:
	b = GameData.bioma(Game.bioma_id)
	var tr: Dictionary = b["trilha"]
	_preparar_mundo(GameData.tex(b["fundo"]))
	area = PackedVector2Array()
	var ymin := 720.0
	for p in tr["area"]:
		area.append(Vector2(p[0], p[1]))
		ymin = minf(ymin, p[1])
	y_longe = ymin
	y_perto = 720.0
	e_longe = float(tr["escala_longe"])
	e_perto = float(tr["escala_perto"])
	altura_jogador = 200.0
	altura_parceiro = 95.0
	velocidade = 260.0
	var entrada := Vector2(tr["entrada"][0], tr["entrada"][1])
	criar_jogador(entrada)
	criar_parceiro(entrada + Vector2(-80, 10))
	parceiro.etiqueta("▼ " + Game.nome_inicial(), UIKit.DOURADO)

	# Pista
	var pp := Vector2(tr["pista"][0], tr["pista"][1])
	pista_no = _criar_pista(pp)
	# Selvagem
	casa_selvagem = Vector2(tr["selvagem"][0], tr["selvagem"][1])
	var ds: Dictionary = GameData.faun(Game.selvagem_id)
	selvagem = Actor.new()
	selvagem.largura_max = GameData.altura_faun(Game.selvagem_id, 140.0) * 1.45
	selvagem.espelhar_base = GameData.olha_esquerda(Game.selvagem_id)
	selvagem.setup(GameData.tex(ds["arte"]), GameData.altura_faun(Game.selvagem_id, 140.0))
	selvagem.position = casa_selvagem
	selvagem.name = "Selvagem"
	mundo.add_child(selvagem)
	selvagem.definir_prof(escala_em(casa_selvagem.y))
	selvagem.olhar(-1)
	bloqueios.append({"pos": casa_selvagem, "raio": 34.0 * escala_em(casa_selvagem.y) + 10.0})

	interativos = [
		{"id": "pista", "pos": pp, "raio": 95.0, "rotulo": "Examinar", "acao": _examinar, "ativo": func(): return not Game.pista_vista},
		{"id": "selvagem", "pos": casa_selvagem, "raio": 135.0, "rotulo": "Aproximar-se de " + ds["nome"], "acao": _encontro},
	]
	if "--debug-area" in OS.get_cmdline_user_args():
		mostrar_debug()

	# Nome do bioma na chegada, depois recolhido
	_banner = UIKit.label(b["nome"], 52, Color(b["cor"]), true)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.size = Vector2(1280, 70)
	_banner.position = Vector2(0, 200)
	_hud.add_child(_banner)
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.6)
	tw.tween_callback(_banner.queue_free)
	titulo_area(b["nome"], b["elemento"])

	if Game.tentativas > 0:
		objetivo("Tentar de novo: encontre o Faun selvagem")
		_em_cena = true
		var d := DialogueBox.falar([{"quem": "narrador", "texto": "%s descansou e está recuperado. De volta à entrada da trilha. Tem um novo encontro esperando." % Game.nome_inicial()}])
		await d.terminou
		_em_cena = false
	else:
		objetivo("Encontre seu primeiro Faun selvagem")


func _criar_pista(p: Vector2) -> Node2D:
	var n := Node2D.new()
	n.position = p
	n.z_index = 1
	add_child(n)
	var brilho := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(Vector2(cos(a) * 34, sin(a) * 12))
	brilho.polygon = pts
	brilho.color = Color(1, 0.95, 0.6, 0.35)
	n.add_child(brilho)
	var part := CPUParticles2D.new()
	part.amount = 18
	part.lifetime = 1.2
	part.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	part.emission_sphere_radius = 22.0
	part.direction = Vector2(0, -1)
	part.spread = 30.0
	part.initial_velocity_min = 20.0
	part.initial_velocity_max = 50.0
	part.gravity = Vector2.ZERO
	part.scale_amount_min = 2.0
	part.scale_amount_max = 4.0
	part.color = Color(1, 0.95, 0.7)
	n.add_child(part)
	var tw := brilho.create_tween().set_loops()
	tw.tween_property(brilho, "modulate:a", 0.3, 0.7)
	tw.tween_property(brilho, "modulate:a", 1.0, 0.7)
	return n


func _examinar() -> void:
	_em_cena = true
	var d := DialogueBox.falar([
		{"quem": "narrador", "texto": b["pista"]},
		{"quem": "parceiro", "texto": b["reacao_parceiro"] % Game.nome_inicial()},
	])
	parceiro.pular()
	await d.terminou
	Game.pista_vista = true
	pista_no.queue_free()
	_em_cena = false


func _encontro() -> void:
	_em_cena = true
	var ds: Dictionary = GameData.faun(Game.selvagem_id)
	selvagem.olhar(jogador.position.x - selvagem.position.x)
	selvagem.pular()
	Game.avistar(Game.selvagem_id)
	var d := DialogueBox.falar([
		{"quem": "narrador", "texto": "Um %s selvagem! Ele encara %s, curioso." % [ds["nome"], Game.nome_inicial()]},
		{"quem": "faunpedia", "texto": "Novo registro: %s, avistado. Dá uma olhada na ficha antes de agir!" % ds["nome"]},
	])
	await d.terminou
	var fp: Faunpedia = Game.abrir_faunpedia(Game.selvagem_id)
	await fp.fechada
	Game.ir("batalha")


func _process(dt: float) -> void:
	if selvagem == null or jogador == null:
		return
	# Indicação do parceiro na entrada
	if _ind_t > 0.0:
		_ind_t -= dt
		if _ind_t <= 0.0:
			parceiro.etiqueta("")
	# Selvagem: comportamento ocioso e reação ao ambiente
	var dist := jogador.position.distance_to(selvagem.position)
	if not _notou and dist < 330.0 and not _em_cena:
		_notou = true
		selvagem.pular()
		_flutuar("%s %s" % [GameData.faun(Game.selvagem_id)["nome"], b["reacao"]], selvagem.position + Vector2(0, -130))
	_t_idle -= dt
	if _t_idle <= 0.0 and not _em_cena:
		_t_idle = randf_range(1.6, 3.2)
		match randi() % 3:
			0:
				selvagem.pular()
			1:
				selvagem.olhar(-1.0 if selvagem.olhando_esq == false else 1.0)
			2:
				var alvo := casa_selvagem + Vector2(randf_range(-30, 30), randf_range(-8, 8))
				var tw := create_tween()
				selvagem.andando = true
				selvagem.olhar(alvo.x - selvagem.position.x)
				tw.tween_property(selvagem, "position", alvo, 0.8)
				tw.tween_callback(func(): selvagem.andando = false)
	bloqueios[0]["pos"] = selvagem.position
	interativos[1]["pos"] = selvagem.position


func _flutuar(txt: String, pos: Vector2) -> void:
	var l := UIKit.label(txt, 17, Color.WHITE, true)
	l.add_theme_stylebox_override("normal", UIKit.estilo(Color(0.05, 0.1, 0.2, 0.8), Color(b["cor"]), 8, 2))
	l.position = pos - Vector2(200, 0)
	l.size = Vector2(400, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.z_index = 60
	add_child(l)
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)
