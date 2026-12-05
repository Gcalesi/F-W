extends Node
## Prévia do mundo aberto: godot --path . -- --mundo-previa shots=/tmp/x [inicial=piglek]
var args := {}

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if "=" in a:
			var kv := a.split("=", true, 1)
			args[kv[0]] = kv[1]
	_rodar.call_deferred()

func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args["shots"], nome])
	print("foto ", nome)

func esperar(t: float) -> void:
	await get_tree().create_timer(t).timeout

func pular_dialogos() -> void:
	for k in 12:
		var ui := Game.camada_ui()
		var tem := false
		for c in ui.get_children():
			if c is DialogueBox:
				tem = true
				var ev := InputEventAction.new()
				ev.action = "confirmar"
				ev.pressed = true
				Input.parse_input_event(ev)
				await esperar(0.05)
				ev = InputEventAction.new()
				ev.action = "confirmar"
				ev.pressed = false
				Input.parse_input_event(ev)
		if not tem:
			return
		await esperar(0.35)

func _rodar() -> void:
	DirAccess.make_dir_recursive_absolute(args["shots"])
	Game.nova_aventura()
	Game.explorador_id = args.get("explorador", "gah")
	Game.definir_inicial(args.get("inicial", "piglek"))
	Game.destino = "lagoa"
	Game.bioma_id = "lagoa"
	Game.visitou_mapa = args.get("intro", "0") == "0"
	if args.has("liberado"):
		Game.biomas_liberados = [args["liberado"]]
		Game.destino = args["liberado"]
		Game.bioma_id = args["liberado"]
	await esperar(0.3)
	get_tree().change_scene_to_file("res://scenes/world.tscn")
	await esperar(1.0)
	var w = get_tree().current_scene
	w.cfg_mapa["chance_por_passo"] = 0.0
	if args.has("nevoa"):
		var cn: Camera2D = w.jogador.get_node("Camera")
		cn.position_smoothing_enabled = false
		cn.zoom = Vector2(0.35, 0.35)
		await esperar(1.5)
		await foto("nevoa_cidade_longe")
		cn.zoom = Vector2(0.8, 0.8)
		# na divisa entre o bioma liberado e um bloqueado
		var lib := WorldGen.BIOMAS.find(args["liberado"])
		var achou := false
		for y in range(0, w.g.H, 2):
			if achou: break
			for x in range(0, w.g.W, 2):
				var b2: int = w.g.bi(x + 3, y)
				if w.g.bi(x, y) == lib and b2 != lib and b2 != 0 and b2 != WorldGen.MAR and Vector2(x - w.g.centro.x, y - w.g.centro.y).length() > w.g.r_cid + 14 and w.ch(x, y) in ".,\"":
					w.jogador.position = w._centro(Vector2i(x, y))
					w._ultimo_tile = w._tile(w.jogador.position)
					w._atualizar_chunks(true)
					w._atualizar_zona()
					achou = true
					break
		await esperar(1.0)
		await foto("nevoa_divisa")
		get_tree().quit()
		return
	if args.has("luta"):
		Game.tutorial_bioma_visto = true
		Game.biomas_liberados = [args["luta"]]
		if args.has("nivel"):
			Game.membro(Game.inicial_id)["nivel"] = int(args["nivel"])
		Game.aviso_mapa = ""
		var pl: Vector2 = w.teleportar_bioma(args["luta"])
		await esperar(0.6)
		for sv in w.selvagens.lista:
			sv["a"].queue_free()
		w.selvagens.lista.clear()
		var alvo_p := pl + Vector2(230, 40)
		for k in 30:
			if w.livre(alvo_p) and w._bid(floori(alvo_p.x / 64), floori(alvo_p.y / 64)) == args["luta"]:
				break
			alvo_p = pl + Vector2(230, 40).rotated(k * 0.4)
		w.selvagens._criar(alvo_p, args["luta"])
		var sd: Dictionary = w.selvagens.lista[0]
		if args.has("selvagem"):
			sd["id"] = args["selvagem"]
			var ds2: Dictionary = GameData.faun(args["selvagem"])
			sd["a"].espelhar_base = GameData.olha_esquerda(args["selvagem"])
			sd["a"].setup(GameData.tex(ds2["arte"]), GameData.altura_faun(args["selvagem"], w.altura_parceiro))
		sd["nivel"] = int(args.get("nivel_selvagem", "5"))
		sd["agressivo"] = true
		await esperar(1.0)
		await foto("luta_00_mapa")
		# o selvagem agressivo vem atrás do explorador
		for k in 60:
			await esperar(0.1)
			if w.batalha != null:
				break
		if w.batalha == null:
			w.iniciar_batalha(sd["a"], sd)
		await esperar(0.6)
		if w.batalha and w.projetar.is_valid():
			get_viewport().warp_mouse(w.projetar.call(w.batalha.selvagem.a.position + Vector2(-60, 140), 0.0))
		await esperar(0.3)
		await foto("luta_01_inicio")
		var bt = w.batalha
		if args.has("mira") and bt and bt.hud_toque:
			# celular: segura a 1ª habilidade, arrasta para mirar, foto, solta
			await esperar(1.2)
			var hb: Dictionary = {}
			for b in bt.hud_toque._botoes:
				if b["tipo"] == "hab":
					hb = b
					break
			var c0: Vector2 = hb["c"]
			var ev := InputEventScreenTouch.new()
			ev.index = 1
			ev.position = c0
			ev.pressed = true
			Input.parse_input_event(ev)
			for k in 8:
				var dr := InputEventScreenDrag.new()
				dr.index = 1
				dr.position = c0 + Vector2(-12, -9) * (k + 1)
				dr.relative = Vector2(-12, -9)
				Input.parse_input_event(dr)
				await esperar(0.03)
			await esperar(0.2)
			await foto("luta_01b_mirando")
			var up := InputEventScreenTouch.new()
			up.index = 1
			up.position = c0 + Vector2(-96, -72)
			up.pressed = false
			Input.parse_input_event(up)
			await esperar(0.25)
			await foto("luta_01c_lancou")
		var fotos := 0
		var t := 0.0
		while bt != null and is_instance_valid(bt) and bt.ativa and t < float(args.get("tempo", "40")):
			await esperar(0.1)
			t += 0.1
			if bt._fim:
				break
			var al = bt.aliado
			var se = bt.selvagem
			if bt.mira_mouse and w.projetar.is_valid():
				get_viewport().warp_mouse(w.projetar.call(se.a.position, 0.0))
			# jogador-robô: aproxima, ataca, esquiva quando vê o aviso
			if se.estado == "preparo" and se.t < 0.3 and al.estado in ["livre", "recupera"]:
				if fotos < 2 and se.t > 0.15:
					await foto("luta_%02d_aviso" % (2 + fotos))
					fotos += 1
				bt.acao("esquiva")
				continue
			var d: float = al.a.position.distance_to(se.a.position)
			if d > 85.0:
				var dirv: Vector2 = (se.a.position - al.a.position).normalized()
				bt._deslocar(al, dirv * 250.0 * 0.1)
				al.olhar = dirv
			elif al.f.carga >= al.f.carga_max:
				bt.acao("especial")
				await esperar(0.2)
				await foto("luta_%02d_especial" % (4 + fotos))
			else:
				var habs: Array = al.f.habilidades()
				var i: int = int(t * 10) % (habs.size() + 2)
				if i < habs.size():
					bt.acao("hab", i)
				else:
					bt.acao("basico")
			if int(t * 10) % 37 == 0:
				await foto("luta_%02d_meio_%d" % [6 + fotos, int(t)])
		await esperar(1.6)
		await foto("luta_90_fim")
		await esperar(2.5)
		await foto("luta_91_resultado")
		await esperar(1.0)
		if w.batalha != null and w.batalha._h.has("convite"):
			w.batalha._convidar()
			await esperar(3.5)
			await foto("luta_92_convite")
		get_tree().quit()
		return
	if args.has("batalha_em"):
		Game.tutorial_bioma_visto = true
		if args.has("nivel"):
			var m: Dictionary = Game.membro(Game.inicial_id)
			m["nivel"] = int(args["nivel"])
			m["xp"] = float(Progressao.xp_para_subir(m["nivel"]) - 3)
			m["vinculo"] = float(args.get("vinculo", "12"))
		if args.has("nivel_selvagem"):
			Game.selvagem_nivel = int(args["nivel_selvagem"])
		Game.bioma_id = args["batalha_em"]
		Game.selvagem_id = args.get("selvagem", GameData.sortear_selvagem(Game.bioma_id, Game.rng))
		get_tree().change_scene_to_file("res://scenes/battle.tscn")
		await esperar(2.5)
		await foto("batalha_%s_%s" % [Game.bioma_id, Game.selvagem_id])
		if args.has("vencer"):
			var bt = get_tree().current_scene
			bt.eng.selvagem.vida = 0
			bt.eng.terminou = true
			bt.eng.vencedor = "aliado"
			bt._encerrar()
			if args.has("quadros_asc"):
				for q in int(args["quadros_asc"]):
					await esperar(0.1)
					await foto("asc_%03d" % q)
			await esperar(1.6)
			await foto("batalha_vitoria")
			get_tree().quit()
			return
		get_tree().quit()
		return
	if args.has("comparar_estilo"):
		var camc: Camera2D = w.jogador.get_node("Camera")
		camc.position_smoothing_enabled = false
		for bid in args["comparar_estilo"].split(","):
			if bid == "cidade":
				w.jogador.position = w._centro(w.g.centro + Vector2i(9, -2))
				w._ultimo_tile = w._tile(w.jogador.position)
				w._atualizar_chunks(true)
				w._atualizar_zona()
			else:
				w.teleportar_bioma(bid)
			camc.zoom = Vector2(0.75, 0.75)
			await esperar(1.6)
			w._grade.set_shader_parameter("forca", 0.0)
			w._mat_chao.set_shader_parameter("forca", 0.0)
			await esperar(0.15)
			await foto("estilo_%s_antes" % bid)
			w._grade.set_shader_parameter("forca", 1.0)
			w._mat_chao.set_shader_parameter("forca", 0.10)
			await esperar(0.15)
			await foto("estilo_%s_depois" % bid)
		get_tree().quit()
		return
	if args.has("comparar_volume"):
		var cam0: Camera2D = w.jogador.get_node("Camera")
		cam0.zoom = Vector2(2, 2)
		cam0.position_smoothing_enabled = false
		w.parceiro.position = w.jogador.position + Vector2(-60, 10)
		await esperar(0.6)
		Actor.material_volume().set_shader_parameter("forca", 0.0)
		Actor.material_volume(true).set_shader_parameter("forca", 0.0)
		await esperar(0.2)
		await foto("vol_sem")
		Actor.material_volume().set_shader_parameter("forca", 1.0)
		Actor.material_volume(true).set_shader_parameter("forca", 1.0)
		await esperar(0.2)
		await foto("vol_com")
		get_tree().quit()
		return
	if args.has("medir"):
		for k in 3:
			await esperar(1.0)
			if w.m3d and w.m3d.vp:
				print("MEDIR chao_vp draw_calls=%d" % RenderingServer.viewport_get_render_info(w.m3d.vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
				print("MEDIR main draw_calls=%d" % RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
			print("MEDIR mem_static=%.0fMB objetos=%d nos=%d video=%.0fMB draw_calls=%d prims=%d fps=%d" % [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.TIME_FPS)])
		print("MEDIR tempo_carga_ms=%d" % w.get_meta("tempo_carga", -1))
		get_tree().quit()
		return
	var mi: Image = w._mini_tex.get_image()
	mi.resize(720, 720, Image.INTERPOLATE_NEAREST)
	mi.save_png("%s/00_mapa_mundo.png" % args["shots"])
	await foto("01_cidade_chegada")
	await esperar(1.6)
	await foto("02_cidade")
	# visão panorâmica da cidade
	var cam: Camera2D = w.jogador.get_node("Camera")
	cam.zoom = Vector2(0.5, 0.5)
	cam.position_smoothing_enabled = false
	await esperar(0.3)
	await foto("03_cidade_zoom")
	cam.zoom = Vector2(0.7, 0.7)
	for alvo in [Vector2i(12, -4), Vector2i(-11, 6), Vector2i(-7, -11)]:
		w.jogador.position = w._centro(w.g.centro + alvo)
		await esperar(0.4)
		await foto("03_cidade_%d_%d" % [alvo.x, alvo.y])
	cam.zoom = Vector2.ONE
	# portão: andar da cidade para a Caldeira
	var alvo_p: Vector2i = Vector2i.ZERO
	var md := INF
	for pt in w.g.portoes:
		if pt["para"] == "caldeira":
			var dd := Vector2(pt["tile"] - w.g.centro).length()
			if dd < md:
				md = dd
				alvo_p = pt["tile"]
	var dirv := (Vector2(alvo_p - w.g.centro)).normalized()
	w.jogador.position = w._centro(alvo_p) - dirv * 160.0
	w._ultimo_tile = w._tile(w.jogador.position)
	w._pos_segura = w.jogador.position
	await esperar(0.5)
	await foto("03_portao_cerca")
	var lim := Time.get_ticks_msec() + 4000
	while not w._perguntando and Time.get_ticks_msec() < lim:
		var d: Vector2 = w._centro(alvo_p) + dirv * 60.0 - w.jogador.position
		Input.action_release("mover_dir"); Input.action_release("mover_esq"); Input.action_release("mover_cima"); Input.action_release("mover_baixo")
		if absf(d.x) > 6: Input.action_press("mover_dir" if d.x > 0 else "mover_esq")
		if absf(d.y) > 6: Input.action_press("mover_baixo" if d.y > 0 else "mover_cima")
		await get_tree().physics_frame
	Input.action_release("mover_dir"); Input.action_release("mover_esq"); Input.action_release("mover_cima"); Input.action_release("mover_baixo")
	await esperar(0.6)
	await foto("03_portao_pergunta")
	for c in Game.camada_ui().get_children():
		if c is ConfirmBox:
			c._idade = 1.0
			c._responder(true)
	await esperar(1.2)
	await foto("03_portao_entrou")
	# cerca de madeira entre dois biomas, com portão na trilha
	for pt in w.g.portoes:
		var t: Vector2i = pt["tile"]
		var outro := false
		if Vector2(t - w.g.centro).length() < w.g.r_cid + 12:
			continue
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var b2: int = w.g.bi(t.x + dx, t.y + dy)
				if b2 != 0 and b2 != WorldGen.MAR and b2 != w.g.bi(t.x, t.y):
					outro = true
		if outro:
			w.jogador.position = w._centro(t) + Vector2(0, 150)
			w._ultimo_tile = w._tile(w.jogador.position)
			w._atualizar_zona()
			w._atualizar_chunks(true)
			await esperar(0.6)
			await foto("03_portao_entre_biomas")
			break
	# um trecho de cerca de cada material
	for bm in ["canion", "penhascos", "lagoa"]:
		var ib := WorldGen.BIOMAS.find(bm)
		var achou := false
		for y in range(0, w.g.H, 3):
			if achou: break
			for x in range(0, w.g.W, 3):
				if w.g.bh(x, y) == 1 and w.g.bi(x, y) == ib and w.g.bi(x, y - 1) != 0 and w.g.ch(x, y + 1) in ".,\"" and Vector2(x - w.g.centro.x, y - w.g.centro.y).length() > w.g.r_cid + 15:
					w.jogador.position = w._centro(Vector2i(x, y + 1))
					w._ultimo_tile = w._tile(w.jogador.position)
					w._atualizar_zona()
					w._atualizar_chunks(true)
					await esperar(0.5)
					await foto("03_cerca_%s" % bm)
					achou = true
					break
	if args.has("arvores"):
		w.teleportar_bioma(args["arvores"])
		var cma: Camera2D = w.jogador.get_node("Camera")
		cma.position_smoothing_enabled = false
		await esperar(1.0)
		for q in int(args.get("quadros", "4")):
			await foto("arvores_quadro_%02d" % q)
			await esperar(float(args.get("intervalo", "0.35")))
		get_tree().quit()
		return
	if args.has("agua"):
		w.teleportar_bioma(args["agua"])
		await esperar(0.6)
		for q in int(args.get("quadros", "4")):
			await foto("agua_quadro_%02d" % q)
			await esperar(float(args.get("intervalo", "0.35")))
		get_tree().quit()
		return
	var ordem := ["vale", "lagoa", "canion", "floresta", "penhascos", "caldeira"]
	var n := 4
	for bid in ordem:
		w.teleportar_bioma(bid)
		await esperar(0.5)
		await foto("%02d_%s" % [n, bid])
		n += 1
	# zoom afastado de dois biomas
	for bid in args.get("longe", "caldeira,floresta").split(","):
		w.teleportar_bioma(bid)
		cam.zoom = Vector2(0.45, 0.45)
		await esperar(0.5)
		await foto("%02d_%s_longe" % [n, bid])
		n += 1
	cam.zoom = Vector2.ONE
	# encontro em dois biomas
	for bid in args.get("encontros", "lagoa,caldeira").split(","):
		get_tree().change_scene_to_file("res://scenes/world.tscn")
		await esperar(0.8)
		w = get_tree().current_scene
		Game.aviso_mapa = ""
		var p: Vector2 = w.teleportar_bioma(bid)
		await esperar(0.3)
		w._encontro(w._tile(p))
		await esperar(0.45)
		await foto("%02d_encontro_%s" % [n, bid])
		n += 1
		await pular_dialogos()
		await esperar(3.0)
		await pular_dialogos()
		await esperar(1.0)
		await foto("%02d_batalha_%s_%s" % [n, bid, Game.selvagem_id])
		n += 1
	get_tree().quit()
