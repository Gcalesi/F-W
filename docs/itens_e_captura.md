# Itens e captura — implementação e decisões

## Onde está
- Regras das Cartinhas: `scripts/systems/captura.gd` (cores, chance, condição) · dados em `data/config.json → itens` e `itens_regras`.
- Estado do jogador: `Game.itens`, `moedas`, `amarelas_obtidas` (teto da campanha), `equipamentos`, `maleta_cargas`, `baus_abertos`, `pasta_ordem`, `liberados`.
- Mapa: `scripts/world/captura_mapa.gd` (lançamento à distância, tecla C / botão Carta), `scripts/world/itens_mapa.gd` (baús, loja, Felps reabastece a Maleta, Binóculos, Bússola e seta guia), `scripts/ui/loja.gd`.
- Batalha (`batalha_campo.gd`): botão Cartinha (C) e Itens (R) com câmera lenta enquanto escolhe; convite pós-vitória com as quatro cores; Protetor e Capa por Faun.
- Aproximação (`menu_aproximacao.gd`): Carinho, Frutinha, Petisco Favorito, Presente, Brinquedo, Diário de Jux, Lançar Cartinha, Lutar.
- Mochila (`faunpedia.gd`): Pasta (organizar por chegada/nome/elemento/nível), Itens (usar ferramentas, equipar Protetor/Capa), Faunpedia (seção Chefes, botão Liberar).
- Chefes viram fichas `chefe_<bioma>` (atributos do Faun-base, nome e arte do chefe) para poder ser capturados e catalogados.
- Testes: `-- --itens-teste` (regras, fontes, coleção, Capa, itens na luta, Frutinha) e `-- --demo-teste` (fluxo completo, inclui Vermelha pós-vitória e chefe capturado com Amarela).

## Guia visual dos ícones (pasta Itens do Drive)
| Referência | Orienta | Uso no jogo |
|---|---|---|
| Icones_Cartihas.png | as 4 cores de Cartinha: moldura dourada, gema central com pata, contorno marrom-escuro | cortada em 4 PNG (`carta_verde/vermelha/azul/amarela`) |
| Icone-Frutinhas.png | fruta cartoon com contorno marrom grosso | `frutinha.png` |
| Saquinho de petiscos | Petisco Favorito | `petisco.png` |
| Argola de Cristal | Brinquedo Faun | `brinquedo.png` |
| Maleta de cuidados | Kit de Cuidados | `kit.png` |
| Maleta de campo do Felps | Maleta de Campo | `maleta.png` |
| Estojo de cartas do Luk | Pasta de Cartinhas | `pasta.png` |
| Protetor, Fragmento, Capa, Binóculos, Bússola, Diário, Faunpedia | um ícone cada | mesmo nome |
- Leitura em inventário: silhueta cheia, contorno escuro contínuo, cor dominante única por item (as quatro cartas se distinguem pela cor do corpo e da gema). Fundos removidos (transparência real); sem luz de cena embutida além da pintura.
- Adotado para o contorno: marrom-escuro das Cartinhas e da Frutinha (pedido do documento). Descartado nesse aspecto: o contorno quase preto/azulado do Fragmento e da Faunpedia — mantidos como estão por serem a arte do Gah, mas são os menos alinhados ao guia.
- Sem arte ainda: **Presente** (só texto) e **baú** (desenho provisório gerado no jogo, `assets/itens/bau.png`).

## Valores provisórios (config, a validar)
- 10 Cartinhas iniciais: 4 Verdes, 3 Vermelhas, 3 Azuis (Amarela nunca no início).
- Outros iniciais: 3 Frutinhas, 3 Petiscos, 1 Presente, Brinquedo, Diário, Binóculos, Bússola, Maleta (3 suprimentos), 1 Kit; 30 moedas.
- Moedas: vitória = 8 + 2 × nível do selvagem. Preços da loja: Verde 25, Vermelha 20, Azul 30, Frutinha 5, Petisco 6, Presente 15, Kit 12, Fragmento 15, Protetor 40, Capa 60. A loja **não** vende Amarela.
- Loot de chefe: 1 Amarela, 2 Azuis, 1 Fragmento, 60 moedas. Loot de minichefe definido (1 Vermelha, 1 Kit, 25 moedas), mas **ainda não há minichefes** no mapa.
- Baús: 4 por bioma liberado, loot sorteado de uma tabela (uma das 8 entradas é uma Amarela).
- Missões dão cartinhas: Amizade → 2 Verdes; Captura em combate → 2 Vermelhas; Selo → 1 Azul + 20 moedas.
- Alcance do lançamento: 420 px (~6,5 tiles). Falha de sorte **consome** a carta; condição não atendida (Verde sem vínculo, Vermelha antes de derrotar) **não** consome.
- Kit: +4 Vida e remove condição · Maleta: +3 Vida OU remove condição, 3 usos, Dr. Felps reabastece na porta do laboratório · Fragmento: corta 60% da recarga da habilidade mais demorada · Protetor: absorve até 3 de dano do próximo golpe, recarrega em 10 s · Brinquedo: +15 vínculo, acalma, intervalo de 45 s por Faun · Petisco após interação positiva: ×1,5 · Diário: seguir a dica ×1,5.
- Câmera lenta (25%) enquanto o menu de cartas/itens está aberto na luta.

## Decisões que precisam de validação
1. **Moedas**: criei uma moeda para a loja funcionar (o documento não define moeda).
2. **Captura de chefe**: Verde exige vínculo máximo, e chefes não têm vínculo hoje (vínculo 0), então a Verde nunca captura chefe. Vermelha só depois de vencê-lo. Azul/Amarela podem ser lançadas no mapa depois do selo aberto ou durante a luta. Capturar o chefe conta como vencê-lo (missão concluída, loot, fim da demo).
3. **Condição negativa**: o combate só tem "defesa quebrada"; Kit e Maleta limpam isso.
4. **Petisco "recupera Vida"**: fora da batalha a vida não é guardada, então o Petisco só dá vínculo (bônus depois de um carinho).
5. **Diário de Jux**: não há pegadas no mapa; o Diário é usado no menu de aproximação e dá a dica pelo temperamento.
6. **Rota da captura**: Verde = rota da amizade (vínculo 100); as outras = rota do combate (vínculo 20, ou o vínculo que o selvagem já tinha, se maior).
7. **Liberar**: o parceiro inicial não pode ser liberado; o Faun liberado fica na Faunpedia como "Liberado".
8. **Jóia Suprema**: só catalogada (arte e regra no config); Mandrushu Temporal e a relação com a jóia de chefe continuam em aberto.
9. **Faunpedia** e **Pasta** aparecem como itens "padrão" na mochila; a conversão em carta acontece na revelação da captura ("Faunpedia: Avistado → Capturado").
