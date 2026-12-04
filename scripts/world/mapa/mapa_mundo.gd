@tool
class_name MapaMundo
extends Node2D
## Cena editável do mapa do mundo (scenes/mapa/mundo.tscn).
## O jogo lê esta cena em vez de gerar o mapa por código (config.json → "mapa_editavel": true).
##
## Camadas (TileMapLayer — pinte com a paleta "TileMap" embaixo):
##   Terreno  : paredão, chão, trilha, capim, gramado, água
##   Biomas   : de qual bioma é cada bloco (cor por cima, meio transparente)
##   Objetos  : árvore, pedra, cristal, arbusto (cada um ocupa um bloco e bloqueia a passagem)
##   CercasV / CercasH : cercas e portões nas bordas entre blocos (vertical / horizontal)
## Nós (arraste no editor; a posição é arredondada para o bloco):
##   Predios, ObjetosCidade, NPCs, Placas, Pontos (Inicio, Centro, Centros/<bioma>), PontosFauns

const T := 64

@export var largura := 256
@export var raio_cidade := 22.0
@export_group("Visualização no editor")
@export var mostrar_biomas := true:
	set(v):
		mostrar_biomas = v
		var n := get_node_or_null("Biomas")
		if n: n.visible = v
