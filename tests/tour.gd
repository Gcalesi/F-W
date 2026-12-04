extends Node
## Passeio gravado do mundo aberto (para vídeo):
##   godot --path . --write-movie out.avi --fixed-fps 30 -- --tour [trechos=cidade,caldeira,...]
## O explorador anda sozinho por caminhos calculados (BFS sobre os blocos caminháveis).

var w
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
var args := {}
var _t := 0.0  # tempo de JOGO (na gravação o jogo roda mais lento que o relógio)


func _process(dt: float) -> void:
	_t += dt


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if "=" in a:
			var kv := a.split("=", true, 1)
			args[kv[0]] = kv[1]
	_rodar.call_deferred()
	# trava de segurança: nunca grava mais que 3 minutos de jogo
	get_tree().create_timer(180.0).timeout.connect(func(): get_tree().quit())


func esperar(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _soltar() -> void:
	for a in ["mover_dir", "mover_esq", "mover_cima", "mover_baixo"]:
		Input.action_release(a)


func _passavel(t: Vector2i) -> bool:
	return WorldGen.ANDAVEL.contains(w.ch(t.x, t.y)) and w.livre(w._centro(t) + Vector2(0, 20))


## Caminho até um bloco que satisfaça `alvo_ok`, andando no máximo `max_d` passos.
func _rota(de: Vector2i, alvo_ok: Callable, max_d := 60) -> Array:
	var veio := {de: de}
	var fila: Array = [de]
	var dist := {de: 0}
	var k := 0
	while k < fila.size():
		var t: Vector2i = fila[k]
		k += 1
		if t != de and alvo_ok.call(t, dist[t]):
			var cam: Array = [t]
			while cam[0] != de:
				cam.push_front(veio[cam[0]])
			return cam
		if dist[t] >= max_d:
			continue
		for d in DIRS:
			var n: Vector2i = t + d
			if veio.has(n) or not w.g.pode_passar(t, n) or not _passavel(n):
				continue
			veio[n] = t
			dist[n] = dist[t] + 1
			fila.append(n)
	return []


func _seguir(cam: Array, max_t := 30.0) -> void:
	var lim := _t + max_t
	for t in cam:
		var alvo: Vector2 = w._centro(t) + Vector2(0, 20)
		var lim_p := 0
		while w.jogador.position.distance_to(alvo) > 10.0 and lim_p < 90:
			if w._perguntando:
				_soltar()
				await esperar(1.6)
				for c in Game.camada_ui().get_children():
					if c is ConfirmBox:
						c._idade = 1.0
						c._responder(true)
				await esperar(0.5)
			var d: Vector2 = alvo - w.jogador.position
			_soltar()
			if absf(d.x) > 6: Input.action_press("mover_dir" if d.x > 0 else "mover_esq")
			if absf(d.y) > 6: Input.action_press("mover_baixo" if d.y > 0 else "mover_cima")
			await get_tree().process_frame
			lim_p += 1
		if _t > lim:
			break
	_soltar()


func _fade(entrar: bool) -> void:
	var c := Game.camada_ui()
	var r: ColorRect = c.get_node_or_null("FadeTour")
	if r == null:
		r = ColorRect.new()
		r.name = "FadeTour"
		r.color = Color(0, 0, 0, 0)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.size = Vector2(1280, 720)
		c.add_child(r)
	var tw := r.create_tween()
	tw.tween_property(r, "color:a", 1.0 if entrar else 0.0, 0.35)
	await tw.finished


func _passear(bid: String, passos: int, perto_agua := false) -> void:
	await _fade(true)
	w.teleportar_bioma(bid)
	if perto_agua:
		var c: Vector2i = w._tile(w.jogador.position)
		var r := _rota(c, func(t, _d): return w.ch(t.x + 2, t.y) == "~" or w.ch(t.x, t.y + 2) == "~", 40)
		if not r.is_empty():
			w.jogador.position = w._centro(r[-1]) + Vector2(0, 20)
			w.parceiro.position = w.jogador.position + Vector2(-34, 24)
			w._ultimo_tile = w._tile(w.jogador.position)
			w._atualizar_chunks(true)
	w._mostrar_banner(bid)
	await esperar(0.3)
	await _fade(false)
	var ini: Vector2i = w._tile(w.jogador.position)
	var cam := _rota(ini, func(t, d): return d >= passos and w.ch(t.x, t.y) != "\"", passos + 25)
	if cam.is_empty():
		cam = _rota(ini, func(_t, d): return d >= passos / 2, passos + 25)
	await _seguir(cam, 14.0)
	await esperar(0.6)


func _rodar() -> void:
	Game.nova_aventura()
	Game.explorador_id = args.get("explorador", "gah")
	Game.definir_inicial(args.get("inicial", "piglek"))
	Game.destino = "caldeira"
	Game.bioma_id = "caldeira"
	Game.visitou_mapa = true
	Game.tutorial_bioma_visto = true
	await esperar(0.2)
	get_tree().change_scene_to_file("res://scenes/world.tscn")
	await esperar(1.2)
	w = get_tree().current_scene
	w.cfg_mapa["chance_por_passo"] = 0.0
	var trechos: Array = args.get("trechos", "cidade,floresta,lagoa,vale,penhascos,canion,batalha").split(",")
	if "cidade" in trechos:
		# da praça até passar o portão da Caldeira
		await esperar(0.8)
		var ini: Vector2i = w._tile(w.jogador.position)
		var cam := _rota(ini, func(t, d): return w.g.bi(t.x, t.y) == WorldGen.BIOMAS.find("caldeira") and d > 4 and w.ch(t.x, t.y) == ",", 120)
		if not cam.is_empty():
			cam = cam.slice(0, mini(cam.size(), cam.size() + 6))
			await _seguir(cam, 40.0)
			var mais := _rota(w._tile(w.jogador.position), func(_t, d): return d >= 8, 30)
			await _seguir(mais, 6.0)
		await esperar(0.8)
	for bid in ["floresta", "lagoa", "vale", "penhascos", "caldeira", "canion"]:
		if bid in trechos:
			await _passear(bid, 12, bid == "lagoa" or bid == "floresta")
	if "batalha" in trechos:
		await _fade(true)
		w.teleportar_bioma("canion")
		await _fade(false)
		w.cfg_mapa["chance_por_passo"] = 1.0
		w._graca = 0
		var base: Vector2 = w.jogador.position
		var k := 0
		while not w._encontrando and k < 12:
			var d: Vector2 = [Vector2(70, 0), Vector2(-70, 0)][k % 2]
			_soltar()
			Input.action_press("mover_dir" if d.x > 0 else "mover_esq")
			await esperar(0.35)
			k += 1
		_soltar()
		while get_tree().current_scene.name != "battle":
			await esperar(0.1)
			_confirmar()
		var bt = get_tree().current_scene
		await esperar(1.5)
		var acoes := 0
		while not bt._fim and acoes < 6:
			_confirmar()
			if not bt._ocupado and bt.eng.turno_lado == "aliado" and _sem_dialogo():
				bt._focar(bt.eng.sugestao_aliado())
				await esperar(0.5)
				_tecla_confirmar()
				acoes += 1
			await esperar(0.6)
		await esperar(2.0)
	get_tree().quit()


func _sem_dialogo() -> bool:
	for c in Game.camada_ui().get_children():
		if c is DialogueBox:
			return false
	return true


func _confirmar() -> void:
	if not _sem_dialogo():
		_tecla_confirmar()


func _tecla_confirmar() -> void:
	var ev := InputEventAction.new()
	ev.action = "confirmar"
	ev.pressed = true
	Input.parse_input_event(ev)
	var ev2 := InputEventAction.new()
	ev2.action = "confirmar"
	ev2.pressed = false
	Input.parse_input_event.call_deferred(ev2)
