extends SceneTree
## Simulação headless: todos os iniciais x todos os biomas x todos os selvagens locais.
## Uso: godot --headless --script res://tests/sim_batalhas.gd

const N := 400
const LIMITE_TURNOS := 60


func _init() -> void:
	var gd = load("res://scripts/autoload/game_data.gd").new()
	gd.recarregar()
	var falhas := 0
	print("inicial | bioma | selvagem | vitórias% | turnos médios | máx turnos | travou")
	for ini in gd.INICIAIS:
		for bid in gd.biomas["ordem"]:
			var b: Dictionary = gd.biomas[bid]
			for sid in b["selvagens"]:
				var vit := 0
				var tsum := 0
				var tmax := 0
				var trav := 0
				for i in N:
					var e := BattleEngine.new()
					e.setup(ini, sid, b, gd.fauns, gd.config, i * 7919 + 13)
					var passos := 0
					while not e.terminou and e.numero_turno <= LIMITE_TURNOS:
						if e.turno_lado == "aliado":
							e.agir("aliado", e.comandos_aliado()[e.sugestao_aliado()])
						else:
							e.agir("selvagem", e.acao_selvagem())
						passos += 1
						if passos > 1000:
							break
					if not e.terminou:
						trav += 1
					elif e.vencedor == "aliado":
						vit += 1
					tsum += e.numero_turno
					tmax = maxi(tmax, e.numero_turno)
				var pct := 100.0 * vit / N
				var flag := ""
				if trav > 0 or pct < 55.0:
					flag = "  <<< ATENÇÃO"
					falhas += 1
				print("%s | %s | %s | %.0f%% | %.1f | %d | %d%s" % [ini, bid, sid, pct, float(tsum) / N, tmax, trav, flag])
	print("Confrontos com atenção: ", falhas)
	quit(0 if falhas == 0 else 1)
