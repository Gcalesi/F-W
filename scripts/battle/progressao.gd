class_name Progressao
extends RefCounted
## Níveis, XP, faixa de níveis dos selvagens, atributos por nível, ascensões e vínculo.
## Todos os números vêm de data/config.json → "progressao" (com estes valores padrão).

const PADRAO := {
	"nivel_inicial": 6,
	"nivel_max": 80,
	"ascensoes": {"Jovem": 20, "Adulto": 45, "Sábio": 80},
	"faixa_inicial_max": 8,        # antes do 1º degrau: selvagens do nível 1 ao 8
	"faixa_primeiro_degrau": 10,   # Faun inicial no nível 10 → selvagens do 1 ao 12
	"faixa_passo": 5,              # depois, a cada 5 níveis do Faun inicial a faixa sobe 5
	"faixa_acima": 2,              # topo da faixa = degrau + 2
	"xp_base": 5.0, "xp_expoente": 1.5,       # XP para subir do nível L: base × L^expoente
	"xp_por_nivel_vitoria": 4.0,               # XP da vitória: 4 × nível do selvagem × fator
	"xp_fator_min": 0.4, "xp_fator_max": 1.6, "xp_fator_expoente": 0.7,
	"xp_equipe": 0.02,             # os outros Fauns da equipe ganham 2%
	"atributo_por_nivel": 0.06,    # atributos × (1 + 0,06 × (nível − 6))
	"vinculo_por_batalha": 1.0,
	"vinculo_bonus_primeiro": 0.10, # o 1º do Bonder anda com você: +10% de vínculo
}


static func cfg(chave: String):
	var ml := Engine.get_main_loop() as SceneTree
	var gd = ml.root.get_node_or_null("GameData") if ml and ml.root else null
	var p: Dictionary = gd.cfg("progressao", {}) if gd else {}
	return p.get(chave, PADRAO[chave])


static func xp_para_subir(nivel: int) -> int:
	return int(round(float(cfg("xp_base")) * pow(nivel, float(cfg("xp_expoente")))))


static func xp_vitoria(nivel_aliado: int, nivel_selvagem: int) -> int:
	var f := pow(float(nivel_selvagem) / maxf(1.0, nivel_aliado), float(cfg("xp_fator_expoente")))
	f = clampf(f, float(cfg("xp_fator_min")), float(cfg("xp_fator_max")))
	return maxi(1, int(round(float(cfg("xp_por_nivel_vitoria")) * nivel_selvagem * f)))


static func multiplicador(nivel: int) -> float:
	return maxf(0.3, 1.0 + float(cfg("atributo_por_nivel")) * (nivel - int(cfg("nivel_inicial"))))


static func atributo(base: int, nivel: int) -> int:
	return maxi(1, int(round(base * multiplicador(nivel))))


## Vínculo vai de 0 a 100. Ele aumenta o XP recebido (e com isso acelera a ascensão).
const VINCULO_MAX := 100.0


static func bonus_xp_vinculo(vinculo: float) -> float:
	var maxb := float(GameData.cfg("demo", {}).get("bonus_xp_vinculo_max", 0.5))
	return clampf(vinculo / VINCULO_MAX, 0.0, 1.0) * maxb


## Forma pelo nível: Bebê → Jovem → Adulto → Sábio.
static func forma(nivel: int) -> String:
	var asc: Dictionary = cfg("ascensoes")
	var atual := "Bebê"
	for nome in ["Jovem", "Adulto", "Sábio"]:
		if nivel >= int(asc[nome]):
			atual = nome
	return atual


## Nível máximo dos selvagens conforme o nível do Faun inicial.
static func faixa_max(nivel_ref: int) -> int:
	var d0 := int(cfg("faixa_primeiro_degrau"))
	if nivel_ref < d0:
		return int(cfg("faixa_inicial_max"))
	var passo := int(cfg("faixa_passo"))
	var degrau := d0 + int((nivel_ref - d0) / passo) * passo
	return mini(int(cfg("nivel_max")), degrau + int(cfg("faixa_acima")))


## Pesos de cada nível da faixa: mais comuns perto do nível do Faun inicial,
## raros no nível 1 e no topo da faixa.
static func pesos(nivel_ref: int) -> Array:
	var topo := faixa_max(nivel_ref)
	var alvo := clampf(nivel_ref - 0.5, 1.0, topo)
	var sigma := maxf(2.2, topo * 0.22)
	var lista: Array = []
	for n in range(1, topo + 1):
		lista.append(exp(-pow(n - alvo, 2) / (2.0 * sigma * sigma)) + 0.04)
	return lista


static func sortear_nivel(nivel_ref: int, rng: RandomNumberGenerator) -> int:
	var w := pesos(nivel_ref)
	var tot := 0.0
	for v in w:
		tot += v
	var r := rng.randf() * tot
	for i in w.size():
		r -= w[i]
		if r <= 0.0:
			return i + 1
	return w.size()
