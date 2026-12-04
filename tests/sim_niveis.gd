extends SceneTree
## Simulação: Faun inicial em vários níveis contra selvagens de vários níveis (média de todos os
## iniciais × selvagens locais × biomas). Uso: godot --headless --script res://tests/sim_niveis.gd
const N := 60

func _init() -> void:
	var gd = load("res://scripts/autoload/game_data.gd").new()
	gd.recarregar()
	for par in [[6, 1], [6, 4], [6, 6], [6, 8], [10, 12], [14, 12], [20, 22], [40, 42], [40, 30]]:
		var vit := 0
		var tot := 0
		var turnos := 0
		for ini in gd.INICIAIS:
			for bid in gd.biomas["ordem"]:
				var b: Dictionary = gd.biomas[bid]
				for sid in b["selvagens"]:
					for i in N:
						var e := BattleEngine.new()
						e.setup(ini, sid, b, gd.fauns, gd.config, i * 7919 + 13, par[0], par[1])
						var passos := 0
						while not e.terminou and e.numero_turno <= 80 and passos < 1500:
							if e.turno_lado == "aliado":
								e.agir("aliado", e.comandos_aliado()[e.sugestao_aliado()])
							else:
								e.agir("selvagem", e.acao_selvagem())
							passos += 1
						tot += 1
						turnos += e.numero_turno
						if e.vencedor == "aliado":
							vit += 1
		print("inicial nv %d x selvagem nv %d: vitórias %.0f%%, turnos médios %.1f" % [par[0], par[1], 100.0 * vit / tot, float(turnos) / tot])
	quit()
