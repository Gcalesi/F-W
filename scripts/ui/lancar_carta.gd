class_name LancarCarta
extends CanvasLayer
## Animação da Cartinha Faun voando do explorador até o alvo (posições de tela), girando.
## Uso: var lc := LancarCarta.voar(pai, de, ate, "carta_azul"); await lc.chegou

signal chegou

var de := Vector2.ZERO
var ate := Vector2.ZERO
var item := ""


static func voar(pai: Node, p_de: Vector2, p_ate: Vector2, p_item: String) -> LancarCarta:
	var l := LancarCarta.new()
	l.de = p_de
	l.ate = p_ate
	l.item = p_item
	pai.add_child(l)
	return l


func _ready() -> void:
	layer = 11
	var arte: String = Captura.info(item).get("arte", "")
	var c := TextureRect.new()
	c.texture = GameData.tex(arte)
	c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	c.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	c.size = Vector2(54, 74)
	c.pivot_offset = c.size / 2.0
	c.position = de - c.size / 2.0
	add_child(c)
	var meio := (de + ate) / 2.0 + Vector2(0, -minf(160.0, de.distance_to(ate) * 0.35))
	var dur := clampf(de.distance_to(ate) / 900.0, 0.35, 0.8)
	var tw := create_tween()
	tw.tween_method(func(t: float):
		var q := de.lerp(meio, t).lerp(meio.lerp(ate, t), t)
		c.position = q - c.size / 2.0
		c.rotation = t * TAU * 2.0
		c.scale = Vector2.ONE * lerpf(1.0, 0.7, t), 0.0, 1.0, dur)
	await tw.finished
	# clarão
	var cor := Color(String(Captura.info(item).get("cor", "#ffffff")))
	var f := ColorRect.new()
	f.color = Color(cor, 0.0)
	f.size = Vector2(1280, 720)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	var tw2 := create_tween()
	tw2.tween_property(f, "color:a", 0.45, 0.08)
	tw2.parallel().tween_property(c, "scale", Vector2.ONE * 1.6, 0.15)
	tw2.tween_property(f, "color:a", 0.0, 0.25)
	tw2.parallel().tween_property(c, "modulate:a", 0.0, 0.25)
	await get_tree().create_timer(0.18).timeout
	chegou.emit()
	await tw2.finished
	queue_free()
