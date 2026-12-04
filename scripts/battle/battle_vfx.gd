class_name BattleVFX
extends Node2D
## Efeitos visuais dos golpes. Cada golpe tem um TIPO (pelo texto da habilidade) e um ELEMENTO
## (cores e partículas). Tipos: investida, projetil, feixe, area, aura, cura, escudo, quebra.
## As funções ofensivas retornam no instante do impacto (para o dano aparecer junto).

const CORES := {
	"raio": [Color("ffe14a"), Color("fffbe0"), Color("ffb000")],
	"agua": [Color("3fa9f5"), Color("d9f3ff"), Color("1d6fd1")],
	"ar": [Color("2fb8e6"), Color("e8fbff"), Color("13658f")],
	"folha": [Color("5cc93a"), Color("d6ff8a"), Color("2f8f1f")],
	"terra": [Color("b8743a"), Color("ecc690"), Color("6e4020")],
	"fogo": [Color("ff6a1a"), Color("ffe066"), Color("c62a10")],
}

static var _tex_brilho: Texture2D
static var _tex_folha: Texture2D

var arena: Node2D


static func tex_brilho() -> Texture2D:
	if _tex_brilho == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var d := Vector2(x - 15.5, y - 15.5).length() / 16.0
				var a := clampf(1.0 - d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * a))
		_tex_brilho = ImageTexture.create_from_image(img)
	return _tex_brilho


static func tex_folha() -> Texture2D:
	if _tex_folha == null:
		var img := Image.create(16, 8, false, Image.FORMAT_RGBA8)
		for y in 8:
			for x in 16:
				var d := Vector2((x - 7.5) / 8.0, (y - 3.5) / 4.0).length()
				img.set_pixel(x, y, Color(1, 1, 1, 1.0 if d < 0.9 else 0.0))
		_tex_folha = ImageTexture.create_from_image(img)
	return _tex_folha


func cor(el: String, i: int = 0) -> Color:
	return CORES.get(el, CORES["terra"])[i]


## Deduz o tipo de golpe a partir da ficha quando a habilidade não traz "vfx".
static func descritor(acao: Dictionary, elemento: String) -> Dictionary:
	var d: Dictionary = acao.get("vfx", {}).duplicate()
	if not d.has("tipo"):
		var ts: Array = []
		for p in acao.get("passos", []):
			ts.append(p["t"])
		if "ataque" in ts:
			d["tipo"] = "investida"
			for p in acao["passos"]:
				if int(p.get("dano_extra", 0)) > 0:
					d["forte"] = true
		elif "direto" in ts or "perda_vida" in ts or "guarda_punch" in ts:
			d["tipo"] = "projetil"
		elif "quebra_def" in ts:
			d["tipo"] = "feixe"
		elif "cura" in ts or "cura_dado" in ts or "cresce" in ts or "ninho" in ts:
			d["tipo"] = "cura"
		elif "escudo" in ts or "imune_dado" in ts or "reducao" in ts or "estado_def" in ts:
			d["tipo"] = "escudo"
		else:
			d["tipo"] = "aura"
	if not d.has("elemento"):
		d["elemento"] = elemento
	return d


static func ofensivo(tipo: String) -> bool:
	return tipo in ["investida", "projetil", "feixe", "area", "quebra"]


# ---------------- utilitários ----------------
func _centro(a: Actor) -> Vector2:
	return a.position + Vector2(0, -a.altura * 0.45)


func _boca(a: Actor, alvo: Actor) -> Vector2:
	var dir := signf(alvo.position.x - a.position.x)
	return a.position + Vector2(dir * a.altura * 0.28, -a.altura * 0.55)


func _particulas(pos: Vector2, ca: Color, cb: Color, qtd: int, vel: Vector2, vida: float, esc: Vector2, grav := Vector2.ZERO, tex: Texture2D = null, spread := 180.0, dir := Vector2.UP) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = qtd
	p.lifetime = vida
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = vel.x
	p.initial_velocity_max = vel.y
	p.gravity = grav
	p.damping_min = 30.0
	p.damping_max = 90.0
	p.scale_amount_min = esc.x
	p.scale_amount_max = esc.y
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.texture = tex
	var g := Gradient.new()
	g.set_color(0, ca)
	g.set_color(1, Color(cb.r, cb.g, cb.b, 0.0))
	p.color_ramp = g
	add_child(p)
	p.emitting = true
	get_tree().create_timer(vida + 0.4).timeout.connect(p.queue_free)
	return p


func _circulo(raio: float, c: Color, n := 28) -> Polygon2D:
	var pol := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in n:
		pts.append(Vector2(cos(TAU * i / n), sin(TAU * i / n)) * raio)
	pol.polygon = pts
	pol.color = c
	return pol


func _clarao(pos: Vector2, c: Color, raio := 40.0, dur := 0.3) -> void:
	var f := _circulo(raio, Color(c.r, c.g, c.b, 0.8))
	f.position = pos
	f.scale = Vector2(0.3, 0.3)
	add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "scale", Vector2(1.6, 1.6), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(f, "modulate:a", 0.0, dur)
	tw.tween_callback(f.queue_free)


func _anel(pos: Vector2, c: Color, rx: float, ry: float, dur := 0.5, larg := 4.0) -> void:
	var l := Line2D.new()
	var pts := PackedVector2Array()
	for i in 33:
		pts.append(Vector2(cos(TAU * i / 32.0) * rx, sin(TAU * i / 32.0) * ry))
	l.points = pts
	l.width = larg
	l.default_color = c
	l.position = pos
	l.scale = Vector2(0.2, 0.2)
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2(1.3, 1.3), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, dur)
	tw.tween_callback(l.queue_free)


func _tremer(forca := 8.0) -> void:
	if arena == null:
		return
	var tw := create_tween()
	for k in 4:
		tw.tween_property(arena, "position", Vector2(randf_range(-forca, forca), randf_range(-forca * 0.5, forca * 0.5)), 0.035)
	tw.tween_property(arena, "position", Vector2.ZERO, 0.05)


func _raio_zigzag(a: Vector2, b: Vector2, c: Color, larg := 7.0, dur := 0.32) -> void:
	var l := Line2D.new()
	l.width = larg
	l.default_color = c
	var nucleo := Line2D.new()
	nucleo.width = larg * 0.4
	nucleo.default_color = Color.WHITE
	add_child(l)
	add_child(nucleo)
	var t := 0.0
	while t < dur:
		var pts := PackedVector2Array([a])
		var n := 7
		var perp := (b - a).orthogonal().normalized()
		for i in range(1, n):
			pts.append(a.lerp(b, float(i) / n) + perp * randf_range(-22, 22))
		pts.append(b)
		l.points = pts
		nucleo.points = pts
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 0.0, 0.15)
	tw.parallel().tween_property(nucleo, "modulate:a", 0.0, 0.15)
	tw.tween_callback(l.queue_free)
	tw.tween_callback(nucleo.queue_free)


# ---------------- impacto por elemento ----------------
func impacto(pos: Vector2, el: String, forte := false) -> void:
	var c0 := cor(el, 0)
	var c1 := cor(el, 1)
	var k := 1.5 if forte else 1.0
	_clarao(pos, c1, 60.0 * k)
	_clarao(pos, Color.WHITE, 26.0 * k, 0.18)
	_tremer(10.0 if forte else 6.0)
	match el:
		"raio":
			_particulas(pos, c1, c0, int(26 * k), Vector2(220, 520), 0.35, Vector2(2, 4))
			for i in 3:
				var ang := randf() * TAU
				_raio_zigzag(pos, pos + Vector2(cos(ang), sin(ang)) * 70 * k, c0, 3.0, 0.2)
		"agua":
			_particulas(pos, c1, c0, int(30 * k), Vector2(180, 380), 0.6, Vector2(0.25, 0.5), Vector2(0, 600), tex_brilho())
			_anel(pos, c1, 60 * k, 24 * k, 0.45)
		"ar":
			_particulas(pos, c0, cor(el, 2), int(24 * k), Vector2(300, 600), 0.35, Vector2(0.3, 0.6), Vector2.ZERO, tex_brilho())
			_anel(pos, cor(el, 2), 70 * k, 40 * k, 0.35, 8.0)
			_anel(pos, c0, 70 * k, 40 * k, 0.35, 4.0)
		"folha":
			_particulas(pos, c1, c0, int(22 * k), Vector2(160, 380), 0.7, Vector2(1.2, 2.0), Vector2(0, 120), tex_folha())
		"terra":
			_particulas(pos, c1, c2(el), int(20 * k), Vector2(200, 420), 0.7, Vector2(4, 8), Vector2(0, 900))
			_particulas(pos + Vector2(0, 30), Color(c1.r, c1.g, c1.b, 0.7), c0, 10, Vector2(40, 120), 0.9, Vector2(1.0, 1.8), Vector2(0, -30), tex_brilho())
		"fogo":
			_particulas(pos, c1, c0, int(28 * k), Vector2(140, 340), 0.55, Vector2(0.4, 0.9), Vector2(0, -260), tex_brilho())
			_particulas(pos, c1, cor(el, 2), int(14 * k), Vector2(200, 420), 0.7, Vector2(2, 3), Vector2(0, 200))


func c2(el: String) -> Color:
	return cor(el, 2)


# ---------------- golpes ----------------
## Corpo a corpo: recua, avança até o oponente, impacto e volta.
func investida(atk: Actor, alvo: Actor, el: String, forte := false) -> void:
	var dir := signf(alvo.position.x - atk.position.x)
	var origem := atk.position
	var contato := alvo.position - Vector2(dir * (alvo.altura * 0.45 + atk.altura * 0.3), 0)
	contato.y = lerpf(origem.y, alvo.position.y, 0.85)
	var tw := create_tween()
	tw.tween_property(atk, "position", origem - Vector2(dir * 24, 0), 0.14).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	var rastro := CPUParticles2D.new()
	rastro.amount = 24
	rastro.lifetime = 0.35
	rastro.local_coords = false
	rastro.texture = tex_brilho()
	rastro.scale_amount_min = 0.8
	rastro.scale_amount_max = 1.5
	rastro.gravity = Vector2(0, -60) if el == "fogo" else Vector2.ZERO
	rastro.position = Vector2(0, -atk.altura * 0.4)
	var g := Gradient.new()
	g.set_color(0, cor(el, 0))
	g.set_color(1, Color(cor(el, 1).r, cor(el, 1).g, cor(el, 1).b, 0.0))
	rastro.color_ramp = g
	atk.add_child(rastro)
	if el == "raio":
		_raio_zigzag(_centro(atk), _centro(alvo), cor(el, 0), 5.0, 0.2)
	var tw2 := create_tween()
	tw2.tween_property(atk, "position", contato, 0.17 if not forte else 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw2.finished
	impacto(_centro(alvo), el, forte)
	if forte:
		_anel(alvo.position, cor(el, 1), 90, 22, 0.5, 5.0)
	rastro.emitting = false
	get_tree().create_timer(0.5).timeout.connect(rastro.queue_free)
	var tw3 := create_tween()
	tw3.tween_interval(0.12)
	tw3.tween_property(atk, "position", origem, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Disparo à distância (rajada, folha, faísca, pedra...).
func projetil(atk: Actor, alvo: Actor, el: String, forte := false) -> void:
	var de := _boca(atk, alvo)
	var para := _centro(alvo)
	var dir := signf(para.x - de.x)
	var tw0 := create_tween()
	tw0.tween_property(atk, "position:x", atk.position.x - dir * 14, 0.1)
	tw0.tween_property(atk, "position:x", atk.position.x, 0.16)
	var n := 3 if el in ["ar", "folha"] else 1
	for i in n:
		var p := Node2D.new()
		p.position = de
		add_child(p)
		var miolo := Sprite2D.new()
		miolo.texture = tex_folha() if el == "folha" else tex_brilho()
		miolo.modulate = cor(el, 1)
		miolo.scale = Vector2(2.8, 2.8) if el != "folha" else Vector2(3.0, 3.0)
		p.add_child(miolo)
		if el != "folha":
			var aura := Sprite2D.new()
			aura.texture = tex_brilho()
			aura.modulate = Color(cor(el, 0).r, cor(el, 0).g, cor(el, 0).b, 0.7)
			aura.scale = Vector2(4.6, 4.6)
			p.add_child(aura)
			p.move_child(aura, 0)
		if el == "ar":
			miolo.visible = false
			for camada in [[cor(el, 2), 11.0], [cor(el, 0), 7.0], [Color.WHITE, 2.5]]:
				var lam := Line2D.new()
				var pts := PackedVector2Array()
				for k in 9:
					var a := -1.1 + 2.2 * k / 8.0
					pts.append(Vector2(cos(a) * 26 * dir, sin(a) * 30))
				lam.points = pts
				lam.width = camada[1]
				lam.default_color = camada[0]
				lam.begin_cap_mode = Line2D.LINE_CAP_ROUND
				lam.end_cap_mode = Line2D.LINE_CAP_ROUND
				p.add_child(lam)
		var tr := CPUParticles2D.new()
		tr.amount = 20
		tr.lifetime = 0.3
		tr.local_coords = false
		tr.texture = tex_brilho()
		tr.scale_amount_min = 0.3
		tr.scale_amount_max = 0.7
		tr.gravity = Vector2.ZERO
		var g := Gradient.new()
		g.set_color(0, cor(el, 0))
		g.set_color(1, Color(1, 1, 1, 0))
		tr.color_ramp = g
		p.add_child(tr)
		var arco := -50.0 if el in ["terra", "fogo"] else -15.0
		var dur := 0.34
		var off := Vector2(0, (i - 1) * 18)
		var tw := create_tween()
		tw.tween_method(func(t: float):
			p.position = de.lerp(para + off, t) + Vector2(0, arco * sin(t * PI))
			miolo.rotation += 0.5 if el in ["folha", "terra"] else 0.0, 0.0, 1.0, dur)
		tw.tween_callback(func():
			tr.emitting = false
			miolo.visible = false
			if p.get_child_count() > 2:
				p.get_child(0).visible = false
			get_tree().create_timer(0.4).timeout.connect(p.queue_free))
		if i < n - 1:
			await get_tree().create_timer(0.08).timeout
		else:
			await tw.finished
	impacto(para, el, forte)


## Raio/jato/sucção contínuo do atacante até o alvo.
func feixe(atk: Actor, alvo: Actor, el: String, forte := false) -> void:
	var de := _boca(atk, alvo)
	var para := _centro(alvo)
	if el == "raio":
		_raio_zigzag(de, para, cor(el, 0), 11.0, 0.4)
		await get_tree().create_timer(0.12).timeout
	else:
		var l := Line2D.new()
		l.points = PackedVector2Array([de, para])
		l.default_color = cor(el, 0)
		l.width = 2.0
		l.begin_cap_mode = Line2D.LINE_CAP_ROUND
		l.end_cap_mode = Line2D.LINE_CAP_ROUND
		var nucleo := Line2D.new()
		nucleo.points = l.points
		nucleo.default_color = cor(el, 1)
		nucleo.width = 1.0
		add_child(l)
		add_child(nucleo)
		var larg := 30.0 if el == "agua" else 20.0
		var tw := create_tween()
		tw.tween_property(l, "width", larg, 0.12)
		tw.parallel().tween_property(nucleo, "width", larg * 0.4, 0.12)
		tw.tween_interval(0.22)
		tw.tween_property(l, "modulate:a", 0.0, 0.18)
		tw.parallel().tween_property(nucleo, "modulate:a", 0.0, 0.18)
		tw.tween_callback(l.queue_free)
		tw.tween_callback(nucleo.queue_free)
		# gotas/partículas ao longo do feixe
		var dirv := (para - de).normalized()
		_particulas(de, cor(el, 1), cor(el, 0), 24, Vector2(500, 800), 0.4, Vector2(0.2, 0.5), Vector2(0, 200 if el == "agua" else 0), tex_brilho(), 6.0, dirv)
		await get_tree().create_timer(0.16).timeout
	impacto(para, el, forte)


## Efeito que surge no próprio alvo (explosão, tornado, raízes, gêiser, pedras, raio do céu).
func area(atk: Actor, alvo: Actor, el: String, forte := false) -> void:
	var p := alvo.position
	var cen := _centro(alvo)
	var tw0 := create_tween()
	tw0.tween_property(atk, "scale", Vector2(1.08, 0.92), 0.12)
	tw0.tween_property(atk, "scale", Vector2.ONE, 0.15)
	_anel(p, cor(el, 0), 90, 22, 0.4, 3.0)
	await get_tree().create_timer(0.18).timeout
	match el:
		"raio":
			_raio_zigzag(Vector2(p.x + randf_range(-30, 30), -20), cen, cor(el, 0), 8.0, 0.3)
			await get_tree().create_timer(0.1).timeout
		"fogo":
			_particulas(cen, cor(el, 1), cor(el, 0), 46, Vector2(160, 420), 0.7, Vector2(0.6, 1.4), Vector2(0, -200), tex_brilho())
			_anel(cen, cor(el, 1), 110, 70, 0.5, 6.0)
		"ar":
			var tor := CPUParticles2D.new()
			tor.position = p
			tor.amount = 60
			tor.lifetime = 0.8
			tor.one_shot = true
			tor.explosiveness = 0.3
			tor.emission_shape = CPUParticles2D.EMISSION_SHAPE_RING
			tor.emission_ring_radius = 55.0
			tor.emission_ring_inner_radius = 40.0
			tor.orbit_velocity_min = 1.2
			tor.orbit_velocity_max = 1.6
			tor.gravity = Vector2(0, -420)
			tor.texture = tex_brilho()
			tor.scale_amount_min = 0.4
			tor.scale_amount_max = 0.8
			var g := Gradient.new()
			g.set_color(0, cor(el, 0))
			g.set_color(1, Color(cor(el, 1).r, cor(el, 1).g, cor(el, 1).b, 0.0))
			tor.color_ramp = g
			add_child(tor)
			tor.emitting = true
			get_tree().create_timer(1.3).timeout.connect(tor.queue_free)
			for k in 3:
				_anel(p - Vector2(0, 40 + k * 45), cor(el, 2), 50 + k * 18, 14 + k * 5, 0.6, 9.0)
				_anel(p - Vector2(0, 40 + k * 45), cor(el, 0), 50 + k * 18, 14 + k * 5, 0.6, 5.0)
			await get_tree().create_timer(0.25).timeout
		"folha", "terra":
			var cor_esp := cor(el, 0) if el == "folha" else cor(el, 2)
			for k in 6:
				var esp := Polygon2D.new()
				var larg := randf_range(14, 24)
				var alt := randf_range(70, 130) * (1.3 if forte else 1.0)
				esp.polygon = PackedVector2Array([Vector2(-larg, 0), Vector2(0, -alt), Vector2(larg, 0)])
				esp.color = cor_esp
				esp.position = p + Vector2(randf_range(-70, 70), randf_range(-6, 10))
				esp.scale = Vector2(1, 0)
				add_child(esp)
				var tw := esp.create_tween()
				tw.tween_property(esp, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_interval(0.35)
				tw.tween_property(esp, "scale", Vector2(1, 0), 0.2)
				tw.tween_callback(esp.queue_free)
			await get_tree().create_timer(0.12).timeout
		"agua":
			var col := Polygon2D.new()
			col.polygon = PackedVector2Array([Vector2(-36, 0), Vector2(-26, -180), Vector2(26, -180), Vector2(36, 0)])
			col.color = Color(cor(el, 0).r, cor(el, 0).g, cor(el, 0).b, 0.75)
			col.position = p
			col.scale = Vector2(1, 0)
			add_child(col)
			var tw2 := col.create_tween()
			tw2.tween_property(col, "scale", Vector2.ONE, 0.15)
			tw2.tween_interval(0.25)
			tw2.tween_property(col, "modulate:a", 0.0, 0.25)
			tw2.tween_callback(col.queue_free)
			_particulas(p - Vector2(0, 170), cor(el, 1), cor(el, 0), 30, Vector2(120, 260), 0.8, Vector2(0.3, 0.6), Vector2(0, 700), tex_brilho())
			await get_tree().create_timer(0.12).timeout
	impacto(cen, el, forte)


## Preparo: anel no chão e energia subindo pelo corpo.
func aura(a: Actor, el: String) -> void:
	_anel(a.position, cor(el, 2), 85, 20, 0.6, 9.0)
	_anel(a.position, cor(el, 1), 85, 20, 0.6, 4.0)
	var p := _particulas(a.position - Vector2(0, a.altura * 0.3), cor(el, 0), cor(el, 1), 60, Vector2(40, 120), 0.9, Vector2(0.6, 1.1), Vector2(0, -260), tex_folha() if el == "folha" else tex_brilho(), 40.0, Vector2.UP)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(a.altura * 0.35, a.altura * 0.3)
	p.explosiveness = 0.4
	var tw := create_tween()
	tw.tween_property(a, "modulate", Color(1.5, 1.4, 1.1), 0.15)
	tw.tween_property(a, "modulate", Color.WHITE, 0.35)
	if el == "raio":
		for i in 2:
			var x := randf_range(-30, 30)
			_raio_zigzag(a.position + Vector2(x, -a.altura), a.position + Vector2(-x, -10), cor(el, 0), 3.0, 0.2)
	await get_tree().create_timer(0.45).timeout


## Recuperação: brilhos claros subindo.
func cura(a: Actor, el: String) -> void:
	var p := _particulas(a.position - Vector2(0, a.altura * 0.2), Color("7cf27a"), Color(0.9, 1.0, 0.85), 50, Vector2(30, 90), 1.0, Vector2(0.6, 1.0), Vector2(0, -180), tex_brilho(), 30.0, Vector2.UP)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(a.altura * 0.35, a.altura * 0.25)
	p.explosiveness = 0.3
	_anel(a.position, Color("2f8f1f"), 80, 20, 0.7, 9.0)
	_anel(a.position, Color("b8ff9a"), 80, 20, 0.7, 4.0)
	await get_tree().create_timer(0.5).timeout


## Defesa/esquiva: bolha (ou nuvem de fumaça no Fogo) ao redor do Faun.
func escudo(a: Actor, el: String) -> void:
	var cen := _centro(a)
	if el == "fogo":
		for k in 3:
			_particulas(cen + Vector2(randf_range(-30, 30), randf_range(-20, 20)), Color(0.75, 0.72, 0.7, 0.9), Color(0.4, 0.38, 0.36), 16, Vector2(30, 90), 1.1, Vector2(2.0, 3.4), Vector2(0, -30), tex_brilho())
	else:
		var r := a.altura * 0.62
		var bolha := _circulo(r, Color(cor(el, 0).r, cor(el, 0).g, cor(el, 0).b, 0.22), 36)
		bolha.position = cen
		bolha.scale = Vector2(0.2, 0.2)
		add_child(bolha)
		var borda := Line2D.new()
		var pts := PackedVector2Array()
		for i in 37:
			pts.append(Vector2(cos(TAU * i / 36.0), sin(TAU * i / 36.0)) * r)
		borda.points = pts
		borda.width = 4.0
		borda.default_color = cor(el, 1)
		bolha.add_child(borda)
		var tw := bolha.create_tween()
		tw.tween_property(bolha, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.5)
		tw.tween_property(bolha, "modulate:a", 0.0, 0.3)
		tw.tween_callback(bolha.queue_free)
	await get_tree().create_timer(0.5).timeout


## Defesa do alvo se partindo em cacos.
func quebra(alvo: Actor, el: String) -> void:
	var cen := _centro(alvo)
	for k in 6:
		var caco := Polygon2D.new()
		caco.polygon = PackedVector2Array([Vector2(0, -14), Vector2(10, 4), Vector2(-8, 8)])
		caco.color = Color("7fb5ff")
		caco.position = cen + Vector2(randf_range(-30, 30), randf_range(-30, 30))
		add_child(caco)
		var alvo_p := caco.position + Vector2(randf_range(-60, 60), randf_range(40, 120))
		var tw := caco.create_tween()
		tw.tween_property(caco, "position", alvo_p, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(caco, "rotation", randf_range(-4, 4), 0.6)
		tw.parallel().tween_property(caco, "modulate:a", 0.0, 0.6)
		tw.tween_callback(caco.queue_free)
	await get_tree().create_timer(0.2).timeout


## Executa o golpe descrito. Ofensivos retornam no impacto; os de suporte, ao fim do efeito.
func tocar(d: Dictionary, atk: Actor, alvo: Actor) -> void:
	var el: String = d.get("elemento", "terra")
	var forte: bool = d.get("forte", false)
	match d.get("tipo", "investida"):
		"investida": await investida(atk, alvo, el, forte)
		"projetil": await projetil(atk, alvo, el, forte)
		"feixe": await feixe(atk, alvo, el, forte)
		"area": await area(atk, alvo, el, forte)
		"quebra": await quebra(alvo, el)
		"aura": await aura(atk, el)
		"cura": await cura(atk, el)
		"escudo": await escudo(atk, el)
		_: await investida(atk, alvo, el, forte)
