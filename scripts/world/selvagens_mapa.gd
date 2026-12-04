class_name SelvagensMapa
extends Node
## Fauns selvagens visíveis andando pelos biomas liberados (no lugar dos encontros no capim).
## Alguns são agressivos: ao ver o explorador, vêm atrás e começam a luta.
## Os outros só lutam se o jogador chegar perto e escolher "Lutar".
## Valores em data/config.json → batalha_campo (provisórios).

const T := 64.0

var w  # world.gd
var cfg: Dictionary
var lista: Array = []   # [{a: Actor, id, nivel, bioma, agressivo, casa: Vector2, alvo: Vector2, espera, calmo}]
var _t_aparecer := 0.0
var _rng := RandomNumberGenerator.new()


func setup(p_w) -> void:
	w = p_w
	cfg = GameData.cfg("batalha_campo", {})
	_rng.randomize()


func c(chave: String, padrao = 0.0):
	return cfg.get(chave, padrao)


func _process(dt: float) -> void:
	if w == null or w.jogador == null:
		return
	var em_luta: bool = w.batalha != null and w.batalha.ativa
	_t_aparecer -= dt
	if _t_aparecer <= 0.0 and not em_luta:
		_t_aparecer = float(c("intervalo_aparecer_s", 2.5))
		_limpar_longe()
		if lista.size() < int(c("max_selvagens", 7)):
			_aparecer()
	for s in lista:
		if not is_instance_valid(s["a"]):
			continue
		if em_luta and w.batalha.selvagem_ator == s["a"]:
			continue
		_mover(s, dt, em_luta)
	_atualizar_interacao()


# ---------------- aparecer / sumir ----------------
func _aparecer() -> void:
	var pj: Vector2 = w.jogador.position
	var r := float(c("raio_aparecer", 900))
	var pontos: Array = w.g.pontos_fauns
	if not pontos.is_empty():
		_aparecer_em_ponto(pontos, pj, r)
		return
	for _tentativa in 12:
		var ang := _rng.randf() * TAU
		var dist := _rng.randf_range(r * 0.55, r)
		var p := pj + Vector2(cos(ang), sin(ang)) * dist
		var t := Vector2i(floori(p.x / T), floori(p.y / T))
		var bid: String = w._bid(t.x, t.y)
		if bid == "" or bid == "cidade" or bid == "mar" or not Game.liberado(bid):
			continue
		if not w.livre(p) or GameData.bioma(bid).is_empty():
			continue
		_criar(p, bid)
		return


## Mapa editável com "PontosFauns": só aparecem perto desses pontos (até o máximo de cada um).
func _aparecer_em_ponto(pontos: Array, pj: Vector2, r: float) -> void:
	var perto: Array = []
	for i in pontos.size():
		var pt: Dictionary = pontos[i]
		if pt["pos"].distance_to(pj) > r + pt["raio"]:
			continue
		var n := 0
		for s in lista:
			if s.get("ponto", -1) == i:
				n += 1
		if n < int(pt["maximo"]):
			perto.append(i)
	if perto.is_empty():
		return
	var i: int = perto[_rng.randi_range(0, perto.size() - 1)]
	var pt2: Dictionary = pontos[i]
	for _tentativa in 12:
		var ang := _rng.randf() * TAU
		var p: Vector2 = pt2["pos"] + Vector2(cos(ang), sin(ang)) * _rng.randf_range(0.0, pt2["raio"])
		if p.distance_to(pj) < 260.0:
			continue
		var t := Vector2i(floori(p.x / T), floori(p.y / T))
		var bid: String = w._bid(t.x, t.y)
		if bid == "" or bid == "cidade" or bid == "mar" or not Game.liberado(bid) or not w.livre(p) or GameData.bioma(bid).is_empty():
			continue
		_criar(p, bid)
		lista[-1]["ponto"] = i
		return


func _criar(p: Vector2, bid: String) -> void:
	var id := GameData.sortear_selvagem(bid, _rng)
	var ds: Dictionary = GameData.faun(id)
	var a := Actor.new()
	var alt := GameData.altura_faun(id, w.altura_parceiro)
	a.largura_max = alt * 1.45
	a.espelhar_base = GameData.olha_esquerda(id)
	a.setup(GameData.tex(ds["arte"]), alt)
	a.position = p
	a.name = "Selvagem_%s" % id
	a.set_meta("faun_id_selvagem", id)
	a.modulate.a = 0.0
	w.mundo.add_child(a)
	a.definir_prof(w.escala_em(p.y))
	a.create_tween().tween_property(a, "modulate:a", 1.0, 0.5)
	var nivel := Progressao.sortear_nivel(Game.nivel_de(Game.inicial_id), _rng)
	lista.append({"a": a, "id": id, "nivel": nivel, "bioma": bid,
		"agressivo": _rng.randf() < float(c("chance_agressivo", 0.5)),
		"casa": p, "alvo": p, "espera": _rng.randf_range(0.5, 2.5), "calmo": 0.0})


func _limpar_longe() -> void:
	var pj: Vector2 = w.jogador.position
	for s in lista.duplicate():
		if not is_instance_valid(s["a"]):
			lista.erase(s)
		elif s["a"].position.distance_to(pj) > float(c("raio_sumir", 1400)):
			s["a"].queue_free()
			lista.erase(s)


func remover(a: Actor) -> void:
	for s in lista.duplicate():
		if s["a"] == a:
			lista.erase(s)
	if is_instance_valid(a):
		var tw := a.create_tween()
		tw.tween_property(a, "modulate:a", 0.0, 0.5)
		tw.tween_callback(a.queue_free)


func dados(a: Actor) -> Dictionary:
	for s in lista:
		if s["a"] == a:
			return s
	return {}


## Depois de uma fuga o selvagem fica calmo por um tempo e se afasta.
func acalmar(a: Actor, segundos: float = 8.0) -> void:
	var s := dados(a)
	if s.is_empty():
		return
	s["calmo"] = segundos
	var longe: Vector2 = a.position + (a.position - w.jogador.position).normalized() * 260.0
	s["alvo"] = longe


# ---------------- andar / perseguir ----------------
func _mover(s: Dictionary, dt: float, em_luta: bool) -> void:
	var a: Actor = s["a"]
	s["calmo"] = maxf(0.0, s["calmo"] - dt)
	var pj: Vector2 = w.jogador.position
	var dist := a.position.distance_to(pj)
	var bioma_ok: bool = w._bid(floori(pj.x / T), floori(pj.y / T)) == s["bioma"]
	var perseguir: bool = s["agressivo"] and s["calmo"] <= 0.0 and not em_luta and bioma_ok \
		and dist < float(c("raio_visao_agressivo", 300)) and not Game.bloqueado() and not w._em_cena
	var vel := float(c("vel_selvagem", 150))
	if perseguir:
		if not a.has_meta("viu"):
			a.set_meta("viu", true)
			a.pular()
			_exclamar(a)
		s["alvo"] = pj
		vel = float(c("vel_selvagem_perseguir", 200))
		if dist < 70.0:
			w.iniciar_batalha(a, s)
			return
	else:
		if a.has_meta("viu"):
			a.remove_meta("viu")
		s["espera"] -= dt
		if a.position.distance_to(s["alvo"]) < 8.0 or s["espera"] <= -6.0:
			if s["espera"] <= 0.0:
				var ang := _rng.randf() * TAU
				s["alvo"] = s["casa"] + Vector2(cos(ang), sin(ang)) * _rng.randf_range(40.0, 180.0)
				s["espera"] = _rng.randf_range(1.2, 3.5)
			a.andando = false
			return
	var d: Vector2 = s["alvo"] - a.position
	if d.length() < 6.0:
		a.andando = false
		return
	var passo := d.normalized() * vel * dt
	var novo := a.position + passo
	var bid_novo: String = w._bid(floori(novo.x / T), floori(novo.y / T))
	if w.livre(novo) and bid_novo == s["bioma"]:
		a.position = novo
		a.andando = true
		a.olhar(passo.x)
		a.set_meta("olhar_para", a.position + passo)
		a.definir_prof(w.escala_em(a.position.y))
	else:
		s["alvo"] = s["casa"]
		s["espera"] = 0.6
		a.andando = false


func _exclamar(a: Actor) -> void:
	var ex := UIKit.label("!", 48, UIKit.DOURADO, true)
	ex.z_index = 60
	w._hud.add_child(ex)
	var tw := ex.create_tween()
	tw.tween_method(func(t: float):
		if is_instance_valid(a):
			var p: Vector2 = w.projetar.call(a.position, 1.9) if w.projetar.is_valid() else (w.get_viewport().get_canvas_transform() * (a.position + Vector2(0, -a.altura - 30)))
			ex.position = p - Vector2(10, 40 + 10 * sin(t * PI)), 0.0, 1.0, 0.9)
	tw.tween_callback(ex.queue_free)


# ---------------- lutar com um pacífico ----------------
var _perto: Dictionary = {}


func _atualizar_interacao() -> void:
	_perto = {}
	if w.batalha != null and w.batalha.ativa:
		return
	var pj: Vector2 = w.jogador.position
	var md := 120.0
	for s in lista:
		if is_instance_valid(s["a"]) and s["a"].position.distance_to(pj) < md and s["calmo"] <= 0.0:
			md = s["a"].position.distance_to(pj)
			_perto = s


func interativo() -> Dictionary:
	if _perto.is_empty():
		return {}
	var s: Dictionary = _perto
	var nome: String = GameData.faun(s["id"])["nome"]
	return {"id": "lutar_selvagem", "pos": s["a"].position, "raio": 9999.0,
		"rotulo": "Lutar: %s Nv %d" % [nome, int(s["nivel"])],
		"acao": func(): w.iniciar_batalha(s["a"], s)}
