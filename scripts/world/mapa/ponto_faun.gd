@tool
extends Marker2D
## Ponto onde Fauns selvagens aparecem. Se houver pelo menos um ponto no mapa, os selvagens
## só aparecem perto dos pontos (dentro do raio). Sem nenhum ponto, aparecem em qualquer lugar
## dos biomas liberados (como antes).

@export var raio := 320.0:
	set(v):
		raio = v
		queue_redraw()
@export var maximo := 2  ## quantos selvagens ao mesmo tempo neste ponto


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	draw_circle(Vector2.ZERO, raio, Color(1, 0.55, 0.1, 0.12))
	draw_arc(Vector2.ZERO, raio, 0, TAU, 64, Color(1, 0.55, 0.1, 0.9), 3)
	draw_circle(Vector2.ZERO, 14, Color(1, 0.55, 0.1, 0.95))
