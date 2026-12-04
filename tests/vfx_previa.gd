extends Node
## Prévia dos golpes: godot --path . -- --vfx-previa inicial=piglek bioma=canion selvagem=soru shots=/tmp/x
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

func _rodar() -> void:
	DirAccess.make_dir_recursive_absolute(args["shots"])
	Game.nova_aventura()
	Game.explorador_id = "gah"
	Game.definir_inicial(args.get("inicial", "piglek"))
	Game.bioma_id = args.get("bioma", "canion")
	Game.selvagem_id = args.get("selvagem", "soru")
	Game.tutorial_bioma_visto = true
	await get_tree().create_timer(0.5).timeout
	get_tree().change_scene_to_file("res://scenes/battle.tscn")
	await get_tree().create_timer(2.5).timeout
	var bt = get_tree().current_scene
	var e: BattleEngine = bt.eng
	await foto("00_parado")
	for i in 4:
		e.selvagem.vida_max = 99
		e.selvagem.vida = 99
		e.aliado.vida = e.aliado.vida_max
		e.turno_lado = "aliado"
		e.acoes_restantes = 2
		e.aliado.carga = e.aliado.carga_max
		e.aliado.marcadores = 3
		if e.aliado.id == "ponchetos" or e.aliado.id == "cotilim":
			e.aliado.vida = max(1, e.aliado.vida - 2)
		bt._ocupado = false
		bt._focar(i)
		bt._usar(i)
		for t in [0.42, 0.62, 0.82]:
			await get_tree().create_timer(0.2 if t > 0.5 else t).timeout
			await foto("%d_%s_%.2f" % [i + 1, e.comandos_aliado()[i]["nome"].replace(" ", "_"), t])
		var lim := Time.get_ticks_msec() + 15000
		while bt._ocupado and Time.get_ticks_msec() < lim:
			await get_tree().create_timer(0.1).timeout
	# golpe do selvagem
	bt.vfx.tocar(BattleVFX.descritor(BattleEngine.ATAQUE_BASICO, e.selvagem.elemento), bt.spr_selvagem, bt.spr_aliado)
	for t in [0.42, 0.62]:
		await get_tree().create_timer(0.42 if t < 0.5 else 0.2).timeout
		await foto("9_selvagem_%.2f" % t)
	get_tree().quit()
