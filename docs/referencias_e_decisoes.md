# Faun World · Demo 2.5D — referências de arte e decisões

## 1. Catálogo das referências (o que cada uma orienta)

| Referência | Onde está | Orienta |
|---|---|---|
| Artes aprovadas dos Fauns (Bebê/Jovem/Adulto/Sábio) | `Faun-World-Assets/Fauns/<elemento>` → `assets/fauns/` | **Silhueta e proporção** de cada forma (bebê redondo e cabeçudo; jovem esguio em pose de ação; adulto robusto; sábio com aura/halo). **Cor**: preservada exatamente (só o fundo é removido). **Acabamento**: cartoon colorido, contorno marrom-escuro, sombras em cor contrastante. |
| Formas Supremo / Temporal | `assets/fauns/progressao/*_supremo*.png`, `*_temporal.png` | Paleta dos Supremos (dourado, marfim, ciano, violeta, magenta, azul-marinho); usadas como chefes. |
| Chefes (Tyrex, Alebrasa) | `Faun-World-Assets/Fauns/BOSS` → `assets/chefes/` | Silhueta de chefe: maior, mais angulosa, com aura do elemento. Escala no mapa ×1,6 de um Adulto. |
| Joia Suprema | `Faun-World-Assets/Itens` → `assets/itens/joia_suprema.png` | Arte própria do item; paleta dos Supremos. |
| Tiles, árvores, objetos e fundos de batalha por bioma | `assets/mundo`, `assets/biomas` | Cor e luz de cada bioma; o chão e a vegetação seguem a paleta do bioma, os Fauns ficam por cima sem receber tinta. |
| Cidade Central (kits) e HUD de referência | `assets/cidade`, mockups do Gah | Prédios cartoon com contorno; HUD em painéis grafite com abas coloridas. |
| Referências de jogo: FF XII e Monster Hunter Stories 3 | — | Câmera de cima em ¾, luta no próprio mapa, criaturas soltas no mundo. Só referência de experiência: nenhuma arte desses jogos é usada. |

**Revisão dentro do jogo** (critérios usados nas capturas): o Faun é legível em ¾ (silhueta clara contra o chão), mantém as cores da arte aprovada, a sombra fica no chão e a luz da engine não escurece a ilustração.

## 2. Conflitos e escolhas

- **"Ancião" × "Sábio"**: o documento diz Ancião; o Gah corrigiu para **Sábio**. Adotado: Sábio.
- **Iluminação feita pela engine × cores preservadas**: o efeito de volume escurecia as artes e foi recusado pelo Gah. Adotado: luz da engine no cenário e nos modelos 3D; nas ilustrações dos Fauns, só a sombra no chão, para não alterar as cores.
- **Tyrex**: arte nova (05/12/2026) com fundo liso, já sem o quadriculado. Olha para a direita (`olha` no config do chefe).

## 3. Decisões delegadas ("você decide")

- **Personalidades** (sorteadas por indivíduo): Tranquilo 35% (ignora o explorador), Curioso 25% (chega perto, vínculo ×1,3), Arisco 20% (se afasta, vínculo ×0,6), Hostil 20% (ataca ao perceber, vínculo ×0,35 e pode se irritar e atacar).
- **Vínculo com selvagens**: carinho +10 (espera 2,5 s), petisco +18, fruta +25, presente +45, sempre × personalidade. Itens iniciais: 5 petiscos, 3 frutas, 1 presente, 5 cartas.
- **Captura**: vínculo 100 → a carta recruta (vínculo 100). Vitória → a carta captura (vínculo 20). Nas duas rotas o nível é o mesmo.
- **Vínculo → XP**: +0,5% de XP por ponto de vínculo (até +50% no vínculo 100). O resultado da luta mostra o XP base e o bônus do vínculo.
- **Combate**: recarga 0,45 s no ataque e 3 s nas habilidades; esquiva com 0,32 s de invulnerabilidade; aviso dos golpes inimigos de 0,75 s, com marca vermelha no chão. Na 1ª luta, o primeiro golpe do inimigo deixa o tempo mais lento até você esquivar.
- **Zona de batalha**: círculo de raio 480 em volta do encontro. Os outros Fauns ficam fora dele e seguem a vida, base para o multiplayer.
- **Puzzle do selo**: 3 pedestais (☾ ☀ ★) e uma placa com o enigma da ordem. Só responde depois das duas missões de captura e só à energia de um Faun **nativo do bioma** (mesmo elemento) que esteja na equipe. A ordem errada reinicia o selo.
- **Chefes por bioma**: Floresta → Bocarraiz · Vale → Tyrex · Lagoa → Abissírio Temporal · Penhascos → Nubrak Sábio · Caldeira → Alebrasa · Cânion → Bräunt.
  - O nível é o do Faun mais forte da equipe +2, a vida é ×3 e ganham o bônus de chefe do bioma.
  - Os Fauns entram um por vez; se um cair, você escolhe o próximo.
- Todos os valores ficam em `data/config.json` → `demo` e `batalha_campo`.
- **Ajuste de poder**: a regra Ataque − Defesa (que pode dar 0) deixava alguns confrontos impossíveis. Exemplo: Cotilim (Ataque 2) contra o chefe da Lagoa (Defesa 12) não tirava nenhum dano. Para seguir o requisito "poder ajustado ao poder dos Fauns do jogador", nesta demo os golpes do seu Faun sempre tiram pelo menos 1 de dano em selvagens e chefes. Os golpes dos inimigos seguem a regra original. Para desligar: `data/config.json` → `demo.ajuste_poder` = false.

## Atualização da pasta Faun-World-Assets (Drive) — 05/12/2026
- **Modelos 3D:** `Gah.glb` → `assets/modelos3d/gah.glb` (explorador Gah em 3D no mundo e na batalha; animação de caminhada; parado = 1º quadro da caminhada, pois o arquivo não tem "idle"). `Bullmor_bebe-3D.glb` → `assets/modelos3d/bullmor.glb` (sem esqueleto/animação: o jogo faz um pulinho ao andar). Ajustes por modelo em `config.json → modelos3d`.
- **Novas formas:** Forjagro Jovem; Cotilim Jovem e Temporal; Monolisco Jovem/Adulto/Sábio/Supremo; Taturocha Sábio/Supremo; Bullmor Sábio/Supremo.
- **Chefes (pasta BOSS, um por elemento):** Floresta = Bocarraiz; Lagoa = Abissírio Temporal; Penhascos = Nubrak Sábio; Cânion = Bräunt (Vale = Tyrex e Caldeira = Alebrasa já estavam). Os atributos continuam os do Faun-base anterior (viridonte, pearlum, sinfonix, soru) até chegarem fichas próprias.
- **Batalha:** árvores e objetos dentro/na frente da arena ficam vazados durante a luta.
- **Ainda sem uso (aguardando regras/dados):** `Animação_Olhos_Gah.png` (piscar), `Cartas_Bots_e_Boss_Preview.png` (Bots e Dr. Van Kriegs), itens da pasta Itens do Drive (saquinho de petiscos, argola, maletas, bússola, binóculos etc.), e Fauns novos sem ficha (Abissírio, Atolnar, Voltíbio, Flarin, Meteorix, Nubrak, Sifonix, Zefrino...).
- **Buterock**: só Bebê, Jovem e Adulto. Não há outras formas planejadas (decisão do Gah, 05/12/2026); Sábio/Supremo não são pendência.
- **Mochila (05/12/2026):** botão de mochila no HUD (tecla I/B) com abas Pasta (cartas dos Fauns recrutados + cartas em branco), Itens (inventário simples) e Faunpedia. A Faunpedia só mostra as formas que o jogador já viu (`Game.formas_vistas`); ascensões futuras não aparecem. Fauns entram como "Avistado" ao chegar perto no mapa. Ícone do Petisco = "Saquinho de petiscos dos Faunos" (Drive); Fruta e Presente ainda sem arte (ícone desenhado).
- **Modelos 3D removidos (05/12/2026):** a pedido do Gah, Fauns e explorador voltaram a ser as ilustrações PNG. O código ainda aceita um .glb em assets/modelos3d/<id>.glb se um dia voltar.
