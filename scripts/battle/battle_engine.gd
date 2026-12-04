class_name BattleEngine
extends RefCounted
## Regras da Primeira Batalha (proposta da demo):
## - Duas ações por turno (config). O explorador começa.
## - Ataque: 1D6 + Ataque contra 1D6 + Defesa; o alvo perde a diferença positiva.
## - Carga começa em 0, +1 por habilidade sem custo de carga resolvida, zera ao usar o especial.
## - Bônus de bioma somados antes das rolagens; sem vantagem entre elementos.
## - A batalha termina assim que a Vida de um lado chega a 0 (ações restantes são canceladas).
##
## Passos de efeito ("t") aceitos nas fichas (data/fauns.json):
##   ataque {ignora_def, dano_extra}  direto {dano}  perda_vida {valor}  quebra_def {valor, max}
##   cura {valor}  cura_dado {baixo, alto}  cresce {valor, max}  buff_def {valor}  buff_atq {valor}
##   carga_extra {valor}  escudo  reducao {valor}  estado_def {valor}  def_por_turno {valor, max}
##   def_dado  restaura_def  imune_dado {min}  guarda_punch  ninho

const PASSOS_DANO := ["ataque", "direto", "perda_vida", "guarda_punch"]
const ATAQUE_BASICO := {"nome": "Ataque", "texto": "1D6 + Ataque contra 1D6 + Defesa.", "passos": [{"t": "ataque"}]}

var rng := RandomNumberGenerator.new()
var aliado: Fighter
var selvagem: Fighter
var bioma: Dictionary
var turno_lado := "aliado"
var acoes_restantes := 2
var numero_turno := 1
var terminou := false
var vencedor := ""
var historico: Array[String] = []
var acoes_por_turno := 2
var carga_por_hab := 1


func setup(aliado_id: String, selvagem_id: String, p_bioma: Dictionary, fauns: Dictionary, cfg: Dictionary = {}, semente: int = -1, nivel_aliado: int = -1, nivel_selvagem: int = -1) -> void:
	if semente >= 0:
		rng.seed = semente
	else:
		rng.randomize()
	bioma = p_bioma
	acoes_por_turno = int(cfg.get("acoes_por_turno", 2))
	carga_por_hab = int(cfg.get("carga_por_habilidade", 1))
	aliado = Fighter.new()
	aliado.setup(aliado_id, fauns[aliado_id], "aliado", bioma, nivel_aliado)
	selvagem = Fighter.new()
	selvagem.setup(selvagem_id, fauns[selvagem_id], "selvagem", bioma, nivel_selvagem)
	turno_lado = "aliado"
	acoes_restantes = acoes_por_turno
	numero_turno = 1
	terminou = false
	vencedor = ""
	historico.clear()


func lutador(lado: String) -> Fighter:
	return aliado if lado == "aliado" else selvagem


func oponente(f: Fighter) -> Fighter:
	return selvagem if f == aliado else aliado


func d6() -> int:
	return rng.randi_range(1, 6)


## Lista de comandos do aliado: 3 habilidades + especial (índice 3).
func comandos_aliado() -> Array:
	var c: Array = aliado.habilidades().duplicate()
	var esp: Dictionary = aliado.especial().duplicate()
	esp["especial"] = true
	c.append(esp)
	return c


## Verifica se o comando pode ser usado agora. {ok, motivo}
func pode_usar(f: Fighter, acao: Dictionary) -> Dictionary:
	if terminou:
		return {"ok": false, "motivo": "A batalha terminou."}
	if turno_lado != f.lado:
		return {"ok": false, "motivo": "Não é a vez de %s." % f.nome}
	if acao.get("especial", false):
		if f.carga < f.carga_max:
			var falta := f.carga_max - f.carga
			return {"ok": false, "motivo": "Carga insuficiente: %d/%d. Falta%s %d." % [f.carga, f.carga_max, "m" if falta > 1 else "", falta]}
		for p in acao["passos"]:
			if p["t"] == "guarda_punch" and f.marcadores <= 0:
				return {"ok": false, "motivo": "Guarda Punch precisa de marcadores. %s ainda não sofreu dano." % f.nome}
			if p["t"] == "cresce" and f.cresce >= int(p.get("max", 4)):
				return {"ok": false, "motivo": "%s já cresceu o máximo (4 vezes)." % f.nome}
	return {"ok": true, "motivo": ""}


func _ev(evs: Array, msg: String, alvo: String = "", flut: String = "", tipo: String = "info") -> void:
	evs.append({"msg": msg, "alvo": alvo, "flutuante": flut, "tipo": tipo})
	historico.append(msg)


## Executa uma ação do lado da vez. Retorna eventos para a interface.
func agir(lado: String, acao: Dictionary) -> Array:
	var evs: Array = []
	var f := lutador(lado)
	var chk := pode_usar(f, acao)
	if not chk["ok"]:
		_ev(evs, chk["motivo"], lado, "", "aviso")
		return evs
	var alvo := oponente(f)
	var especial: bool = acao.get("especial", false)
	_ev(evs, "%s usa %s!" % [f.nome, acao["nome"]], lado, "", "acao")

	var tem_dano := false
	for p in acao["passos"]:
		if p["t"] in PASSOS_DANO:
			tem_dano = true
	var bloqueado := false
	if tem_dano and alvo.escudo > 0:
		alvo.escudo -= 1
		bloqueado = true
		_ev(evs, "%s evitou completamente o ataque!" % alvo.nome, alvo.lado, "Esquivou!", "esquiva")

	var carga_extra := 0
	for p in acao["passos"]:
		if bloqueado and p["t"] in PASSOS_DANO:
			continue
		if p["t"] == "carga_extra":
			carga_extra += int(p.get("valor", 1))
			continue
		_aplicar_passo(f, alvo, p, evs)
		if alvo.vida <= 0:
			break

	if especial:
		f.carga = 0
	else:
		f.carga = mini(f.carga_max, f.carga + carga_por_hab + carga_extra)

	if alvo.vida <= 0:
		terminou = true
		vencedor = lado
		_ev(evs, "%s não consegue continuar." % alvo.nome, alvo.lado, "", "fim")
		return evs

	acoes_restantes -= 1
	if acoes_restantes <= 0:
		_fim_turno(f, evs)
		turno_lado = "selvagem" if lado == "aliado" else "aliado"
		if turno_lado == "aliado":
			numero_turno += 1
		_inicio_turno(lutador(turno_lado), evs)
	return evs


func _inicio_turno(f: Fighter, evs: Array) -> void:
	acoes_restantes = acoes_por_turno
	f.buff_def_temp = 0
	if f.imune:
		f.imune = false
	_ev(evs, "Vez de %s (%s)." % [f.nome, "seu Faun" if f.lado == "aliado" else "selvagem"], f.lado, "", "turno")


func _fim_turno(f: Fighter, evs: Array) -> void:
	if f.concha_ativa and f.concha_val < f.concha_max:
		f.concha_val = mini(f.concha_max, f.concha_val + f.concha_passo)
		_ev(evs, "Dureza da Concha: Defesa de %s +1 (total +%d)." % [f.nome, f.concha_val], f.lado, "+1 Def", "buff")
	if f.recarregar and f.quebra_def > 0:
		f.quebra_def = 0
		_ev(evs, "Recarregar: %s restaura a Defesa para %d." % [f.nome, f.defesa()], f.lado, "Def restaurada", "buff")


func _dano(alvo: Fighter, valor: int, tipo: String, evs: Array) -> int:
	if alvo.imune:
		_ev(evs, "%s está imune e ignora o dano." % alvo.nome, alvo.lado, "Imune", "esquiva")
		return 0
	var v := valor
	if tipo != "perda" and alvo.reducao > 0 and v > 0:
		var antes := v
		v = maxi(0, v - alvo.reducao)
		_ev(evs, "%s reduz o dano de %d para %d." % [alvo.nome, antes, v], alvo.lado, "", "info")
	v = mini(v, alvo.vida)
	alvo.vida -= v
	if v > 0 and alvo.tem_guarda_punch():
		alvo.marcadores += 1
	if v > 0:
		_ev(evs, "%s perde %d de Vida (%d/%d)." % [alvo.nome, v, alvo.vida, alvo.vida_max], alvo.lado, "-%d" % v, "dano")
	else:
		_ev(evs, "%s não sofre dano." % alvo.nome, alvo.lado, "0", "zero")
	return v


func _curar(f: Fighter, valor: int, evs: Array) -> void:
	var antes := f.vida
	f.vida = mini(f.vida_max, f.vida + valor)
	var g := f.vida - antes
	_ev(evs, "%s recupera %d de Vida (%d/%d)." % [f.nome, g, f.vida, f.vida_max], f.lado, "+%d" % g, "cura")


func _aplicar_passo(f: Fighter, alvo: Fighter, p: Dictionary, evs: Array) -> void:
	match p["t"]:
		"ataque":
			var ra := d6()
			var rd := d6()
			var atk := f.ataque_atual()
			f.buff_atq_prox = 0
			var ign := int(p.get("ignora_def", 0))
			var dv := maxi(0, alvo.defesa() - ign)
			var ta := ra + atk
			var td := rd + dv
			var dif := ta - td
			var extra := int(p.get("dano_extra", 0))
			var dano := maxi(0, dif) + extra
			var det := "%s rola %d + %d = %d contra %d + %d = %d" % [f.nome, ra, atk, ta, rd, dv, td]
			if ign > 0:
				det += " (Defesa ignorada)" if ign >= 99 else " (ignora %d de Defesa)" % ign
			if extra > 0:
				det += "; +%d de dano do especial" % extra
			_ev(evs, det + ".", alvo.lado, "", "rolagem")
			_dano(alvo, dano, "rolagem", evs)
		"direto":
			_dano(alvo, int(p.get("dano", 1)), "direto", evs)
		"perda_vida":
			_dano(alvo, int(p.get("valor", 1)), "perda", evs)
		"quebra_def":
			var mx := int(p.get("max", 99))
			var antes := alvo.quebra_def
			alvo.quebra_def = mini(mx, alvo.quebra_def + int(p.get("valor", 1)))
			var d := alvo.quebra_def - antes
			if d > 0:
				_ev(evs, "Defesa de %s −%d (agora %d)." % [alvo.nome, d, alvo.defesa()], alvo.lado, "-%d Def" % d, "debuff")
			else:
				_ev(evs, "A Defesa de %s já está no mínimo desse efeito." % alvo.nome, alvo.lado, "", "info")
		"cura":
			_curar(f, int(p.get("valor", 1)), evs)
		"cura_dado":
			var r := d6()
			var v := int(p.get("baixo", 1)) if r <= 3 else int(p.get("alto", 2))
			_ev(evs, "%s rola %d." % [f.nome, r], f.lado, "", "rolagem")
			_curar(f, v, evs)
		"cresce":
			var mx2 := int(p.get("max", 4))
			if f.cresce < mx2:
				f.cresce += 1
				f.vida_max += int(p.get("valor", 1))
				f.vida += int(p.get("valor", 1))
				_ev(evs, "%s cresce! Vida %d/%d (%d/%d usos)." % [f.nome, f.vida, f.vida_max, f.cresce, mx2], f.lado, "+1 Vida", "cura")
		"buff_def":
			f.buff_def_temp += int(p.get("valor", 1))
			_ev(evs, "Defesa de %s +%d até o próximo turno (agora %d)." % [f.nome, int(p.get("valor", 1)), f.defesa()], f.lado, "+%d Def" % int(p.get("valor", 1)), "buff")
		"buff_atq":
			f.buff_atq_prox += int(p.get("valor", 1))
			_ev(evs, "%s se prepara: próximo ataque +%d." % [f.nome, f.buff_atq_prox], f.lado, "+%d Atq" % int(p.get("valor", 1)), "buff")
		"escudo":
			f.escudo = 1
			_ev(evs, "%s vai evitar completamente o próximo ataque." % f.nome, f.lado, "Esquiva pronta", "buff")
		"reducao":
			f.reducao = maxi(f.reducao, int(p.get("valor", 1)))
			_ev(evs, "%s passa a receber %d de dano a menos." % [f.nome, f.reducao], f.lado, "Dano −%d" % f.reducao, "buff")
		"estado_def":
			f.estado_def = maxi(f.estado_def, int(p.get("valor", 1)))
			_ev(evs, "%s endurece: Defesa +%d até o fim do combate (agora %d)." % [f.nome, f.estado_def, f.defesa()], f.lado, "+%d Def" % f.estado_def, "buff")
		"def_por_turno":
			f.concha_ativa = true
			f.concha_passo = int(p.get("valor", 1))
			f.concha_max = int(p.get("max", 4))
			_ev(evs, "A concha de %s começa a endurecer: +1 de Defesa ao fim de cada turno dele (até +%d)." % [f.nome, f.concha_max], f.lado, "Concha", "buff")
		"def_dado":
			var r2 := d6()
			_ev(evs, "%s rola %d." % [f.nome, r2], f.lado, "", "rolagem")
			if r2 > f.pedra_def:
				f.pedra_def = r2
			_ev(evs, "Defesa de %s agora %d (bônus de pedra +%d)." % [f.nome, f.defesa(), f.pedra_def], f.lado, "+%d Def" % f.pedra_def, "buff")
		"restaura_def":
			f.recarregar = true
			if f.quebra_def > 0:
				f.quebra_def = 0
			_ev(evs, "%s se recarrega: no fim de cada turno, a Defesa volta para %d." % [f.nome, f.defesa()], f.lado, "Recarregar", "buff")
		"imune_dado":
			var r3 := d6()
			_ev(evs, "%s rola %d." % [f.nome, r3], f.lado, "", "rolagem")
			if r3 >= int(p.get("min", 5)):
				f.imune = true
				_ev(evs, "%s fica imune a dano até o próximo turno!" % f.nome, f.lado, "Imune", "buff")
			else:
				_ev(evs, "O ritmo falhou desta vez.", f.lado, "Falhou", "info")
		"guarda_punch":
			var m := f.marcadores
			f.marcadores = 0
			_ev(evs, "%s devolve %d de dano (1 por marcador)." % [f.nome, m], alvo.lado, "", "info")
			_dano(alvo, m, "direto", evs)
		"ninho":
			if f.vida < f.vida_max:
				_curar(f, 1, evs)
			else:
				f.ninho_def += 1
				_ev(evs, "%s aquece o ninho: Defesa +1 (agora %d)." % [f.nome, f.defesa()], f.lado, "+1 Def", "buff")
		_:
			push_warning("Passo de efeito desconhecido: %s" % p["t"])


## Especial vale a pena agora? (IA do selvagem e sugestão)
func especial_util(f: Fighter) -> bool:
	var alvo := oponente(f)
	for p in f.especial()["passos"]:
		match p["t"]:
			"cura", "cura_dado":
				return f.vida < f.vida_max
			"reducao":
				return f.reducao == 0
			"estado_def":
				return f.estado_def == 0
			"escudo":
				return f.escudo == 0
			"def_por_turno":
				return not f.concha_ativa
			"restaura_def":
				return not f.recarregar or f.quebra_def > 0
			"def_dado":
				return f.pedra_def < 5
			"quebra_def":
				return alvo.quebra_def < int(p.get("max", 99))
			"guarda_punch":
				return f.marcadores > 0
			"cresce":
				return f.cresce < int(p.get("max", 4))
	return true


## IA do selvagem: especial quando carregado e útil; senão, ataque.
func acao_selvagem() -> Dictionary:
	if selvagem.carga >= selvagem.carga_max and especial_util(selvagem):
		var e: Dictionary = selvagem.especial().duplicate()
		e["especial"] = true
		return e
	return ATAQUE_BASICO


## Valor esperado de dano de uma ação contra o alvo (para sugestão/autoteste).
func dano_esperado(f: Fighter, alvo: Fighter, acao: Dictionary) -> float:
	var tot := 0.0
	var red := alvo.reducao
	for p in acao["passos"]:
		match p["t"]:
			"ataque":
				var atk := f.ataque_atual()
				var dv := maxi(0, alvo.defesa() - int(p.get("ignora_def", 0)))
				var s := 0.0
				for a in range(1, 7):
					for d in range(1, 7):
						var dmg := maxi(0, a + atk - d - dv) + int(p.get("dano_extra", 0))
						s += maxi(0, dmg - red)
				tot += s / 36.0
			"direto":
				tot += maxi(0, int(p.get("dano", 1)) - red)
			"perda_vida":
				tot += int(p.get("valor", 1))
			"guarda_punch":
				tot += maxi(0, f.marcadores - red)
			"quebra_def":
				if alvo.quebra_def < int(p.get("max", 99)):
					tot += 0.8
	return tot


## Política simples para autoteste (simula um jogador razoável).
func sugestao_aliado() -> int:
	var cmds := comandos_aliado()
	var esp: Dictionary = cmds[3]
	if pode_usar(aliado, esp)["ok"] and especial_util(aliado):
		var e_dano := dano_esperado(aliado, selvagem, esp)
		var tem_passo_dano := false
		for p in esp["passos"]:
			if p["t"] in PASSOS_DANO:
				tem_passo_dano = true
		if not tem_passo_dano or e_dano >= 1.0:
			return 3
	var melhor := 0
	var melhor_v := -1.0
	for i in 3:
		var v := dano_esperado(aliado, selvagem, cmds[i])
		if v > melhor_v:
			melhor_v = v
			melhor = i
	if melhor_v < 0.5:
		# nada causa dano: prepare-se
		return 2
	# Última ação do turno, sem chance de vencer agora e sob risco: defenda-se.
	if acoes_restantes == 1 and melhor_v < selvagem.vida:
		var tem_def := false
		for p in cmds[2]["passos"]:
			if p["t"] == "buff_def":
				tem_def = true
		var risco := dano_esperado(selvagem, aliado, ATAQUE_BASICO) * acoes_por_turno
		if tem_def and aliado.buff_def_temp == 0 and risco >= aliado.vida * 0.5:
			return 2
	return melhor
