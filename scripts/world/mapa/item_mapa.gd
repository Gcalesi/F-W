@tool
extends Sprite2D
## Peça posicionada à mão no mapa editável (prédio, objeto da cidade, NPC ou placa).
## Escolha o "tipo" e a imagem aparece sozinha.

const T := 64
const NPC_ARTE := {"loja": "npc_loja", "trocas": "npc_trocas", "arena": "npc_arena", "jardineira": "npc_jardineira", "exploradora": "npc_exploradora"}

@export_enum("predio", "objeto", "npc", "placa") var categoria := "objeto":
	set(v):
		categoria = v
		_atualizar()
@export var tipo := "":
	set(v):
		tipo = v
		_atualizar()
@export_group("Prédio")
@export var larg := 5:
	set(v):
		larg = v
		queue_redraw()
@export var alt := 3:
	set(v):
		alt = v
		queue_redraw()
@export_group("Objeto")
@export var bloqueia := true
@export var no_chao := false
@export_group("Placa")
@export var bioma := ""


func _ready() -> void:
	_atualizar()


func _atualizar() -> void:
	var caminho := ""
	match categoria:
		"predio":
			caminho = "res://assets/cidade/%s.png" % tipo
		"objeto":
			caminho = ("res://assets/mundo/%s.png" if tipo.begins_with("arvore_") else "res://assets/cidade/%s.png") % tipo
		"npc":
			caminho = "res://assets/cidade/%s.png" % NPC_ARTE.get(tipo, "npc_loja")
		"placa":
			caminho = "res://assets/mapa/placa.png"
	if caminho != "" and ResourceLoader.exists(caminho):
		texture = load(caminho)
	if texture:
		offset = Vector2(0, -texture.get_height() / 2.0) if categoria == "predio" else Vector2(0, -texture.get_height() / 2.0 + 24)
		if categoria == "npc":
			scale = Vector2.ONE * (118.0 / texture.get_height())
		if no_chao:
			offset = Vector2.ZERO
	queue_redraw()


## Bloco do mapa onde a peça está.
func bloco() -> Vector2i:
	if categoria == "predio":
		return Vector2i(roundi(position.x / T - larg / 2.0), roundi(position.y / T) - alt)
	return Vector2i(floori(position.x / T), floori(position.y / T))


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var inv := Vector2(1.0 / scale.x, 1.0 / scale.y)
	if categoria == "predio":
		var r := Rect2(Vector2(-larg / 2.0 * T, -alt * T), Vector2(larg * T, alt * T))
		draw_set_transform(Vector2.ZERO, 0, inv)
		draw_rect(r, Color(1, 0.3, 0.2, 0.18))
		draw_rect(r, Color(1, 0.3, 0.2, 0.9), false, 3)
		draw_circle(Vector2(0, T / 2.0), 10, Color(0.2, 1, 0.4, 0.9))  # porta
	else:
		draw_set_transform(Vector2.ZERO, 0, inv)
		var p := Vector2(posmod(int(position.x), T), posmod(int(position.y), T))
		draw_rect(Rect2(-p, Vector2(T, T)), Color(1, 1, 1, 0.8), false, 2)
