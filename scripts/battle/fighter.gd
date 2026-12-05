class_name Fighter
extends RefCounted
## Estado de um Faun dentro de uma batalha. Sempre recalculado a partir da ficha base.

var id: String
var data: Dictionary
var lado: String  # "aliado" ou "selvagem"
var nome: String
var elemento: String
var nivel := 6

# Ficha base (carta)
var vida_ficha: int
var atq_ficha: int
var def_ficha: int
# Bônus de bioma aplicado (ex.: {"ataque": 3})
var bonus: Dictionary = {}

var vida_max: int
var vida: int
var atq: int
var def_base: int
var carga := 0
var carga_max: int

# Estados de combate
var marcadores := 0        # Guarda Punch
var quebra_def := 0        # Defesa retirada pelo oponente
var buff_def_temp := 0     # até o início do próprio próximo turno
var buff_atq_prox := 0     # próximo ataque com rolagem
var escudo := 0            # evita a próxima ação ofensiva
var reducao := 0           # dano recebido −N
var estado_def := 0        # Duro como Gelo
var concha_ativa := false  # Dureza da Concha
var concha_val := 0
var concha_passo := 1
var concha_max := 4
var pedra_def := 0         # Pedra sobre Pedra
var recarregar := false    # Recarregar (Quivolt)
var imune := false         # Ritmo Jump
var cresce := 0            # Absorver para Crescer
var ninho_def := 0         # Aquecer o Ninho (Defesa)


func setup(p_id: String, p_data: Dictionary, p_lado: String, bioma: Dictionary, p_nivel: int = -1) -> void:
	id = p_id
	data = p_data
	lado = p_lado
	nome = data["nome"]
	elemento = data["elemento"]
	# a ficha (carta) vale para o nível inicial; o nível escala Vida, Ataque e Defesa
	nivel = p_nivel if p_nivel > 0 else int(Progressao.cfg("nivel_inicial"))
	vida_ficha = Progressao.atributo(int(data["vida"]), nivel)
	atq_ficha = Progressao.atributo(int(data["ataque"]), nivel)
	def_ficha = Progressao.atributo(int(data["defesa"]), nivel)
	carga_max = int(data["carga"])
	bonus = {}
	if not bioma.is_empty() and bioma.get("elemento", "") == elemento:
		bonus = (bioma["bonus"][lado] as Dictionary).duplicate()
	vida_max = vida_ficha + int(bonus.get("vida", 0))
	atq = atq_ficha + int(bonus.get("ataque", 0))
	def_base = def_ficha + int(bonus.get("defesa", 0))
	vida = vida_max


## Capa de Bioma: recebe o bônus do bioma atual mesmo sendo de outro elemento (só quem a veste).
func forcar_bioma(bioma: Dictionary) -> bool:
	if bioma.is_empty() or not bonus.is_empty() or not bioma.has("bonus"):
		return false
	bonus = (bioma["bonus"].get(lado, bioma["bonus"].get("aliado", {})) as Dictionary).duplicate()
	vida_max = vida_ficha + int(bonus.get("vida", 0))
	atq = atq_ficha + int(bonus.get("ataque", 0))
	def_base = def_ficha + int(bonus.get("defesa", 0))
	vida = vida_max
	return true


func defesa() -> int:
	return maxi(0, def_base + buff_def_temp + estado_def + concha_val + pedra_def + ninho_def - quebra_def)


func ataque_atual() -> int:
	return atq + buff_atq_prox


func especial() -> Dictionary:
	return data["especial"]


func habilidades() -> Array:
	return data.get("habilidades", [])


func tem_guarda_punch() -> bool:
	for p in especial()["passos"]:
		if p["t"] == "guarda_punch":
			return true
	return false


func estados_texto() -> PackedStringArray:
	var s := PackedStringArray()
	if escudo > 0: s.append("Esquiva pronta")
	if imune: s.append("Imune neste turno")
	if reducao > 0: s.append("Dano −%d" % reducao)
	if buff_def_temp > 0: s.append("Defesa +%d (até o próximo turno)" % buff_def_temp)
	if buff_atq_prox > 0: s.append("Próximo ataque +%d" % buff_atq_prox)
	if estado_def > 0: s.append("Duro como Gelo +%d Def" % estado_def)
	if concha_ativa: s.append("Concha +%d/%d Def" % [concha_val, concha_max])
	if pedra_def > 0: s.append("Pedra +%d Def" % pedra_def)
	if ninho_def > 0: s.append("Ninho +%d Def" % ninho_def)
	if recarregar: s.append("Recarregar ativo")
	if quebra_def > 0: s.append("Defesa −%d" % quebra_def)
	if marcadores > 0: s.append("Marcadores: %d" % marcadores)
	if cresce > 0: s.append("Cresceu %d/4" % cresce)
	return s
